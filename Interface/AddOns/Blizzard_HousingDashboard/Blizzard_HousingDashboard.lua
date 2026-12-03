HousingDashboardFrameMixin = {};

function HousingDashboardFrameMixin:OnLoad()
	self:SetPortraitAtlasRaw("housing-dashboard-homestone-icon");

	local function TabHandler(tab, button, upInside)
		if button == "LeftButton" and upInside then
			self:OnTabButtonClicked(tab);
		end
	end

	for i, frame in ipairs(self.TabButtons) do
		frame:SetCustomOnMouseUpHandler(TabHandler);
	end

	self.tabs = {};
	self.houseInfoTab = {
		tabButton = self.HouseInfoTabButton,
		contentFrame = self.HouseInfoContent,
		titleText = HOUSING_DASHBOARD_HOUSEINFO_FRAMETITLE,
		showHouseDropdown = true,
	};
	table.insert(self.tabs, self.houseInfoTab);
	self.catalogTab = {
		tabButton = self.CatalogTabButton,
		contentFrame = self.CatalogContent,
		titleText = HOUSING_DASHBOARD_CATALOG_FRAMETITLE,
		showHouseDropdown = false,
	};
	table.insert(self.tabs, self.catalogTab);
	self.collectionTab = {
		tabButton = self.CollectionTabButton,
		contentFrame = self.CollectionContent,
		titleText = HOUSING_DASHBOARD_COLLECTION_FRAMETITLE,
		showHouseDropdown = true,
	};
	table.insert(self.tabs, self.collectionTab);
	self.showcaseTab = {
		tabButton = self.ShowcaseTabButton,
		contentFrame = self.ShowcaseContent,
		titleText = HOUSING_DASHBOARD_SHOWCASE_FRAMETITLE,
		showHouseDropdown = false,
	};
	table.insert(self.tabs, self.showcaseTab);

	self.activeTab = self.houseInfoTab;
	self.baseWidth = self:GetWidth();
	self.baseHeight = self:GetHeight();

	EventRegistry:RegisterCallback("HousingDashboard.OpenToCatalogFrame", function() self:OpenToTab(self.catalogTab); end, self);
	EventRegistry:RegisterCallback("HousingDashboard.OpenToCollectionFrame", function() self:OpenToTab(self.collectionTab); end, self);
	EventRegistry:RegisterCallback("HousingDashboard.OpenToShowcaseFrame", function() self:OpenToTab(self.showcaseTab); end, self);
	EventRegistry:RegisterCallback("HouseInfoContent.TabChanged", self.OnInfoTabSelected, self);
end

function HousingDashboardFrameMixin:OnInfoTabSelected(tabInfo)
	self.HouseDropdown:SetShown(tabInfo.showHouseDropdown);
end

function HousingDashboardFrameMixin:OnShow()
	EventRegistry:TriggerEvent("HousingDashboard.Toggled");
	PlaySound(SOUNDKIT.HOUSING_DASHBOARD_OPEN);

	self:SetTab(self.activeTab);
end

function HousingDashboardFrameMixin:OnHide()
	EventRegistry:TriggerEvent("HousingDashboard.Toggled");
	PlaySound(SOUNDKIT.HOUSING_DASHBOARD_CLOSE);
end

function HousingDashboardFrameMixin:OnTabButtonClicked(tabButton)
	for _, tab in ipairs(self.tabs) do
		if tab.tabButton == tabButton then
			self:SetTab(tab);
			return;
		end
	end
end

function HousingDashboardFrameMixin:OpenToTab(tabID)
	ShowUIPanel(self);
	self:SetTab(tabID);
end

function HousingDashboardFrameMixin:SetTab(activeTab)
	self.activeTab = activeTab;
	local activeTabInfo = nil;
	for _, tab in ipairs(self.tabs) do
		local isActive = tab == activeTab;
		tab.tabButton:SetChecked(isActive);
		tab.contentFrame:SetShown(isActive);
		if isActive then
			activeTabInfo = tab;
		end
	end

	--The house info tab manages house dropdown itself through events when it's own tabs change
	if self.activeTab ~= self.houseInfoTab then
		self.HouseDropdown:SetShown(activeTabInfo and activeTabInfo.showHouseDropdown);
	end
	self:SetTitle(activeTabInfo and activeTabInfo.titleText or HOUSING_DASHBOARD_HOUSEINFO_FRAMETITLE);
end

function HousingDashboardFrameMixin:GetPanelExtraWidth()
	local frame = self.TabButtons[1];
	return frame:GetWidth();
end

function HousingDashboardFrameMixin:OpenInitiativesFrameToTaskID(taskID)
	if not self.HouseInfoContent.ContentFrame.tabsInitialized then
		self.HouseInfoContent.ContentFrame:Initialize();
	end
	self.HouseInfoContent.ContentFrame:SetTab(self.HouseInfoContent.ContentFrame.endeavorTabID)
	self.HouseInfoContent.ContentFrame.InitiativesFrame:ScrollToInitiativeTaskID(taskID);
end
