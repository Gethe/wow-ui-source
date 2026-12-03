local InputBindingSet = import(".InputBindingSet");

local CreateSecureDelegate = CreateSecureDelegate; --- @type fun<T>(func: T): T
local FindInTableIf = FindInTableIf; --- @type fun<K, V>(tbl: table<K, V>, pred: fun(V): boolean): K?, V?
local InCombatLockdown = InCombatLockdown; --- @type fun(): boolean
local issecure = issecure; --- @type fun(): boolean
local securecallfunction = securecallfunction;
local globalEnv = GetGlobalEnvironment(); --- @type { [string]: any }

--- @param tbl table
--- @return boolean
local function IsSecureTable(tbl)
	local function CheckTableRecursively(inner)
		for k, v in pairs(inner) do
			if not issecure() then
				return false;
			end
			if type(k) == "table" and not CheckTableRecursively(k) then
				return false;
			end
			if type(v) == "table" and not CheckTableRecursively(v) then
				return false;
			end
		end

		return true;
	end

	-- A side-effect of using `securecallfunction` like this is: If `CheckTableRecursively` causes
	-- an error, we retur nil, which is treated as false. This is desired: If there's an error, we
	-- didn't complete the taint check, so we can't be certain that there isn't any.
	return issecure() and securecallfunction(CheckTableRecursively, tbl);
end

local function DisplayInterfaceActionBlockedMessage()
	securecallfunction(function()
		if globalEnv.DisplayInterfaceActionBlockedMessage then
			globalEnv.DisplayInterfaceActionBlockedMessage();
		end
	end);
end

--- @param insecureBindingGroup GamepadInputStack.BindingGroupMixin
--- @param isSecureGroup boolean
--- @param reapplyActivateTaint fun()
--- @return GamepadInputStack.InputBindingSet
local function CreateSetFromInsecureGroup(insecureBindingGroup, isSecureGroup, reapplyActivateTaint)
	-- IMPORTANT: The parameters should be considered untrusted, and may come from anywhere. Expect
	-- taint. The returned set however must _not_ contain taint, which also implies the execution
	-- state must never be allowed to become tainted.

	-- Ensure taint from common properties apply to all bindings
	--- @type string, boolean, fun()
	local name, treatAsCore, reapplyCommonTaint = securecallfunction(function()
		reapplyActivateTaint();
		local n = insecureBindingGroup.name;
		local c = insecureBindingGroup.treatBindsAsCore;
		return n, c, function() end;
	end);

	local bindingSet = CreateAndInitFromMixin(InputBindingSet, name, isSecureGroup);
	if treatAsCore then
		bindingSet:TreatAsCore();
	end

	--- @type GamepadInputStack.AxisProperties[], fun()
	local axes, reapplyAxesTaint = securecallfunction(function()
		reapplyCommonTaint();
		local a = insecureBindingGroup.axes;
		return a, function() end;
	end);

	if axes then
		bindingSet:AddInsecureAxisBindings(axes, reapplyAxesTaint);
	end

	--- @type GamepadInputStack.ButtonProperties[]
	local buttons = securecallfunction(function() return insecureBindingGroup.buttons; end);
	if buttons then
		-- Taint is irrelevant for buttons since they map to CLICK override bindings. If the binding
		-- is allowed to be set, that's enough protection.
		bindingSet:AddInsecureButtonBindings(buttons);
	end

	--- @type GamepadInputStack.FunctionProperties[], fun()
	local functions, reapplyFunctionsTaint = securecallfunction(function()
		reapplyCommonTaint();
		local f = insecureBindingGroup.functions;
		return f, function() end;
	end);
	if functions then
		bindingSet:AddInsecureFunctionBindings(functions, reapplyFunctionsTaint);
	end

	--- @type GamepadInputStack.SignalProperties[]
	local signals = securecallfunction(function() return insecureBindingGroup.signals; end);
	if signals then
		-- Taint is irrelevant for signals for the same reason it is for buttons.
		bindingSet:AddInsecureSignalBindings(signals);
	end

	return bindingSet;
end

--- @class GamepadInputStack.InputBindingManager
--- @field activeBinds { [string]: GamepadInputStack.InputBinding }
--- @field stack GamepadInputStack.StackEntry[]
--- @field onlyCoreBindingsActive boolean
local InputBindingManager = CreateFromMixins(CallbackRegistryMixin);

--- @diagnostic disable-next-line:undefined-field
InputBindingManager:GenerateCallbackEvents({
	"CoreBindingsActiveChanged",
});

function InputBindingManager:Init()
	CallbackRegistryMixin.OnLoad(self);

	self.activeBinds = {};
	self.stack = {};
	self.onlyCoreBindingsActive = true;
end

local ActivateBindingGroupDelegate = CreateSecureDelegate(
	--- @param manager GamepadInputStack.InputBindingManager
	--- @param insecureBindingGroup GamepadInputStack.BindingGroupMixin
	--- @param insecureStayOnTop boolean?
	--- @param isSecureGroup boolean
	--- @param reapplyActivateTaint fun()
	function(manager, insecureBindingGroup, insecureStayOnTop, isSecureGroup, reapplyActivateTaint)
		-- As tempting as it may be, binding sets should _not_ be cached since the taint situation
		-- may be different from the previous time the group was activated.
		local bindingSet = CreateSetFromInsecureGroup(insecureBindingGroup, isSecureGroup, reapplyActivateTaint);
		local stayOnTop = not not insecureStayOnTop;
		-- Double check that we didn't somehow introduce taint
		assert(issecure());

		for _, entry in ipairs(manager.stack) do
			if entry.insecureGroup == insecureBindingGroup then
				manager:UnbindSet(entry.set);
				break;
			end
		end

		local newEntry = { insecureGroup=insecureBindingGroup, set=bindingSet, stayOnTop=stayOnTop };
		local topPos = #manager.stack;
		local oldTop = manager.stack[topPos];
		if oldTop and oldTop.stayOnTop and not stayOnTop then
			table.insert(manager.stack, topPos, newEntry);
			manager:BindSet(bindingSet);
			manager:BindSet(oldTop.set);
		else
			table.insert(manager.stack, newEntry);
			manager:BindSet(bindingSet);
		end

		manager:CheckCoreBindings();
	end
);

--- @param insecureBindingGroup GamepadInputStack.BindingGroupMixin
--- @param insecureStayOnTop boolean?
function InputBindingManager:ActivateBindingGroup(insecureBindingGroup, insecureStayOnTop)
	-- IMPORTANT: This call may come from an insecure context. The taint/restriction check is done
	-- here instead of in the inbound API to ensure it happens as close to the secure delegate as
	-- possible.
	if not InputUtil.IsGamepadUIEnabled() then
		return;
	end

	-- We should apply binding restrictions if the group contains any taint at all, regardless of if
	-- the execution state is currently tainted. Execution taint may have been cleared between the
	-- group being created and attempting to activate it.
	local isSecureGroup = IsSecureTable(insecureBindingGroup);
	if not isSecureGroup and InCombatLockdown() then
		DisplayInterfaceActionBlockedMessage();
		return;
	end

	-- Store taint using an empty function so we can call it later to reapply it.
	local function ReapplyActivateTaint() end
	ActivateBindingGroupDelegate(self, insecureBindingGroup, insecureStayOnTop, isSecureGroup, ReapplyActivateTaint);
end

local DeactivateBindingGroupDelegate = CreateSecureDelegate(
	--- @param manager GamepadInputStack.InputBindingManager
	--- @param bindingSet GamepadInputStack.InputBindingSet
	function(manager, bindingSet)
		manager:UnbindSet(bindingSet);
		manager:CheckCoreBindings();
	end
);

--- @param insecureBindingGroup GamepadInputStack.BindingGroupMixin
function InputBindingManager:DeactivateBindingGroup(insecureBindingGroup)
	-- IMPORTANT: This call may come from an insecure context. The taint/restriction check is done
	-- here instead of in the inbound API to ensure it happens as close to the secure delegate as
	-- possible.
	if not InputUtil.IsGamepadUIEnabled() then
		return;
	end

	--- @param entry GamepadInputStack.StackEntry
	--- @return boolean
	local function pred(entry)
		return entry.insecureGroup == insecureBindingGroup;
	end;

	local _, entry = FindInTableIf(self.stack, pred);
	if not entry then
		-- Ideally we'd error here for attempting to unbind a group that has never been bound, but
		-- backwards compatibility requires us to ignore it.
		return;
	end

	-- Unlike when activating a binding group, we don't need to check the group for taint when
	-- deactivating. Any taint that may have been introduced to the group between activation and
	-- deactivation doesn't matter, since activation effectively snapshots the group.
	--
	-- What we *do* care about is if the group was secure when activated, and whether the execution
	-- is currently secure. This is to prevent insecure code from injecting their own bindings into
	-- an otherwise secure binding group, and then having secure code be able to unbind that during
	-- combat lockdown.
	local bindingSet = entry.set;
	local isSecure = bindingSet.isSecure;
	isSecure = isSecure and issecure();

	if not isSecure and InCombatLockdown() then
		DisplayInterfaceActionBlockedMessage();
		return;
	end

	DeactivateBindingGroupDelegate(self, bindingSet);
end

--- @param insecureBindingGroup GamepadInputStack.BindingGroupMixin
--- @return boolean
function InputBindingManager:IsBindingGroupActive(insecureBindingGroup)
	-- IMPORTANT: This call may come from an insecure context. Expect a tainted stack.
	for _, entry in ipairs(self.stack) do
		if entry.insecureGroup == insecureBindingGroup then
			return true;
		end
	end
	return false;
end

--- @param bindingSet GamepadInputStack.InputBindingSet
function InputBindingManager:BindSet(bindingSet)
	assert(issecure());

	---@type GamepadInputStack.InputBinding[]
	local overbound = table.create(#bindingSet.bindings);

	for _, binding in bindingSet:Iterator() do
		local currentBinding = self.activeBinds[binding.key];
		if currentBinding then
			table.insert(overbound, currentBinding);
		end
		binding:Bind();
		self.activeBinds[binding.key] = binding;
	end

	for _, binding in ipairs(overbound) do
		binding:OnOverbound();
	end
end

---@param bindingSet GamepadInputStack.InputBindingSet
function InputBindingManager:UnbindSet(bindingSet)
	assert(issecure());

	for i, entry in ipairs(self.stack) do
		if entry.set == bindingSet then
			table.remove(self.stack, i);
			break;
		end
	end

	local topPos = #self.stack;
	for _, binding in bindingSet:Iterator() do
		if binding.isActive then
			local nextBinding;

			for i=topPos, 1, -1 do
				local entry = self.stack[i];
				nextBinding = entry.set:GetBinding(binding.key);
				if nextBinding then
					break;
				end
			end

			if nextBinding then
				nextBinding:Bind();
				binding:OnReplaced();
			else
				binding:Unbind();
			end

			self.activeBinds[binding.key] = nextBinding;
		end
	end
end

---@return boolean
function InputBindingManager:IsOnlyCoreBindingSetActive()
	-- IMPORTANT: This call may come from an insecure context. Expect a tainted stack.
	for _, entry in ipairs(self.stack) do
		if not entry.set.isCoreSet then
			return false;
		end
	end
	return true;
end

function InputBindingManager:CheckCoreBindings()
	assert(issecure());

	local onlyCoreBindingsActive = self:IsOnlyCoreBindingSetActive();

	if onlyCoreBindingsActive ~= self.onlyCoreBindingsActive then
		self.onlyCoreBindingsActive = onlyCoreBindingsActive;
		--- @diagnostic disable-next-line:undefined-field
		self:TriggerEvent(self.Event.CoreBindingsActiveChanged, onlyCoreBindingsActive);
	end
end

--- @return string
function InputBindingManager:DumpStack()
	-- IMPORTANT: This call may come from an insecure context. Expect a tainted stack.
	local stacksString =
		"Bindings Stack (Bottom to Top)\n" ..
		"---------------------------------------------------------------------------------";

	for _, entry in ipairs(self.stack) do
		stacksString = stacksString .. "\n\n" .. entry.set:ToString(entry.stayOnTop);
	end

	return stacksString;
end

InputBindingManager:Init();

return InputBindingManager;
