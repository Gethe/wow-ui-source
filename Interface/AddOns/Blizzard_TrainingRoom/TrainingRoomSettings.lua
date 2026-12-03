local TRAINING_ROOM_SETTINGS_PANEL_EVENTS = {
	"GROUP_ROSTER_UPDATE",
	"PARTY_LEADER_CHANGED",
	"INSTANCE_BOOT_START",
	"INSTANCE_BOOT_STOP",
};

local FIGHT_STYLE = {
	Stacked = 0,
	Spread = 1,
};

local BLOODLUST_TIMING = {
	Off = 0,
	StartOfEncounter = 1,
	ExecutePhase = 2,
};

local DUMMY_COUNT_OPTIONS = { 1, 2, 3, 5, 8 };
local DURATION_OPTIONS_MINUTES = { 2, 5 };

-- Treat an item level of 0 as no override.
local NO_ITEM_LEVEL_OVERRIDE = 0;
local ITEM_LEVEL_STEP = 1;
-- Slider changes are coalesced because the client throttles item level requests.
local ITEM_LEVEL_SEND_DELAY_SECONDS = 0.25;

local function GetFightStyleOptions()
	return {
		{ value = FIGHT_STYLE.Stacked, label = TRAINING_ROOM_FIGHT_STYLE_STACKED, tooltip = TRAINING_ROOM_FIGHT_STYLE_STACKED_TOOLTIP },
		{ value = FIGHT_STYLE.Spread, label = TRAINING_ROOM_FIGHT_STYLE_SPREAD, tooltip = TRAINING_ROOM_FIGHT_STYLE_SPREAD_TOOLTIP },
	};
end

local function GetBloodlustOptions()
	return {
		{ value = BLOODLUST_TIMING.Off, label = TRAINING_ROOM_BLOODLUST_OFF, tooltip = TRAINING_ROOM_BLOODLUST_OFF_TOOLTIP },
		{ value = BLOODLUST_TIMING.StartOfEncounter, label = TRAINING_ROOM_BLOODLUST_START_OF_ENCOUNTER, tooltip = TRAINING_ROOM_BLOODLUST_START_OF_ENCOUNTER_TOOLTIP },
		{ value = BLOODLUST_TIMING.ExecutePhase, label = TRAINING_ROOM_BLOODLUST_EXECUTE_PHASE, tooltip = TRAINING_ROOM_BLOODLUST_EXECUTE_PHASE_TOOLTIP },
	};
end

local function FormatMinutes(value)
	local roundedValue = Round(value);
	return TRAINING_ROOM_DURATION_MINUTES_FORMAT:format(roundedValue);
end

local function IdentityValue(value)
	return value;
end

local TrainingRoomSettingMixin = {};

function TrainingRoomSettingMixin:Init(name, getValue, setValue)
	self.name = name;
	self.getValue = getValue;
	self.setValue = setValue;
	self.valueChangedCallbacks = {};
end

function TrainingRoomSettingMixin:GetName()
	return self.name;
end

function TrainingRoomSettingMixin:GetValue()
	return self.getValue();
end

function TrainingRoomSettingMixin:SetValue(value)
	if self.getValue() ~= value then
		self.setValue(value);
	end
	self:NotifyUpdate();
end

function TrainingRoomSettingMixin:AddValueChangedCallback(callback)
	table.insert(self.valueChangedCallbacks, callback);
end

function TrainingRoomSettingMixin:NotifyUpdate()
	local value = self.getValue();
	for _, callback in ipairs(self.valueChangedCallbacks) do
		callback(value);
	end
end

TrainingRoomSettingsCheckboxMixin = CreateFromMixins(DefaultTooltipMixin);

function TrainingRoomSettingsCheckboxMixin:OnLoad()
	DefaultTooltipMixin.OnLoad(self);
	self.tooltipXOffset = 0;
end

function TrainingRoomSettingsCheckboxMixin:Init(setting, tooltip, parentSettings)
	self.setting = setting;

	self.Label:SetText(setting:GetName());
	self:SetChecked(setting:GetValue());
	self:SetTooltipFunc(function()
		Settings.InitTooltip(setting:GetName(), tooltip);
	end);

	-- Extends the click and hover area over the label.
	local labelPadding = 4;
	self:SetHitRectInsets(0, -(self.Label:GetStringWidth() + labelPadding), 0, 0);

	setting:AddValueChangedCallback(function(value)
		self:SetChecked(value);
	end);

	if parentSettings then
		-- Enabled only while every setting it is nested under is on.
		local function UpdateEnabled()
			local enabled = true;
			for _, parentSetting in ipairs(parentSettings) do
				enabled = enabled and parentSetting:GetValue();
			end

			self:SetControlEnabled(enabled);
		end

		UpdateEnabled();
		for _, parentSetting in ipairs(parentSettings) do
			parentSetting:AddValueChangedCallback(UpdateEnabled);
		end
	end
end

function TrainingRoomSettingsCheckboxMixin:SetControlEnabled(enabled)
	self:SetEnabled(enabled);
	self.Label:SetFontObject(enabled and GameFontHighlightMedium or GameFontDisableMed3);
	self:DesaturateHierarchy(enabled and 0 or 1);
end

function TrainingRoomSettingsCheckboxMixin:OnClick()
	local checked = self:GetChecked();
	PlaySound(checked and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF);
	self.setting:SetValue(checked);
end

TrainingRoomSettingsPanelMixin = {};

function TrainingRoomSettingsPanelMixin:OnLoad()
	FrameUtil.RegisterFrameForEvents(self, TRAINING_ROOM_SETTINGS_PANEL_EVENTS);
	RegisterUIPanel(self, { area = "left", pushable = 1, checkFit = 1 });

	self:SetTitle(TRAINING_ROOM_SETTINGS_PANEL_TITLE);
	self:SetTitleOffsets(34);
	self:SetPortraitToAsset("Interface\\Icons\\Inv_trinket_80_titan01b");
	self:SetPortraitTextureSizeAndOffset(37, -5, 1);

	self.StartEncounterButton:SetScript("OnClick", function()
		C_TrainingRoom.StartTrainingRoomEncounter();
	end);

	self.PlayerEffectsSection.GrantClassBuffsButton:SetScript("OnClick", function()
		C_TrainingRoom.GrantTrainingRoomClassBuffs();
	end);

	self:InitSettingsControls();
end

function TrainingRoomSettingsPanelMixin:OnEvent(_event, ...)
	self:UpdateLeaderControls();
end

function TrainingRoomSettingsPanelMixin:OnShow()
	self:UpdateLeaderControls();
	self:RefreshSettings();
end

function TrainingRoomSettingsPanelMixin:OnHide()
	C_PlayerInteractionManager.ClearInteraction(Enum.PlayerInteractionType.TrainingRoomConsole);
end

function TrainingRoomSettingsPanelMixin:UpdateLeaderControls()
	local canControl = C_TrainingRoom.CanControlTrainingRoomEncounter();
	self.canControl = canControl;
	self.StartEncounterButton:SetEnabled(canControl);
	self.StartEncounterButton:SetDisabledTooltip(TRAINING_ROOM_LEADER_ONLY_TOOLTIP);
	self.LeaderOnlyText:SetShown(not canControl);
	self:UpdateItemLevelControls();
end

function TrainingRoomSettingsPanelMixin:RefreshSettings()
	-- Copied in place because the setting accessors hold on to this table.
	for key, value in pairs(C_TrainingRoom.GetTrainingRoomSettings()) do
		self.settings[key] = value;
	end

	for _, setting in ipairs(self.settingObjects) do
		setting:NotifyUpdate();
	end

	self:RefreshItemLevel();
end

function TrainingRoomSettingsPanelMixin:CreateSetting(key, name)
	local settings = self.settings;

	local function GetValue()
		return settings[key];
	end

	local function SetValue(value)
		settings[key] = value;
		C_TrainingRoom.SetTrainingRoomSettings(settings);
	end

	local setting = CreateAndInitFromMixin(TrainingRoomSettingMixin, name, GetValue, SetValue);
	table.insert(self.settingObjects, setting);
	return setting;
end

function TrainingRoomSettingsPanelMixin:CancelPendingItemLevelSend()
	if self.itemLevelSendTimer then
		self.itemLevelSendTimer:Cancel();
		self.itemLevelSendTimer = nil;
	end
end

function TrainingRoomSettingsPanelMixin:SendItemLevel()
	self:CancelPendingItemLevelSend();

	local itemLevel = self.itemLevelEnabled and self.itemLevelValue or NO_ITEM_LEVEL_OVERRIDE;
	C_TrainingRoom.SetTrainingRoomItemLevel(itemLevel);
end

function TrainingRoomSettingsPanelMixin:QueueItemLevelSend()
	if self.refreshingItemLevel then
		return;
	end

	self:CancelPendingItemLevelSend();

	self.itemLevelSendTimer = C_Timer.NewTimer(ITEM_LEVEL_SEND_DELAY_SECONDS, function()
		self.itemLevelSendTimer = nil;
		self:SendItemLevel();
	end);
end

function TrainingRoomSettingsPanelMixin:CreateItemLevelSettings()
	local function GetEnabled()
		return self.itemLevelEnabled;
	end

	local function SetEnabled(value)
		self.itemLevelEnabled = value;
		self:SendItemLevel();
	end

	local function GetValue()
		return self.itemLevelValue;
	end

	local function SetValue(value)
		self.itemLevelValue = value;

		if self.itemLevelEnabled then
			self:QueueItemLevelSend();
		end
	end

	self.itemLevelEnabledSetting = CreateAndInitFromMixin(TrainingRoomSettingMixin, TRAINING_ROOM_ENABLE_MAX_ITEM_LEVEL, GetEnabled, SetEnabled);
	self.itemLevelValueSetting = CreateAndInitFromMixin(TrainingRoomSettingMixin, TRAINING_ROOM_ITEM_LEVEL, GetValue, SetValue);
end

function TrainingRoomSettingsPanelMixin:RefreshItemLevel()
	local range = C_TrainingRoom.GetTrainingRoomItemLevelRange();
	local serverItemLevel = C_TrainingRoom.GetTrainingRoomItemLevel();
	self.hasItemLevelRange = range.maxItemLevel > range.minItemLevel;

	-- A pending send would overwrite the server state being mirrored here.
	self:CancelPendingItemLevelSend();

	-- Must be set before InitSliderRange, which re-fires the slider's OnValueChanged and would queue a send.
	self.refreshingItemLevel = true;

	self.itemLevelEnabled = serverItemLevel ~= NO_ITEM_LEVEL_OVERRIDE;

	if self.hasItemLevelRange then
		local itemLevel = self.itemLevelEnabled and serverItemLevel or self.itemLevelValue or range.maxItemLevel;
		self.itemLevelValue = Clamp(itemLevel, range.minItemLevel, range.maxItemLevel);
		self:InitSliderRange(self.PlayerEffectsSection.ItemLevelSlider, self.itemLevelValue, range.minItemLevel, range.maxItemLevel, ITEM_LEVEL_STEP);
		self.itemLevelValueSetting:NotifyUpdate();
	end

	self.itemLevelEnabledSetting:NotifyUpdate();

	self.refreshingItemLevel = false;

	self:UpdateItemLevelControls();
end

function TrainingRoomSettingsPanelMixin:UpdateItemLevelControls()
	local section = self.PlayerEffectsSection;
	local canEdit = self.hasItemLevelRange and self.canControl;
	section.EnableItemLevelCheckbox:SetControlEnabled(canEdit);
	section.ItemLevelSlider:SetEnabled(canEdit and self.itemLevelEnabled);
end

function TrainingRoomSettingsPanelMixin:GetDummyCountOptions()
	return CopyTable(DUMMY_COUNT_OPTIONS);
end

function TrainingRoomSettingsPanelMixin:GetDurationOptionsMinutes()
	return CopyTable(DURATION_OPTIONS_MINUTES);
end

function TrainingRoomSettingsPanelMixin:InitSettingsControls()
	self.settings = C_TrainingRoom.GetTrainingRoomSettings();
	self.settingObjects = {};
	self.itemLevelEnabled = false;
	self.hasItemLevelRange = false;
	self.canControl = false;

	local encounterSection = self.EncounterSection;

	local numDummies = self:CreateSetting("numDummies", TRAINING_ROOM_NUMBER_OF_DUMMIES);
	local dummyCountOptions = self:GetDummyCountOptions();
	self:InitDiscreteSlider(encounterSection.DummyCountSlider, numDummies, TRAINING_ROOM_NUMBER_OF_DUMMIES_TOOLTIP, dummyCountOptions);

	local duration = self:CreateSetting("duration", TRAINING_ROOM_DURATION);
	local durationOptions = self:GetDurationOptionsMinutes();
	self:InitDiscreteSlider(encounterSection.DurationSlider, duration, TRAINING_ROOM_DURATION_TOOLTIP, durationOptions, FormatMinutes);

	local fightStyle = self:CreateSetting("fightStyle", TRAINING_ROOM_FIGHT_STYLE);
	self:InitDropdown(encounterSection.FightStyleDropdown, fightStyle, TRAINING_ROOM_FIGHT_STYLE_TOOLTIP, GetFightStyleOptions);

	local attackHighestThreat = self:CreateSetting("attackHighestThreat", TRAINING_ROOM_ATTACK_HIGHEST_THREAT);
	encounterSection.AttackHighestThreatCheckbox:Init(attackHighestThreat, TRAINING_ROOM_ATTACK_HIGHEST_THREAT_TOOLTIP);

	local enableBossDummy = self:CreateSetting("enableBossDummy", TRAINING_ROOM_ENABLE_BOSS_DUMMY);
	local bossDummyParents = { attackHighestThreat };
	encounterSection.EnableBossDummyCheckbox:Init(enableBossDummy, TRAINING_ROOM_ENABLE_BOSS_DUMMY_TOOLTIP, bossDummyParents);

	local periodicHighDamageStrike = self:CreateSetting("periodicHighDamageStrike", TRAINING_ROOM_PERIODIC_HIGH_DAMAGE_STRIKE);
	local periodicHighDamageStrikeParents = { attackHighestThreat, enableBossDummy };
	encounterSection.PeriodicHighDamageStrikeCheckbox:Init(periodicHighDamageStrike, TRAINING_ROOM_PERIODIC_HIGH_DAMAGE_STRIKE_TOOLTIP, periodicHighDamageStrikeParents);

	local periodicRaidDamage = self:CreateSetting("periodicRaidDamage", TRAINING_ROOM_PERIODIC_RAID_DAMAGE);
	encounterSection.PeriodicRaidDamageCheckbox:Init(periodicRaidDamage, TRAINING_ROOM_PERIODIC_RAID_DAMAGE_TOOLTIP);

	local playerEffectsSection = self.PlayerEffectsSection;

	local bloodLustStyle = self:CreateSetting("bloodLustStyle", TRAINING_ROOM_BLOODLUST);
	self:InitDropdown(playerEffectsSection.BloodlustDropdown, bloodLustStyle, TRAINING_ROOM_BLOODLUST_TOOLTIP, GetBloodlustOptions);

	local raidDebuffs = self:CreateSetting("raidDebuffs", TRAINING_ROOM_RAID_DEBUFFS);
	playerEffectsSection.RaidDebuffsCheckbox:Init(raidDebuffs, TRAINING_ROOM_RAID_DEBUFFS_TOOLTIP);

	self:CreateItemLevelSettings();
	playerEffectsSection.EnableItemLevelCheckbox:Init(self.itemLevelEnabledSetting, TRAINING_ROOM_ITEM_LEVEL_TOOLTIP);
	self.itemLevelEnabledSetting:AddValueChangedCallback(function()
		self:UpdateItemLevelControls();
	end);

	-- The range comes from the server, so the slider is initialized on refresh.
	self:InitSliderControl(playerEffectsSection.ItemLevelSlider, self.itemLevelValueSetting, TRAINING_ROOM_ITEM_LEVEL_TOOLTIP, ITEM_LEVEL_STEP);
	local sliderEnabled = false;
	playerEffectsSection.ItemLevelSlider:SetEnabled(sliderEnabled);
end

function TrainingRoomSettingsPanelMixin:InitSliderRange(slider, initialValue, minValue, maxValue, step, valueFormatter)
	local options = Settings.CreateSliderOptions(minValue, maxValue, step);
	options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Left, valueFormatter);

	slider.LeftText:SetFontObject(GameFontNormalMed3);
	slider:Init(initialValue, options.minValue, options.maxValue, options.steps, options.formatters);
end

-- The slider position is the 1-based index into values, so uneven option sets still get even steps.
function TrainingRoomSettingsPanelMixin:InitDiscreteSlider(slider, setting, tooltip, values, valueFormatter)
	local function ToIndex(value)
		local nearestIndex = 1;
		for index, optionValue in ipairs(values) do
			if math.abs(optionValue - value) < math.abs(values[nearestIndex] - value) then
				nearestIndex = index;
			end
		end
		return nearestIndex;
	end

	local function FormatIndex(index)
		local value = values[Round(index)];
		return valueFormatter and valueFormatter(value) or tostring(value);
	end

	local function FromIndex(index)
		return values[index];
	end

	local minIndex, step = 1, 1;
	local maxIndex = #values;
	local initialValue = setting:GetValue();
	local initialIndex = ToIndex(initialValue);
	self:InitSliderRange(slider, initialIndex, minIndex, maxIndex, step, FormatIndex);
	self:InitSliderControl(slider, setting, tooltip, step, ToIndex, FromIndex);

	-- An unsupported value only moves the slider display, so the setting itself is snapped to the nearest option.
	local function SnapToNearestOption()
		local value = setting:GetValue();
		local nearestIndex = ToIndex(value);
		local nearestValue = FromIndex(nearestIndex);
		if value ~= nearestValue then
			setting:SetValue(nearestValue);
		end
	end

	SnapToNearestOption();
	setting:AddValueChangedCallback(SnapToNearestOption);
end

function TrainingRoomSettingsPanelMixin:InitSliderControl(slider, setting, tooltip, step, toSliderValue, fromSliderValue)
	toSliderValue = toSliderValue or IdentityValue;
	fromSliderValue = fromSliderValue or IdentityValue;

	Mixin(slider.Slider, DefaultTooltipMixin);
	slider.Slider:InitDefaultTooltipScriptHandlers();
	slider.Slider:SetCustomTooltipAnchoring(slider.Slider, "ANCHOR_RIGHT", 20, 0);
	slider.Slider:SetTooltipFunc(function()
		Settings.InitTooltip(setting:GetName(), tooltip);
	end);

	slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_owner, value)
		local roundedValue = RoundToNearestMultiple(value, step);
		local settingValue = fromSliderValue(roundedValue);
		setting:SetValue(settingValue);
	end, self);

	setting:AddValueChangedCallback(function(value)
		local sliderValue = toSliderValue(value);
		slider:SetValue(sliderValue);
	end);
end

function TrainingRoomSettingsPanelMixin:InitDropdown(dropdown, setting, tooltip, getOptions)
	Mixin(dropdown, DefaultTooltipMixin);

	dropdown:SetupMenu(function(_dropdown, rootDescription)
		local function IsSelected(option)
			return setting:GetValue() == option.value;
		end

		local function SetSelected(option)
			setting:SetValue(option.value);
		end

		for _, option in ipairs(getOptions()) do
			rootDescription:CreateHighlightRadio(option.label, IsSelected, SetSelected, option);
		end
	end);

	dropdown:SetTooltipFunc(function()
		Settings.InitTooltip(setting:GetName(), tooltip);

		for _, option in ipairs(getOptions()) do
			GameTooltip_AddBlankLineToTooltip(SettingsTooltip);
			local label = HIGHLIGHT_FONT_COLOR:WrapTextInColorCode(option.label);
			local description = NORMAL_FONT_COLOR:WrapTextInColorCode(option.tooltip);
			GameTooltip_AddDisabledLine(SettingsTooltip, string.format("%s: %s", label, description));
		end
	end);
	dropdown:SetDefaultTooltipAnchors();

	dropdown:SetScript("OnEnter", function()
		ButtonStateBehaviorMixin.OnEnter(dropdown);
		DefaultTooltipMixin.OnEnter(dropdown);
	end);

	dropdown:SetScript("OnLeave", function()
		ButtonStateBehaviorMixin.OnLeave(dropdown);
		DefaultTooltipMixin.OnLeave(dropdown);
	end);

	setting:AddValueChangedCallback(function()
		dropdown:GenerateMenu();
	end);
end
