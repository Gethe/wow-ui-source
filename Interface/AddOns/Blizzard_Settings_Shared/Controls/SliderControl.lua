SettingsSliderControlMixin = CreateFromMixins(SettingsControlMixin, SettingsSliderPartMixin, SettingsBindingGroupMixin);

SettingsSliderControlMixin.bindingGroup = SettingsBindingGroupUtil.Create("SettingsSliderControl",
{
	{GAMEPAD_DPAD_LEFT, "DecreaseSlider"},
	{GAMEPAD_DPAD_RIGHT, "IncreaseSlider"},
});

function SettingsSliderControlMixin:OnLoad()
	SettingsControlMixin.OnLoad(self);

	self:CreateSlider(250);
	self.SliderWithSteppers:SetPoint("LEFT", self, "CENTER", -80, 3);
end

function SettingsSliderControlMixin:Init(initializer)
	SettingsControlMixin.Init(self, initializer);

	self:InitSlider(self:GetSetting(), initializer:GetOptions(), GenerateClosure(initializer.InitTooltip, initializer));

	self:EvaluateState();
	self:SetSmartNavFocusable(self.SliderWithSteppers);
end

function SettingsSliderControlMixin:Release()
	self:ReleaseSlider();
	SettingsControlMixin.Release(self);
end

function SettingsSliderControlMixin:SetValue(value)
	self:SetSliderValue(value);
end

function SettingsSliderControlMixin:ApplyEnabledState(enabled)
	self.SliderWithSteppers:SetEnabled(enabled);
end

function SettingsSliderControlMixin:NarrationGetContext()
	return self.SliderWithSteppers:NarrationGetContext();
end
