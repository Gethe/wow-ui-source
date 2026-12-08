SettingsControlMixin = CreateFromMixins(SettingsListElementMixin);

function SettingsControlMixin:Init(initializer)
	SettingsListElementMixin.Init(self, initializer);
	self.cbrHandles:SetOnValueChangedCallback(self:GetSetting():GetVariable(), self.OnSettingValueChanged, self);
end

-- Some custom control types have their own settings definitions that may need to be
-- exposed for determining if they have the KioskProtected flag set, so this may be
-- overwritten. However for most control types, this is will only refer a singular
-- setting in the data table.
function SettingsControlMixin:GetSettings()
	local setting = self:GetSetting();
	if setting then
		return {setting};
	end
	return nil;
end

function SettingsControlMixin:GetSetting()
	return self.data.setting;
end

function SettingsControlMixin:SetValue(value)
	-- Implement in derived
end

function SettingsControlMixin:OnSettingValueChanged(setting, value)
	self:SetValue(value);
end

-- For controls whose enabled state depends on the value of their setting.
SettingsEvaluateOnValueChangedMixin = {};

function SettingsEvaluateOnValueChangedMixin:OnSettingValueChanged(setting, value)
	SettingsControlMixin.OnSettingValueChanged(self, setting, value);
	self:EvaluateState();
end
