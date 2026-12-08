function CreateSettingsCheckboxWithButtonInitializer(setting, buttonText, buttonClick, evaluateState, clickRequiresSet, tooltip)
	local data = Settings.CreateSettingInitializerData(setting, nil, tooltip);
	data.buttonText = buttonText;
	data.OnButtonClick = buttonClick;
	data.OnEvaluateState = evaluateState;
	data.clickRequiresSet = clickRequiresSet;

	local initializer = Settings.CreateSettingInitializer("SettingsCheckboxWithButtonControlTemplate", data);
	initializer:AddSearchTags(buttonText);

	return initializer;
end

SettingsCheckboxWithButtonControlMixin = CreateFromMixins(SettingsControlMixin, SettingsCheckboxNarrationContextMixin, SettingsCheckboxPartMixin, SettingsButtonPartMixin, SettingsEvaluateOnValueChangedMixin);

function SettingsCheckboxWithButtonControlMixin:OnLoad()
	SettingsControlMixin.OnLoad(self);

	self:CreateCheckbox();

	self:CreateButton();
	self.Button:SetPoint("LEFT", self.Checkbox, "RIGHT", 5, 0);

	Mixin(self.Button, SettingsButtonNarrationContextMixin, NarrationSkipTooltipsMixin);
end

function SettingsCheckboxWithButtonControlMixin:Init(initializer)
	SettingsControlMixin.Init(self, initializer);

	local setting = self:GetSetting();
	local checkboxInitTooltip = GenerateClosure(initializer.InitTooltip, initializer);

	self:InitCheckbox(setting:GetValue(), checkboxInitTooltip);

	self.Button:SetText(self:EvaluateName());
	self.Button:SetScript("OnClick", self.data.OnButtonClick);

	self:EvaluateState();
	self:SetSmartNavPart(self.Checkbox, true);
	self:SetSmartNavCompanion(self.Checkbox, self.Button);
end

function SettingsCheckboxWithButtonControlMixin:Release()
	self:ReleaseCheckbox();
	self:ReleaseButton();
	SettingsControlMixin.Release(self);
end

function SettingsCheckboxWithButtonControlMixin:SetButtonState(enabled)
	self.Button:SetEnabled(enabled);

	if enabled then
		SmartNavigation_ClearIgnoreStatus(self.Button);
		SmartNavigation_AddJumpNavigationOverride(self.Checkbox, SMART_NAV_INPUT_DIRECTION.RIGHT, self.Button);
	else
		SmartNavigation_MarkFrameIgnored(self.Button);
		SmartNavigation_AddIgnoreInputNavigationOverride(self.Checkbox, SMART_NAV_INPUT_DIRECTION.RIGHT);
	end
end

function SettingsCheckboxWithButtonControlMixin:ApplyEnabledState(enabled)
	self.Checkbox:SetEnabled(enabled);

	-- User provided callback
	if (self.data.OnEvaluateState ~= nil) then
		self.data.OnEvaluateState(self);
	end

	self.Button:SetText(self:EvaluateName());
	self:SetButtonState(self:EvaluateCompanionEnabled(enabled));
end
