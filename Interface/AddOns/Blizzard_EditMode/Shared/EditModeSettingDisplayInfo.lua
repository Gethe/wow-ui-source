EditModeSettingDisplayInfoManager = {};

local function ShowAsPercentage(value)
	local roundToNearestInteger = true;
	return FormatPercentage(value / 100, roundToNearestInteger);
end

local function ConvertValueDefault(self, value, forDisplay)
	if forDisplay then
		return self:ClampValue((value * self.stepSize) + self.minValue);
	else
		return (value - self.minValue) / self.stepSize;
	end
end

local function ConvertValueDiffFromMin(self, value, forDisplay)
	if forDisplay then
		return self:ClampValue(value + self.minValue);
	else
		return value - self.minValue;
	end
end

-- Create display only setting enum values
-- These are purely used for display. Changing their values may result in other settings values changing. Used for composite settings like ones made up of multiple other hidden settings.
do
	local highestValue = TableUtil.GetHighestNumericalValueInTable(Enum.EditModeChatFrameSetting);
	Enum.EditModeChatFrameDisplayOnlySetting = {};
	Enum.EditModeChatFrameDisplayOnlySetting.Width = highestValue + 1;
	Enum.EditModeChatFrameDisplayOnlySetting.Height = highestValue + 2;
end

-- The ordering of the setting display info tables in here affects the order settings show in the system setting dialog
EditModeSettingDisplayInfoManager.systemSettingDisplayInfo = {
	-- Action Bar Settings
	[Enum.EditModeSystem.ActionBar] =
	{
		-- Orientation
		{
			setting = Enum.EditModeActionBarSetting.Orientation,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_ORIENTATION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.ActionBarOrientation.Horizontal, text = HUD_EDIT_MODE_SETTING_ACTION_BAR_ORIENTATION_HORIZONTAL},
				{value = Enum.ActionBarOrientation.Vertical, text = HUD_EDIT_MODE_SETTING_ACTION_BAR_ORIENTATION_VERTICAL},
			},
		},

		-- Num Rows/Columns
		{
			setting = Enum.EditModeActionBarSetting.NumRows,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_NUM_ROWS,
			altName = HUD_EDIT_MODE_SETTING_ACTION_BAR_NUM_COLUMNS,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 1,
			maxValue = 4,
		},

		-- Num Icons
		{
			setting = Enum.EditModeActionBarSetting.NumIcons,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_NUM_ICONS,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 6,
			maxValue = 12,
		},

		-- Icon Size
		{
			setting = Enum.EditModeActionBarSetting.IconSize,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_ICON_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- Icon Padding
		{
			setting = Enum.EditModeActionBarSetting.IconPadding,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_ICON_PADDING,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 2,
			maxValue = 10,
			stepSize = 1,
		},

		-- Visible Setting
		{
			setting = Enum.EditModeActionBarSetting.VisibleSetting,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_VISIBLE_SETTING,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.ActionBarVisibleSetting.Always, text = HUD_EDIT_MODE_SETTING_ACTION_BAR_VISIBLE_SETTING_ALWAYS},
				{value = Enum.ActionBarVisibleSetting.InCombat, text = HUD_EDIT_MODE_SETTING_ACTION_BAR_VISIBLE_SETTING_IN_COMBAT},
				{value = Enum.ActionBarVisibleSetting.OutOfCombat, text = HUD_EDIT_MODE_SETTING_ACTION_BAR_VISIBLE_SETTING_OUT_OF_COMBAT},
				{value = Enum.ActionBarVisibleSetting.Hidden, text = HUD_EDIT_MODE_SETTING_ACTION_BAR_VISIBLE_SETTING_HIDDEN},
			},
		},

		-- Always Show Buttons
		{
			setting = Enum.EditModeActionBarSetting.AlwaysShowButtons,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_ALWAYS_SHOW_BUTTONS,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Bar Art Visible Setting
		{
			setting = Enum.EditModeActionBarSetting.HideBarArt,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_HIDE_BAR_ART,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Bar Scrolling Visible Setting
		{
			setting = Enum.EditModeActionBarSetting.HideBarScrolling,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_HIDE_BAR_SCROLLING,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Customize Flyouts
		{
			setting = Enum.EditModeActionBarSetting.CustomizeFlyouts,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_CUSTOMIZE_FLYOUTS,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Divider
		{
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_FLYOUTS,
			type = Enum.EditModeSettingDisplayType.Divider,
			dividerVisibilitySetting = Enum.EditModeActionBarSetting.CustomizeFlyouts,
		},

		-- Flyouts, Orientation
		{
			setting = Enum.EditModeActionBarSetting.FlyoutOrientation,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_FLYOUTS_ORIENTATION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.ActionBarFlyoutOrientation.Horizontal, text = HUD_EDIT_MODE_SETTING_ACTION_BAR_FLYOUTS_ORIENTATION_HORIZONTAL},
				{value = Enum.ActionBarFlyoutOrientation.Vertical, text = HUD_EDIT_MODE_SETTING_ACTION_BAR_FLYOUTS_ORIENTATION_VERTICAL},
			},
		},

		-- Flyouts, Stride Setting
		{
			setting = Enum.EditModeActionBarSetting.FlyoutsStride,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_FLYOUTS_STRIDE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 1,
			maxValue = 25,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
		},

		-- Flyouts, Icon Size
		{
			setting = Enum.EditModeActionBarSetting.FlyoutsIconSize,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_FLYOUTS_ICON_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 70,
			maxValue = 200,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- Flyouts, Icon Padding
		{
			setting = Enum.EditModeActionBarSetting.FlyoutsIconPadding,
			name = HUD_EDIT_MODE_SETTING_ACTION_BAR_FLYOUTS_ICON_PADDING,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 2,
			maxValue = 10,
			stepSize = 1,
		},
	},

	[Enum.EditModeSystem.Minimap] =
	{
		-- Header Underneath
		{
			setting = Enum.EditModeMinimapSetting.HeaderUnderneath,
			name = HUD_EDIT_MODE_SETTING_MINIMAP_HEADER_UNDERNEATH,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Rotate Minimap
		{
			setting = Enum.EditModeMinimapSetting.RotateMinimap,
			name = HUD_EDIT_MODE_SETTING_MINIMAP_ROTATE_MINIMAP,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Size
		{
			setting = Enum.EditModeMinimapSetting.Size,
			name = HUD_EDIT_MODE_SETTING_MINIMAP_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- Icon Scale
		{
			setting = Enum.EditModeMinimapSetting.IconScale,
			name = HUD_EDIT_MODE_SETTING_MINIMAP_ICON_SCALE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},
	},

	-- Cast Bar Settings
	[Enum.EditModeSystem.CastBar] =
	{
		-- Bar Size
		{
			setting = Enum.EditModeCastBarSetting.BarSize,
			name = HUD_EDIT_MODE_SETTING_CAST_BAR_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 100,
			maxValue = 150,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- Lock To Player Frame
		{
			setting = Enum.EditModeCastBarSetting.LockToPlayerFrame,
			name = HUD_EDIT_MODE_SETTING_CAST_BAR_LOCK_TO_PLAYER_FRAME,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Show Cast Time
		{
			setting = Enum.EditModeCastBarSetting.ShowCastTime,
			name = HUD_EDIT_MODE_SETTING_CAST_BAR_SHOW_CAST_TIME,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},
	},

	-- Unit Frame Settings
	[Enum.EditModeSystem.UnitFrame] =
	{
		-- Cast Bar Underneath
		{
			setting = Enum.EditModeUnitFrameSetting.CastBarUnderneath,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_CAST_BAR_UNDERNEATH,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Use Larger Frame
		{
			setting = Enum.EditModeUnitFrameSetting.UseLargerFrame,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_USE_LARGER_FRAME,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Buffs On Top
		{
			setting = Enum.EditModeUnitFrameSetting.BuffsOnTop,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_BUFFS_ON_TOP,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Use Raid Style Party Frames
		{
			setting = Enum.EditModeUnitFrameSetting.UseRaidStylePartyFrames,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_RAID_STYLE_PARTY_FRAMES,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Show Party Frame Background
		{
			setting = Enum.EditModeUnitFrameSetting.ShowPartyFrameBackground,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_SHOW_PARTY_FRAME_BACKGROUND,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- CastBarOnSide
		{
			setting = Enum.EditModeUnitFrameSetting.CastBarOnSide,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_CAST_BAR_ON_SIDE,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Use Horizontal Layout
		{
			setting = Enum.EditModeUnitFrameSetting.UseHorizontalLayout,
			name = HUD_EDIT_MODE_SETTING_BOSS_FRAME_USE_HORIZONTAL_LAYOUT,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Orientation
		{
			setting = Enum.EditModeUnitFrameSetting.Orientation,
			name = HUD_EDIT_MODE_SETTING_BOSS_FRAME_ORIENTATION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.BossFrameOrientation.Horizontal, text = HUD_EDIT_MODE_SETTING_BOSS_FRAME_ORIENTATION_HORIZONTAL},
				{value = Enum.BossFrameOrientation.Vertical, text = HUD_EDIT_MODE_SETTING_BOSS_FRAME_ORIENTATION_VERTICAL},
			},
		},

		-- Grow Direction
		{
			setting = Enum.EditModeUnitFrameSetting.GrowDirection,
			name = HUD_EDIT_MODE_SETTING_BOSS_FRAME_GROW_DIRECTION,
			altName = HUD_EDIT_MODE_SETTING_BOSS_FRAME_DIRECTION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.BossFrameGrowDirection.Left, text = HUD_EDIT_MODE_SETTING_BOSS_FRAME_GROW_DIRECTION_LEFT},
				{value = Enum.BossFrameGrowDirection.Center, text = HUD_EDIT_MODE_SETTING_BOSS_FRAME_GROW_DIRECTION_CENTER},
				{value = Enum.BossFrameGrowDirection.Right, text = HUD_EDIT_MODE_SETTING_BOSS_FRAME_GROW_DIRECTION_RIGHT},
				{value = Enum.BossFrameGrowDirection.Up, text = HUD_EDIT_MODE_SETTING_BOSS_FRAME_GROW_DIRECTION_UP},
				{value = Enum.BossFrameGrowDirection.Down, text = HUD_EDIT_MODE_SETTING_BOSS_FRAME_GROW_DIRECTION_DOWN},
			},
		},

		-- ShowCastTime
		-- {
		-- 	setting = Enum.EditModeUnitFrameSetting.ShowCastTime,
		-- 	name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_SHOW_CAST_TIME,
		-- 	type = Enum.EditModeSettingDisplayType.Checkbox,
		-- },

		-- View Raid Size
		{
			setting = Enum.EditModeUnitFrameSetting.ViewRaidSize,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_RAID_SIZE,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.ViewRaidSize.Ten, text = "10"},
				{value = Enum.ViewRaidSize.TwentyFive, text = "25"},
				{value = Enum.ViewRaidSize.Forty, text = "40"},
			},
		},

		-- View Arena Size
		{
			setting = Enum.EditModeUnitFrameSetting.ViewArenaSize,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_VIEW_ARENA_SIZE,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.ViewArenaSize.Two, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_VIEW_ARENA_SIZE_TWO},
				{value = Enum.ViewArenaSize.Three, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_VIEW_ARENA_SIZE_THREE},
			},
		},

		-- Frame Width
		{
			setting = Enum.EditModeUnitFrameSetting.FrameWidth,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_WIDTH,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 72,
			maxValue = 144,
			stepSize = 2,
			ConvertValue = ConvertValueDiffFromMin,
			hideValue = true,
			minText = NARROW,
			maxText = WIDE,
		},

		-- Frame Height
		{
			setting = Enum.EditModeUnitFrameSetting.FrameHeight,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_HEIGHT,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 36,
			maxValue = 72,
			stepSize = 2,
			ConvertValue = ConvertValueDiffFromMin,
			hideValue = true,
			minText = SHORT,
			maxText = TALL,
		},

		-- Raid Group Display Type
		{
			setting = Enum.EditModeUnitFrameSetting.RaidGroupDisplayType,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_GROUPS,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.RaidGroupDisplayType.SeparateGroupsVertical, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_GROUPS_SEPARATE_GROUPS_VERTICAL},
				{value = Enum.RaidGroupDisplayType.SeparateGroupsHorizontal, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_GROUPS_SEPARATE_GROUPS_HORIZONTAL},
				{value = Enum.RaidGroupDisplayType.CombineGroupsVertical, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_GROUPS_COMBINE_GROUPS_VERTICAL},
				{value = Enum.RaidGroupDisplayType.CombineGroupsHorizontal, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_GROUPS_COMBINE_GROUPS_HORIZONTAL},
			},
		},

		-- Sort Players By
		{
			setting = Enum.EditModeUnitFrameSetting.SortPlayersBy,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_SORT_BY,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.SortPlayersBy.Role, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_SORT_BY_SETTING_ROLE},
				{value = Enum.SortPlayersBy.Group, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_SORT_BY_SETTING_GROUP},
				{value = Enum.SortPlayersBy.Alphabetical, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_SORT_BY_SETTING_ALPHABETICAL},
			},
		},

		-- Use Horizontal Groups
		{
			setting = Enum.EditModeUnitFrameSetting.UseHorizontalGroups,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_USE_HORIZONTAL_GROUPS,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Display Border
		{
			setting = Enum.EditModeUnitFrameSetting.DisplayBorder,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_DISPLAY_BORDER,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Row Size
		{
			setting = Enum.EditModeUnitFrameSetting.RowSize,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_ROW_SIZE,
			altName = HUD_EDIT_MODE_SETTING_UNIT_FRAME_COLUMN_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 2,
			maxValue = 10,
			stepSize = 1,
		},

		-- Frame Size
		{
			setting = Enum.EditModeUnitFrameSetting.FrameSize,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_FRAME_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 100,
			maxValue = 200,
			stepSize = 5,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- Aura Organization (how the auras, role icons, name, and dispel types are organized and anchored within the frame)
		{
			setting = Enum.EditModeUnitFrameSetting.AuraOrganizationType,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_AURA_ORGANIZATION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.RaidAuraOrganizationType.Legacy, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_AURA_ORGANIZATION_LEGACY },
				{value = Enum.RaidAuraOrganizationType.BuffsTopDebuffsBottom, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_AURA_ORGANIZATION_BUFFS_TOP },
				{value = Enum.RaidAuraOrganizationType.BuffsRightDebuffsLeft, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_AURA_ORGANIZATION_BUFFS_RIGHT },
			},
			hideSystemSelectionOnInteract = true,
		},

		-- Opacity
		{
			setting = Enum.EditModeUnitFrameSetting.Opacity,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_CONTAINER_OPACITY,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 100,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},

		-- Visibility
		{
			setting = Enum.EditModeUnitFrameSetting.Visibility,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_VISIBILITY,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.EditModeUnitFrameVisibility.Always, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_VISIBILITY_ALWAYS},
				{value = Enum.EditModeUnitFrameVisibility.Hidden, text = HUD_EDIT_MODE_SETTING_UNIT_FRAME_VISIBILITY_HIDDEN},
			},
		},

		-- BigDefensiveIconSize (controls the scale of the larger centered defensive aura icon)
		{
			setting = Enum.EditModeUnitFrameSetting.BigDefensiveIconSize,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_BIGDEFENSIVE_AURA_ICON_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 100,
			stepSize = 5,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},

		-- BuffIconSize (controls the scale of the buff icons)
		{
			setting = Enum.EditModeUnitFrameSetting.BuffIconSize,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_BUFF_AURA_ICON_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},

		-- DebuffIconSize (controls the scale of the aura icons)
		{
			setting = Enum.EditModeUnitFrameSetting.DebuffIconSize,
			name = HUD_EDIT_MODE_SETTING_UNIT_FRAME_AURA_ICON_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},
	},

	[Enum.EditModeSystem.EncounterBar] =
	{

	},

	[Enum.EditModeSystem.ExtraAbilities] =
	{

	},

	[Enum.EditModeSystem.AuraFrame] =
	{
		-- Orientation
		{
			setting = Enum.EditModeAuraFrameSetting.Orientation,
			name = HUD_EDIT_MODE_SETTING_AURA_FRAME_ORIENTATION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.AuraFrameOrientation.Horizontal, text = HUD_EDIT_MODE_SETTING_AURA_FRAME_ORIENTATION_HORIZONTAL},
				{value = Enum.AuraFrameOrientation.Vertical, text = HUD_EDIT_MODE_SETTING_AURA_FRAME_ORIENTATION_VERTICAL},
			},
		},

		-- IconWrap
		{
			setting = Enum.EditModeAuraFrameSetting.IconWrap,
			name = HUD_EDIT_MODE_SETTING_AURA_FRAME_ICON_WRAP,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.AuraFrameIconDirection.Down, text = HUD_EDIT_MODE_SETTING_AURA_FRAME_ICON_WRAP_DOWN},
				{value = Enum.AuraFrameIconDirection.Up, text = HUD_EDIT_MODE_SETTING_AURA_FRAME_ICON_WRAP_UP},
			},
		},

		-- IconDirection
		{
			setting = Enum.EditModeAuraFrameSetting.IconDirection,
			name = HUD_EDIT_MODE_SETTING_AURA_FRAME_ICON_DIRECTION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.AuraFrameIconDirection.Left, text = HUD_EDIT_MODE_SETTING_AURA_FRAME_ICON_DIRECTION_LEFT},
				{value = Enum.AuraFrameIconDirection.Right, text = HUD_EDIT_MODE_SETTING_AURA_FRAME_ICON_DIRECTION_RIGHT},
			},
		},

		-- IconSize
		{
			setting = Enum.EditModeAuraFrameSetting.IconSize,
			name = HUD_EDIT_MODE_SETTING_AURA_FRAME_ICON_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- IconPadding
		{
			setting = Enum.EditModeAuraFrameSetting.IconPadding,
			name = HUD_EDIT_MODE_SETTING_AURA_FRAME_ICON_PADDING,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 5,
			maxValue = 15,
			stepSize = 1,
		},

		-- IconLimit
		{
			setting = Enum.EditModeAuraFrameSetting.IconLimitBuffFrame,
			name = HUD_EDIT_MODE_SETTING_AURA_FRAME_ICON_LIMIT,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 2,
			maxValue = 32,
			stepSize = 1,
		},
		{
			setting = Enum.EditModeAuraFrameSetting.IconLimitDebuffFrame,
			name = HUD_EDIT_MODE_SETTING_AURA_FRAME_ICON_LIMIT,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 1,
			maxValue = 16,
			stepSize = 1,
		},

		-- Opacity
		{
			setting = Enum.EditModeAuraFrameSetting.Opacity,
			name = HUD_EDIT_MODE_SETTING_AURA_FRAME_OPACITY,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 100,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},

		-- Visible Setting
		{
			setting = Enum.EditModeAuraFrameSetting.VisibleSetting,
			name = HUD_EDIT_MODE_SETTING_AURA_FRAME_VISIBLE_SETTING,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.AuraFrameVisibleSetting.Always, text = HUD_EDIT_MODE_SETTING_AURA_FRAME_VISIBLE_SETTING_ALWAYS},
				{value = Enum.AuraFrameVisibleSetting.InCombat, text = HUD_EDIT_MODE_SETTING_AURA_FRAME_VISIBLE_SETTING_IN_COMBAT},
				{value = Enum.AuraFrameVisibleSetting.Hidden, text = HUD_EDIT_MODE_SETTING_AURA_FRAME_VISIBLE_SETTING_HIDDEN},
			},
		},

		-- Show Dispel Type Setting
		{
			setting = Enum.EditModeAuraFrameSetting.ShowDispelType,
			name = HUD_EDIT_MODE_SETTING_AURA_FRAME_SHOW_DISPEL_TYPE,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},
	},

	[Enum.EditModeSystem.TalkingHeadFrame] =
	{
	},

	[Enum.EditModeSystem.ChatFrame] =
	{
		-- Width
		{
			setting = Enum.EditModeChatFrameDisplayOnlySetting.Width,
			name = HUD_EDIT_MODE_SETTING_CHAT_FRAME_WIDTH,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 250,
			maxValue = 800,
			stepSize = 1,

			-- This means that this setting is made up of multiple other sub settings which combine to form this setting's value.
			-- We do this to support more values than we're normally capable of based on data saving limits.
			isCompositeNumberSetting = true,
			compositeNumberHundredsSetting = Enum.EditModeChatFrameSetting.WidthHundreds,
			compositeNumberTensAndOnesSetting = Enum.EditModeChatFrameSetting.WidthTensAndOnes,
		},

		-- Height
		{
			setting = Enum.EditModeChatFrameDisplayOnlySetting.Height,
			name = HUD_EDIT_MODE_SETTING_CHAT_FRAME_HEIGHT,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 120,
			maxValue = 800,
			stepSize = 1,

			-- This means that this setting is made up of multiple other sub settings which combine to form this setting's value.
			-- We do this to support more values than we're normally capable of based on data saving limits.
			isCompositeNumberSetting = true,
			compositeNumberHundredsSetting = Enum.EditModeChatFrameSetting.HeightHundreds,
			compositeNumberTensAndOnesSetting = Enum.EditModeChatFrameSetting.HeightTensAndOnes,
		},
	},

	[Enum.EditModeSystem.VehicleLeaveButton] =
	{
	},

	[Enum.EditModeSystem.LootFrame] =
	{
	},

	[Enum.EditModeSystem.HudTooltip] =
	{
	},

	[Enum.EditModeSystem.ObjectiveTracker] =
	{
		-- Height
		{
			setting = Enum.EditModeObjectiveTrackerSetting.Height,
			name = HUD_EDIT_MODE_SETTING_OBJECTIVE_TRACKER_HEIGHT,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 400,
			maxValue = 1000,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
		},
		-- Opacity
		{
			setting = Enum.EditModeObjectiveTrackerSetting.Opacity,
			name = HUD_EDIT_MODE_SETTING_OBJECTIVE_TRACKER_OPACITY,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 0,
			maxValue = 100,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},
		-- Text Size
		{
			setting = Enum.EditModeObjectiveTrackerSetting.TextSize,
			name = HUD_EDIT_MODE_SETTING_OBJECTIVE_TRACKER_TEXT_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 12,
			maxValue = 20,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			hideSystemSelectionOnInteract = true,
		},
	},

	[Enum.EditModeSystem.MicroMenu] =
	{
		-- Orientation
		{
			setting = Enum.EditModeMicroMenuSetting.Orientation,
			name = HUD_EDIT_MODE_SETTING_MICRO_MENU_ORIENTATION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.MicroMenuOrientation.Horizontal, text = HUD_EDIT_MODE_SETTING_MICRO_MENU_ORIENTATION_HORIZONTAL},
				{value = Enum.MicroMenuOrientation.Vertical, text = HUD_EDIT_MODE_SETTING_MICRO_MENU_ORIENTATION_VERTICAL},
			},
		},

		-- Order
		{
			setting = Enum.EditModeMicroMenuSetting.Order,
			name = HUD_EDIT_MODE_SETTING_MICRO_MENU_ORDER,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.MicroMenuOrder.Default, text = HUD_EDIT_MODE_SETTING_MICRO_MENU_ORDER_DEFAULT},
				{value = Enum.MicroMenuOrder.Reverse, text = HUD_EDIT_MODE_SETTING_MICRO_MENU_ORDER_REVERSE},
			},
		},

		-- Size
		{
			setting = Enum.EditModeMicroMenuSetting.Size,
			name = HUD_EDIT_MODE_SETTING_MICRO_MENU_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 70,
			maxValue = 200,
			stepSize = 5,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},
	},

	[Enum.EditModeSystem.Bags] =
	{
		-- Orientation
		{
			setting = Enum.EditModeBagsSetting.Orientation,
			name = HUD_EDIT_MODE_SETTING_BAGS_ORIENTATION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.BagsOrientation.Horizontal, text = HUD_EDIT_MODE_SETTING_BAGS_ORIENTATION_HORIZONTAL},
				{value = Enum.BagsOrientation.Vertical, text = HUD_EDIT_MODE_SETTING_BAGS_ORIENTATION_VERTICAL},
			},
		},

		-- Direction
		{
			setting = Enum.EditModeBagsSetting.Direction,
			name = HUD_EDIT_MODE_SETTING_BAGS_DIRECTION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.BagsDirection.Left, text = HUD_EDIT_MODE_SETTING_BAGS_DIRECTION_LEFT},
				{value = Enum.BagsDirection.Right, text = HUD_EDIT_MODE_SETTING_BAGS_DIRECTION_RIGHT},
			},
		},

		-- Size
		{
			setting = Enum.EditModeBagsSetting.Size,
			name = HUD_EDIT_MODE_SETTING_BAGS_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 75,
			maxValue = 200,
			stepSize = 5,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- BagSlotPadding
		{
			setting = Enum.EditModeBagsSetting.BagSlotPadding,
			name = HUD_EDIT_MODE_SETTING_BAGS_BAG_SLOT_PADDING,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 2,
			maxValue = 10,
			stepSize = 1,
		},
	},

	[Enum.EditModeSystem.StatusTrackingBar] =
	{
		-- Size
		{
			setting = Enum.EditModeStatusTrackingBarSetting.Size,
			name = HUD_EDIT_MODE_SETTING_STATUS_TACKING_BAR_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 130,
			stepSize = 5,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},
	},

	[Enum.EditModeSystem.DurabilityFrame] =
	{
		-- Size
		{
			setting = Enum.EditModeDurabilityFrameSetting.Size,
			name = HUD_EDIT_MODE_SETTING_DURABILITY_FRAME_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 75,
			maxValue = 200,
			stepSize = 5,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},
	},

	[Enum.EditModeSystem.TimerBars] =
	{
		-- Size
		{
			setting = Enum.EditModeTimerBarsSetting.Size,
			name = HUD_EDIT_MODE_SETTING_TIMER_BARS_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 100,
			maxValue = 150,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},
	},

	[Enum.EditModeSystem.SwingTimer] =
	{
		-- Scale
		{
			setting = Enum.EditModeSwingTimerSetting.Scale,
			name = HUD_EDIT_MODE_SETTING_SWING_TIMER_SCALE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- Opacity
		{
			setting = Enum.EditModeSwingTimerSetting.Opacity,
			name = HUD_EDIT_MODE_SETTING_SWING_TIMER_OPACITY,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 100,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},

		-- Width
		{
			setting = Enum.EditModeSwingTimerSetting.Width,
			name = HUD_EDIT_MODE_SETTING_SWING_TIMER_WIDTH,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 213,
			maxValue = 852,
			stepSize = 10,
			ConvertValue = ConvertValueDiffFromMin,
			hideValue = true,
			minText = NARROW,
			maxText = WIDE,
		},

		-- Height
		{
			setting = Enum.EditModeSwingTimerSetting.Height,
			name = HUD_EDIT_MODE_SETTING_SWING_TIMER_HEIGHT,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 15,
			maxValue = 60,
			stepSize = 1,
			ConvertValue = ConvertValueDiffFromMin,
			hideValue = true,
			minText = SHORT,
			maxText = TALL,
		},

		-- Show Bar Title
		{
			setting = Enum.EditModeSwingTimerSetting.ShowBarTitle,
			name = HUD_EDIT_MODE_SETTING_SWING_TIMER_SHOW_BAR_TITLE,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Show Time
		{
			setting = Enum.EditModeSwingTimerSetting.ShowTime,
			name = HUD_EDIT_MODE_SETTING_SWING_TIMER_SHOW_TIME,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Visibility
		{
			setting = Enum.EditModeSwingTimerSetting.Visibility,
			name = HUD_EDIT_MODE_SETTING_SWING_TIMER_VISIBLE_SETTING,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.EditModeSwingTimerVisibility.Always, text = HUD_EDIT_MODE_SETTING_SWING_TIMER_VISIBLE_SETTING_ALWAYS},
				{value = Enum.EditModeSwingTimerVisibility.InCombat, text = HUD_EDIT_MODE_SETTING_SWING_TIMER_VISIBLE_SETTING_IN_COMBAT},
				{value = Enum.EditModeSwingTimerVisibility.Hidden, text = HUD_EDIT_MODE_SETTING_SWING_TIMER_VISIBLE_SETTING_HIDDEN},
			},
		},
	},

	[Enum.EditModeSystem.VehicleSeatIndicator] =
	{
		-- Size
		{
			setting = Enum.EditModeVehicleSeatIndicatorSetting.Size,
			name = HUD_EDIT_MODE_SETTING_VEHICLE_SEAT_INDICATOR_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 100,
			stepSize = 5,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},
	},

	[Enum.EditModeSystem.ArchaeologyBar] =
	{
		-- Size
		{
			setting = Enum.EditModeArchaeologyBarSetting.Size,
			name = HUD_EDIT_MODE_SETTING_ARCHAEOLOGY_BAR_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 100,
			maxValue = 200,
			stepSize = 5,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},
	},

	[Enum.EditModeSystem.CooldownViewer] =
	{
		-- Orientation
		{
			setting = Enum.EditModeCooldownViewerSetting.Orientation,
			name = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_ORIENTATION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.CooldownViewerOrientation.Horizontal, text = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_ORIENTATION_HORIZONTAL},
				{value = Enum.CooldownViewerOrientation.Vertical, text = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_ORIENTATION_VERTICAL},
			},
		},

		-- Icon Limit
		{
			setting = Enum.EditModeCooldownViewerSetting.IconLimit,
			name = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_ICON_LIMIT,
			altName = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_ICON_LIMIT_ALT,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 1,
			maxValue = 20,
		},

		-- Icon Direction
		{
			setting = Enum.EditModeCooldownViewerSetting.IconDirection,
			name = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_ICON_DIRECTION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.CooldownViewerIconDirection.Left, text = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_ICON_DIRECTION_LEFT},
				{value = Enum.CooldownViewerIconDirection.Right, text = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_ICON_DIRECTION_RIGHT},
			},
		},

		-- IconSize
		{
			setting = Enum.EditModeCooldownViewerSetting.IconSize,
			name = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_ICON_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- IconPadding
		{
			setting = Enum.EditModeCooldownViewerSetting.IconPadding,
			name = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_ICON_PADDING,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 0,	-- NOTE: See CooldownViewerMixin:GetAdditionalPaddingOffset when changing these values.
			maxValue = 14,
			stepSize = 1,
		},

		-- BarWidthScale
		{
			setting = Enum.EditModeCooldownViewerSetting.BarWidthScale,
			name = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_BUFFBAR_WIDTH_SCALE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- Opacity
		{
			setting = Enum.EditModeCooldownViewerSetting.Opacity,
			name = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_OPACITY,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 100,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},

		-- Visible Setting
		{
			setting = Enum.EditModeCooldownViewerSetting.VisibleSetting,
			name = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_VISIBLE_SETTING,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.CooldownViewerVisibleSetting.Always, text = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_VISIBLE_SETTING_ALWAYS},
				{value = Enum.CooldownViewerVisibleSetting.InCombat, text = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_VISIBLE_SETTING_IN_COMBAT},
				{value = Enum.CooldownViewerVisibleSetting.Hidden, text = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_VISIBLE_SETTING_HIDDEN},
			},
		},

		-- Bar Content
		{
			setting = Enum.EditModeCooldownViewerSetting.BarContent,
			name = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_BAR_CONTENT,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.CooldownViewerBarContent.IconAndName, text = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_BAR_CONTENT_TYPE_ICON_AND_NAME},
				{value = Enum.CooldownViewerBarContent.IconOnly, text = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_BAR_CONTENT_TYPE_ICON_ONLY},
				{value = Enum.CooldownViewerBarContent.NameOnly, text = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_BAR_CONTENT_TYPE_NAME_ONLY},
			},
		},

		-- Hide When Inactive
		{
			setting = Enum.EditModeCooldownViewerSetting.HideWhenInactive,
			name = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_HIDE_WHEN_INACTIVE,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Show Timer
		{
			setting = Enum.EditModeCooldownViewerSetting.ShowTimer,
			name = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_SHOW_TIMER,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Show Tooltips
		{
			setting = Enum.EditModeCooldownViewerSetting.ShowTooltips,
			name = HUD_EDIT_MODE_SETTING_COOLDOWN_VIEWER_SHOW_TOOLTIPS,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},
	},

	[Enum.EditModeSystem.PersonalResourceDisplay] = {
		-- Size
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.Size,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 70,
			maxValue = 150,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- Bar Width
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.BarWidth,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_BAR_WIDTH,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 150,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			hideValue = true,
			minText = NARROW,
			maxText = WIDE,
		},

		-- Health Bar Height
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.HealthBarHeight,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_HEALTH_BAR_HEIGHT,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 10,
			maxValue = 30,
			stepSize = 1,
			ConvertValue = ConvertValueDiffFromMin,
			hideValue = true,
			minText = SHORT,
			maxText = TALL,
		},

		-- Power Bar Height
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.PowerBarHeight,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_POWER_BAR_HEIGHT,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 10,
			maxValue = 30,
			stepSize = 1,
			ConvertValue = ConvertValueDiffFromMin,
			hideValue = true,
			minText = SHORT,
			maxText = TALL,
		},

		-- Padding
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.Padding,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_PADDING,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 0,
			maxValue = 10,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
		},

		-- Opacity
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.Opacity,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_OPACITY,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 100,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},

		-- Visible Setting
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.VisibleSetting,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_VISIBLE_SETTING,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.PersonalResourceDisplayVisibleSetting.Always, text = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_VISIBLE_SETTING_ALWAYS},
				{value = Enum.PersonalResourceDisplayVisibleSetting.InCombat, text = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_VISIBLE_SETTING_IN_COMBAT},
				{value = Enum.PersonalResourceDisplayVisibleSetting.Hidden, text = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_VISIBLE_SETTING_HIDDEN},
			},
		},

		-- Hide Health
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.HideHealth,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_HIDE_HEALTH_BAR,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Hide Power
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.HidePower,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_HIDE_POWER_BAR,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Hide Alternate Power
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.HideAltPower,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_HIDE_ALT_POWER_BAR,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Hide Class Info
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.HideClassInfo,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_HIDE_CLASS_INFO,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Hide Class Info On Player Frame
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.HideClassInfoOnPlayerFrame,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_HIDE_CLASS_INFO_ON_PLAYER_FRAME,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Show Class Color
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.ShowClassColor,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_SHOW_CLASS_COLOR,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Show Bar Text
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.ShowBarText,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_SHOW_BAR_TEXT,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Allow Targeting
		{
			setting = Enum.EditModePersonalResourceDisplaySetting.AllowTargeting,
			name = HUD_EDIT_MODE_SETTING_PERSONAL_RESOURCE_DISPLAY_ALLOW_TARGETING,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},
	},

	[Enum.EditModeSystem.EncounterEvents] = {
		-- Type
		{
			setting = Enum.EditModeEncounterEventsSetting.ViewType,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_TYPE,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.EncounterEventsViewType.Timeline, text = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_TYPE_TIMELINE},
				{value = Enum.EncounterEventsViewType.Bars, text = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_TYPE_BARS},
			},
		},

		-- Orientation
		{
			setting = Enum.EditModeEncounterEventsSetting.Orientation,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_ORIENTATION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.EncounterEventsOrientation.Horizontal, text = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_ORIENTATION_HORIZONTAL},
				{value = Enum.EncounterEventsOrientation.Vertical, text = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_ORIENTATION_VERTICAL},
			},
		},

		-- Direction
		{
			setting = Enum.EditModeEncounterEventsSetting.IconDirection,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_ICON_DIRECTION,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.EncounterEventsIconDirection.Left, text = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_ICON_DIRECTION_LEFT},
				{value = Enum.EncounterEventsIconDirection.Right, text = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_ICON_DIRECTION_RIGHT},
			},
		},

		-- Icon Size
		{
			setting = Enum.EditModeEncounterEventsSetting.IconSize,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_ICON_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- Overall Size
		{
			setting = Enum.EditModeEncounterEventsSetting.OverallSize,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_OVERALL_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- Padding
		{
			setting = Enum.EditModeEncounterEventsSetting.Padding,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_PADDING,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 0,
			maxValue = 20,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
		},

		-- Bar Width
		{
			setting = Enum.EditModeEncounterEventsSetting.BarWidth,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_BAR_WIDTH,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- Background
		{
			setting = Enum.EditModeEncounterEventsSetting.BackgroundTransparency,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_BACKGROUND,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 0,
			maxValue = 100,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},

		-- Transparency
		{
			setting = Enum.EditModeEncounterEventsSetting.Transparency,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_TRANSPARENCY,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 100,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},

		-- Visibility
		{
			setting = Enum.EditModeEncounterEventsSetting.Visibility,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_VISIBILITY,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.EncounterEventsVisibility.Always, text = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_VISIBILITY_ALWAYS},
				{value = Enum.EncounterEventsVisibility.InEncounter, text = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_VISIBILITY_IN_ENCOUNTER},
			},
		},

		-- Tooltips
		{
			setting = Enum.EditModeEncounterEventsSetting.TooltipAnchor,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_TOOLTIPS,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.EncounterEventsTooltipAnchor.Hidden, text = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_TOOLTIPS_NONE},
				{value = Enum.EncounterEventsTooltipAnchor.Default, text = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_TOOLTIPS_HUD},
				{value = Enum.EncounterEventsTooltipAnchor.Cursor, text = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_TOOLTIPS_CURSOR},
			},
		},

		-- Flip Horizontally
		{
			setting = Enum.EditModeEncounterEventsSetting.FlipHorizontally,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_FLIP_HORIZONTAL,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Show Spell Name
		{
			setting = Enum.EditModeEncounterEventsSetting.ShowSpellName,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_SHOW_SPELL_NAME,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Show Timer
		{
			setting = Enum.EditModeEncounterEventsSetting.ShowTimer,
			name = HUD_EDIT_MODE_SETTING_ENCOUNTER_EVENTS_SHOW_TIMER,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},
	},

	[Enum.EditModeSystem.DamageMeter] =
	{
		-- Style
		{
			setting = Enum.EditModeDamageMeterSetting.Style,
			name = HUD_EDIT_MODE_SETTING_DAMAGE_METER_STYLE,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			hideSystemSelectionOnInteract = true,
			options = {
				{ value = Enum.DamageMeterStyle.Default, text = HUD_EDIT_MODE_SETTING_DAMAGE_METER_STYLE_DEFAULT },
				{ value = Enum.DamageMeterStyle.Bordered, text = HUD_EDIT_MODE_SETTING_DAMAGE_METER_STYLE_BORDERED },
				{ value = Enum.DamageMeterStyle.Thin, text = HUD_EDIT_MODE_SETTING_DAMAGE_METER_STYLE_THIN },
			},
		},

		-- Numbers
		{
			setting = Enum.EditModeDamageMeterSetting.Numbers,
			name = HUD_EDIT_MODE_SETTING_DAMAGE_METER_NUMBERS,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options = {
				{ value = Enum.DamageMeterNumbers.Minimal, text = HUD_EDIT_MODE_SETTING_DAMAGE_METER_NUMBERS_MINIMAL },
				{ value = Enum.DamageMeterNumbers.Compact, text = HUD_EDIT_MODE_SETTING_DAMAGE_METER_NUMBERS_COMPACT },
				{ value = Enum.DamageMeterNumbers.Complete, text = HUD_EDIT_MODE_SETTING_DAMAGE_METER_NUMBERS_COMPLETE },
			},
		},

		-- Frame Width
		{
			setting = Enum.EditModeDamageMeterSetting.FrameWidth,
			name = HUD_EDIT_MODE_SETTING_DAMAGE_METER_FRAME_WIDTH,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 200,
			maxValue = 600,
			stepSize = 1,
			ConvertValue = ConvertValueDiffFromMin,
			hideValue = true,
			minText = NARROW,
			maxText = WIDE,
		},

		-- Frame Height
		{
			setting = Enum.EditModeDamageMeterSetting.FrameHeight,
			name = HUD_EDIT_MODE_SETTING_DAMAGE_METER_FRAME_HEIGHT,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 120,
			maxValue = 400,
			stepSize = 1,
			ConvertValue = ConvertValueDiffFromMin,
			hideValue = true,
			minText = SHORT,
			maxText = TALL,
		},

		-- Bar Height
		{
			setting = Enum.EditModeDamageMeterSetting.BarHeight,
			name = HUD_EDIT_MODE_SETTING_DAMAGE_METER_BAR_HEIGHT,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 15,
			maxValue = 40,
			stepSize = 1,
			ConvertValue = ConvertValueDiffFromMin,
			hideValue = true,
			minText = SHORT,
			maxText = TALL,
		},

		-- Padding
		{
			setting = Enum.EditModeDamageMeterSetting.Padding,
			name = HUD_EDIT_MODE_SETTING_DAMAGE_METER_PADDING,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 2,
			maxValue = 10,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
		},

		-- Transparency
		{
			setting = Enum.EditModeDamageMeterSetting.Transparency,
			name = HUD_EDIT_MODE_SETTING_DAMAGE_METER_TRANSPARENCY,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 100,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},

		-- Background
		{
			setting = Enum.EditModeDamageMeterSetting.BackgroundTransparency,
			name = HUD_EDIT_MODE_SETTING_DAMAGE_METER_BACKGROUND,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 0,
			maxValue = 100,
			stepSize = 1,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
			hideSystemSelectionOnInteract = true,
		},

		-- Text Size
		{
			setting = Enum.EditModeDamageMeterSetting.TextSize,
			name = HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 150,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},

		-- Visibility
		{
			setting = Enum.EditModeDamageMeterSetting.Visibility,
			name = HUD_EDIT_MODE_SETTING_DAMAGE_METER_VISIBILITY,
			type = Enum.EditModeSettingDisplayType.Dropdown,
			options =
			{
				{value = Enum.DamageMeterVisibility.Always, text = HUD_EDIT_MODE_SETTING_DAMAGE_METER_VISIBILITY_ALWAYS},
				{value = Enum.DamageMeterVisibility.InCombat, text = HUD_EDIT_MODE_SETTING_DAMAGE_METER_VISIBILITY_IN_COMBAT},
				{value = Enum.DamageMeterVisibility.Hidden, text = HUD_EDIT_MODE_SETTING_DAMAGE_METER_VISIBILITY_HIDDEN},
				{value = Enum.DamageMeterVisibility.InGroup, text = HUD_EDIT_MODE_SETTING_DAMAGE_METER_VISIBILITY_IN_GROUP},
			},
		},

		-- Show Spec Icon
		{
			setting = Enum.EditModeDamageMeterSetting.ShowSpecIcon,
			name = HUD_EDIT_MODE_SETTING_DAMAGE_METER_SHOW_SPEC_ICON,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Show Class Color
		{
			setting = Enum.EditModeDamageMeterSetting.ShowClassColor,
			name = HUD_EDIT_MODE_SETTING_DAMAGE_METER_SHOW_CLASS_COLOR,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},
	},

	[Enum.EditModeSystem.RaidWarning] =
	{
		-- Raid warning has no settings for now.
	},

	[Enum.EditModeSystem.TotemActionBar] =
	{

	},

	[Enum.EditModeSystem.MainActionBarEndCap] =
	{
		-- Hidden
		{
			setting = Enum.EditModeMainActionBarEndCapSetting.Hidden,
			name = HUD_EDIT_MODE_SETTING_END_CAP_HIDDEN,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},
	},

	[Enum.EditModeSystem.GroupFinder] =
	{
		-- Size
		{
			setting = Enum.EditModeGroupFinderSetting.Size,
			name = HUD_EDIT_MODE_SETTING_GROUP_FINDER_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 150,
			stepSize = 5,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},
	},

	[Enum.EditModeSystem.LossOfControl] =
	{
		-- Size
		{
			setting = Enum.EditModeLossOfControlSetting.Size,
			name = HUD_EDIT_MODE_SETTING_LOSS_OF_CONTROL_SIZE,
			type = Enum.EditModeSettingDisplayType.Slider,
			minValue = 50,
			maxValue = 200,
			stepSize = 10,
			ConvertValue = ConvertValueDefault,
			formatter = ShowAsPercentage,
		},
	},

	[Enum.EditModeSystem.GamepadMainActionBar] =
	{
		-- Compact
		{
			setting = Enum.EditModeGamepadMainActionBarSetting.Compact,
			name = GAMEPAD_TOGGLE_COMPACT_ACTION_BAR,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Show Empty Bars
		{
			setting = Enum.EditModeGamepadMainActionBarSetting.ShowEmptyBars,
			name = GAMEPAD_SHOW_EMPTY_ACTIONBARS,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Button Prompts
		{
			setting = Enum.EditModeGamepadMainActionBarSetting.ShowButtonPrompts,
			name = GAMEPAD_ACTION_BAR_INPUT_PROMPT_TOGGLE,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Highlight
		{
			setting = Enum.EditModeGamepadMainActionBarSetting.ShowHighlight,
			name = GAMEPAD_ACTION_BAR_HIGHLIGHT_TOGGLE,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},

		-- Expand
		{
			setting = Enum.EditModeGamepadMainActionBarSetting.ShouldExpand,
			name = GAMEPAD_ACTION_BAR_SCALING_TOGGLE,
			type = Enum.EditModeSettingDisplayType.Checkbox,
		},
	},

	[Enum.EditModeSystem.GamepadInfoHud] = {},
};

local DefaultSettingDisplayInfo = {};

function DefaultSettingDisplayInfo:ConvertValue(value, forDisplay)
	if forDisplay then
		return self:ClampValue(value);
	else
		return value;
	end
end

function DefaultSettingDisplayInfo:ClampValue(value)
	if self.type == Enum.EditModeSettingDisplayType.Dropdown then
		return Clamp(value, 0, #self.options - 1);
	elseif self.type == Enum.EditModeSettingDisplayType.Slider then
		return Clamp(value, self.minValue, self.maxValue);
	else
		return Clamp(value, 0, 1);
	end
end

function DefaultSettingDisplayInfo:ConvertValueForDisplay(value)
	local forDisplay = true;
	return self:ConvertValue(value, forDisplay);
end

-- Metatable used for all setting display info tables
-- This provides ClampValue and ConvertValueForDisplay methods, in addition to a default version of the ConvertValue method
local mt = {__index =  DefaultSettingDisplayInfo};

-- Create a map from system/setting to displayInfo for easy access
EditModeSettingDisplayInfoManager.displayInfoMap = {};
for system, systemDisplayInfo in pairs(EditModeSettingDisplayInfoManager.systemSettingDisplayInfo) do
	EditModeSettingDisplayInfoManager.displayInfoMap[system] = {};
	for _, settingDisplayInfo in ipairs(systemDisplayInfo) do
		-- If not a layout piece (dividers)
		if settingDisplayInfo.setting then
			-- Set the metatable on each of the display info tables
			setmetatable(settingDisplayInfo, mt);
			-- And then add it to the map
			EditModeSettingDisplayInfoManager.displayInfoMap[system][settingDisplayInfo.setting] = settingDisplayInfo;
		end
	end
end

function EditModeSettingDisplayInfoManager:GetSystemSettingDisplayInfo(system)
	return self.systemSettingDisplayInfo[system];
end

function EditModeSettingDisplayInfoManager:GetSystemSettingDisplayInfoMap(system)
	return self.displayInfoMap[system];
end

local mirroredSettings = {
	-- CastBar-LockToPlayerFrame and PlayerFrame-CastBarUnderneath are mirrored
	{
		{system = Enum.EditModeSystem.CastBar, setting = Enum.EditModeCastBarSetting.LockToPlayerFrame},
		{system = Enum.EditModeSystem.UnitFrame, systemIndex = Enum.EditModeUnitFrameSystemIndices.Player, setting = Enum.EditModeUnitFrameSetting.CastBarUnderneath},
	}
};

-- Create a mirrored settings map for easy access
EditModeSettingDisplayInfoManager.mirroredSettingsMap = {};
for _, mirrors in ipairs(mirroredSettings) do
	for _, mirroredSetting in ipairs(mirrors) do
		-- If not a layout piece (dividers)
		if mirroredSetting.setting then
			if not EditModeSettingDisplayInfoManager.mirroredSettingsMap[mirroredSetting.system] then
				EditModeSettingDisplayInfoManager.mirroredSettingsMap[mirroredSetting.system] = {};
			end

			if mirroredSetting.systemIndex and not EditModeSettingDisplayInfoManager.mirroredSettingsMap[mirroredSetting.system][mirroredSetting.systemIndex] then
				EditModeSettingDisplayInfoManager.mirroredSettingsMap[mirroredSetting.system][mirroredSetting.systemIndex] = {};
			end

			local systemMirrors = mirroredSetting.systemIndex and EditModeSettingDisplayInfoManager.mirroredSettingsMap[mirroredSetting.system][mirroredSetting.systemIndex] or EditModeSettingDisplayInfoManager.mirroredSettingsMap[mirroredSetting.system];

			if not systemMirrors[mirroredSetting.setting] then
				systemMirrors[mirroredSetting.setting] = {};
			end

			for _, otherSetting in ipairs(mirrors) do
				if mirroredSetting ~= otherSetting then
					table.insert(systemMirrors[mirroredSetting.setting], otherSetting);
				end
			end
		end
	end
end

function EditModeSettingDisplayInfoManager:GetMirroredSettings(system, systemIndex, setting)
	local systemMirrors;
	if systemIndex then
		systemMirrors = EditModeSettingDisplayInfoManager.mirroredSettingsMap[system] and EditModeSettingDisplayInfoManager.mirroredSettingsMap[system][systemIndex];
	else
		systemMirrors = EditModeSettingDisplayInfoManager.mirroredSettingsMap[system];
	end
	return systemMirrors and systemMirrors[setting];
end
