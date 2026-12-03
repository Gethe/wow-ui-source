--[[ LOCALS ]]
local DELVES_DIFFICULTY_PICKER_EVENTS = {
	"WALK_IN_DATA_UPDATE",
	"ACTIVE_DELVE_DATA_UPDATE",
	"TALE_RUN_CLEAR_RESULT",
	"PARTY_ELIGIBILITY_FOR_DELVE_TIERS_CHANGED",
	"PARTY_LEADER_CHANGED",
	"GROUP_LEFT",
	"GROUP_ROSTER_UPDATE"
};

-- Max number of rewards shown on the right side of the UI
local MAX_NUM_REWARDS = 4;

-- Used to select the bountiful widget, in order to show VFX based on the tier of key owned.
-- See DelvesKeyState enum and its usages
local BOUNTIFUL_DELVE_WIDGET_TAG = "delveBountiful";

-- Stores the last selected tier. If one hasn't been selected (value: 0), we'll force the player to select one.
-- If the last selected isn't available, we'll default to the highest unlocked tier.
local LAST_TIER_SELECTED_CVAR = "lastSelectedTieredEntranceTier";

-- Stores the highest unlocked delve difficulty tier. Default is 1
-- If this does not match the actual highest tier, we'll notify the player that they have new, higher tiers available
local HIGHEST_TIER_UNLOCKED_CVAR = "highestUnlockedTieredEntranceTier";

local TIER_SELECT_DROPDOWN_MENU_MIN_WIDTH = 110;
local TIER_SELECT_DROPDOWN_MENU_BTN_WIDTH = 130;
local TIER_SELECT_DROPDOWN_MAX_WIDTH = 280;
local TIER_SELECT_DROPDOWN_DYNAMIC_PADDING = 34;	-- used when the dropdown resizes based on the longest option text

local DelvesKeyState = EnumUtil.MakeEnum(
	"None",
	"Normal"
);

local DelvesDisplayMode = EnumUtil.MakeEnum(
	"Default",
	"Traits"
);

StaticPopupDialogs["CONFIRM_CLEAR_INSTANCE_RUN"] = {
	text = DELVES_DIFFICULTY_PICKER_CONFIRM_START_NEW,
	button1 = OKAY,
	button2 = CANCEL,
	OnAccept = function(dialog, data) C_DelvesUI.RequestClearActiveTale(); end,
};

local function GetPlayerKeyState()
	local normalKeyInfo = C_CurrencyInfo.GetCurrencyInfo(Constants.DelvesConsts.DELVES_NORMAL_KEY_CURRENCY_ID);

	if normalKeyInfo and normalKeyInfo.quantity > 0 then
		return DelvesKeyState.Normal;
	else
		return DelvesKeyState.None;
	end
end

local DELVES_TIERED_ENTRANCE_TYPE_DATA = {
	entranceType = Enum.TieredEntranceType.Delve,
	menuTag = "MENU_DELVES_DIFFICULTY",-- not a player facing string
	lockedTooltipText = function(tierInfo) return TIERED_ENTRANCE_LOCKED_DEFAULT_TOOLTIP_DELVE:format(tierInfo.tier - 1) end,
	unlockedTooltipText = function(tierInfo) return TIERED_ENTRANCE_ILVL_SUGGESTION:format(tierInfo.suggestedILvl) end,
	tierDescription = function(tierInfo)
		return tierInfo.tierDescription;
	end,
	partyIneligibleTooltip = DELVES_PARTY_MEMBER_INELIGIBLE_FOR_TIER_TOOLTIP,
	dropdownDisabledTooltip = function(errorText) return ERR_DELVE_IN_PROGRESS:format(errorText or "") end,
};

local LAIRS_TIERED_ENTRANCE_TYPE_DATA = {
	entranceType = Enum.TieredEntranceType.Lairs,
	menuTag = "MENU_LAIRS_DIFFICULTY",-- not a player facing string
	lockedTooltipText = TIERED_ENTRANCE_LOCKED_DEFAULT_TOOLTIP_LAIRS,
	unlockedTooltipText = function(tierInfo)
			if tierInfo.queueAsLFG then
				return LAIRS_WORLD_TIER_TOOLTIP;
			end
			return LAIRS_DEFAULT_TIER_TOOLTIP;
		end,
	tierDescription = function(tierInfo)
		if tierInfo.queueAsLFG and DelvesDifficultyPickerFrame.entranceType == Enum.TieredEntranceType.Lairs then
			return format("%s  %s", tierInfo.tierDescription, CreateAtlasMarkup("delves-socialqueuing-icon-eye"));
		else
			return tierInfo.tierDescription;
		end
	end,
	partyIneligibleTooltip = LAIRS_PARTY_MEMBER_INELIGIBLE_FOR_TIER_TOOLTIP,
	dropdownDisabledTooltip = LAIRS_GROUP_DIFFICULTY_DISABLED_TOOLTIP,
};

local TALE_TIERED_ENTRANCE_TYPE_DATA = {
	entranceType = Enum.TieredEntranceType.Tale,
	menuTag = "MENU_TALE_DIFFICULTY",-- not a player facing string
	lockedTooltipText = function(tierInfo)
			return tierInfo.lockedReason;
		end,
	unlockedTooltipText = function(tierInfo)
			return tierInfo.tierDescription;
		end,
	tierDescription = function(tierInfo)
		return tierInfo.tierDescription;
	end,
	partyIneligibleTooltip = TALE_PARTY_MEMBER_INELIGIBLE_FOR_TIER_TOOLTIP,
	dropdownDisabledTooltip = TALE_GROUP_DIFFICULTY_DISABLED_TOOLTIP,
};

--[[ Difficulty Picker ]]
DelvesDifficultyPickerFrameMixin = {};

-- Required function, unused.
function DelvesDifficultyPickerFrameMixin:SetStartingPage()
end

function DelvesDifficultyPickerFrameMixin:OnLoad()
	local panelAttributes = {
		area = "center",
		whileDead = 0,
		pushable = 0,
		allowOtherPanels = 1,
	};
	RegisterUIPanel(self, panelAttributes);
	self.Dropdown:SetWidth(TIER_SELECT_DROPDOWN_MENU_BTN_WIDTH);
	self.Border.Bg:Hide();
	self.displayMode = DelvesDisplayMode.Default;

	self.tieredEntranceStaticData = {};
	self.tieredEntranceStaticData[Enum.TieredEntranceType.Delve] = DELVES_TIERED_ENTRANCE_TYPE_DATA;
	self.tieredEntranceStaticData[Enum.TieredEntranceType.Lairs] = LAIRS_TIERED_ENTRANCE_TYPE_DATA;
	self.tieredEntranceStaticData[Enum.TieredEntranceType.Tale] = TALE_TIERED_ENTRANCE_TYPE_DATA;
end

function DelvesDifficultyPickerFrameMixin:OnEvent(event, ...)
	if event == "ACTIVE_DELVE_DATA_UPDATE" or event == "WALK_IN_DATA_UPDATE" then
		self:CheckForActiveDelveAndUpdate();
	elseif event == "TALE_RUN_CLEAR_RESULT" then
		local success = ...;
		self:OnRunClearResult(success);
	elseif event == "PARTY_ELIGIBILITY_FOR_DELVE_TIERS_CHANGED" then
		local playerName, maxEligibleLevel = ...;
		self:OnPartyEligibilityChanged(playerName, maxEligibleLevel);
	elseif event == "TRAIT_CONFIG_UPDATED" then
		self:UpdatePortalButtonState();
	elseif event == "PARTY_LEADER_CHANGED" or event == "GROUP_LEFT" or event == "GROUP_ROSTER_UPDATE" then
		if self.entranceType == Enum.TieredEntranceType.Lairs then
			self:SetupTiers(); -- lairs tier info changes with party change (raid/cross-faction), refetch
			self.Dropdown:GenerateMenu();
			self:UpdateDropdownState(true);
		elseif self.entranceType == Enum.TieredEntranceType.Tale then
			self:UpdateDropdownState(not C_DelvesUI.HasActiveDelve());
		end
		self:UpdatePortalButtonState();
		if self.displayMode == DelvesDisplayMode.Traits then
			self.ChallengesContainerFrame:CheckPartyLeader();
		end
		if self.entranceType == Enum.TieredEntranceType.Tale then
			self.StartNewRunButton:CheckPartyLeader();
		end
	end
end

function DelvesDifficultyPickerFrameMixin:GetTieredEntranceTypeData(entranceType)
	entranceType = entranceType or self.entranceType;
	return entranceType and self.tieredEntranceStaticData[entranceType] or DELVES_TIERED_ENTRANCE_TYPE_DATA;
end

function DelvesDifficultyPickerFrameMixin:OnShow()
	self:ClearAllPoints();
	self.entranceType = C_DelvesUI.GetTieredEntranceType();

	self:SetPoint("CENTER", UIParent, "CENTER", 0, 110);
	FrameUtil.RegisterFrameForEvents(self, DELVES_DIFFICULTY_PICKER_EVENTS);
	self.Dropdown:RegisterCallback(DropdownButtonMixin.Event.OnMenuOpen, function(dropdown)
		self:HideHelpTip();

		if dropdown.NewLabel:IsShown() then
			dropdown.NewLabel:Hide();
		end

		if dropdown.menu.ScrollBox:HasScrollableExtent() then
			local selectedTierInfo = self:GetSelectedTierInfo();
			local index = selectedTierInfo and selectedTierInfo.tier or 1;
			dropdown.menu.ScrollBox:ScrollToElementDataIndex(index, ScrollBoxConstants.AlignBegin);
		end
	end, self.Dropdown);

	self.Dropdown:RegisterCallback(DropdownButtonMixin.Event.OnMenuClose, function(dropdown, menu, closeReason)
		self:TryShowHelpTip();
		self.newTiers = {};
	end);

	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN);
	self:SetInitialTier();
	self:SetupViewRewardButton(self.entranceType);
	self:CheckForActiveDelveAndUpdate();
	self:TryShowHelpTip();
	self:CheckForNewTierUnlocks();
	self.partyTierEligibility = {};
	C_DelvesUI.RequestPartyEligibilityForDelveTiers(C_DelvesUI.GetDelveEntranceMapID());
end

function DelvesDifficultyPickerFrameMixin:CheckAndSetDisplayMode()
	local displayMode = DelvesDisplayMode.Default;
	local traitTreeID = C_DelvesUI.GetTieredEntranceOptionalAffixTraitTreeID();
	local selectedTierInfo = self.selectedTierInfo;
	if selectedTierInfo and selectedTierInfo.traitSystemDisabled then
		traitTreeID = nil;
	end

	if traitTreeID then
		displayMode = DelvesDisplayMode.Traits;
	end

	if self.displayMode ~= displayMode or self.prevTraitTreeID ~= traitTreeID then
		self.displayMode = displayMode;

		self:CheckAndSetDisplayModeInternal(displayMode, traitTreeID);

		self.prevTraitTreeID = traitTreeID;
	end

	self:UpdateChallengesVisibility();

	-- this is going to be affected by displayMode
	self:UpdatePortalButtonState();
end

function DelvesDifficultyPickerFrameMixin:CheckAndSetDisplayModeInternal(displayMode, traitTreeID)
	local enterButton = self.EnterDelveButton;
	local modifiersContainer = self.DelveModifiersWidgetContainer;
	local rewardsContainer = self.DelveRewardsContainerFrame;
	local challengesContainer = self.ChallengesContainerFrame;
	local dropdown = self.Dropdown;

	if displayMode == DelvesDisplayMode.Traits then
		local width = dropdown.Text:GetUnboundedStringWidthForText(self.longestDropdownString) + TIER_SELECT_DROPDOWN_DYNAMIC_PADDING;
		dropdown:SetWidth(Clamp(width, TIER_SELECT_DROPDOWN_MENU_BTN_WIDTH, TIER_SELECT_DROPDOWN_MAX_WIDTH));

		modifiersContainer:ClearAllPoints();
		modifiersContainer:SetPoint("CENTER", self.Title);
		modifiersContainer:SetPoint("TOP", self.Dropdown, "BOTTOM", 0, -41);

		enterButton:ClearAllPoints();
		enterButton:SetPoint("BOTTOMRIGHT", -49, 34);
		enterButton:SetWidth(148);

		rewardsContainer:ClearAllPoints();
		rewardsContainer:SetPoint("BOTTOM", enterButton, "TOP", 6, 15);
		rewardsContainer.RewardText:ClearAllPoints();
		rewardsContainer.RewardText:SetPoint("TOP", -5, 0);

		local systemID = C_Traits.GetSystemIDByTreeID(traitTreeID);
		challengesContainer:SetConfigIDBySystemID(systemID);

		-- Because the grid anchors from top-left, but we want the icons to grow upwards,
		-- we need to math it out and move the container to achieve that
		local nodeIDs = C_Traits.GetTreeNodes(traitTreeID);
		local numNodes = nodeIDs and #nodeIDs or 0;
		local numRows = math.ceil(numNodes / challengesContainer.stride);
		local challengesHeight = numRows * challengesContainer.buttonSize + (numRows - 1) * challengesContainer.paddingY;
		challengesContainer:SetPoint("BOTTOM", 0, -challengesContainer:GetHeight() + challengesHeight + 48);
		self:RegisterEvent("TRAIT_CONFIG_UPDATED");
		challengesContainer:RegisterCallback(TalentFrameBaseMixin.Event.CommitStatusChanged, self.OnChallengesCommitStatusChanged, self);
	else
		dropdown:SetWidth(TIER_SELECT_DROPDOWN_MENU_BTN_WIDTH);

		modifiersContainer:ClearAllPoints();
		modifiersContainer:SetPoint("CENTER", self.Title);
		modifiersContainer:SetPoint("BOTTOM", 0, 75);

		enterButton:ClearAllPoints();
		enterButton:SetPoint("CENTER", self.Title);
		enterButton:SetPoint("BOTTOM", 0, 25);
		enterButton:SetWidth(110);

		rewardsContainer:ClearAllPoints();
		rewardsContainer:SetPoint("RIGHT", -25, 0);
		rewardsContainer:SetPoint("BOTTOM", self.EnterDelveButton);
		rewardsContainer.RewardText:ClearAllPoints();
		rewardsContainer.RewardText:SetPoint("TOPLEFT", 15, 0);

		self:UnregisterEvent("TRAIT_CONFIG_UPDATED");
		challengesContainer:UnregisterCallback(TalentFrameBaseMixin.Event.CommitStatusChanged, self);
	end
end

function DelvesDifficultyPickerFrameMixin:OnChallengesCommitStatusChanged()
	self:UpdatePortalButtonState();
end

DelveChallengesContainerFrameMixin = { };

function DelveChallengesContainerFrameMixin:OnLoad()
	TalentFrameBaseMixin.OnLoad(self);
	self.ButtonsParent:SetClipsChildren(false);
end

function DelveChallengesContainerFrameMixin:OnShow()
	TalentFrameBaseMixin.OnShow(self);
	self:CheckPartyLeader();
	self.entranceType = C_DelvesUI.GetTieredEntranceType();
	self.Title:SetText(self.entranceType == Enum.TieredEntranceType.Tale and TIERED_ENTRANCE_TALE or TIERED_ENTRANCE_CHALLENGES);
end

-- TalentFrameGridMixin override: same grid, but each row is horizontally centered in the frame.
function DelveChallengesContainerFrameMixin:UpdateAllTalentButtonPositions()
	local buttons = self.buttonsMethod(self);
	local layout = AnchorUtil.CreateGridLayout(GridLayoutMixin.Direction.TopLeftToBottomRight, self.stride or 5, self.paddingX or 0, self.paddingY or 0);
	layout:SetCenteredInWidth(self:GetWidth());

	-- ButtonsParent is inset by leftPadding, so offset back to center on the frame.
	local anchor = CreateAnchor("TOPLEFT", self.ButtonsParent, "TOPLEFT", -self.leftPadding, 0);
	AnchorUtil.GridLayout(buttons, anchor, layout);

	self:UpdateBlockingFrameSize(#buttons, layout.stride);
end

-- The container extends well below the node rows, so fit the blocking frame (and its label) to the rows instead.
function DelveChallengesContainerFrameMixin:UpdateBlockingFrameSize(numButtons, stride)
	if numButtons <= 0 then
		return;
	end

	local numRows = math.ceil(numButtons / stride);
	local rowsHeight = numRows * self:GetButtonSize() + (numRows - 1) * (self.paddingY or 0);

	local blockingFrame = self.BlockingFrame;
	blockingFrame:ClearAllPoints();
	blockingFrame:SetPoint("TOPLEFT");
	blockingFrame:SetPoint("TOPRIGHT");
	blockingFrame:SetHeight(self.topPadding + rowsHeight + self.topPadding);
end

function DelveChallengesContainerFrameMixin:CheckPartyLeader()
	-- show blocking frame if in a group and not leader
	local doShow = false;
	if UnitInParty("player") then
		if not UnitIsGroupLeader("player") then
			doShow = true;
		end
	end
	self.BlockingFrame:SetShown(doShow);
end

DelvesDifficultyPickerStartNewRunButtonMixin = {};

function DelvesDifficultyPickerStartNewRunButtonMixin:OnShow()
	self:CheckPartyLeader();
end

function DelvesDifficultyPickerStartNewRunButtonMixin:CheckPartyLeader()
	-- show blocking frame if in a group and not leader, since only the leader can clear the shared run
	local doShow = false;
	if UnitInParty("player") then
		if not UnitIsGroupLeader("player") then
			doShow = true;
		end
	end
	self.BlockingFrame:SetShown(doShow);
	self:SetEnabled(not doShow);
end

function DelvesDifficultyPickerStartNewRunButtonMixin:OnClick()
	StaticPopup_Show("CONFIRM_CLEAR_INSTANCE_RUN");
end

function DelveChallengesContainerFrameMixin.GetTemplateForTalentType(_nodeInfo, _talentType, _useLarge)
	return "TalentButtonDelveChallengeCircleTemplate";
end

function DelveChallengesContainerFrameMixin:GetConfigCommitErrorString()
	return TIERED_ENTRANCE_FRAME_CONFIG_OPERATION_TOO_FAST;
end

function DelveChallengesContainerFrameMixin:CheckAndReportCommitOperation()
	if not C_Traits.IsReadyForCommit() then
		self:ReportConfigCommitError();
		return false;
	end

	return TalentFrameBaseMixin.CheckAndReportCommitOperation(self);
end

-- TalentFrameBaseMixin override to commit changes immediately
function DelveChallengesContainerFrameMixin:AttemptConfigOperation(...)
	if TalentFrameBaseMixin.AttemptConfigOperation(self, ...) then
		if not self:CommitConfig() then
			self:MarkTreeDirty();
			return false;
		end

		return true;
	else
		self:MarkTreeDirty();
	end

	return false;
end

function DelveChallengesContainerFrameMixin:SetDisabledOverlayShown(_shown)
	-- do nothing, this will keep the buttons clickable
end

function DelvesDifficultyPickerFrameMixin:CheckForNewTierUnlocks()
	-- Track new tiers, since you can unlock more than one at a time
	-- The "NEW" label we show if *anything* new is unlocked, but inside the dropdown we want to show which tiers are new with pips
	self.newTiers = {};

	local tierInfos = self:GetTierInfos();
	if tierInfos then
		local pdeID = C_DelvesUI.GetTieredEntrancePDEID();
		local defaultTier = 0;
		local oldHighestUnlockedTier = GetCVarTableValue(HIGHEST_TIER_UNLOCKED_CVAR, pdeID, defaultTier);
		local newHighestUnlockedTier = nil;
		for _, tierInfo in ipairs(tierInfos) do
			-- Tier is unlocked and new, let the player know
			if tierInfo.unlocked and tierInfo.tier > oldHighestUnlockedTier then
				self.newTiers[tierInfo.tier] = true;
				self.Dropdown.NewLabel:Show();
				newHighestUnlockedTier = tierInfo.tier;
			-- Tier is locked, but old highest is higher somehow or doesn't exist - we should rollback or reset
			elseif not tierInfo.unlocked and oldHighestUnlockedTier >= tierInfo.tier then
				newHighestUnlockedTier = tierInfo.tier - 1;
				if newHighestUnlockedTier < 1 or not tierInfos[newHighestUnlockedTier] then
					newHighestUnlockedTier = 1;
				end
				break;
			end
		end
		if newHighestUnlockedTier then
			SetCVarTableValue(HIGHEST_TIER_UNLOCKED_CVAR, pdeID, newHighestUnlockedTier);
		end
	end
end

function DelvesDifficultyPickerFrameMixin:TryShowHelpTip()
	local selectedTierInfo = self:GetSelectedTierInfo();
	local pdeID = C_DelvesUI.GetTieredEntrancePDEID();
	local defaultTier = 0;
	local lastSelectedTier = GetCVarTableValue(LAST_TIER_SELECTED_CVAR, pdeID, defaultTier);

	-- If there's no tier selected and last selected tier is 0, we're seeing the FTUE and should show the helptip
	if not selectedTierInfo and lastSelectedTier == 0 then
		local helpTipInfo = {
			text = DELVES_TIER_SELECT_HELPTIP,
			buttonStyle = HelpTip.ButtonStyle.Close,
			offsetX = -3,
		};
		HelpTip:Show(self.Dropdown, helpTipInfo);
	else
		self:HideHelpTip();
	end
end

function DelvesDifficultyPickerFrameMixin:HideHelpTip()
	HelpTip:HideAll(self.Dropdown);
end

function DelvesDifficultyPickerFrameMixin:UpdateDropdownState(enabled)
	if self.entranceType == Enum.TieredEntranceType.Lairs then
		local inParty = UnitInParty("player");
		local isPartyLeader = inParty and UnitIsGroupLeader("player");
		local inLFGLair = C_DelvesUI.HasActiveLFGLair();
		self.Dropdown:SetEnabled((isPartyLeader or not inParty) and not inLFGLair);
	elseif self.entranceType == Enum.TieredEntranceType.Tale then
		local inParty = UnitInParty("player");
		local isPartyLeader = inParty and UnitIsGroupLeader("player");
		self.Dropdown:SetEnabled(enabled ~= false and (isPartyLeader or not inParty));
	else
		self.Dropdown:SetEnabled(enabled);
	end
end

function DelvesDifficultyPickerFrameMixin:UpdateTaleChallengesVisibility()
	local hasActiveRun = C_DelvesUI.HasActiveTale();
	self.ChallengesContainerFrame:SetShown(not hasActiveRun);
	self.StartNewRunButton:SetShown(hasActiveRun);
end

function DelvesDifficultyPickerFrameMixin:UpdateChallengesVisibility()
	if self.entranceType == Enum.TieredEntranceType.Tale then
		self:UpdateTaleChallengesVisibility();
		return;
	end

	self.ChallengesContainerFrame:SetShown(self.displayMode == DelvesDisplayMode.Traits);
	self.StartNewRunButton:Hide();
end

function DelvesDifficultyPickerFrameMixin:OnRunClearResult(success)
	if not success then
		return;
	end
	self:CheckForActiveDelveAndUpdate();
end

function DelvesDifficultyPickerFrameMixin:CheckForActiveDelveAndUpdate()
	if C_DelvesUI.HasActiveDelve() then
		local activeDelveTierInfo = C_DelvesUI.GetActiveDelveTier();
		-- Prefer active delve tier (from walk in party)
		if activeDelveTierInfo and activeDelveTierInfo.tier then
			self:SetSelectedTierInfo(activeDelveTierInfo);
			self:UpdateWidgets();
		elseif self.selectedTierInfo and self.selectedTierInfo.tier then
			-- If active delve tier is empty, player probably entered and then left. Fall back on the last selected tier,
			-- which should match the active delve
			self:UpdateWidgets();
		end
		self.DelveRewardsContainerFrame:SetRewards();
		self.Dropdown:Update();
		self:UpdateDropdownState(false);
	else
		self:UpdateDropdownState(true);
	end
	self:UpdatePortalButtonState();
	self:CheckAndSetDisplayMode();
	self:UpdateDividingLine();
end

-- Has to be called after widgets are updated and displayMode is set
function DelvesDifficultyPickerFrameMixin:UpdateDividingLine()
	local hasAnyWidgetsShowing = self.DelveModifiersWidgetContainer:HasAnyWidgetsShowing();
	self.DividingLine:SetShown(hasAnyWidgetsShowing and self.displayMode == DelvesDisplayMode.Traits);
end

local function IsSelected(tierInfo)
	local selectedTierInfo = DelvesDifficultyPickerFrame:GetSelectedTierInfo();
	return selectedTierInfo and selectedTierInfo.tier == tierInfo.tier;
end

local function SetSelected(tierInfo)
	DelvesDifficultyPickerFrame.DelveRewardsContainerFrame:Hide();
	DelvesDifficultyPickerFrame:SetSelectedTierInfo(tierInfo);
	DelvesDifficultyPickerFrame:UpdateWidgets();
	DelvesDifficultyPickerFrame.DelveRewardsContainerFrame:SetRewards();
	DelvesDifficultyPickerFrame:CheckAndSetDisplayMode();
	DelvesDifficultyPickerFrame:UpdateDividingLine();
	local pdeID = C_DelvesUI.GetTieredEntrancePDEID();
	SetCVarTableValue(LAST_TIER_SELECTED_CVAR, pdeID, tierInfo.tier);
end

local function GetTieredEntranceText(tooltipData, tierInfo)
	if type(tooltipData) == "function" then
		return tooltipData(tierInfo);
	end
	return tooltipData;
end



local function SetupTierButton(rootDescription, tierInfo, isLocked, newTiers, entranceTypeData)
	local tierDescription = GetTieredEntranceText(entranceTypeData.tierDescription, tierInfo);
	local radio = rootDescription:CreateRadio(tierDescription, IsSelected, SetSelected, tierInfo);

	-- Add the "new" tier pip for recently unlocked tiers.
	radio:AddInitializer(function(button, _description, _menu)
		if tierInfo.unlocked and newTiers and newTiers[tierInfo.tier] then
			local texture = button:AttachTexture();
			texture:SetSize(13, 13);
			texture:SetPoint("LEFT", button.fontString, "RIGHT", 3, 0);
			texture:SetAtlas("ui-hud-micromenu-communities-icon-notification");
		end
	end);

	if isLocked then
		radio:SetEnabled(false);
	end

	local partyTierEligibility = DelvesDifficultyPickerFrame:GetPartyTierEligibility();
	radio:SetTooltip(function(tooltip, _elementDescription)
		if isLocked then
			if tierInfo.lockedReason then
				GameTooltip_AddErrorLine(GameTooltip, tierInfo.lockedReason);
			else
				local tooltipText = GetTieredEntranceText(entranceTypeData.lockedTooltipText, tierInfo);
				if tooltipText then
					GameTooltip_AddErrorLine(GameTooltip, tooltipText);
				end
			end
		else
			if tierInfo.overrideTooltipSpellID > 0 then
				-- A spell may be passed to provide an override tooltip description.
				local description = C_Spell.GetSpellDescription(tierInfo.overrideTooltipSpellID);
				if description then
					GameTooltip_AddNormalLine(tooltip, description);
				end
			else
				local tooltipText = GetTieredEntranceText(entranceTypeData.unlockedTooltipText, tierInfo);
				if tooltipText then
					GameTooltip_AddNormalLine(GameTooltip, tooltipText);
				end
			end

			-- Add any party members who will be ineligible for this tier.
			if partyTierEligibility ~= nil and entranceTypeData.partyIneligibleTooltip then
				for playerName, maxEligibleLevel in pairs(partyTierEligibility) do
					if maxEligibleLevel < tierInfo.tier then
						GameTooltip_AddErrorLine(GameTooltip, entranceTypeData.partyIneligibleTooltip:format(playerName), false);
					end
				end
			end
		end
	end);
end

local function SetupTierMenu(rootDescription, entranceTypeData)
	rootDescription:SetTag(entranceTypeData.menuTag);

	local buttonSize = 20;
	local maxButtons = 7;
	rootDescription:SetScrollMode(buttonSize * maxButtons);
	rootDescription:SetMinimumWidth(TIER_SELECT_DROPDOWN_MENU_MIN_WIDTH);

	local entranceTiers = DelvesDifficultyPickerFrame:GetTierInfos();
	if not entranceTiers then
		return;
	end

	for _, tierInfo in ipairs(entranceTiers) do
		SetupTierButton(rootDescription, tierInfo, not tierInfo.unlocked, DelvesDifficultyPickerFrame.newTiers, entranceTypeData);
	end
end

function DelvesDifficultyPickerFrameMixin:SetupDropdown(entranceType)
	local longestStringWidth = 0;
	local entranceTiers = self:GetTierInfos();
	for _, tierInfo in ipairs(entranceTiers) do
		local stringWidth = #tierInfo.tierDescription;
		if stringWidth > longestStringWidth then
			longestStringWidth = stringWidth;
		end
	end
	self.longestDropdownString = longestStringWidth;

	local entranceTypeData = self:GetTieredEntranceTypeData(entranceType);
	self.Dropdown:SetupMenu(function(_owner, rootDescription)
		SetupTierMenu(rootDescription, entranceTypeData);
	end);
	self:UpdateDropdownState();
end

function DelvesDifficultyPickerFrameMixin:CanEnterDelve()
	if self.displayMode == DelvesDisplayMode.Traits then
		if self.ChallengesContainerFrame:IsCommitInProgress() then
			return false;
		end

		if UnitInParty("player") and not UnitIsGroupLeader("player") then
			if self.entranceType == Enum.TieredEntranceType.Tale then
				-- Allow party members to join the leader if the leader is currently in the tale instance
				return C_DelvesUI.IsPartyLeaderInTaleInstance();
			end

			return false;
		end
	end

	local selectedTierInfo = self:GetSelectedTierInfo();
	if not selectedTierInfo or not selectedTierInfo.unlocked then
		return false;
	end

	local minLevel = C_DelvesUI.GetDelvesMinRequiredLevel();
	if not minLevel or UnitLevel("player") < minLevel then
		return false;
	end

	local isEnabled, failureReason = C_DelvesUI.IsDelveEntranceTierEnabled(selectedTierInfo.tier);
	if not isEnabled then
		return false, failureReason;
	end


	if self.entranceType == Enum.TieredEntranceType.Lairs then
		local inParty = UnitInParty("player");
		local isPartyLeader = inParty and UnitIsGroupLeader("player");
		if inParty and not isPartyLeader and not C_DelvesUI.HasActiveLair() then
			return false;
		end
		-- cross-faction party cannot queue as LFG
		if inParty and C_PartyInfo.IsCrossFactionParty() and selectedTierInfo.queueAsLFG then
			return false;
		end
	end
	return true;
end

function DelvesDifficultyPickerFrameMixin:UpdatePortalButtonState()
	local canEnter, failureReason = self:CanEnterDelve();
	self.EnterDelveButton:SetEnabled(canEnter);
	self.EntranceErrorText:SetText(failureReason);
	if self.entranceType == Enum.TieredEntranceType.Tale then
		self.EnterDelveButton:SetText(C_DelvesUI.HasActiveTale() and DELVES_DIFFICULTY_PICKER_CONTINUE or DELVES_DIFFICULTY_PICKER_ENTER);
	else
		self.EnterDelveButton:SetText(DELVES_DIFFICULTY_PICKER_ENTER);
	end
end

function DelvesDifficultyPickerFrameMixin:GetTierInfos()
	return self.tierInfos;
end

function DelvesDifficultyPickerFrameMixin:GetSelectedTierInfo()
	return self.selectedTierInfo;
end

function DelvesDifficultyPickerFrameMixin:SetSelectedTierInfo(tierInfo)
	self.selectedTierInfo = tierInfo;
	self:UpdatePortalButtonState();
end

function DelvesDifficultyPickerFrameMixin:GetPreviouslySelectedTierInfo()
	return self.previousSelectedTierInfo;
end

function DelvesDifficultyPickerFrameMixin:SetPreviouslySelectedTierInfo(tierInfo)
	self.previousSelectedTierInfo = tierInfo;
end

function DelvesDifficultyPickerFrameMixin:SelectedTierInfoChanged()
	local previousSelectedTier = self:GetPreviouslySelectedTierInfo();
	local currentTier = self:GetSelectedTierInfo();
	if not previousSelectedTier or not currentTier then
		return false;
	end
	return previousSelectedTier.tier ~= currentTier.tier;
end

function DelvesDifficultyPickerFrameMixin:SetInitialTier()
	DelvesDifficultyPickerFrame:SetSelectedTierInfo(nil);
	local pdeID = C_DelvesUI.GetTieredEntrancePDEID();
	local defaultTier = 0;
	local lastSelectedTier = GetCVarTableValue(LAST_TIER_SELECTED_CVAR, pdeID, defaultTier);

	if self.tierInfos then
		local firstTierInfo = self.tierInfos[1];
		DelvesDifficultyPickerFrame:SetSelectedTierInfo(firstTierInfo);
		DelvesDifficultyPickerFrame:SetPreviouslySelectedTierInfo(firstTierInfo);

		-- If last selected tier is 0, then the player is opening Delves for the first time. We'll force them to pick a tier.
		-- Otherwise, try to use their last selected tier. Failing that, use the highest unlocked tier
		if lastSelectedTier > 0 then
			local lastSelectedTierInfo = self.tierInfos[lastSelectedTier];

			if lastSelectedTierInfo and lastSelectedTierInfo.unlocked then
				DelvesDifficultyPickerFrame:SetSelectedTierInfo(lastSelectedTierInfo);
				DelvesDifficultyPickerFrame:SetPreviouslySelectedTierInfo(lastSelectedTierInfo);

			else
				for _, tierInfo in pairs(self.tierInfos) do
					if tierInfo.unlocked and tierInfo.tier > self.selectedTierInfo.tier then
						DelvesDifficultyPickerFrame:SetSelectedTierInfo(tierInfo);
						DelvesDifficultyPickerFrame:SetPreviouslySelectedTierInfo(tierInfo);
					else
						break;
					end
				end
			end
		end
	end
	self:SetupDropdown(self.entranceType);
	if self.selectedTierInfo then
		DelvesDifficultyPickerFrame:UpdateWidgets();
		DelvesDifficultyPickerFrame.DelveRewardsContainerFrame:SetRewards();
		DelvesDifficultyPickerFrame:UpdatePortalButtonState();
	end
end

function DelvesDifficultyPickerFrameMixin:SetupViewRewardButton(entranceType)
	local shown = entranceType == Enum.TieredEntranceType.Lairs;
	self.TieredEntranceViewRewardsButton:SetShown(shown);
end

function DelvesDifficultyPickerFrameMixin:UpdateWidgets()
	self.DelveBackgroundWidgetContainer:UnregisterForWidgetSet();
	self.DelveModifiersWidgetContainer:UnregisterForWidgetSet();
	self.Bg:Show();

	local backgroundWidgetSetID = C_DelvesUI.GetDelveEntranceBackgroundWidgetSetID();
	if (backgroundWidgetSetID) then
		self.DelveBackgroundWidgetContainer:RegisterForWidgetSet(backgroundWidgetSetID);
		self.Bg:Hide();
	end

	-- If level selected or player eligible for tier, show modifiers
	if self.selectedTierInfo then
		self.DelveModifiersWidgetContainer:RegisterForWidgetSet(self.selectedTierInfo.modifierUIWidgetSetID);
	end

	local hasAnyWidgetsShowing = self.DelveModifiersWidgetContainer:HasAnyWidgetsShowing();
	self.DelveModifiersWidgetContainer.ModifiersLabel:SetShown(hasAnyWidgetsShowing);

	self:UpdateBountifulWidgetVisualization();
end

function DelvesDifficultyPickerFrameMixin:UpdateBountifulWidgetVisualization()
	for _, widgetFrame in UIWidgetManager:EnumerateWidgetsByWidgetTag(BOUNTIFUL_DELVE_WIDGET_TAG) do
		local playerKeyState = GetPlayerKeyState();

		-- Cancel the model scene effect if player does not own any keys
		if playerKeyState ~= DelvesKeyState.Normal and widgetFrame.effectController then
			widgetFrame.effectController:CancelEffect();
			widgetFrame.effectController = nil;
		end

		-- Add glow animation if player owns at least one key
		if playerKeyState >= DelvesKeyState.Normal and not self.bountifulAnimFrame then
			self.bountifulAnimFrame = CreateFrame("FRAME", "BountifulWidgetAnimationFrame", widgetFrame, "BountifulWidgetAnimationTemplate");
			self.bountifulAnimFrame.FadeIn:Play();
			self.bountifulAnimFrame.RaysTranslation:Play();
		end

		if self.bountifulAnimFrame then
			self.bountifulAnimFrame:ClearAllPoints();
			self.bountifulAnimFrame:SetPoint("CENTER", widgetFrame, "CENTER", 0, -3);
		end
	end
end

local function EntranceTierSort(leftInfo, rightInfo)
	return leftInfo.tier < rightInfo.tier;
end

function CustomGossipFrameBaseMixin:SetupTiers()
	self.tierInfos = C_DelvesUI.GetDelveEntranceTiers();
	table.sort(self.tierInfos, EntranceTierSort);

	-- reselect and refresh selected tier info
	local selectedTierInfo = DelvesDifficultyPickerFrame:GetSelectedTierInfo();
	if selectedTierInfo then
		DelvesDifficultyPickerFrame:SetSelectedTierInfo(self.tierInfos[selectedTierInfo.tier]);
	end

	self:UpdatePortalButtonState();
end

function DelvesDifficultyPickerFrameMixin:TryShow(textureKit)
	self.textureKit = textureKit;
	self.entranceType = C_DelvesUI.GetTieredEntranceType();
	self.ScenarioLabel:SetText(C_DelvesUI.GetDelveEntranceTitleString() or DELVE_LABEL);
	self.Title:SetText(C_DelvesUI.GetDelveEntranceHeaderString());
	self.Description:SetText(C_DelvesUI.GetDelveEntranceDescriptionString());
	self:SetupTiers();
	ShowUIPanel(self);
end

function DelvesDifficultyPickerFrameMixin:OnHide()
	self.DelveBackgroundWidgetContainer:UnregisterForWidgetSet();
	self.DelveModifiersWidgetContainer:UnregisterForWidgetSet();
	self.DelveRewardsContainerFrame:Hide();
	FrameUtil.UnregisterFrameForEvents(self, DELVES_DIFFICULTY_PICKER_EVENTS);
	self.Dropdown:UnregisterCallback(DropdownButtonMixin.Event.OnMenuClose, self);
	self.Dropdown:UnregisterCallback(DropdownButtonMixin.Event.OnMenuOpen, self);
	C_PlayerInteractionManager.ClearInteraction(Enum.PlayerInteractionType.TieredEntrance);
	if self.bountifulAnimFrame then
		self.bountifulAnimFrame:Hide();
		self.bountifulAnimFrame = nil;
	end
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE);
end

--[[ Enter Button ]]
DelvesDifficultyPickerEnterDelveButtonMixin = {};

function DelvesDifficultyPickerEnterDelveButtonMixin:OnEnter()
	local selectedTierInfo = self:GetParent():GetSelectedTierInfo();
	local minLevel = C_DelvesUI.GetDelvesMinRequiredLevel();

	if minLevel and UnitLevel("player") < minLevel then
		self:SetEnabled(false);
		GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT", 225);
		GameTooltip_AddErrorLine(GameTooltip, DELVES_ENTRANCE_LEVEL_REQUIREMENT_ERROR:format(minLevel));
		GameTooltip:Show();
	elseif not selectedTierInfo then
		self:SetEnabled(false);
		GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT", 175);
		GameTooltip_AddErrorLine(GameTooltip, DELVES_ERR_SELECT_TIER);
		GameTooltip:Show();
	elseif not selectedTierInfo.unlocked then
		self:SetEnabled(false);
		GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT", 175);
		GameTooltip_AddErrorLine(GameTooltip, DELVES_ERR_TIER_INELIGIBLE);
		GameTooltip:Show();
	elseif DelvesDifficultyPickerFrame:SelectedTierInfoChanged() then
		local inParty = UnitInParty("player");
		local isPartyLeader = inParty and UnitIsGroupLeader("player");
		if isPartyLeader and C_DelvesUI.HasActiveLair() then
			GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT", 175);
			GameTooltip_AddErrorLine(GameTooltip, LAIRS_DIFFICULTY_CHANGED_WARNING);
			GameTooltip:Show();
		end
	elseif not DelvesDifficultyPickerFrame:CanEnterDelve() then
		if DelvesDifficultyPickerFrame.entranceType == Enum.TieredEntranceType.Lairs then
			local inParty = UnitInParty("player");
			local isPartyLeader = inParty and UnitIsGroupLeader("player");
			if inParty and not isPartyLeader and not C_DelvesUI.HasActiveLair() then
				GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT", 175);
				GameTooltip_AddErrorLine(GameTooltip, LAIRS_CANT_ENTER_BEFORE_LEADER);
				GameTooltip:Show();
			end

			-- cross-faction party cannot queue as LFG
			if inParty and C_PartyInfo.IsCrossFactionParty() and selectedTierInfo.queueAsLFG then
				GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT", 175);
				GameTooltip_AddErrorLine(GameTooltip, CROSS_FACTION_RAID_DUNGEON_FINDER_ERROR);
				GameTooltip:Show();
			end

		end
	else
		local partyTierEligibility = self:GetParent():GetPartyTierEligibility();
		local entranceTypeData = self:GetParent():GetTieredEntranceTypeData();
		local tieredEntranceProgress = {};
		if C_DelvesUI.HasActiveDelve() then
			tieredEntranceProgress = C_DelvesUI.GetActiveTieredEntranceProgress();
		end

		if partyTierEligibility ~= nil or #tieredEntranceProgress > 0 then
			GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT", 50);
			local ineligibleParty = false;
			if partyTierEligibility ~= nil then
				for playerName, maxEligibleLevel in pairs(partyTierEligibility) do
					if maxEligibleLevel < selectedTierInfo.tier then
						GameTooltip_AddErrorLine(GameTooltip, entranceTypeData.partyIneligibleTooltip:format(playerName), false);
						ineligibleParty = true;
					end
				end
			end

			if #tieredEntranceProgress > 0 then
				local completedCount = 0;
				for _, progressEntry in ipairs(tieredEntranceProgress) do
					if progressEntry.completed then
						completedCount = completedCount + 1;
					end
				end

				if DelvesDifficultyPickerFrame.entranceType == Enum.TieredEntranceType.Tale then
					GameTooltip_SetTitle(GameTooltip, WOWHACK_TIERED_ENTRANCE_PROGRESS_TOOLTIP_HEADER, GREEN_FONT_COLOR);
				end

				for _, progressEntry in ipairs(tieredEntranceProgress) do
					-- use an empty atlas if not completed to preserve string indentation
					local checkmarkAtlas = progressEntry.completed and "common-icon-checkmark" or "";
					local checkmarkMarkup = CreateAtlasMarkup(checkmarkAtlas, 16, 16, 0, -1);
					GameTooltip_AddColoredLine(GameTooltip, checkmarkMarkup .. " " .. progressEntry.description, progressEntry.completed and HIGHLIGHT_FONT_COLOR or GRAY_FONT_COLOR);
				end
			end

			if ineligibleParty or #tieredEntranceProgress > 0 then
				GameTooltip:Show();
			end
		end
	end
end

function DelvesDifficultyPickerEnterDelveButtonMixin:OnLeave()
	GameTooltip:Hide();
end

function DelvesDifficultyPickerEnterDelveButtonMixin:OnClick()
	local selectedTierInfo = DelvesDifficultyPickerFrame:GetSelectedTierInfo();
	if not selectedTierInfo then
		return;
	end
	C_DelvesUI.SelectDelveEntranceTier(selectedTierInfo.tier);
	if DelvesDifficultyPickerFrame.entranceType == Enum.TieredEntranceType.Tale then
		HideUIPanel(DelvesDifficultyPickerFrame);
	end
end

function DelvesDifficultyPickerFrameMixin:OnPartyEligibilityChanged(playerName, maxEligibleLevel)
	self.partyTierEligibility[playerName] = maxEligibleLevel;
end

function DelvesDifficultyPickerFrameMixin:GetPartyTierEligibility()
	return self.partyTierEligibility;
end

--[[ Rewards Container + Buttons ]]
DelveRewardsContainerFrameMixin = {};

local REWARDS_SCROLL_SPACING = 5;

function DelveRewardsContainerFrameMixin:OnLoad()
	local function RewardResetter(framePool, frame)
		SetItemButtonTexture(frame, nil);
		SetItemButtonQuality(frame, nil);
		SetItemButtonCount(frame, nil);
		frame.Name:SetText("");
		frame.Name:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB());
		if frame.itemCancelFunc then
			frame.itemCancelFunc();
		end
		frame.id = nil;
		frame.rewardType = nil;
		frame.quantity = nil;
		frame.tooltipQuantity = nil;
		frame.isCurrencyContainer = nil;
		frame.context = nil;
		frame.itemLink = nil;
		frame.itemCancelFunc = nil;
		frame:ClearAllPoints();
		frame:Hide();
	end

	self.rewardPool = CreateFramePool("FRAME", self, "DelveRewardItemButtonTemplate", RewardResetter);

	local function InitializeReward(button, rewardInfo)
		if button.itemCancelFunc then
			button.itemCancelFunc();
		end
		button.itemCancelFunc = nil;
		button.itemLink = nil;
		SetItemButtonTexture(button, rewardInfo.texture);
		SetItemButtonQuality(button, rewardInfo.quality);
		button.Name:SetText(rewardInfo.name);

		local colorData = ColorManager.GetColorDataForItemQuality(rewardInfo.quality);
		if colorData then
			button.Name:SetTextColor(colorData.color:GetRGB());
		end

		if rewardInfo.quantity and rewardInfo.quantity > 1 then
			SetItemButtonCount(button, rewardInfo.quantity);
		end

		button.id = rewardInfo.id;
		button.rewardType = rewardInfo.rewardType;
		button.quantity = rewardInfo.quantity;
		button.tooltipQuantity = rewardInfo.tooltipQuantity;
		if rewardInfo.tooltipQuantity then
			button.quantity = rewardInfo.tooltipQuantity;
		end
		button.isCurrencyContainer = rewardInfo.isCurrencyContainer;
		button.context = rewardInfo.context;
		button:Show();
	end

	local defaultPad = 5;
	local view = CreateScrollBoxListLinearView(defaultPad, defaultPad, defaultPad, defaultPad, REWARDS_SCROLL_SPACING);
	view:SetElementInitializer("DelveRewardItemButtonTemplate", InitializeReward);

	ScrollUtil.InitScrollBoxListWithScrollBar(self.ScrollBox, self.ScrollBar, view);
end

function DelveRewardsContainerFrameMixin:SetRewards()
	if not DelvesDifficultyPickerFrame:GetSelectedTierInfo() then
		return;
	end

	local continuableContainer = ContinuableContainer:Create();
	local tierRewards = DelvesDifficultyPickerFrame:GetSelectedTierInfo().rewards;
	local rewardInfo = {};

	self.rewardPool:ReleaseAll();

	if not tierRewards then
		return;
	end

	for _, reward in ipairs(tierRewards) do
		if reward.rewardType == Enum.TieredEntranceRewardType.Item then
			local item = Item:CreateFromItemID(reward.id);
			continuableContainer:AddContinuable(item);
		else
			local isCurrencyContainer = C_CurrencyInfo.IsCurrencyContainer(reward.id, reward.quantity);
			if isCurrencyContainer then
				local name, texture, quantity, quality = CurrencyContainerUtil.GetCurrencyContainerInfo(reward.id, reward.quantity);
				table.insert(rewardInfo, {id = reward.id, rewardType = reward.rewardType, texture = texture, quantity = quantity, tooltipQuantity = reward.quantity, quality = quality, name = name, isCurrencyContainer = true});
			else
				local currencyInfo = C_CurrencyInfo.GetCurrencyInfo(reward.id);
				table.insert(rewardInfo, {id = reward.id, rewardType = reward.rewardType, texture = currencyInfo.iconFileID, quantity = reward.quantity, quality = currencyInfo.quality, name = currencyInfo.name, isCurrencyContainer = false});
			end
		end
	end

	continuableContainer:ContinueOnLoad(function()
		for  _, reward in ipairs(tierRewards) do
			if	reward.rewardType == Enum.TieredEntranceRewardType.Item then
				local name, _, quality, _, _, _, _, _, _, itemIcon = C_Item.GetItemInfo(reward.id);
				local contextQuality = reward.context and C_Item.GetDelvePreviewItemQuality(reward.id, reward.context) or nil;
				table.insert(rewardInfo, {id = reward.id, rewardType = reward.rewardType, quality = contextQuality or quality, quantity = reward.quantity, texture = itemIcon, name = name, context = reward.context});
			end
		end

		if #rewardInfo > 0 then
			local dataProvider = CreateDataProvider();

			for i, reward in ipairs(rewardInfo) do
				dataProvider:Insert(reward);
			end

			local buttonTemplateInfo = C_XMLUtil.GetTemplateInfo("DelveRewardItemButtonTemplate");
			local buttonHeight = buttonTemplateInfo.height;
			local numItems = math.min(#rewardInfo, MAX_NUM_REWARDS);
			local newHeight = self.RewardText:GetHeight() + ((buttonHeight + REWARDS_SCROLL_SPACING) * numItems);
			self:SetHeight(newHeight);
			self.ScrollBox:SetHeight(newHeight - REWARDS_SCROLL_SPACING);

			local scrollWidthPadding = 4;
			self.ScrollBox:SetWidth(buttonTemplateInfo.width + scrollWidthPadding);

			self.ScrollBox:SetDataProvider(dataProvider);
			self.ScrollBar:SetShown((#rewardInfo) > MAX_NUM_REWARDS);

			self:Show();
		end
	end);
end

DelveRewardsButtonMixin = {};

function DelveRewardsButtonMixin:OnEnter()
	if not self.id then
		return;
	end

	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	if self.rewardType == Enum.TieredEntranceRewardType.Currency then
		if self.isCurrencyContainer then
			local currencyLink = C_CurrencyInfo.GetCurrencyLink(self.id, self.quantity);
			GameTooltip:SetHyperlink(currencyLink);
		else
			GameTooltip:SetCurrencyByID(self.id);
		end
		GameTooltip:Show();
		return;
	end

	local item = Item:CreateFromItemID(self.id);
	self.itemLink = nil;
	self.itemCancelFunc = item:ContinueWithCancelOnItemLoad(function()
		if GameTooltip:GetOwner() == self then
			if self.context then
				self.itemLink = C_Item.GetDelvePreviewItemLink(self.id, self.context);
			else
				self.itemLink = item:GetItemLink();
			end
			GameTooltip:SetHyperlink(self.itemLink);
			GameTooltip:Show();
		end
	end);
end

function DelveRewardsButtonMixin:OnUpdate()
	if self.rewardType ~= Enum.TieredEntranceRewardType.Item then
		return;
	end

	if TooltipUtil.ShouldDoItemComparison(GameTooltip) then
		GameTooltip_ShowCompareItem(GameTooltip);
	else
		GameTooltip_HideShoppingTooltips(GameTooltip);
	end
end

function DelveRewardsButtonMixin:OnMouseDown()
	if self.rewardType ~= Enum.TieredEntranceRewardType.Item or not self.itemLink then
		return;
	end

	if IsModifiedClick() then
		HandleModifiedItemClick(self.itemLink);
	end
end

function DelveRewardsButtonMixin:OnLeave()
	if self.itemCancelFunc then
		self.itemCancelFunc();
		self.itemCancelFunc = nil;
	end
	GameTooltip:Hide();
end

--[[ Difficulty Dropdown ]]
DelvesDifficultyPickerDropdownMixin = {};

function DelvesDifficultyPickerDropdownMixin:OnEnter()
	if not self:IsEnabled() then
		local entranceTypeData = DelvesDifficultyPickerFrame:GetTieredEntranceTypeData();
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
		local errorText = GetTieredEntranceText(entranceTypeData.dropdownDisabledTooltip, self.text);
		GameTooltip_AddErrorLine(GameTooltip, errorText);
		GameTooltip:Show();
	end
end

function DelvesDifficultyPickerDropdownMixin:OnLeave()
	GameTooltip:Hide();
end



--[[ TieredEntranceViewRewards Button ]]
TieredEntranceViewRewardsMixin = CreateFromMixins(ButtonStateBehaviorMixin);
function TieredEntranceViewRewardsMixin:OnClick()
	local mapID = C_DelvesUI.GetDelveEntranceMapID();
	local instanceID = C_EncounterJournal.GetInstanceForGameMap(mapID)

	local selectedTierInfo = DelvesDifficultyPickerFrame:GetSelectedTierInfo();
	local difficultyID = selectedTierInfo and selectedTierInfo.difficultyID or 0;

	OpenEncounterJournalToTieredEntrance(instanceID, difficultyID);
end

-- Overridden.
function TieredEntranceViewRewardsMixin:OnButtonStateChanged()
	local atlas = self:IsDown() and "lair-button-reward-pressed" or "lair-button-reward";
	self:SetHighlightAtlas(atlas, "ADD");
end
