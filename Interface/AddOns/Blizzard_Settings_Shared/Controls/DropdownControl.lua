SettingsDropdownControlMixin = CreateFromMixins(SettingsControlMixin, SettingsDropdownPartMixin, SettingsBindingGroupMixin);

SettingsDropdownControlMixin.bindingGroup = SettingsBindingGroupUtil.Create("SettingsDropdownControl",
{
	{GAMEPAD_DPAD_RIGHT, "IncrementDropdown"},
	{GAMEPAD_DPAD_LEFT, "DecrementDropdown"},
	{GAMEPAD_FACE_TOP, "OpenDropdown"},  -- TOP is added as extra for consistency with Checkbox+Dropdown options
	{GAMEPAD_FACE_BOTTOM, "OpenDropdown"},
});

function SettingsDropdownControlMixin:OnLoad()
	SettingsControlMixin.OnLoad(self);

	self:CreateDropdown(self.dropdownType);
	self.Control:SetPoint("LEFT", self, "CENTER", -48, 3);
end

function SettingsDropdownControlMixin:Init(initializer)
	SettingsControlMixin.Init(self, initializer);

	self:InitDropdown();
	self:EvaluateState();
	self:SetSmartNavFocusable(self.Control);
end

function SettingsDropdownControlMixin:NarrationGetContext()
	return self.Control:NarrationGetContext();
end

function SettingsDropdownControlMixin:SetValue(value)
	self:InitDropdown();
end

function SettingsDropdownControlMixin:ApplyEnabledState(enabled)
	self.Control:SetEnabled(enabled);
end
