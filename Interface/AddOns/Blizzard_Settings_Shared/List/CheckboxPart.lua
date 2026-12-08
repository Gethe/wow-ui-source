-- Checkbox part of a row. The row must have a Tooltip child and creates the checkbox in OnLoad with CreateCheckbox.
-- Unlike the other parts, the checkbox always sits at the start of the row, so it is anchored here instead of by the row.
SettingsCheckboxPartMixin = {};

-- Rows that own a checkbox and edit a single setting use the default accessor. Multi-setting rows override GetCheckboxSetting.
function SettingsCheckboxPartMixin:GetCheckboxSetting()
	return self:GetSetting();
end

function SettingsCheckboxPartMixin:CreateCheckbox()
	self.Checkbox = CreateFrame("CheckButton", nil, self, "SettingsCheckboxTemplate");
	self.Checkbox:SetPoint("LEFT", self, "CENTER", -80, 0);

	Mixin(self.Checkbox, NarrationForwardToParentMixin);
	Mixin(self.Tooltip, NarrationForwardToParentMixin);

	self.Tooltip:SetScript("OnMouseUp", function()
		if self.Checkbox:IsEnabled() then
			self.Checkbox:Click();
		end
	end);
end

function SettingsCheckboxPartMixin:InitCheckbox(value, initTooltip)
	self.Checkbox:Init(value, initTooltip);
	self.cbrHandles:RegisterCallback(self.Checkbox, SettingsCheckboxMixin.Event.OnValueChanged, self.OnCheckboxValueChanged, self);
end

function SettingsCheckboxPartMixin:ReleaseCheckbox()
	self.Checkbox:Release();
end

function SettingsCheckboxPartMixin:PlayCheckboxSound(value)
	if value then
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
	else
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF);
	end
end

function SettingsCheckboxPartMixin:SetCheckboxValue(value)
	self.Checkbox:SetChecked(value);
	self:PlayCheckboxSound(value);
end

-- Single-setting rows apply their setting's value to the checkbox. Multi-setting rows update their checkbox through OnCheckboxSettingValueChanged.
function SettingsCheckboxPartMixin:SetValue(value)
	self:SetCheckboxValue(value);
end

-- Returns whether the value was applied to the setting.
function SettingsCheckboxPartMixin:OnCheckboxValueChanged(value)
	if self:ShouldInterceptSetting(value) then
		self.Checkbox:SetChecked(not value);
		return false;
	end

	self:GetCheckboxSetting():SetValue(value);
	return true;
end

-- For rows where the checkbox setting is not the row's single setting, so the generic OnSettingValueChanged does not apply.
function SettingsCheckboxPartMixin:OnCheckboxSettingValueChanged(setting, value)
	self.Checkbox:SetValue(value);
	self:EvaluateState();
end

-- For a part beside the checkbox (button, color swatch) that can only be used once the checkbox setting is, or is not, set.
function SettingsCheckboxPartMixin:EvaluateCompanionEnabled(enabled)
	if not enabled then
		return false;
	end

	local data = self.data;
	if not data.clickRequiresSet then
		return true;
	end

	local requiredValue = not data.invertClickRequiresSet;
	return self:GetCheckboxSetting():GetValue() == requiredValue;
end
