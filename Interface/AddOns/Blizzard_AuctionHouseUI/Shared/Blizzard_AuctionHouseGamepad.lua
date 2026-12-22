-- Gamepad support for Auction House frame

StaticPopupDialogs["BID_AUCTION_GAMEPAD"] = {
	text = BID_AUCTION_CONFIRMATION,
	button1 = ACCEPT,
	button2 = CANCEL,
	OnAccept = function(dialog, data)
		local amount = MoneyInputFrame_GetCopper(dialog.MoneyInputFrame);
		C_AuctionHouse.PlaceBid(data.auctionID, amount);
	end,
	OnShow = function(dialog, data)
		dialog.MoneyInputFrame:SetCopper(data.bid);
	end,
	OnHide = function(dialog, data)
		MoneyInputFrame_ResetMoney(dialog.MoneyInputFrame);
	end,
	EditBoxOnEnterPressed = function(editBox, data)
		local dialog = editBox:GetParent():GetParent();
		local amount = MoneyInputFrame_GetCopper(dialog.MoneyInputFrame);
		C_AuctionHouse.PlaceBid(data.auctionID, amount);
		dialog:Hide();
	end,
	GetMaxTransfer = function()
		return GetMoney();
	end,
	hasMoneyInputFrame = 1,
	showAlert = 1,
	timeout = 0,
	exclusive = 1,
	hideOnEscape = 1
};

function AuctionHouseFrameMixin:OpenItemBuyListLineContextMenu(button)
	MenuUtil.CreateContextMenu(button, function(button, rootDescription)
		local itemBuyFrame = self.ItemBuyFrame;
		local itemList = itemBuyFrame.ItemList;
		local itemDisplay = itemBuyFrame.ItemDisplay;

		-- Refresh
		local totalQuantity = itemList.totalQuantityFunc and itemList.totalQuantityFunc() or 0;
		local refreshText;

		if totalQuantity > 0 then
			refreshText = CONTEX_ACTION_LABEL_AUCTION_HOUSE_REFRESH:format(totalQuantity);
		else
			refreshText = REFRESH;
		end

		rootDescription:CreateButton(refreshText, function()
			itemList.RefreshFrame.RefreshButton:Click();
		end);

		-- Set Favorite
		local itemKey = itemDisplay:GetItemKey();
		AddFavoriteButton(rootDescription, itemKey);

		-- View Appearance
		AddViewAppearanceButton(rootDescription, itemKey);

		-- Bid
		local bidButton = itemBuyFrame.BidFrame.BidButton;
		local function CanBid()
			return bidButton:IsEnabled();
		end

		local bidOption = rootDescription:CreateButton(CONTEXT_ACTION_LABEL_BID_ON_AUCTION, function()
			bidButton:Click();
		end);
		bidOption:SetEnabled(CanBid);

		--Buyout
		local buyoutButton = itemBuyFrame.BuyoutFrame.BuyoutButton
		local function CanBuyout()
			return buyoutButton:IsEnabled();
		end

		local buyoutOption = rootDescription:CreateButton(CONTEXT_ACTION_LABEL_BUYOUT_AUCTION, function()
			buyoutButton:Click();
		end);
		buyoutOption:SetEnabled(CanBuyout);
	end);
end

function AuctionHouseFrameMixin:OpenCommodityBuyListLineContextMenu(button)
	MenuUtil.CreateContextMenu(button, function(button, rootDescription)
		local commodityBuyFrame = self.CommoditiesBuyFrame;
		local commodityList = commodityBuyFrame.ItemList;
		local commodityDisplay = commodityBuyFrame.BuyDisplay.ItemDisplay;

		-- Refresh
		local totalQuantity = commodityList.totalQuantityFunc and commodityList.totalQuantityFunc() or 0;
		local refreshText;

		if totalQuantity > 0 then
			refreshText = CONTEX_ACTION_LABEL_AUCTION_HOUSE_REFRESH:format(totalQuantity);
		else
			refreshText = REFRESH;
		end

		rootDescription:CreateButton(refreshText, function()
			commodityList.RefreshFrame.RefreshButton:Click();
		end);

		-- Set Favorite
		local itemKey = commodityDisplay:GetItemKey();
		AddFavoriteButton(rootDescription, itemKey);

		-- Buy
		local buyButton = commodityBuyFrame.BuyDisplay.BuyButton;
		local function CanBuy()
			return buyButton:IsEnabled();
		end

		local buyOption = rootDescription:CreateButton(AUCTION_HOUSE_BUY_BUTTON, function()
			buyButton:Click();
		end);
		buyOption:SetEnabled(CanBuy);
	end);
end

function AuctionHouseFrameMixin:OpenAuctionsListLineContextMenu(button)
	MenuUtil.CreateContextMenu(button, function(button, rootDescription)
		local rowData = button and button.GetRowData and button:GetRowData();
		local itemKey = rowData and rowData.itemKey;

		-- View Appearance
		AddViewAppearanceButton(rootDescription, itemKey);
	end);
end

local AUCTION_HOUSE_FOCUS_GROUP = {
	CATEGORIES = "Categories",
	BROWSE = "Browse",
	BROWSE_HEADERS = "BrowseHeaders",
	ITEM_BUY = "ItemBuy",
	ITEM_BUY_HEADERS = "ItemBuyHeaders",
	COMMODITIES_BUY = "CommoditiesBuy",
	COMMODITIES_BUY_LIST = "CommoditiesBuyList",
	COMMODITIES_BUY_HEADERS = "CommoditiesBuyHeaders",
	ITEM_SELL = "ItemSell",
	ITEM_SELL_LIST = "ItemSellList",
	ITEM_SELL_HEADERS = "ItemSellListHeaders",
	COMMODITY_SELL = "CommoditySell",
	COMMODITY_SELL_LIST = "CommoditySellList",
	COMMODITY_SELL_HEADERS = "CommoditySellListHeaders",
	WOW_TOKEN_BUY = "WoWTokenBuy",
	WOW_TOKEN_SELL = "WoWTokenSell",
	AUCTIONS_SUMMARY = "AuctionsSummary",
	ALL_AUCTIONS = "AllAuctions",
	ALL_AUCTIONS_HEADERS = "AllAuctionsHeaders",
	AUCTION_ITEMS = "AuctionItems",
	AUCTION_ITEMS_HEADERS = "AuctionItemsHeaders",
	AUCTION_COMMODITIES = "AuctionCommodities",
	AUCTION_COMMODITIES_HEADERS = "AuctionCommoditiesHeaders",
	BIDS_LIST = "BidsList",
	BIDS_LIST_HEADERS = "BidsListHeaders",
};

local AUCTION_HOUSE_HEADER_FOCUS_GROUPS = {
	[AUCTION_HOUSE_FOCUS_GROUP.BROWSE] = AUCTION_HOUSE_FOCUS_GROUP.BROWSE_HEADERS,
	[AUCTION_HOUSE_FOCUS_GROUP.ITEM_BUY] = AUCTION_HOUSE_FOCUS_GROUP.ITEM_BUY_HEADERS,
	[AUCTION_HOUSE_FOCUS_GROUP.COMMODITIES_BUY_LIST] = AUCTION_HOUSE_FOCUS_GROUP.COMMODITIES_BUY_HEADERS,
	[AUCTION_HOUSE_FOCUS_GROUP.ITEM_SELL_LIST] = AUCTION_HOUSE_FOCUS_GROUP.ITEM_SELL_HEADERS,
	[AUCTION_HOUSE_FOCUS_GROUP.COMMODITY_SELL_LIST] = AUCTION_HOUSE_FOCUS_GROUP.COMMODITY_SELL_HEADERS,
	[AUCTION_HOUSE_FOCUS_GROUP.ALL_AUCTIONS] = AUCTION_HOUSE_FOCUS_GROUP.ALL_AUCTIONS_HEADERS,
	[AUCTION_HOUSE_FOCUS_GROUP.AUCTION_ITEMS] = AUCTION_HOUSE_FOCUS_GROUP.AUCTION_ITEMS_HEADERS,
	[AUCTION_HOUSE_FOCUS_GROUP.AUCTION_COMMODITIES] = AUCTION_HOUSE_FOCUS_GROUP.AUCTION_COMMODITIES_HEADERS,
	[AUCTION_HOUSE_FOCUS_GROUP.BIDS_LIST] = AUCTION_HOUSE_FOCUS_GROUP.BIDS_LIST_HEADERS,
};

local function GetFirstAuctionHouseHeader(scrollParent)
	if not scrollParent.tableBuilder then
		return;
	end

	for _, column in ipairs(scrollParent.tableBuilder:GetColumns()) do
		local header = column:GetHeaderFrame();
		if header and header:IsVisible() then
			return header;
		end
	end
end

function AuctionHouseFrameMixin:RegisterScrollBoxFocusCallback(scrollBox)
	scrollBox:RegisterCallback(
		ScrollBoxListMixin.Event.OnDataRangeChanged,
		function()
			self:OnScrollBoxDataRangeChanged(scrollBox);
		end,
		self
	);
end

function AuctionHouseFrameMixin:OnScrollBoxDataRangeChanged(scrollBox)
	if scrollBox ~= self.pendingScrollBoxFocus then
		return;
	end

	self:TryApplyPendingScrollBoxFocus();
end

-- ScrollBox rows may not exist when the display mode changes. Retry when the visible data range changes.
function AuctionHouseFrameMixin:TryApplyPendingScrollBoxFocus()
	local scrollBox = self.pendingScrollBoxFocus;
	if not scrollBox or not scrollBox:GetView() then
		return;
	end

	local targetButton = scrollBox:GetFrames()[1];
	if not targetButton then
		return;
	end

	local focusGroupKey = self.pendingScrollBoxFocusGroup;

	self.pendingScrollBoxFocus = nil;
	self.pendingScrollBoxFocusGroup = nil;

	if focusGroupKey then
		if SmartNavigation:GetCurrentFocusGroupKey() == focusGroupKey then
			SmartNavigation:SelectButton(targetButton, true);
		else
			SmartNavigation:EnterFocusGroup(focusGroupKey, nil, targetButton, scrollBox);
		end
	else
		SmartNavigation:SelectButton(targetButton, true);
	end
end

function AuctionHouseFrameMixin:UpdateGamepadTabIndex()
	local displayMode = self:GetDisplayMode();
	local tabIndex;

	if displayMode == AuctionHouseFrameDisplayMode.Buy
		or displayMode == AuctionHouseFrameDisplayMode.ItemBuy
		or displayMode == AuctionHouseFrameDisplayMode.CommoditiesBuy
		or displayMode == AuctionHouseFrameDisplayMode.WoWTokenBuy then
		tabIndex = 1;
	elseif displayMode == AuctionHouseFrameDisplayMode.ItemSell
		or displayMode == AuctionHouseFrameDisplayMode.CommoditiesSell
		or displayMode == AuctionHouseFrameDisplayMode.WoWTokenSell then
		tabIndex = 2;
	elseif displayMode == AuctionHouseFrameDisplayMode.Auctions then
		tabIndex = 3;
	elseif displayMode == AuctionHouseFrameDisplayMode.Bids then
		tabIndex = 4;
	end

	if tabIndex then
		self.TabIndicators:SetCurrentIndex(tabIndex);
		self.TabIndicators:UpdateTabIndicators();
	end
end

function AuctionHouseFrameMixin:SetPendingScrollBoxFocus(focusGroupKey, scrollBox)
	self.pendingScrollBoxFocusGroup = focusGroupKey;
	self.pendingScrollBoxFocus = scrollBox;

	self:TryApplyPendingScrollBoxFocus();
end

function AuctionHouseFrameMixin:OnGamepadFocusUpdated()
	self:UpdateActiveFooter();
	self:UpdateGamepadScrollFrame();
end

function AuctionHouseFrameMixin:UpdateGamepadScrollFrame()
	local focusGroupKey = SmartNavigation:GetCurrentFocusGroupKey();
	local scrollParent = self.gamepadScrollParents[focusGroupKey];

	if scrollParent then
		SmartNavigation:SetScrollFrameForFrame(self, scrollParent.ScrollBox);
		GamepadScrollBarHint:SetOwner(scrollParent.ScrollBar.Track.Thumb, "CENTER");
		GamepadScrollBarHint:Show();
	else
		SmartNavigation:SetScrollFrameForFrame(self, nil);
		GamepadScrollBarHint:Hide();
	end
end

function AuctionHouseFrameMixin:NavigateToTableHeaderGroup()
	local scrollFocusGroupKey = SmartNavigation:GetCurrentFocusGroupKey();
	local headerFocusGroupKey = AUCTION_HOUSE_HEADER_FOCUS_GROUPS[scrollFocusGroupKey];
	local focusGroupInfo = headerFocusGroupKey and self.gamepadHeaderFocusGroups[headerFocusGroupKey];
	if not focusGroupInfo then
		return;
	end

	local currentButton = SmartNavigation:GetCurrentButton();
	local headerButton = currentButton and GetFirstAuctionHouseHeader(focusGroupInfo.scrollParent);
	if headerButton then
		SmartNavigation:EnterFocusGroup(headerFocusGroupKey, nil, headerButton);
	end
end

function AuctionHouseFrameMixin:NavigateFromTableHeaderGroup()
	local headerFocusGroupKey = SmartNavigation:GetCurrentFocusGroupKey();
	local focusGroupInfo = self.gamepadHeaderFocusGroups[headerFocusGroupKey];
	if not focusGroupInfo then
		return;
	end

	local scrollBox = focusGroupInfo.scrollParent.ScrollBox;
	local targetButton = scrollBox:GetFrames()[1];

	if targetButton then
		SmartNavigation:EnterFocusGroup(focusGroupInfo.scrollFocusGroupKey, nil, targetButton, scrollBox);
	end
end

function AuctionHouseFrameMixin:UpdateGamepadFocusForDisplayMode()
	local displayMode = self:GetDisplayMode();
	local targetButton;
	local focusGroupKey;

	self.pendingScrollBoxFocus = nil;
	self.pendingScrollBoxFocusGroup = nil;

	if displayMode == AuctionHouseFrameDisplayMode.Buy then
		-- Returning from a purchase view via 'Back' focuses browse results. Other entries focus category list.
		if self.returnToBrowseOnNextBuyFocus then
			self.returnToBrowseOnNextBuyFocus = nil;
			self:SetPendingScrollBoxFocus(AUCTION_HOUSE_FOCUS_GROUP.BROWSE, self.BrowseResultsFrame.ItemList.ScrollBox);
		else
			targetButton = self.CategoriesList:GetSelectedCategoryFrame();
			if targetButton then
				SmartNavigation:EnterFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.CATEGORIES, nil, targetButton, self.CategoriesList.ScrollBox);
			else
				self:SetPendingScrollBoxFocus(AUCTION_HOUSE_FOCUS_GROUP.CATEGORIES, self.CategoriesList.ScrollBox);
			end
		end
		return;
	elseif displayMode == AuctionHouseFrameDisplayMode.ItemBuy then
		self:SetPendingScrollBoxFocus(AUCTION_HOUSE_FOCUS_GROUP.ITEM_BUY, self.ItemBuyFrame.ItemList.ScrollBox);
		return;
	elseif displayMode == AuctionHouseFrameDisplayMode.CommoditiesBuy then
		focusGroupKey = AUCTION_HOUSE_FOCUS_GROUP.COMMODITIES_BUY;
		targetButton = self.CommoditiesBuyFrame.BuyDisplay.QuantityInput.InputBox;
	elseif displayMode == AuctionHouseFrameDisplayMode.ItemSell then
		focusGroupKey = AUCTION_HOUSE_FOCUS_GROUP.ITEM_SELL;
		targetButton = self.ItemSellFrame.ItemDisplay.ItemButton;
	elseif displayMode == AuctionHouseFrameDisplayMode.CommoditiesSell then
		focusGroupKey = AUCTION_HOUSE_FOCUS_GROUP.COMMODITY_SELL;
		targetButton = self.CommoditiesSellFrame.ItemDisplay.ItemButton;
	elseif displayMode == AuctionHouseFrameDisplayMode.Auctions then
		self:SetPendingScrollBoxFocus(AUCTION_HOUSE_FOCUS_GROUP.AUCTIONS_SUMMARY, self.AuctionsFrame.SummaryList.ScrollBox);
		return;
	elseif displayMode == AuctionHouseFrameDisplayMode.Bids then
		self:SetPendingScrollBoxFocus(AUCTION_HOUSE_FOCUS_GROUP.AUCTIONS_SUMMARY, self.AuctionsFrame.SummaryList.ScrollBox);
		return;
	elseif displayMode == AuctionHouseFrameDisplayMode.WoWTokenBuy then
		focusGroupKey = AUCTION_HOUSE_FOCUS_GROUP.WOW_TOKEN_BUY;
		targetButton = self.WoWTokenResults.TokenDisplay.ItemButton;
	elseif displayMode == AuctionHouseFrameDisplayMode.WoWTokenSell then
		focusGroupKey = AUCTION_HOUSE_FOCUS_GROUP.WOW_TOKEN_SELL;
		targetButton = self.WoWTokenSellFrame.ItemDisplay.ItemButton;
	end

	if targetButton then
		if focusGroupKey then
			SmartNavigation:EnterFocusGroup(focusGroupKey, nil, targetButton);
		else
			SmartNavigation:SelectButton(targetButton);
		end
	end
end

function AuctionHouseFrameMixin:UpdateActiveFooter()
	local displayMode = self:GetDisplayMode();
	local focusGroupKey = SmartNavigation:GetCurrentFocusGroupKey();

	local newFooter;
	if self.CategoriesList:IsShown() and focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.CATEGORIES then
		newFooter = self.categoriesFooter;
	elseif displayMode == AuctionHouseFrameDisplayMode.Buy then
		newFooter = self.browseFooter;
	elseif displayMode == AuctionHouseFrameDisplayMode.ItemBuy then
		newFooter = self.itemBuyFooter;
	elseif displayMode == AuctionHouseFrameDisplayMode.CommoditiesBuy then
		newFooter = self.commodityBuyFooter;
	elseif displayMode == AuctionHouseFrameDisplayMode.ItemSell or displayMode == AuctionHouseFrameDisplayMode.CommoditiesSell then
		newFooter = self.sellFooter;
	elseif displayMode == AuctionHouseFrameDisplayMode.Auctions then
		newFooter = self.auctionsFooter;
	elseif displayMode == AuctionHouseFrameDisplayMode.Bids then
		newFooter = self.bidsFooter;
	elseif displayMode == AuctionHouseFrameDisplayMode.WoWTokenBuy or displayMode == AuctionHouseFrameDisplayMode.WoWTokenSell then
		newFooter = self.tokenFooter;
	end

	if newFooter == self.activeFooter then
		return;
	end

	if self.activeFooter then
		self.activeFooter:HideAndDeactivateBindings();
	end

	self.activeFooter = newFooter;

	if self.activeFooter then
		self.activeFooter:ShowAndActivateBindings();
	end
end

function AuctionHouseFrameMixin:EnterScrollBoxFocusGroup(focusGroupKey, scrollBox)
	local targetFrame = scrollBox:GetFrames()[1];
	if targetFrame then
		SmartNavigation:EnterFocusGroup(focusGroupKey, nil, targetFrame, scrollBox);
	end
end

function AuctionHouseFrameMixin:GetActiveAuctionsListFocusInfo()
	local auctionsFrame = self.AuctionsFrame;

	if auctionsFrame.AllAuctionsList:IsShown() then
		return AUCTION_HOUSE_FOCUS_GROUP.ALL_AUCTIONS, auctionsFrame.AllAuctionsList.ScrollBox;
	elseif auctionsFrame.ItemList:IsShown() then
		return AUCTION_HOUSE_FOCUS_GROUP.AUCTION_ITEMS, auctionsFrame.ItemList.ScrollBox;
	elseif auctionsFrame.CommoditiesList:IsShown() then
		return AUCTION_HOUSE_FOCUS_GROUP.AUCTION_COMMODITIES, auctionsFrame.CommoditiesList.ScrollBox;
	elseif auctionsFrame.BidsList:IsShown() then
		return AUCTION_HOUSE_FOCUS_GROUP.BIDS_LIST, auctionsFrame.BidsList.ScrollBox;
	end
end

function AuctionHouseFrameMixin:NavigateToPreviousFocusGroup()
	local focusGroupKey = SmartNavigation:GetCurrentFocusGroupKey();
	local headerFocusGroupInfo = self.gamepadHeaderFocusGroups[focusGroupKey];
	if headerFocusGroupInfo then
		focusGroupKey = headerFocusGroupInfo.scrollFocusGroupKey;
	end

	if focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.BROWSE or focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.ITEM_BUY or focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.COMMODITIES_BUY or focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.WOW_TOKEN_BUY then
		local targetFrame = self.CategoriesList:GetSelectedCategoryFrame();
		SmartNavigation:EnterFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.CATEGORIES, nil, targetFrame, self.CategoriesList.ScrollBox);
	elseif focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.COMMODITIES_BUY_LIST then
		SmartNavigation:EnterFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.COMMODITIES_BUY, nil, self.CommoditiesBuyFrame.BuyDisplay.QuantityInput.InputBox);
	elseif focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.ITEM_SELL_LIST then
		SmartNavigation:EnterFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.ITEM_SELL, nil, self.ItemSellFrame.ItemDisplay.ItemButton);
	elseif focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.COMMODITY_SELL_LIST then
		SmartNavigation:EnterFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.COMMODITY_SELL, nil, self.CommoditiesSellFrame.ItemDisplay.ItemButton);
	elseif focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.ALL_AUCTIONS or focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.AUCTION_ITEMS or focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.AUCTION_COMMODITIES or focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.BIDS_LIST then
		self:EnterScrollBoxFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.AUCTIONS_SUMMARY, self.AuctionsFrame.SummaryList.ScrollBox);
	end
end

function AuctionHouseFrameMixin:NavigateToNextFocusGroup()
	local focusGroupKey = SmartNavigation:GetCurrentFocusGroupKey();
	if self.gamepadHeaderFocusGroups[focusGroupKey] then
		self:NavigateFromTableHeaderGroup();
		return;
	end

	if focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.CATEGORIES then
		local displayMode = self:GetDisplayMode();
		local scrollBox;
		local focusGroup;

		if displayMode == AuctionHouseFrameDisplayMode.Buy then
			self:EnterScrollBoxFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.BROWSE, self.BrowseResultsFrame.ItemList.ScrollBox);
		elseif displayMode == AuctionHouseFrameDisplayMode.ItemBuy then
			self:EnterScrollBoxFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.ITEM_BUY, self.ItemBuyFrame.ItemList.ScrollBox);
		elseif displayMode == AuctionHouseFrameDisplayMode.CommoditiesBuy then
			SmartNavigation:EnterFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.COMMODITIES_BUY, nil, self.CommoditiesBuyFrame.BuyDisplay.QuantityInput.InputBox);
		elseif displayMode == AuctionHouseFrameDisplayMode.WoWTokenBuy then
			SmartNavigation:EnterFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.WOW_TOKEN_BUY, nil, self.WoWTokenResults.TokenDisplay.ItemButton);
		end
	elseif focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.COMMODITIES_BUY then
		self:EnterScrollBoxFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.COMMODITIES_BUY_LIST, self.CommoditiesBuyFrame.ItemList.ScrollBox);
	elseif focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.ITEM_SELL then
		self:EnterScrollBoxFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.ITEM_SELL_LIST, self.ItemSellList.ScrollBox);
	elseif focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.COMMODITY_SELL then
		self:EnterScrollBoxFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.COMMODITY_SELL_LIST, self.CommoditiesSellList.ScrollBox);
	elseif focusGroupKey == AUCTION_HOUSE_FOCUS_GROUP.AUCTIONS_SUMMARY then
		local nextFocusGroup, scrollBox = self:GetActiveAuctionsListFocusInfo();

		if scrollBox then
			self:EnterScrollBoxFocusGroup(nextFocusGroup, scrollBox);
		end
	end
end

function AuctionHouseFrameMixin:SetUpItemSellNavigation()
	local itemButton = self.ItemSellFrame.ItemDisplay.ItemButton;
	local itemSellScrollBox = self.ItemSellList.ScrollBox;
	local buyoutBox = self.ItemSellFrame.BuyoutModeCheckButton;
	local quantityInput = self.ItemSellFrame.QuantityInput.InputBox;
	local maxQuantity = self.ItemSellFrame.QuantityInput.MaxButton;
	local goldInput = self.ItemSellFrame.PriceInput.MoneyInputFrame.GoldBox;
	local silverInput = self.ItemSellFrame.PriceInput.MoneyInputFrame.SilverBox;
	local copperInput = self.ItemSellFrame.PriceInput.MoneyInputFrame.CopperBox;
	local durationDropdown = self.ItemSellFrame.Duration.Dropdown;

	SmartNavigation_AddJumpNavigationOverride(itemButton, SMART_NAV_INPUT_DIRECTION.RIGHT, function()
		local frames = itemSellScrollBox:GetFrames();
		return frames[1] or true;
	end);

	SmartNavigation_RegisterOutgoingDirNavCallback(itemButton, SMART_NAV_INPUT_DIRECTION.RIGHT, function()
		SmartNavigation:EnterFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.ITEM_SELL_LIST, nil, SmartNavigation:GetCurrentButton(), itemSellScrollBox);
	end);

	SmartNavigation_AddBidirectionalJumpNavigationOverride(itemButton, SMART_NAV_INPUT_DIRECTION.DOWN, buyoutBox);
	SmartNavigation_AddBidirectionalJumpNavigationOverride(buyoutBox, SMART_NAV_INPUT_DIRECTION.DOWN, quantityInput);
	SmartNavigation_AddBidirectionalJumpNavigationOverride(quantityInput, SMART_NAV_INPUT_DIRECTION.RIGHT, maxQuantity);
	SmartNavigation_AddJumpNavigationOverride(silverInput, SMART_NAV_INPUT_DIRECTION.DOWN, durationDropdown);
	SmartNavigation_AddJumpNavigationOverride(silverInput, SMART_NAV_INPUT_DIRECTION.LEFT, goldInput);
	SmartNavigation_AddJumpNavigationOverride(copperInput, SMART_NAV_INPUT_DIRECTION.DOWN, durationDropdown);

	SmartNavigation_MarkFrameIgnored(self.ItemSellFrame.PostButton);
	SmartNavigation_MarkFrameIgnored(self.ItemSellFrame.Overlay);
	SmartNavigation_MarkFrameIgnored(self.ItemSellFrame.ItemDisplay, true);
end

function AuctionHouseFrameMixin:SetUpCommoditySellNavigation()
	local commodityButton = self.CommoditiesSellFrame.ItemDisplay.ItemButton;
	local commoditySellScrollBox = self.CommoditiesSellList.ScrollBox;
	local quantityInput = self.CommoditiesSellFrame.QuantityInput.InputBox;
	local maxQuantity = self.CommoditiesSellFrame.QuantityInput.MaxButton;
	local goldInput = self.CommoditiesSellFrame.PriceInput.MoneyInputFrame.GoldBox;
	local silverInput = self.CommoditiesSellFrame.PriceInput.MoneyInputFrame.SilverBox;
	local copperInput = self.CommoditiesSellFrame.PriceInput.MoneyInputFrame.CopperBox;
	local durationDropdown = self.CommoditiesSellFrame.Duration.Dropdown;

	SmartNavigation_AddJumpNavigationOverride(commodityButton, SMART_NAV_INPUT_DIRECTION.RIGHT, function()
		local frames = commoditySellScrollBox:GetFrames();
		return frames[1] or true;
	end);

	SmartNavigation_RegisterOutgoingDirNavCallback(commodityButton, SMART_NAV_INPUT_DIRECTION.RIGHT, function()
		SmartNavigation:EnterFocusGroup(AUCTION_HOUSE_FOCUS_GROUP.COMMODITY_SELL_LIST, nil, SmartNavigation:GetCurrentButton(), commoditySellScrollBox);
	end);

	SmartNavigation_AddJumpNavigationOverride(commodityButton, SMART_NAV_INPUT_DIRECTION.DOWN, function()
		return self.CommoditiesSellFrame.QuantityInput:IsShown() and quantityInput or goldInput;
	end);

	SmartNavigation_AddJumpNavigationOverride(goldInput, SMART_NAV_INPUT_DIRECTION.UP, function()
		return self.CommoditiesSellFrame.QuantityInput:IsShown() and quantityInput or commodityButton;
	end);

	SmartNavigation_AddJumpNavigationOverride(quantityInput, SMART_NAV_INPUT_DIRECTION.UP, commodityButton);
	SmartNavigation_AddBidirectionalJumpNavigationOverride(quantityInput, SMART_NAV_INPUT_DIRECTION.RIGHT, maxQuantity);
	SmartNavigation_AddJumpNavigationOverride(silverInput, SMART_NAV_INPUT_DIRECTION.DOWN, durationDropdown);
	SmartNavigation_AddJumpNavigationOverride(silverInput, SMART_NAV_INPUT_DIRECTION.LEFT, goldInput);
	SmartNavigation_AddJumpNavigationOverride(copperInput, SMART_NAV_INPUT_DIRECTION.DOWN, durationDropdown);

	SmartNavigation_MarkFrameIgnored(self.CommoditiesSellFrame.PostButton);
	SmartNavigation_MarkFrameIgnored(self.CommoditiesSellFrame.Overlay);
	SmartNavigation_MarkFrameIgnored(self.CommoditiesSellFrame.ItemDisplay, true);
end

function AuctionHouseFrameMixin:SetUpSearch()
	local searchBox = self.SearchBar.SearchBox;

	local function ClearText()
		searchBox:SetText("");
		searchBox:SetFocus();
	end

	local function HasText()
		return searchBox:GetText() ~= "";
	end

	local function ClearSearchFocus()
		searchBox:ClearFocus();
	end

	local function Search()
		self.SearchBar.SearchButton:Click();
	end

	local clear = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_LEFT, ClearText, NARRATION_OBJECT_CLEAR_BUTTON);
	clear:AddCondition(HasText);

	local back = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_RIGHT, ClearSearchFocus, BACK);

	local unfocusSearch = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_MENU_LEFT, ClearSearchFocus, nil);
	unfocusSearch:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.NEVER);

	local search = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_BOTTOM, Search, SEARCH);
	search:AddCondition(HasText);

	local searchBoxFooter = GamepadSharedUtility.CreatePromptedBindingFooter(searchBox, "SocialUISearchBoxFooter");
	searchBoxFooter:AddPromptedBinding(search);
	searchBoxFooter:AddPromptedBinding(clear);
	searchBoxFooter:AddPromptedBinding(back);
	searchBoxFooter:AddPromptedBinding(unfocusSearch);
	searchBoxFooter:Finalize();
	searchBoxFooter.inputLegend:SetFrameStrata("HIGH");

	local function OnSearchBoxFocusGained()
		GamepadMode.FrameControlsManager:SuspendFrame();
		GamepadMode.FrameControlsManager:FrameShown(searchBox);
		searchBoxFooter:ShowAndActivateBindings();
	end

	local function OnSearchBoxFocusLost()
		searchBoxFooter:HideAndDeactivateBindings();
		GamepadMode.FrameControlsManager:FrameHidden(searchBox);
		GamepadMode.FrameControlsManager:UnsuspendFrame();
	end

	local function OnTextChanged()
		searchBoxFooter:Refresh();
	end

	SmartNavigation_MarkFrameIgnored(searchBox.clearButton);
	searchBox:HookScript("OnEditFocusGained", OnSearchBoxFocusGained);
	searchBox:HookScript("OnEditFocusLost", OnSearchBoxFocusLost);
	searchBox:HookScript("OnTextChanged", OnTextChanged);
end

function AuctionHouseFrameMixin:SetUpFilterReset()
	local function ResetFilters()
		local filterButton = self.SearchBar.FilterButton;
		local menu = filterButton.menu;
		local focusedButton = SmartNavigation:GetCurrentButton();

		filterButton:Reset();
		menu:ReinitializeAll();
		self.SearchBar:UpdateClearFiltersButton();

		if focusedButton and focusedButton:IsShown() then
			SmartNavigation:SelectButton(focusedButton, true);
		end
	end

	local function CanResetFilters()
		return self.SearchBar.FilterButton.ClearFiltersButton:IsShown();
	end

	self.resetFilters = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_RIGHT_PRESS, ResetFilters, RESET);
	self.resetFilters:AddCondition(CanResetFilters);
end

local function FocusAdjacentNumericInput(owner, inputBoxes, currentInput, direction)
	local index = tIndexOf(inputBoxes, currentInput);
	if not index then
		return;
	end

	local targetInput = inputBoxes[index + direction];
	if targetInput and targetInput:IsVisible() and targetInput:IsEnabled() then
		SmartNavigation:SetTargetButtonForFrame(owner, targetInput);
		targetInput:SetFocus();
	end
end

local function AddNumericInputHoldBindings(bindings, inputBoxes, adjustValueFxn)
	local activeDirection;
	local repeatTimer;

	local function StopRepeating()
		if repeatTimer then
			repeatTimer:Cancel();
			repeatTimer = nil;
		end
		activeDirection = nil;
	end

	local function StartRepeating(direction)
		local Adjust = GenerateFlatClosure(adjustValueFxn, direction);

		repeatTimer = C_Timer.NewTimer(0.4, function()
			repeatTimer = C_Timer.NewTicker(0.2, Adjust);
			Adjust();
		end);

		Adjust();
	end

	local function HandleInput(direction, down)
		if down then
			StopRepeating();
			activeDirection = direction;
			StartRepeating(direction);
		elseif activeDirection == direction then
			StopRepeating();
		end
	end

	bindings:AddFunctionBinding(GAMEPAD_DPAD_TOP, GenerateClosure(HandleInput, 1), GAMEPAD_BUTTON_ANY_DOWN_OR_UP, GenerateClosure(HandleInput, 1, false));
	bindings:AddFunctionBinding(GAMEPAD_DPAD_BOTTOM, GenerateClosure(HandleInput, -1), GAMEPAD_BUTTON_ANY_DOWN_OR_UP, GenerateClosure(HandleInput, -1, false));

	for _, inputBox in ipairs(inputBoxes) do
		inputBox:HookScript("OnEditFocusLost", StopRepeating);
		inputBox:HookScript("OnHide", StopRepeating);
	end
end

function AuctionHouseFrameMixin:SetUpGamepadNumericInput(inputBox, inputIcon, bindingGroupName, minValue, maxValue, inputBoxes)
	local function NotifyInputChanged(targetInput)
		local inputChangedCallback = targetInput.GetInputChangedCallback and targetInput:GetInputChangedCallback();
		if inputChangedCallback then
			inputChangedCallback();
		end
	end

	local function SetInputValue(targetInput, value)
		targetInput:SetNumber(value);
		NotifyInputChanged(targetInput);
	end

	if not self.numericInputFooter then
		local function Confirm()
			if self.activeNumericInputBox then
				self.activeNumericInputBox:ClearFocus();
			end
		end

		local function CanReset()
			return self.activeNumericInputBox and self.activeNumericInputStartText ~= nil
				and self.activeNumericInputBox:GetText() ~= self.activeNumericInputStartText;
		end

		local function Reset()
			local activeInput = self.activeNumericInputBox;
			local startingText = self.activeNumericInputStartText;
			if activeInput and startingText ~= nil then
				if CanReset() then
					activeInput:SetText(startingText);
					NotifyInputChanged(activeInput);
				else
					Confirm();
				end
			end
		end

		local confirm = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_BOTTOM, Confirm, FRAME_ACTION_CONFIRM);
		local reset = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_RIGHT, Reset, RESET);
		reset:SetLabelFunction(function()
			return CanReset() and RESET or FRAME_ACTION_BACK;
		end);

		self.numericInputFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self, "AuctionHouseNumericInputFooter");
		self.numericInputFooter:AddPromptedBinding(confirm);
		self.numericInputFooter:AddPromptedBinding(reset);
		self.numericInputFooter:Finalize();
	end

	local function GetMaxValue()
		return type(maxValue) == "function" and maxValue() or maxValue;
	end

	local function AdjustValue(delta)
		local value = inputBox:GetNumber();
		SetInputValue(inputBox, Clamp(value + delta, minValue, GetMaxValue()));
	end

	local bindings = GamepadMode.CreateBindingGroup(bindingGroupName);
	AddNumericInputHoldBindings(bindings, { inputBox }, AdjustValue);
	if inputBoxes then
		local function NavigateLeft()
			local direction = -1;
			FocusAdjacentNumericInput(self, inputBoxes, inputBox, direction);
		end

		local function NavigateRight()
			local direction = 1;
			FocusAdjacentNumericInput(self, inputBoxes, inputBox, direction);
		end

		bindings:AddFunctionBinding(GAMEPAD_DPAD_LEFT, NavigateLeft);
		bindings:AddFunctionBinding(GAMEPAD_DPAD_RIGHT, NavigateRight);
	end

	local function OnEditFocusGained()
		-- Numeric editing temporarily owns D-pad input and replaces the current footer.
		SmartNavigation:DeactivateBinding();

		if self.activeFooter then
			self.activeFooter:HideAndDeactivateBindings();
		end

		self.activeNumericInputBox = inputBox;
		self.activeNumericInputStartText = inputBox:GetText();
		GamepadMode.ActivateBindingGroup(bindings);
		self.numericInputFooter:ShowAndActivateBindings();
		inputIcon:Show();
	end

	local function OnEditFocusLost()
		self.numericInputFooter:HideAndDeactivateBindings();
		GamepadMode.DeactivateBindingGroup(bindings);
		inputIcon:Hide();

		if self.activeNumericInputBox == inputBox then
			self.activeNumericInputBox = nil;
			self.activeNumericInputStartText = nil;
		end

		if GamepadMode.FrameControlsManager:GetActiveFrame() == self then
			SmartNavigation:ActivateBinding();

			if self.activeFooter then
				self.activeFooter:ShowAndActivateBindings();
			end
		end
	end

	inputBox:HookScript("OnEditFocusGained", OnEditFocusGained);
	inputBox:HookScript("OnEditFocusLost", OnEditFocusLost);
	inputBox:HookScript("OnTextChanged", function()
		if self.activeNumericInputBox == inputBox then
			self.numericInputFooter:Refresh();
		end
	end);
end

function AuctionHouseFrameMixin:SetupGamepadLevelRangeInput(levelRangeFrame, menu)
	local minLevelInput = levelRangeFrame.MinLevel;
	local maxLevelInput = levelRangeFrame.MaxLevel;
	local levelInputs = { minLevelInput, maxLevelInput };
	levelRangeFrame.gamepadMenu = menu;
	menu.auctionHouseLevelRangeFrame = levelRangeFrame;

	if menu.footer and not menu.resetFiltersBinding then
		menu.footer:AddPromptedBinding(self.resetFilters);
		menu.resetFiltersBinding = self.resetFilters;
		menu.footer:Finalize();
	end

	if not levelRangeFrame.gamepadQuantityInputIcon then
		local icon = CreateFrame("Frame", nil, levelRangeFrame, "InputIconTextureFrameTemplate");
		icon:SetInputKey(GAMEPAD_DPAD_VERTICAL);
		icon:SetSize(22, 22);
		icon:SetPoint("LEFT", maxLevelInput, "RIGHT", 3, 0);
		icon:Hide();
		levelRangeFrame.gamepadQuantityInputIcon = icon;
	end

	if not menu.auctionHouseLevelRangeFooter then
		local function ClearLevel()
			local levelFrame = menu.auctionHouseLevelRangeFrame;
			local activeInput = levelFrame.gamepadActiveLevelInput;
			if activeInput then
				if activeInput:GetText() == "" then
					activeInput:ClearFocus();
				else
					activeInput:SetText("");
				end
			end
		end

		local function ConfirmLevel()
			local activeInput = menu.auctionHouseLevelRangeFrame.gamepadActiveLevelInput;
			if activeInput then
				activeInput:ClearFocus();
			end
		end

		local clearLevel = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_RIGHT, ClearLevel, CLEAR);
		local confirmLevel = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_BOTTOM, ConfirmLevel, FRAME_ACTION_CONFIRM);

		menu.auctionHouseLevelRangeFooter = GamepadSharedUtility.CreatePromptedBindingFooter(menu, "AuctionHouseLevelRangeInputFooter");
		menu.auctionHouseLevelRangeFooter:AddPromptedBinding(clearLevel);
		menu.auctionHouseLevelRangeFooter:AddPromptedBinding(confirmLevel);
		menu.auctionHouseLevelRangeFooter:Finalize();
	end

	if not levelRangeFrame.gamepadLevelRangeBindings then
		local function AdjustLevel(direction)
			local activeInput = levelRangeFrame.gamepadActiveLevelInput;
			if not activeInput then
				return;
			end

			local level = activeInput:GetNumber() + direction;
			local maxLevel = GetMaxLevelForPlayerExpansion();

			if direction > 0 and level > maxLevel then
				level = 1;
			elseif direction < 0 and level < 1 then
				level = maxLevel;
			end
			activeInput:SetNumber(level);
		end

		local function NavigateLeft()
			local direction = -1;
			FocusAdjacentNumericInput(levelRangeFrame.gamepadMenu, levelInputs, levelRangeFrame.gamepadActiveLevelInput, direction);
		end

		local function NavigateRight()
			local direction = 1;
			FocusAdjacentNumericInput(levelRangeFrame.gamepadMenu, levelInputs, levelRangeFrame.gamepadActiveLevelInput, direction);
		end

		local bindings = GamepadMode.CreateBindingGroup("AuctionHouseFilterLevelRangeBindings");
		AddNumericInputHoldBindings(bindings, levelInputs, AdjustLevel);
		bindings:AddFunctionBinding(GAMEPAD_DPAD_LEFT, NavigateLeft);
		bindings:AddFunctionBinding(GAMEPAD_DPAD_RIGHT, NavigateRight);
		levelRangeFrame.gamepadLevelRangeBindings = bindings;

		local function OnLevelInputFocusGained(input)
			if input == maxLevelInput and input:GetNumber() == 0 then
				local playerLevel = UnitLevel("player");
				local maxLevel = GetMaxLevelForPlayerExpansion();
				input:SetNumber(Clamp(playerLevel, 1, maxLevel));
			end

			levelRangeFrame.gamepadActiveLevelInput = input;
			local activeMenu = levelRangeFrame.gamepadMenu;
			activeMenu.footer:HideAndDeactivateBindings();
			SmartNavigation:DeactivateBinding();
			GamepadMode.ActivateBindingGroup(bindings);
			activeMenu.auctionHouseLevelRangeFooter:ShowAndActivateBindings();
			levelRangeFrame.gamepadQuantityInputIcon:Show();
		end

		local function OnLevelInputFocusLost(input)
			local activeMenu = levelRangeFrame.gamepadMenu;
			activeMenu.auctionHouseLevelRangeFooter:HideAndDeactivateBindings();
			GamepadMode.DeactivateBindingGroup(bindings);
			levelRangeFrame.gamepadQuantityInputIcon:Hide();
			if levelRangeFrame.gamepadActiveLevelInput == input then
				levelRangeFrame.gamepadActiveLevelInput = nil;
			end

			if GamepadMode.FrameControlsManager:GetActiveFrame() == activeMenu then
				SmartNavigation:ActivateBinding();
				activeMenu.footer:ShowAndActivateBindings();
			end
		end

		for _, input in ipairs(levelInputs) do
			local cursorAnchor = CreateAnchor("RIGHT", input, "LEFT", -3, 0);
			SmartNavigation_SetCustomCursorAnchorPointForFrame(input, cursorAnchor);

			input:HookScript("OnEditFocusGained", function()
				OnLevelInputFocusGained(input);
			end);
			input:HookScript("OnEditFocusLost", function()
				OnLevelInputFocusLost(input);
			end);
		end
	end

	SmartNavigation_MarkFrameIgnored(levelRangeFrame, true);
end

function AuctionHouseFrameMixin:SetUpSellFrameInputBoxes(sellFrame, bindingPrefix)
	local quantityInput = sellFrame.QuantityInput;

	self:SetUpGamepadNumericInput(quantityInput.InputBox,
		quantityInput.QuantityInputIcon,
		bindingPrefix .. "QuantityInputBindings",
		1,
		GenerateClosure(sellFrame.GetMaxQuantity, sellFrame)
	);

	local priceInput = sellFrame.PriceInput;
	local moneyInput = priceInput.MoneyInputFrame;
	local moneyInputs = { moneyInput.GoldBox, moneyInput.SilverBox, moneyInput.CopperBox };

	self:SetUpGamepadNumericInput(moneyInput.GoldBox,
		priceInput.QuantityInputIcon,
		bindingPrefix .. "GoldInputBindings",
		0,
		9999999,
		moneyInputs
	);

	self:SetUpGamepadNumericInput(moneyInput.SilverBox,
		priceInput.QuantityInputIcon,
		bindingPrefix .. "SilverInputBindings",
		0,
		99,
		moneyInputs
	);

	self:SetUpGamepadNumericInput(moneyInput.CopperBox,
		priceInput.QuantityInputIcon,
		bindingPrefix .. "CopperInputBindings",
		0,
		99,
		moneyInputs
	);

	local secondaryPriceInput = sellFrame.SecondaryPriceInput;
	if secondaryPriceInput then
		local secondaryMoneyInput = secondaryPriceInput.MoneyInputFrame;
		local secondaryMoneyInputs = { secondaryMoneyInput.GoldBox, secondaryMoneyInput.SilverBox, secondaryMoneyInput.CopperBox };

		self:SetUpGamepadNumericInput(secondaryMoneyInput.GoldBox,
			secondaryPriceInput.QuantityInputIcon,
			bindingPrefix .. "SecondaryGoldInputBindings",
			0,
			9999999,
			secondaryMoneyInputs
		);

		self:SetUpGamepadNumericInput(secondaryMoneyInput.SilverBox,
			secondaryPriceInput.QuantityInputIcon,
			bindingPrefix .. "SecondarySilverInputBindings",
			0,
			99,
			secondaryMoneyInputs
		);

		self:SetUpGamepadNumericInput(secondaryMoneyInput.CopperBox,
			secondaryPriceInput.QuantityInputIcon,
			bindingPrefix .. "SecondaryCopperInputBindings",
			0,
			99,
			secondaryMoneyInputs
		);
	end
end

function AuctionHouseFrameMixin:SetUpCommodityBuyInputBox()
	local buyDisplay = self.CommoditiesBuyFrame.BuyDisplay;
	local quantityInput = buyDisplay.QuantityInput;

	self:SetUpGamepadNumericInput(quantityInput.InputBox,
		quantityInput.QuantityInputIcon,
		"AuctionHouseCommoditySellQuantityInputBindings",
		1,
		GenerateClosure(buyDisplay.GetMaxQuantity, buyDisplay)
	);
end

function AuctionHouseFrameMixin:AddSearchAndFilterBindings(footer)
	local function SetSearchFocus()
		self.SearchBar.SearchBox:SetFocus();
	end

	local function CanSetSearchFocus()
		return self.SearchBar.SearchBox:IsVisible();
	end

	local function OpenFilter()
		self.SearchBar.FilterButton:OpenMenu();
	end

	local function CanOpenFilter()
		return self.SearchBar.FilterButton:IsVisible();
	end

	local focusSearch = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_MENU_LEFT, SetSearchFocus, nil);
	focusSearch:SetCustomPromptFrame(self.SearchBar.SearchBoxIcon);
	focusSearch:AddCondition(CanSetSearchFocus);

	local openFilter = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_MENU_RIGHT, OpenFilter, nil);
	openFilter:SetCustomPromptFrame(self.SearchBar.DropdownIcon);
	openFilter:AddCondition(CanOpenFilter);

	footer:AddPromptedBinding(focusSearch);
	footer:AddPromptedBinding(openFilter);
end

function AuctionHouseFrameMixin:SetUpCatgoriesFooter()
	local function SearchAuctions()
		self.SearchBar.SearchButton:Click();
	end

	local function Back()
		self.CloseButton:Click();
	end

	local searchAuctions = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_LEFT, SearchAuctions, SEARCH);

	self.categoriesFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self);
	self:AddSearchAndFilterBindings(self.categoriesFooter);
	self.categoriesFooter:AddPromptedBinding(searchAuctions);
	self.categoriesFooter:AddStandardBackPrompt(FRAME_ACTION_CLOSE);
	self.categoriesFooter:AddStandardSelectPrompt();
	self.categoriesFooter:Finalize();
end

function AuctionHouseFrameMixin:SetUpBrowseFooter()
	local function Back()
		self.CloseButton:Click();
	end

	local function More()
		local button = SmartNavigation:GetCurrentButton();
		button:Click("RightButton");
	end

	local openContextMenu = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_TOP, More, CONTEXT_ACTION_LABEL_MORE_ACTIONS);
	openContextMenu:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	openContextMenu:AddButtonContext("ButtonContext_ItemListLine");

	self.browseFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self);
	self:AddSearchAndFilterBindings(self.browseFooter);
	self.browseFooter:AddPromptedBinding(openContextMenu);
	self.browseFooter:AddStandardBackPrompt(FRAME_ACTION_CLOSE);
	self.browseFooter:AddStandardSelectPrompt();
	self.browseFooter:Finalize();
end

function AuctionHouseFrameMixin:SetUpItemBuyFooter()
	local function Back()
		self.returnToBrowseOnNextBuyFocus = true;
		self.ItemBuyFrame.BackButton:Click();
	end

	local function More()
		local button = SmartNavigation:GetCurrentButton();
		self:OpenItemBuyListLineContextMenu(button);
	end

	local function CanBid()
		return self.ItemBuyFrame.BidFrame.BidButton:IsEnabled();
	end

	local function Bid()
		if CanBid() then
			self.ItemBuyFrame.BidFrame.BidButton:Click();
		end
	end

	local function CanSelectOrBid()
		return SmartNavigation_IsCurrentButtonClickable() or CanBid();
	end

	local function CanBuyout()
		return self.ItemBuyFrame.BuyoutFrame.BuyoutButton:IsEnabled();
	end

	local function Buyout()
		self.ItemBuyFrame.BuyoutFrame.BuyoutButton:Click();
	end

	local function Refresh()
		self.ItemBuyFrame.ItemList.RefreshFrame.RefreshButton:Click();
	end

	local back = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_RIGHT, Back, FRAME_ACTION_BACK);

	local openContextMenu = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_TOP, More, CONTEXT_ACTION_LABEL_MORE_ACTIONS);
	openContextMenu:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	openContextMenu:AddButtonContext("ButtonContext_ItemListLine");

	local holdTime = 0.5;
	local bid = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_BOTTOM, holdTime, nil, nil, BID);
	bid:AddCondition(CanBid);

	local bidIcon = GamepadMode.AddGamepadIconToButton(self.ItemBuyFrame.BidFrame.BidButton, GAMEPAD_FACE_BOTTOM, { isHoldAction = true });
	local bidIconBinding = bid:AddCustomPromptBinding({
		conditions = { CanSelectOrBid },
		frame = bidIcon,
		visibilityType = function()
			return CanBid() and PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE
				or PromptedBindingMixin.VISIBILITY_TYPE.NEVER;
		end,
	});
	bid:AddCustomPromptHoldFunction(bidIconBinding, {
		holdTime = holdTime,
		onTap = GenerateClosure(SmartNavigation.Click, SmartNavigation),
		onHeld = Bid,
	});

	local buyout = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_LEFT, holdTime, nil, Buyout, BUYOUT);
	buyout:AddCondition(CanBuyout);

	local buyoutIcon = GamepadMode.AddGamepadIconToButton(self.ItemBuyFrame.BuyoutFrame.BuyoutButton, GAMEPAD_FACE_LEFT, { isHoldAction = true });
	local buyoutIconBinding = buyout:AddCustomPromptBinding({
		conditions = { CanBuyout },
		frame = buyoutIcon,
		visibilityType = PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE,
	});
	buyout:AddCustomPromptHoldFunction(buyoutIconBinding, { holdTime = holdTime });

	local refresh = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_RIGHT_PRESS, Refresh, REFRESH);

	self.itemBuyFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self);
	self:AddSearchAndFilterBindings(self.itemBuyFooter);
	self.itemBuyFooter:AddPromptedBinding(openContextMenu);
	self.itemBuyFooter:AddPromptedBinding(bid);
	self.itemBuyFooter:AddPromptedBinding(buyout);
	self.itemBuyFooter:AddPromptedBinding(refresh);
	self.itemBuyFooter:AddPromptedBinding(back);
	self.itemBuyFooter:AddStandardSelectPrompt();
	self.itemBuyFooter:Finalize();

	hooksecurefunc(self.ItemBuyFrame.ItemList, "SetSelectedEntry", function()
		self.itemBuyFooter:Refresh();
	end);
end

function AuctionHouseFrameMixin:SetUpCommodityBuyFooter()
	local function Back()
		self.returnToBrowseOnNextBuyFocus = true;
		self.CommoditiesBuyFrame.BackButton:Click();
	end

	local function More()
		local button = SmartNavigation:GetCurrentButton();
		self:OpenCommodityBuyListLineContextMenu(button);
	end

	local function CanBuy()
		return self.CommoditiesBuyFrame.BuyDisplay.BuyButton:IsEnabled();
	end

	local function Buy()
		self.CommoditiesBuyFrame.BuyDisplay.BuyButton:Click();
	end

	local function Refresh()
		self.CommoditiesBuyFrame.ItemList.RefreshFrame.RefreshButton:Click();
	end

	local back = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_RIGHT, Back, FRAME_ACTION_BACK);

	local openContextMenu = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_TOP, More, CONTEXT_ACTION_LABEL_MORE_ACTIONS);
	openContextMenu:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	openContextMenu:AddButtonContext("ButtonContext_ItemListLine");

	local holdTime = 0.5;
	local buy = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_LEFT, holdTime, nil, Buy, AUCTION_HOUSE_BUY_BUTTON);
	buy:AddCondition(CanBuy);

	local buyIcon = GamepadMode.AddGamepadIconToButton(self.CommoditiesBuyFrame.BuyDisplay.BuyButton, GAMEPAD_FACE_LEFT, { isHoldAction = true });
	local buyIconBinding = buy:AddCustomPromptBinding({
		conditions = { CanBuy },
		frame = buyIcon,
		visibilityType = PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE,
	});
	buy:AddCustomPromptHoldFunction(buyIconBinding, { holdTime = holdTime });

	local refresh = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_RIGHT_PRESS, Refresh, REFRESH);

	self.commodityBuyFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self);
	self:AddSearchAndFilterBindings(self.commodityBuyFooter);
	self.commodityBuyFooter:AddPromptedBinding(openContextMenu);
	self.commodityBuyFooter:AddPromptedBinding(buy);
	self.commodityBuyFooter:AddPromptedBinding(refresh);
	self.commodityBuyFooter:AddPromptedBinding(back);
	self.commodityBuyFooter:AddStandardSelectPrompt();
	self.commodityBuyFooter:Finalize();
end

function AuctionHouseFrameMixin:SetUpSellFooter()
	local function IsItemPickerButtonFocused()
		local currentButton = SmartNavigation:GetCurrentButton();
		return currentButton == self.ItemSellFrame.ItemDisplay.ItemButton
			or currentButton == self.CommoditiesSellFrame.ItemDisplay.ItemButton;
	end

	local function Select()
		if IsItemPickerButtonFocused() and not C_Cursor.GetCursorItem() then
			self:ShowItemPicker();
			return;
		end

		SmartNavigation:Click();
	end
	
	local function CanCreateAuction()
		if self.displayMode == AuctionHouseFrameDisplayMode.ItemSell then
			return self.ItemSellFrame.PostButton:IsEnabled();
		elseif self.displayMode == AuctionHouseFrameDisplayMode.CommoditiesSell then
			return self.CommoditiesSellFrame.PostButton:IsEnabled();
		end
	end

	local function CreateAuction()
		if self.displayMode == AuctionHouseFrameDisplayMode.ItemSell then
			self.ItemSellFrame.PostButton:Click();
		elseif self.displayMode == AuctionHouseFrameDisplayMode.CommoditiesSell then
			self.CommoditiesSellFrame.PostButton:Click();
		end
	end

	local function Refresh()
		if self.displayMode == AuctionHouseFrameDisplayMode.ItemSell then
			self.ItemSellList.RefreshFrame.RefreshButton:Click();
		elseif self.displayMode == AuctionHouseFrameDisplayMode.CommoditiesSell then
			self.CommoditiesSellList.RefreshFrame.RefreshButton:Click();
		end
	end

	local select = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_BOTTOM, Select, ACTION_LABEL_SELECT);
	select:SetLabelFunction(function()
		if IsItemPickerButtonFocused() then
			return AUCTION_HOUSE_ITEM_PICKER_SELECT_ITEM;
		end

		return ACTION_LABEL_SELECT;
	end);

	local holdTime = 0.5;
	local createAuction = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_LEFT, holdTime, nil, CreateAuction, CREATE_AUCTION);
	createAuction:AddCondition(CanCreateAuction);

	local itemIcon = GamepadMode.AddGamepadIconToButton(self.ItemSellFrame.PostButton, GAMEPAD_FACE_LEFT, { isHoldAction = true });
	local itemIconBinding = createAuction:AddCustomPromptBinding({
		conditions = { CanCreateAuction },
		frame = itemIcon,
		visibilityType = PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE,
	});

	local commodityIcon = GamepadMode.AddGamepadIconToButton(self.CommoditiesSellFrame.PostButton, GAMEPAD_FACE_LEFT, { isHoldAction = true });
	local commodityIconBinding = createAuction:AddCustomPromptBinding({
		conditions = { CanCreateAuction },
		frame = commodityIcon,
		visibilityType = PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE,
	});

	createAuction:AddCustomPromptHoldFunction(itemIconBinding, { holdTime = holdTime });
	createAuction:AddCustomPromptHoldFunction(commodityIconBinding, { holdTime = holdTime });

	local refresh = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_RIGHT_PRESS, Refresh, REFRESH);

	self.sellFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self);
	self.sellFooter:AddPromptedBinding(select);
	self.sellFooter:AddPromptedBinding(createAuction);
	self.sellFooter:AddPromptedBinding(refresh);
	self.sellFooter:AddStandardBackPrompt(FRAME_ACTION_CLOSE);
	self.sellFooter:Finalize();
end

function AuctionHouseFrameMixin:SetUpAuctionsFooter()
	local function More()
		local button = SmartNavigation:GetCurrentButton();
		self:OpenAuctionsListLineContextMenu(button);
	end

	local function CanCancelAuction()
		return self.AuctionsFrame.CancelAuctionButton:IsEnabled();
	end

	local function CancelAuction()
		self.AuctionsFrame.CancelAuctionButton:Click();
	end

	local function Refresh()
		local refreshButton;
		if self.AuctionsFrame.AllAuctionsList:IsVisible() then
			refreshButton = self.AuctionsFrame.AllAuctionsList.RefreshFrame.RefreshButton;
		elseif self.AuctionsFrame.ItemList:IsVisible() then
			refreshButton = self.AuctionsFrame.ItemList.RefreshFrame.RefreshButton;
		elseif self.AuctionsFrame.CommoditiesList:IsVisible() then
			refreshButton = self.AuctionsFrame.CommoditiesList.RefreshFrame.RefreshButton;
		end

		refreshButton:Click();
	end

	local holdTime = 0.5;
	local cancelAuction = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_LEFT, holdTime, nil, CancelAuction, CANCEL_AUCTION);
	cancelAuction:AddCondition(CanCancelAuction);

	local cancelIcon = GamepadMode.AddGamepadIconToButton(self.AuctionsFrame.CancelAuctionButton, GAMEPAD_FACE_LEFT, { isHoldAction = true });
	local cancelIconBinding = cancelAuction:AddCustomPromptBinding({
		conditions = { CanCancelAuction },
		frame = cancelIcon,
		visibilityType = PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE,
	});
	cancelAuction:AddCustomPromptHoldFunction(cancelIconBinding, { holdTime = holdTime });

	local refresh = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_RIGHT_PRESS, Refresh, REFRESH);

	local openContextMenu = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_TOP, More, CONTEXT_ACTION_LABEL_MORE_ACTIONS);
	openContextMenu:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	openContextMenu:AddButtonContext("ButtonContext_ItemListLine");

	self.auctionsFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self);
	self.auctionsFooter:AddPromptedBinding(cancelAuction);
	self.auctionsFooter:AddPromptedBinding(refresh);
	self.auctionsFooter:AddPromptedBinding(openContextMenu);
	self.auctionsFooter:AddStandardBackPrompt(FRAME_ACTION_CLOSE);
	self.auctionsFooter:AddStandardSelectPrompt();
	self.auctionsFooter:Finalize();
end

function AuctionHouseFrameMixin:SetUpBidsFooter()
	local function More()
		local button = SmartNavigation:GetCurrentButton();
		self:OpenAuctionsListLineContextMenu(button);
	end

	local function Refresh()
		if self.AuctionsFrame.BidsList:IsVisible() then
			self.AuctionsFrame.BidsList.RefreshFrame.RefreshButton:Click();
		elseif self.AuctionsFrame.ItemList:IsVisible() then
			self.AuctionsFrame.ItemList.RefreshFrame.RefreshButton:Click();
		end
	end

	local function CanBid()
		return self.AuctionsFrame.BidFrame.BidButton:IsEnabled();
	end

	local function Bid()
		self.AuctionsFrame.BidFrame.BidButton:Click();
	end

	local function CanBuyout()
		return self.AuctionsFrame.BuyoutFrame.BuyoutButton:IsEnabled();
	end

	local function Buyout()
		self.AuctionsFrame.BuyoutFrame.BuyoutButton:Click();
	end

	local holdTime = 0.5;
	local bid = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_BOTTOM, holdTime, GenerateClosure(SmartNavigation.Click, SmartNavigation), Bid, BID);

	local bidIcon = GamepadMode.AddGamepadIconToButton(self.AuctionsFrame.BidFrame.BidButton, GAMEPAD_FACE_BOTTOM, { isHoldAction = true });
	local bidIconBinding = bid:AddCustomPromptBinding({
		conditions = { CanBid },
		frame = bidIcon,
		visibilityType = PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE,
	});
	bid:AddCustomPromptHoldFunction(bidIconBinding, { holdTime = holdTime });

	local buyout = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_LEFT, holdTime, nil, Buyout, BUYOUT);
	buyout:AddCondition(CanBuyout);

	local buyoutIcon = GamepadMode.AddGamepadIconToButton(self.AuctionsFrame.BuyoutFrame.BuyoutButton, GAMEPAD_FACE_LEFT, { isHoldAction = true });
	local buyoutIconBinding = buyout:AddCustomPromptBinding({
		conditions = { CanBuyout },
		frame = buyoutIcon,
		visibilityType = PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE,
	});
	buyout:AddCustomPromptHoldFunction(buyoutIconBinding, { holdTime = holdTime });

	local refresh = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_RIGHT_PRESS, Refresh, REFRESH);

	local openContextMenu = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_TOP, More, CONTEXT_ACTION_LABEL_MORE_ACTIONS);
	openContextMenu:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	openContextMenu:AddButtonContext("ButtonContext_ItemListLine");

	self.bidsFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self);
	self.bidsFooter:AddPromptedBinding(refresh);
	self.bidsFooter:AddPromptedBinding(bid);
	self.bidsFooter:AddPromptedBinding(buyout);
	self.bidsFooter:AddPromptedBinding(openContextMenu);
	self.bidsFooter:AddStandardBackPrompt(FRAME_ACTION_CLOSE);
	self.bidsFooter:AddStandardSelectPrompt();
	self.bidsFooter:Finalize();
end

function AuctionHouseFrameMixin:SetUpTokenFooter()
	self.tokenFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self);
	self:AddSearchAndFilterBindings(self.tokenFooter);
	self.tokenFooter:AddStandardBackPrompt(FRAME_ACTION_CLOSE);
	self.tokenFooter:AddStandardSelectPrompt();
	self.tokenFooter:Finalize();
end

function AuctionHouseFrameMixin:SetUpFooters()
	self:SetUpCatgoriesFooter();
	self:SetUpBrowseFooter();
	self:SetUpItemBuyFooter();
	self:SetUpCommodityBuyFooter();
	self:SetUpSellFooter();
	self:SetUpAuctionsFooter();
	self:SetUpBidsFooter();
	self:SetUpTokenFooter();
end

function AuctionHouseFrameMixin:SetUpGamepadIgnoredFrames()
	SmartNavigation_MarkFrameIgnored(self.ItemBuyFrame.BidFrame.BidButton);
	SmartNavigation_MarkFrameIgnored(self.ItemBuyFrame.BuyoutFrame.BuyoutButton);
	SmartNavigation_MarkFrameIgnored(self.AuctionsFrame.CancelAuctionButton);
	SmartNavigation_MarkFrameIgnored(self.AuctionsFrame.BidFrame.BidButton);
	SmartNavigation_MarkFrameIgnored(self.AuctionsFrame.BuyoutFrame.BuyoutButton);
	SmartNavigation_MarkFrameIgnored(self.SearchBar.SearchButton);
	SmartNavigation_MarkFrameIgnored(self.SearchBar.FilterButton);
	SmartNavigation_MarkFrameIgnored(self.CommoditiesBuyFrame.BuyDisplay.BuyButton);
	SmartNavigation_MarkFrameIgnored(self.WoWTokenSellFrame.ItemDisplay, true);
	SmartNavigation_MarkFrameIgnored(self.WoWTokenResults.TokenDisplay, true);
end

function AuctionHouseFrameMixin:SetUpGamepad()
	self:SetUpFooters();
	self:SetUpSearch();
	self:SetUpFilterReset();
	self:SetUpGamepadIgnoredFrames();
	self.SearchBar.FilterButton:RegisterCallback(DropdownButtonMixin.Event.OnMenuOpen, function(_, filterButton)
		local menu = filterButton.menu;
		local levelRangeFrame = menu and menu.auctionHouseLevelRangeFrame;
		if levelRangeFrame then
			SmartNavigation:SetTargetButtonForFrame(menu, levelRangeFrame.MaxLevel);
		end
	end, self);
	self.SearchBar.FilterButton:RegisterCallback(DropdownButtonMixin.Event.OnMenuClose, function()
		if InputUtil.IsGamepadUIEnabled() then
			RunNextFrame(function()
				if self:IsShown() then
					self.SearchBar:StartSearch();
				end
			end);
		end
	end, self);
	self:SetUpItemSellNavigation();
	self:SetUpCommoditySellNavigation();
	self:SetUpCommodityBuyInputBox();
	self.gamepadScrollParents = {
		[AUCTION_HOUSE_FOCUS_GROUP.CATEGORIES] = self.CategoriesList,
		[AUCTION_HOUSE_FOCUS_GROUP.BROWSE] = self.BrowseResultsFrame.ItemList,
		[AUCTION_HOUSE_FOCUS_GROUP.ITEM_BUY] = self.ItemBuyFrame.ItemList,
		[AUCTION_HOUSE_FOCUS_GROUP.COMMODITIES_BUY_LIST] = self.CommoditiesBuyFrame.ItemList,
		[AUCTION_HOUSE_FOCUS_GROUP.ITEM_SELL_LIST] = self.ItemSellList,
		[AUCTION_HOUSE_FOCUS_GROUP.COMMODITY_SELL_LIST] = self.CommoditiesSellList,
		[AUCTION_HOUSE_FOCUS_GROUP.AUCTIONS_SUMMARY] = self.AuctionsFrame.SummaryList,
		[AUCTION_HOUSE_FOCUS_GROUP.ALL_AUCTIONS] = self.AuctionsFrame.AllAuctionsList,
		[AUCTION_HOUSE_FOCUS_GROUP.AUCTION_ITEMS] = self.AuctionsFrame.ItemList,
		[AUCTION_HOUSE_FOCUS_GROUP.AUCTION_COMMODITIES] = self.AuctionsFrame.CommoditiesList,
		[AUCTION_HOUSE_FOCUS_GROUP.BIDS_LIST] = self.AuctionsFrame.BidsList,
	};

	self:SetUpSellFrameInputBoxes(self.ItemSellFrame, "AuctionHouseItemSell");
	self:SetUpSellFrameInputBoxes(self.CommoditiesSellFrame, "AuctionHouseCommoditySell");

	self.TabIndicators:SetUpTabs(self.Tabs);
	hooksecurefunc(self.TabIndicators, "UpdateTabVisibility", function()
		self:UpdateGamepadTabIndex();
	end);
	self.TabIndicators:SetTabIndicatorOffset(0, -6);

	-- Separate header and scroll focus groups allow edge navigation between sorting controls and scroll results.
	self.gamepadHeaderFocusGroups = {};
	local function MarkTableFocusGroups(listFrame, scrollFocusGroupKey)
		local headerFocusGroupKey = AUCTION_HOUSE_HEADER_FOCUS_GROUPS[scrollFocusGroupKey];
		if headerFocusGroupKey and listFrame.HeaderContainer then
			SmartNavigation_MarkFrameSubSection(listFrame.ScrollBox, scrollFocusGroupKey);
			SmartNavigation_MarkFrameSubSection(listFrame.HeaderContainer, headerFocusGroupKey);
			self.gamepadHeaderFocusGroups[headerFocusGroupKey] = {
				scrollFocusGroupKey = scrollFocusGroupKey,
				scrollParent = listFrame,
			};
		else
			SmartNavigation_MarkFrameSubSection(listFrame, scrollFocusGroupKey);
		end
	end

	-- Buy frame sections
	SmartNavigation_MarkFrameSubSection(self.CategoriesList, AUCTION_HOUSE_FOCUS_GROUP.CATEGORIES);
	MarkTableFocusGroups(self.BrowseResultsFrame.ItemList, AUCTION_HOUSE_FOCUS_GROUP.BROWSE);
	MarkTableFocusGroups(self.ItemBuyFrame.ItemList, AUCTION_HOUSE_FOCUS_GROUP.ITEM_BUY);
	SmartNavigation_MarkFrameSubSection(self.CommoditiesBuyFrame.BuyDisplay, AUCTION_HOUSE_FOCUS_GROUP.COMMODITIES_BUY);
	MarkTableFocusGroups(self.CommoditiesBuyFrame.ItemList, AUCTION_HOUSE_FOCUS_GROUP.COMMODITIES_BUY_LIST);
	SmartNavigation_MarkFrameSubSection(self.WoWTokenResults, AUCTION_HOUSE_FOCUS_GROUP.WOW_TOKEN_BUY);

	-- Sell frame sections
	SmartNavigation_MarkFrameSubSection(self.ItemSellFrame, AUCTION_HOUSE_FOCUS_GROUP.ITEM_SELL);
	MarkTableFocusGroups(self.ItemSellList, AUCTION_HOUSE_FOCUS_GROUP.ITEM_SELL_LIST);
	SmartNavigation_MarkFrameSubSection(self.CommoditiesSellFrame, AUCTION_HOUSE_FOCUS_GROUP.COMMODITY_SELL);
	MarkTableFocusGroups(self.CommoditiesSellList, AUCTION_HOUSE_FOCUS_GROUP.COMMODITY_SELL_LIST);
	SmartNavigation_MarkFrameSubSection(self.WoWTokenSellFrame, AUCTION_HOUSE_FOCUS_GROUP.WOW_TOKEN_SELL);

	-- Auctions frame sections
	SmartNavigation_MarkFrameSubSection(self.AuctionsFrame.SummaryList, AUCTION_HOUSE_FOCUS_GROUP.AUCTIONS_SUMMARY);
	MarkTableFocusGroups(self.AuctionsFrame.AllAuctionsList, AUCTION_HOUSE_FOCUS_GROUP.ALL_AUCTIONS);
	MarkTableFocusGroups(self.AuctionsFrame.ItemList, AUCTION_HOUSE_FOCUS_GROUP.AUCTION_ITEMS);
	MarkTableFocusGroups(self.AuctionsFrame.CommoditiesList, AUCTION_HOUSE_FOCUS_GROUP.AUCTION_COMMODITIES);
	MarkTableFocusGroups(self.AuctionsFrame.BidsList, AUCTION_HOUSE_FOCUS_GROUP.BIDS_LIST);

	self:RegisterScrollBoxFocusCallback(self.CategoriesList.ScrollBox);
	self:RegisterScrollBoxFocusCallback(self.BrowseResultsFrame.ItemList.ScrollBox);
	self:RegisterScrollBoxFocusCallback(self.ItemBuyFrame.ItemList.ScrollBox);
	self:RegisterScrollBoxFocusCallback(self.AuctionsFrame.SummaryList.ScrollBox);
end

local function InitRefreshFrameLayout(refreshFrame, addBottomAnchor)
	refreshFrame.RefreshButton:Hide();

	local totalQuantity = refreshFrame.TotalQuantity;
	totalQuantity:ClearPoint("RIGHT");
	totalQuantity:SetPoint("RIGHT", refreshFrame.RefreshButton, "LEFT", 20, 0);

	if addBottomAnchor then
		totalQuantity:ClearPoint("BOTTOM");
		totalQuantity:SetPoint("BOTTOM", refreshFrame.RefreshButton, "BOTTOM", 0, -20);
	end
end

function AuctionHouseFrameMixin:InitBuyFrameLayout()
	-- Adjust Browse view layout
	self.SearchBar:SetHeight(35);
	self.SearchBar:ClearAllPoints();
	self.SearchBar:SetPoint("TOPLEFT", 12, -54);
	self.SearchBar:SetPoint("TOPRIGHT", -12, -54);

	-- Adjust nested elements
	self.SearchBar.FilterButton.resizeToText = false;
	self.SearchBar.FilterButton:SetSize(140, 23);
	self.SearchBar.FilterButton:ClearAllPoints();
	self.SearchBar.FilterButton:SetPoint("RIGHT", self.SearchBar, "RIGHT", -10, 0);

	self.SearchBar.SearchBox:SetSize(550, 23);
	self.SearchBar.SearchBox.Left:SetHeight(23);
	self.SearchBar.SearchBox.Middle:SetHeight(23);
	self.SearchBar.SearchBox.Right:SetHeight(23);

	self.SearchBar.FavoritesSearchButton:Hide();
	self.SearchBar.SearchButton:Hide();

	-- Setup Gamepad sepcific UI elements
	local searchBarInset = self.SearchBar.GamepadInset;
	searchBarInset:SetFrameLevel(self.SearchBar:GetFrameLevel() - 1);
	searchBarInset:Show();

	-- Adjust surrounding frames to account for layout change
	self.CategoriesList:SetHeight(self.CategoriesList:GetHeight() - 20);
	self.CategoriesList.Background:ClearAllPoints();
	self.CategoriesList.Background:SetPoint("TOPLEFT", 3, -3);
	self.CategoriesList.Background:SetPoint("BOTTOMRIGHT", self.CategoriesList.ScrollBox, "BOTTOMRIGHT");

	local itemBrowseList = self.BrowseResultsFrame.ItemList;
	itemBrowseList.Background:SetPoint("BOTTOMRIGHT", itemBrowseList.ScrollBox, "BOTTOMRIGHT");
	itemBrowseList.ResultsText:ClearPoint("TOP");

	-- Adjust Item Buy view layout
	self.ItemBuyFrame.BackButton:Hide();
	self.ItemBuyFrame.ItemList.RefreshFrame:Hide();
	self.ItemBuyFrame.BidFrame.BidAmount:Hide();

	self.ItemBuyFrame.ItemDisplay:ClearPoint("TOP");
	self.ItemBuyFrame.ItemDisplay:SetPoint("TOPLEFT", 0, -4);

	local itemBuyList = self.ItemBuyFrame.ItemList;
	itemBuyList.Background:SetPoint("BOTTOMRIGHT", itemBuyList.ScrollBox, "BOTTOMRIGHT");

	-- Adjust Commodity Buy view layout
	self.CommoditiesBuyFrame.BackButton:Hide();
	self.CommoditiesBuyFrame.ItemList.RefreshFrame:Hide();

	self.CommoditiesBuyFrame.BuyDisplay:ClearPoint("TOP");
	self.CommoditiesBuyFrame.BuyDisplay:SetPoint("TOPLEFT", 0, -4);

	local commodityBuyList = self.CommoditiesBuyFrame.ItemList;
	commodityBuyList.Background:SetPoint("BOTTOMRIGHT", commodityBuyList.ScrollBox, "BOTTOMRIGHT");

	local commodityBuyDisplay = self.CommoditiesBuyFrame.BuyDisplay;
	commodityBuyDisplay.Background:SetPoint("BOTTOMRIGHT", commodityBuyDisplay, "BOTTOMRIGHT", -3, 3);

	-- Adjust Token Buy view layout
	self.WoWTokenResults:SetPoint("TOPLEFT", self.CategoriesList, "TOPRIGHT");
end

function AuctionHouseFrameMixin:InitSellFrameLayout()
	-- Adjust Item Sell layout
	self.ItemSellFrame:ClearPoint("TOP");
	self.ItemSellFrame:SetPoint("TOP", self, "TOP", 0, -93);
	self.ItemSellFrame.spacing = 9;

	self.ItemSellFrame.CreateAuctionTabLeft:Hide();
	self.ItemSellFrame.CreateAuctionTabMiddle:Hide();
	self.ItemSellFrame.CreateAuctionTabRight:Hide();

	local itemGamepadInset = self.ItemSellFrame.GamepadInset;
	itemGamepadInset:SetFrameLevel(self.ItemSellFrame:GetFrameLevel() - 1);
	itemGamepadInset:SetPoint("BOTTOMLEFT", self.ItemSellFrame, "TOPLEFT", 8, 4);
	itemGamepadInset:SetPoint("TOPRIGHT", self.ItemSellList, "TOPRIGHT", -7, 39);
	itemGamepadInset:Show();

	self.ItemSellFrame.CreateAuctionLabel:ClearAllPoints();
	self.ItemSellFrame.CreateAuctionLabel:SetPoint("LEFT", itemGamepadInset, "LEFT", 10, -2);

	-- Adjust Commodity Sell layout
	self.CommoditiesSellFrame:ClearPoint("TOP");
	self.CommoditiesSellFrame:SetPoint("TOP", self, "TOP", 0, -93);

	self.CommoditiesSellFrame.CreateAuctionTabLeft:Hide();
	self.CommoditiesSellFrame.CreateAuctionTabMiddle:Hide();
	self.CommoditiesSellFrame.CreateAuctionTabRight:Hide();

	local commodityGamepadInset = self.CommoditiesSellFrame.GamepadInset;
	commodityGamepadInset:SetFrameLevel(self.CommoditiesSellFrame:GetFrameLevel() - 1);
	commodityGamepadInset:SetPoint("BOTTOMLEFT", self.CommoditiesSellFrame, "TOPLEFT", 8, 4);
	commodityGamepadInset:SetPoint("TOPRIGHT", self.CommoditiesSellList, "TOPRIGHT", -7, 39);
	commodityGamepadInset:Show();

	self.CommoditiesSellFrame.CreateAuctionLabel:ClearAllPoints();
	self.CommoditiesSellFrame.CreateAuctionLabel:SetPoint("LEFT", commodityGamepadInset, "LEFT", 10, -2);

	-- Adjust WoW Token Sell layout
	self.WoWTokenSellFrame:ClearPoint("TOP");
	self.WoWTokenSellFrame:SetPoint("TOP", self, "TOP", 0, -93);

	self.WoWTokenSellFrame.CreateAuctionTabLeft:Hide();
	self.WoWTokenSellFrame.CreateAuctionTabMiddle:Hide();
	self.WoWTokenSellFrame.CreateAuctionTabRight:Hide();
	self.WoWTokenSellFrame.DummyRefreshButton:Hide();

	local tokenGamepadInset = self.WoWTokenSellFrame.GamepadInset;
	tokenGamepadInset:SetFrameLevel(self.WoWTokenSellFrame:GetFrameLevel() - 1);
	tokenGamepadInset:SetPoint("BOTTOMLEFT", self.WoWTokenSellFrame, "TOPLEFT", 8, 4);
	tokenGamepadInset:SetPoint("TOPRIGHT", self.WoWTokenSellFrame.DummyItemList, "TOPRIGHT", -7, 39);
	tokenGamepadInset:Show();

	self.WoWTokenSellFrame.CreateAuctionLabel:ClearAllPoints();
	self.WoWTokenSellFrame.CreateAuctionLabel:SetPoint("LEFT", tokenGamepadInset, "LEFT", 10, -2);
	self.WoWTokenSellFrame.DummyItemList:SetPoint("TOPLEFT", self.WoWTokenSellFrame, "TOPRIGHT", 3, 0);

	-- Adjust nested elements
	local buyoutCheckButton = self.ItemSellFrame.BuyoutModeCheckButton;
	buyoutCheckButton:ClearAllPoints();
	buyoutCheckButton.layoutIndex = 15;
	buyoutCheckButton.leftPadding = 98;
	buyoutCheckButton.topPadding = 4;
	buyoutCheckButton.Text:ClearAllPoints();
	buyoutCheckButton.Text:SetPoint("RIGHT", buyoutCheckButton, "LEFT", -4, 0);
	self.ItemSellFrame:MarkDirty();

	InitRefreshFrameLayout(self.ItemSellList.RefreshFrame, false);
	InitRefreshFrameLayout(self.CommoditiesSellList.RefreshFrame, false);

	-- Adjust surrounding frames to account for layout change
	self.ItemSellFrame.Background:SetPoint("BOTTOMRIGHT", -3, 3);
	self.ItemSellList.Background:SetPoint("BOTTOMRIGHT", self.ItemSellList.ScrollBox, "BOTTOMRIGHT");
	self.CommoditiesSellFrame.Background:SetPoint("BOTTOMRIGHT", -3, 3);
	self.CommoditiesSellList.Background:SetPoint("BOTTOMRIGHT", self.CommoditiesSellList.ScrollBox, "BOTTOMRIGHT");
	self.WoWTokenSellFrame.Background:SetPoint("BOTTOMRIGHT", -3, 3);
	self.WoWTokenSellFrame.DummyItemList.Background:SetPoint("BOTTOMRIGHT", -3, 3);
end

function AuctionHouseFrameMixin:InitAuctionFrameLayout()
	self.AuctionsFrame.AuctionsTab:Hide();
	self.AuctionsFrame.BidsTab:Hide();
	self.AuctionsFrame.BidFrame.BidAmount:Hide();

	InitRefreshFrameLayout(self.AuctionsFrame.AllAuctionsList.RefreshFrame, true);
	InitRefreshFrameLayout(self.AuctionsFrame.ItemList.RefreshFrame, true);
	InitRefreshFrameLayout(self.AuctionsFrame.CommoditiesList.RefreshFrame, true);
	InitRefreshFrameLayout(self.AuctionsFrame.BidsList.RefreshFrame, true);

	self.AuctionsFrame.SummaryList:ClearPoint("TOP");
	self.AuctionsFrame.SummaryList:SetPoint("TOP", self.AuctionsFrame.AuctionsTab, "BOTTOM", 0, 21);

	self.AuctionsFrame.ItemDisplay:ClearPoint("TOP");
	self.AuctionsFrame.ItemDisplay:SetPoint("TOP", self.AuctionsFrame.AuctionsTab, "BOTTOM", 0, 21);

	self.AuctionsFrame.SummaryList.Background:SetPoint("BOTTOMRIGHT", self.AuctionsFrame.SummaryList.ScrollBox, "BOTTOMRIGHT");
	self.AuctionsFrame.AllAuctionsList.Background:SetPoint("BOTTOMRIGHT", self.AuctionsFrame.AllAuctionsList.ScrollBox, "BOTTOMRIGHT");
	self.AuctionsFrame.BidsList.Background:SetPoint("BOTTOMRIGHT", self.AuctionsFrame.BidsList.ScrollBox, "BOTTOMRIGHT");
	self.AuctionsFrame.ItemList.Background:SetPoint("BOTTOMRIGHT", self.AuctionsFrame.ItemList.ScrollBox, "BOTTOMRIGHT");
	self.AuctionsFrame.CommoditiesList.Background:SetPoint("BOTTOMRIGHT", self.AuctionsFrame.CommoditiesList.ScrollBox, "BOTTOMRIGHT");
end

function AuctionHouseFrameMixin:InitTabLayout()
	-- Convert to top tabs
	for _, tab in ipairs(self.Tabs) do
		PanelTopTabButtonMixin.InitializeTopTab(tab);
	end

	-- Reanchor to top of frame
	self.BuyTab:ClearAllPoints();
	self.BuyTab:SetPoint("BOTTOMLEFT", self.SearchBar, "TOPLEFT", 70, 0);

	-- Show gamepad specific tab
	self.BidsTab:Show();
end

function AuctionHouseFrameMixin:InitGamepad()
	self.CloseButton:Hide();

	self:InitTabLayout();
	self:InitBuyFrameLayout();
	self:InitSellFrameLayout();
	self:InitAuctionFrameLayout();
end

function AuctionHouseFrameMixin:FocusGamepad()
	SmartNavigation:RegisterCallback("SelectedButtonUpdated", self.OnGamepadFocusUpdated, self);

	if self.pendingGamepadFocusUpdate then
		SmartNavigation:RefreshButtonGroups();
		self:UpdateGamepadFocusForDisplayMode();
	end

	self.pendingGamepadFocusUpdate = nil;

	self:OnGamepadFocusUpdated();

	if self.activeFooter then
		self.activeFooter:ShowAndActivateBindings();
	end

	if self.TabIndicators:IsShown() then
		GamepadMode.ActivateBindingGroup(self.TabIndicators.bindings);
	else
		self.TabIndicators:Show();
		self:UpdateGamepadTabIndex();
	end

	SmartNavigation:RegisterCallback("HitLeftEdge", self.NavigateToPreviousFocusGroup , self);
	SmartNavigation:RegisterCallback("HitRightEdge", self.NavigateToNextFocusGroup, self);
	SmartNavigation:RegisterCallback("HitTopEdge", self.NavigateToTableHeaderGroup, self);
	SmartNavigation:RegisterCallback("HitBottomEdge", self.NavigateFromTableHeaderGroup, self);
end

function AuctionHouseFrameMixin:UnfocusGamepad()
	if self.activeFooter then
		self.activeFooter:HideAndDeactivateBindings();
	end

	SmartNavigation:UnregisterCallback("SelectedButtonUpdated", self);

	if self.ItemPicker:IsShown() then
		GamepadMode.DeactivateBindingGroup(self.TabIndicators.bindings);
	else
		self.TabIndicators:Hide();
	end

	SmartNavigation:UnregisterCallback("HitLeftEdge", self);
	SmartNavigation:UnregisterCallback("HitRightEdge", self);
	SmartNavigation:UnregisterCallback("HitTopEdge", self);
	SmartNavigation:UnregisterCallback("HitBottomEdge", self);
end

function AuctionHouseFrameMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetUpGamepad, self));
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitGamepad, self));
end

function AuctionHouseFrameMixin:ShowItemPicker()
	local displayMode = self:GetDisplayMode();
	local canShowPicker = displayMode == AuctionHouseFrameDisplayMode.ItemSell
		or displayMode == AuctionHouseFrameDisplayMode.CommoditiesSell;

	if canShowPicker then
		self.ItemPicker:Show();
	end
end

function AuctionHouseFrameMixin:HideItemPicker()
	self.ItemPicker:Hide();
end
