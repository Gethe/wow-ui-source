
MAX_ARENA_TEAM_MEMBERS = 10;

BATTLEGROUND_BUTTON_HEIGHT = 40;

local MAX_SHOWN_BATTLEGROUNDS = 8;
local NO_ARENA_SEASON = 0;

local SEASON_STATE_OFFSEASON = 1;
local SEASON_STATE_PRESEASON = 2;
local SEASON_STATE_ACTIVE = 3;
local SEASON_STATE_DISABLED = 4;

local HORDE_PLAYER_FACTION_GROUP_NAME = PLAYER_FACTION_GROUP[PLAYER_FACTION_GROUP.Horde];
local ALLIANCE_PLAYER_FACTION_GROUP_NAME = PLAYER_FACTION_GROUP[PLAYER_FACTION_GROUP.Alliance];

local function InitializeRoleListOnFrame(frame)
	if not frame or not frame.RoleList then
		return;
	end

	local function GetPVPFrame()
		return frame;
	end

	for index, roleIcon in ipairs(frame.RoleList.RoleIcons) do
		roleIcon.checkButton.GetPVPFrame = GetPVPFrame;
	end
end

---------------------------------------------------------------
-- PVP FRAME
---------------------------------------------------------------

local DEFAULT_BG_TEXTURE = "Interface\\PVPFrame\\RandomPVPIcon";

PVPCasualActivityButtonMixin = {};

function PVPCasualActivityButtonMixin:OnClick()
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
	HonorFrameBonusFrame_SelectButton(self);
end

function PVPCasualActivityButtonMixin:OnEnter()
	if (not self.tooltipTableKey) then
		return;
	end

	local tooltipTbl = BONUS_BUTTON_TOOLTIPS[self.tooltipTableKey];

	if (not tooltipTbl) then
		return;
	end

	if (tooltipTbl.func) then
		tooltipTbl.func(self);
	else
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
		GameTooltip:SetText(_G["BONUS_BUTTON_"..tooltipTbl.tooltipKey.."_TITLE"], 1, 1, 1);
		GameTooltip:AddLine(_G["BONUS_BUTTON_"..tooltipTbl.tooltipKey.."_DESC"], nil, nil, nil, true);
		GameTooltip:Show();
	end
end

function PVPCasualActivityButtonMixin:OnMouseDown()
	if ( self:IsEnabled() ) then
		self.Anchor:SetPoint("TOPLEFT", -1, -1);
	end
end

function PVPCasualActivityButtonMixin:OnMouseUp()
	self.Anchor:SetPoint("TOPLEFT", 0, 0);
end

function PVPCasualActivityButtonMixin:OnLeave()
	GameTooltip_Hide();
end

function PVPCasualActivityButtonMixin:OnShow()
	self.Title:SetPoint("RIGHT", self.Anchor, "RIGHT", -60, -1);
end

function PVPCasualActivityButtonMixin:OnHide()
	self.Title:SetPoint("RIGHT", self.Anchor, "RIGHT", -20, -1);
end

PVPSpecialEventButtonMixin = CreateFromMixins(PVPCasualActivityButtonMixin);

function PVPSpecialEventButtonMixin:OnEnter()
	PVPCasualActivityButtonMixin.OnEnter(self);
	self.NewAlert:ClearAlert();
end

function PVPSpecialEventButtonMixin:OnShow()
	PVPCasualActivityButtonMixin.OnShow(self);
	self.NewAlert:ValidateIsShown();
end

PVPSpecialEventLabelMixin = CreateFromMixins(NewFeatureLabelMixin);

function PVPSpecialEventLabelMixin:ClearAlert()
	NewFeatureLabelMixin.ClearAlert(self);
	SetCVarBitfield("closedInfoFrames", LE_FRAME_TUTORIAL_PVP_SPECIAL_EVENT, true);
end

function PVPSpecialEventLabelMixin:ValidateIsShown()
	self:SetShown(not GetCVarBitfield("closedInfoFrames", LE_FRAME_TUTORIAL_PVP_SPECIAL_EVENT));
end

function PVPUIFrame_OnLoad(self)
	if (UnitFactionGroup("player") == HORDE_PLAYER_FACTION_GROUP_NAME) then
		HonorFrame.BonusFrame.WorldBattlesTexture:SetAtlas("pvpqueue-background-casual-horde", true)
	else
		HonorFrame.BonusFrame.WorldBattlesTexture:SetAtlas("pvpqueue-background-casual-alliance", true)
	end

	RequestPVPRewards();

	RequestRandomBattlegroundInstanceInfo();

	self:RegisterEvent("BATTLEFIELDS_CLOSED");

	self:RegisterEvent("VARIABLES_LOADED");
	self:RegisterEvent("PVP_ROLE_UPDATE");
	self:RegisterEvent("UPDATE_BATTLEFIELD_STATUS");

	self.update = function(self, panel) return PVPQueueFrame_Update(PVPQueueFrame, panel); end
	self.getSelection = function(self) return PVPQueueFrame_GetSelection(PVPQueueFrame); end

	self.waitingOnItems = {};

	PVPQueueFrame_ShowFrame(HonorFrame);
end

function PVPUIFrame_OnShow(self)
	if Kiosk.IsEnabled() then
		self:Hide();
		return;
	end
	UpdateMicroButtons();
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN);
	RequestPVPRewards();

	PVPUIFrame_UpdateSelectedRoles();
	PVPUIFrame_UpdateRolesChangeable();
	PVPUIFrame_EvaluateHelpTips(self);

	EventRegistry:TriggerEvent("PlunderstormQueueTutorial.Update");
end

function PVPUIFrame_OnHide(self)
	UpdateMicroButtons();
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE);
	ClearBattlemaster();

	EventRegistry:TriggerEvent("PlunderstormQueueTutorial.Update");
end

function PVPUIFrame_OnEvent(self, event, ...)
	if (event == "BATTLEFIELDS_CLOSED") then
		if (self:IsShown()) then
			self:GetParent():Hide();
		end
	elseif ( event == "VARIABLES_LOADED" or event == "PVP_ROLE_UPDATE" ) then
		PVPUIFrame_UpdateSelectedRoles();
		PVPUIFrame_UpdateRolesChangeable();
	elseif ( event == "UPDATE_BATTLEFIELD_STATUS" ) then
		PVPUIFrame_UpdateRolesChangeable();
	elseif ( event == "GET_ITEM_INFO_RECEIVED" ) then
		local id = ...;
		if (tContains(self.waitingOnItems, id)) then
			tDeleteItem(self.waitingOnItems, id);

			HonorFrameBonusFrame_Update();
			ConquestFrame_Update(ConquestFrame);
		end

		if (#self.waitingOnItems == 0) then
			self:UnregisterEvent("GET_ITEM_INFO_RECEIVED");
		end
	end
end

function PVPUIFrame_AddItemWait(itemid)
	local self = PVPUIFrame;

	if (not tContains(self.waitingOnItems, itemid)) then
		tinsert(self.waitingOnItems, itemid);
		self:RegisterEvent("GET_ITEM_INFO_RECEIVED");
	end
end

function PVPUIFrame_ToggleFrame(sidePanelName, selection)
	local self = PVPUIFrame;
	if ( self:IsShown() ) then
		HideUIPanel(self);
	else
		ShowUIPanel(self);
	end
end

function PVPUIFrame_EvaluateHelpTips(self)
	if not GetCVarBitfield("closedInfoFramesAccountWide", Enum.FrameTutorialAccount.LFGList) and UnitLevel("player") >= 90 then
		local helpTipInfo = {
			text = LFG_LIST_TUTORIAL_ALERT,
			buttonStyle = HelpTip.ButtonStyle.Close,
			cvarBitfield = "closedInfoFramesAccountWide",
			bitfieldFlag = Enum.FrameTutorialAccount.LFGList,
			targetPoint = HelpTip.Point.TopEdgeCenter,
			checkCVars = true,
		};
		HelpTip:Show(self, helpTipInfo, PVPQueueFrame.CategoryButton3);
	end
end

function PVPUIFrame_RoleButtonClicked(self)
	PVPUIFrame_SetRoles(self:GetPVPFrame());
end

function PVPUIFrame_SetRoles(frame)
	SetPVPRoles(frame.RoleList.TankIcon.checkButton:GetChecked(),
		frame.RoleList.HealerIcon.checkButton:GetChecked(),
		frame.RoleList.DPSIcon.checkButton:GetChecked());
	LFG_UpdateAllRoleCheckboxes();
end

function PVPUIFrame_UpdateRolesChangeable()
	PVPUIFrame_UpdateAvailableRoles(HonorFrame.RoleList.TankIcon, HonorFrame.RoleList.HealerIcon, HonorFrame.RoleList.DPSIcon);
	PVPUIFrame_UpdateRoleShortages(HonorFrame_GetSelectedModeRoleShortageBonus(), HonorFrame.RoleList.RoleIcons);

	PVPUIFrame_UpdateAvailableRoles(ConquestFrame.RoleList.TankIcon, ConquestFrame.RoleList.HealerIcon, ConquestFrame.RoleList.DPSIcon);
	PVPUIFrame_UpdateRoleShortages(ConquestFrame_GetSelectedModeRoleShortageBonus(), ConquestFrame.RoleList.RoleIcons);

	PVPUIFrame_UpdateAvailableRoles(TrainingGroundsFrame.RoleList.TankIcon, TrainingGroundsFrame.RoleList.HealerIcon, TrainingGroundsFrame.RoleList.DPSIcon);
	-- No role shortages for Training Grounds

	EventRegistry:TriggerEvent("PVPUI.AvailablePVPRolesUpdated");
end

function PVPUIFrame_UpdateAvailableRoles(tankButton, healButton, dpsButton)
	return LFG_UpdateAvailableRoles(tankButton, healButton, dpsButton);
end

function PVPUIFrame_UpdateRoleShortages(roleShortageBonus, roleButtons)
	for index, roleButton in ipairs(roleButtons) do
		local roleHasShortage = (roleShortageBonus ~= nil) and tContains(roleShortageBonus.validRoles, roleButton.role);
		-- Always use the "rare" coin icon for PVP Call to Arms
		local incentiveIndex = roleHasShortage and LFG_ROLE_SHORTAGE_RARE or nil;
		LFG_SetRoleIconIncentive(roleButton, incentiveIndex);
		roleButton:EnableRoleShortagePulseAnim(roleButton:IsEnabled() and roleHasShortage);
	end
end

function PVPUIFrame_UpdateSelectedRoles()
	local tank, healer, dps = GetPVPRoles();
	HonorFrame.RoleList.TankIcon.checkButton:SetChecked(tank);
	HonorFrame.RoleList.HealerIcon.checkButton:SetChecked(healer);
	HonorFrame.RoleList.DPSIcon.checkButton:SetChecked(dps);

	ConquestFrame.RoleList.TankIcon.checkButton:SetChecked(tank);
	ConquestFrame.RoleList.HealerIcon.checkButton:SetChecked(healer);
	ConquestFrame.RoleList.DPSIcon.checkButton:SetChecked(dps);

	TrainingGroundsFrame.RoleList.TankIcon.checkButton:SetChecked(tank);
	TrainingGroundsFrame.RoleList.HealerIcon.checkButton:SetChecked(healer);
	TrainingGroundsFrame.RoleList.DPSIcon.checkButton:SetChecked(dps);
end

function PVPUIFrame_ConfigureRewardFrame(rewardFrame, honor, experience, itemRewards, currencyRewards, roleShortageBonus)
	local itemID, currencyID;
	local rewardTexture, rewardQuantity;
	rewardFrame.conquestAmount = 0;

	-- artifact-level currency trumps item
	if currencyRewards then
		for i, reward in ipairs(currencyRewards) do
			if(reward.id ~= Constants.CurrencyConsts.ECHOES_OF_NYALOTHA_CURRENCY_ID or #currencyRewards == 1) then
				local currencyInfo = C_CurrencyInfo.GetCurrencyInfo(reward.id);
				local name = currencyInfo.name;
				local texture = currencyInfo.iconFileID;
				local quality = currencyInfo.quality;
				if quality == Enum.ItemQuality.Artifact then
					local quantity;
					name, texture, quantity, quality = CurrencyContainerUtil.GetCurrencyContainerInfo(reward.id, reward.quantity, name, texture, quality);
					currencyID = reward.id;
					rewardTexture = texture;
					rewardQuantity = reward.quantity;
				elseif reward.id == Constants.CurrencyConsts.CONQUEST_CURRENCY_ID then
					rewardFrame.conquestAmount = reward.quantity;
					rewardTexture = rewardTexture or texture;
				end
			end
		end
	end

	if not currencyID and itemRewards then
		local reward = itemRewards[1];
		if reward then
			itemID = reward.id;
			rewardTexture = reward.texture;
			rewardQuantity = reward.quantity;
		end
	end

	if not rewardTexture then
		if honor and honor > 0 then
			local currencyInfo = C_CurrencyInfo.GetBasicCurrencyInfo(Constants.CurrencyConsts.HONOR_CURRENCY_ID, honor);
			if currencyInfo then
				rewardTexture = currencyInfo.icon;
			end
		elseif experience and experience > 0 then
			rewardTexture = "Interface\\Icons\\xp_icon"
		end
	end

	rewardFrame.RoleShortageBonus:Init(roleShortageBonus);
	rewardFrame:RefreshRoleShortageBonus();

	if rewardTexture then
		rewardFrame.Icon:SetTexture(rewardTexture);
		rewardFrame.honor = honor;
		rewardFrame.experience = experience;
		rewardFrame.itemID = itemID;
		rewardFrame.currencyID = currencyID;
		rewardFrame.quantity = rewardQuantity;
		rewardFrame:Show();
	else
		rewardFrame:Hide();
	end
end

---------------------------------------------------------------
-- CATEGORY FRAME
---------------------------------------------------------------

local pvpFrames = { "HonorFrame", "ConquestFrame", "LFGListPVPStub", "TrainingGroundsFrame", "PlunderstormFrame" }

function PVPQueueFrame_OnLoad(self)
	--set up side buttons
	self.CategoryButton1.Icon:SetTexture("Interface\\Icons\\achievement_bg_winwsg");
	self.CategoryButton1.Name:SetText(PVP_TAB_HONOR);

	self.CategoryButton2.Icon:SetTexture("Interface\\Icons\\achievement_bg_killxenemies_generalsroom");
	self.CategoryButton2.Name:SetText(PVP_TAB_CONQUEST);

	self.CategoryButton3.Icon:SetTexture("Interface\\Icons\\Achievement_General_StayClassy");
	self.CategoryButton3.Name:SetText(PVP_TAB_GROUPS);

	self.CategoryButton4.Icon:SetTexture("Interface\\Icons\\ability_hunter_focusedaim");
	self.CategoryButton4.Name:SetText(PVP_TAB_TRAINING_GROUNDS);

	self.CategoryButton5.Icon:SetAtlas("plunderstorm-pvpqueue-catergory-icon");
	self.CategoryButton5.Name:SetText(WOW_LABS_PLUNDERSTORM_CATEGORY);

	PVPQueueFrame_UpdateAnchoringForAvailableModes(self);

	-- disable unusable side buttons
	local disabledButtons = false;
	local canUse, failureReason = C_PvP.CanPlayerUseRatedPVPUI();
	if not canUse then
		disabledButtons = true;
		PVPQueueFrame_SetCategoryButtonState(self.CategoryButton2, false);
		self.CategoryButton2.tooltip = failureReason;
	end

	canUse, failureReason = C_LFGInfo.CanPlayerUsePremadeGroup();
	if not canUse then
		disabledButtons = true;
		PVPQueueFrame_SetCategoryButtonState(self.CategoryButton3, false);
		self.CategoryButton3.tooltip = failureReason;
	end

	canUse, failureReason = C_PvP.CanPlayerUseTrainingGroundsUI();
	if not canUse then
		disabledButtons = true;
		PVPQueueFrame_SetCategoryButtonState(self.CategoryButton4, false);
		self.CategoryButton4.tooltip = failureReason;
	end

	if disabledButtons then
		PVPQueueFrame:SetScript("OnEvent", PVPQueueFrame_OnEvent);
		PVPQueueFrame:RegisterEvent("PLAYER_LEVEL_CHANGED");
	end

	-- set up accessors
	self.getSelection = PVPQueueFrame_GetSelection;
	self.update = PVPQueueFrame_Update;

	--register for events
	self:RegisterEvent("UPDATE_BATTLEFIELD_STATUS");
	self:RegisterEvent("ZONE_CHANGED");
	self:RegisterEvent("ZONE_CHANGED_NEW_AREA");
	self:RegisterEvent("PVP_RATED_STATS_UPDATE");
	self:RegisterEvent("PVP_REWARDS_UPDATE");
	self:RegisterEvent("BATTLEFIELDS_SHOW");
	self:RegisterEvent("ARENA_SEASON_WORLD_STATE");
end

function PVPQueueFrame_UpdateAnchoringForAvailableModes(self)
	-- Normally we display 4 category buttons in the UI.
	-- If Plunderstorm is up then we need to display 5, which requires various visual tweaks to get things to fit.

	-- First, we set the topmost button
	self.CategoryButton1:SetPoint("TOPLEFT", self, "TOPLEFT", 10, -66);

	-- Next we hide/show the Plunderstorm button
	local plunderstormAvailable = C_GameRules.GetCurrentEventRealmQueues() ~= Enum.EventRealmQueues.None and C_LobbyMatchmakerInfo.GetQueueFromMainlineEnabled();
	self.CategoryButton5:SetShown(plunderstormAvailable);

	-- Finally, update the art size and button spacing for the number of elements we're showing
	local shouldShrinkButtons = plunderstormAvailable;
	for index, button in ipairs(self.CategoryButtons) do
		local iconSize = shouldShrinkButtons and 46 or 66;
		button.Icon:SetSize(iconSize, iconSize);

		local ringSizeX, ringSizeY = shouldShrinkButtons and 67 or 95, shouldShrinkButtons and 68 or 96;
		button.Ring:SetSize(ringSizeX, ringSizeY);
		local ringOffsetX, ringOffsetY = shouldShrinkButtons and -5 or -12, -1;
		button.Ring:SetPoint("LEFT", ringOffsetX, ringOffsetY);

		-- Update the spacing between buttons based on their size
		local isFirstButton = index == 1;
		if not isFirstButton then
			local point, relativeTo, relativePoint, offsetX, offsetY = button:GetPoint(1);
			button:SetPoint("TOP", relativeTo, "BOTTOM", 0, shouldShrinkButtons and -11 or -23);
		end
	end
end

function PVPQueueFrame_OnEvent(self, event, ...)
	if (event == "PLAYER_LEVEL_CHANGED") then
		local canUseRated = C_PvP.CanPlayerUseRatedPVPUI();
		local canUsePremade = C_LFGInfo.CanPlayerUsePremadeGroup();
		local canUseTrainingGrounds = C_PvP.CanPlayerUseTrainingGroundsUI();
		if canUseRated then
			PVPQueueFrame_SetCategoryButtonState(self.CategoryButton2, true);
			self.CategoryButton2.tooltip = nil;
		end
		if canUsePremade then
			self.CategoryButton3.tooltip = nil;
			PVPQueueFrame_SetCategoryButtonState(self.CategoryButton3, true);
		end
		if canUseTrainingGrounds then
			PVPQueueFrame_SetCategoryButtonState(self.CategoryButton4, true);
			self.CategoryButton4.tooltip = nil;
		end
		if canUseRated and canUsePremade and canUseTrainingGrounds then
			self:UnregisterEvent("PLAYER_LEVEL_CHANGED");
		end
	elseif ( event == "UPDATE_BATTLEFIELD_STATUS" or event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED") then
		PVP_UpdateStatus();
	elseif ( event == "BATTLEFIELDS_SHOW" ) then
		local isArena, bgID = ...;
		if (isArena) then
			PVEFrame_ShowFrame("PVPUIFrame", ConquestFrame);
		else
			PVEFrame_ShowFrame("PVPUIFrame", HonorFrame);
			HonorFrame_SetType("specific");
			HonorFrameSpecificList_FindAndSelectBattleground(bgID);
		end
	elseif event == "ARENA_SEASON_WORLD_STATE" then
		if self:IsVisible() then
			PVPQueueFrame_UpdateTitle();
		end
	end
end

function PVPQueueFrame_SetCategoryButtonState(button, enabled)
	if ( enabled ) then
		button.Background:SetTexCoord(0.00390625, 0.87890625, 0.75195313, 0.83007813);
		button.Name:SetFontObject("GameFontNormalLarge");
	else
		button.Background:SetTexCoord(0.00390625, 0.87890625, 0.67187500, 0.75000000);
		button.Name:SetFontObject("GameFontDisableLarge");
	end
	button.Icon:SetDesaturated(not enabled);
	button.Ring:SetDesaturated(not enabled);
	button:SetEnabled(enabled);
end

function PVPQueueFrame_GetSelection(self)
	return self.selection;
end

function PVPQueueFrame_Update(self, frame)
	PVPQueueFrame_ShowFrame(frame);
end

function PVPQueueFrame_OnShow(self)
	if (UnitFactionGroup("player") == HORDE_PLAYER_FACTION_GROUP_NAME) then
		PVEFrame:SetPortraitToAsset("Interface\\Icons\\INV_BannerPVP_01");
	else
		PVEFrame:SetPortraitToAsset("Interface\\Icons\\INV_BannerPVP_02");
	end

	PVPQueueFrame_SetPrestige(self);
	PVPQueueFrame_UpdateTitle();

	PVEFrame.TopTileStreaks:Show()

	local canUsePlunderButton = not (IsTrialAccount() or IsVeteranTrialAccount());
	local failureReason = WOWLABS_SUB_REQUIRED;
	if not canUsePlunderButton then
		PVPQueueFrame_SetCategoryButtonState(self.CategoryButton5, false);
		self.CategoryButton5.tooltip = failureReason;

		return;
	end

	canUsePlunderButton = not C_PlayerInfo.IsPlayerNPERestricted();
	failureReason = FEATURE_NOT_YET_AVAILABLE;
	if not canUsePlunderButton then
		PVPQueueFrame_SetCategoryButtonState(self.CategoryButton5, false);
		self.CategoryButton5.tooltip = failureReason;

		return;
	end

	self.CategoryButton5.tooltip = nil;
	PVPQueueFrame_SetCategoryButtonState(self.CategoryButton5, true);
end

function PVPQueueFrame_UpdateTitle()
	if ConquestFrame.seasonState == SEASON_STATE_PRESEASON then
		PVEFrame:SetTitle(PLAYER_V_PLAYER_PRE_SEASON);
	elseif ConquestFrame.seasonState == SEASON_STATE_OFFSEASON then
		PVEFrame:SetTitle(PLAYER_V_PLAYER_OFF_SEASON);
	else
		PVEFrame:SetTitleFormatted(PLAYER_V_PLAYER_SEASON, PVPUtil.GetCurrentSeasonNumber());
	end
end

function PVPQueueFrame_SetPrestige(self)
	local parent = self:GetParent():GetParent();
	local factionGroup = UnitFactionGroup("player");
	local frame = self.PrestigePortrait;
	frame.PortraitBackground:Hide();
	frame.SmallWreath:SetShown(false);
	PVPQueueFrame_UpdateTitle();
end

--WARNING - You probably want to call PVEFrame_ShowFrame("PVPUIFrame", "frameName") instead
function PVPQueueFrame_ShowFrame(frame)
	frame = frame or PVPQueueFrame.selection or HonorFrame;
	-- hide the other frames and select the right button
	for index, frameName in pairs(pvpFrames) do
		local pvpFrame = _G[frameName];
		if ( pvpFrame == frame ) then
			PVPQueueFrame_SelectButton(index);
		else
			pvpFrame:Hide();
		end
	end

	PVPQueueFrame.selection = frame;
	frame:Show();
	local width = PVE_FRAME_BASE_WIDTH;
	width = width + PVPQueueFrame.HonorInset:Update();
	PVEFrame:SetWidth(width);
	PVPUIFrame:SetWidth(width);
	UpdateUIPanelPositions(PVEFrame);
end

function PVPQueueFrame_SelectButton(index)
	local self = PVPQueueFrame;
	for i = 1, #pvpFrames do
		local button = self.CategoryButtons[i];
		if ( i == index ) then
			button.Background:SetTexCoord(0.00390625, 0.87890625, 0.59179688, 0.66992188);
		else
			button.Background:SetTexCoord(0.00390625, 0.87890625, 0.75195313, 0.83007813);
		end
	end
end

function PVPQueueFrameButton_OnClick(self)
	local frameName = pvpFrames[self:GetID()];
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN);
	PVPQueueFrame_ShowFrame(_G[frameName]);
end

function PVPQueueFrameButton_OnEnter(self)
	if ( self.tooltip ) then
		GameTooltip:SetOwner(self, "ANCHOR_TOP");
		GameTooltip_AddNormalLine(GameTooltip, self.tooltip);
		GameTooltip:Show();
	end
end

function PVPQueueFrameButton_OnLeave(self)
	if ( GameTooltip:GetOwner() == self ) then
		GameTooltip:Hide();
	end
end

function PVPQueueFrame_GetSeasonJourneyRewardDisplays()
	local honorInset = PVPQueueFrame.HonorInset;
	local seasonJourneyRewardDisplays =
	{
		honorInset.CasualPanel.SeasonJourneyDisplay.RewardDisplay,
		honorInset.RatedPanel.SeasonJourneyDisplay.RewardDisplay,
		honorInset.TrainingGroundsPanel.SeasonJourneyDisplay.RewardDisplay,
	};
	return seasonJourneyRewardDisplays;
end

---------------------------------------------------------------
-- HONOR FRAME
---------------------------------------------------------------

local MIN_BONUS_HONOR_LEVEL;
local HONOR_REWARD_QUEST_ID = 54748;

function HonorFrame_OnLoad(self)
	local view = CreateScrollBoxListLinearView();
	view:SetElementInitializer("PVPSpecificBattlegroundButtonTemplate", function(button, elementData)
		HonorFrame_InitSpecificButton(button, elementData);
	end);
	view:SetPadding(1,0,2,0,0);

	ScrollUtil.InitScrollBoxListWithScrollBar(self.SpecificScrollBox, self.SpecificScrollBar, view);

	-- min level for bonus frame
	MIN_BONUS_HONOR_LEVEL = (C_PvP.GetRandomBGInfo()).minLevel;
	
	if ( UnitLevel("player") < MIN_BONUS_HONOR_LEVEL ) then
		HonorFrame_SetType("specific");
	else
		HonorFrame_SetType("bonus");
	end

	self.TypeDropdown:SetWidth(180);
	self.TypeDropdown:SetupMenu(function(dropdown, rootDescription)
		rootDescription:SetTag("MENU_PVPUI_TYPE");

		local function IsSelected(pvpType)
			return HonorFrame.type == pvpType;
		end
		
		local function SetSelected(pvpType)
			HonorFrame_SetTypeInternal(pvpType);
		end

		local bonusRadio = rootDescription:CreateRadio(BONUS_BATTLEGROUNDS, IsSelected, SetSelected, "bonus");

		if ( UnitLevel("player") < MIN_BONUS_HONOR_LEVEL ) then
			bonusRadio:SetEnabled(false);
			bonusRadio:SetTooltip(function(tooltip, elementDescription)
				GameTooltip_SetTitle(tooltip, UNAVAILABLE);
				GameTooltip_AddNormalLine(tooltip, string.format(FEATURE_BECOMES_AVAILABLE_AT_LEVEL, MIN_BONUS_HONOR_LEVEL));
			end);
		end

		rootDescription:CreateRadio(SPECIFIC_BATTLEGROUNDS, IsSelected, SetSelected, "specific");
	end);

	InitializeRoleListOnFrame(self);

	self:RegisterEvent("PLAYER_ENTERING_WORLD");
	self:RegisterEvent("PVPQUEUE_ANYWHERE_SHOW");
	self:RegisterEvent("PVPQUEUE_ANYWHERE_UPDATE_AVAILABLE");
	self:RegisterEvent("PVP_RATED_STATS_UPDATE");
	self:RegisterEvent("GROUP_ROSTER_UPDATE");
	self:RegisterEvent("PVP_REWARDS_UPDATE");
	self:RegisterEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE");
	self:RegisterEvent("LFG_LIST_SEARCH_RESULT_UPDATED");
	self:RegisterEvent("PLAYER_LEVEL_UP");
	self:RegisterEvent("PVP_WORLDSTATE_UPDATE");

	EventRegistry:RegisterCallback("LobbyMatchmaker.UpdateQueueState", HonorFrame_UpdateQueueButtons);
end

function HonorFrame_OnShow(self)
	-- prime the data;
	HaveQuestRewardData(HONOR_REWARD_QUEST_ID);
end

function HonorFrame_OnEvent(self, event, ...)
	if (event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_LEVEL_UP") then
		HonorFrameSpecificList_Update();
		HonorFrameBonusFrame_Update();
		PVP_UpdateStatus();
	elseif ( event == "PVPQUEUE_ANYWHERE_SHOW" or event ==  "PVPQUEUE_ANYWHERE_UPDATE_AVAILABLE"
			or event == "PVP_RATED_STATS_UPDATE") then
		HonorFrameSpecificList_Update();
		HonorFrameBonusFrame_Update();
	elseif ( event == "GROUP_ROSTER_UPDATE" ) then
		HonorFrame_UpdateQueueButtons();
		if ( self:IsShown() ) then
			RequestPVPRewards();
		end
	elseif ( event == "PVP_REWARDS_UPDATE" or event == "PVP_WORLDSTATE_UPDATE" ) then
		if ( self:IsShown() ) then
			RequestRandomBattlegroundInstanceInfo();
		end
		HonorFrameBonusFrame_Update();
	elseif ( event == "LFG_LIST_ACTIVE_ENTRY_UPDATE" or event == "LFG_LIST_SEARCH_RESULT_UPDATED" ) then
		HonorFrame_UpdateQueueButtons();
	end
end

function HonorFrame_SetTypeInternal(value)
	HonorFrame.type = value;

	if ( value == "specific" ) then
		HonorFrame.SpecificScrollBox:Show();
		HonorFrame.SpecificScrollBar:Show();
		HonorFrame.BonusFrame:Hide();
	elseif ( value == "bonus" ) then
		HonorFrame.SpecificScrollBox:Hide();
		HonorFrame.SpecificScrollBar:Hide();
		HonorFrame.BonusFrame:Show();
	end

	PVPUIFrame_UpdateRoleShortages(HonorFrame_GetSelectedModeRoleShortageBonus(), HonorFrame.RoleList.RoleIcons);
end

function HonorFrame_SetType(value)
	HonorFrame_SetTypeInternal(value);
	HonorFrame.TypeDropdown:GenerateMenu();
end

function HonorFrame_UpdateQueueButtons()
	local HonorFrame = HonorFrame;
	local canQueue;
	local arenaID;
	local isBrawl, isSpecialBrawl;
	if ( HonorFrame.type == "specific" ) then
		if ( HonorFrame.SpecificScrollBox.selectionID ) then
			canQueue = true;
		end
	elseif ( HonorFrame.type == "bonus" ) then
		if ( HonorFrame.BonusFrame.selectedButton ) then
			canQueue = HonorFrame.BonusFrame.selectedButton.canQueue;
			arenaID = HonorFrame.BonusFrame.selectedButton.arenaID;
			isBrawl = HonorFrame.BonusFrame.selectedButton.isBrawl;
			isSpecialBrawl = HonorFrame.BonusFrame.selectedButton.isSpecialBrawl;
		end
	end

	local disabledReason;

	if C_LobbyMatchmakerInfo.IsInQueue() then
		disabledReason = WOW_LABS_CANNOT_ENTER_NON_PLUNDER_QUEUE;
		canQueue = false;
	end

	if arenaID then
		local battlemasterListInfo = C_PvP.GetSkirmishInfo(arenaID);
		if battlemasterListInfo then
			local groupSize = GetNumGroupMembers();
			local minPlayers = battlemasterListInfo.minPlayers;
			local maxPlayers = battlemasterListInfo.maxPlayers;
			if groupSize > maxPlayers then
				canQueue = false;
				disabledReason = PVP_ARENA_NEED_LESS:format(groupSize - maxPlayers);
			elseif groupSize < minPlayers then
				canQueue = false;
				disabledReason = PVP_ARENA_NEED_MORE:format(minPlayers - groupSize);
			end
		end
	end

	if (isBrawl or isSpecialBrawl) and not canQueue then
		if IsInGroup(LE_PARTY_CATEGORY_HOME) then
			local brawlInfo = isSpecialBrawl and C_PvP.GetSpecialEventBrawlInfo() or C_PvP.GetAvailableBrawlInfo();
			if brawlInfo then
				disabledReason = QUEUE_UNAVAILABLE_PARTY_MIN_LEVEL:format(isSpecialBrawl and brawlInfo.minLevel or GetMaxLevelForPlayerExpansion());
			end
		else
			disabledReason = INSTANCE_UNAVAILABLE_SELF_LEVEL_TOO_LOW;
		end
	end

	if isBrawl or isSpecialBrawl and canQueue then
		local brawlInfo = isSpecialBrawl and C_PvP.GetSpecialEventBrawlInfo() or C_PvP.GetAvailableBrawlInfo();
		local brawlHasMinItemLevelRequirement = brawlInfo and brawlInfo.brawlType == Enum.BrawlType.SoloRbg;
		if (IsInGroup(LE_PARTY_CATEGORY_HOME)) then
			if(brawlInfo and not brawlInfo.groupsAllowed) then
				canQueue = false;
				disabledReason = SOLO_BRAWL_CANT_QUEUE;
			end
			if (brawlHasMinItemLevelRequirement and brawlInfo.groupsAllowed) then
				local brawlMinItemLevel = brawlInfo.minItemLevel;
				local partyMinItemLevel, playerWithLowestItemLevel = C_PartyInfo.GetMinItemLevel(Enum.AvgItemLevelCategories.PvP);
				if (UnitIsGroupLeader("player", LE_PARTY_CATEGORY_HOME) and partyMinItemLevel < brawlMinItemLevel) then
					canQueue = false;
					disabledReason = INSTANCE_UNAVAILABLE_OTHER_GEAR_TOO_LOW:format(playerWithLowestItemLevel, brawlMinItemLevel, partyMinItemLevel);
				end
			end
		end 
		local _, _, playerPvPItemLevel = GetAverageItemLevel();
		if (brawlHasMinItemLevelRequirement and playerPvPItemLevel < brawlInfo.minItemLevel) then
			canQueue = false;
			disabledReason = INSTANCE_UNAVAILABLE_SELF_PVP_GEAR_TOO_LOW:format(brawlInfo.minItemLevel, playerPvPItemLevel);
		end
	end

	--Disable the button if the person is active in LFGList
	if not disabledReason then
		if ( select(2,C_LFGList.GetNumApplications()) > 0 ) then
			disabledReason = CANNOT_DO_THIS_WITH_LFGLIST_APP;
			canQueue = false;
		elseif ( C_LFGList.HasActiveEntryInfo() ) then
			disabledReason = CANNOT_DO_THIS_WHILE_LFGLIST_LISTED;
			canQueue = false;
		end
	end

	local isInCrossFactionGroup = C_PartyInfo.IsCrossFactionParty();
	if ( canQueue ) then
		HonorFrame.QueueButton:Enable();
		if ( IsInGroup(LE_PARTY_CATEGORY_HOME) ) then
			HonorFrame.QueueButton:SetText(BATTLEFIELD_GROUP_JOIN);
			if (not UnitIsGroupLeader("player", LE_PARTY_CATEGORY_HOME)) then
				HonorFrame.QueueButton:Disable();
				disabledReason = ERR_NOT_LEADER; -- let this trump any other disabled reason
			elseif(isInCrossFactionGroup) then
				if isBrawl or isSpecialBrawl then 
					local brawlInfo = isSpecialBrawl and C_PvP.GetSpecialEventBrawlInfo() or C_PvP.GetAvailableBrawlInfo();
					if (brawlInfo and not brawlInfo.crossFactionAllowed) then
						HonorFrame.QueueButton:Disable();
						disabledReason = CROSS_FACTION_PVP_ERROR;
					end
				end
			end
		else
			HonorFrame.QueueButton:SetText(BATTLEFIELD_JOIN);
		end
	else
		HonorFrame.QueueButton:Disable();
		if (HonorFrame.type == "bonus" and HonorFrame.BonusFrame.selectedButton and HonorFrame.BonusFrame.selectedButton.queueID) then
			if not disabledReason then
				disabledReason = LFGConstructDeclinedMessage(HonorFrame.BonusFrame.selectedButton.queueID);
			end
		end
	end

	HonorFrame.QueueButton.tooltip = disabledReason;
end

function HonorFrame_GetSelectedModeRoleShortageBonus()
	local selectedButton = (HonorFrame.type == "bonus") and HonorFrame.BonusFrame.selectedButton;
	if selectedButton then
		return selectedButton.Reward.RoleShortageBonus.rewardInfo;
	end
end

function HonorFrame_Queue()
	local HonorFrame = HonorFrame;
	if ( HonorFrame.type == "specific" and HonorFrame.SpecificScrollBox.selectionID ) then
		C_PvP.JoinBattlefield(HonorFrame.SpecificScrollBox.selectionID);
	elseif ( HonorFrame.type == "bonus" and HonorFrame.BonusFrame.selectedButton ) then
		if ( HonorFrame.BonusFrame.selectedButton.arenaID ) then
			JoinSkirmish(HonorFrame.BonusFrame.selectedButton.arenaID);
		elseif (HonorFrame.BonusFrame.selectedButton.queueID) then
			ClearAllLFGDungeons(LE_LFG_CATEGORY_WORLDPVP);
			JoinSingleLFG(LE_LFG_CATEGORY_WORLDPVP, HonorFrame.BonusFrame.selectedButton.queueID);
		elseif (HonorFrame.BonusFrame.selectedButton.isBrawl) then
			C_PvP.JoinBrawl();
		elseif (HonorFrame.BonusFrame.selectedButton.isSpecialBrawl) then
			C_PvP.JoinBrawl(true);
		else
			C_PvP.JoinBattlefield(HonorFrame.BonusFrame.selectedButton.bgID);
		end
	end
end

-------- Specific BG Frame --------
function HonorFrame_InitSpecificButton(button, elementData)
	local localizedName = elementData.localizedName;
	local shortDescription = elementData.shortDescription;
	local longDescription = elementData.longDescription;
	local maxPlayers = elementData.maxPlayers;
	local gameType = elementData.gameType;
	local iconTexture = elementData.iconTexture;
	local battleGroundID = elementData.battleGroundID;

	button.NameText:SetText(localizedName);
	button.name = localizedName;
	button.shortDescription = shortDescription;
	button.longDescription = longDescription;
	button.SizeText:SetFormattedText(PVP_TEAMTYPE, maxPlayers, maxPlayers);
	button.InfoText:SetText(gameType);
	button.Icon:SetTexture(iconTexture or DEFAULT_BG_TEXTURE);
	if ( HonorFrame.SpecificScrollBox.selectionID == battleGroundID ) then
		button.SelectedTexture:Show();
		button.NameText:SetTextColor(HIGHLIGHT_FONT_COLOR.r, HIGHLIGHT_FONT_COLOR.g, HIGHLIGHT_FONT_COLOR.b);
		button.SizeText:SetTextColor(HIGHLIGHT_FONT_COLOR.r, HIGHLIGHT_FONT_COLOR.g, HIGHLIGHT_FONT_COLOR.b);
	else
		button.SelectedTexture:Hide();
		button.NameText:SetTextColor(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b);
		button.SizeText:SetTextColor(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b);
	end
	button.bgID = battleGroundID;
end

function HonorFrameSpecificList_Update()
	local dataProvider = CreateDataProvider();
	for index = 1, GetNumBattlegroundTypes() do
		local battlegroundInfo = C_PvP.GetBattlegroundInfo(index);
		if battlegroundInfo and battlegroundInfo.name and battlegroundInfo.canEnter and not battlegroundInfo.isRandom then
			dataProvider:Insert({
				localizedName=battlegroundInfo.name,
				battleGroundID=battlegroundInfo.battlegroundID,
				maxPlayers=battlegroundInfo.maxPlayers,
				gameType=battlegroundInfo.gameType,
				iconTexture=battlegroundInfo.icon,
				shortDescription=battlegroundInfo.shortDescription,
				longDescription=battlegroundInfo.longDescription,
			});
		end
	end
	HonorFrame.SpecificScrollBox:SetDataProvider(dataProvider, ScrollBoxConstants.RetainScrollPosition);

	HonorFrame_UpdateQueueButtons();
end

function HonorFrameSpecificList_FindAndSelectBattleground(bgID)
	HonorFrame.SpecificScrollBox.selectionID = bgID;
	HonorFrame.SpecificScrollBox:ScrollToElementDataByPredicate(function(elementData)
		return elementData.battleGroundID == bgID;
	end);
	HonorFrameSpecificList_Update();
end

function HonorFrameSpecificBattlegroundButton_OnClick(self)
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
	HonorFrame.SpecificScrollBox.selectionID = self.bgID;
	HonorFrameSpecificList_Update();
end

-------- Bonus BG Frame --------

BONUS_BUTTON_TOOLTIPS = {
	RandomBG = {
		func = function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
			GameTooltip:SetText(BONUS_BUTTON_RANDOM_BG_TITLE, 1, 1, 1);
			GameTooltip:AddLine(BONUS_BUTTON_RANDOM_BG_DESC, nil, nil, nil, true);
			GameTooltip:Show();
		end,
	},
	Skirmish = {
		tooltipKey = "SKIRMISH",
	},
	EpicBattleground = {
		func = function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
			GameTooltip:SetText(BONUS_BUTTON_RANDOM_LARGE_BG_TITLE, 1, 1, 1);
			GameTooltip:AddLine(BONUS_BUTTON_RANDOM_LARGE_BG_DESC, nil, nil, nil, true);
			GameTooltip:Show();
		end,
	},
	Brawl = {
		func = function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
			GameTooltip:SetPvpBrawl();
		end,
	},
	SpecialEventBrawl = {
		func = function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
			local specialBrawl = true;
			GameTooltip:SetPvpBrawl(specialBrawl);
		end,
	}
}

function PVPCasualActivityButton_OnEnter(self)
	if (not self.tooltipTableKey) then
		return;
	end

	local tooltipTbl = BONUS_BUTTON_TOOLTIPS[self.tooltipTableKey];

	if (not tooltipTbl) then
		return;
	end

	if (tooltipTbl.func) then
		tooltipTbl.func(self);
	else
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
		GameTooltip:SetText(_G["BONUS_BUTTON_"..tooltipTbl.tooltipKey.."_TITLE"], 1, 1, 1);
		GameTooltip:AddLine(_G["BONUS_BUTTON_"..tooltipTbl.tooltipKey.."_DESC"], nil, nil, nil, true);
		GameTooltip:Show();
	end
end

function HonorFrameBonusFrame_OnShow(self)
	self.updateTime = 0;
	HonorFrameBonusFrame_Update();
	RequestRandomBattlegroundInstanceInfo();

	QueueUpdater:RequestInfo();
	QueueUpdater:AddRef();
	self:RegisterEvent("PVP_BRAWL_INFO_UPDATED");
end

function HonorFrameBonusFrame_OnHide(self)
	QueueUpdater:RemoveRef();
	self:UnregisterEvent("PVP_BRAWL_INFO_UPDATED");
end

function HonorFrameBonusFrame_OnEvent(self, event)
	if (event == "PVP_BRAWL_INFO_UPDATED") then
		HonorFrameBonusFrame_Update();
	end
end

local function ShouldShowBrawlHelpBox(brawlActive, isMaxLevel)
	if (not brawlActive) then
		return false;
	end

	if (not isMaxLevel) then
		return false;
	end

	if (GetCVarBitfield("closedInfoFrames",	LE_FRAME_TUTORIAL_BRAWL)) then
		return false;
	end

	return true;
end

function HonorFrameBonusFrame_Update()
	local selectButton = nil;
	local battlegroundEnlistmentActive, brawlEnlistmentActive = C_PvP.IsBattlegroundEnlistmentBonusActive();

	local buttons = {
		HonorFrame.BonusFrame.RandomBGButton,
		HonorFrame.BonusFrame.Arena1Button,
		HonorFrame.BonusFrame.RandomEpicBGButton,
		HonorFrame.BonusFrame.BrawlButton,
		HonorFrame.BonusFrame.BrawlButton2,
	};

	-- random bg
	do
		local button = buttons[1];
		button.Title:SetText(RANDOM_BATTLEGROUNDS);
		local randomBGInfo = C_PvP.GetRandomBGInfo();
		HonorFrameBonusFrame_SetButtonState(button, randomBGInfo.canQueue, randomBGInfo.minLevel);
		if ( randomBGInfo.canQueue ) then
			if ( not selectButton ) then
				selectButton = button;
			end
		end
		button.canQueue = randomBGInfo.canQueue;
		button.bgID = randomBGInfo.bgID;

		PVPUIFrame_ConfigureRewardFrame(button.Reward, C_PvP.GetRandomBGRewards());
		button.Reward.EnlistmentBonus:SetShown(battlegroundEnlistmentActive);
		button.rewardQuestID = HONOR_REWARD_QUEST_ID;
	end

	-- arena pvp
	do
		local button = buttons[2];
		button.Title:SetText(SKIRMISH);

		PVPUIFrame_ConfigureRewardFrame(button.Reward, C_PvP.GetArenaSkirmishRewards());
	end

	-- epic battleground
	do
		local button = buttons[3];
		local randomBGInfo = C_PvP.GetRandomEpicBGInfo();
		HonorFrameBonusFrame_SetButtonState(button, randomBGInfo.canQueue, randomBGInfo.minLevel);
		button.canQueue = randomBGInfo.canQueue;
		button.bgID = randomBGInfo.bgID;
		button.Title:SetText(RANDOM_EPIC_BATTLEGROUND);

		PVPUIFrame_ConfigureRewardFrame(button.Reward, C_PvP.GetRandomEpicBGRewards());
		button.rewardQuestID = HONOR_REWARD_QUEST_ID;
	end

	do
		-- brawls
		local button = buttons[4];
		local brawlInfo = C_PvP.GetAvailableBrawlInfo();
		local expansionMaxLevel = GetMaxLevelForPlayerExpansion();
		local meetsMaxLevel = PartyUtil.GetMinLevel() == expansionMaxLevel;
		button.canQueue = brawlInfo and brawlInfo.canQueue and meetsMaxLevel;
		HonorFrameBonusFrame_SetButtonState(button, button.canQueue, expansionMaxLevel);
		button.isBrawl = true;

		if (brawlInfo and brawlInfo.canQueue) then
			button.Title:SetText(brawlInfo.name);
			if (not brawlInfo.shouldHideRewardIcon) then
				PVPUIFrame_ConfigureRewardFrame(button.Reward, C_PvP.GetBrawlRewards(brawlInfo.brawlType));
				button.Reward.EnlistmentBonus:SetShown(brawlEnlistmentActive);
			end
		else
			local timeUntilNext = brawlInfo and brawlInfo.timeLeftUntilNextChange or 0;
			if (timeUntilNext == 0) then
				button.Title:SetText(BRAWL_CLOSED);
			else
				button.Title:SetText(BRAWL_CLOSED_NEW:format(SecondsToTime(timeUntilNext, false, false, 1)));
			end
			button.Reward:Hide();
		end
		HelpTip:Hide(button, BRAWL_TUTORIAL);
		if ShouldShowBrawlHelpBox(brawlInfo and brawlInfo.canQueue, GameRulesUtil.IsPlayerAtEffectiveMaxLevel()) then
			local helpTipInfo = {
				text = BRAWL_TUTORIAL,
				buttonStyle = HelpTip.ButtonStyle.Close,
				cvarBitfield = "closedInfoFrames",
				bitfieldFlag = LE_FRAME_TUTORIAL_BRAWL,
				targetPoint = HelpTip.Point.RightEdgeCenter,
				offsetX = -10,
			};
			HelpTip:Show(button, helpTipInfo);
		end
	end

	do
		local button = buttons[5];
		local brawlInfo = C_PvP.GetSpecialEventBrawlInfo();
		button.isSpecialBrawl = true;
		if (brawlInfo) then
			local meetsMinLevel = PartyUtil.GetMinLevel() >= brawlInfo.minLevel;
			button.canQueue = brawlInfo.canQueue and meetsMinLevel;
			HonorFrameBonusFrame_SetButtonState(button, button.canQueue, brawlInfo.minLevel);

			if (brawlInfo and brawlInfo.canQueue) then
				button.Title:SetText(brawlInfo.name);
				if (not brawlInfo.shouldHideRewardIcon) then
					PVPUIFrame_ConfigureRewardFrame(button.Reward, C_PvP.GetBrawlRewards(brawlInfo.brawlType));
					button.Reward.EnlistmentBonus:SetShown(brawlEnlistmentActive);
				end
			else
				button.Title:SetText(BRAWL_CLOSED);
				button.Reward:Hide();
			end
		end
		button:SetShown(brawlInfo);
	end

	local buttonContainerHeight = HonorFrame.BonusFrame:GetHeight();
	local buttonContainerMargin = 26;
	local buttonCount = #buttons;
	local buttonHeight = (buttonContainerHeight-buttonContainerMargin) / buttonCount;
	for i = 1, buttonCount do
		local button = buttons[i];
		button:SetHeight(buttonHeight);
		button.Anchor:SetHeight(buttonHeight);
	end

	-- select a button if one isn't selected
	if ( not HonorFrame.BonusFrame.selectedButton and selectButton ) then
		HonorFrameBonusFrame_SelectButton(selectButton);
	else
		HonorFrame_UpdateQueueButtons();
	end
end

function HonorFrameBonusFrame_SelectButton(button)
	if ( HonorFrame.BonusFrame.selectedButton ) then
		HonorFrame.BonusFrame.selectedButton.SelectedTexture:Hide();
	end
	button.SelectedTexture:Show();
	HonorFrame.BonusFrame.selectedButton = button;
	PVPUIFrame_UpdateRoleShortages(HonorFrame_GetSelectedModeRoleShortageBonus(), HonorFrame.RoleList.RoleIcons);
	HonorFrame_UpdateQueueButtons();
end

function HonorFrameBonusFrame_SetButtonState(button, enable, minLevel)
	if ( enable ) then
		button.Title:SetPoint("LEFT", button.Anchor, "LEFT", 20, -1);
		button.Title:SetTextColor(1, 1, 1);
		button.NormalTexture:SetAlpha(1);
		button:Enable();
		button.LevelRequirement:Hide();
	else
		if ( button == HonorFrame.BonusFrame.selectedButton ) then
			button.SelectedTexture:Hide();
		end
		button.Title:SetTextColor(0.4, 0.4, 0.4);
		button.NormalTexture:SetAlpha(0.5);
		button:Disable();

		local tooLowLevel = minLevel and PartyUtil.GetMinLevel() < minLevel;
		if tooLowLevel then
			button.LevelRequirement:Show();
			button.LevelRequirement:SetFormattedText(UNLOCKS_AT_LEVEL, minLevel);
			local height = button.LevelRequirement:GetHeight() + 4;
			button.Title:SetPoint("LEFT", button.Anchor, "LEFT", 20, (height / 2) - 1);
		else
			button.Title:SetPoint("LEFT", button.Anchor, "LEFT", 20, -1);
			button.LevelRequirement:Hide();
		end
	end
end

---------------------------------------------------------------
-- CONQUEST FRAME
---------------------------------------------------------------

CONQUEST_FRAME_EVENTS = {
	"GROUP_ROSTER_UPDATE",
	"LFG_LIST_ACTIVE_ENTRY_UPDATE",
	"LFG_LIST_SEARCH_RESULT_UPDATED",
	"PLAYER_SPECIALIZATION_CHANGED",
	"PVP_RATED_STATS_UPDATE",
	"PVP_REWARDS_UPDATE",
	"QUEST_LOG_UPDATE",
};

CONQUEST_BUTTONS = {};
local RATED_SOLO_SHUFFLE_BUTTON_ID = 1;
local RATED_BG_BLITZ_BUTTON_ID = 2;
local RATED_BG_BUTTON_ID = 5;

function ConquestFrame_OnLoad(self)

	CONQUEST_BUTTONS = {ConquestFrame.RatedSoloShuffle, ConquestFrame.RatedBGBlitz, ConquestFrame.Arena2v2, ConquestFrame.Arena3v3, ConquestFrame.RatedBG};

	RequestRatedInfo();
	RequestPVPOptionsEnabled();

	InitializeRoleListOnFrame(self);

	self:RegisterEvent("PVP_TYPES_ENABLED");

	EventRegistry:RegisterCallback("LobbyMatchmaker.UpdateQueueState", ConquestFrame_UpdateJoinButton);
	EventRegistry:RegisterCallback("PVPUI.NewSeasonPopupVisibilityChanged", ConquestFrame_UpdateJoinButtonVisibility);

	ConquestFrame_EvaluateSeasonState(self);
end

function ConquestFrame_OnEvent(self, event, ...)
	if ( event == "LFG_LIST_ACTIVE_ENTRY_UPDATE" or event == "LFG_LIST_SEARCH_RESULT_UPDATED" ) then
		ConquestFrame_UpdateJoinButton(self);
	elseif (event == "PVP_TYPES_ENABLED") then
		local _, ratedBgs, ratedArenas, ratedSoloShuffle, ratedBGBlitz = ...;
		self.bgsEnabled = ratedBgs;
		self.arenasEnabled = ratedArenas;
		self.ratedSoloShuffleEnabled = ratedSoloShuffle;
		self.ratedBGBlitzEnabled = ratedBGBlitz;
		self.disabled = not ratedBgs and not ratedArenas and not ratedSoloShuffle and not ratedBGBlitz;
		ConquestFrame_EvaluateSeasonState(self);
		ConquestFrame_UpdateSeasonFrames(self);
	elseif (event == "PLAYER_SPECIALIZATION_CHANGED") then
		RequestRatedInfo();
	else
		ConquestFrame_Update(self);
	end
end

function ConquestFrame_EvaluateSeasonState(self)
	local season = GetCurrentArenaSeason();
	if season == NO_ARENA_SEASON then
		if self.disabled then
			self.seasonState = SEASON_STATE_PRESEASON;
		else
			self.seasonState = SEASON_STATE_OFFSEASON;
		end
	else
		if self.disabled then
			self.seasonState = SEASON_STATE_DISABLED;
		else
			self.seasonState = SEASON_STATE_ACTIVE;
		end
	end
end

function ConquestFrame_HasActiveSeason()
	return (ConquestFrame.seasonState == SEASON_STATE_ACTIVE) or (ConquestFrame.seasonState == SEASON_STATE_OFFSEASON);
end

function ConquestFrame_UpdateSeasonFrames(self)
	PVPQueueFrame_UpdateTitle();
	PVPQueueFrame.HonorInset:Update();
	HonorFrame.ConquestBar:Update();
	ConquestFrame.ConquestBar:Update();
	ConquestFrame_Update(self);
	ConquestFrame_UpdateJoinButton();
end

function ConquestFrame_IsQueueingEnabled()
	return ConquestFrame.bgsEnabled or ConquestFrame.arenasEnabled or ConquestFrame.ratedSoloShuffleEnabled or ConquestFrame.ratedBGBlitzEnabled;
end

function ConquestFrame_OnShow(self)
	FrameUtil.RegisterFrameForEvents(self, CONQUEST_FRAME_EVENTS);

	RequestRatedInfo();
	RequestPVPOptionsEnabled();
	ConquestFrame_Update(self);
	local lastSeasonNumber = tonumber(GetCVar("newPvpSeason"));
	local currentSeasonNumber = GetCurrentArenaSeason();
	if currentSeasonNumber >= SL_START_SEASON and lastSeasonNumber < currentSeasonNumber then
		PVPQueueFrame.NewSeasonPopup:Show();
	end

	ConquestFrame_UpdateJoinButtonVisibility();
end

function ConquestFrame_OnHide(self)
	FrameUtil.UnregisterFrameForEvents(self, CONQUEST_FRAME_EVENTS);
end

function PVPRatedTier_OnEnter(self)
	local tierName = self.tierInfo and self.tierInfo.pvpTierEnum and PVPUtil.GetTierName(self.tierInfo.pvpTierEnum);
	if tierName then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
		GameTooltip_SetTitle(GameTooltip, tierName);

		local activityItemLevel, weeklyItemLevel = C_PvP.GetRewardItemLevelsByTierEnum(self.tierInfo.pvpTierEnum);
		if weeklyItemLevel > 0 then
			GameTooltip_AddColoredLine(GameTooltip, PVP_GEAR_REWARD_BY_RANK:format(weeklyItemLevel), NORMAL_FONT_COLOR);
		end
		GameTooltip:Show();
	end
end

function NextTier_OnEnter(self)
	local tierName = self.tierInfo and self.tierInfo.pvpTierEnum and PVPUtil.GetTierName(self.tierInfo.pvpTierEnum);
	if tierName then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
		GameTooltip_SetTitle(GameTooltip, TOOLTIP_PVP_NEXT_RANK:format(tierName));
		local tierDescription = PVPUtil.GetTierDescription(self.tierInfo.pvpTierEnum);
		if tierDescription then
			GameTooltip:SetMinimumWidth(260);
			GameTooltip_AddNormalLine(GameTooltip, tierDescription);
		end
		local activityItemLevel, weeklyItemLevel = C_PvP.GetRewardItemLevelsByTierEnum(self.tierInfo.pvpTierEnum);
		if activityItemLevel > 0 then
			GameTooltip_AddBlankLineToTooltip(GameTooltip);
			GameTooltip_AddColoredLine(GameTooltip, PVP_GEAR_REWARD_BY_NEXT_RANK:format(weeklyItemLevel), NORMAL_FONT_COLOR);
		end
		GameTooltip:Show();
	end
end

function ConquestFrame_SetPanelTierInfo(tierFrame, tierInfo, ranking)
	if tierInfo then
		tierFrame.Icon:SetTexture(tierInfo.tierIconID);
		tierFrame:Show();
		if ranking then
			tierFrame.RankingShadow:Show();
			tierFrame.Ranking:SetText(ranking);
		else
			tierFrame.RankingShadow:Hide();
			tierFrame.Ranking:SetText();
		end
	else
		tierFrame:Hide();
	end

	tierFrame.tierInfo = tierInfo;
end

local function GetFirstAvailableConquestButton()
	if ConquestFrame.ratedSoloShuffleEnabled then
		return ConquestFrame.RatedSoloShuffle;
	elseif ConquestFrame.ratedBGBlitzEnabled then
		return ConquestFrame.RatedBGBlitz;
	elseif ConquestFrame.arenasEnabled then
		return ConquestFrame.Arena2v2;
	else
		return ConquestFrame.RatedBG;
	end
end

function ConquestFrame_Update(self)
	if self.seasonState == SEASON_STATE_PRESEASON then
		ConquestFrame.NoSeason:Show();
		ConquestFrame.Disabled:Hide();
	elseif self.seasonState == SEASON_STATE_DISABLED then
		ConquestFrame.NoSeason:Hide();
		ConquestFrame.Disabled:Show();
	else
		local isOffseason = self.seasonState == SEASON_STATE_OFFSEASON;
		ConquestFrame.NoSeason:Hide();
		ConquestFrame.Disabled:Hide();

		local firstAvailableButton = GetFirstAvailableConquestButton();

		for i = 1, RATED_BG_BUTTON_ID do
			local button = CONQUEST_BUTTONS[i];
			local bracketIndex = CONQUEST_BRACKET_INDEXES[i];
			local rating, seasonBest, weeklyBest, seasonPlayed, seasonWon, weeklyPlayed, weeklyWon, lastWeeksBest, hasWon, pvpTier, ranking, roundsSeasonPlayed, roundsSeasonWon, roundsWeeklyPlayed, roundsWeeklyWon = GetPersonalRatedInfo(bracketIndex);
			local tierInfo = pvpTier and C_PvP.GetPvpTierInfo(pvpTier);
			if tierInfo then
				button.CurrentRating:SetText(rating);
				button.CurrentRating:Show();
				button.pvpTierEnum = tierInfo.pvpTierEnum;
			else
				button.CurrentRating:Hide();
			end
			button.Tier:Setup(tierInfo, ranking);
			if isOffseason then
				button.Tier:SetAlpha(0.25);
			else
				button.Tier:SetAlpha(1);
			end
			button.bracketIndex = bracketIndex;

			local enabled;

			if (i == RATED_BG_BUTTON_ID) then
				enabled = self.bgsEnabled;
				if enabled then
					PVPUIFrame_ConfigureRewardFrame(button.Reward, C_PvP.GetRatedBGRewards());
				end
			elseif (i == RATED_SOLO_SHUFFLE_BUTTON_ID) then
				enabled = self.ratedSoloShuffleEnabled;
				if enabled then
					PVPUIFrame_ConfigureRewardFrame(button.Reward, C_PvP.GetRatedSoloShuffleRewards());
				end
			elseif (i == RATED_BG_BLITZ_BUTTON_ID) then
				enabled = self.ratedBGBlitzEnabled;
				if enabled then
					PVPUIFrame_ConfigureRewardFrame(button.Reward, C_PvP.GetRatedSoloRBGRewards());
				end
			else
				enabled = self.arenasEnabled;
				if enabled then
					PVPUIFrame_ConfigureRewardFrame(button.Reward, C_PvP.GetArenaRewards(CONQUEST_SIZES[i]));
				end
			end
			button:SetEnabled(enabled);

			if (not enabled) then
				button.TeamSizeText:SetTextColor(DISABLED_FONT_COLOR:GetRGB());
				button.CurrentRating:SetTextColor(DISABLED_FONT_COLOR:GetRGB());
				button.Reward:Hide();
			elseif (isOffseason) then
				button.TeamSizeText:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB());
				button.CurrentRating:SetTextColor(DISABLED_FONT_COLOR:GetRGB());
			else
				button.TeamSizeText:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB());
				button.CurrentRating:SetTextColor(NORMAL_FONT_COLOR:GetRGB());
			end

			if (not enabled and ConquestFrame.selectedButton == button) then
				ConquestFrame_SelectButton(firstAvailableButton);
			end
		end

		if ( not ConquestFrame.selectedButton ) then
			ConquestFrame_SelectButton(firstAvailableButton);
		else
			ConquestFrame_UpdateJoinButton();
		end
	end
end

function ConquestFrame_UpdateJoinButton()
	local button = ConquestFrame.JoinButton;
	local groupSize = GetNumGroupMembers();

	if C_LobbyMatchmakerInfo.IsInQueue() then
		button:Disable();
		button.tooltip = WOW_LABS_CANNOT_ENTER_NON_PLUNDER_QUEUE;
		return;
	end

	if not ConquestFrame_HasActiveSeason() then
		button:Disable();
		button.tooltip = nil;
		return;
	end

	--Disable the button if the person is active in LFGList
	local lfgListDisabled;
	if ( not ConquestFrame.selectedButton ) or ( ConquestFrame.selectedButton.id ~= RATED_SOLO_SHUFFLE_BUTTON_ID ) then
		if ( select(2,C_LFGList.GetNumApplications()) > 0 ) then
			lfgListDisabled = CANNOT_DO_THIS_WITH_LFGLIST_APP;
		elseif ( C_LFGList.HasActiveEntryInfo() ) then
			lfgListDisabled = CANNOT_DO_THIS_WHILE_LFGLIST_LISTED;
		end
	end

	if ( lfgListDisabled ) then
		button:Disable();
		button.tooltip = lfgListDisabled;
		return;
	end

	--Check whether they have a valid button selected
	if ( ConquestFrame.selectedButton ) then
		if ( ConquestFrame.selectedButton.id == RATED_SOLO_SHUFFLE_BUTTON_ID) then
			local minItemLevel = C_PvP.GetRatedSoloShuffleMinItemLevel();
			local _, _, playerPvPItemLevel = GetAverageItemLevel();
			if (playerPvPItemLevel < minItemLevel) then
				button.tooltip = INSTANCE_UNAVAILABLE_SELF_PVP_GEAR_TOO_LOW:format(minItemLevel, playerPvPItemLevel);
			else
				button.tooltip = nil;
				button:Enable();
				return;
			end
		elseif ( ConquestFrame.selectedButton.id == RATED_BG_BLITZ_BUTTON_ID ) then
			local minItemLevel = C_PvP.GetRatedSoloRBGMinItemLevel();
			local _, _, playerPvPItemLevel = GetAverageItemLevel();
			local inGroup = groupSize >= 1;
			local partyMinItemLevel, playerWithLowestItemLevel = C_PartyInfo.GetMinItemLevel(Enum.AvgItemLevelCategories.PvP);
			local isGroupLeader = UnitIsGroupLeader("player");
			local playerItemLevelBelowMinimum = (playerPvPItemLevel < minItemLevel);
			if inGroup and isGroupLeader and (partyMinItemLevel < minItemLevel) then
				button.tooltip = INSTANCE_UNAVAILABLE_OTHER_GEAR_TOO_LOW:format(playerWithLowestItemLevel, minItemLevel, partyMinItemLevel);
			elseif inGroup and not isGroupLeader then
				if playerItemLevelBelowMinimum then
					button.tooltip = INSTANCE_UNAVAILABLE_SELF_PVP_GEAR_TOO_LOW:format(minItemLevel, playerPvPItemLevel);
				else 
					button.tooltip = PVP_NOT_LEADER;
				end
			elseif not inGroup and playerItemLevelBelowMinimum then
				button.tooltip = INSTANCE_UNAVAILABLE_SELF_PVP_GEAR_TOO_LOW:format(minItemLevel, playerPvPItemLevel);
			else	
				button.tooltip = nil;
				button:Enable();
				return;
			end
		elseif ( groupSize == 0 ) then
			button.tooltip = PVP_NO_QUEUE_GROUP;
		elseif ( not UnitIsGroupLeader("player") ) then
			button.tooltip = PVP_NOT_LEADER;
		else
			local neededSize = CONQUEST_SIZES[ConquestFrame.selectedButton.id];
			local token, loopMax;
			if (groupSize > (MAX_PARTY_MEMBERS + 1)) then
				token = "raid";
				loopMax = groupSize;
			else
				token = "party";
				loopMax = groupSize - 1; -- player not included in party tokens, just raid tokens
			end
			if ( neededSize == groupSize ) then
				local validGroup = true;
				local teamIndex = ConquestFrame.selectedButton.teamIndex;
				-- Rated activities require a max level party/raid
				local maxLevel = GetMaxLevelForLatestExpansion();
				for i = 1, loopMax do
					if ( not UnitIsConnected(token..i) ) then
						validGroup = false;
						button.tooltip = PVP_NO_QUEUE_DISCONNECTED_GROUP;
						break;
					elseif ( UnitLevel(token..i) < maxLevel ) then
						validGroup = false;
						button.tooltip = QUEUE_UNAVAILABLE_PARTY_MIN_LEVEL:format(maxLevel);
						break;
					end
				end
				if ( validGroup ) then
					if ( not C_SpecializationInfo.GetSpecialization() ) then
						button.tooltip = SPELL_FAILED_CUSTOM_ERROR_122;
					else
						button.tooltip = nil;
						button:Enable();
						return;
					end
				end
			elseif ( neededSize > groupSize ) then
				if ( ConquestFrame.selectedButton.id == RATED_BG_BUTTON_ID ) then
					button.tooltip = string.format(PVP_RATEDBG_NEED_MORE, neededSize - groupSize);
				else
					button.tooltip = string.format(PVP_ARENA_NEED_MORE, neededSize - groupSize);
				end
			else
				if ( ConquestFrame.selectedButton.id == RATED_BG_BUTTON_ID ) then
					button.tooltip = string.format(PVP_RATEDBG_NEED_LESS, groupSize -  neededSize);
				else
					button.tooltip = string.format(PVP_ARENA_NEED_LESS, groupSize -  neededSize);
				end
			end
		end
	else
		button.tooltip = nil;
	end
	button:Disable();
end

function ConquestFrame_UpdateJoinButtonVisibility()
	-- You have to close the new season popup before you can queue, so the button stays hidden for as long as the popup is up.
	local isNewSeasonPopupShown = PVPQueueFrame.NewSeasonPopup:IsShown();
	ConquestFrame.JoinButton:SetShown(not isNewSeasonPopupShown);
end

function ConquestFrame_SelectButton(button)
	if ( ConquestFrame.selectedButton ) then
		ConquestFrame.selectedButton.SelectedTexture:Hide();
	end
	button.SelectedTexture:Show();
	ConquestFrame.selectedButton = button;
	PVPUIFrame_UpdateRoleShortages(ConquestFrame_GetSelectedModeRoleShortageBonus(), ConquestFrame.RoleList.RoleIcons);
	ConquestFrame_UpdateJoinButton();
end

function ConquestFrame_GetSelectedModeRoleShortageBonus()
	local selectedButton = ConquestFrame.selectedButton;
	if selectedButton then
		return selectedButton.Reward.RoleShortageBonus.rewardInfo;
	end
end

function ConquestFrameButton_OnClick(self, button)
	if(IsModifiedClick("CHATLINK")) then
		local link = GetPvpRatingLink(UnitName("player"));
		if not ChatFrameUtil.InsertLink(link) then
			ChatFrameUtil.OpenChat(link);
		end
		return;
	end
	if ( button == "LeftButton" or self.teamIndex ) then
		ConquestFrame_SelectButton(self);
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
	end
end

function ConquestFrameJoinButton_OnClick(self)
	if (ConquestFrame.selectedButton.id == RATED_SOLO_SHUFFLE_BUTTON_ID) then
		JoinRatedSoloShuffle();
	elseif (ConquestFrame.selectedButton.id == RATED_BG_BLITZ_BUTTON_ID) then
		C_PvP.JoinRatedBGBlitz();
	elseif (ConquestFrame.selectedButton.id == RATED_BG_BUTTON_ID) then
		JoinRatedBattlefield();
	else
		JoinArena();
	end
end

--------- Conquest Tooltips ----------

function DefaultBattlegroundReward_ShowTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	GameTooltip:SetText(BATTLEGROUND_BONUS_REWARD_TOOLTIP, nil, nil, nil, nil,
	true);
	GameTooltip:Show();
end

function DefaultBattlegroundReward_HideTooltip(self)
	GameTooltip_Hide();
end

function ConquestFrameButton_OnEnter(self)
	local tooltip = ConquestTooltip;

	local rating, seasonBest, weeklyBest, seasonPlayed, seasonWon, weeklyPlayed, weeklyWon, lastWeeksBest, hasWon, pvpTier, ranking, roundsSeasonPlayed, roundsSeasonWon, roundsWeeklyPlayed, roundsWeeklyWon = GetPersonalRatedInfo(self.bracketIndex);

	tooltip.Title:SetText(self.toolTipTitle);

	local isSoloShuffle = self.id == RATED_SOLO_SHUFFLE_BUTTON_ID;
	local isRatedBGBlitz = self.id == RATED_BG_BLITZ_BUTTON_ID;
	local tierInfo = pvpTier and C_PvP.GetPvpTierInfo(pvpTier);
	local tierName = tierInfo and tierInfo.pvpTierEnum and PVPUtil.GetTierName(tierInfo.pvpTierEnum);
	local hasSpecRank = tierName and ranking and (isSoloShuffle or isRatedBGBlitz);
	if tierName then
		if ranking and not hasSpecRank then
			tooltip.Tier:SetFormattedText(PVP_TIER_WITH_RANK_AND_RATING, tierName, ranking, rating);
		else
			tooltip.Tier:SetFormattedText(PVP_TIER_WITH_RATING, tierName, rating);
		end
	else
		tooltip.Tier:SetText("");
	end
	tooltip.SpecRank:SetText(hasSpecRank and PVP_SPECIALIZATION_RANK:format(PlayerUtil.GetSpecName(), ranking) or "");
	tooltip.SpecRank:SetShown(hasSpecRank);
	tooltip.WeeklyLabel:ClearAllPoints();
	tooltip.WeeklyLabel:SetPoint("TOPLEFT", hasSpecRank and tooltip.SpecRank or tooltip.Tier, "BOTTOMLEFT", 0, -13);

	tooltip.WeeklyBest:SetText(PVP_BEST_RATING..weeklyBest);
	tooltip.WeeklyWon:SetText(isSoloShuffle and (PVP_ROUNDS_WON .. roundsWeeklyWon) or (PVP_GAMES_WON .. weeklyWon));
	tooltip.WeeklyPlayed:SetText(isSoloShuffle and (PVP_ROUNDS_PLAYED .. roundsWeeklyPlayed) or (PVP_GAMES_PLAYED .. weeklyPlayed));

	tooltip.SeasonBest:SetText(PVP_BEST_RATING..seasonBest);
	tooltip.SeasonWon:SetText(isSoloShuffle and (PVP_ROUNDS_WON .. roundsSeasonWon) or (PVP_GAMES_WON .. seasonWon));
	tooltip.SeasonPlayed:SetText(isSoloShuffle and (PVP_ROUNDS_PLAYED .. roundsSeasonPlayed) or (PVP_GAMES_PLAYED .. seasonPlayed));

	local specStats = (isSoloShuffle and C_PvP.GetPersonalRatedSoloShuffleSpecStats()) or (isRatedBGBlitz and C_PvP.GetPersonalRatedBGBlitzSpecStats());
	if specStats then
		local weeklyStat = isSoloShuffle and specStats.weeklyMostPlayedSpecRounds or specStats.weeklyMostPlayedSpecGames;
		tooltip.WeeklyMostPlayedSpec:SetText(PVP_MOST_PLAYED_SPEC:format(PlayerUtil.GetSpecNameBySpecID(specStats.weeklyMostPlayedSpecID), weeklyStat));
		local seasonStat = isSoloShuffle and specStats.seasonMostPlayedSpecRounds or specStats.seasonMostPlayedSpecGames;
		tooltip.SeasonMostPlayedSpec:SetText(PVP_MOST_PLAYED_SPEC:format(PlayerUtil.GetSpecNameBySpecID(specStats.seasonMostPlayedSpecID), seasonStat));
	end
	tooltip.WeeklyMostPlayedSpec:SetShown(specStats);
	tooltip.SeasonMostPlayedSpec:SetShown(specStats);
	tooltip.SeasonLabel:ClearAllPoints();
	tooltip.SeasonLabel:SetPoint("TOPLEFT", specStats and tooltip.WeeklyMostPlayedSpec or tooltip.WeeklyPlayed, "BOTTOMLEFT", 0, -13);

	-- We want the mode description to word wrap, set it to the width of the next longest string
	tooltip.ModeDescription:SetText("");
	local descriptionWidth = tooltip.minimumWidth;
	for i, fontString in ipairs(tooltip.Content) do
		descriptionWidth = math.max(descriptionWidth , fontString:GetStringWidth());
	end
	tooltip.ModeDescription:SetWidth(descriptionWidth);
	tooltip.ModeDescription:SetText(self.modeDescription or "");
	tooltip.ModeDescription:ClearAllPoints();
	tooltip.ModeDescription:SetPoint("TOPLEFT", specStats and tooltip.SeasonMostPlayedSpec or tooltip.SeasonPlayed, "BOTTOMLEFT", 0, -13);
	tooltip.ModeDescription:SetShown(self.modeDescription);

	tooltip:ClearAllPoints();
	local xOffset = 0;
	local yOffset = isSoloShuffle and -100 or 0;
	tooltip:SetPoint("BOTTOMLEFT", self, "TOPRIGHT", xOffset, yOffset);
	tooltip:Layout();
	tooltip:Show();
end

---------------------------------------------------------------
-- Rewards
---------------------------------------------------------------

local function AddPVPRewardCurrency(tooltip, currencyID, amount)
	local currencyInfo = C_CurrencyInfo.GetBasicCurrencyInfo(currencyID, amount);
	if currencyInfo then
		local text = BONUS_OBJECTIVE_REWARD_WITH_COUNT_FORMAT:format(currencyInfo.icon, currencyInfo.displayAmount, currencyInfo.name);
		local currencyColor = GetColorForCurrencyReward(currencyID, currencyInfo.displayAmount);
		tooltip:AddLine(text, currencyColor:GetRGB());
	end
end

PVPStandardRewardMixin = CreateFromMixins(CallbackRegistryMixin);

function PVPStandardRewardMixin:OnLoad()
	CallbackRegistryMixin.OnLoad(self);
	self:AddDynamicEventMethod(EventRegistry, "PVPUI.AvailablePVPRolesUpdated", self.OnAvailablePVPRolesUpdated);
end

function PVPStandardRewardMixin:OnEnter()
	if (not self.Icon:IsShown()) then
		return;
	end
	EmbeddedItemTooltip:SetOwner(self, "ANCHOR_RIGHT");
	EmbeddedItemTooltip:SetText(PVP_REWARD_TOOLTIP);
	self.UpdateTooltip = nil;

	if self.experience and self.experience > 0 then
		GameTooltip_AddColoredLine(EmbeddedItemTooltip, PVP_REWARD_XP_FORMAT:format(BreakUpLargeNumbers(self.experience)), HIGHLIGHT_FONT_COLOR);
	else
		AddPVPRewardCurrency(EmbeddedItemTooltip, Constants.CurrencyConsts.HONOR_CURRENCY_ID, self.honor);
	end
	if self.conquestAmount and self.conquestAmount > 0 then
		AddPVPRewardCurrency(EmbeddedItemTooltip, Constants.CurrencyConsts.CONQUEST_CURRENCY_ID, self.conquestAmount);
	end

	if self.itemID then
		GameTooltip_AddBlankLineToTooltip(EmbeddedItemTooltip);
		EmbeddedItemTooltip_SetItemByID(EmbeddedItemTooltip.ItemTooltip, self.itemID, self.quantity);
	elseif self.currencyID and self.currencyID ~= CONQUEST_CURRENCY_ID then
		GameTooltip_AddBlankLineToTooltip(EmbeddedItemTooltip);
		EmbeddedItemTooltip_SetCurrencyByID(EmbeddedItemTooltip.ItemTooltip, self.currencyID, self.quantity);
	end
	EmbeddedItemTooltip:Show();
end

function PVPStandardRewardMixin:OnLeave()
	EmbeddedItemTooltip:Hide();
	self.UpdateTooltip = nil;
end

function PVPStandardRewardMixin:OnAvailablePVPRolesUpdated()
	self:RefreshRoleShortageBonus();
end

function PVPStandardRewardMixin:RefreshRoleShortageBonus()
	if not self.RoleShortageBonus:HasRewardInfo() then
		self.RoleShortageBonus:Hide();
		return;
	end

	-- The Enlistment Bonus appears in the same location as the Role Shortage Bonus.
	-- They should never be active at the same time, but let's prioritize displaying the Enlistment Bonus just in case.
	local showingEnlistmentBonus = self.EnlistmentBonus:IsShown();
	if showingEnlistmentBonus then
		self.RoleShortageBonus:Hide();
		return;
	end

	local playerCanQueueForBonus = false;	
	local playerClassID = PlayerUtil.GetClassID();
	for specIndex = 1, C_SpecializationInfo.GetNumSpecializationsForClassID(playerClassID) do
		local specID, specName, specDescription, specIcon, role, isRecommended, isAllowed = GetSpecializationInfoForClassID(playerClassID, specIndex);
		if tContains(self.RoleShortageBonus.rewardInfo.validRoles, role) then
			playerCanQueueForBonus = true;
			break;
		end
	end

	self.RoleShortageBonus:SetShown(playerCanQueueForBonus);
end

function PVPRewardEnlistmentBonus_OnEnter(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	local spellName = C_Spell.GetSpellName(BATTLEGROUND_ENLISTMENT_BONUS);
	local spellDesc = C_Spell.GetSpellDescription(BATTLEGROUND_ENLISTMENT_BONUS);
	GameTooltip:SetText(spellName);
	GameTooltip:AddLine(spellDesc, 1, 1, 1, true);
	GameTooltip:Show();
end

local HONOR_INSET_WIDTH = 225;

PVPUIHonorInsetMixin = { }

PVPUIHonorInsetPanelType = EnumUtil.MakeEnum(
	"Casual",
	"Rated",
	"Plunderstorm",
	"TrainingGrounds"
);

function PVPUIHonorInsetMixin:Update()
	local activePanel = PVPQueueFrame.selection;
	if activePanel == HonorFrame then
		self.Background:SetAtlas("pvpqueue-sidebar-background", TextureKitConstants.UseAtlasSize);
		self:Show();
		self:DisplayPanel(PVPUIHonorInsetPanelType.Casual);
		return HONOR_INSET_WIDTH;
	elseif activePanel == ConquestFrame then
		self.Background:SetAtlas("pvpqueue-sidebar-background", TextureKitConstants.UseAtlasSize);
		self:Show();
		self:DisplayPanel(PVPUIHonorInsetPanelType.Rated);
		return HONOR_INSET_WIDTH;
	elseif activePanel == PlunderstormFrame then
		self.Background:SetAtlas("plunderstorm-pvpqueue-sidebar-background", TextureKitConstants.UseAtlasSize);
		self:Show();
		self:DisplayPanel(PVPUIHonorInsetPanelType.Plunderstorm);
		return HONOR_INSET_WIDTH;
	elseif activePanel == TrainingGroundsFrame then
		self.Background:SetAtlas("pvpqueue-sidebar-background", TextureKitConstants.UseAtlasSize);
		self:Show();
		self:DisplayPanel(PVPUIHonorInsetPanelType.TrainingGrounds);
		return HONOR_INSET_WIDTH;
	end

	self:Hide();
	return 0;
end

function PVPUIHonorInsetMixin:DisplayPanel(panelTypeToDisplay)
	for index, panel in ipairs(self.InsetPanels) do
		panel:SetShown(panel.panelType == panelTypeToDisplay);
	end
end

PVPUIHonorLevelDisplayMixin = { };

function PVPUIHonorLevelDisplayMixin:OnLoad()
	self:Pause();
	if UnitFactionGroup("player") == HORDE_PLAYER_FACTION_GROUP_NAME then
		self.Background:SetAtlas("pvpqueue-sidebar-honorbar-background-horde", false);
		self.FactionBadge:SetAtlas("pvpqueue-sidebar-honorbar-badge-horde", false);
	else
		self.Background:SetAtlas("pvpqueue-sidebar-honorbar-background-alliance", false);
		self.FactionBadge:SetAtlas("pvpqueue-sidebar-honorbar-badge-alliance", false);
	end
end

function PVPUIHonorLevelDisplayMixin:OnShow()
	self:RegisterEvent("HONOR_XP_UPDATE");
	self:RegisterEvent("HONOR_LEVEL_UPDATE");
	self:Update();
end

function PVPUIHonorLevelDisplayMixin:OnHide()
	self:UnregisterEvent("HONOR_XP_UPDATE");
	self:UnregisterEvent("HONOR_LEVEL_UPDATE");
end

function PVPUIHonorLevelDisplayMixin:OnEvent(event, ...)
	self:Update();
end

function PVPUIHonorLevelDisplayMixin:Update()
	-- progress bar
	local currentHonor = UnitHonor("player");
	local maxHonor = UnitHonorMax("player");
	CooldownFrame_SetDisplayAsPercentage(self, currentHonor / maxHonor);
	-- honor level
	local honorLevel = UnitHonorLevel("player");
	self.LevelLabel:SetFormattedText(HONOR_LEVEL_LABEL, honorLevel);
	-- badge icon
	local honorRewardInfo = C_PvP.GetHonorRewardInfo(honorLevel);
	if honorRewardInfo then
		self.LevelBadge:SetTexture(honorRewardInfo.badgeFileDataID);
		self.LevelBadge:Show();
		self.FactionBadge:Hide();
	else
		self.LevelBadge:Hide();
		self.FactionBadge:Show();
	end
	-- next reward level
	self.nextHonorLevelForReward = C_PvP.GetNextHonorLevelForReward(honorLevel);
	if not self.nextHonorLevelForReward then
		self.NextRewardLevel.LevelLabel:SetText("");
		self.NextRewardLevel.RingBorder:SetAtlas("pvpqueue-rewardring-black");
	else
		local nextRewardInfo = C_PvP.GetHonorRewardInfo(self.nextHonorLevelForReward);
		local iconTexture = select(10, GetAchievementInfo(nextRewardInfo.achievementRewardedID));
		if iconTexture then
			self.NextRewardLevel.RewardIcon:SetTexture(iconTexture);
		else
			self.NextRewardLevel.RewardIcon:SetColorTexture(0, 0, 0);
		end
		-- light up the reward if it's at the end of this level
		if honorLevel + 1 == self.nextHonorLevelForReward then
			self.NextRewardLevel.RingBorder:SetAtlas("pvpqueue-rewardring");
			self.NextRewardLevel.LevelLabel:SetText("");
			self.NextRewardLevel.RewardIcon:SetDesaturated(false);
			self.NextRewardLevel.IconCover:Hide();
		else
			self.NextRewardLevel.RingBorder:SetAtlas("pvpqueue-rewardring-black");
			self.NextRewardLevel.LevelLabel:SetText(self.nextHonorLevelForReward);
			self.NextRewardLevel.RewardIcon:SetDesaturated(true);
			self.NextRewardLevel.IconCover:Show();
		end
	end
end

function PVPUIHonorLevelDisplayMixin:OnMouseUp(button)
	if button == "RightButton" then
		MenuUtil.CreateContextMenu(self, function(owner, rootDescription)
			rootDescription:SetTag("MENU_PVPUI_HONOR_LEVEL");

			local function IsSelected()
				return IsWatchingHonorAsXP();
			end

			local function SetSelected()
				local newValue = not IsSelected();
				SetWatchingHonorAsXP(newValue);

				if newValue then
					C_Reputation.SetWatchedFactionByIndex(0);
				end

				StatusTrackingBarManager:UpdateBarsShown();
			end

			rootDescription:CreateCheckbox(SHOW_FACTION_ON_MAINSCREEN, IsSelected, SetSelected);
		end);
	end
end

function PVPUIHonorLevelDisplayMixin:OnEnter()
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT", -20, -20);
	GameTooltip_SetTitle(GameTooltip, LIFETIME_HONOR);
	GameTooltip_AddColoredLine(GameTooltip, LIFETIME_HONOR_DESC, NORMAL_FONT_COLOR);
	GameTooltip_AddBlankLineToTooltip(GameTooltip);
	local currentHonor = UnitHonor("player");
	local maxHonor = UnitHonorMax("player");
	GameTooltip_AddColoredLine(GameTooltip, string.format(GENERIC_FRACTION_STRING_WITH_SPACING, currentHonor, maxHonor), HIGHLIGHT_FONT_COLOR);
	GameTooltip:Show();
end

PVPConquestBarMixin = { };

function PVPConquestBarMixin:OnLoad()
	self.Reward:SetTooltipAnchor("ANCHOR_BOTTOMRIGHT");
end

function PVPConquestBarMixin:OnShow()
	self:RegisterEvent("WEEKLY_REWARDS_ITEM_CHANGED");
	self:RegisterEvent("WEEKLY_REWARDS_UPDATE");
	self:RegisterEvent("CURRENCY_DISPLAY_UPDATE");
	self:Update();
end

function PVPConquestBarMixin:OnHide()
	self:UnregisterEvent("WEEKLY_REWARDS_ITEM_CHANGED");
	self:UnregisterEvent("WEEKLY_REWARDS_UPDATE");
	self:UnregisterEvent("CURRENCY_DISPLAY_UPDATE");
end

function PVPConquestBarMixin:OnEvent(event, ...)
	if event == "WEEKLY_REWARDS_ITEM_CHANGED" or event == "WEEKLY_REWARDS_UPDATE" or event == "CURRENCY_DISPLAY_UPDATE" then
		self:Update();
	end
end

function PVPConquestBarMixin:OnEnter()
	self.Reward:TryShowTooltip();
end

function PVPConquestBarMixin:OnLeave()
	self.Reward:HideTooltip();
end

function PVPConquestLockTooltipShow(self)
	GameTooltip:SetOwner(self, 'ANCHOR_RIGHT');
	GameTooltip:SetText(string.format(FEATURE_BECOMES_AVAILABLE_AT_LEVEL, GetMaxLevelForLatestExpansion()));
	GameTooltip:Show();
end

function PVPConquestBarMixin:Update()
	local shouldShowConquestBar = false;
	local maxProgress = 0;
	local progress = 0;

	local currencyInfo = C_CurrencyInfo.GetCurrencyInfo(Constants.CurrencyConsts.CONQUEST_CURRENCY_ID);
	if currencyInfo then
		shouldShowConquestBar = currencyInfo.maxQuantity > 0;
		maxProgress = currencyInfo.maxQuantity;
		progress = math.min(currencyInfo.totalEarned, maxProgress);
	end
	self:SetShown(shouldShowConquestBar);

	self.locked = not GameRulesUtil.IsPlayerAtEffectiveMaxLevel();
	self.Lock:SetShown(self.locked);

	local weeklyProgress = C_WeeklyRewards.GetConquestWeeklyProgress();
	local displayType = weeklyProgress.displayType;

	local isAtMax = progress >= maxProgress;
	if not isAtMax then
		if displayType == Enum.ConquestProgressBarDisplayType.Seasonal then
			self.FillTexture:SetAtlas("_pvpqueue-conquestbar-fill-yellow");
		else
			self.FillTexture:SetAtlas("_pvpqueue-conquestbar-fill-blue");
		end
	else
		self.FillTexture:SetAtlas("_pvpqueue-conquestbar-fill-disabled");
	end

	local inactiveSeason = not ConquestFrame_HasActiveSeason();
	if self.locked or inactiveSeason or maxProgress == 0 then
		self:SetValue(0);
	else
		local maxCurrentProgress = math.min(progress, maxProgress);
		self:SetValue((maxCurrentProgress / maxProgress) * 100);
	end

	self:SetDisabled(inactiveSeason or self.locked);
	self.Border:SetDesaturated(isAtMax or self.disabled);

	self.Label:SetFormattedText(CONQUEST_BAR, progress, maxProgress);

	if self.locked or inactiveSeason then
		self.Reward:Clear();
	else
		self.Reward:Setup();
	end
end

function PVPConquestBarMixin:SetDisabled(disabled)
	if self.disabled ~= disabled then
		self.Border:SetDesaturated(disabled);
		self.Background:SetDesaturated(disabled);
		self.Reward.Ring:SetDesaturated(disabled);
		self.Reward.Icon:SetDesaturated(disabled);
		self.Label:SetAlpha(disabled and 0 or 1);
		local alpha = disabled and 0.6 or 1;
		self.Border:SetAlpha(alpha);
		self.Background:SetAlpha(alpha);
		self.disabled = disabled;
	end
end

NewPvpSeasonMixin = { };

local MAX_NUMBER_OF_PVP_SEASON_DESCRIPTIONS = 2;
local PVP_SEASON_DESCRIPTION_FORMAT = "SL_PVP_SEASON_DESCRIPTION%s";
local PVP_SEASON_DESCRIPTION_VERTICAL_SPACING = 14;

function NewPvpSeasonMixin:OnShow()
	if self.SeasonDescriptions == nil then
		self.SeasonDescriptions = {};
	end

	local seasonJourneyFirstReward = self.SeasonJourneyFirstReward;
	seasonJourneyFirstReward:RefreshFirstReward();

	local isSeasonJourneyFirstRewardShown = seasonJourneyFirstReward:IsShown();
	self.SeasonJourneyDescription:SetShown(isSeasonJourneyFirstRewardShown);
	self.SeasonJourneyRewardLabel:SetShown(isSeasonJourneyFirstRewardShown);

	local currentSeason = GetCurrentArenaSeason();
	if currentSeason == SL_START_SEASON then
		self.SeasonDescriptionHeader:SetText(SL_PVP_FIRST_SEASON_DESCRIPTION);

		for i, seasonDescription in ipairs(self.SeasonDescriptions) do
			seasonDescription:Hide();
		end
	else
		self.SeasonDescriptionHeader:SetText(PLAYER_V_PLAYER_SEASON:format(PVPUtil.GetCurrentSeasonNumber()));

		-- A season with a journey has its own description, so we show that one instead of the usual ones
		local isSeasonJourneyDescriptionShown = self.SeasonJourneyDescription:IsShown();
		for i = 1, MAX_NUMBER_OF_PVP_SEASON_DESCRIPTIONS do
			local seasonDescriptionText = _G[PVP_SEASON_DESCRIPTION_FORMAT:format(i)];
			local hasText = (seasonDescriptionText ~= nil);
			local shouldShowSeasonDescription = hasText and not isSeasonJourneyDescriptionShown;

			local seasonDescription = self.SeasonDescriptions[i];
			if seasonDescription == nil then
				if not shouldShowSeasonDescription then
					break;
				end

				local fontStringName = nil;
				seasonDescription = self:CreateFontString(fontStringName, "ARTWORK", "PVPSeasonChangesDescriptionTemplate");

				local relativeFontString = (i > 1) and self.SeasonDescriptions[i - 1] or self.SeasonDescriptionHeader;
				seasonDescription:SetPoint("TOP", relativeFontString, "BOTTOM", 0, -PVP_SEASON_DESCRIPTION_VERTICAL_SPACING);
			end

			seasonDescription:SetShown(shouldShowSeasonDescription);
			if shouldShowSeasonDescription then
				seasonDescription:SetText(seasonDescriptionText);
			end
		end
	end

	EventRegistry:TriggerEvent("PVPUI.NewSeasonPopupVisibilityChanged");
end

function NewPvpSeasonMixin:OnHide()
	EventRegistry:TriggerEvent("PVPUI.NewSeasonPopupVisibilityChanged");
end

function PVPNewSeasonPopupOnClick(self)
	self:GetParent():Hide();
	SetCVar("newPvpSeason", GetCurrentArenaSeason());
end

PVPWeeklyCasualPanelMixin = { };
function PVPWeeklyCasualPanelMixin:OnShow()
	self.HKLabel:Hide();
	self.HKValue:Hide();

	self.SeasonJourneyDisplay:RefreshVisibility();
end


PVPWeeklyRatedPanelMixin = { };

function PVPWeeklyRatedPanelMixin:OnLoad()
	self:OverrideInheritedTierIconSize();
end

function PVPWeeklyRatedPanelMixin:OverrideInheritedTierIconSize()
	self.Tier.Icon:SetSize(64, 64);
end

function PVPWeeklyRatedPanelMixin:OnShow()
	self:RegisterEvent("PVP_RATED_STATS_UPDATE");
	self:Update()
end

function PVPWeeklyRatedPanelMixin:OnHide()
	self:UnregisterEvent("PVP_RATED_STATS_UPDATE");
end

function PVPWeeklyRatedPanelMixin:OnEvent(event, ...)
	if event == "PVP_RATED_STATS_UPDATE" then
		self:Update();
	end
end

function PVPWeeklyRatedPanelMixin:Update()
	self.SeasonJourneyDisplay:RefreshVisibility();

	local seasonState = ConquestFrame.seasonState;
	local Tier = self.Tier;
	if seasonState == SEASON_STATE_PRESEASON then
		Tier:Hide();
	else
		Tier:Show();

		local Title = Tier.Title;
		if seasonState == SEASON_STATE_OFFSEASON then
			Title:SetText(PVP_LAST_SEASON_HIGH);
			Title:SetTextColor(DISABLED_FONT_COLOR:GetRGB());
		else
			Title:SetText(PVP_SEASON_HIGH);
			Title:SetTextColor(NORMAL_FONT_COLOR:GetRGB());
		end

		local tierID, nextTierID = C_PvP.GetSeasonBestInfo();
		local tierInfo = C_PvP.GetPvpTierInfo(tierID);
		ConquestFrame_SetPanelTierInfo(Tier, tierInfo);

		local NextTier = Tier.NextTier;
		local nextTierInfo = nextTierID and C_PvP.GetPvpTierInfo(nextTierID);
		if nextTierInfo and seasonState ~= SEASON_STATE_OFFSEASON then
			NextTier.tierInfo = nextTierInfo;
			NextTier.Icon:SetTexture(nextTierInfo.tierIconID);
			NextTier:Show();
		else
			NextTier.tierInfo = nil;
			NextTier:Hide();
		end
	end
end

local function PVPQuestRewardSortFunction(firstValue, secondValue)
	return firstValue > secondValue;
end

PlunderstormQueueFrameMixin = {};

PlunderstormQueueFrameEvents = {
	"PARTY_LEADER_CHANGED",
	"GROUP_ROSTER_UPDATE",
	"GROUP_FORMED",
}

function PlunderstormQueueFrameMixin:OnLoad()
	self.QueueSelect.useLocalPlayIndex = true;
end

function PlunderstormQueueFrameMixin:OnShow()
	EventRegistry:TriggerEvent("PlunderstormQueueTutorial.Update");
	FrameUtil.RegisterFrameForEvents(self, PlunderstormQueueFrameEvents);
end

function PlunderstormQueueFrameMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, PlunderstormQueueFrameEvents);
end

function PlunderstormQueueFrameMixin:OnEvent(event, ...)
	if event == "PARTY_LEADER_CHANGED" or
	   event == "GROUP_ROSTER_UPDATE" or
	   event == "GROUP_FORMED" then
		self.QueueSelect:UpdateButtons();
	end
end

StartPlunderstormQueueButtonMixin = {};

local PlunderstormQueueButtonEvents = {
	"LOBBY_MATCHMAKER_QUEUE_STATUS_UPDATE",
	"LOBBY_MATCHMAKER_QUEUE_ABANDONED",
	"PARTY_LEADER_CHANGED",
}

function StartPlunderstormQueueButtonMixin:OnShow()
	self:UpdateState();

	FrameUtil.RegisterFrameForEvents(self, PlunderstormQueueButtonEvents);
	EventRegistry:RegisterCallback("QueueStatusUpdate.QueuesUpdated", self.UpdateState, self);
end

function StartPlunderstormQueueButtonMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, PlunderstormQueueButtonEvents);
	EventRegistry:UnregisterCallback("QueueStatusUpdate.QueuesUpdated", self);
end

function StartPlunderstormQueueButtonMixin:OnClick()
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);

	if ( C_LobbyMatchmakerInfo.IsInQueue() ) then
		C_LobbyMatchmakerInfo.AbandonQueue();
	else
		local queueSelect = self:GetParent().QueueSelect;
		local queueType = queueSelect:GetQueueType();
		C_LobbyMatchmakerInfo.EnterQueue(queueType);
	end

	self:UpdateState();
end

function StartPlunderstormQueueButtonMixin:OnEnter()
	if ( self.tooltip ) then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
		GameTooltip:SetText(self.tooltip, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, 1, true);
	end
end

function StartPlunderstormQueueButtonMixin:OnLeave()
	GameTooltip:Hide();
end

function StartPlunderstormQueueButtonMixin:OnEvent(event, ...)
	if ( event == "LOBBY_MATCHMAKER_QUEUE_STATUS_UPDATE" or
		 event == "LOBBY_MATCHMAKER_QUEUE_ABANDONED" or
		 event == "PARTY_LEADER_CHANGED" ) then
		self:UpdateState();
	end
end

function StartPlunderstormQueueButtonMixin:UpdateState()
	local enabled = true;
	local tooltip = nil;
	if ( not QueueStatusFrame:HasNonPlunderstormQueue() ) then
		enabled = false;
		tooltip = PLUNDERSTORM_QUEUE_TOOLTIP_ERROR;
	end

	if ( UnitInParty("player") and not UnitIsGroupLeader("player") ) then
		enabled = false;
		tooltip = ERR_NOT_LEADER;
	end

	self:SetEnabled(enabled);
	self.tooltip = tooltip;
	self:SetText(not C_LobbyMatchmakerInfo.IsInQueue() and WOW_LABS_JOIN_QUEUE or WOW_LABS_LEAVE_QUEUE);
end

PlunderstormPanelMixin = {};

local PlunderstormPanelEvents = {
	"ACCOUNT_STORE_CURRENCY_AVAILABLE_UPDATED",
	"STORE_FRONT_STATE_UPDATED",
};

function PlunderstormPanelMixin:OnLoad()
	self.PlunderstoreButton:SetScript("OnClick", function()
		AccountStoreUtil.ToggleAccountStore();
	end);

	self.PlunderDesc:SetScript("OnEnter", function(onEnterSelf)
		if (onEnterSelf:IsTruncated()) then
			GameTooltip:SetOwner(onEnterSelf, "ANCHOR_RIGHT");
			GameTooltip:AddLine(onEnterSelf:GetText());
			GameTooltip:Show();
		end
	end);

	self.PlunderDesc:SetScript("OnLeave", function() GameTooltip_Hide(); end);

	self.PlunderDisplay:SetScript("OnEnter", function(onEnterSelf)
		GameTooltip:SetOwner(onEnterSelf, "ANCHOR_RIGHT");

		local accountStoreCurrencyID = C_AccountStore.GetCurrencyIDForStore(Constants.AccountStoreConsts.PlunderstormStoreFrontID);
		if accountStoreCurrencyID then
			AccountStoreUtil.AddCurrencyTotalTooltip(GameTooltip, accountStoreCurrencyID);
			GameTooltip:Show();
		end
	end);

	self.PlunderDisplay:SetScript("OnLeave", function() GameTooltip_Hide(); end);
end

local function IsPlunderstoreEnabled()
	return C_AccountStore.GetStoreFrontState(Constants.AccountStoreConsts.PlunderstormStoreFrontID) == Enum.AccountStoreState.Available;
end

function PlunderstormPanelMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, PlunderstormPanelEvents);

	self:UpdatePlunder();

	self.PlunderstoreButton:SetEnabled(IsPlunderstoreEnabled());
end

function PlunderstormPanelMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, PlunderstormPanelEvents);
end

function PlunderstormPanelMixin:OnEvent(event, ...)
	if event == "ACCOUNT_STORE_CURRENCY_AVAILABLE_UPDATED" then
		self:UpdatePlunder();
	elseif event == "STORE_FRONT_STATE_UPDATED" then
		self.PlunderstoreButton:SetEnabled(IsPlunderstoreEnabled());
	end
end

function PlunderstormPanelMixin:UpdatePlunder()
	local accountStoreCurrencyID = C_AccountStore.GetCurrencyIDForStore(Constants.AccountStoreConsts.PlunderstormStoreFrontID);
	if not accountStoreCurrencyID then
		self.PlunderDisplay:SetText("-");
	end

	self.PlunderDisplay:SetText(AccountStoreUtil.FormatCurrencyDisplayWithWarning(accountStoreCurrencyID));
end

PVPQuestRewardMixin = { };

function PVPQuestRewardMixin:OnShow()
	self:RegisterEvent("QUEST_LOG_UPDATE");
end

function PVPQuestRewardMixin:OnHide()
	self:RegisterEvent("QUEST_LOG_UPDATE");
end

function PVPQuestRewardMixin:OnEvent(event, ...)
	if(event == "QUEST_LOG_UPDATE") then
		self:Init(self.questID);
	end
end

function PVPQuestRewardMixin:Init(questID)
	self.questID = questID;
	self.Icon:Hide();

	if (not self.questID) then
		return;
	end

	if (not HaveQuestData(self.questID)) then
		self.questInCache = false;
		return;
	end

	--We already have set up the frame if the quest is set to in your cache.
	if (self.questInCache and self.Icon:IsShown()) then
		return;
	end

	local isCompleted;
	if (C_QuestLog.IsOnQuest(self.questID)) then
		isCompleted =  C_QuestLog.IsComplete(self.questID)
	else
		isCompleted = C_QuestLog.IsQuestFlaggedCompleted(self.questID);
	end

	self.Icon:SetDesaturated(isCompleted);
	if self.CheckMark then
		self.CheckMark:SetShown(isCompleted);
	end

	self.questInCache = true;
	local rewards = { };
	rewards.currencyRewards = { };
	local continuableContainer = ContinuableContainer:Create();
	for index, currencyReward in ipairs(C_QuestLog.GetQuestRewardCurrencies(self.questID)) do
		local reward = { };
		reward.texture = currencyReward.texture;
		reward.quality = currencyReward.quality;
		tinsert(rewards.currencyRewards, reward);
	end

	local numItems = GetNumQuestLogRewards(questID);
	for i = 1, numItems do
		local name, texture, count, quality, isUsable, itemID = GetQuestLogRewardInfo(i, questID);
		local item = Item:CreateFromItemID(itemID);
		continuableContainer:AddContinuable(item);
	end

	continuableContainer:ContinueOnLoad(function()
		rewards.itemRewards = { };
		local numItems = GetNumQuestLogRewards(questID);
		for i = 1, numItems do
			local name, texture, count, quality, isUsable, itemID = GetQuestLogRewardInfo(i, questID);
			local reward = { };
			reward.texture = texture;
			reward.quality = quality;
			tinsert(rewards.itemRewards, reward);
		end

		if (rewards.itemRewards and #rewards.itemRewards > 1) then
			table.sort(self.itemRewards, function(a, b)
				return PVPQuestRewardSortFunction(a.quality, b.quality);
			end);
		end

		if(rewards.currencyRewards and #rewards.currencyRewards > 1) then
			table.sort(rewards.currencyRewards, function(a, b)
				return PVPQuestRewardSortFunction(a.quality, b.quality);
			end);
		end
		if(rewards and rewards.itemRewards and rewards.itemRewards[1]) then
			self.Icon:SetTexture(rewards.itemRewards[1].texture);
			self.Icon:Show();
		elseif(rewards and rewards.currencyRewards and rewards.currencyRewards[1]) then
			self.Icon:SetTexture(rewards.currencyRewards[1].texture)
			self.Icon:Show();
		end
	end);

	self:Show();
end

function PVPQuestRewardMixin:OnEnter()
	self.shouldShowObjectivesAsStatusBar = true;
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	if ( not C_QuestLog.IsOnQuest(self.questID) and C_QuestLog.IsQuestFlaggedCompleted(self.questID)) then
		GameTooltip_AddColoredLine(GameTooltip, GOAL_COMPLETED, GREEN_FONT_COLOR);
		GameTooltip:Show();
	else
		GameTooltip_AddQuest(self);
	end
end

function PVPQuestRewardMixin:OnLeave()
	GameTooltip:Hide();
end

local function UserActionClosePVPTalentPrestigeLevelDialog(frame)
	PlaySound(SOUNDKIT.UI_PVP_HONOR_PRESTIGE_WINDOW_CLOSE);
	frame:Hide();
end

PVPTalentPrestigeLevelDialogCloseButtonMixin = {};

function PVPTalentPrestigeLevelDialogCloseButtonMixin:OnClick()
	UserActionClosePVPTalentPrestigeLevelDialog(self:GetParent());
end

PVPRewardRoleShortageBonusMixin = {};

function PVPRewardRoleShortageBonusMixin:Init(rewardInfo)
	self.rewardInfo = rewardInfo;

	if rewardInfo then
		local iconTexture = C_Item.GetItemIconByID(rewardInfo.rewardItemID);
		self.Icon:SetTexture(iconTexture or QUESTION_MARK_ICON);
	end
end

function PVPRewardRoleShortageBonusMixin:HasRewardInfo()
	return self.rewardInfo ~= nil;
end

function PVPRewardRoleShortageBonusMixin:OnEnter()
	if self.rewardInfo then
		self:RefreshTooltip();
	end
end

function PVPRewardRoleShortageBonusMixin:RefreshTooltip()
	EmbeddedItemTooltip:SetOwner(self, "ANCHOR_RIGHT");
	GameTooltip_SetTitle(EmbeddedItemTooltip, BATTLEGROUND_HOLIDAY, NORMAL_FONT_COLOR);
	local spellDescription = C_Spell.GetSpellDescription(self.rewardInfo.rewardSpellID);
	if spellDescription then
		GameTooltip_AddHighlightLine(EmbeddedItemTooltip, spellDescription, false);
	end

	GameTooltip_AddBlankLineToTooltip(EmbeddedItemTooltip);
	EmbeddedItemTooltip_SetItemByID(EmbeddedItemTooltip.ItemTooltip, self.rewardInfo.rewardItemID);		
	EmbeddedItemTooltip:Show();
end

function PVPRewardRoleShortageBonusMixin:OnLeave()
	EmbeddedItemTooltip:Hide();
end

---------------------------------------------------------------
-- TRAINING GROUNDS FRAME
---------------------------------------------------------------

TrainingGroundsFrameMixin = {};

local TrainingGroundsFrameEvents = {
	"GROUP_ROSTER_UPDATE",
	"LFG_LIST_ACTIVE_ENTRY_UPDATE",
	"LFG_LIST_SEARCH_RESULT_UPDATED",
	"TRAINING_GROUNDS_ENABLED_STATUS_UPDATED",
};

local TrainingGroundPVPType = EnumUtil.MakeEnum(
	"Specific",
	"Bonus"
);

function TrainingGroundsFrameMixin:OnLoad()
	InitializeRoleListOnFrame(self);
	self:InitializeEventCallbacks();
	self:InitializePVPTypeFrames();
	self:InitializeTypeDropdown();
	self:InitializeSelectedPVPType();
	self:InitializeQueueButton();
end

function TrainingGroundsFrameMixin:InitializePVPTypeFrames()
	local function GetTrainingGroundsFrame()
		return self;
	end
	self.SpecificTrainingGroundList.GetTrainingGroundsFrame = GetTrainingGroundsFrame;
	self.BonusTrainingGroundList.GetTrainingGroundsFrame = GetTrainingGroundsFrame;
end

function TrainingGroundsFrameMixin:InitializeEventCallbacks()
	self:AddDynamicEventMethod(EventRegistry, "LobbyMatchmaker.UpdateQueueState", self.OnLobbyMatchmakerUpdateQueueState);
end

function TrainingGroundsFrameMixin:InitializeQueueButton()
	self.QueueButton:SetScript("OnClick", function() 
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
		local queueOption = self:GetSelectedQueueOption();
		if queueOption then
			if queueOption == "RandomTrainingGroundBG" then
				C_PvP.JoinRandomTrainingGroundBG();
			elseif queueOption == "RandomTrainingGroundArena" then
				C_PvP.JoinRandomTrainingGroundArena();
			else
				C_PvP.JoinTrainingGround(queueOption);
			end
		end
	end);
end

function TrainingGroundsFrameMixin:OnShow()
	CallbackRegistrantMixin.OnShow(self);

	FrameUtil.RegisterFrameForEvents(self, TrainingGroundsFrameEvents);

	self:RefreshQueueButton();
end

function TrainingGroundsFrameMixin:OnHide()
	CallbackRegistrantMixin.OnHide(self);

	FrameUtil.UnregisterFrameForEvents(self, TrainingGroundsFrameEvents);
end

function TrainingGroundsFrameMixin:OnEvent(event, ...)
	if event == "GROUP_ROSTER_UPDATE" or event == "LFG_LIST_ACTIVE_ENTRY_UPDATE" or event == "LFG_LIST_SEARCH_RESULT_UPDATED" or event == "TRAINING_GROUNDS_ENABLED_STATUS_UPDATED" then
		self:RefreshQueueButton();
	end
end

function TrainingGroundsFrameMixin:OnLobbyMatchmakerUpdateQueueState()
	self:RefreshQueueButton();
end

function TrainingGroundsFrameMixin:InitializeTypeDropdown()
	self.TypeDropdown:SetWidth(180);
	self.TypeDropdown:SetupMenu(function(_dropdown, rootDescription)
		rootDescription:SetTag("MENU_PVPUI_TRAINING_GROUND_TYPE");

		local function IsSelected(pvpType)
			return self:GetSelectedPVPType() == pvpType;
		end
		
		local function SetSelected(pvpType)
			self:SetSelectedPVPType(pvpType);
		end

		rootDescription:CreateRadio(BONUS_BATTLEGROUNDS, IsSelected, SetSelected, TrainingGroundPVPType.Bonus);
		rootDescription:CreateRadio(SPECIFIC_BATTLEGROUNDS, IsSelected, SetSelected, TrainingGroundPVPType.Specific);
	end);
end

function TrainingGroundsFrameMixin:SetSelectedPVPType(pvpType)
	self.selectedPVPType = pvpType;

	self:RefreshVisualsForSelectedPVPType();
	self:RefreshQueueButton();
	self.TypeDropdown:GenerateMenu();
end

function TrainingGroundsFrameMixin:GetSelectedPVPType()
	return self.selectedPVPType;
end

function TrainingGroundsFrameMixin:InitializeSelectedPVPType()
	self:SetSelectedPVPType(TrainingGroundPVPType.Bonus);
end

function TrainingGroundsFrameMixin:RefreshVisualsForSelectedPVPType()
	self.SpecificTrainingGroundList:SetShown(self.selectedPVPType == TrainingGroundPVPType.Specific);
	self.BonusTrainingGroundList:SetShown(self.selectedPVPType == TrainingGroundPVPType.Bonus);
end

function TrainingGroundsFrameMixin:RefreshQueueButton()
	self:RefreshQueueButtonText();
	self:RefreshQueueButtonEnabledState();
end

function TrainingGroundsFrameMixin:GetQueueButtonDisabledReason()
	if not C_PvP.AreTrainingGroundsEnabled() then
		return ERR_PVP_TRAINING_GROUNDS_DISABLED;
	end

	local isPartyLeader = not IsInGroup(LE_PARTY_CATEGORY_HOME) or UnitIsGroupLeader("player", LE_PARTY_CATEGORY_HOME);
	if not isPartyLeader then
		return ERR_NOT_LEADER;
	end

	if C_LobbyMatchmakerInfo.IsInQueue() then
		return WOW_LABS_CANNOT_ENTER_NON_PLUNDER_QUEUE;
	end

	local numLFGListGroupsAppliedTo = select(2, C_LFGList.GetNumApplications());
	local hasActiveLFGListApplications = numLFGListGroupsAppliedTo > 0;
	if hasActiveLFGListApplications then
		return CANNOT_DO_THIS_WITH_LFGLIST_APP;
	end
	
	local hasActiveLFGListGroup = C_LFGList.HasActiveEntryInfo();
	if hasActiveLFGListGroup then
		return CANNOT_DO_THIS_WHILE_LFGLIST_LISTED;
	end

	if not self:GetSelectedQueueOption() then
		return "";
	end
end

function TrainingGroundsFrameMixin:RefreshQueueButtonEnabledState()
	local disabledReason = self:GetQueueButtonDisabledReason();
	self.QueueButton:SetEnabled(disabledReason == nil);
	self.QueueButton.disabledTooltip = disabledReason;
end

function TrainingGroundsFrameMixin:RefreshQueueButtonText()
	local bestText = IsInGroup(LE_PARTY_CATEGORY_HOME) and BATTLEFIELD_GROUP_JOIN or BATTLEFIELD_JOIN;
	self.QueueButton:SetText(bestText);
end

function TrainingGroundsFrameMixin:GetSelectedQueueOption()
	local selectedPVPType = self:GetSelectedPVPType();
	if selectedPVPType == TrainingGroundPVPType.Bonus then
		return self.BonusTrainingGroundList:GetSelectedQueueOption();
	end

	if selectedPVPType == TrainingGroundPVPType.Specific then
		return self.SpecificTrainingGroundList:GetSelectedQueueOption();
	end
end

BonusTrainingGroundListMixin = {};

local BonusTrainingGroundListEvents = {
	"PLAYER_LEVEL_UP",
	"PVPQUEUE_ANYWHERE_SHOW",
	"PVPQUEUE_ANYWHERE_UPDATE_AVAILABLE",
	"PVP_RATED_STATS_UPDATE",
	"PVP_REWARDS_UPDATE",
};

function BonusTrainingGroundListMixin:OnLoad()
	self:InitializeBonusButtons();
end

function BonusTrainingGroundListMixin:InitializeBonusButtons()
	for index, button in ipairs(self.BonusTrainingGroundButtons) do
		button.GetBonusTrainingGroundList = function() return self; end;

		local enabled, minLevel = true, 0;
		button:SetButtonState(enabled, minLevel);
	end
end

function BonusTrainingGroundListMixin:SetSelectedQueueOption(selectedQueueOption)
	local alreadySelected = self:GetSelectedQueueOption() == selectedQueueOption;
	if alreadySelected then
		return;
	end

	self.selectedQueueOption = selectedQueueOption;
	for index, button in ipairs(self.BonusTrainingGroundButtons) do
		button:RefreshSelectedHighlight();
	end
	self:GetTrainingGroundsFrame():RefreshQueueButton();
end

function BonusTrainingGroundListMixin:GetSelectedQueueOption()
	return self.selectedQueueOption;
end

function BonusTrainingGroundListMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, BonusTrainingGroundListEvents);

	QueueUpdater:RequestInfo();
	QueueUpdater:AddRef();

	self:TrySelectFirstQueueOptionIfNoneSelected();
end

function BonusTrainingGroundListMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, BonusTrainingGroundListEvents);

	QueueUpdater:RemoveRef();
end

function BonusTrainingGroundListMixin:OnEvent(event, ...)
	if tContains(BonusTrainingGroundListEvents, event) then
		self:Refresh();
	end
end

function BonusTrainingGroundListMixin:TrySelectFirstQueueOptionIfNoneSelected()
	if not self:GetSelectedQueueOption() then
		self:SetSelectedQueueOption(self.RandomTrainingGroundBGButton.queueOption);
	end
end

function BonusTrainingGroundListMixin:Refresh()
	for index, button in ipairs(self.BonusTrainingGroundButtons) do
		button:RefreshVisuals();
	end
end

TrainingGroundActivityButtonMixin = CreateFromMixins(PVPCasualActivityButtonMixin);

local queueOptionToRewardGetter = {
	["RandomTrainingGroundBG"] = C_PvP.GetRandomTrainingGroundBGRewards;
	["RandomTrainingGroundArena"] = C_PvP.GetRandomTrainingGroundArenaRewards;
};

function TrainingGroundActivityButtonMixin:OnLoad()
	self:InitializeAnchorPosition();
	self:InitializeTitleText();
end

function TrainingGroundActivityButtonMixin:OnClick()
	self:Select();
end

function TrainingGroundActivityButtonMixin:Select()
	self:GetBonusTrainingGroundList():SetSelectedQueueOption(self:GetQueueOption());
end

function TrainingGroundActivityButtonMixin:OnShow()
	self:RefreshVisuals();
end

function TrainingGroundActivityButtonMixin:InitializeAnchorPosition()
	self.Anchor:ClearAllPoints();
	self.Anchor:SetPoint("TOPLEFT", self);
	self.Anchor:SetPoint("BOTTOMRIGHT", self);
end

function TrainingGroundActivityButtonMixin:InitializeTitleText()
	self.Title:SetText(self.titleText);
end

function TrainingGroundActivityButtonMixin:SetButtonState(enable, minLevel)
	self:SetEnabled(enable);
	self.minLevel = minLevel or 0;

	self:RefreshVisualsForEnabledState();
end

function TrainingGroundActivityButtonMixin:RefreshVisualsForEnabledState()
	self:RefreshTitleTextColor();
	self:RefreshNormalTextureAlpha();
	self:RefreshLevelRequirementAndTitleAnchoring();
	self:RefreshRewardDisplay();
end

function TrainingGroundActivityButtonMixin:RefreshRewardDisplay()
	local rewardGetterFunction = queueOptionToRewardGetter[self:GetQueueOption()];
	if not rewardGetterFunction then
		return;
	end

	PVPUIFrame_ConfigureRewardFrame(self.Reward, rewardGetterFunction());
end

function TrainingGroundActivityButtonMixin:RefreshTitleTextColor()
	local bestTextColor = self:IsEnabled() and HIGHLIGHT_FONT_COLOR or DISABLED_FONT_COLOR;
	self.Title:SetTextColor(bestTextColor:GetRGBA());
end

function TrainingGroundActivityButtonMixin:RefreshNormalTextureAlpha()
	local bestAlpha = self:IsEnabled() and 1 or 0.5;
	self.NormalTexture:SetAlpha(bestAlpha);
end

function TrainingGroundActivityButtonMixin:RefreshLevelRequirementAndTitleAnchoring()
	local shouldShowLevelRequirement = not self:IsEnabled() and PartyUtil.GetMinLevel() < self.minLevel;
	self.LevelRequirement:SetShown(shouldShowLevelRequirement);
	if not shouldShowLevelRequirement then
		self.Title:SetPoint("LEFT", self.Anchor, "LEFT", 20, -1);
		return;
	end

	self.LevelRequirement:SetFormattedText(UNLOCKS_AT_LEVEL, self.minLevel);
	local height = self.LevelRequirement:GetHeight() + 4;
	self.Title:SetPoint("LEFT", self.Anchor, "LEFT", 20, (height / 2) - 1);
end

function TrainingGroundActivityButtonMixin:RefreshSelectedHighlight()
	self.SelectedTexture:SetShown(self:IsEnabled() and self:IsSelected());
end

function TrainingGroundActivityButtonMixin:RefreshVisuals()
	self:RefreshVisualsForEnabledState();
	self:RefreshSelectedHighlight();
end

function TrainingGroundActivityButtonMixin:GetQueueOption()
	return self.queueOption;
end

function TrainingGroundActivityButtonMixin:IsSelected()
	return self:GetBonusTrainingGroundList():GetSelectedQueueOption() == self:GetQueueOption();
end

function TrainingGroundActivityButtonMixin:OnEnter()
	self:TryShowTooltip();
end

function TrainingGroundActivityButtonMixin:TryShowTooltip()
	local hasTooltipText = self.tooltipTitle or self.tooltipDescription;
	if not hasTooltipText then
		return;
	end

	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	GameTooltip_SetTitle(GameTooltip, self.tooltipTitle);
	GameTooltip_AddNormalLine(GameTooltip, self.tooltipDescription);
	GameTooltip:Show();
end

function TrainingGroundActivityButtonMixin:OnLeave()
	GameTooltip:Hide();
end

SpecificTrainingGroundListMixin = {};

local SpecificTrainingGroundListEvents = {
	"PLAYER_LEVEL_UP",
	"PVPQUEUE_ANYWHERE_SHOW",
	"PVPQUEUE_ANYWHERE_UPDATE_AVAILABLE",
	"PVP_RATED_STATS_UPDATE",
};

function SpecificTrainingGroundListMixin:OnLoad()
	self:InitializeScrollBox();
end

function SpecificTrainingGroundListMixin:InitializeScrollBox()
	local topPadding, bottomPadding, leftPadding, rightPadding = 1, 0, 2, 0;
	local elementSpacing = 0;
	local view = CreateScrollBoxListLinearView(topPadding, bottomPadding, leftPadding, rightPadding, elementSpacing);

	local function GetSpecificTrainingGroundList()
		return self;
	end
	view:SetElementInitializer("PVPSpecificTrainingGroundButtonTemplate", function(button, elementData)
		button.GetSpecificTrainingGroundList = GetSpecificTrainingGroundList;
		button:Initialize(elementData);
		button:SetScript("OnClick", function(button, mouseButtonName)
			self.selectionBehavior:ToggleSelect(button);
			self:GetTrainingGroundsFrame():RefreshQueueButton();
		end);
	end);
		
	ScrollUtil.InitScrollBoxListWithScrollBar(self.ScrollBox, self.ScrollBar, view);

	self.selectionBehavior = ScrollUtil.AddSelectionBehavior(self.ScrollBox, SelectionBehaviorFlags.Intrusive);
	self.selectionBehavior:RegisterCallback(SelectionBehaviorMixin.Event.OnSelectionChanged, function(o, elementData, selected)
		local button = self.ScrollBox:FindFrame(elementData);
		if button then
			button:SetSelected(selected);
		end
	end, self);
end

function SpecificTrainingGroundListMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, SpecificTrainingGroundListEvents);

	self:Refresh();
end

function SpecificTrainingGroundListMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, SpecificTrainingGroundListEvents);
end

function SpecificTrainingGroundListMixin:OnEvent(event, ...)
	if tContains(SpecificTrainingGroundListEvents, event) then
		self:Refresh();
	end
end

function SpecificTrainingGroundListMixin:GetSelectedQueueOption()
	local selectedElementData = self.selectionBehavior:GetSelectedElementData()[1];
	if selectedElementData then
		return selectedElementData.lfgDungeonID;
	end
end

local function ShouldTrainingGroundBeVisibleInSpecificList(trainingGround)
	if not trainingGround or trainingGround.isRandom then
		return false;
	end

	local _isAvailableForAll, isAvailableForPlayer, _hideIfNotJoinable, _totalGroupSizeRequired = IsLFGDungeonJoinable(trainingGround.lfgDungeonID);
	return isAvailableForPlayer;
end

function SpecificTrainingGroundListMixin:GetVisibleTrainingGrounds()
	local visibleTrainingGrounds = {};
	for _index, trainingGround in ipairs(C_PvP.GetTrainingGrounds()) do
		if ShouldTrainingGroundBeVisibleInSpecificList(trainingGround) then
			table.insert(visibleTrainingGrounds, trainingGround);
		end
	end

	return visibleTrainingGrounds;
end

function SpecificTrainingGroundListMixin:Refresh()
	self.ScrollBox:SetDataProvider(CreateDataProvider(self:GetVisibleTrainingGrounds()), ScrollBoxConstants.RetainScrollPosition);
end

PVPSpecificTrainingGroundButtonMixin = {};

function PVPSpecificTrainingGroundButtonMixin:Initialize(elementData)
	self.elementData = elementData;
	self.NameText:SetText(elementData.name);
	self.SizeText:SetFormattedText(PVP_TEAMTYPE, elementData.maxPlayers, elementData.maxPlayers);
	self.InfoText:SetText(elementData.gameType);
	self.Icon:SetTexture(elementData.icon or DEFAULT_BG_TEXTURE);

	-- Copy some data here for compatibility with PVPInstanceListEntryButtonTemplate (it expects these for tooltips)
	self.name = elementData.name;
	self.longDescription = elementData.longDescription;

	self:SetSelected(SelectionBehaviorMixin.IsElementDataIntrusiveSelected(elementData));
end

function PVPSpecificTrainingGroundButtonMixin:SetSelected(selected)
	local fontColor = selected and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR;
	self.NameText:SetTextColor(fontColor:GetRGB());
	self.SizeText:SetTextColor(fontColor:GetRGB());

	self.SelectedTexture:SetShown(selected);
end

PVPSeasonJourneyDisplayMixin = {};

local PVPSeasonJourneyDisplayStaticEvents =
{
	"MAJOR_FACTION_UNLOCKED",
	"ARENA_SEASON_WORLD_STATE",
};

local PVPSeasonJourneyDisplayDynamicEvents =
{
	"MAJOR_FACTION_RENOWN_LEVEL_CHANGED",
	"UPDATE_FACTION",
	"QUEST_LOG_UPDATE",
};

function PVPSeasonJourneyDisplayMixin:OnLoad()
	FrameUtil.RegisterFrameForEvents(self, PVPSeasonJourneyDisplayStaticEvents);
end

function PVPSeasonJourneyDisplayMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, PVPSeasonJourneyDisplayDynamicEvents);
	self:Refresh();
end

function PVPSeasonJourneyDisplayMixin:Refresh()
	local factionID = C_PvP.GetCurrentPVPSeasonJourneyFactionID();
	if not factionID then
		return;
	end

	self.RewardDisplay:RefreshNextRewards();

	local hasMaximumRenown = C_MajorFactions.HasMaximumRenown(factionID);
	local isFactionParagonForCurrentPlayer = C_Reputation.IsFactionParagonForCurrentPlayer(factionID);
	local hasRewardsLeftToEarn = not hasMaximumRenown or isFactionParagonForCurrentPlayer;
	self.ProgressBar:SetShown(hasRewardsLeftToEarn);
	if not hasRewardsLeftToEarn then
		return;
	end

	self.ProgressBar:RefreshProgress();
end

function PVPSeasonJourneyDisplayMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, PVPSeasonJourneyDisplayDynamicEvents);
end

function PVPSeasonJourneyDisplayMixin:OnEvent(event, ...)
	if event == "MAJOR_FACTION_UNLOCKED" then
		local majorFactionID = ...;
		if C_PvP.IsFactionForCurrentPVPSeasonJourney(majorFactionID) then
			self:RefreshVisibility();
		end
	elseif event == "ARENA_SEASON_WORLD_STATE" then
		local isVisible = self:IsVisible();
		self:RefreshVisibility();

		-- A new season might swap the journey faction so force a refresh if we still have this display visible
		local isStillVisibleAfterSeasonChange = isVisible and self:IsVisible();
		if isStillVisibleAfterSeasonChange then
			self:Refresh();
		end
	elseif event == "MAJOR_FACTION_RENOWN_LEVEL_CHANGED" then
		local majorFactionID = ...;
		if C_PvP.IsFactionForCurrentPVPSeasonJourney(majorFactionID) then
			self:Refresh();
		end
	elseif event == "UPDATE_FACTION" then
		self.ProgressBar:RefreshProgress();
	elseif event == "QUEST_LOG_UPDATE" then
		self.ProgressBar:RefreshProgress();

		if self.RewardDisplay:IsWaitingOnRewardData() then
			self.RewardDisplay:RefreshNextRewards();
		end
	end
end

local function ShouldShowPVPSeasonJourneyDisplay()
	if not CanShowEncounterJournal() then
		return false;
	end

	local factionID = C_PvP.GetCurrentPVPSeasonJourneyFactionID();
	if not factionID then
		return false;
	end

	-- If this faction is hidden in the Journeys UI there's nothing for our button to open, so hide the whole display.
	if C_MajorFactions.IsMajorFactionHiddenFromExpansionPage(factionID) then
		return false;
	end

	local majorFactionData = C_MajorFactions.GetMajorFactionData(factionID);
	return majorFactionData and majorFactionData.isUnlocked or false;
end

function PVPSeasonJourneyDisplayMixin:RefreshVisibility()
	self:SetShown(ShouldShowPVPSeasonJourneyDisplay());
end

PVPSeasonJourneyRewardDisplayMixin = {};

function PVPSeasonJourneyRewardDisplayMixin:OnLoad()
	self:InitializeRewardIconPool();
end

local function ResetRewardIcon(rewardIconPool, rewardIcon)
	Pool_HideAndClearAnchors(rewardIconPool, rewardIcon);
	rewardIcon:Reset();
end

function PVPSeasonJourneyRewardDisplayMixin:InitializeRewardIconPool()
	self.rewardIconPool = CreateFramePool("Button", self, "PVPSeasonJourneyRewardIconTemplate", ResetRewardIcon);
end

function PVPSeasonJourneyRewardDisplayMixin:RefreshNextRewards()
	self:ClearRewards();

	local factionID = C_PvP.GetCurrentPVPSeasonJourneyFactionID();
	if not factionID then
		return;
	end

	local hasMaximumRenown = C_MajorFactions.HasMaximumRenown(factionID);
	self.Label:SetText(hasMaximumRenown and JOURNEYS_MAX_RENOWN_LABEL or PVP_SEASON_JOURNEY_NEXT_REWARD);

	-- Once you max out the journey, its paragon reward is the next thing you can earn
	if C_Reputation.IsFactionParagonForCurrentPlayer(factionID) then
		self:RefreshParagonReward(factionID);
	elseif not hasMaximumRenown then
		self:RefreshNextRenownRewards(factionID);
	end

	-- We want to keep the reward display vertically centered in the RewardDisplayArea, so we need to resize whenever we change the reward icons
	self:Layout();
end

function PVPSeasonJourneyRewardDisplayMixin:ClearRewards()
	self.rewardIconPool:ReleaseAll();
	self.isWaitingOnRewardData = false;
end

local function GetParagonRewardInfo(factionID)
	local _currentValue, _threshold, rewardQuestID = C_Reputation.GetFactionParagonInfo(factionID);
	local hasRewardQuestData = HaveQuestData(rewardQuestID) and HaveQuestRewardData(rewardQuestID);
	if not hasRewardQuestData then
		return nil;
	end

	local _rewardName, _rewardTexture, _numItems, _quality, _isUsable, itemID = GetQuestLogRewardInfo(1, rewardQuestID);
	local hasRewardItemData = itemID and C_Item.IsItemDataCachedByID(itemID);
	if not hasRewardItemData then
		return nil;
	end

	local itemName, _itemLink, _itemQuality, _itemLevel, _itemMinLevel, _itemType, _itemSubType, _itemStackCount, _itemEquipLoc, itemIcon, _sellPrice, _classID, _subclassID, _bindType, _expansionID, _setID, _isCraftingReagent, itemDescription = C_Item.GetItemInfo(itemID);
	local paragonRewardInfo =
	{
		name = itemName,
		icon = itemIcon,
		description = itemDescription,
		isWarbandItem = C_Item.IsItemBindToAccount(itemID),
	};
	return paragonRewardInfo;
end

function PVPSeasonJourneyRewardDisplayMixin:RefreshParagonReward(factionID)
	C_Reputation.RequestFactionParagonPreloadRewardData(factionID);

	local paragonRewardInfo = GetParagonRewardInfo(factionID);
	self.isWaitingOnRewardData = not paragonRewardInfo;
	if self.isWaitingOnRewardData then
		return;
	end

	local rewardIcon = self.rewardIconPool:Acquire();
	rewardIcon:InitializeParagonReward(paragonRewardInfo);

	-- For a renown level we can have multiple rewards, but for paragon rewards there is only one
	local rewardIcons = { rewardIcon };
	self:LayoutRewardIcons(rewardIcons);
end

local function GetNextRenownRewards(factionID)
	local nextRenownLevel = C_MajorFactions.GetCurrentRenownLevel(factionID) + 1;
	local nextRewards = C_MajorFactions.GetRenownRewardsForLevel(factionID, nextRenownLevel);
	return nextRewards;
end

-- We only have room for 2 rows of reward icons, so we leave out any rewards past that
local MAX_REWARD_ICONS_TO_DISPLAY = 4;

function PVPSeasonJourneyRewardDisplayMixin:RefreshNextRenownRewards(factionID)
	local nextRewards = GetNextRenownRewards(factionID);

	local onRewardDataLoadedCallback = GenerateClosure(self.OnRewardItemLoadResult, self);

	local rewardIcons = {};
	for index, reward in ipairs(nextRewards) do
		if index > MAX_REWARD_ICONS_TO_DISPLAY then
			break;
		end

		local icon, _rewardName, _rewardDescription = RenownRewardUtil.GetRenownRewardInfo(reward, onRewardDataLoadedCallback);

		local rewardIcon = self.rewardIconPool:Acquire();
		rewardIcon:InitializeRenownReward(reward, icon);
		table.insert(rewardIcons, rewardIcon);
	end

	self:LayoutRewardIcons(rewardIcons);
end

function PVPSeasonJourneyRewardDisplayMixin:OnRewardItemLoadResult(_itemID, success)
	if not success then
		return;
	end

	self:RefreshNextRewards();
end

local REWARD_ICONS_PER_ROW = 2;
local REWARD_ICON_SPACING = 8;
local REWARD_LABEL_TO_ICONS_SPACING = 9;

function PVPSeasonJourneyRewardDisplayMixin:LayoutRewardIcons(rewardIcons)
	-- The whole grid is centered under the label, so 1 reward sits in the middle, 2 sit side by side and 4 make a 2x2 grid
	-- If the last row isn't full (Ex. 3 rewards) it starts from the left, under the first reward
	local columnCount = math.min(REWARD_ICONS_PER_ROW, #rewardIcons);
	local middleColumnIndex = (columnCount - 1) / 2;

	for index, rewardIcon in ipairs(rewardIcons) do
		local rowIndex = math.floor((index - 1) / REWARD_ICONS_PER_ROW);
		local columnIndex = (index - 1) % REWARD_ICONS_PER_ROW;

		local distanceBetweenRewardIcons = rewardIcon:GetWidth() + REWARD_ICON_SPACING;
		local offsetX = (columnIndex - middleColumnIndex) * distanceBetweenRewardIcons;
		local offsetY = -(REWARD_LABEL_TO_ICONS_SPACING + (rowIndex * distanceBetweenRewardIcons));
		rewardIcon:SetPoint("TOP", self.Label, "BOTTOM", offsetX, offsetY);
		rewardIcon:Show();
	end
end

function PVPSeasonJourneyRewardDisplayMixin:IsWaitingOnRewardData()
	return self.isWaitingOnRewardData;
end

function PVPSeasonJourneyRewardDisplayMixin:SetLabelWidth(labelWidth)
	self.Label:SetWidth(labelWidth);
end

PVPSeasonJourneyRewardIconMixin = {};

function PVPSeasonJourneyRewardIconMixin:InitializeRenownReward(reward, icon)
	self.reward = reward;
	self.Icon:SetTexture(icon);
	self:ReenterIfMouseIsOver();
end

function PVPSeasonJourneyRewardIconMixin:InitializeParagonReward(paragonRewardInfo)
	self.paragonRewardInfo = paragonRewardInfo;
	self.Icon:SetTexture(paragonRewardInfo.icon);
	self:ReenterIfMouseIsOver();
end

-- If you're still hovering over the icon after a refresh, show the tooltip and cursor for the new reward
function PVPSeasonJourneyRewardIconMixin:ReenterIfMouseIsOver()
	if self:IsMouseMotionFocus() then
		self:OnEnter();
	end
end

function PVPSeasonJourneyRewardIconMixin:Reset()
	if self:IsMouseMotionFocus() then
		self:OnLeave();
	end

	self.reward = nil;
	self.paragonRewardInfo = nil;
	self.Icon:SetTexture(nil);
end

function PVPSeasonJourneyRewardIconMixin:OnEnter()
	if not self.reward and not self.paragonRewardInfo then
		return;
	end

	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	if self.paragonRewardInfo then
		self:ShowParagonRewardTooltip();
	else
		self:ShowRenownRewardTooltip();
	end

	self:StartUpdatingDressingRoomPreviewCursor();
end

function PVPSeasonJourneyRewardIconMixin:ShowParagonRewardTooltip()
	local paragonRewardInfo = self.paragonRewardInfo;
	GameTooltip_SetTitle(GameTooltip, paragonRewardInfo.name);

	if paragonRewardInfo.isWarbandItem then
		GameTooltip_AddColoredLine(GameTooltip, RENOWN_REWARD_ACCOUNT_UNLOCK_LABEL, ACCOUNT_WIDE_FONT_COLOR);
	end

	GameTooltip_AddBlankLineToTooltip(GameTooltip);
	GameTooltip_AddNormalLine(GameTooltip, paragonRewardInfo.description);

	GameTooltip:Show();
end

function PVPSeasonJourneyRewardIconMixin:ShowRenownRewardTooltip()
	if not self.reward or (GameTooltip:GetOwner() ~= self) then
		return;
	end

	local onRewardDataLoadedCallback = GenerateClosure(self.OnRewardItemLoadResult, self);
	local _icon, rewardName, rewardDescription = RenownRewardUtil.GetRenownRewardInfo(self.reward, onRewardDataLoadedCallback);

	GameTooltip_SetTitle(GameTooltip, rewardName or RETRIEVING_ITEM_INFO);
	if rewardDescription then
		GameTooltip_AddNormalLine(GameTooltip, rewardDescription);
	end

	GameTooltip:Show();
end

function PVPSeasonJourneyRewardIconMixin:OnRewardItemLoadResult(_itemID, success)
	if not success then
		return;
	end

	self:ShowRenownRewardTooltip();
end

function PVPSeasonJourneyRewardIconMixin:StartUpdatingDressingRoomPreviewCursor()
	if not self:CanPreviewInDressingRoom() then
		return;
	end

	self:SetScript("OnUpdate", RenownRewardUtil.UpdateDressingRoomPreviewCursor);
end

function PVPSeasonJourneyRewardIconMixin:CanPreviewInDressingRoom()
	return RenownRewardUtil.CanPreviewRenownRewardInDressingRoom(self.reward);
end

function PVPSeasonJourneyRewardIconMixin:OnLeave()
	self:HideTooltip();
	self:StopUpdatingDressingRoomPreviewCursor();
end

function PVPSeasonJourneyRewardIconMixin:HideTooltip()
	GameTooltip_Hide();
end

function PVPSeasonJourneyRewardIconMixin:StopUpdatingDressingRoomPreviewCursor()
	self:SetScript("OnUpdate", nil);
	ResetCursor();
end

function PVPSeasonJourneyRewardIconMixin:OnClick()
	if not IsModifiedClick("DRESSUP") then
		return;
	end

	RenownRewardUtil.PreviewRenownRewardInDressingRoom(self.reward);
end

PVPSeasonJourneyFirstRewardMixin = CreateFromMixins(PVPSeasonJourneyRewardIconMixin);

local function GetFirstPVPSeasonJourneyReward()
	if not ShouldShowPVPSeasonJourneyDisplay() then
		return nil;
	end

	local factionID = C_PvP.GetCurrentPVPSeasonJourneyFactionID();
	local firstLevelRewards = C_MajorFactions.GetRenownRewardsForLevel(factionID, 1);

	-- A level can have multiple rewards. They come sorted by priority so the first one is the main reward
	local highestPriorityReward = firstLevelRewards[1];
	return highestPriorityReward;
end

function PVPSeasonJourneyFirstRewardMixin:RefreshFirstReward()
	local firstReward = GetFirstPVPSeasonJourneyReward();
	local hasFirstReward = firstReward ~= nil;
	self:SetShown(hasFirstReward);
	if not hasFirstReward then
		return;
	end

	local onRewardDataLoadedCallback = GenerateClosure(self.OnFirstRewardItemLoadResult, self);
	local icon, _rewardName, _rewardDescription = RenownRewardUtil.GetRenownRewardInfo(firstReward, onRewardDataLoadedCallback);
	self:InitializeRenownReward(firstReward, icon);
end

function PVPSeasonJourneyFirstRewardMixin:OnFirstRewardItemLoadResult(_itemID, success)
	if not success then
		return;
	end

	self:RefreshFirstReward();
end

PVPSeasonJourneyProgressBarMixin = {};

local function GetPVPSeasonJourneyLevelProgress(majorFactionData)
	if not majorFactionData then
		return nil;
	end

	local factionID = majorFactionData.factionID;

	-- Once you max out the journey, your rep goes toward its paragon reward instead
	if C_Reputation.IsFactionParagonForCurrentPlayer(factionID) then
		local currentValue, threshold, _rewardQuestID, hasRewardPending, tooLowLevelForParagon, _paragonStorageLevel = C_Reputation.GetFactionParagonInfo(factionID);

		-- If you have a paragon reward waiting, show a full bar to remind you to go claim it (even if you've kept earning rep since)
		local canClaimParagonReward = hasRewardPending and not tooLowLevelForParagon;
		if canClaimParagonReward then
			return threshold, threshold;
		end

		-- currentValue keeps counting up rep across every paragon reward you've earned
		-- We just care about how far you are into this next reward one (hence the mod)
		return (currentValue % threshold), threshold;
	end

	return majorFactionData.renownReputationEarned, majorFactionData.renownLevelThreshold;
end

function PVPSeasonJourneyProgressBarMixin:RefreshProgress()
	local factionID = C_PvP.GetCurrentPVPSeasonJourneyFactionID();
	self.majorFactionData = factionID and C_MajorFactions.GetMajorFactionData(factionID);

	local levelProgress, levelThreshold = GetPVPSeasonJourneyLevelProgress(self.majorFactionData);
	if not levelProgress or not levelThreshold then
		return;
	end

	self:SetMinMaxValues(0, levelThreshold);
	self:SetValue(levelProgress);

	self.Label:SetFormattedText(PVP_SEASON_JOURNEY_BAR_PROGRESS_FORMAT, levelProgress, levelThreshold);
	self.RenownLevelDisplay.Level:SetText(self.majorFactionData.renownLevel);
end

function PVPSeasonJourneyProgressBarMixin:OnEnter()
	self:ShowTooltip();
end

function PVPSeasonJourneyProgressBarMixin:ShowTooltip()
	if not self.majorFactionData then
		return;
	end

	if C_Reputation.IsFactionParagonForCurrentPlayer(self.majorFactionData.factionID) then
		self:ShowParagonRewardsTooltip();
	else
		self:ShowRenownProgressTooltip();
	end
end

function PVPSeasonJourneyProgressBarMixin:ShowParagonRewardsTooltip()
	-- The reward item might still be loading, so we keep rebuilding the whole tooltip until it shows up
	self.UpdateTooltip = self.ShowParagonRewardsTooltip;

	EmbeddedItemTooltip:SetOwner(self, "ANCHOR_RIGHT");
	ReputationUtil.AddParagonRewardsToTooltip(EmbeddedItemTooltip, self.majorFactionData.factionID);
	EmbeddedItemTooltip:Show();
end

function PVPSeasonJourneyProgressBarMixin:ShowRenownProgressTooltip()
	local tooltip = GetAppropriateTooltip();
	tooltip:SetOwner(self, "ANCHOR_RIGHT");

	local overrideColor, wrapText = nil, false;
	GameTooltip_SetTitle(tooltip, PVP_SEASON_JOURNEY_PROGRESS_TOOLTIP_TITLE_FORMAT:format(self.majorFactionData.name), overrideColor, wrapText);
	if self.Label:IsTruncated() then
		GameTooltip_AddHighlightLine(tooltip, self.Label:GetText());
	end

	tooltip:Show();
end

function PVPSeasonJourneyProgressBarMixin:OnLeave()
	self:HideTooltip();
end

function PVPSeasonJourneyProgressBarMixin:HideTooltip()
	self.UpdateTooltip = nil;

	local renownProgressTooltip = GetAppropriateTooltip();
	if renownProgressTooltip:GetOwner() == self then
		renownProgressTooltip:Hide();
	elseif EmbeddedItemTooltip:GetOwner() == self then
		EmbeddedItemTooltip:Hide();
	end
end

PVPSeasonJourneyViewJourneyButtonMixin = {};

function PVPSeasonJourneyViewJourneyButtonMixin:OnClick()
	self:TryTogglePVPSeasonJourney();
end

function PVPSeasonJourneyViewJourneyButtonMixin:TryTogglePVPSeasonJourney()
	local factionID = C_PvP.GetCurrentPVPSeasonJourneyFactionID();
	if not factionID then
		return;
	end

	ToggleEncounterJournalToJourney(factionID);
end
