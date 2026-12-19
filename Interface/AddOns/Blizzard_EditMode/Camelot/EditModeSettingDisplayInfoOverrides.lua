for system, systemDisplayInfo in pairs(EditModeSettingDisplayInfoManager.systemSettingDisplayInfo) do
	if system == Enum.EditModeSystem.UnitFrame then
		for _, settingDisplayInfo in ipairs(systemDisplayInfo) do
			if settingDisplayInfo.setting == Enum.EditModeUnitFrameSetting.ViewRaidSize then
				local optionsOverride = {
					{ value = Enum.ViewRaidSize.Ten, text = "10" },
					{ value = Enum.ViewRaidSize.Twenty, text = "20" },
					{ value = Enum.ViewRaidSize.Forty, text = "40" },
				};
				settingDisplayInfo.options = optionsOverride;

				settingDisplayInfo.ConvertValue = function(self, value, forDisplay)
					if value == Enum.ViewRaidSize.TwentyFive then
						return Enum.ViewRaidSize.Twenty;
					end
					return value;
				end;
			end
		end
	end
end
