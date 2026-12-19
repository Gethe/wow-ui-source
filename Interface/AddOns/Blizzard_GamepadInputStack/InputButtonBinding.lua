local Common = import(".Common");

local SetOverrideBinding = SetOverrideBinding;
local SetOverrideBindingClick = SetOverrideBindingClick;
local assert = assert;
local type = type;

--- @class GamepadInputStack.InputButtonBinding
--- @field key string
--- @field buttonToClick string
--- @field mouseButton string
--- @field type "InputButtonBinding"
--- @field isActive boolean
local InputButtonBinding = {};

--- @param key string
--- @param buttonToClick string
--- @param mouseButton? string
function InputButtonBinding:Init(key, buttonToClick, mouseButton)
	if not mouseButton then
		mouseButton = "LeftButton";
	end

	assert(Common.IsValidGamepadKey(key), key);
	assert(type(buttonToClick) == "string");
	assert(type(mouseButton) == "string");

	self.key = key;
	self.buttonToClick = buttonToClick;
	self.mouseButton = mouseButton;
	self.type = "InputButtonBinding";
	self.isActive = false;
end

function InputButtonBinding:Bind()
	SetOverrideBindingClick(Common.GetUIParent(), true, self.key, self.buttonToClick, self.mouseButton);
	self.isActive = true;
end

function InputButtonBinding:Unbind()
	SetOverrideBinding(Common.GetUIParent(), true, self.key, nil);
	self.isActive = false;
end

function InputButtonBinding:OnReplaced()
	self.isActive = false;
end

function InputButtonBinding:OnOverbound()
	self.isActive = false;
end

--- @return string
function InputButtonBinding:ToString()
	local activeStr = self.isActive and "" or " (inactive)";
	local nameStr = self.buttonToClick:len() > 0 and self.buttonToClick or "<none>";
	return ("Button: %s = %s | %s%s"):format(self.key, nameStr, self.mouseButton, activeStr);
end

return InputButtonBinding;
