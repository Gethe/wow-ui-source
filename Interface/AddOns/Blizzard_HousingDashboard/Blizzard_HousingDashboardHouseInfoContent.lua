HousingDashboardHouseInfoMixin = {}
local HouseInfoLifetimeEvents =
{
	"PLAYER_LEVEL_CHANGED",
};

function HousingDashboardHouseInfoMixin:OnLoad()
	FrameUtil.RegisterFrameForEvents(self, HouseInfoLifetimeEvents);

	self.HouseFinderButton:SetTextToFit(HOUSING_DASHBOARD_HOUSEFINDERBUTTON);
	self.HouseFinderButton:SetScript("OnClick", self.OnHouseFinderButtonClicked);

	self.VisitCodeButton:SetTextToFit(HOUSING_DASHBOARD_VISITCODE_BUTTON);
	self.VisitCodeButton:SetScript("OnClick", GenerateClosure(self.OnVisitCodeButtonClicked, self));

	EventRegistry:RegisterCallback("HouseDropdown.HouseListLoading", self.OnHouseListLoading, self);
	EventRegistry:RegisterCallback("HouseDropdown.HouseListUpdated", self.OnHouseListUpdated, self);
	EventRegistry:RegisterCallback("HouseDropdown.HouseSelected", self.OnHouseSelected, self);
	EventRegistry:RegisterCallback("HouseInfoContent.TabChanged", self.OnTabSelected, self);
end

function HousingDashboardHouseInfoMixin:OnTabSelected(tabInfo)
	self.VisitCodeButton:SetShown(tabInfo.showVisitCode);
	self.HouseFinderButton:SetShown(tabInfo.showHouseFinder);
end

function HousingDashboardHouseInfoMixin:OnEvent(event, ...)
	if event == "PLAYER_LEVEL_CHANGED" then
		if self.tabsInitialized then
			self.ContentFrame:UpdateTabs();
		end
	end
end

function HousingDashboardHouseInfoMixin:OnShow()
	if self.ContentFrame.tabsInitialized then
		self.ContentFrame:SetTab(self.ContentFrame:GetTab());
	end
end

function HousingDashboardHouseInfoMixin:OnHide()
	HideUIPanel(HousingVisitCodeFrame);
end

function HousingDashboardHouseInfoMixin:OnHouseListLoading(isLoading)
	self.LoadingSpinner:SetShown(isLoading);
end

function HousingDashboardHouseInfoMixin:OnHouseListUpdated(houseInfoList)
	self.ContentFrame.InitiativesFrame:OnHouseListUpdated(houseInfoList)
	self.ContentFrame.HouseUpgradeFrame:OnHouseListUpdated(houseInfoList);
	self.ContentFrame:OnHouseListUpdated(houseInfoList);

	self.ContentFrame:Initialize();
	self.ContentFrame:Show();
end

function HousingDashboardHouseInfoMixin:OnHouseSelected(houseInfoID)
	self.ContentFrame.InitiativesFrame:OnHouseSelected(houseInfoID);
	self.ContentFrame.HouseUpgradeFrame:OnHouseSelected(houseInfoID);
end

function HousingDashboardHouseInfoMixin:OnHouseFinderButtonClicked()
	if not HouseFinderFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingHouseFinder");
	end
	ShowUIPanel(HouseFinderFrame);
	HideUIPanel(HousingDashboardFrame);

	PlaySound(SOUNDKIT.HOUSING_DASHBOARD_HOUSEFINDER_CLICK);
end

function HousingDashboardHouseInfoMixin:OnVisitCodeButtonClicked()
	ShowUIPanel(HousingVisitCodeFrame);
	PlaySound(SOUNDKIT.HOUSING_DASHBOARD_HOUSEFINDER_CLICK);
end

HousingDashboardHouseInfoContentFrameMixin = {};

function HousingDashboardHouseInfoContentFrameMixin:Initialize()
	if not self.tabsInitialized then
		TabSystemOwnerMixin.OnLoad(self);
		self:SetTabSystem(self.TabSystem);
		self.houseOverviewTabID = self:AddNamedTab(HOUSING_DASHBOARD_DASHBOARD, self.OverviewFrame);
		self.houseUpgradeTabID = self:AddNamedTab(HOUSING_DASHBOARD_HOUSEUPGRADE, self.HouseUpgradeFrame);
		self.endeavorTabID = self:AddNamedTab(HOUSING_DASHBOARD_ENDEAVOR, self.InitiativesFrame);

		self.tabInfos = {};
		self.tabInfos[self.houseOverviewTabID] = {showHouseDropdown = false, showVisitCode = true, showHouseFinder = false};
		self.tabInfos[self.houseUpgradeTabID] = {showHouseDropdown = true, showVisitCode = false, showHouseFinder = true};
		self.tabInfos[self.endeavorTabID] = {showHouseDropdown = true, showVisitCode = false, showHouseFinder = true};

		self.tabsInitialized = true;
	end

	self:UpdateTabs();
end

function HousingDashboardHouseInfoContentFrameMixin:OnHouseListUpdated(houseInfoList)
	self.houseInfoList = houseInfoList;
end

function HousingDashboardHouseInfoContentFrameMixin:UpdateTabs()
	local overviewTabAvailable = self:IsTabAvailable(self.houseOverviewTabID);
	local houseUpgradeAvailable = self:IsTabAvailable(self.houseUpgradeTabID);
	local endeavorTabAvailable = self:IsTabAvailable(self.endeavorTabID);

	self.TabSystem:SetTabShown(self.houseOverviewTabID, overviewTabAvailable);
	self.TabSystem:SetTabShown(self.houseUpgradeTabID, houseUpgradeAvailable);
	self.TabSystem:SetTabShown(self.endeavorTabID, endeavorTabAvailable);
	self.TabSystem:SetTabEnabled(self.endeavorTabID, C_NeighborhoodInitiative.IsInitiativeEnabled(), HOUSING_ENDEAVORS_DISABLED);
	self.TabSystem:SetTabEnabled(self.houseUpgradeTabID, true);

	local playerMeetsReqLevel = C_NeighborhoodInitiative.PlayerMeetsRequiredLevel();
	local playerHasInitiativeAccess = C_NeighborhoodInitiative.PlayerHasInitiativeAccess();
	if not playerMeetsReqLevel then
		local reqLevel = C_NeighborhoodInitiative.GetRequiredLevel();
		self.TabSystem:SetTabEnabled(self.endeavorTabID, playerMeetsReqLevel, HOUSING_ENDEAVORS_MIN_LEVEL:format(reqLevel));
	elseif not playerHasInitiativeAccess then
		self.TabSystem:SetTabEnabled(self.endeavorTabID, playerHasInitiativeAccess, HOUSING_ENDEAVORS_DISABLED);
	end

	if #self.houseInfoList == 0 then
		self.TabSystem:SetTabEnabled(self.houseUpgradeTabID, false);
		self.TabSystem:SetTabEnabled(self.endeavorTabID, false);
	end

	local currentTab = self:GetTab();
	if not currentTab or not self:IsTabAvailable(currentTab) then
		self:SetToDefaultAvailableTab();
	end
end

function HousingDashboardHouseInfoContentFrameMixin:SetToDefaultAvailableTab()
	if self:IsTabAvailable(self.houseOverviewTabID) then
		self:SetTab(self.houseOverviewTabID);
	end
end

function HousingDashboardHouseInfoContentFrameMixin:SetTab(tabID)
	TabSystemOwnerMixin.SetTab(self, tabID);
	EventRegistry:TriggerEvent("HouseInfoContent.TabChanged", self.tabInfos[tabID]);
end

function HousingDashboardHouseInfoContentFrameMixin:IsTabAvailable(tabID)
	return true;
end

---------------------House Finder-------------------------------
HouseFinderButtonMixin = {};

function HouseFinderButtonMixin:OnClick()
	if not HouseFinderFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingHouseFinder");
	end
	ShowUIPanel(HouseFinderFrame);
	HideUIPanel(HousingDashboardFrame);
	
	PlaySound(SOUNDKIT.HOUSING_DASHBOARD_HOUSEFINDER_CLICK);
end

local VisitCodeFrameShownEvents =
{
	"VISIT_CODE_INFO_RECEIVED",
};

HousingVisitCodeFrameMixin = {};

function HousingVisitCodeFrameMixin:OnLoad()
	self.VisitButton:SetScript("OnClick", GenerateClosure(self.OnVisitButtonClicked, self));

	self.VisitCodeBox.EditBox:SetAutoFocus(false);
	self.VisitCodeBox.EditBox:SetScript("OnTextChanged", function(editBox, isUserChange)
		InputScrollFrame_OnTextChanged(editBox, isUserChange);
		self:CheckIsValid();
	end);
end

function HousingVisitCodeFrameMixin:OnEvent(event, ...)
	if event == "VISIT_CODE_INFO_RECEIVED" then
		self:OnVisitCodeInfoReceived(...);
	end
end

function HousingVisitCodeFrameMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, VisitCodeFrameShownEvents);
end

function HousingVisitCodeFrameMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, VisitCodeFrameShownEvents);
	self:ClearData();
end

function HousingVisitCodeFrameMixin:GetInputText()
	local inputText = self.VisitCodeBox.EditBox:GetText();
	if inputText and inputText ~= "" then
		inputText = strtrim(inputText);
	end
	return inputText;
end

function HousingVisitCodeFrameMixin:CheckIsValid()
	local notEmpty = UserEditBoxNonEmpty(self.VisitCodeBox.EditBox);
	local locallyValid = false;

	if notEmpty then
		locallyValid = C_Housing.IsVisitCodeValid(self:GetInputText());
	end

	self.VisitButton:Disable();
	self:ClearInfoDisplay();
	self.VisitCodeInvalid:SetShown(not locallyValid and notEmpty);

	if locallyValid then
		self.pendingCode = self:GetInputText();
		C_Housing.RequestVisitCodeInfo(self.pendingCode);
	else
		self.pendingCode = nil;
	end
end

function HousingVisitCodeFrameMixin:OnVisitCodeInfoReceived(ownerGUID, expireTime, showcaseType, neighborhoodName, plotID)
	if not self.pendingCode or self.pendingCode ~= self:GetInputText() then
		return;
	end

	local notExpired = (expireTime == 0) or (expireTime > GetServerTime());
	if not notExpired then
		self:ClearInfoDisplay();
		self.VisitButton:Disable();
		self.VisitCodeInvalid:Show();
		return;
	end

	local ownerName = ownerGUID and ownerGUID ~= "" and select(6, GetPlayerInfoByGUID(ownerGUID)) or nil;
	self.OwnerName:SetText(ownerName or UNKNOWN);
	self.OwnerName:Show();

	if expireTime == 0 then
		self.Expiration:Hide();
		self.ExpirationLabel:Hide();
	else
		local timeLeftStr = SecondsToTime(expireTime - GetServerTime(), false, true, 1); -- noSeconds, notAbbreviated, maxCount -> Show seconds, don't abbreviate units, only show one (largest) unit
		self.Expiration:SetText(timeLeftStr);
		self.Expiration:Show();
		self.ExpirationLabel:Show();
	end

	self.ShowcaseType:SetText(HousingShowcaseTypeStrings[showcaseType]);
	self.ShowcaseType:Show();

	self.Location:SetText(HOUSING_DASHBOARD_ADDRESS:format(plotID, neighborhoodName));
	self.Location:Show();

	self.VisitButton:Enable();
end

function HousingVisitCodeFrameMixin:OnVisitButtonClicked()
	 C_Housing.VisitVisitCode(self:GetInputText());
end

function HousingVisitCodeFrameMixin:ClearInfoDisplay()
	self.OwnerName:Hide();
	self.Expiration:Hide();
	self.ShowcaseType:Hide();
	self.Location:Hide();
end

function HousingVisitCodeFrameMixin:ClearData()
	self.VisitCodeBox.EditBox:SetText("");
	self.VisitButton:Disable();
	self.VisitCodeInvalid:Hide();
	self.pendingCode = nil;
	self:ClearInfoDisplay();
end
