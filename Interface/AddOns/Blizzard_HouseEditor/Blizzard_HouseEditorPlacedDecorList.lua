HouseEditorPlacedDecorListButtonMixin = {};

function HouseEditorPlacedDecorListButtonMixin:SetListFrame(listFrame)
	self.listFrame = listFrame;
	self.listFrame:SetOnHideCallback(function()
		self:UpdateState(--[[forceUpdate=]]false);
	end)
end

function HouseEditorPlacedDecorListButtonMixin:GetIconForState(state)
	-- Overrides BaseHousingActionButtonMixin
	local iconName = self.iconDefault;
	local isAtlas = true;

	if state.isEnabled then
		if state.isPressed then
			iconName = self.iconPressed;
		elseif state.isActive then
			iconName = self.iconActive;
		end
	end

	return iconName, isAtlas;
end

function HouseEditorPlacedDecorListButtonMixin:IsActive()
	return self.listFrame and self.listFrame:IsShown();
end

function HouseEditorPlacedDecorListButtonMixin:CheckEnabled()
	return true;
end

function HouseEditorPlacedDecorListButtonMixin:EnterMode()
	if self.listFrame then
		self.listFrame:Show();
	end
end

function HouseEditorPlacedDecorListButtonMixin:LeaveMode()
	if self.listFrame then
		self.listFrame:Hide();
	end
end

local PlacedDecorListWhileVisibleEvents = {
	"HOUSING_DECOR_PLACE_SUCCESS",
	"HOUSING_DECOR_REMOVED",
	"HOUSING_DECOR_ROOM_CHANGED",
	"HOUSING_BASIC_MODE_SELECTED_TARGET_CHANGED",
	"HOUSING_BASIC_MODE_HOVERED_TARGET_CHANGED",
	"HOUSING_CLEANUP_MODE_TARGET_SELECTED",
	"HOUSING_CLEANUP_MODE_HOVERED_TARGET_CHANGED",
	"HOUSING_CUSTOMIZE_MODE_SELECTED_TARGET_CHANGED",
	"HOUSING_CUSTOMIZE_MODE_HOVERED_TARGET_CHANGED",
	"HOUSING_EXPERT_MODE_SELECTED_TARGET_CHANGED",
	"HOUSING_EXPERT_MODE_HOVERED_TARGET_CHANGED",
	-- Not using HOUSING_DECOR_GROUP_TOGGLED here, because we need the server to have updated all the affected decors' groupIDs
	-- Which won't have happened yet at that point
	"HOUSING_DECOR_GROUP_IDS_UPDATED",
	"HOUSING_CURRENT_ROOM_CHANGED",
};

local stateChangeEvents = {
	["HOUSING_BASIC_MODE_SELECTED_TARGET_CHANGED"] = true,
	["HOUSING_BASIC_MODE_HOVERED_TARGET_CHANGED"] = true,
	["HOUSING_CLEANUP_MODE_TARGET_SELECTED"] = true,
	["HOUSING_CLEANUP_MODE_HOVERED_TARGET_CHANGED"] = true,
	["HOUSING_CUSTOMIZE_MODE_SELECTED_TARGET_CHANGED"] = true,
	["HOUSING_CUSTOMIZE_MODE_HOVERED_TARGET_CHANGED"] = true,
	["HOUSING_EXPERT_MODE_SELECTED_TARGET_CHANGED"] = true,
	["HOUSING_EXPERT_MODE_HOVERED_TARGET_CHANGED"] = true,
};

HouseEditorPlacedDecorListMixin = {};

function HouseEditorPlacedDecorListMixin:OnLoad()
	ClickToDragMixin.OnLoad(self);

	self.CloseButton:SetScript("OnClick", function() 
		self:Hide();
	end);

	self.SearchBox:Initialize(GenerateClosure(self.OnSearchTextUpdated, self));

	self:InitializeFilter();

	local childElementIndent, elementSpacing = 20, 3;
	local view = CreateScrollBoxListTreeListView(childElementIndent, self.topPadding, self.bottomPadding, self.leftPadding, self.rightPadding, elementSpacing);

	view:SetElementFactory(function(factory, node)
		local elementData = node:GetData();
		if elementData.isGroup then
			local function GroupInitializer(frame, node)
				frame:Init(node);
			end
			factory("HouseEditorPlacedDecorGroupHeaderTemplate", GroupInitializer);
		elseif elementData.decorGUID then
			local function EntryInitializer(frame, node)
				frame:Init(node);
				self:UpdateFrameState(frame, --[[forceUpdate=]]true);
			end
			factory("HouseEditorPlacedDecorEntryTemplate", EntryInitializer);
		end
	end);
	view:SetFrameFactoryResetter(function(pool, frame, new)
		if not new then
			frame.Reset(pool, frame);
		end
	end);
	view:SetElementExtentCalculator(function(dataIndex, node)
		local elementData = node:GetData();
		if elementData.isGroup then
			return 26;
		elseif elementData.decorGUID then
			return 20;
		end
	end);

	ScrollUtil.InitScrollBoxListWithScrollBar(self.ScrollBox, self.ScrollBar, view);
end

function HouseEditorPlacedDecorListMixin:OnShow()
	PlaySound(SOUNDKIT.HOUSING_PLACED_DECOR_LIST_OPEN);
	FrameUtil.RegisterFrameForEvents(self, PlacedDecorListWhileVisibleEvents);
	self:UpdateData();
end

function HouseEditorPlacedDecorListMixin:OnHide()
	PlaySound(SOUNDKIT.HOUSING_PLACED_DECOR_LIST_CLOSE);
	FrameUtil.UnregisterFrameForEvents(self, PlacedDecorListWhileVisibleEvents);
	if self.onHideCallback then
		self.onHideCallback();
	end
end

function HouseEditorPlacedDecorListMixin:OnEvent(event, ...)
	if event == "HOUSING_DECOR_PLACE_SUCCESS" then
		local placementInfo = ...;
		if placementInfo.isNew then
			-- Entirely new decor being placed
			self:OnEntryAdded(placementInfo.decorGUID);
		end
	elseif event == "HOUSING_DECOR_REMOVED" then
		local decorGUID = ...;
		self:OnEntryRemoved(decorGUID);
	elseif event == "HOUSING_DECOR_ROOM_CHANGED" then
		local decorGUID, roomGUID = ...;
		if self.filters and self.filters.currentRoomOnly then
			-- Decor moved to a different room, may or may not be valid for the current filters
			self:OnEntryRoomChanged(decorGUID, roomGUID);
		end
	elseif event == "HOUSING_DECOR_GROUP_IDS_UPDATED" then
		self:UpdateData();
	elseif event == "HOUSING_CURRENT_ROOM_CHANGED" then
		if self.filters and self.filters.currentRoomOnly then
			self:OnFiltersUpdated();
		end
	elseif stateChangeEvents[event] then
		self:UpdateStates(--[[forceUpdate=]]false);
	end
end

function HouseEditorPlacedDecorListMixin:SetOnHideCallback(onHideCallback)
	self.onHideCallback = onHideCallback;
end

-- If we end up adding more options to this and to the filters, we should consider moving all of this
-- to a more robust C++-driven searcher similar to what we have for the Housing Catalog
local PlacedDecorSortTypes = {
	Alphabetical = 1,
	PlacementCost = 2,
};

function HouseEditorPlacedDecorListMixin:SortNodes(nodeA, nodeB)
	local elementA = nodeA:GetData();
	local elementB = nodeB:GetData();
	if elementA.filterScore and elementB.filterScore and elementA.filterScore ~= elementB.filterScore then
		return elementA.filterScore > elementB.filterScore;
	end

	-- Sort groups toward the bottom
	if elementA.isGroup ~= elementB.isGroup then
		return not elementA.isGroup;
	end

	-- Sort groups by id number
	if elementA.isGroup and elementB.isGroup then
		return elementA.groupID < elementB.groupID;
	end

	if self.filters and self.filters.sortType == PlacedDecorSortTypes.PlacementCost and elementA.placementCost ~= elementB.placementCost then
		if (not elementA.placementCost) or (not elementB.placementCost) then
			-- Sort those with placement costs above those without
			return not not elementA.placementCost;
		else
			-- Higher costs over lower
			return elementA.placementCost > elementB.placementCost;
		end
	end

	return strcmputf8i(elementA.name, elementB.name) < 0;
end

function HouseEditorPlacedDecorListMixin:UpdateData()
	local allDecorEntries = C_HousingDecor.GetAllPlacedDecor();
	self:DisplayData(allDecorEntries, --[[isFilterUpdate=]]false);
end

function HouseEditorPlacedDecorListMixin:DisplayData(allDecorEntries, isFilterUpdate)
	local isDataUpdate = self.allDecorEntries and not isFilterUpdate;

	self.allDecorEntries = allDecorEntries;

	local dataProvider = CreateTreeDataProvider();

	if self.filters and self.filters.currentRoomOnly then
		self.currentRoomGUID = C_HousingLayout.GetRoomPlayerIsIn();
	else
		self.currentRoomGUID = nil;
	end

	local groupNodesByID = {};
	for _, decorData in ipairs(self.allDecorEntries) do
		decorData.filterScore = self:GetFilterMatchScore(decorData);

		if decorData.filterScore >= 0 then
			if decorData.groupID then
				local groupNode = groupNodesByID[decorData.groupID];

				-- If node for this group hasn't been made yet, create it now
				if not groupNode then
					local groupData = {};
					groupData.isGroup = true;
					groupData.groupID = decorData.groupID;
					groupData.filterScore = 0;
					groupNode = dataProvider:Insert(groupData);
					groupNodesByID[groupData.groupID] = groupNode;

					if isFilterUpdate then
						groupNode:SetCollapsed(false);
					end
				end

				local groupData = groupNode:GetData();

				-- Always give group nodes the highest of its entries' filter scores
				if decorData.filterScore > groupData.filterScore then
					groupData.filterScore = decorData.filterScore;
				end

				groupNode:Insert(decorData);
			else
				dataProvider:Insert(decorData);
			end
		end
	end

	dataProvider:SetSortComparator(GenerateClosure(self.SortNodes, self), --[[affectChildren=]]true, --[[skipSort=]]false);

	self.ScrollBox:SetDataProvider(dataProvider, isDataUpdate and ScrollBoxConstants.RetainScrollPosition or ScrollBoxConstants.DiscardScrollPosition);

	self:UpdateStates(--[[forceUpdate=]]true);
end

function HouseEditorPlacedDecorListMixin:UpdateStates(forceUpdate)
	self.lastStateInfo = {};

	local selectedDecorInfo = C_HousingDecor.GetSelectedDecorInfo();
	local hoveredDecorInfo = C_HousingDecor.GetHoveredDecorInfo();

	self.lastStateInfo.selectedDecorGUID = selectedDecorInfo and selectedDecorInfo.decorGUID or nil;
	self.lastStateInfo.hoveredDecorGUID = hoveredDecorInfo and hoveredDecorInfo.decorGUID or nil;

	self.lastStateInfo.secondarySelectedDecor = self.lastStateInfo.selectedDecorGUID and C_HousingDecor.GetAllSelectedDecorGUIDs();
	self.lastStateInfo.secondaryHoveredDecor = self.lastStateInfo.hoveredDecorGUID and C_HousingDecor.GetAllHoveredDecorGUIDs();

	for _, frame in self.ScrollBox:EnumerateFrames() do
		self:UpdateFrameState(frame, forceUpdate);
	end
end

function HouseEditorPlacedDecorListMixin:UpdateFrameState(frame, forceUpdate)
	if frame.decorGUID then
		local state = {};
		state.isSelected = self.lastStateInfo and frame.decorGUID == self.lastStateInfo.selectedDecorGUID;
		state.isHovered = self.lastStateInfo and frame.decorGUID == self.lastStateInfo.hoveredDecorGUID;

		state.isSecondarilySelected = (not state.isSelected) and self.lastStateInfo and self.lastStateInfo.secondarySelectedDecor and tContains(self.lastStateInfo.secondarySelectedDecor, frame.decorGUID);
		state.isSecondarilyHovered = (not state.isHovered) and self.lastStateInfo and self.lastStateInfo.secondaryHoveredDecor and tContains(self.lastStateInfo.secondaryHoveredDecor, frame.decorGUID);

		frame:UpdateState(state, forceUpdate);
	end
end

function HouseEditorPlacedDecorListMixin:HasData()
	return self.allDecorEntries and self.ScrollBox:HasDataProvider();
end

function HouseEditorPlacedDecorListMixin:OnFiltersUpdated()
	if not self:HasData() then
		return;
	end

	self:DisplayData(self.allDecorEntries, --[[isFilterUpdate=]]true);
end

function HouseEditorPlacedDecorListMixin:OnSortUpdated()
	if not self:HasData() then
		return;
	end
	self.ScrollBox:GetDataProvider():Sort();
	self.ScrollBox:GetDataProvider():Invalidate();
end

function HouseEditorPlacedDecorListMixin:ClearData()
	self.ScrollBox:RemoveDataProvider();
end

function HouseEditorPlacedDecorListMixin:OnSearchTextUpdated(newSearchText)
	self.filterText = newSearchText;
	self:OnFiltersUpdated();
end

function HouseEditorPlacedDecorListMixin:OnEntryAdded(decorGUID)
	if not self:HasData() then
		return;
	end

	local decorData = C_HousingDecor.GetPlacedListInfoForDecor(decorGUID);
	if decorData then
		table.insert(self.allDecorEntries, decorData);
		self:DisplayData(self.allDecorEntries, --[[isFilterUpdate=]]false);
	end
end

function HouseEditorPlacedDecorListMixin:OnEntryRoomChanged(decorGUID, newRoomGUID)
	if not self:HasData() then
		return;
	end

	local needsUpdate = false;
	for _, decorData in ipairs(self.allDecorEntries) do
		if decorData.decorGUID == decorGUID then
			if decorData.roomGUID ~= newRoomGUID then
				decorData.roomGUID = newRoomGUID;
				needsUpdate = true;
			end
			break;
		end
	end

	if needsUpdate then
		self:DisplayData(self.allDecorEntries, --[[isFilterUpdate=]]false);
	end
end

function HouseEditorPlacedDecorListMixin:OnEntryRemoved(decorGUID)
	if not self:HasData() then
		return;
	end

	local foundIndex = nil;
	for index, decorData in ipairs(self.allDecorEntries) do
		if decorData.decorGUID == decorGUID then
			foundIndex = index;
			break;
		end
	end

	if foundIndex then
		table.remove(self.allDecorEntries, foundIndex);
		self:DisplayData(self.allDecorEntries, --[[isFilterUpdate=]]false);
	end
end

function HouseEditorPlacedDecorListMixin:ResetFiltersToDefault()
	self.filters = {
		currentRoomOnly = false,
		grouped = true,
		ungrouped = true,
		sortType = PlacedDecorSortTypes.Alphabetical,
	};

	self:OnFiltersUpdated();
end

function HouseEditorPlacedDecorListMixin:AreFiltersAtDefault()
	if not self.filters then
		return true;
	end

	return (not self.filters.currentRoomOnly)
		and (self.filters.grouped)
		and (self.filters.ungrouped)
		and (self.filters.sortType == PlacedDecorSortTypes.Alphabetical);
end

function HouseEditorPlacedDecorListMixin:InitializeFilter()
	self:ResetFiltersToDefault();
	self.FilterDropdown:SetIsDefaultCallback(function() return self:AreFiltersAtDefault(); end);
	self.FilterDropdown:SetDefaultCallback(function()
		self:ResetFiltersToDefault();
	end);

	local function IsSortTypeChecked(parameter)
		return self.filters.sortType == parameter;
	end

	local function SetSortTypeChecked(parameter)
		self.filters.sortType = parameter;
		self:OnSortUpdated();
	end

	local function getCurrentRoomOnly()
		return self.filters.currentRoomOnly;
	end
	local function toggleCurrentRoomOnly() 
		self.filters.currentRoomOnly = not self.filters.currentRoomOnly;
		self:OnFiltersUpdated();
	end

	local function setGroupFilters(state)
		self.filters.grouped = state.grouped;
		self.filters.ungrouped = state.ungrouped;
		self:OnFiltersUpdated();
	end
	local function areGroupFiltersSet(state)
		return self.filters.grouped == state.grouped and self.filters.ungrouped == state.ungrouped;
	end

	self.FilterDropdown:SetupMenu(function(dropdown, rootDescription)
		local sortBySubmenu = rootDescription:CreateButton(HOUSING_CATALOG_SORT_LABEL);
		sortBySubmenu:CreateRadio(HOUSE_EDITOR_PLACED_DECOR_SORT_ALPHA, IsSortTypeChecked, SetSortTypeChecked, PlacedDecorSortTypes.Alphabetical);
		sortBySubmenu:CreateRadio(HOUSE_EDITOR_PLACED_DECOR_SORT_COST, IsSortTypeChecked, SetSortTypeChecked, PlacedDecorSortTypes.PlacementCost);

		rootDescription:CreateDivider();

		if C_Housing.IsInsideHouse() then
			rootDescription:CreateCheckbox(HOUSE_EDITOR_PLACED_DECOR_FILTER_CURR_ROOM, getCurrentRoomOnly, toggleCurrentRoomOnly);
		end

		local groupedSubmenu = rootDescription:CreateButton(HOUSE_EDITOR_PLACED_DECOR_FILTER_GROUP_LABEL);
		groupedSubmenu:CreateRadio(HOUSE_EDITOR_PLACED_DECOR_FILTER_GROUP_ALL, areGroupFiltersSet, setGroupFilters, {grouped = true, ungrouped = true});
		groupedSubmenu:CreateRadio(HOUSE_EDITOR_PLACED_DECOR_FILTER_GROUP_GROUPED, areGroupFiltersSet, setGroupFilters, {grouped = true, ungrouped = false});
		groupedSubmenu:CreateRadio(HOUSE_EDITOR_PLACED_DECOR_FILTER_GROUP_UNGROUPED, areGroupFiltersSet, setGroupFilters, {grouped = false, ungrouped = true});
	end);
end

function HouseEditorPlacedDecorListMixin:GetFilterMatchScore(element)
	if self.filters then
		if self.filters.currentRoomOnly and self.currentRoomGUID and element.roomGUID ~= self.currentRoomGUID then
			return -1;
		end
		if element.groupID and not self.filters.grouped then
			return -1;
		end
		if (not element.groupID) and (not self.filters.ungrouped) then
			return -1;
		end
	end

	if not self.filterText or self.filterText == "" then
		return 0; -- Default, no filter text active
	elseif not element.name or element.name == "" then
		return -1; -- No name at all (shouldn't come up much if ever)
	elseif strcmputf8i(element.name, self.filterText) == 0 then
		return 2; -- Exact match
	elseif strfind(element.name:lower(), self.filterText:lower(), 1, true) then
		return 1; -- Partial match
	else
		return -1; -- No match
	end
end

HouseEditorPlacedDecorSearchMixin = {};

function HouseEditorPlacedDecorSearchMixin:OnLoad()
	SearchBoxTemplate_OnLoad(self);

	self.clearButton:SetScript("OnClick", function(btn)
		SearchBoxTemplateClearButton_OnClick(btn);
		self:UpdateTextSearch(self:GetText());
	end);
end

function HouseEditorPlacedDecorSearchMixin:Initialize(onSearchTextUpdatedCallback)
	self.onSearchTextUpdatedCallback = onSearchTextUpdatedCallback;
end

function HouseEditorPlacedDecorSearchMixin:OnTextChanged()
	SearchBoxTemplate_OnTextChanged(self);

	if self:HasFocus() then
		local currentText = self:GetText();
		currentText = strtrim(currentText);
		local numSearchChars = strlenutf8(currentText);
		if numSearchChars >= MIN_CHARACTER_SEARCH then
			self:UpdateTextSearch(currentText);
		else
			self:UpdateTextSearch("");
		end
	end
end

function HouseEditorPlacedDecorSearchMixin:UpdateTextSearch(text)
	if self.onSearchTextUpdatedCallback then
		self.onSearchTextUpdatedCallback(text);
	end
end

HouseEditorPlacedDecorGroupHeaderMixin = {};

function HouseEditorPlacedDecorGroupHeaderMixin:OnLoad()
	self.Header:SetClickHandler(function(_header, button)
		if button == "LeftButton" then
			self:ToggleCollapsed();
		end
	end);

	self.Header:SetTitleColor(false, NORMAL_FONT_COLOR);
	self.Header:SetTitleColor(true, NORMAL_FONT_COLOR);
end

function HouseEditorPlacedDecorGroupHeaderMixin:Init(node)
	self.node = node;
	self.groupData = node:GetData();
	self.groupID = self.groupData.groupID;

	self.Header:SetHeaderText(HOUSE_EDITOR_PLACED_DECOR_LIST_GROUP_HEADER:format(self.groupID));
	self:SetCollapsed(node:IsCollapsed());
end

function HouseEditorPlacedDecorGroupHeaderMixin.Reset(framePool, self)
	Pool_HideAndClearAnchors(framePool, self);
	self.node = nil;
	self.groupData = nil;
	self.groupID = nil;
end

function HouseEditorPlacedDecorGroupHeaderMixin:ToggleCollapsed()
	self:SetCollapsed(not self:IsCollapsed());
end

function HouseEditorPlacedDecorGroupHeaderMixin:SetCollapsed(collapsed)
	if self.node then
		self.node:SetCollapsed(collapsed);
	end

	self.Header:UpdateCollapsedState(collapsed);
end

function HouseEditorPlacedDecorGroupHeaderMixin:IsCollapsed()
	return self.node and self.node:IsCollapsed();
end

function HouseEditorPlacedDecorGroupHeaderMixin:GetDebugName()
	if self.groupID then
		return "Decor Group "..self.groupID;
	end
	return "Unused Group";
end

HouseEditorPlacedDecorEntryMixin = {};

function HouseEditorPlacedDecorEntryMixin:Init(node)
	self.node = node;
	self.elementData = node:GetData();
	self.decorGUID = self.elementData.decorGUID;
	self.state = {};

	self.instanceInfo = C_HousingDecor.GetDecorInstanceInfoForGUID(self.decorGUID);

	self.DecorNameText:SetText(self.elementData.name);
	self:UpdateVisuals();
end

function HouseEditorPlacedDecorEntryMixin.Reset(framePool, self)
	self.node = nil;
	self.elementData = nil;
	self.decorGUID = nil;
	self.state = {};
	self.instanceInfo = nil;
	Pool_HideAndClearAnchors(framePool, self);
end

function HouseEditorPlacedDecorEntryMixin:HasValidData()
	return self.elementData and self.decorGUID;
end

function HouseEditorPlacedDecorEntryMixin:UpdateState(stateInfo, forceUpdate)
	if (not forceUpdate) and self.state and tCompare(self.state, stateInfo) then
		return;
	end

	self.state = stateInfo;
	self:UpdateVisuals();
end

function HouseEditorPlacedDecorEntryMixin:UpdateVisuals()
	local fontColor = VERY_LIGHT_GRAY_COLOR;
	local bgAlpha = 0;
	local fontAlpha = 1;

	-- If we're both selected and hovered by the mouse, we won't come back as also being "the" hovered decor
	-- So for highlight background visiuals we need to manually double check if mouse is over the ui
	if self.state.isHovered or self:IsMouseMotionFocus() then
		bgAlpha = 0.15;
	elseif self.state.isSecondarilyHovered then
		bgAlpha = 0.05;
	end
	
	if self.state.isSelected then
		fontColor = NORMAL_FONT_COLOR;
	elseif self.state.isSecondarilySelected then
		fontColor = NORMAL_FONT_COLOR;
		fontAlpha = 0.8;
	elseif self.state.isHovered then
		fontColor = HIGHLIGHT_FONT_COLOR;
	elseif self.state.isSecondarilyHovered then
		fontColor = VERY_LIGHT_GRAY_COLOR;
	elseif self.elementData.filterScore and self.elementData.filterScore < 0 then
		fontColor = DISABLED_FONT_COLOR;
	else
		fontColor = VERY_LIGHT_GRAY_COLOR;
	end

	self.HighlightBGTex:SetAlpha(bgAlpha);
	self.DecorNameText:SetTextColor(fontColor:GetRGB());
	self.DecorNameText:SetAlpha(fontAlpha);
end

function HouseEditorPlacedDecorEntryMixin:OnClick(button)
	if not self:HasValidData() then
		return;
	end
	
	if button == "RightButton" then
		self:ShowContextMenu();
	else
		C_HousingDecor.SetPlacedDecorEntrySelected(self.decorGUID, not self.state.isSelected);
	end
end

function HouseEditorPlacedDecorEntryMixin:OnEnter()
	if not self:HasValidData() then
		return;
	end

	PlaySound(SOUNDKIT.HOUSING_HOVER_PLACED_DECOR);

	if not self.state.isSelected then
		C_HousingDecor.SetPlacedDecorEntryHovered(self.decorGUID, true);
	else
		self:UpdateVisuals();
	end
end

function HouseEditorPlacedDecorEntryMixin:OnLeave()
	if not self:HasValidData() then
		return;
	end

	if not self.state.isSelected then
		C_HousingDecor.SetPlacedDecorEntryHovered(self.decorGUID, false);
	else
		self:UpdateVisuals();
	end
end

function HouseEditorPlacedDecorEntryMixin:ShowContextMenu()
	if not self.instanceInfo then
		return;
	end

	local showDisabledTooltip = function(tooltip, elementDescription)
		GameTooltip_SetTitle(tooltip, HOUSING_DECOR_CANNOT_REMOVE);
	end

	MenuUtil.CreateContextMenu(self, function(owner, rootDescription)
		rootDescription:SetTag("MENU_HOUSING_PLACED_DECOR");

		local removeButtonDesc = rootDescription:CreateButton(HOUSING_DECOR_REMOVE_INSTRUCTION, function()
			-- One more check in case anything changed while the context menu is open
			if self.instanceInfo and self.instanceInfo.canBeRemoved then
				PlaySound(SOUNDKIT.HOUSING_DECOR_EDIT_OPTION_REMOVE_ITEM);
				C_HousingDecor.RemovePlacedDecorEntry(self.decorGUID);
			end
		end);
		removeButtonDesc:SetEnabled(self.instanceInfo.canBeRemoved);
		if not self.instanceInfo.canBeRemoved then
			removeButtonDesc:SetTooltip(showDisabledTooltip);
		end

		if self.instanceInfo.groupID then
			rootDescription:CreateButton(HOUSING_DECOR_GROUP_INSTRUCTION_UNGROUP, function()
				-- One more check in case anything changed while the context menu is open
				if self.instanceInfo and self.instanceInfo.groupID then
					C_HousingDecor.UngroupDecor(self.decorGUID);
				end
			end);
		end
	end);
end
