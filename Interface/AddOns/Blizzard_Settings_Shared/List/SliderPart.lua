SettingsSliderNarrationContextMixin = {};

function SettingsSliderNarrationContextMixin:NarrationGetContext()
	local sliderContext = NarrationSliderMixin.NarrationGetContext(self.Slider);
	local sliderValue = NarrationSliderMixin.NarrationGetDescription(self.Slider);
	local indexString = self:GetParent():GetNarrationIndexString();
	return NarrationUtil.MakeNarrationString(sliderContext, sliderValue, indexString);
end

-- Slider part of a row. The row must have a Tooltip and Text child, creates the slider in OnLoad with CreateSlider and anchors it.
SettingsSliderPartMixin = {};

function SettingsSliderPartMixin:GetSliderSetting()
	return self:GetSetting();
end

function SettingsSliderPartMixin:CreateSlider(width)
	self.SliderWithSteppers = CreateFrame("Frame", nil, self, "MinimalSliderWithSteppersTemplate");
	self.SliderWithSteppers:SetWidth(width);

	Mixin(self.SliderWithSteppers,
		NarrationForwardNameToParentMixin,
		NarrationForwardDescriptionToParentMixin,
		SettingsSliderNarrationContextMixin,
		NarrationSkipTooltipsMixin
	);

	Mixin(self.Tooltip, NarrationForwardToParentMixin);

	local slider = self.SliderWithSteppers.Slider;
	slider:SetNarrationLabelRegion(self.Text);

	Mixin(slider, NarrationForwardToParentMixin, DefaultTooltipMixin);

	slider:InitDefaultTooltipScriptHandlers();
	slider:SetCustomTooltipAnchoring(slider, "ANCHOR_RIGHT", 20, 0);
end

function SettingsSliderPartMixin:InitSlider(setting, options, initTooltip)
	self.SliderWithSteppers:Init(setting:GetValue(), options.minValue, options.maxValue, options.steps, options.formatters);
	self.SliderWithSteppers.Slider:SetTooltipFunc(initTooltip);
	self.cbrHandles:RegisterCallback(self.SliderWithSteppers, MinimalSliderWithSteppersMixin.Event.OnValueChanged, self.OnSliderValueChanged, self);
end

function SettingsSliderPartMixin:ReleaseSlider()
	self.SliderWithSteppers:Release();
end

function SettingsSliderPartMixin:SetSliderValue(value)
	self.SliderWithSteppers:SetValue(value);

	local initializer = self:GetElementData();
	if initializer.reinitializeOnValueChanged then
		self.SliderWithSteppers:FormatValue(value);
	end
end

function SettingsSliderPartMixin:OnSliderValueChanged(value)
	self:GetSliderSetting():SetValue(value);
end

-- For rows where the slider setting is not the row's single setting, so the generic OnSettingValueChanged does not apply.
function SettingsSliderPartMixin:OnSliderSettingValueChanged(setting, value)
	self:SetSliderValue(value);
end
