HousingOverviewHouseInfoMixin = {};
local HousingOverviewHouseInfoShownEvents =
{
	"HOUSE_LEVEL_FAVOR_UPDATED",
	"NEIGHBORHOOD_INITIATIVE_UPDATED",
};

function HousingOverviewHouseInfoMixin:Init(elementData)
	self.houseInfo = elementData.houseInfo;

	self.OwnerName:SetText(string.format(HOUSING_DASHBOARD_OWNERS_HOUSE, self.houseInfo.ownerName));
	self.HouseName:SetText(string.format(HOUSING_DASHBOARD_ADDRESS, self.houseInfo.plotID, self.houseInfo.neighborhoodName));
	self.TeleportToHouseButton:SetHouseInfo(self.houseInfo);

	C_Housing.GetCurrentHouseLevelFavor(self.houseInfo.houseGUID); --should respond with HOUSE_LEVEL_FAVOR_UPDATED
	
	self:UpdateFaction();
	self:UpdateInitiative();
end

function HousingOverviewHouseInfoMixin:UpdateInitiative()
	self.currentInitiative = C_NeighborhoodInitiative.GetNeighborhoodInitiativeInfoByGUID(self.houseInfo.neighborhoodGUID);
	self.isActiveInitiative = C_NeighborhoodInitiative.IsActiveNeighborhood(self.houseInfo.neighborhoodGUID);
	self.hasRewards = C_NeighborhoodInitiative.HouseHasRewards(self.houseInfo.houseGUID);
	local playerMeetsReqLevel = C_NeighborhoodInitiative.PlayerMeetsRequiredLevel();
	local playerHasInitiativeAccess = C_NeighborhoodInitiative.PlayerHasInitiativeAccess();
	if not playerMeetsReqLevel then
		local reqLevel = C_NeighborhoodInitiative.GetRequiredLevel();
		self.InitiativeInfoFrame.DisabledCover:Show();
		self.InitiativeInfoFrame.DisabledCover.DisabledText:SetText(HOUSING_ENDEAVORS_MIN_LEVEL:format(reqLevel));
	elseif not playerHasInitiativeAccess then
		self.InitiativeInfoFrame.DisabledCover:Show();
		self.InitiativeInfoFrame.DisabledCover.DisabledText:SetText(HOUSING_ENDEAVORS_DISABLED);
	else
		self.InitiativeInfoFrame.DisabledCover:Hide();
	end

	if self.currentInitiative and self.currentInitiative.initiativeID ~= 0 then
		self.NoEndeavorText:Hide();
		self.InitiativeInfoFrame:Show();

		self.InitiativeInfoFrame.InitititiveName:SetText(string.format(HOUSING_DASHBOARD_CURRENT_ENDEAVOR, self.currentInitiative.title));
		self.InitiativeInfoFrame:Show();
		local maxNumRewards = self.currentInitiative.milestones and #self.currentInitiative.milestones or 1;
		local maxProgressValue = 1;
		if self.currentInitiative.milestones and self.currentInitiative.milestones[maxNumRewards] then
			maxProgressValue = self.currentInitiative.milestones[maxNumRewards].requiredContributionAmount;
		end

		self.InitiativeInfoFrame.ProgressBar:SetMinMaxValues(0, maxProgressValue);
		self.InitiativeInfoFrame.ProgressBar:SetValue(self.currentInitiative.currentProgress);

		local barPercent = math.min(100.0, (self.currentInitiative.currentProgress / maxProgressValue) * 100.0);
		self.InitiativeInfoFrame.ProgressText:SetFormattedText(HOUSING_DASHBOARD_ENDEAVOR_PROGRESS, barPercent);

		self:UpdateActiveStateAndRewards();
	else
		self.NoEndeavorText:Show();
		self.InitiativeInfoFrame:Hide();
	end
end

function HousingOverviewHouseInfoMixin:UpdateFaction()
	local neighborhoodTextureSuffix =  C_Housing.GetNeighborhoodTextureSuffix(self.houseInfo.neighborhoodGUID);
	local backgroundAtlas = "housing-landing-house-tile-" .. neighborhoodTextureSuffix;
	local chestAtlas = "housing-landing-endeavor-chest-" .. neighborhoodTextureSuffix;
	local chestGlowAtlas = "housing-landing-endeavor-chest-" .. neighborhoodTextureSuffix .. "-glow";

	self.Background:SetAtlas(backgroundAtlas);
	self.InitiativeInfoFrame.RewardsChest.Chest:SetAtlas(chestAtlas);
	self.InitiativeInfoFrame.RewardsChest.Glow:SetAtlas(chestGlowAtlas);
end

function HousingOverviewHouseInfoMixin:UpdateActiveStateAndRewards()
	local progressAlpha = self.isActiveInitiative and 1 or 0.5;
	self.InitiativeInfoFrame.ProgressText:SetAlpha(progressAlpha);
	self.InitiativeInfoFrame.InactiveText:SetShown(not self.isActiveInitiative);
	self.InitiativeInfoFrame.ActiveFlag:SetShown(self.isActiveInitiative);
	self.InitiativeInfoFrame.ProgressBar.BarFill:SetAlpha(progressAlpha);
	self.InitiativeInfoFrame.ProgressBar.Background:SetAlpha(progressAlpha);
	self.InitiativeInfoFrame.ProgressBar.Frame:SetAlpha(progressAlpha);

	self.InitiativeInfoFrame.RewardsChest:SetShown(self.hasRewards);
	if self.hasRewards then
		self.InitiativeInfoFrame.InactiveText:Hide();
		self.InitiativeInfoFrame.ActiveFlag:Hide();
	end
end

function HousingOverviewHouseInfoMixin:OnEvent(event, ...)
	if event == "HOUSE_LEVEL_FAVOR_UPDATED" then
		local houseLevelFavor = ...;
		if houseLevelFavor and self.houseInfo and houseLevelFavor.houseGUID == self.houseInfo.houseGUID then
			self.displayHouseLevel = houseLevelFavor.houseLevel;
			self.OwnerName:SetText(string.format(HOUSING_DASHBOARD_OWNERS_HOUSE_LEVEL, self.houseInfo.ownerName, self.displayHouseLevel));
		end
	elseif event == "NEIGHBORHOOD_INITIATIVE_UPDATED" then
		self:UpdateInitiative();
	end
end

function HousingOverviewHouseInfoMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, HousingOverviewHouseInfoShownEvents);
end

function HousingOverviewHouseInfoMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, HousingOverviewHouseInfoShownEvents);
end

HousingOverviewHouseEmptyMixin = {};

function HousingOverviewHouseEmptyMixin:Init(elementData)
	self.numHouses = elementData.numHouses;
	self:UpdateLayoutState();
end

function HousingOverviewHouseEmptyMixin:OnHouseFinderButtonClicked()
	if not HouseFinderFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingHouseFinder");
	end
	ShowUIPanel(HouseFinderFrame);
	HideUIPanel(HousingDashboardFrame);

	PlaySound(SOUNDKIT.HOUSING_DASHBOARD_HOUSEFINDER_CLICK);
end

function HousingOverviewHouseEmptyMixin:OnTutorialButtonClicked()
	C_Housing.StartTutorial();

	PlaySound(SOUNDKIT.HOUSING_DASHBOARD_BUTTON_CLICK);
end

function HousingOverviewHouseEmptyMixin:UpdateLayoutState()
	local noHouseButtonText = HOUSING_HOUSEFINDER_TITLE;
	local noHouseButtonScript = self.OnHouseFinderButtonClicked;
	local noHouseButtonAnchor = {point = "TOP", parent = self.TitleText, relativePoint = "BOTTOM", xOffset = 0, yOffset = -24};
	local noHouseButtonShown = true;

	local titleText = HOUSING_DASHBOARD_NO_HOUSE_TEXT;
	local titleMaxLines = 0;
	local titleFont = "Game15Font_Shadow";
	local titleAnchor = { point = "CENTER", parent = self, relativePoint = "CENTER", xOffset = 0, yOffset = 34 };
	local titleJustifyH = "CENTER";

	local subtitleShown = false;
	local subtitleAnchor = { point = "CENTER", parent = self, relativePoint = "CENTER", xOffset = 0, yOffset = 0 };
	local subtitleText = HOUSING_DASHBOARD_START_TUTORIAL_DESCRIPTION_TEXT;

	local textMaxWidth = 400;

	if (C_Housing.HasHousingExpansionAccess() == false) then
		noHouseButtonShown = false;
		titleText = HOUSING_DASHBOARD_NO_EXPANSION_TEXT;
		titleAnchor = { point = "CENTER", parent = self, relativePoint = "CENTER", xOffset = 0, yOffset = 0 };
	-- Using quest bits here since account cvars don't scope BNet account
	elseif not HousingTutorialUtil.BoughtHouseQuestComplete() then
		noHouseButtonText = HOUSING_DASHBOARD_START_TUTORIAL_BUTTON_TEXT;
		noHouseButtonScript = self.OnTutorialButtonClicked;
		noHouseButtonAnchor = { point = "TOP", parent = self.SubtitleText, relativePoint = "BOTTOM", xOffset = 0, yOffset = -20 };
		titleText = HOUSING_DASHBOARD_START_TUTORIAL_TEXT;
		titleMaxLines = 2;
		titleFont = "GameFontHighlightHuge2";
		titleAnchor = { point = "BOTTOM", parent = self.SubtitleText, relativePoint = "TOP", xOffset = 0, yOffset = 30 };
		titleJustifyH = "CENTER";
		subtitleShown = true;
		subtitleText = HOUSING_DASHBOARD_START_TUTORIAL_DESCRIPTION_TEXT;
		textMaxWidth = 320;
	elseif self.numHouses > 0 then
		subtitleShown = false;
		titleText = HOUSING_DASHBOARD_HOUSE_AVAILABLE;
		titleAnchor = { point = "CENTER", parent = self, relativePoint = "CENTER", xOffset = 0, yOffset = 20 };
	end

	self.TitleText:ClearAllPoints();
	self.SubtitleText:ClearAllPoints();

	self.NoHouseButton:SetText(noHouseButtonText);
	self.NoHouseButton:SetScript("OnClick", function() noHouseButtonScript(self) end);
	self.NoHouseButton:ClearAllPoints();
	self.NoHouseButton:SetPoint(noHouseButtonAnchor.point, noHouseButtonAnchor.parent, noHouseButtonAnchor.relativePoint, noHouseButtonAnchor.xOffset, noHouseButtonAnchor.yOffset);
	self.NoHouseButton:SetShown(noHouseButtonShown);
	self.ButtonBackground:ClearAllPoints();
	self.ButtonBackground:SetPoint("CENTER", self.NoHouseButton, "CENTER", 0, -5);
	self.ButtonBackground:SetShown(noHouseButtonShown);

	self.TitleText:SetText(titleText);
	self.TitleText:SetMaxLines(titleMaxLines);
	self.TitleText:SetFontObject(titleFont);
	self.TitleText:SetPoint(titleAnchor.point, titleAnchor.parent, titleAnchor.relativePoint, titleAnchor.xOffset, titleAnchor.yOffset);
	self.TitleText:SetJustifyH(titleJustifyH);
	self.TitleText:SetWidth(textMaxWidth);

	self.SubtitleText:SetShown(subtitleShown);
	self.SubtitleText:SetPoint(subtitleAnchor.point, subtitleAnchor.parent, subtitleAnchor.relativePoint, subtitleAnchor.xOffset, subtitleAnchor.yOffset);
	self.SubtitleText:SetText(subtitleText);
	self.SubtitleText:SetWidth(textMaxWidth);
end

HousingOverviewHousesMixin = {};

local HousingOverviewHousesShownEvents =
{
	"PLAYER_HOUSE_LIST_UPDATED",
};

function HousingOverviewHousesMixin:OnEvent(event, ...)
	if event == "PLAYER_HOUSE_LIST_UPDATED" then
		local houseInfoList = ...;
		self:OnHouseListUpdated(houseInfoList);
	end
end

local Templates = {
	["DASHBOARD_ENTRY_HOUSE"] = { template = "HousingOverviewHouseInfoTemplate", initFunc = HousingOverviewHouseInfoMixin.Init},
	["DASHBOARD_ENTRY_EMPTY"] = { template = "HousingOverviewHouseEmptyTemplate", initFunc = HousingOverviewHouseEmptyMixin.Init},
};

function HousingOverviewHousesMixin:OnLoad()
	local view = CreateScrollBoxListLinearView(self.padding, self.padding, self.padding, self.padding, self.spacing);

	view:SetElementFactory(function(factory, elementData)
		local templateEntry = Templates[elementData.templateKey];
		if templateEntry then
			factory(templateEntry.template, templateEntry.initFunc);
		end
	end);

	ScrollUtil.InitScrollBoxListWithScrollBar(self.ScrollBox, self.ScrollBar, view);
end

function HousingOverviewHousesMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, HousingOverviewHousesShownEvents);
	C_Housing.GetPlayerOwnedHouses();
end

function HousingOverviewHousesMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, HousingOverviewHousesShownEvents);
end

function HousingOverviewHousesMixin:OnHouseListUpdated(houseList)
	local newDataProvider = CreateDataProvider();

	for houseInfoIndex, houseInfo in ipairs(houseList) do
		newDataProvider:Insert({houseInfo = houseInfo, templateKey = "DASHBOARD_ENTRY_HOUSE"});
	end
	if #houseList < 2 then
		newDataProvider:Insert({templateKey = "DASHBOARD_ENTRY_EMPTY", numHouses = #houseList});
	end
	
	self.ScrollBox:SetDataProvider(newDataProvider, ScrollBoxConstants.RetainScrollPosition);
end

HousingOverviewShowcaseMixin = {};
local HousingOverviewShowcaseShownEvents =
{
	"ON_SHOWCASE_EVENTS_RECIEVED",
	"ON_SHOWCASE_REWARDS_UPDATED",
};

StaticPopupDialogs["HOUSING_SHOWCASE_REWARDS_CLAIMED"] = {
	text = HOUSING_SHOWCASE_REWARDS_NOTIFICATION,
	button1 = OKAY,
};

function HousingOverviewShowcaseMixin:OnLoad()
	self.showcaseButtonPool = CreateFramePool("BUTTON", self.ShowcaseArea.ButtonLayout, "HousingOverviewShowcaseButtonTemplate");
	self.ClaimRewardsButton:SetScript("OnClick", GenerateClosure(self.OnClaimRewardsClicked, self));
end

function HousingOverviewShowcaseMixin:OnEvent(event, ...)
	if event == "ON_SHOWCASE_EVENTS_RECIEVED" then
		local showcaseEventIDs = ...;
		self.showcaseButtonPool:ReleaseAll();
		local defaultShowcaseSet = false;
		for layoutIndex, showcaseEventID in ipairs(showcaseEventIDs) do
			local showcaseInfo = C_HousingShowcase.GetShowcaseInfo(showcaseEventID);
			local button = self.showcaseButtonPool:Acquire();
			button.showcaseEventID = showcaseEventID;
			button.layoutIndex = layoutIndex;
			button.Description:SetText(HOUSING_SHOWCASE_THEME:format(showcaseInfo.title));
			button:SetScript("OnClick", GenerateClosure(self.OnShowcaseClicked, self, showcaseEventID));
			button:Show();

			if not defaultShowcaseSet then
				defaultShowcaseSet = true;
				HousingDashboardFrame.ShowcaseContent:SetShowcaseEventID(showcaseEventID);
			end
		end
		self.ShowcaseArea.LoadingSpinner:Hide();
		self.ShowcaseArea.ButtonLayout:Show();
		self.ShowcaseArea.ButtonLayout:MarkDirty();
	elseif event == "ON_SHOWCASE_REWARDS_UPDATED" then
		local hasRewards = ...;
		self.ClaimLoadingSpinner:Hide();
		if hasRewards then
			GlowEmitterFactory:Show(self.ClaimRewardsButton, GlowEmitterMixin.Anims.NPE_RedButton_GreenGlow);
			self.ClaimRewardsButton:Show();
			self.ClaimRewardsButton:Enable();
		else
			if self.pressedClaimRewards then
				self.pressedClaimRewards = false;
				StaticPopup_Show("HOUSING_SHOWCASE_REWARDS_CLAIMED");
			end
			GlowEmitterFactory:Hide(self.ClaimRewardsButton);
			self.ClaimRewardsButton:Hide();
		end
	end
end

function HousingOverviewShowcaseMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, HousingOverviewShowcaseShownEvents);
	self.showcaseButtonPool:ReleaseAll();
	self.ShowcaseArea.ButtonLayout:Hide();
	self.ShowcaseArea.LoadingSpinner:Show();

	C_HousingShowcase.RequestActiveShowcaseEvents();
	C_HousingShowcase.RequestCheckShowcaseRewards();
end

function HousingOverviewShowcaseMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, HousingOverviewShowcaseShownEvents);
	self.ShowcaseArea.LoadingSpinner:Hide();
	self.pressedClaimRewards = false;
	self.ClaimLoadingSpinner:Hide();
end

function HousingOverviewShowcaseMixin:OnClaimRewardsClicked()
	C_HousingShowcase.ClaimShowcaseRewards();
	self.ClaimLoadingSpinner:Show();
	self.pressedClaimRewards = true;
	self.ClaimRewardsButton:Disable();
end

function HousingOverviewShowcaseMixin:OnShowcaseClicked(showcaseEventID)
	HousingDashboardFrame.ShowcaseContent:SetShowcaseEventID(showcaseEventID);
	EventRegistry:TriggerEvent("HousingDashboard.OpenToShowcaseFrame");
end

HousingTeleportToHouseMixin = {};

local TeleportToHouseEvents = {
	"HOUSE_PLOT_ENTERED",
	"HOUSE_PLOT_EXITED",
	"SPELL_UPDATE_COOLDOWN",
};

local cooldownFormatter = CreateFromMixins(SecondsFormatterMixin);
cooldownFormatter:Init(
	60, --format with approximate under 1 minute ( < 1 minute )
	SecondsFormatter.Abbreviation.None,
	SecondsFormatterConstants.DontRoundUpLastUnit, 
	SecondsFormatterConstants.DontConvertToLower);
cooldownFormatter:SetMinInterval(SecondsFormatter.Interval.Minutes);

function HousingTeleportToHouseMixin:OnLoad()
	FrameUtil.RegisterFrameForEvents(self, TeleportToHouseEvents);
	self:UpdateState();
end

function HousingTeleportToHouseMixin:OnEvent(event, ...)
	if event == "HOUSE_PLOT_ENTERED" or event == "HOUSE_PLOT_EXITED" or event == "SPELL_UPDATE_COOLDOWN" then
		self:UpdateState();
	end
end

function HousingTeleportToHouseMixin:OnClick()
	if self.houseInfo then
		if self.teleportToPlot then
			C_Housing.TeleportHome(self.houseInfo.neighborhoodGUID, self.houseInfo.houseGUID, self.houseInfo.plotID);
		else
			C_Housing.ReturnAfterVisitingHouse();
		end
	end
	PlaySound(SOUNDKIT.HOUSING_HOUSE_UPGRADES_TELEPORT_HOME);
end

function HousingTeleportToHouseMixin:OnMouseDown()
	self.Icon:SetPoint("CENTER", 1, -1);
	self.Highlight:SetPoint("CENTER", 1, -1);
end

function HousingTeleportToHouseMixin:OnMouseUp()
	self.Icon:SetPoint("CENTER",0, 0);
	self.Highlight:SetPoint("CENTER", 0, 0);
end

function HousingTeleportToHouseMixin:SetHouseInfo(houseInfo)
	self.houseInfo = houseInfo;
	self:UpdateState();
end

function HousingTeleportToHouseMixin:UpdateCooldown()
	local cooldownInfo = C_Housing.GetVisitCooldownInfo();
	self.cooldownInfo = cooldownInfo;
	if cooldownInfo and cooldownInfo.isEnabled and self.teleportToPlot then
		self.Cooldown:SetCooldown(cooldownInfo.startTime, cooldownInfo.duration, cooldownInfo.modRate);
	else
		self.Cooldown:Clear();
	end
end

function HousingTeleportToHouseMixin:UpdateState()
	self.teleportToPlot = true;
	if C_HousingNeighborhood.CanReturnAfterVisitingHouse() then
		local currentNeighborhoodGUID = C_Housing.GetCurrentNeighborhoodGUID();
		if currentNeighborhoodGUID and self.houseInfo and currentNeighborhoodGUID == self.houseInfo.neighborhoodGUID then
			self.teleportToPlot = false;
		end
	end
	if self.teleportToPlot then
		self.Icon:SetAtlas("dashboard-panel-homestone-teleport-button");
		self.Icon:SetDesaturated(not self.houseInfo);
	else
		self.Icon:SetAtlas("dashboard-panel-homestone-teleport-out-button");
		self.Icon:SetDesaturated(false);
	end
	self:UpdateCooldown();
end

function HousingTeleportToHouseMixin:OnEnter()
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	if self.teleportToPlot then
		if self.houseInfo then
			GameTooltip_AddHighlightLine(GameTooltip, HOUSING_DASHBOARD_TELEPORT_TO_PLOT);
			if self.cooldownInfo and self.cooldownInfo.isEnabled then
				local timeLeft = self.cooldownInfo.duration - (GetTime() - self.cooldownInfo.startTime);
				if timeLeft > 0 then
					GameTooltip_AddNormalLine(GameTooltip, COOLDOWN_REMAINING.." "..cooldownFormatter:Format(timeLeft));
				end
			end
		else
			GameTooltip_AddErrorLine(GameTooltip, HOUSING_DASHBOARD_NO_HOUSE_SELECTED);
		end
	else
		GameTooltip_AddHighlightLine(GameTooltip, HOUSING_DASHBOARD_RETURN);
	end
	self.Highlight:Show();
	GameTooltip:Show();
end

function HousingTeleportToHouseMixin:OnLeave()
	self.Highlight:Hide();
	GameTooltip:Hide();
end

HousingOverviewShowcaseButtonMixin = {};

function HousingOverviewShowcaseButtonMixin:OnUpdate()
	if not self.showcaseEventID then
		return;
	end

	local secondsLeft = C_HousingShowcase.GetShowcaseEventTimeLeftSeconds(self.showcaseEventID);
	if (secondsLeft) then
		local noSeconds = false;
		local notAbbreviated = true;
		local maxCount = 1;
		local timeLeftStr = SecondsToTime(secondsLeft, noSeconds, notAbbreviated, maxCount);
		self.TimeRemainingFrame.TimeRemaining:SetText(timeLeftStr);
	end
end
