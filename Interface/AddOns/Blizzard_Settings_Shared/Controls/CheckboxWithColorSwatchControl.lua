function CreateSettingsCheckboxWithColorSwatchInitializer(setting, checkboxTooltip, swatchClick, clickRequiresSet, invertClickRequiresSet, initialSwatchColorFn, swatchTooltipTitle, swatchTooltipText)
	local data = Settings.CreateSettingInitializerData(setting, nil, checkboxTooltip);
	data.OnSwatchClick = swatchClick;
	data.clickRequiresSet = clickRequiresSet;
	data.invertClickRequiresSet = not not invertClickRequiresSet;
	data.initialSwatchColorFn = initialSwatchColorFn;
	data.swatchTooltipTitle = swatchTooltipTitle;
	data.swatchTooltipText = swatchTooltipText;
	local initializer = Settings.CreateSettingInitializer("SettingsCheckboxWithColorSwatchControlTemplate", data);
	return initializer;
end

SettingsCheckboxWithColorSwatchControlMixin = CreateFromMixins(SettingsControlMixin, SettingsCheckboxNarrationContextMixin, SettingsCheckboxPartMixin, SettingsColorSwatchPartMixin, SettingsBindingGroupMixin, SettingsEvaluateOnValueChangedMixin);

SettingsCheckboxWithColorSwatchControlMixin.bindingGroup = SettingsBindingGroupUtil.Create("SettingsCheckboxWithColorSwatchControl",
{
	{GAMEPAD_FACE_TOP, "OpenSwatch"},
	{GAMEPAD_FACE_BOTTOM, "ToggleCheckbox"},
});

function SettingsCheckboxWithColorSwatchControlMixin:OnLoad()
	SettingsControlMixin.OnLoad(self);

	self:CreateCheckbox();

	self:CreateColorSwatch("ColorSwatchTemplate");
	self.ColorSwatch:SetPoint("LEFT", self.Checkbox, "RIGHT", 12, -2);
end

function SettingsCheckboxWithColorSwatchControlMixin:Init(initializer)
	SettingsControlMixin.Init(self, initializer);

	local setting = self:GetSetting();
	local checkboxInitTooltip = GenerateClosure(initializer.InitTooltip, initializer);

	self:InitCheckbox(setting:GetValue(), checkboxInitTooltip);

	self.ColorSwatch:SetScript("OnClick", self.data.OnSwatchClick);
	self:InitSwatchTooltip(self.data.swatchTooltipTitle, self.data.swatchTooltipText);

	if self.data.initialSwatchColorFn then
		self.ColorSwatch:SetColor(self.data.initialSwatchColorFn());
	end

	self:EvaluateState();
	self:SetSmartNavFocusable(self.Checkbox);
	self:SetSmartNavCompanion(self, self.ColorSwatch);
end

function SettingsCheckboxWithColorSwatchControlMixin:Release()
	self:ReleaseCheckbox();
	self:ReleaseColorSwatch();
	SettingsControlMixin.Release(self);
end

function SettingsCheckboxWithColorSwatchControlMixin:ApplyEnabledState(enabled)
	self.Checkbox:SetEnabled(enabled);
	self.ColorSwatch:SetEnabled(self:EvaluateCompanionEnabled(enabled));
end
