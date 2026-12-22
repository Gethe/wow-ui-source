local ENTRY_PADDING = 4;
local ENTRY_SPACING = 8;
local TAG_SEPARATOR = ", ";

local ENTRY_ATLASES_PREFIX = {
	default = "housing-showcase-list-item-default-",
	highlight = "housing-showcase-list-item-highlight-",
};

HousingShowcaseEntryMixin = {};

function HousingShowcaseEntryMixin:OnLoad()
	self.TeleportButton:SetPropagateMouseMotion(true);

	self.TeleportButton:SetScript("OnMouseDown", function()
		self.TeleportButton:SetPoint("RIGHT", -21, -1);
	end);

	self.TeleportButton:SetScript("OnMouseUp", function()
		self.TeleportButton:SetPoint("RIGHT", -22, 0);
	end);
	self.TeleportButton:SetScript("OnClick", GenerateClosure(self.OnTeleportButtonClicked, self));

	self.TeleportButton:SetScript("OnEnter", function()
		GameTooltip:SetOwner(self.TeleportButton, "ANCHOR_RIGHT");
		GameTooltip:SetText(HOUSING_SHOWCASE_VISIT_SHOWCASE);
		GameTooltip:Show();
	end);

	self.TeleportButton:SetScript("OnLeave", function()
		GameTooltip:Hide();
	end);

end

function HousingShowcaseEntryMixin:Init(elementData)
	self.elementData = elementData;

	self.Background:SetAtlas(ENTRY_ATLASES_PREFIX.default .. elementData.neighborhoodSuffix);
	self.HoverHighlight:SetAtlas(ENTRY_ATLASES_PREFIX.highlight .. elementData.neighborhoodSuffix);

	self.Name:SetText(HOUSING_SHOWCASE_ENTRY_FORMAT:format(elementData.ownerName, elementData.plotNumber, elementData.neighborhoodName));
	self.Tags:SetText(table.concat(elementData.styleTagIDs, TAG_SEPARATOR));
	self.LikesFrame.Count:SetText(BreakUpLargeNumbers(elementData.likesCount));

	self:SetHovered(false);
end

function HousingShowcaseEntryMixin:OnTeleportButtonClicked()
	C_HousingShowcase.VisitShowcaseEntry(self.elementData.showcaseEntryID);
end

function HousingShowcaseEntryMixin:OnClick(button)
	if button == "RightButton" then
		MenuUtil.CreateContextMenu(self, function(owner, rootDescription)
			rootDescription:SetTag("HOUSING_SHOWCASE_REPORT_PLAYER");
			rootDescription:CreateButton(REPORT_PLAYER, GenerateClosure(self.OnReportClicked, self));
		end);
	end
end

function HousingShowcaseEntryMixin:OnReportClicked()
	local reportInfo = ReportInfo:CreateReportInfoFromType(Enum.ReportType.HousingShowcaseEntry);
	local playerLocation = PlayerLocation:CreateFromGUID(self.elementData.ownerGUID);
	ReportFrame:InitiateReport(reportInfo, self.elementData.ownerName, playerLocation);
end

function HousingShowcaseEntryMixin:SetHovered(isHovered)
	local elementData = self.elementData;
	self.HoverHighlight:SetShown(isHovered);
	self.LikesFrame.HoverIcon:SetShown(isHovered);
	self.TeleportButton:SetShown(isHovered);

	-- A liked entry is implicitly visited, so only one flag is ever shown.
	self.HeartFlag:SetShown(not isHovered and elementData.isLiked);
	self.CheckFlag:SetShown(not isHovered and not elementData.isLiked and elementData.isVisited);
end

function HousingShowcaseEntryMixin:OnEnter()
	self:SetHovered(true);
end

function HousingShowcaseEntryMixin:OnLeave()
	self:SetHovered(false);
end

HousingShowcaseFrameMixin = {};

local ShowcaseFrameWhileShownEvents = {
	"ON_SHOWCASE_ENTRIES_RECIEVED",
	"ON_PLAYER_SHOWCASE_SUBMISSION_RECIEVED",
	"HOUSE_PLOT_ENTERED",
	"HOUSE_PLOT_EXITED",
	"HOUSE_EDITOR_AVAILABILITY_CHANGED",
	"SHOWCASE_APPEND_ENTRIES",
};

function HousingShowcaseFrameMixin:OnLoad()
	self.searchText = "";
	self.neighborhoodFilters = {};
	self.tagFilters = {};

	local listFrame = self.ShowcaseListFrame;

	local view = CreateScrollBoxListLinearView(ENTRY_PADDING, ENTRY_PADDING, ENTRY_PADDING, ENTRY_PADDING, ENTRY_SPACING);
	view:SetElementInitializer("HousingShowcaseEntryTemplate", function(button, elementData)
		button:Init(elementData);
	end);
	ScrollUtil.InitScrollBoxListWithScrollBar(listFrame.ScrollBox, listFrame.ScrollBar, view);

	listFrame.SearchBox:SetScript("OnTextChanged", function(searchBox)
		SearchBoxTemplate_OnTextChanged(searchBox);
		local inputText = searchBox:GetText();
		if inputText and inputText ~= "" then
			inputText = strtrim(inputText);
		end
		self.searchText = inputText:lower();
	end);
	listFrame.SearchBox:SetScript("OnEnterPressed", GenerateClosure(self.OnSearchButtonClicked, self));
	listFrame.SearchButton:SetScript("OnClick", GenerateClosure(self.OnSearchButtonClicked, self));
	listFrame.VisitRandomButton:SetScript("OnClick", GenerateClosure(self.OnVisitRandomButtonClicked, self));

	self:SetupFilterDropdown();

	self.OverviewFrame.SubmitButton:SetScript("OnClick", GenerateClosure(self.OnSubmitButtonClicked, self));
	self.OverviewFrame.SubmitButton:SetDisabledTooltip(HOUSING_SHOWCASE_SUBMIT_DISABLED_TOOLTIP);

	self.ShowcaseListFrame.ScrollBox:RegisterCallback(BaseScrollBoxEvents.OnScroll, self.OnListScroll, self);
	EventRegistry:RegisterCallback("HousingDashboard.Toggled", self.OnDashboardToggled, self);
end

function HousingShowcaseFrameMixin:SetupFilterDropdown()
	local neighborhoods = C_HousingShowcase.GetAllShowcaseNeighborhoods();
	local styleTags = C_HousingShowcase.GetAllShowcaseStyleTags();
	for _index, neighborhood in pairs(neighborhoods) do
		self.neighborhoodFilters[neighborhood.neighborhoodMapID] = true;
	end
	for _index, tagInfo in pairs(styleTags) do
		self.tagFilters[tagInfo.tagID] = true;
	end
	self:ResetFiltersToDefault();

	local dropdown = self.ShowcaseListFrame.FilterDropdown;
	dropdown:SetDefaultCallback(function()
		self:ResetFiltersToDefault();
	end);
	dropdown:SetIsDefaultCallback(function()
		return self:AreFiltersAtDefault();
	end);
	dropdown:SetupMenu(function(_dropdown, rootDescription)
		rootDescription:SetTag("MENU_HOUSING_SHOWCASE_FILTER");

		local function IsSortTypeSelected(sortType)
			return self.sortType == sortType;
		end

		local function SetSortType(sortType)
			self.sortType = sortType;
			return MenuResponse.Refresh;
		end

		local sortSubmenu = rootDescription:CreateButton(HOUSING_SHOWCASE_SORT_LABEL);
		sortSubmenu:CreateRadio(HOUSING_SHOWCASE_SUBMISSIONS_SORT_TOP, IsSortTypeSelected, SetSortType, Enum.HousingShowcaseFinderSortOrder.TopVotes);
		sortSubmenu:CreateRadio(HOUSING_SHOWCASE_SUBMISSIONS_SORT_NEW, IsSortTypeSelected, SetSortType, Enum.HousingShowcaseFinderSortOrder.Newest);

		local function IsNeighborhoodChecked(neighborhoodMapID)
			return self.neighborhoodFilters[neighborhoodMapID];
		end

		local function ToggleNeighborhood(neighborhoodMapID)
			self.neighborhoodFilters[neighborhoodMapID] = not IsNeighborhoodChecked(neighborhoodMapID);
			return MenuResponse.Refresh;
		end

		local neighborhoodSubmenu = rootDescription:CreateButton(HOUSING_SHOWCASE_NEIGHBORHOOD_LABEL);
		for _index, neighborhood in pairs(neighborhoods) do
			neighborhoodSubmenu:CreateCheckbox(neighborhood.neighborhoodName, IsNeighborhoodChecked, ToggleNeighborhood, neighborhood.neighborhoodMapID);
		end

		local function IsTagChecked(tagID)
			return self.tagFilters[tagID];
		end

		local function ToggleTag(tagID)
			self.tagFilters[tagID] = not IsTagChecked(tagID);
			return MenuResponse.Refresh;
		end

		local function SetAllTagsChecked(checked)
			for tagID in pairs(self.tagFilters) do
				self.tagFilters[tagID] = checked;
			end
			return MenuResponse.Refresh;
		end

		local tagsSubmenu = rootDescription:CreateButton(HOUSING_SHOWCASE_TAGS_LABEL);
		tagsSubmenu:SetGridMode(MenuConstants.VerticalGridDirection, 3);
		local checkAll = true;
		local uncheckAll = false;
		tagsSubmenu:CreateButton(CHECK_ALL, SetAllTagsChecked, checkAll);
		tagsSubmenu:CreateButton(UNCHECK_ALL, SetAllTagsChecked, uncheckAll);
		for _index, tagInfo in pairs(styleTags) do
			tagsSubmenu:CreateCheckbox(tagInfo.tagName, IsTagChecked, ToggleTag, tagInfo.tagID);
		end
	end);
end

function HousingShowcaseFrameMixin:ResetFiltersToDefault()
	self.sortType = Enum.HousingShowcaseFinderSortOrder.TopVotes;
	for neighborhoodMapID in pairs(self.neighborhoodFilters) do
		self.neighborhoodFilters[neighborhoodMapID] = true;
	end
	for tagID in pairs(self.tagFilters) do
		self.tagFilters[tagID] = true;
	end
end

function HousingShowcaseFrameMixin:AreFiltersAtDefault()
	if self.sortType ~= Enum.HousingShowcaseFinderSortOrder.TopVotes then
		return false;
	end
	for _neighborhoodMapID, checked in pairs(self.neighborhoodFilters) do
		if not checked then
			return false;
		end
	end
	for _tagID, checked in pairs(self.tagFilters) do
		if not checked then
			return false;
		end
	end
	return true;
end

function HousingShowcaseFrameMixin:OnVisitRandomButtonClicked()
	C_HousingShowcase.VisitRandomShowcaseEntry();
end

function HousingShowcaseFrameMixin:OnSubmitButtonClicked()
	if self.playerSubmission then
		HousingViewShowcaseSubmissionFrame:SetSubmission(self.playerSubmission);
		ShowUIPanel(HousingViewShowcaseSubmissionFrame);
	else
		ShowUIPanel(HousingSubmitShowcaseFrame);
	end
end

function HousingShowcaseFrameMixin:SetShowcaseEventID(showcaseEventID)
	self.showcaseEventID = showcaseEventID;
	HousingViewShowcaseSubmissionFrame:SetShowcaseEventID(showcaseEventID);
	HousingSubmitShowcaseFrame:SetShowcaseEventID(showcaseEventID);
end

function HousingShowcaseFrameMixin:OnShow()
	if not self.showcaseEventID then
		return;
	end

	FrameUtil.RegisterFrameForEvents(self, ShowcaseFrameWhileShownEvents);
	self.playerSubmission = nil;
	self:UpdateSubmitButton();
	C_HousingShowcase.RequestPlayerShowcaseSubmission(self.showcaseEventID);
	self:InitializeShowcaseFilters();
	if not self.entries then
		self:RequestShowcaseEntries();
	end

	self.showcaseInfo = C_HousingShowcase.GetShowcaseInfo(self.showcaseEventID);
	self.OverviewFrame.Title:SetText(HOUSING_SHOWCASE_ACTIVE_SHOWCASE_TITLE:format(self.showcaseInfo.title));
	self.OverviewFrame.Description:SetText(self.showcaseInfo.description);
end

function HousingShowcaseFrameMixin:OnDashboardToggled()
	if not HousingDashboardFrame:IsShown() then
		self.entries = nil;
		self:RefreshList();
	end
end

function HousingShowcaseFrameMixin:OnHide()
	C_HousingShowcase.ResetShowcaseData();
	FrameUtil.UnregisterFrameForEvents(self, ShowcaseFrameWhileShownEvents);
	self:SetLoading(false);
	self.requestedEntries = false;
end

function HousingShowcaseFrameMixin:OnUpdate()
	self:UpdateEventTime();
end

function HousingShowcaseFrameMixin:OnListScroll()
	if self.requestedEntries then
		return;
	end

	local textUsesScrollBar = self.ShowcaseListFrame.ScrollBox:HasScrollableExtent();
	if textUsesScrollBar and (self.ShowcaseListFrame.ScrollBox:GetScrollPercentage() >= .9) then
		self.requestedEntries = true;
		local currentEntries = 0;
		if self.entries then
			currentEntries = #self.entries;
		end
		C_HousingShowcase.RequestAdditionalShowcaseEntries(currentEntries);
	end
end

function HousingShowcaseFrameMixin:OnEvent(event, ...)
	if event == "ON_SHOWCASE_ENTRIES_RECIEVED" then
		local entries = ...;
		self.entries = entries;
		self.requestedEntries = false;
		self:SetLoading(false);
		self:RefreshList();
	elseif event == "ON_PLAYER_SHOWCASE_SUBMISSION_RECIEVED" then
		local entry = ...;
		self.playerSubmission = entry;
		self:UpdateSubmitButton();
	elseif event == "SHOWCASE_APPEND_ENTRIES" then
		local entries = ...;
		self.requestedEntries = false;
		if not self.entries then
			self.entries = {};
		end
		for _, entry in ipairs(entries) do
			table.insert(self.entries, entry);
		end
		local dataProvider = self.ShowcaseListFrame.ScrollBox:GetDataProvider();
		if dataProvider then
			dataProvider:InsertTable(entries);
		else
			self:RefreshList();
		end
	else
		self:UpdateSubmitButton();
	end
end

function HousingShowcaseFrameMixin:UpdateEventTime()
	if not self.showcaseEventID then
		return;
	end

	local secondsLeft = C_HousingShowcase.GetShowcaseEventTimeLeftSeconds(self.showcaseEventID);
	if (secondsLeft) then
		local noSeconds = false;
		local notAbbreviated = true;
		local maxCount = 1;
		local timeLeftStr = SecondsToTime(secondsLeft, noSeconds, notAbbreviated, maxCount);
		self.OverviewFrame.TimeRemainingFrame.TimeRemaining:SetText(HOUSING_DASHBOARD_TIME_REMAINING:format(timeLeftStr));
	end
end

function HousingShowcaseFrameMixin:UpdateSubmitButton()
	local submitButton = self.OverviewFrame.SubmitButton;
	local canSubmit = self.playerSubmission ~= nil or C_Housing.IsInsideOwnedHouseOrPlot();
	submitButton:SetText(self.playerSubmission and HOUSING_SHOWCASE_VIEW_SUBMISSION or HOUSING_SHOWCASE_SUBMIT_TO_SHOWCASE);
	submitButton:SetEnabled(canSubmit);
end

function HousingShowcaseFrameMixin:RequestShowcaseEntries()
	self.entries = nil;
	self.requestedEntries = false;
	self:SetLoading(true);
	self:RefreshList();

	C_HousingShowcase.RequestInitialShowcaseEntries(self.showcaseEventID);
end

function HousingShowcaseFrameMixin:GetCheckedFilterIDs(filters)
	local filteredIDs = {};
	for ID, checked in pairs(filters) do
		if checked then
			table.insert(filteredIDs, ID);
		end
	end
	return filteredIDs;
end

function HousingShowcaseFrameMixin:InitializeShowcaseFilters()
	local neighborhoodMapIDs = self:GetCheckedFilterIDs(self.neighborhoodFilters);
	local styleTagIDs = self:GetCheckedFilterIDs(self.tagFilters);

	local skipUpdate = true;

	C_HousingShowcase.SetShowcaseFilters(skipUpdate, self.showcaseEventID, self.sortType, neighborhoodMapIDs, styleTagIDs, self.searchText);
end

function HousingShowcaseFrameMixin:OnSearchButtonClicked()
	local neighborhoodMapIDs = self:GetCheckedFilterIDs(self.neighborhoodFilters);
	local styleTagIDs = self:GetCheckedFilterIDs(self.tagFilters);
	
	local skipUpdate = false;

	C_HousingShowcase.SetShowcaseFilters(skipUpdate, self.showcaseEventID, self.sortType, neighborhoodMapIDs, styleTagIDs, self.searchText);
end

function HousingShowcaseFrameMixin:SetLoading(isLoading)
	self.ShowcaseListFrame.LoadingSpinner:SetShown(isLoading);
end

function HousingShowcaseFrameMixin:GetShowcaseEntries()
	return self.entries or {};
end

function HousingShowcaseFrameMixin:RefreshList()
	local dataProvider = CreateDataProvider();
	for _index, entry in ipairs(self:GetShowcaseEntries()) do
		dataProvider:Insert(entry);
	end

	self.ShowcaseListFrame.ScrollBox:SetDataProvider(dataProvider, ScrollBoxConstants.RetainScrollPosition);
end

HousingViewShowcaseSubmissionFrameMixin = {};

local ViewShowcaseSubmissionWhileShownEvents = {
	"SHOWCASE_DELETE_RESPONSE",
};

function HousingViewShowcaseSubmissionFrameMixin:OnLoad()
	self.VisitButton:SetScript("OnClick", GenerateClosure(self.OnVisitButtonClicked, self));
	self.DeleteButton:SetScript("OnClick", GenerateClosure(self.OnDeleteButtonClicked, self));
	self.DeleteButton:SetScript("OnEnter", function(button)
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT");
		GameTooltip_SetTitle(GameTooltip, HOUSING_SHOWCASE_DELETE_SUBMISSION_TOOLTIP);
		GameTooltip:Show();
	end);
	self.DeleteButton:SetScript("OnLeave", function()
		GameTooltip:Hide();
	end);
	self.ClipboardButton:SetScript("OnClick", function()
		CopyToClipboard(self.VisitCodeBox.EditBox:GetText());
	end);
end

function HousingViewShowcaseSubmissionFrameMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, ViewShowcaseSubmissionWhileShownEvents);
end

function HousingViewShowcaseSubmissionFrameMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, ViewShowcaseSubmissionWhileShownEvents);
	self.LoadingCover:Hide();
	self.ErrorText:Hide();
end

function HousingViewShowcaseSubmissionFrameMixin:OnEvent(event, ...)
	if event == "SHOWCASE_DELETE_RESPONSE" then
		local response = ...;
		self:OnDeleteResponse(response);
	end
end

function HousingViewShowcaseSubmissionFrameMixin:OnDeleteResponse(response)
	self.LoadingCover:Hide();
	if response == Enum.HousingShowcaseResponse.Success then
		HideUIPanel(self);
	else
		self.ErrorText:Show();
	end
end

function HousingViewShowcaseSubmissionFrameMixin:OnDeleteButtonClicked()
	local customData = {
		text = HOUSING_SHOWCASE_DELETE_CONFIRMATION,
		acceptText = DELETE,
		cancelText = CANCEL,
		callback = GenerateClosure(self.OnDeleteConfirmed, self),
	};
	StaticPopup_ShowCustomGenericConfirmation(customData);
end

function HousingViewShowcaseSubmissionFrameMixin:OnDeleteConfirmed()
	if self.entry ~= nil then
		self.LoadingCover:Show();
		C_HousingShowcase.DeletePlayerShowcaseSubmission(self.entry.showcaseEntryID);
	end
end

function HousingViewShowcaseSubmissionFrameMixin:SetSubmission(entry)
	self.entry = entry;
	self.HouseName:SetText(HOUSING_DASHBOARD_ADDRESS:format(entry.plotNumber, entry.neighborhoodName));
	self.CharacterName:SetText(entry.ownerName);
	self.LikesCount:SetText(BreakUpLargeNumbers(entry.likesCount));
	self.VisitCodeBox.EditBox:SetText(entry.visitCode);
	self.PendingText:SetShown(entry.isPendingApproval);
end

function HousingViewShowcaseSubmissionFrameMixin:OnVisitButtonClicked()
	C_HousingShowcase.VisitShowcaseEntry(self.entry.showcaseEntryID);
end

function HousingViewShowcaseSubmissionFrameMixin:SetShowcaseEventID(showcaseEventID)
	self.showcaseEventID = showcaseEventID;
end

HousingSubmitShowcaseFrameMixin = {};

local MAX_SHOWCASE_TAGS = 3;

local SubmitShowcaseFrameWhileShownEvents = {
	"HOUSE_PLOT_ENTERED",
	"HOUSE_PLOT_EXITED",
	"HOUSE_EDITOR_AVAILABILITY_CHANGED",
	"CURRENT_HOUSE_INFO_RECIEVED",
	"SHOWCASE_SUBMIT_RESPONSE",
};

function HousingSubmitShowcaseFrameMixin:OnLoad()
	self.selectedTags = {};
	self.SubmitButton:SetScript("OnClick", GenerateClosure(self.OnSubmitButtonClicked, self));

	local dropdown = self.TagDropdown;
	dropdown:SetDefaultText(HOUSING_SHOWCASE_SELECT_TAGS);
	dropdown:SetSelectionText(function(selections)
		local selectedTags = {};
		for _index, selection in ipairs(selections) do
			table.insert(selectedTags, selection.data.tagName);
		end
		return #selectedTags > 0 and table.concat(selectedTags, TAG_SEPARATOR) or nil;
	end);
	dropdown:EnableRegenerateOnResponse();
	dropdown:SetupMenu(function(_dropdown, rootDescription)
		local title = rootDescription:CreateTitle(HOUSING_SHOWCASE_SELECT_TAGS_DESCRIPTION);
		title:SetFinalizeGridLayout(function(frame, _description, _menu, columns)
			frame:SetWidth(math.ceil(frame:GetWidth() / columns));
		end);
		rootDescription:CreateSpacer();
		rootDescription:CreateSpacer();
		rootDescription:SetGridMode(MenuConstants.HorizontalGridDirection, 3);

		local function IsTagSelected(tag)
			return self.selectedTags[tag.tagID] == true;
		end

		local function SetTagSelected(tag)
			if self.selectedTags[tag.tagID] then
				self.selectedTags[tag.tagID] = nil;
			else
				local selectedTagCount = 0;
				for _selectedTag in pairs(self.selectedTags) do
					selectedTagCount = selectedTagCount + 1;
				end

				if selectedTagCount < MAX_SHOWCASE_TAGS then
					self.selectedTags[tag.tagID] = true;
				end
			end

			return MenuResponse.Refresh;
		end

		for _tagID, tagInfo in pairs(C_HousingShowcase.GetAllShowcaseStyleTags()) do
			rootDescription:CreateCheckbox(tagInfo.tagName, IsTagSelected, SetTagSelected, tagInfo);
		end
	end);
end

function HousingSubmitShowcaseFrameMixin:OnSubmitButtonClicked()

	local selectedTagIDs = {}
	for tagID,_ in pairs(self.selectedTags) do
		table.insert(selectedTagIDs, tagID);
	end

	self.LoadingCover:Show();
	C_HousingShowcase.SubmitToShowcase(self.showcaseEventID, selectedTagIDs);
end

function HousingSubmitShowcaseFrameMixin:OnShow()
	self.selectedTags = {};
	self.TagDropdown:Update();
	FrameUtil.RegisterFrameForEvents(self, SubmitShowcaseFrameWhileShownEvents);
	self.HouseName:SetText("");
	C_Housing.RequestCurrentHouseInfo();
	self.CharacterName:SetText(UnitName("player"));
	local _, classFilename = UnitClass("player");
	local classColor = GetClassColorObj(classFilename);
	self.CharacterName:SetTextColor(classColor:GetRGB());
	self:UpdateSubmitButton();
end

function HousingSubmitShowcaseFrameMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, SubmitShowcaseFrameWhileShownEvents);
	self.LoadingCover:Hide();
	self.ErrorText:Hide();
end

function HousingSubmitShowcaseFrameMixin:OnEvent(event, ...)
	if event == "SHOWCASE_SUBMIT_RESPONSE" then
		local response = ...;
		self:OnSubmitResponse(response);
		return;
	end

	self:UpdateSubmitButton();
	if event == "CURRENT_HOUSE_INFO_RECIEVED" then
		local houseInfo = ...;
		self.HouseName:SetText(houseInfo.houseName);
	end
end

function HousingSubmitShowcaseFrameMixin:OnSubmitResponse(response)
	self.LoadingCover:Hide();
	if response == Enum.HousingShowcaseResponse.Success then
		HideUIPanel(self);
	else
		self.ErrorText:Show();
	end
end

function HousingSubmitShowcaseFrameMixin:UpdateSubmitButton()
	self.SubmitButton:SetEnabled(C_Housing.IsInsideOwnedHouseOrPlot());
end

function HousingSubmitShowcaseFrameMixin:SetShowcaseEventID(showcaseEventID)
	self.showcaseEventID = showcaseEventID;
	self.showcaseInfo = C_HousingShowcase.GetShowcaseInfo(self.showcaseEventID);
	self.ShowcaseName:SetText(self.showcaseInfo.title);
end

