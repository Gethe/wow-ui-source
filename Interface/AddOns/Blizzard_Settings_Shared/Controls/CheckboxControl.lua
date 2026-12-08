SettingsCheckboxControlMixin = CreateFromMixins(SettingsControlMixin, SettingsCheckboxNarrationContextMixin, SettingsCheckboxPartMixin);

function SettingsCheckboxControlMixin:OnLoad()
	SettingsControlMixin.OnLoad(self);

	self:CreateCheckbox();
end

function SettingsCheckboxControlMixin:Init(initializer)
	SettingsControlMixin.Init(self, initializer);

	local setting = self:GetSetting();
	local options = initializer:GetOptions();
	local checkboxInitTooltip = Settings.CreateOptionsInitTooltip(setting, initializer:GetName(), initializer:GetTooltip(), options);

	self:InitCheckbox(setting:GetValue(), checkboxInitTooltip);

	self:EvaluateState();
	self:SetSmartNavPart(self.Checkbox);
end

function SettingsCheckboxControlMixin:Release()
	self:ReleaseCheckbox();
	SettingsControlMixin.Release(self);
end

-- Options that are disabled for the current value lock the checkbox.
function SettingsCheckboxControlMixin:IsLockedByOption()
	local options = self:GetElementData():GetOptions();
	if not options then
		return false;
	end

	local optionData = type(options) == "function" and options() or options;
	local value = self:GetSetting():GetValue();
	for index, option in ipairs(optionData) do
		if option.disabled and option.value ~= value then
			return true;
		end
	end

	return false;
end

function SettingsCheckboxControlMixin:IsEnabled()
	return SettingsControlMixin.IsEnabled(self) and not self:IsLockedByOption();
end

function SettingsCheckboxControlMixin:ApplyEnabledState(enabled)
	self.Checkbox:SetEnabled(enabled);
end
