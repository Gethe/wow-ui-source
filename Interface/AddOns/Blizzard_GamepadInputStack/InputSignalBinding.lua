local Common = import(".Common");

local SetOverrideBinding = SetOverrideBinding;
local SetOverrideBindingSignal = C_KeyBindings.SetOverrideBindingSignal;
local assert = assert;
local type = type;

--- @class GamepadInputStack.InputSignalBinding
--- @field key string
--- @field buttonName string
--- @field signalArgument string?
--- @field type "InputSignalBinding"
--- @field isActive boolean
local InputSignalBinding = {};

--- @param key string
--- @param buttonName string
--- @param signalArgument string?
function InputSignalBinding:Init(key, buttonName, signalArgument)
	assert(Common.IsValidGamepadKey(key), key);
	assert(type(buttonName) == "string");
	assert(signalArgument == nil or type(signalArgument) == "string");

	self.key = key;
	self.buttonName = buttonName;
	self.signalArgument = signalArgument;
	self.type = "InputSignalBinding";
	self.isActive = false;
end

function InputSignalBinding:Bind()
	SetOverrideBindingSignal(Common.GetUIParent(), true, self.key, self.buttonName, self.signalArgument);
	self.isActive = true;
end

function InputSignalBinding:Unbind()
	SetOverrideBinding(Common.GetUIParent(), true, self.key, nil);
	self.isActive = false;
end

function InputSignalBinding:OnReplaced()
	self.isActive = false;
end

function InputSignalBinding:OnOverbound()
	self.isActive = false;
end

--- @return string
function InputSignalBinding:ToString()
	local activeStr = self.isActive and "" or " (inactive)";
	local nameStr = self.buttonName:len() > 0 and self.buttonName or "<none>";
	return ("Signal: %s = %s | %q%s"):format(self.key, nameStr, self.signalArgument, activeStr);
end

return InputSignalBinding;
