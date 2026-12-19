local AUCTION_HOUSE_ITEM_PICKER_COLUMNS = 5;
local AUCTION_HOUSE_ITEM_PICKER_ROWS = 4;
local AUCTION_HOUSE_ITEM_PICKER_ITEMS_PER_PAGE = AUCTION_HOUSE_ITEM_PICKER_COLUMNS * AUCTION_HOUSE_ITEM_PICKER_ROWS;
local AUCTION_HOUSE_ITEM_PICKER_BUTTON_SIZE = 37;
local AUCTION_HOUSE_ITEM_PICKER_BUTTON_SPACING = 4;

AuctionHouseItemPickerMixin = {};

function AuctionHouseItemPickerMixin:OnLoad()
	self.itemLocations = {};
	self.buttons = {};
	self.currentPage = 1;

	self:CreateButtons();
	self:RegisterForTransitions();
end

function AuctionHouseItemPickerMixin:OnShow()
	self:RegisterEvent("BAG_UPDATE");
	self:RegisterEvent("ITEM_LOCK_CHANGED");

	self.currentPage = 1;
	self:RefreshItems();

	if InputUtil.IsGamepadUIEnabled() then
		GamepadMode.FrameControlsManager:SuspendFrame();
		GamepadMode.FrameControlsManager:FrameShown(self);
	end
end

function AuctionHouseItemPickerMixin:OnHide()
	self:UnregisterEvent("BAG_UPDATE");
	self:UnregisterEvent("ITEM_LOCK_CHANGED");

	if GameTooltip:GetOwner() and GameTooltip:GetOwner():GetParent() == self.ButtonContainer then
		GameTooltip:Hide();
	end

	if InputUtil.IsGamepadUIEnabled() then
		GamepadMode.FrameControlsManager:FrameHidden(self);
		GamepadMode.FrameControlsManager:UnsuspendFrame();
	end
end

function AuctionHouseItemPickerMixin:OnEvent(event)
	if event == "BAG_UPDATE" or event == "ITEM_LOCK_CHANGED" then
		self:RefreshItems();
	end
end

function AuctionHouseItemPickerMixin:CreateButtons()
	for index = 1, AUCTION_HOUSE_ITEM_PICKER_ITEMS_PER_PAGE do
		local button = CreateFrame("ItemButton", nil, self.ButtonContainer, "AuctionHouseItemPickerButtonTemplate");
		local column = (index - 1) % AUCTION_HOUSE_ITEM_PICKER_COLUMNS;
		local row = math.floor((index - 1) / AUCTION_HOUSE_ITEM_PICKER_COLUMNS);
		local offsetX = column * (AUCTION_HOUSE_ITEM_PICKER_BUTTON_SIZE + AUCTION_HOUSE_ITEM_PICKER_BUTTON_SPACING);
		local offsetY = -row * (AUCTION_HOUSE_ITEM_PICKER_BUTTON_SIZE + AUCTION_HOUSE_ITEM_PICKER_BUTTON_SPACING);

		button:SetPoint("TOPLEFT", self.ButtonContainer, "TOPLEFT", offsetX, offsetY);
		button:SetID(index);
		button:SetAuctionItem(nil);

		self.buttons[index] = button;
	end
end

function AuctionHouseItemPickerMixin:RefreshItems()
	table.wipe(self.itemLocations);

	for bagID = Enum.BagIndex.Backpack, NUM_TOTAL_BAG_FRAMES do
		self:AddAuctionableItemsFromBag(bagID);
	end

	-- Bag changes can remove items or pages while the picker is open.
	self:ClampCurrentPage();
	self:UpdatePage();
	self:RefreshSmartNavSelection();
end

function AuctionHouseItemPickerMixin:AddAuctionableItemsFromBag(bagID)
	local numSlots = C_Container.GetContainerNumSlots(bagID);

	for slotID = 1, numSlots do
		local info = C_Container.GetContainerItemInfo(bagID, slotID);

		if info and not info.isLocked then
			local itemLocation = ItemLocation:CreateFromBagAndSlot(bagID, slotID);

			if itemLocation:IsValid() and C_AuctionHouse.IsSellItemValid(itemLocation, false) then
				table.insert(self.itemLocations, itemLocation);
			end
		end
	end
end

function AuctionHouseItemPickerMixin:GetNumPages()
	return math.max(1, math.ceil(#self.itemLocations / AUCTION_HOUSE_ITEM_PICKER_ITEMS_PER_PAGE));
end

function AuctionHouseItemPickerMixin:ClampCurrentPage()
	self.currentPage = Clamp(self.currentPage or 1, 1, self:GetNumPages());
end

function AuctionHouseItemPickerMixin:UpdatePage()
	local itemOffset = (self.currentPage - 1) * AUCTION_HOUSE_ITEM_PICKER_ITEMS_PER_PAGE;

	for index, button in ipairs(self.buttons) do
		local itemLocation = self.itemLocations[itemOffset + index];
		button:SetAuctionItem(itemLocation);
	end

	local numPages = self:GetNumPages();
	local hasItems = #self.itemLocations > 0;
	local hasMultiplePages = numPages > 1;

	self.EmptyText:SetShown(not hasItems);
	self.NavigationFrame:SetShown(hasMultiplePages);
	self.NavigationFrame.PreviousPage:Show();
	self.NavigationFrame.NextPage:Show();
	self.NavigationFrame.GamepadPrevPageIcon:Show();
	self.NavigationFrame.GamepadNextPageIcon:Show();

	if hasMultiplePages then
		self.NavigationFrame.PageText:SetText(GENERIC_FRACTION_STRING_WITH_SPACING:format(self.currentPage, numPages));

		self.NavigationFrame.PreviousPage:SetEnabled(self.currentPage > 1);
		self.NavigationFrame.NextPage:SetEnabled(self.currentPage < numPages);

		self.NavigationFrame.GamepadPrevPageIcon:SetEnabled(self.currentPage > 1);
		self.NavigationFrame.GamepadNextPageIcon:SetEnabled(self.currentPage < numPages);
	end
end

function AuctionHouseItemPickerMixin:ChangePage(delta)
	local newPage = Clamp(self.currentPage + delta, 1, self:GetNumPages());

	if newPage == self.currentPage then
		return;
	end

	self.currentPage = newPage;
	self:UpdatePage();
	self:RefreshSmartNavSelection(true);
end

function AuctionHouseItemPickerMixin:RefreshSmartNavSelection(selectFirst)
	if GamepadMode.FrameControlsManager:GetActiveFrame() ~= self then
		return;
	end

	SmartNavigation:RefreshButtonGroups(self);
	local currentButton = SmartNavigation:GetCurrentButton();
	if not selectFirst and currentButton then
		SmartNavigation:SelectButton(currentButton, true);
	else
		SmartNavigation:SelectFirstButton(true);
	end
end

function AuctionHouseItemPickerMixin:SmartNavigationCloseHandler()
	self:Hide();
	return true;
end

function AuctionHouseItemPickerMixin:FocusGamepad()
	self.footer:ShowAndActivateBindings();
	GamepadMode.ActivateBindingGroup(self.pageBindings);
	SmartNavigation:SetUseGridNavigation(self, true);
	SmartNavigation:SetWrapping(self, true);

	SmartNavigation:RegisterCallback("SelectedButtonUpdated", self.UpdateBagItemHighlight, self);

	self:UpdateBagItemHighlight();
end

function AuctionHouseItemPickerMixin:UnfocusGamepad()
	self.footer:HideAndDeactivateBindings();
	GamepadMode.DeactivateBindingGroup(self.pageBindings);

	SmartNavigation:UnregisterCallback("SelectedButtonUpdated", self);
	self:ClearBagItemHighlight();

	self:Hide();
end

function AuctionHouseItemPickerMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetUpGamepad, self));
end

function AuctionHouseItemPickerMixin:SetUpGamepad()
	local function PreviousPage()
		self:ChangePage(-1);
	end

	local function NextPage()
		self:ChangePage(1);
	end

	self.pageBindings = GamepadMode.CreateBindingGroup("AuctionHouseItemPickerPageBindings");
	self.pageBindings:AddFunctionBinding(GAMEPAD_SHOULDER_LEFT, PreviousPage);
	self.pageBindings:AddFunctionBinding(GAMEPAD_SHOULDER_RIGHT, NextPage);

	self.NavigationFrame.PreviousPage:SetScript("OnClick", PreviousPage);
	self.NavigationFrame.NextPage:SetScript("OnClick", NextPage);

	self.footer = GamepadSharedUtility.CreatePromptedBindingFooter(self, "AuctionHouseItemPickerFooter");
	self.footer:AddStandardBackPrompt();
	self.footer:AddStandardSelectPrompt();
	self.footer:Finalize();
end

AuctionHouseItemPickerButtonMixin = {};

function AuctionHouseItemPickerButtonMixin:SetAuctionItem(itemLocation)
	self.itemLocation = itemLocation;

	if not itemLocation then
		self:SetItemButtonTexture(nil);
		SetItemButtonCount(self, 0);
		SetItemButtonQuality(self, nil, nil);
		self:SetEnabled(false);
		self:Hide();
		return;
	end

	local bagID, slotID = itemLocation:GetBagAndSlot();
	local info = C_Container.GetContainerItemInfo(bagID, slotID);

	if not info then
		self.itemLocation = nil;
		self:SetEnabled(false);
		self:Hide();
		return;
	end

	self:SetItemButtonTexture(info.iconFileID);
	SetItemButtonCount(self, info.stackCount);
	SetItemButtonQuality(self, info.quality, info.hyperlink, false, info.isBound);
	SetItemButtonDesaturated(self, info.isLocked);

	self:SetEnabled(not info.isLocked);
	self:Show();
end

function AuctionHouseItemPickerButtonMixin:GetItemLocation()
	return self.itemLocation;
end

function AuctionHouseItemPickerButtonMixin:OnEnter()
	local itemLocation = self:GetItemLocation();
	if not itemLocation or not itemLocation:IsValid() then
		return;
	end

	local bagID, slotID = itemLocation:GetBagAndSlot();

	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	GameTooltip:SetBagItem(bagID, slotID);

	if TooltipUtil.ShouldDoItemComparison(GameTooltip) then
		GameTooltip_ShowCompareItem(GameTooltip);
	end

	GameTooltip:Show();
end

function AuctionHouseItemPickerButtonMixin:OnLeave()
	if GameTooltip:GetOwner() == self then
		GameTooltip:Hide();
	end
end

function AuctionHouseItemPickerButtonMixin:OnClick()
	local itemLocation = self:GetItemLocation();
	if not itemLocation or not itemLocation:IsValid() then
		return;
	end

	AuctionHouseFrame:HideItemPicker();
	AuctionHouseFrame:SetPostItem(itemLocation);
end

function AuctionHouseItemPickerMixin:UpdateBagItemHighlight()
	-- Only one backpack item should be highlighted at a time
	if self.highlightedBagItem then
		self.highlightedBagItem:SetHighlightLocked(false);
		self.highlightedBagItem = nil;
	end

	local pickerButton = SmartNavigation:GetCurrentButton();
	local itemLocation = pickerButton and pickerButton.GetItemLocation and pickerButton:GetItemLocation();

	if not itemLocation or not itemLocation:IsBagAndSlot() then
		self:ClearBagItemHighlight();
		return;
	end

	local bagID, slotID = itemLocation:GetBagAndSlot();

	-- Restore a bag that we temporarily expanded when focus moves to another bag
	if self.highlightedBagID ~= bagID then
		self:RestoreTemporarilyExpandedBag();
		self:ExpandBagForHighlight(bagID);
	end

	local itemButton = ContainerFrameUtil_GetItemButtonAndContainer(bagID, slotID);
	if itemButton then
		itemButton:SetHighlightLocked(true);
		self.highlightedBagItem = itemButton;
	end

	self.highlightedBagID = bagID;
end

-- Temporarily expand collapsed bags so the focused item can be highlighted.
function AuctionHouseItemPickerMixin:ExpandBagForHighlight(bagID)
	local bagButton = GamepadBagBar and GamepadBagBar:GetBagButton(bagID);
	if not bagButton or bagButton.isCollapsed ~= true then
		return;
	end

	self.temporarilyExpandedBagID = bagID;

	bagButton.isCollapsed = false;

	if bagButton.UpdateBorderAtlases then
		bagButton:UpdateBorderAtlases();
	end

	if ContainerFrameCombinedBags:IsVisible() then
		ContainerFrame_GenerateFrame(ContainerFrameCombinedBags, 0, 0);
	end
end

function AuctionHouseItemPickerMixin:ClearBagItemHighlight()
	if self.highlightedBagItem then
		self.highlightedBagItem:SetHighlightLocked(false);
		self.highlightedBagItem = nil;
	end

	self:RestoreTemporarilyExpandedBag();
	self.highlightedBagID = nil;
end

function AuctionHouseItemPickerMixin:RestoreTemporarilyExpandedBag()
	local bagID = self.temporarilyExpandedBagID;
	if not bagID then
		return;
	end

	local bagButton = GamepadBagBar and GamepadBagBar:GetBagButton(bagID);
	if bagButton then
		bagButton.isCollapsed = true;

		if bagButton.UpdateBorderAtlases then
			bagButton:UpdateBorderAtlases();
		end
	end

	self.temporarilyExpandedBagID = nil;

	if ContainerFrameCombinedBags:IsVisible() then
		ContainerFrame_GenerateFrame(ContainerFrameCombinedBags, 0, 0);
	end
end
