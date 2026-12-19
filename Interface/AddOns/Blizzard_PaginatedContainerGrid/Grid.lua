local GridContainerData = import('.GridContainerData');
local GridLayoutStyle = import('.GridLayoutStyle');
local GridEntryData = import('.GridEntryData');
local GridEntryMixin = import('.GridEntryMixin');
local GridHeaderData = import('.GridHeaderData');
local GridHeaderVisualState = import('.GridHeaderVisualState');
local GridHeaderMixin = import('.GridHeaderMixin');
local GridParams = import('.GridParams');

local ContainerGridEvents = {
	"BAG_UPDATE",
	"BAG_CONTAINER_UPDATE",
	"PLAYERBANKSLOTS_CHANGED",
	"PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED",
	"ITEM_LOCK_CHANGED",
};

--[[
	PaginatedContainerGrid is a bag/container-specific wrapper around Blizzard_PagedContent.
	
	Its primary purpose is to render a configurable series of containers and their contents
	into a grid. It accepts any sequence of containers, in any order. It leverages the
	pagination support of Blizzard_PagedContent to optionally paginate the grid. This
	mixin listens to all relevant events to maintain an updated visual presentation of the 
	configured container Ids.

	Supports 3 layout styles:
		HeadersInline - Places container slots within the grid itself.
		HeadersBelow - Docks container slots below the grid, centered.
		HeadersPagebreak - Headers occupy a standalone row within the grid.

	See: GridParams.lua for configuration options.
]]
local PaginatedContainerGrid = {};

-- Private convenience method for quickly checking if a button is a GridHeaderMixin.
local function IsGridHeaderButton(button)
	return button and button.isHeader and button.id and button.containerId and button.containerSlotId;
end

-- Private convenience method for quickly checking if a button is a GridEntryMixin.
local function IsGridEntryButton(button)
	return button and not button.isHeader and button.containerId and button.containerSlotId;
end

function PaginatedContainerGrid:GetOrCreateGamepadBindings()
	if not self._gamepadBindings then
		self._gamepadBindings = GamepadMode.CreateBindingGroup("PaginatedContainerGridGamepadBindings");
	end

	return self._gamepadBindings;
end

--[[ 
	Initialize from the provided parameters.
	
	See: GridParams.lua
]]
function PaginatedContainerGrid:Init(overrideParams)
	local gridParams = GridParams.Create(self, overrideParams);
	self._headerInitCallback = gridParams.HeaderInitCallback;
	self._headerReleaseCallback = gridParams.HeaderReleaseCallback;
	self._entryInitCallback = gridParams.EntryInitCallback;
	self._entryReleaseCallback = gridParams.EntryReleaseCallback;
	self._gridRefreshCallback = gridParams.GridRefreshCallback;
	self._gridRebuildCallback = gridParams.GridRebuildCallback;
	self._headersBelowOffset = gridParams.HeadersBelow_Offset;
	self._canCollapseFromHeaders = gridParams.CanCollapseFromHeaders;
	self._canCollapseFromEntries = gridParams.CanCollapseFromEntries;
	self._layoutStyle = GridLayoutStyle.Invalid;
	self._isFocused = nil;
	self:SetElementTemplateData({
		["HEADER"] = {
			template = gridParams.HeaderTemplateName,
			initFunc = GenerateClosure(self.OnHeaderInit, self),
			resetFunc = GenerateClosure(self.OnHeaderRelease, self),
		},
		["ENTRY"] = {
			template = gridParams.EntryTemplateName,
			initFunc = GenerateClosure(self.OnEntryInit, self),
			resetFunc = GenerateClosure(self.OnEntryRelease, self),
		},
	});

	self._collapsedContainers = {};
	self._containerDataList = {};
	self:SetLayoutStyle(gridParams.LayoutStyle);
	self:SetContainers({});
	self._bagDividersPool = CreateTexturePool(self, "ARTWORK", 0, gridParams.BagDividerTemplateName);
end

--[[
	Sets the core data state driving the display of the grid.

	This function is the means by which consumers will set _which_ containers this
	grid frame is displaying.

	See: GridContainerData.lua
]]
function PaginatedContainerGrid:SetContainers(containerDataTables)
	self._containerDataList = {}; -- Iterable list which maintains order
	self._containerDataIndexById = {}; -- Index lookup by Id, for relevancy and navigation help.
	for i, containerDataTable in ipairs(containerDataTables) do
		-- Convert the input data (a raw table) into our data class, for input validation.
		local containerData = GridContainerData.Create(unpack(containerDataTable));
		table.insert(self._containerDataList, containerData);
		self._containerDataIndexById[containerData.id] = i;
	end
	self:UpdateGridData(false);
end

-- Populates the data that drives Blizzard_PagedContent's grid handling.
local function UpdateGridDataInternal(self, shouldRetainCurrentPage)
	local gridData = {};
	for _, containerData in ipairs(self._containerDataList) do
		local headerData = nil;
		if containerData.showHeader then
			headerData = GridHeaderData.Create("HEADER", containerData.containerId, containerData.containerSlotId,
				containerData.id, GridHeaderVisualState.Expanded, GenerateClosure(self.OnHeaderEnter, self, containerData.id),
				GenerateClosure(self.OnHeaderLeave, self, containerData.id));
		end
		local elementsData = {};
		if not self:IsContainerCollapsed(containerData.id) then
			for i = 1, C_Container.GetContainerNumSlots(containerData.id) do
				table.insert(elementsData, GridEntryData.Create("ENTRY", containerData.id, i));
			end
		end
		table.insert(gridData, {
			header = headerData,
			elements = elementsData,
		});
	end

	-- UpdateGridData is called in response to many events. A previously tracked and collapsed containerId
	-- may no longer be tracked. In this case, remove it from the known list of collapsed containers.
	for containerId in pairs(self._collapsedContainers) do
	if not self._containerDataIndexById[containerId] then
		self._collapsedContainers[containerId] = nil;
	end
end

	self:SetDataProvider(CreateDataProvider(gridData), shouldRetainCurrentPage);
end

-- Repopulate the data that drives the rendered grid, preserving selection position.
function PaginatedContainerGrid:UpdateGridData(shouldRetainCurrentPage)
	self:PreserveSelectionSlot(function()
		UpdateGridDataInternal(self, shouldRetainCurrentPage);
	end)
	if self._gridRebuildCallback then
		self._gridRebuildCallback();
	end
end

function PaginatedContainerGrid:GetContainerData(containerId)
	local containerDataListIndex = self._containerDataIndexById[containerId];
	return containerDataListIndex and self._containerDataList[containerDataListIndex];
end

function PaginatedContainerGrid:Grid_OnShow()
	FrameUtil.RegisterFrameForEvents(self, ContainerGridEvents);
	self:RegisterCallback(PagedContentFrameBaseMixin.Event.OnUpdate, self.OnPagedFramesUpdate, self);
end

function PaginatedContainerGrid:Grid_OnHide()
	self:UnregisterCallback(PagedContentFrameBaseMixin.Event.OnUpdate, self);
	FrameUtil.UnregisterFrameForEvents(self, ContainerGridEvents);
end

function PaginatedContainerGrid:IsContainerRelevant(containerId)
	return self:GetContainerData(containerId) ~= nil;
end

function PaginatedContainerGrid:Grid_OnEvent(event, ...)
	-- Fires when container contents / item data changes. Refresh only.
	if event == "BAG_UPDATE" then
		local containerId = ...;
		if self:IsContainerRelevant(containerId) then
			for entry in self:EnumerateValidEntries() do
				if entry.containerId == containerId then
					entry:Refresh();
				end
			end
		end
	-- Fires whenever equipped containers change, without specific details. Rebuild.
	elseif event == "BAG_CONTAINER_UPDATE" then
		self:UpdateGridData(true);
	-- Fires whenever a characterank slot changes. Rebuild if the bank slot is relevant.
	elseif event == "PLAYERBANKSLOTS_CHANGED" then
		local relativeBankSlot = ...;
		local containerId = Enum.BagIndex.CharacterBankTab_1 + relativeBankSlot - 1;
		if self:IsContainerRelevant(containerId) then
			self:UpdateGridData(true);
		end
	-- Fires whenever a accountbank slot changes. Rebuild if the bank slot is relevant.
	elseif event == "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED" then
		local relativeBankSlot = ...;
		local containerId = Enum.BagIndex.AccountBankTab_1 + relativeBankSlot - 1;
		if self:IsContainerRelevant(containerId) then
			self:UpdateGridData(true);
		end
	-- Fires in response to the lock status of a specific containerId / slotId. Refresh if
	-- the entry is relevant.
	elseif event == "ITEM_LOCK_CHANGED" then
		local containerId, containerSlotId = ...;
		if self:IsContainerRelevant(containerId) then
			for entry in self:EnumerateValidEntries() do
				if entry.containerId == containerId and entry.containerSlotId == containerSlotId then
					entry:Refresh();
				end
			end
		end
	end
end

-- NOTE: All of this should really be handled within Blizzard_PagedContent.
function PaginatedContainerGrid:FocusGamepad()
	SmartNavigation:RegisterCallback("HitTopEdge", self.OnNavTopEdge, self);
	SmartNavigation:RegisterCallback("HitRightEdge", self.OnNavRightEdge, self);
	SmartNavigation:RegisterCallback("HitBottomEdge", self.OnNavBottomEdge, self);
	SmartNavigation:RegisterCallback("HitLeftEdge", self.OnNavLeftEdge, self);
	GamepadMode.ActivateBindingGroup(self._gamepadBindings);
	self._isFocused = true;
end

-- NOTE: All of this should really be handled within Blizzard_PagedContent.
function PaginatedContainerGrid:UnfocusGamepad()
	SmartNavigation:UnregisterCallback("HitTopEdge", self);
	SmartNavigation:UnregisterCallback("HitRightEdge", self);
	SmartNavigation:UnregisterCallback("HitBottomEdge", self);
	SmartNavigation:UnregisterCallback("HitLeftEdge", self);
	GamepadMode.DeactivateBindingGroup(self._gamepadBindings);
	self._isFocused = false;
end

function PaginatedContainerGrid:ForEachGridFrame(func)
	for frame in self:EnumerateValidAll() do
		if frame then
			func(frame);
		end
	end
end

--[[
	Private convenience helper for determining if a button is in the provided direction.

	It's not perfect, but let's not go overboard with dot-products and such just to be
	perfect. Keep it simple to save perf, as this is often run against an entire grid
	of items.
]]
local function IsPointInDirection(x, y, targetX, targetY, direction)
	local driftThreshold = 10;
	if direction == SMART_NAV_INPUT_DIRECTION.UP then
		return targetY > y and math.abs(targetX - x) < driftThreshold;
	elseif direction == SMART_NAV_INPUT_DIRECTION.RIGHT then
		return targetX > x and math.abs(targetY - y) < driftThreshold;
	elseif direction == SMART_NAV_INPUT_DIRECTION.DOWN then
		return targetY < y and math.abs(targetX - x) < driftThreshold;
	elseif direction == SMART_NAV_INPUT_DIRECTION.LEFT then
		return targetX < x and math.abs(targetY - y) < driftThreshold;
	end
end

--[[
	Private convenience function for finding the furthest frame in a given direction.
	
	Most commonly used to return to the opposite side of a grid page when wrapping or
	changing pages.
]]
local function GetFurthestGridFrameInDirection(self, direction)
	local button = SmartNavigation:GetCurrentButton();
	local x, y = button:GetCenter();
	local furthestFrame = nil;
	local furthestDistSq = nil;
	self:ForEachGridFrame(function(frame)
		local frameX, frameY = frame:GetCenter();
		if IsPointInDirection(x, y, frameX, frameY, direction) then
			local distSq = (frameX - x)^2 + (frameY - y)^2;
			if not furthestFrame or distSq > furthestDistSq then
				furthestFrame = frame;
				furthestDistSq = distSq;
			end
		end
	end);
	return furthestFrame;
end

-- Event handler for when the user navigates away from the top of the frame.
function PaginatedContainerGrid:OnNavTopEdge()
	-- Always wrap
	local targetFrame = GetFurthestGridFrameInDirection(self, SMART_NAV_INPUT_DIRECTION.DOWN);
	if targetFrame then
		SmartNavigation:SelectButton(targetFrame);
	end
end

-- Event handler for when the user navigates away from the right of the frame.
function PaginatedContainerGrid:OnNavRightEdge()
	local shouldWrap = self.PagingControls:GetMaxPages() == 1;
	local hasNextPage = self.PagingControls:GetMaxPages() > self.PagingControls:GetCurrentPage();
	local button = SmartNavigation:GetCurrentButton();
	-- In headersBelow, we don't page over if navigating from the headers row
	local wantsNextPage = hasNextPage and (not IsGridHeaderButton(button) or self._layoutStyle ~= GridLayoutStyle.HeadersBelow);
	if shouldWrap or wantsNextPage then
		local targetFrame = GetFurthestGridFrameInDirection(self, SMART_NAV_INPUT_DIRECTION.LEFT);
		if targetFrame then
			SmartNavigation:SelectButton(targetFrame);
		end
	end

	if wantsNextPage then
		self.PagingControls:NextPage();
	end
end

-- Event handler for when the user navigates away from the bottom of the frame.
function PaginatedContainerGrid:OnNavBottomEdge()
	local targetFrame = GetFurthestGridFrameInDirection(self, SMART_NAV_INPUT_DIRECTION.UP);
	if targetFrame then
		SmartNavigation:SelectButton(targetFrame);
	end
end

-- Event handler for when the user navigates away from the left of the frame.
function PaginatedContainerGrid:OnNavLeftEdge()
	local shouldWrap = self.PagingControls:GetMaxPages() == 1;
	local hasPreviousPage = self.PagingControls:GetCurrentPage() > 1;
	local button = SmartNavigation:GetCurrentButton();
	-- In headersBelow, we don't page over if navigating from the headers row
	local wantsPreviousPage = hasPreviousPage and (not IsGridHeaderButton(button) or self._layoutStyle ~= GridLayoutStyle.HeadersBelow);
	if shouldWrap or wantsPreviousPage then
		local targetFrame = GetFurthestGridFrameInDirection(self, SMART_NAV_INPUT_DIRECTION.RIGHT);
		if targetFrame then
			SmartNavigation:SelectButton(targetFrame);
		end
	end

	if wantsPreviousPage then
		self.PagingControls:PreviousPage();
		-- In order to find the proper location after paging, this function has already selected the 
		-- furthest right in the current row before paging. However, it is possible for that current
		-- row to be an incomplete row, therefore landing the cursor in the wrong place. We must,
		-- again, force the cursor to the furthest possible position in that direction.
		local targetFrame = GetFurthestGridFrameInDirection(self, SMART_NAV_INPUT_DIRECTION.RIGHT);
		if targetFrame then
			SmartNavigation:SelectButton(targetFrame);
		end
	end
end

-- Event handler for when Blizzard_PagedContent fires a page change event.
function PaginatedContainerGrid:OnPageChanged()
	self:PreserveSelectionPositionByDistance(function()
		PagedContentFrameBaseMixin.OnPageChanged(self);
	end);
end

function PaginatedContainerGrid:IsContainerCollapsed(containerId)
	return self._collapsedContainers[containerId];
end

function PaginatedContainerGrid:CreateToggleBinding()
	local toggleContainer = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_LEFT, GenerateClosure(self.AttemptToggleContainerForCurrentButton, self), CONTEXT_ACTION_LABEL_COLLAPSE);
	toggleContainer:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	toggleContainer:AddCondition(GenerateClosure(self.IsToggleContainerActionValidForCurrentButton, self));
	toggleContainer:SetLabelFunction(function()
		local currentButton = SmartNavigation:GetCurrentButton();
		return (IsGridHeaderButton(currentButton) and self:IsContainerCollapsed(currentButton.id) and CONTEXT_ACTION_LABEL_EXPAND) or CONTEXT_ACTION_LABEL_COLLAPSE;
	end);
	return toggleContainer;
end

function PaginatedContainerGrid:CreateEquipContainerBinding()
	local equipContainer = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_LEFT, GenerateClosure(self.BeginEquipContainer, self), CONTEXT_ACTION_LABEL_EQUIP);
	equipContainer:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	equipContainer:AddCondition(GenerateClosure(self.IsEquipContainerActionValidForCurrentButton, self));
	return equipContainer;
end

function PaginatedContainerGrid:CreateJumpBackwardBinding()
	local navJumpBackward = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_SHOULDER_LEFT, GenerateClosure(self.NavContainerJumpBackward, self));
	navJumpBackward:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.NEVER);
	return navJumpBackward;
end

function PaginatedContainerGrid:CreateJumpForwardBinding()
	local navJumpForward = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_SHOULDER_RIGHT, GenerateClosure(self.NavContainerJumpForward, self));
	navJumpForward:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.NEVER);
	return navJumpForward;
end

function PaginatedContainerGrid:CreatePageJumpBinding()
	local navLeftStickLabeled = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_LEFT, nil, LOOT_NEXT_PAGE);
	navLeftStickLabeled:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	navLeftStickLabeled:AddCondition(GenerateClosure(self.IsPageJumpBindingValid, self));
	self:GetOrCreateGamepadBindings():AddAxisBinding(GAMEPAD_STICK_LEFT, GenerateClosure(self.NavHandleLeftStick, self));
	return navLeftStickLabeled;
end

function PaginatedContainerGrid:IsPageJumpBindingValid()
	-- On hover, HeadersBelow headers show you the page for that slot. The pagination is disabled
	-- while hovering the header.
	local button = SmartNavigation and SmartNavigation:GetCurrentButton();
	if self._layoutStyle == GridLayoutStyle.HeadersBelow and IsGridHeaderButton(button) then
		return false;
	end
	return true;
end

-- TODO: This should really be consolidated somewhere so any frames using stick nav share
-- singular logic / implementation.
local LSTICK_NAV_THRESHOLD = 0.4;
local LSTICK_NAV_MARGIN = 0.2;
function PaginatedContainerGrid:NavHandleLeftStick(stickX, stickY)
	if self._lastLStickNav then
		-- TODO: Clear this if held for a specific duration? (i.e. enable "hold to keep paging")
		if math.abs(stickX) < LSTICK_NAV_THRESHOLD - LSTICK_NAV_MARGIN then
			self._lastLStickNav = nil;
		end

		return; -- "Silence" LStick listening until we clear the margin.
	end

	if math.abs(stickX) > LSTICK_NAV_THRESHOLD then
		if self:IsPageJumpBindingValid() then
			if stickX > 0 then
				self.PagingControls:NextPage();
			else
				self.PagingControls:PreviousPage();
			end
		end
		self._lastLStickNav = stickX;
	end
end

function PaginatedContainerGrid:ToggleContainer(containerId)
	if not self._collapsedContainers[containerId] then
		self._collapsedContainers[containerId] = true;
	else
		self._collapsedContainers[containerId] = nil;
	end

	self:UpdateGridData(true);
end

--[[
	Bag Equip flyouts
]]
local function IsEquipContainerActionValidForButton(button)
	local isEmptySlotHeader = button and IsGridHeaderButton(button) and not button:GetItem();
	if not isEmptySlotHeader then
		return false;
	end

	local containerCandidates = button:GetContainerCandidates();
	return next(containerCandidates) ~= nil;
end

function PaginatedContainerGrid:IsEquipContainerActionValidForCurrentButton()
	local button = SmartNavigation and SmartNavigation:GetCurrentButton();
	return IsEquipContainerActionValidForButton(button);
end

function PaginatedContainerGrid:BeginEquipContainer()
	local button = SmartNavigation and SmartNavigation:GetCurrentButton();
	if not IsEquipContainerActionValidForButton(button) then
		return;
	end
	button:ShowEquipFlyout();
end

function PaginatedContainerGrid:IsToggleContainerActionValid(button)
	if IsGridHeaderButton(button) and button:GetItem() then
		return self._canCollapseFromHeaders;
	end

	if IsGridEntryButton(button) and button:GetItem() then
		return self._canCollapseFromEntries;
	end

	return false;
end

function PaginatedContainerGrid:IsToggleContainerActionValidForCurrentButton()
	local selectedButton = SmartNavigation and SmartNavigation:GetCurrentButton();
	return self:IsToggleContainerActionValid(selectedButton);
end

function PaginatedContainerGrid:AttemptToggleContainerForCurrentButton()
	local button = SmartNavigation and SmartNavigation:GetCurrentButton();
	if not self:IsToggleContainerActionValid(button) then
		return;
	end

	if IsGridHeaderButton(button) then
		return self:ToggleContainer(button.id);
	end

	if IsGridEntryButton(button) then
		return self:ToggleContainer(button.containerId);
	end
end

--[[
	Navigate to the start of the next section in the provided direction. Based on layout style and
	configuration, that can be either a header or the first entry in a container.
]]
local function NavContainerJumpToSectionStart(self, containerDirectionStep)
	local button = SmartNavigation and SmartNavigation:GetCurrentButton();
	local currentContainerId = (IsGridHeaderButton(button) and button.id) or (IsGridEntryButton(button) and button.containerId);

	-- If there is no selected grid element, then jump to the first section start on the page
	if not currentContainerId or not self._containerDataIndexById[currentContainerId] then
		local targetFrame = self:GetElementFrameByPredicate(function(elementData)
			return elementData.isHeader or elementData.containerSlotId == 1;
		end);
		-- It's possible to have a page full of elements that are not headers
		-- or the start of sections (final page, container slots only). In this case, just
		-- return the first frame entry.
		if not targetFrame then
			targetFrame = self:GetElementFrameByPredicate(function(_) return true; end);
		end
		if targetFrame then
			SmartNavigation:SelectButton(targetFrame);
		end
		return;
	end

	local currentContainerDataIndex = self._containerDataIndexById[currentContainerId];
	local currentContainerData = self._containerDataList[currentContainerDataIndex]

	-- When moving backward, if the current selection is within a container, and not at the start,
	-- then instead of jumping to the previous container, jump to the start of this container.
	if containerDirectionStep < 0 then
		local isWithinContainer = (currentContainerData.showHeader and not button.isHeader) or
			(not currentContainerData.showHeader and button.containerSlotId ~= 1);
		if isWithinContainer then
			containerDirectionStep = 0;
		end
	end

	local targetContainerDataIndex = currentContainerDataIndex + containerDirectionStep;

	-- If attempting to step is out of bounds, no-op.
	if targetContainerDataIndex < 1 or targetContainerDataIndex > #self._containerDataList then
		return;
	end

	local targetContainerData = self._containerDataList[targetContainerDataIndex];

	local targetFrame = self:GoToElementByPredicate(function(elementData)
		local isTargetHeader = elementData.isHeader and elementData.id == targetContainerData.id;
		local isFirstEntryInTargetContainer = not elementData.isHeader and elementData.containerSlotId == 1 and
			elementData.containerId == targetContainerData.id;
		return isTargetHeader or isFirstEntryInTargetContainer;
	end);
	if targetFrame then
		SmartNavigation:SelectButton(targetFrame);
	end
end

--[[
	Given PagedContent, find the previous container start. Based on layout style and
	configuration, that can be either a header or the first entry in a container.
]]
function PaginatedContainerGrid:NavContainerJumpBackward()
	NavContainerJumpToSectionStart(self, -1);
end

--[[
	Given PagedContent, find the next container start. Based on layout style and
	configuration, that can be either a header or the first entry in a container.
]]
function PaginatedContainerGrid:NavContainerJumpForward()
	NavContainerJumpToSectionStart(self, 1);
end

-- Private convenience helper. See: PreserveSelectionPositionByDistance
local function ClearSelectionPosition(self)
	local button = SmartNavigation:GetCurrentButton();
	if not IsGridHeaderButton(button) and not IsGridEntryButton(button) then
		return nil, nil;
	end
	local targetX, targetY = button:GetCenter();
	SmartNavigation:SelectButton(nil);
	return targetX, targetY;
end

-- Private convenience helper. See: PreserveSelectionPositionByDistance
local function FindClosestEntryToPositionByDistance(self, x, y)
	local newTarget, minDistSq;
	for potentialTarget in self:EnumerateValidAll() do
		local targetX, targetY = potentialTarget:GetCenter();
		local distSq = (targetX - x)^2 + (targetY - y)^2;
		if not minDistSq or distSq < minDistSq then
			minDistSq = distSq;
			newTarget = potentialTarget;
		end
	end

	return newTarget;
end

-- Private convenience helper. See: PreserveSelectionPositionByDistance
local function RestoreSelectionPositionByDistance(self, targetX, targetY)
	SmartNavigation:SelectButton(FindClosestEntryToPositionByDistance(self, targetX, targetY));
end

--[[
	Wrapper for calling a provided function that may move the selected button.

	Note: Only preserves selection while this frame is focused.
	
	Selection position will be retained by proximity to the prior selection.
	A common example is when changing pages.
]]
function PaginatedContainerGrid:PreserveSelectionPositionByDistance(callable)
	-- If the grid itself is not focused, do not mess with selection position.
	if not self._isFocused then
		callable();
		return;
	end

	local targetX, targetY = ClearSelectionPosition(self);
	callable();
	if targetX ~= nil and targetY ~= nil then
		RestoreSelectionPositionByDistance(self, targetX, targetY);
	end
end

local function FindEntryForSlot(self, containerId, containerSlotId)
	local targetFrame = nil;

	targetFrame = targetFrame or self:GoToElementByPredicate(function(elementData)
		if containerSlotId == 0 then
			return elementData.isHeader and elementData.id == containerId;
		end

		return elementData.containerId == containerId and elementData.containerSlotId == containerSlotId;
	end);

	return targetFrame;
end

-- Private convenience helper. See: PreserveSelectionSlot
local function ClearSelectionSlot(self)
	local button = SmartNavigation:GetCurrentButton();
	if IsGridHeaderButton(button) then
		local buttonX, buttonY = ClearSelectionPosition(self);
		return button.id, 0, buttonX, buttonY;
	elseif IsGridEntryButton(button) then
		local buttonX, buttonY = ClearSelectionPosition(self);
		return button.containerId, button.containerSlotId, buttonX, buttonY;
	end

	return nil, nil, nil, nil;
end

-- Private convenience helper. See: PreserveSelectionSlot
local function RestoreSelectionSlot(self, containerId, containerSlotId, fallbackX, fallbackY)
	SmartNavigation:SelectButton(FindEntryForSlot(self, containerId, containerSlotId) or
		FindClosestEntryToPositionByDistance(self, fallbackX, fallbackY));
end

--[[
	Wrapper for calling a provided function that may move the selected button.
	
	Note: Only preserves selection while this frame is focused.
	
	Selection will attempt to retain the specific containerId and containerSlotId,
	and will fall back to the prior selection position. A Common example is when
	an outside factor changes the page state via event, but selection element should 
	be retained.
]]
function PaginatedContainerGrid:PreserveSelectionSlot(callable)
	-- If the grid itself is not focused, do not mess with selection position.
	if not self._isFocused then
		callable();
		return;
	end

	local containerId, containerSlotId, fallbackX, fallbackY = ClearSelectionSlot(self);
	callable();
	if containerId ~= nil and containerSlotId ~= nil then
		RestoreSelectionSlot(self, containerId, containerSlotId, fallbackX, fallbackY);
	end
end

function PaginatedContainerGrid:GetLayoutStyle()
	return self._layoutStyle;
end

--[[
	Changes the layout style of the grid.

	The grid supports three styles:
		HeadersInline - Places container slots within the grid itself.
		HeadersBelow - Docks container slots below the grid, centered.
		HeadersPagebreak - Headers occupy a standalone row within the grid.

	In each of these styles, specific elements may need to be hidden, 
	ignored, or otherwise moved. This is where PaginatedContainerGrid changes
	state that can be used by other functions (refreshes and grid data updates).
]]
function PaginatedContainerGrid:SetLayoutStyle(layoutStyle)
	if self._layoutStyle == layoutStyle then
		return;
	end

	if layoutStyle == GridLayoutStyle.HeadersPagebreak then
		self.shouldUseSpacerBetweenGroups = true;
		self.autoExpandHeaders = true;
	elseif layoutStyle == GridLayoutStyle.HeadersInline then
		self.shouldUseSpacerBetweenGroups = false;
		self.autoExpandHeaders = false;
	elseif layoutStyle == GridLayoutStyle.HeadersBelow then
		self.shouldUseSpacerBetweenGroups = false;
		self.autoExpandHeaders = false;
	end

	self._layoutStyle = layoutStyle;
	self:UpdateGridData(true);
end

--[[
	Changes the visual state of a Header.

	Headers derive visual state by whether or not its container is collapsed.
	That state lives within the PaginatedContainerGrid, thus this function.
]]
function PaginatedContainerGrid:UpdateHeaderVisualState(header)
	if not header:GetItem() then
		header:SetVisualState(GridHeaderVisualState.Empty);
	elseif self:IsContainerCollapsed(header.id) then
		header:SetVisualState(GridHeaderVisualState.Collapsed);
	else
		header:SetVisualState(GridHeaderVisualState.Expanded);
	end
end

function PaginatedContainerGrid:OnHeaderInit(header, elementData)
	header:Init(elementData);
	self:UpdateHeaderVisualState(header);
	if self._headerInitCallback then
		self._headerInitCallback(header);
	end
	header:SetFlyoutDirection(self._layoutStyle == GridLayoutStyle.HeadersBelow and "UP" or "RIGHT");
	header:Refresh();
	header:Show();
end

function PaginatedContainerGrid:OnHeaderRelease(headerPool, header)
	if self._headerReleaseCallback then
		self._headerReleaseCallback(header);
	end
	Pool_HideAndClearAnchors(headerPool, header);
	header:Release();
end

function PaginatedContainerGrid:OnEntryInit(entry, elementData)
	entry:Init(elementData);
	entry:SetHighlighted(self:IsFocusedContainer(entry.containerId));
	if self._entryInitCallback then
		self._entryInitCallback(entry);
	end
	entry:Refresh();
	entry:Show();
end

function PaginatedContainerGrid:OnEntryRelease(entryPool, entry)
	Pool_HideAndClearAnchors(entryPool, entry);
	entry:Release();
	if self._entryReleaseCallback then
		self._entryReleaseCallback(entry);
	end
end

function PaginatedContainerGrid:LayoutBagEndDividers()
	self._bagDividersPool:ReleaseAll();

	-- Iterate over the current page. For every containerId found, see if it's the
	-- final entry for that container. If so, attach a divider.
	for entry in self:EnumerateValidEntries() do
		if entry.containerSlotId == C_Container.GetContainerNumSlots(entry.containerId) then
			local divider = self._bagDividersPool:Acquire();
			divider:SetPoint("TOP", entry, "TOPRIGHT", self.xPadding / 2, 0);
			divider:SetPoint("BOTTOM", entry, "BOTTOMRIGHT", self.xPadding / 2, 0);
			divider:Show();
		end
	end
end

function PaginatedContainerGrid:OnPagedFramesUpdate()
	SmartNavigation:RefreshButtonGroups();

	self:LayoutBagEndDividers();

	if self._gridRefreshCallback then
		local _, _, gridWidth, gridHeight = self:GetRect();
		if not gridHeight then
			return;
		end
		self._gridRefreshCallback(gridWidth, gridHeight, self._layoutStyle);
	end
end

function PaginatedContainerGrid:IsFocusedContainer(containerId)
	return self._focusedContainerId == containerId;
end

function PaginatedContainerGrid:SetFocusedContainer(containerId)
	self._focusedContainerId = containerId;

	if self._layoutStyle == GridLayoutStyle.HeadersBelow then
		self:GoToElementByPredicate(function(elementData)
			return not elementData.isHeader and elementData.containerId == containerId and elementData.containerSlotId == 1;
		end);
	end

	for entry in self:EnumerateValidEntries() do
		entry:SetHighlighted(self:IsFocusedContainer(entry.containerId));
	end
end

function PaginatedContainerGrid:OnHeaderEnter(containerId)
	self:SetFocusedContainer(containerId);
end

function PaginatedContainerGrid:OnHeaderLeave(containerId)
	self:SetFocusedContainer(nil);
end

function PaginatedContainerGrid:RefreshVisibleFrames()
	for frame in self:EnumerateValidAll() do
		frame:Refresh();
	end
end

function PaginatedContainerGrid:EnumerateValidAll()
	local all = {};
	local dummy = true;
	for frame in self:EnumerateValidHeaders() do
		all[frame] = dummy;
	end
	for frame in self:EnumerateValidEntries() do
		all[frame] = dummy;
	end
	return pairs(all);
end

function PaginatedContainerGrid:EnumerateValidHeaders()
	return self.framePoolCollection:EnumerateActiveByTemplate(self.elementTemplateData["HEADER"].template, "HEADER");
end

function PaginatedContainerGrid:HasActiveEntries()
	-- Manually invoke the iterator once; non-nil means at least one entry exists.
	local iterator, state, initialControl = self:EnumerateValidEntries();
	return iterator(state, initialControl) ~= nil;
end

function PaginatedContainerGrid:EnumerateValidEntries()
	return self.framePoolCollection:EnumerateActiveByTemplate(self.elementTemplateData["ENTRY"].template, "ENTRY");
end

return PaginatedContainerGrid;
