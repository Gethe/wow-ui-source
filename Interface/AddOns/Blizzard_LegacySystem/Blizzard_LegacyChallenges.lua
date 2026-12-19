LegacyChallengesPageMixin = {}

function LegacyChallengesPageMixin:OnLoad()
	self:RegisterEvent("ACHIEVEMENT_EARNED");
	self:RegisterEvent("CRITERIA_UPDATE");
	self:RegisterEvent("ACHIEVEMENT_SEARCH_UPDATED");

	self:InitFilterMenu(self.CategoryList.FilterDropdown);

	self.CategoryList.SearchBox:SetScript("OnTextChanged", function(editBox)
		SearchBoxTemplate_OnTextChanged(editBox);

		SetAchievementSearchString(editBox:GetText());
	end);
end

function LegacyChallengesPageMixin:OnEvent(event, ...)
	if ( event == "ACHIEVEMENT_EARNED" ) then
		local achievementID = ...;
		self:OnAchievementComplete(achievementID);
	elseif ( event == "CRITERIA_UPDATE" ) then
		self:OnCriteriaUpdate();
	elseif ( event == "ACHIEVEMENT_SEARCH_UPDATED" ) then
		local numResults = GetNumFilteredAchievements();

		self:OnFilterUpdate();
		EventRegistry:TriggerEvent("Legacy.RefreshChallenges");

		-- Selected after the refresh, since regenerating the challenge list clears its selection.
		if self.pendingChallengeID then
			self:TrySelectChallengeResettingFilters(self.pendingChallengeID);
			self.pendingChallengeID = nil;
		end

		self:TrySelectDefaultCategory();
	end
end

function LegacyChallengesPageMixin:OnShow()
	-- The client drops the search data on every loading screen and only rebuilds it when a search is set.
	local searchText = self.CategoryList.SearchBox:GetText();
	SetAchievementSearchString(searchText);

	local categoryID = self:GetOpenCategoryID();
	self:UpdateCategoryList();
	if categoryID then
		EventRegistry:TriggerEvent("Legacy.OpenToChallengeCategory", categoryID);
	end

	self:TrySelectDefaultCategory();

	LegacyChallengeObjectives.clearOnClose = false;

	local title = C_GameRules.IsHardcoreActive() and HARDCORE_LEGACY_CHALLENGE_FRAME_TITLE or LEGACY_CHALLENGE_FRAME_TITLE;
	self:GetParent():SetTitle(title);
end

function LegacyChallengesPageMixin:OnHide()
	self.pendingChallengeID = nil;
end

function LegacyChallengesPageMixin:UpdateCategoryList()
	local dataProvider = self:GenerateDataProvider();
	self.CategoryList.ScrollBox:SetDataProvider(dataProvider, ScrollBoxConstants.DiscardScrollPosition);
end

function LegacyChallengesPageMixin:GetOpenCategoryID()
	local categoryList = self.CategoryList;
	local selectedElementData = categoryList.selectionBehavior:GetFirstSelectedElementData();
	if selectedElementData then
		return selectedElementData:GetData().categoryInfo.id;
	end

	if categoryList.selectedInfo then
		return categoryList.selectedInfo.id;
	end

	return categoryList.activeCollapsibleCategoryID;
end

function LegacyChallengesPageMixin:TrySelectDefaultCategory()
	if self.defaultCategoryHandled then
		return;
	end

	-- This is the case where we haven't fully built the achievements list yet, and will retry on ACHIEVEMENT_SEARCH_UPDATED.
	if GetNumFilteredAchievements() == 0 then
		return;
	end

	self.defaultCategoryHandled = true;

	local categoryList = self.CategoryList;
	if self.pendingChallengeID or categoryList.selectionBehavior:GetFirstSelectedElementData() then
		return;
	end

	local _className, classFile = UnitClass("player");
	local categoryID = LegacyChallengeDefaultCategories[classFile];
	if categoryID then
		EventRegistry:TriggerEvent("Legacy.OpenToChallengeCategory", categoryID);
	end
end

local function HasChallenges(categoryID)
	local numAchievements, numComplete, numIncomplete = GetCategoryNumAchievements(categoryID);
	local showComplete = LegacyChallengeFilters[ACHIEVEMENTFRAME_FILTER_COMPLETED].value;
	local showIncomplete = LegacyChallengeFilters[ACHIEVEMENTFRAME_FILTER_INCOMPLETE].value;

	if showComplete and not showIncomplete then
		return numComplete > 0;
	end

	if showIncomplete and not showComplete then
		return numIncomplete > 0;
	end

	if showComplete and showIncomplete then
		return numAchievements > 0;
	end

	return false;
end

local function AllChallengesFiltered(categoryID)
	local filteredChallenges = LegacySystem.GetFilteredChallenges();
	local startOffset, count = LegacySystem.GetChallengeIndices(categoryID);
	for index = 1 + startOffset, count + startOffset do
		local achievementId, _,_,_,_,_,_,_,_,_,_,_, wasEarnedByMe = GetAchievementInfo(categoryID, index);
		if LegacySystem.IsChallengeVisible(filteredChallenges, achievementId, wasEarnedByMe) then
			return false;
		end
	end

	return true;
end

function LegacyChallengesPageMixin:GenerateDataProvider()
	local dataProvider = CreateTreeDataProvider();
	local categories = GetCategoryList();

	-- Determine category visibility prior to tree construction
	local visibleCategoryIDs = {};

	for _, catId in ipairs(categories) do
		if HasChallenges(catId) and not AllChallengesFiltered(catId) then
			local currCatId = catId;
			while currCatId and currCatId ~= -1 and not visibleCategoryIDs[currCatId] do
				visibleCategoryIDs[currCatId] = true;
				local _, parentId = GetCategoryInfo(currCatId);
				currCatId = parentId;
			end
		end
	end

	-- Construct the tree using visibleCategoryIDs to filter out hidden categories
	local categoryIndex = {};

	local function GetOrCreateNodeRecursive(categoryID)
		if not visibleCategoryIDs[categoryID] then
			return nil;
		end

		local existingNode = categoryIndex[categoryID];
		if existingNode then
			return existingNode;
		end

		local categoryName, parentId = GetCategoryInfo(categoryID);

		local attachNode = dataProvider;
		if parentId ~= -1 then
			local parentNode = GetOrCreateNodeRecursive(parentId);
			if parentNode then
				attachNode = parentNode;
			end
		end

		local node = attachNode:Insert({
			categoryInfo = { id = categoryID, name = categoryName },
			hasAchievements = HasChallenges(categoryID),
		});

		if attachNode.GetData then
			local parentData = attachNode:GetData();
			if parentData then
				parentData.isParent = true;
			end
		end

		categoryIndex[categoryID] = node;
		return node;
	end

	for _, catId in ipairs(categories) do
		GetOrCreateNodeRecursive(catId);
	end

	local rootNode = dataProvider:GetRootNode();
	if rootNode then
		rootNode:SetCollapsed(true, true);
	end

	return dataProvider;
end

function LegacyChallengesPageMixin:OnAchievementComplete(achievementId)
	local selectedElementData = AchievementFrameAchievements_GetSelectedElementData();

	EventRegistry:TriggerEvent("Legacy.RefreshChallenges");

	if selectedElementData and selectedElementData.id == achievementId then
		EventRegistry:TriggerEvent("Legacy.SelectChallenge", achievementId);
	end
end

function LegacyChallengesPageMixin:OnCriteriaUpdate()
	local selectedElementData = AchievementFrameAchievements_GetSelectedElementData();
	if selectedElementData then
		EventRegistry:TriggerEvent("Legacy.UpdateChallenge", selectedElementData);
	end
end

function LegacyChallengesPageMixin:SetDefaultFilters()
	for _, filter in pairs(LegacyChallengeFilters) do
		filter.value = filter.default;
	end
end

function LegacyChallengesPageMixin:IsUsingDefaultFilters()
	local usingDefaults = true;
	for _, filter in pairs(LegacyChallengeFilters) do
		if filter.value ~= filter.default then
			usingDefaults = false;
			break;
		end
	end
	return usingDefaults;
end

function LegacyChallengesPageMixin:ResetFilters()
	self:SetDefaultFilters();
	self.CategoryList.FilterDropdown:ValidateResetState();
	self:OnFilterUpdate();
end

function LegacyChallengesPageMixin:SetupFilterMenu(dropdown, rootDescription)
	for key, filter in pairs(LegacyChallengeFilters) do
		local function isSelected()
			return filter.value;
		end
		local function Select()
			filter.value = not filter.value;
		end

		rootDescription:CreateCheckbox(key, isSelected, Select);
	end
end

function LegacyChallengesPageMixin:OnFilterUpdate()
	local categoryID = self:GetOpenCategoryID();

	self:UpdateCategoryList();

	if categoryID then
		EventRegistry:TriggerEvent("Legacy.OpenToChallengeCategory", categoryID);
	end
end

function LegacyChallengesPageMixin:TrySelectChallenge(achievementID)
	local categoryID = GetAchievementCategory(achievementID);
	local scrollToCategory = true;
	if not self.CategoryList:OpenToCategory(categoryID, scrollToCategory) then
		return false;
	end

	return self.DetailPane:SelectChallenge(achievementID);
end

-- Like AchievementFrame_SelectAchievement, shows all challenges when the filters hide the requested one.
function LegacyChallengesPageMixin:TrySelectChallengeResettingFilters(achievementID)
	if self:TrySelectChallenge(achievementID) then
		return true;
	end

	local awaitingSearchResults = GetNumFilteredAchievements() == 0;
	if awaitingSearchResults or self:IsUsingDefaultFilters() then
		return false;
	end

	self:ResetFilters();
	return self:TrySelectChallenge(achievementID);
end

function LegacyChallengesPageMixin:SelectChallenge(achievementID)
	self.pendingChallengeID = nil;
	if self:TrySelectChallengeResettingFilters(achievementID) then
		return;
	end

	-- Search results arrive after the page is shown, since showing the page requests them.
	local awaitingSearchResults = GetNumFilteredAchievements() == 0;

	local searchBox = self.CategoryList.SearchBox;
	local hasSearchText = searchBox:GetText() ~= "";
	if hasSearchText then
		SearchBoxTemplate_ClearText(searchBox);
	end

	-- Search results update asynchronously, so retry on ACHIEVEMENT_SEARCH_UPDATED.
	if awaitingSearchResults or hasSearchText then
		self.pendingChallengeID = achievementID;
	end
end

function LegacyChallengesPageMixin:InitFilterMenu(dropdown)
	dropdown:SetDefaultCallback(function()
		self:ResetFilters();
	end);

	dropdown:SetUpdateCallback(function()
		self:OnFilterUpdate();
	end);

	dropdown:SetIsDefaultCallback(function()
		return self:IsUsingDefaultFilters();
	end);

	dropdown:SetupMenu(function(dropdown, rootDescription)
		self:SetupFilterMenu(dropdown, rootDescription);
	end);
end

LegacyChallengePointSummaryMixin = {}

function LegacyChallengePointSummaryMixin:OnLoad()
	LegacySystem.RegisterCurrencyInfoCallback(self, self.SetCurrencyInfo);
end

function LegacyChallengePointSummaryMixin:SetCurrencyInfo(currencyInfo)
	self:RefreshText(currencyInfo);
	self.PointsBar:Update(currencyInfo);
end

function LegacyChallengePointSummaryMixin:RefreshText(currencyInfo)
	self.Shield.Points:SetText(currencyInfo.renownCurrency);
end

ChallengePointBarMixin = {};

function ChallengePointBarMixin:OnHide()
	if self.interpolator then
		self.interpolator:Cancel();
		self.interpolator = nil;
	end

	self.ratio = nil;
end

function ChallengePointBarMixin:Update(currencyInfo)
	if not currencyInfo or not currencyInfo.traitCurrencyID then
		return;
	end;

	local limitBySourcedMax = false;
	local totalAvailable = C_Traits.GetMaxAvailableTraitCurrency(currencyInfo.traitCurrencyID, limitBySourcedMax);
	self.Text:SetText(LEGACY_POINTS_CURR_MAX:format(currencyInfo.renownCurrency, totalAvailable));

	local newRatio = 0;
	if totalAvailable > 0 then
		newRatio = math.min(currencyInfo.renownCurrency / totalAvailable, 1);
	end

	local sameRatio = self.ratio == newRatio;
	if sameRatio then
		return;
	end

	if self.interpolator then
		self.interpolator:Cancel();
		self.interpolator = nil;
	end

	self.interpolator = CreateInterpolator(InterpolatorUtil.InterpolateEaseOut);
	local oldRatio = self.ratio or 0;
	self.interpolator:Interpolate(0, 1, .5, function(value)
		local u = InterpolatorUtil.InterpolateLinear(oldRatio, newRatio, value);
		self:SetValue(u);
	end, function() self.interpolator = nil; end);

	self.ratio = newRatio;
end
