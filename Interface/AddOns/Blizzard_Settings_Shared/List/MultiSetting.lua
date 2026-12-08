-- For rows built from several settings stored in initializer.data (cbSetting, sliderSetting, dropdownSetting) instead of a single data.setting.
-- Must be mixed in after the part mixins so that it overrides their single-setting accessors.
SettingsMultiSettingMixin = {};

-- Data shared by the checkbox + slider and checkbox + dropdown initializers.
function CreateSettingsCheckboxCompositeData(cbSetting, cbLabel, cbTooltip, newTagID)
	return
	{
		name = cbLabel,
		tooltip = cbTooltip,
		cbSetting = cbSetting,
		cbLabel = cbLabel,
		cbTooltip = cbTooltip,
		newTagID = newTagID,
	};
end

function SettingsMultiSettingMixin:GetCheckboxSetting()
	return self:GetElementData().data.cbSetting;
end

function SettingsMultiSettingMixin:GetSliderSetting()
	return self:GetElementData().data.sliderSetting;
end

function SettingsMultiSettingMixin:GetDropdownSetting()
	return self:GetElementData().data.dropdownSetting;
end

function SettingsMultiSettingMixin:GetDropdownOptions()
	return self:GetElementData().data.dropdownOptions;
end

function SettingsMultiSettingMixin:GetSettings()
	local data = self:GetElementData().data;
	return {data.cbSetting, data.sliderSetting or data.dropdownSetting};
end

function SettingsMultiSettingMixin:OnCheckboxValueChanged(value)
	if not SettingsCheckboxPartMixin.OnCheckboxValueChanged(self, value) then
		return;
	end

	self:PlayCheckboxSound(value);
	self:EvaluateState();
end

-- Narrates the description stored under dataKey for a part whose parent narrates a different description.
function SettingsMultiSettingMixin:SetPartNarrationDescription(part, dataKey)
	part.NarrationGetDescription = function()
		local initializer = self:GetElementData();
		if not initializer or not initializer.data then
			return nil;
		end

		return initializer.data[dataKey];
	end;
end
