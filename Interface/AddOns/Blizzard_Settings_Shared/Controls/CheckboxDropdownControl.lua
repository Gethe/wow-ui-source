function CreateSettingsCheckboxDropdownInitializer(cbSetting, cbLabel, cbTooltip, dropdownSetting, dropdownOptions, dropDownLabel, dropDownTooltip, newTagID)
	local data = CreateSettingsCheckboxCompositeData(cbSetting, cbLabel, cbTooltip, newTagID);
	data.dropdownSetting = dropdownSetting;
	data.dropdownOptions = dropdownOptions;
	data.dropDownLabel = dropDownLabel;
	data.dropDownTooltip = dropDownTooltip;

	return Settings.CreateSettingInitializer("SettingsCheckboxDropdownControlTemplate", data);
end

SettingsCheckboxDropdownControlMixin = CreateFromMixins(SettingsListElementMixin, SettingsCheckboxNarrationContextMixin, SettingsCheckboxPartMixin, SettingsDropdownPartMixin, SettingsBindingGroupMixin, SettingsMultiSettingMixin);

SettingsCheckboxDropdownControlMixin.bindingGroup = SettingsBindingGroupUtil.Create("SettingsCheckboxDropdownControl",
{
	{GAMEPAD_DPAD_RIGHT, "IncrementDropdown"},
	{GAMEPAD_DPAD_LEFT, "DecrementDropdown"},
	{GAMEPAD_FACE_TOP, "OpenDropdown"},
	{GAMEPAD_FACE_BOTTOM, "ToggleCheckbox"},
}, true);

function SettingsCheckboxDropdownControlMixin:OnLoad()
	SettingsListElementMixin.OnLoad(self);

	self:CreateCheckbox();

	self:CreateDropdown();
	self.Control:SetPoint("LEFT", self.Checkbox, "RIGHT", 32, 0);
	self:SetPartNarrationDescription(self.Control, "dropDownTooltip");
end

function SettingsCheckboxDropdownControlMixin:Init(initializer)
	SettingsListElementMixin.Init(self, initializer);

	local data = initializer.data;
	local cbSetting = data.cbSetting;

	local checkboxInitTooltip = GenerateClosure(Settings.InitTooltip, data.cbLabel, data.cbTooltip);
	self:SetTooltipFunc(checkboxInitTooltip);

	self:InitCheckbox(cbSetting:GetValue(), checkboxInitTooltip);
	self:InitDropdown();

	self.cbrHandles:SetOnValueChangedCallback(cbSetting:GetVariable(), self.OnCheckboxSettingValueChanged, self);
	self.cbrHandles:SetOnValueChangedCallback(data.dropdownSetting:GetVariable(), self.OnDropdownSettingValueChanged, self);

	self:EvaluateState();
	self:SetSmartNavFocusable(self.Checkbox, self.Control);
end

function SettingsCheckboxDropdownControlMixin:Release()
	self:ReleaseCheckbox();
	SettingsListElementMixin.Release(self);
end

function SettingsCheckboxDropdownControlMixin:ApplyEnabledState(enabled)
	self.Checkbox:SetEnabled(enabled);
	self.Control.Dropdown:SetEnabled(enabled and self.Checkbox:GetChecked());
	self.Control:UpdateSteppers();
end
