function CreateSettingsCheckboxSliderInitializer(cbSetting, cbLabel, cbTooltip, sliderSetting, sliderOptions, sliderLabel, sliderTooltip, newTagID)
	local data = CreateSettingsCheckboxCompositeData(cbSetting, cbLabel, cbTooltip, newTagID);
	data.sliderSetting = sliderSetting;
	data.sliderOptions = sliderOptions;
	data.sliderLabel = sliderLabel;
	data.sliderTooltip = sliderTooltip;

	local initializer = Settings.CreateSettingInitializer("SettingsCheckboxSliderControlTemplate", data);
	initializer:AddSearchTags(cbLabel, sliderLabel);
	return initializer;
end

SettingsCheckboxSliderControlMixin = CreateFromMixins(SettingsListElementMixin, SettingsCheckboxPartMixin, SettingsSliderPartMixin, SettingsBindingGroupMixin, SettingsMultiSettingMixin);

SettingsCheckboxSliderControlMixin.bindingGroup = SettingsBindingGroupUtil.Create("SettingsCheckboxSliderControl",
{
	{GAMEPAD_DPAD_LEFT, "DecreaseSlider"},
	{GAMEPAD_DPAD_RIGHT, "IncreaseSlider"},
	{GAMEPAD_FACE_BOTTOM, "ToggleCheckbox"},
}, true);

function SettingsCheckboxSliderControlMixin:OnLoad()
	SettingsListElementMixin.OnLoad(self);

	self:CreateCheckbox();

	self:CreateSlider(214);
	self.SliderWithSteppers:SetPoint("LEFT", self.Checkbox, "RIGHT", 5, 0);
	self:SetPartNarrationDescription(self.SliderWithSteppers, "sliderTooltip");
end

function SettingsCheckboxSliderControlMixin:Init(initializer)
	SettingsListElementMixin.Init(self, initializer);

	local data = initializer.data;
	local cbSetting = data.cbSetting;
	local sliderSetting = data.sliderSetting;

	local checkboxInitTooltip = GenerateClosure(Settings.InitTooltip, data.cbLabel, data.cbTooltip);
	local sliderInitTooltip = GenerateClosure(Settings.InitTooltip, data.sliderLabel, data.sliderTooltip);
	self:SetTooltipFunc(checkboxInitTooltip);

	self:InitCheckbox(cbSetting:GetValue(), checkboxInitTooltip);
	self:InitSlider(sliderSetting, data.sliderOptions, sliderInitTooltip);

	self.cbrHandles:SetOnValueChangedCallback(cbSetting:GetVariable(), self.OnCheckboxSettingValueChanged, self);
	self.cbrHandles:SetOnValueChangedCallback(sliderSetting:GetVariable(), self.OnSliderSettingValueChanged, self);

	self:EvaluateState();
	self:SetSmartNavFocusable(self.Checkbox, self.SliderWithSteppers);
end

function SettingsCheckboxSliderControlMixin:ApplyEnabledState(enabled)
	self.Checkbox:SetEnabled(enabled);
	self.SliderWithSteppers:SetEnabled(enabled and self.Checkbox:GetChecked());
end

function SettingsCheckboxSliderControlMixin:NarrationGetContext()
	local checkboxContext = NarrationUtil.GetCheckboxContext(self.Checkbox);
	local sliderContext = nil;
	local sliderValue = nil;
	if self.Checkbox:GetChecked() then
		sliderContext = NarrationSliderMixin.NarrationGetContext(self.SliderWithSteppers.Slider);
		sliderValue = NarrationSliderMixin.NarrationGetDescription(self.SliderWithSteppers.Slider);
	end
	local indexString = self:GetNarrationIndexString();
	return NarrationUtil.MakeNarrationString(checkboxContext, sliderContext, sliderValue, indexString);
end

function SettingsCheckboxSliderControlMixin:NarrationGetDescription()
	if self.Checkbox:GetChecked() then
		return self.SliderWithSteppers:NarrationGetDescription();
	end
	return SettingsListElementMixin.NarrationGetDescription(self);
end

function SettingsCheckboxSliderControlMixin:Release()
	self:ReleaseCheckbox();
	self:ReleaseSlider();
	SettingsListElementMixin.Release(self);
end
