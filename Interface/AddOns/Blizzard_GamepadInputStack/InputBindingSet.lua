local InputAxisBinding = import(".InputAxisBinding");
local InputButtonBinding = import(".InputButtonBinding");
local InputFunctionBinding = import(".InputFunctionBinding");
local InputSignalBinding = import(".InputSignalBinding");

--- @class GamepadInputStack.InputBindingSet
--- @field name string
--- @field bindings GamepadInputStack.InputBinding[]
--- @field isCoreSet boolean
--- @field isSecure boolean
--- @field type "InputBindingSet"
local InputBindingSet = {};

--- @param name string
--- @param isSecure boolean
function InputBindingSet:Init(name, isSecure)
	self.name = name;
	self.bindings = {};
	self.isCoreSet = false;
	self.isSecure = isSecure;
	self.type = "InputBindingSet";
end

function InputBindingSet:BindAll()
	for _, binding in pairs(self.bindings) do
		binding:Bind();
	end
end

function InputBindingSet:TreatAsCore()
	self.isCoreSet = true;
end

--- @param binding GamepadInputStack.InputBinding
function InputBindingSet:AddBinding(binding)
	local type = binding.type;
	if type ~= "InputAxisBinding"
		and type ~= "InputButtonBinding"
		and type ~= "InputFunctionBinding"
		and type ~= "InputSignalBinding"
	then
		error("Tried to add a non-InputBinding to the InputBindingSet");
	end

	assert(self.bindings[binding.key] == nil, "A binding has already been added for " .. binding.key);
	self.bindings[binding.key] = binding;
end

function InputBindingSet:Iterator()
	return pairs(self.bindings);
end

function InputBindingSet:GetBinding(key)
	return self.bindings[key];
end

--- @param binding GamepadInputStack.InputBinding
function InputBindingSet:ContainsBinding(binding)
	return self.bindings[binding.key] == binding;
end

--- @return string
function InputBindingSet:ToString(stayOnTop)
	local coreStr = self.isCoreSet and " (core)" or "";
	local onTopStr = stayOnTop and " (always on top)" or "";
	local setString = ("%s%s%s\n-----------------\n"):format(self.name, coreStr, onTopStr);

	for _, binding in self:Iterator() do
		setString = setString .. binding:ToString() .. "\n";
	end

	return setString;
end

--- @generic T
--- @param handler T
--- @param reapplyTaint fun()
--- @return T
local function CreateTaintWrapper(handler, reapplyTaint)
	--- Done as a separate function rather than inline to ensure each wrapped function gets the
	--- correct function upvalue.
	return function(...)
		reapplyTaint();
		return handler(...);
	end;
end

--- @generic T
--- @param set GamepadInputStack.InputBindingSet
--- @param list T[]
--- @param reapplyCommonTaint fun()
--- @param callback fun(props: T, reapplyBindingTaint: fun()): GamepadInputStack.InputBinding
local function AddInsecureBindings(set, list, reapplyCommonTaint, callback)
	local index, props, reapplyBindingTaint;

	while true do
		-- LuaLS doesn't support generics from outer scopes in inner @types... :(
		--- @type number?, table, fun()
		index, props, reapplyBindingTaint = securecallfunction(function()
			reapplyCommonTaint();
			local k, v = next(list, index);
			return k, v, function() end;
		end);

		if index == nil then
			break;
		end

		assert(type(index) == "number");
		assert(type(props) == "table");

		local binding = callback(props, reapplyBindingTaint);
		set:AddBinding(binding);
	end
end

--- @param insecureAxisTable GamepadInputStack.AxisProperties[]
--- @param reapplyAxesTaint fun()
function InputBindingSet:AddInsecureAxisBindings(insecureAxisTable, reapplyAxesTaint)
	--- @param props GamepadInputStack.AxisProperties
	--- @param reapplyBindingTaint fun()
	local function CreateInsecureAxisBinding(props, reapplyBindingTaint)
		--- @type string, GamepadInputStack.AxisHandler, fun()
		local key, handler, reapplyTaint = securecallfunction(function()
			reapplyBindingTaint();
			local k = props.key;
			local h = props.handler;
			return k, h, function() end;
		end);

		local wrapper = CreateTaintWrapper(handler, reapplyTaint);
		return CreateAndInitFromMixin(InputAxisBinding, key, wrapper);
	end

	AddInsecureBindings(self, insecureAxisTable, reapplyAxesTaint, CreateInsecureAxisBinding);
end

--- @param insecureButtonTable GamepadInputStack.ButtonProperties[]
function InputBindingSet:AddInsecureButtonBindings(insecureButtonTable)
	--- @param props GamepadInputStack.ButtonProperties
	local function CreateInsecureButtonBinding(props)
		--- @type string, string, string
		local key, button, mouseButton = securecallfunction(function()
			local k = props.key;
			local b = props.button;
			local m = props.mouseButton;
			return k, b, m;
		end);

		return CreateAndInitFromMixin(InputButtonBinding, key, button, mouseButton);
	end

	-- Buttons aren't affected by taint since they correspond to CLICK bindings. If the binding
	-- succeeds we're good.
	AddInsecureBindings(self, insecureButtonTable, function() end, CreateInsecureButtonBinding);
end

--- @param insecureFunctionTable GamepadInputStack.FunctionProperties[]
--- @param reapplyFunctionsTaint fun()
function InputBindingSet:AddInsecureFunctionBindings(insecureFunctionTable, reapplyFunctionsTaint)
	--- @param props GamepadInputStack.FunctionProperties
	--- @param reapplyBindingTaint fun()
	local function CreateInsecureFunctionBinding(props, reapplyBindingTaint)
		--- @type string, fun(down: boolean), GamepadInputStack.RegisterType[], fun(), fun()
		local key, func, registerTypes, overboundCallback, reapplyTaint = securecallfunction(function()
			reapplyBindingTaint();
			local k = props.key;
			local f = props.func;
			local r = props.registerTypes;
			local o = props.overboundCallback;
			return k, f, r, o, function() end;
		end);

		func = CreateTaintWrapper(func, reapplyTaint);
		if overboundCallback then
			overboundCallback = CreateTaintWrapper(overboundCallback, reapplyTaint);
		end

		return CreateAndInitFromMixin(InputFunctionBinding, key, func, registerTypes, overboundCallback);
	end

	AddInsecureBindings(self, insecureFunctionTable, reapplyFunctionsTaint, CreateInsecureFunctionBinding);
end

--- @param insecureSignalsTable GamepadInputStack.SignalProperties[]
function InputBindingSet:AddInsecureSignalBindings(insecureSignalsTable)
	--- @param props GamepadInputStack.SignalProperties
	local function CreateInsecureSignalBinding(props)
		--- @type string, string, string
		local key, button, signal = securecallfunction(function()
			local k = props.key;
			local b = props.button;
			local s = props.signal;
			return k, b, s;
		end);

		return CreateAndInitFromMixin(InputSignalBinding, key, button, signal);
	end

	-- Same as buttons, signals aren't affected by taint as they get translated to SIGNAL bindings.
	AddInsecureBindings(self, insecureSignalsTable, function() end, CreateInsecureSignalBinding);
end

return InputBindingSet;
