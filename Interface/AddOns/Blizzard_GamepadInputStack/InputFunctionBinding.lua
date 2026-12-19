local Common = import(".Common");

--- @type fun(owner: table, priority: boolean, key: string, command?: string)
local SetOverrideBinding = SetOverrideBinding;
--- @type fun(owner: table, priority: boolean, key: string, name: string, button: string)
local SetOverrideBindingClick = SetOverrideBindingClick;
local securecallfunction = securecallfunction;
local type = type;

--- In order to override an input binding, we have to route the input to a custom button, but when
--- we only care about the key->function portion, we can re-use a local set of buttons instead of
--- making new ones.

--- @type { [string]: table }
local buttons = {};
--- @type { [string]: GamepadInputStack.ButtonHandler }
local buttonBindings = {};

do
	--- @param key string
	--- @param button string
	--- @param down boolean
	local function OnButtonClick(key, _, button, down)
		if button ~= "LeftButton" then
			return;
		end

		local binding = buttonBindings[key];
		if not binding.func then
			return;
		end

		if down then
			if binding.triggerOnDown then
				securecallfunction(binding.func, true);
			end
		elseif binding.triggerOnUp then
			securecallfunction(binding.func, false);
		end
	end

	--- @param key string
	--- @return table
	local function CreateInputFunctionBindingButton(key)
		local newButton = CreateFrame("BUTTON", "GamepadInputFunctionBindingButton_"..key);
		newButton:RegisterForClicks("LeftButtonDown", "LeftButtonUp");
		newButton:SetScript("OnClick", GenerateClosure(OnButtonClick, key));
		newButton:SetForbidden();
		return newButton;
	end

	for keyName in pairs(Common.VALID_GAMEPAD_KEYS) do
		buttons[keyName] = CreateInputFunctionBindingButton(keyName);
		buttonBindings[keyName] = {};
	end
end

--- @param key string
--- @param boundFunction fun()?
--- @param registerTypes GamepadInputStack.RegisterType[]
local function SetActiveInputFunctionBinding(key, boundFunction, registerTypes)
	assert(Common.IsValidGamepadKey(key));
	assert(boundFunction == nil or type(boundFunction) == "function");
	assert(Common.IsValidRegisterTypesTable(registerTypes));

	-- We could technically call SetOverrideBindingClick in CreateInputFunctionBindingButton, but
	-- it's done here instead to ensure we retake the binding if an addon has replaced it.
	--
	-- Having this happen _before_ we set the binding is important: The call will error if we don't
	-- have permission to set bindings, which means we don't need our own sanity check.
	if boundFunction then
		local buttonForKey = buttons[key];
		SetOverrideBindingClick(Common.GetUIParent(), true, key, buttonForKey:GetName(), "LeftButton");
	else
		SetOverrideBinding(Common.GetUIParent(), true, key, nil);
	end

	local binding = buttonBindings[key];
	binding.func = boundFunction;
	binding.triggerOnDown = table.contains(registerTypes, "AnyDown");
	binding.triggerOnUp = table.contains(registerTypes, "AnyUp");
end

--- @class GamepadInputStack.InputFunctionBinding
--- @field key string
--- @field boundFunction fun()
--- @field registerTypes GamepadInputStack.RegisterType[]
--- @field overboundCallback fun()?
--- @field type "InputFunctionBinding"
--- @field isActive boolean
local InputFunctionBinding = {};

--- @param key string
--- @param boundFunction function
--- @param registerTypes GamepadInputStack.RegisterType[]
--- @param overboundCallback? function
function InputFunctionBinding:Init(key, boundFunction, registerTypes, overboundCallback)
	assert(Common.IsValidGamepadKey(key));
	assert(type(boundFunction) == "function");
	assert(Common.IsValidRegisterTypesTable(registerTypes));
	assert(overboundCallback == nil or type(overboundCallback) == "function");

	self.key = key;
	self.boundFunction = boundFunction;
	self.registerTypes = registerTypes;
	self.overboundCallback = overboundCallback;
	self.type = "InputFunctionBinding";
	self.isActive = false;
end

function InputFunctionBinding:Bind()
	SetActiveInputFunctionBinding(self.key, self.boundFunction, self.registerTypes);
	self.isActive = true;
end

function InputFunctionBinding:Unbind()
	SetActiveInputFunctionBinding(self.key, nil, {});
	self.isActive = false;
end

function InputFunctionBinding:OnReplaced()
	-- This gets called instead of Unbind when this binding should get unbound, but where a binding
	-- below it in the stack can just overwrite it instead. Meaning this is no longer bound, but it
	-- wasn't overbound, so we shouldn't invoke the callback.
	self.isActive = false;
end

function InputFunctionBinding:OnOverbound()
	self.isActive = false;
	if type(self.overboundCallback) == "function" then
		securecallfunction(self.overboundCallback);
	end
end

--- @return string
function InputFunctionBinding:ToString()
	local activeStr = self.isActive and "" or " (inactive)";
	return ("Function: %s = (%s)%s"):format(self.key, tostring(self.boundFunction), activeStr);
end

return InputFunctionBinding;
