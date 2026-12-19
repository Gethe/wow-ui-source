local PURCHASE_TAB_ID = -1;

-- BankFrame is an outer shell around BankPanel. It's primary purpose is to provide the tools
-- to swap bank type and any frame-exterior tab functionality.
BankFrameBaseMixin = CreateFromMixins(CallbackRegistryMixin);

BankFrameBaseMixin:GenerateCallbackEvents(
{
	"TitleUpdateRequested",
});

function BankFrameBaseMixin:OnLoad()
	CallbackRegistryMixin.OnLoad(self);
	self:AddDynamicEventMethod(self, BankFrameBaseMixin.Event.TitleUpdateRequested, self.OnTitleUpdateRequested);
	self:InitializeTabSystem();
	self:GenerateBankTypeTabs();
	self:SelectDefaultTab();
end

function BankFrameBaseMixin:OnTitleUpdateRequested(titleText)
	self:SetTitle(titleText);
end

function BankFrameBaseMixin:InitializeTabSystem()
	-- Child-implementation-specific. Set up tabs however this game will use them.
end

function BankFrameBaseMixin:SetTabIDToBankType(tabID, bankType)
	self.TabIDToBankType[tabID] = bankType;
end

function BankFrameBaseMixin:GenerateBankTypeTabs()
	self.TabIDToBankType = {};
end

function BankFrameBaseMixin:SetTab(tabID)
	self.BankPanel:SetBankType(self.TabIDToBankType[tabID]);
end

function BankFrameBaseMixin:SelectDefaultTab()
	-- Child-implementation-specific. Set up tabs however this game will use them.
end

function BankFrameBaseMixin:GetActiveBankType()
	return self.BankPanel:IsShown() and self.BankPanel:GetActiveBankType() or nil;
end

function BankFrameBaseMixin:OnShow()
	CallbackRegistrantMixin.OnShow(self);
	OpenAllBags(self);
	self:SelectDefaultTab();
end

function BankFrameBaseMixin:OnHide()
	CallbackRegistrantMixin.OnHide(self);
	CloseAllBags(self);
	C_Bank.CloseBankFrame();
	UpdateContainerFrameAnchors();
end

function BankFrameBaseMixin:CanEquipFocusedItem()
	return self.BankPanel:CanEquipFocusedItem();
end

function BankFrameBaseMixin:CanDepositItems()
	return self.BankPanel:CanDepositItems();
end

function BankFrame_Open()
	if not C_Bank.AreAnyBankTypesViewable() then
		HideUIPanel(BankFrame);
		C_Bank.CloseBankFrame();
		UIErrorsFrame:AddExternalErrorMessage(ERR_BANK_NOT_ACCESSIBLE);
		return;
	end

	BankFrame:SetPortraitToUnit("npc");
	ShowUIPanel(BankFrame);
	if not BankFrame:IsShown() then
		C_Bank.CloseBankFrame();
	end
end

local function RegisterWithPlayerInteractionManager()
	local frameInfo =
	{
		frame = "BankFrame",
		showFunc = BankFrame_Open,
	};

	RegisterPlayerInteraction(Enum.PlayerInteractionType.Banker, frameInfo);
	RegisterPlayerInteraction(Enum.PlayerInteractionType.CharacterBanker, frameInfo);
	RegisterPlayerInteraction(Enum.PlayerInteractionType.AccountBanker, frameInfo);
end

RegisterWithPlayerInteractionManager();

BankPanelSystemMixin = {};

function BankPanelSystemMixin:GetBankPanel()
	return BankPanel;
end

function BankPanelSystemMixin:GetBankTabSettingsMenu()
	return self:GetBankPanel().TabSettingsMenu;
end

function BankPanelSystemMixin:GetActiveBankType()
	return self:GetBankPanel():GetActiveBankType();
end

function BankPanelSystemMixin:IsActiveBankTypeLocked()
	return self:GetBankPanel():IsBankTypeLocked();
end

StaticPopupDialogs["CONFIRM_BUY_BANK_TAB"] = {
	text = CONFIRM_BUY_CHARACTER_BANK_TAB, 	-- Text is dynamically updated
	wide = true,
	wideText = true,

	button1 = YES,
	button2 = NO,

	hasMoneyFrame = 1,
	timeout = 0,
	hideOnEscape = 1,

	OnAccept = function(dialog, data)
		C_Bank.PurchaseBankTab(data.bankType);
	end,
	OnShow = function(dialog, data)
		local tabData = C_Bank.FetchNextPurchasableBankTabData(data.bankType);
		if tabData then
			MoneyFrame_Update(dialog.MoneyFrame, tabData.tabCost);
		end
	end,
};

StaticPopupDialogs["BANK_MONEY_WITHDRAW"] = {
	text = BANK_MONEY_WITHDRAW_PROMPT,

	button1 = ACCEPT,
	button2 = CANCEL,

	hasMoneyInputFrame = 1,
	timeout = 0,
	hideOnEscape = 1,

	OnAccept = function(dialog, data)
		local amountToWithdraw = MoneyInputFrame_GetCopper(dialog.MoneyInputFrame);
		C_Bank.WithdrawMoney(data.bankType, amountToWithdraw);
	end,
	OnHide = function(dialog, data)
		MoneyInputFrame_ResetMoney(dialog.MoneyInputFrame);
	end,
	EditBoxOnEnterPressed = function(editBox, data)
		local dialog = editBox:GetParent():GetParent();
		local amountToWithdraw = MoneyInputFrame_GetCopper(dialog.MoneyInputFrame);
		C_Bank.WithdrawMoney(data.bankType, amountToWithdraw);
		dialog:Hide();
	end,
};

StaticPopupDialogs["BANK_MONEY_DEPOSIT"] = {
	text = BANK_MONEY_DEPOSIT_PROMPT,

	button1 = ACCEPT,
	button2 = CANCEL,

	hasMoneyInputFrame = 1,
	timeout = 0,
	hideOnEscape = 1,

	OnAccept = function(dialog, data)
		local amountToDeposit = MoneyInputFrame_GetCopper(dialog.MoneyInputFrame);
		C_Bank.DepositMoney(data.bankType, amountToDeposit);
	end,
	OnHide = function(dialog, data)
		MoneyInputFrame_ResetMoney(dialog.MoneyInputFrame);
	end,
	EditBoxOnEnterPressed = function(editBox, data)
		local dialog = editBox:GetParent():GetParent();
		local amountToDeposit = MoneyInputFrame_GetCopper(dialog.MoneyInputFrame);
		C_Bank.DepositMoney(data.bankType, amountToDeposit);
		dialog:Hide();
	end,
};

StaticPopupDialogs["ACCOUNT_BANK_DEPOSIT_NO_REFUND_CONFIRM"] = {
	text = END_REFUND,
	button1 = OKAY,
	button2 = CANCEL,
	OnCancel = function(dialog, data)
		ClearCursor();
	end,
	OnAccept = function(dialog, data)
		if (BankFrame:GetActiveBankType() ~= Enum.BankType.Account) or not C_Bank.CanUseBank(Enum.BankType.Account) or not data.itemToDeposit then
			return;
		end

		local depositAtTargetLocation = data.targetItemLocation ~= nil;
		if depositAtTargetLocation then
			local cursorItemLocation = C_Cursor.GetCursorItem();
			local cursorItemChanged = not cursorItemLocation or (C_Item.GetItemGUID(cursorItemLocation) ~= data.itemToDeposit:GetItemGUID());
			if cursorItemChanged then
				return;
			end

			local targetBag, targetSlot = data.targetItemLocation:GetBagAndSlot();
			if targetBag and targetSlot then
				C_Container.PickupContainerItem(targetBag, targetSlot);
			end
		else
			-- Auto deposit the item
			local itemLocation = data.itemToDeposit:GetItemLocation();
			local bag, slot = itemLocation:GetBagAndSlot();
			if bag and slot then
				local unitToken, isReagentBankOpen = nil, false;
				C_Container.UseContainerItem(bag, slot, unitToken, Enum.BankType.Account, isReagentBankOpen);
			end
		end
	end,
	timeout = 0,
	exclusive = 1,
	hideOnEscape = 1,
};

StaticPopupDialogs["ACCOUNT_BANK_DEPOSIT_ALL_NO_REFUND_CONFIRM"] = {
	text = ACCOUNT_BANK_DEPOSIT_ALL_NO_REFUND_CONFIRM,
	button1 = ACCEPT,
	button2 = CANCEL,
	OnAccept = function(dialog, data)
		C_Bank.AutoDepositItemsIntoBank(Enum.BankType.Account);
	end,
	timeout = 0,
	exclusive = 1,
	hideOnEscape = 1,
};

BankPanelTabMixin = CreateFromMixins(BankPanelSystemMixin);

local BANK_PANEL_TAB_EVENTS = {
	"INVENTORY_SEARCH_UPDATE",
};

function BankPanelTabMixin:OnLoad()
	self:RegisterForClicks("LeftButtonUp","RightButtonUp");

	self:AddDynamicEventMethod(self:GetBankPanel(), BankPanelBaseMixin.Event.NewBankTabSelected, self.OnNewBankTabSelected);
end

function BankPanelTabMixin:OnShow()
	CallbackRegistrantMixin.OnShow(self);
	FrameUtil.RegisterFrameForEvents(self, BANK_PANEL_TAB_EVENTS);
end

function BankPanelTabMixin:OnHide()
	CallbackRegistrantMixin.OnHide(self);
	FrameUtil.UnregisterFrameForEvents(self, BANK_PANEL_TAB_EVENTS);
end

function BankPanelTabMixin:OnEvent(event, ...)
	if event == "INVENTORY_SEARCH_UPDATE" then
		self:RefreshSearchOverlay();
	end
end

function BankPanelTabMixin:OnClick(button)
	if button == "RightButton" and not self:IsPurchaseTab() then
		self:GetBankTabSettingsMenu():TriggerEvent(BankPanelTabSettingsMenuMixin.Event.OpenTabSettingsRequested, self.tabData.ID);
	end

	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION);
	self:GetBankPanel():TriggerEvent(BankPanelBaseMixin.Event.BankTabClicked, self.tabData.ID);
end

function BankPanelTabMixin:OnEnter()
	if not self:IsPurchaseTab() then
		self:ShowTooltip();
	end
end

local function AddBankTabSettingsToTooltip(tooltip, depositFlags)
	if not tooltip or not depositFlags then
		return;
	end

	if FlagsUtil.IsSet(depositFlags, Enum.BagSlotFlags.ExpansionCurrent) then
		GameTooltip_AddNormalLine(tooltip, BANK_TAB_EXPANSION_ASSIGNMENT:format(BANK_TAB_EXPANSION_FILTER_CURRENT));
	elseif FlagsUtil.IsSet(depositFlags, Enum.BagSlotFlags.ExpansionLegacy) then
		GameTooltip_AddNormalLine(tooltip, BANK_TAB_EXPANSION_ASSIGNMENT:format(BANK_TAB_EXPANSION_FILTER_LEGACY));
	end
	
	local filterList = ContainerFrameUtil_ConvertFilterFlagsToList(depositFlags);
	if filterList then
		local wrapText = true;
		GameTooltip_AddNormalLine(tooltip, BANK_TAB_DEPOSIT_ASSIGNMENTS:format(filterList), wrapText);
	end
end

function BankPanelTabMixin:ShowTooltip()
	if not self.tabData then
		return;
	end

	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	GameTooltip_SetTitle(GameTooltip, self.tabData.name, NORMAL_FONT_COLOR);
	AddBankTabSettingsToTooltip(GameTooltip, self.tabData.depositFlags);
	GameTooltip_AddInstructionLine(GameTooltip, BANK_TAB_TOOLTIP_CLICK_INSTRUCTION);
	GameTooltip:Show();
end

function BankPanelTabMixin:OnLeave()
	GameTooltip_Hide();
end

function BankPanelTabMixin:OnNewBankTabSelected(tabID)
	self:RefreshVisuals();
end

function BankPanelTabMixin:RefreshVisuals()
	local enabled = self:IsEnabled();
	self.Icon:SetDesaturated(not enabled);
	self.SelectedTexture:SetShown(enabled and self:IsSelected());
	self:RefreshSearchOverlay();
end

function BankPanelTabMixin:RefreshSearchOverlay()
	self.SearchOverlay:SetShown(self.tabData.ID and not self:IsPurchaseTab() and C_Container.IsContainerFiltered(self.tabData.ID));
end

function BankPanelTabMixin:Init(tabData)
	if not tabData then
		return;
	end

	self.tabData = tabData;
	if self:IsPurchaseTab() then
		self.Icon:SetAtlas("Garr_Building-AddFollowerPlus", TextureKitConstants.UseAtlasSize);
	else
		self.Icon:SetTexture(self.tabData.icon or QUESTION_MARK_ICON);
	end

	self:RefreshVisuals();
end

function BankPanelTabMixin:IsSelected()
	return self.tabData.ID == self:GetBankPanel():GetSelectedTabID();
end

function BankPanelTabMixin:SetEnabledState(enable)
	self:SetEnabled(enable);
	self:RefreshVisuals();
end

function BankPanelTabMixin:IsPurchaseTab()
	return self.tabData.ID == PURCHASE_TAB_ID;
end

BankPanelItemButtonMixin = {};

function BankPanelItemButtonMixin:OnLoad()
	self:RegisterForDrag("LeftButton");
	self:RegisterForClicks("LeftButtonUp", "RightButtonUp");
end

function BankPanelItemButtonMixin:OnEnter()
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	GameTooltip:SetBagItem(self:GetBankTabID(), self:GetContainerSlotID());

	if IsModifiedClick("DRESSUP") then
		ShowInspectCursor();
	end

	self:SetScript("OnUpdate", BankPanelItemButtonMixin.OnUpdate);
end

function BankPanelItemButtonMixin:OnLeave()
	GameTooltip_Hide();
	ResetCursor();

	self:SetScript("OnUpdate", nil);
end


function BankUtil_IsAccountBankDepositRefundable(itemLocation)
	if not itemLocation or not itemLocation.bagID or not itemLocation:IsValid() then
		return false;
	end

	return (BankFrame:GetActiveBankType() == Enum.BankType.Account) and C_Bank.CanUseBank(Enum.BankType.Account) and C_Item.CanBeRefunded(itemLocation);
end

function BankPanelItemButtonMixin:HandleItemPickup()
	local cursorItemLocation = C_Cursor.GetCursorItem();
	if cursorItemLocation and BankUtil_IsAccountBankDepositRefundable(cursorItemLocation) then
		StaticPopup_Show("ACCOUNT_BANK_DEPOSIT_NO_REFUND_CONFIRM", nil, nil, { itemToDeposit = Item:CreateFromItemGUID(C_Item.GetItemGUID(cursorItemLocation)), targetItemLocation = self.itemLocation });
	else
		C_Container.PickupContainerItem(self:GetBankTabID(), self:GetContainerSlotID());
	end
end

function BankPanelItemButtonMixin:OnClick(button)
	if IsModifiedClick() then
		self:OnModifiedClick();
		return;
	end

	if ( button == "LeftButton" ) then
		self:HandleItemPickup();
	else
		C_Container.UseContainerItem(self:GetBankTabID(), self:GetContainerSlotID());
	end
end

function BankPanelItemButtonMixin:OnModifiedClick()
	local bankTabID, containerSlotID = self:GetBankTabID(), self:GetContainerSlotID();
	if HandleModifiedItemClick(C_Container.GetContainerItemLink(bankTabID, containerSlotID), self:GetItemLocation()) then
		return;
	end

	if not CursorHasItem() and IsModifiedClick("SPLITSTACK") then
		local info = C_Container.GetContainerItemInfo(bankTabID, containerSlotID);
		if info and not info.isLocked and info.stackCount > 1 then
			StackSplitFrame:OpenStackSplitFrame(self.count, self, "BOTTOMLEFT", "TOPLEFT");
		end
	end
end

function BankPanelItemButtonMixin:OnDragStart()
	C_Container.PickupContainerItem(self:GetBankTabID(), self:GetContainerSlotID());
end

function BankPanelItemButtonMixin:OnReceiveDrag()
	self:HandleItemPickup();
end

function BankPanelItemButtonMixin:OnUpdate()
	if GameTooltip:IsOwned(self) then
		if IsModifiedClick("DRESSUP") then
			ShowInspectCursor();
		else
			ResetCursor();
		end
	end
end

function BankPanelItemButtonMixin:SetBankTabID(bankTabID)
	self.bankTabID = bankTabID;
end

function BankPanelItemButtonMixin:GetBankTabID()
	return self.bankTabID;
end

function BankPanelItemButtonMixin:SetBankType(bankType)
	self.bankType = bankType;
end

function BankPanelItemButtonMixin:GetBankType()
	return self.bankType;
end 

function BankPanelItemButtonMixin:Init(bankType, bankTabID, containerSlotID)
	self:SetBankType(bankType);
	self:UpdateVisualsForBankType();
	self:SetBankTabID(bankTabID);
	self:SetContainerSlotID(containerSlotID);
	self:InitItemLocation();
	self.isInitialized = true;

	self:Refresh();
end

function BankPanelItemButtonMixin:Release()
	self.bankType = nil;
	self.bankTabID = nil;
	self.containerSlotID = nil;
	self.itemLocation = nil;
	self.itemLink = nil;
	self.isInitialized = false;
end

function BankPanelItemButtonMixin:SetContainerSlotID(containerSlotID)
	self.containerSlotID = containerSlotID;
end

function BankPanelItemButtonMixin:GetContainerSlotID()
	return self.containerSlotID;
end

function BankPanelItemButtonMixin:InitItemLocation()
	self.itemLocation = ItemLocation:CreateFromBagAndSlot(self:GetBankTabID(), self:GetContainerSlotID());
end

function BankPanelItemButtonMixin:GetItemLocation()
	return self.itemLocation;
end

function BankPanelItemButtonMixin:GetItemContextMatchResult()
	if not self.isInitialized then
		return ItemButtonUtil.ItemContextMatchResult.DoesNotApply;
	end

	return ItemButtonUtil.GetItemContextMatchResultForItem(self:GetItemLocation());
end

function BankPanelItemButtonMixin:Refresh()
	self:RefreshItemInfo();
	self:RefreshQuestItemInfo();

	local questItemInfo = self.questItemInfo;
	local isQuestItem = questItemInfo.isQuestItem;
	local questID = questItemInfo.questID;
	local isActive = questItemInfo.isActive;
	if questID and not isActive then
		self.IconQuestTexture:SetTexture(TEXTURE_ITEM_QUEST_BANG);
	elseif questID or isQuestItem then
		self.IconQuestTexture:SetTexture(TEXTURE_ITEM_QUEST_BORDER);
	end
	self.IconQuestTexture:SetShown(questID or isQuestItem);

	local itemInfo = self.itemInfo;
	if itemInfo then
		self.icon:SetTexture(itemInfo.iconFileID);
	end
	self.icon:SetShown(itemInfo ~= nil);
	SetItemButtonCount(self, itemInfo and itemInfo.stackCount or 0);

	self:UpdateItemContextMatching();
	local isFiltered = itemInfo and itemInfo.isFiltered;
	self:SetMatchesSearch(not isFiltered);

	local quality = itemInfo and itemInfo.quality;
	local itemID = itemInfo and itemInfo.itemID;
	local isBound = itemInfo and itemInfo.isBound;
	local suppressOverlays = false;
	SetItemButtonQuality(self, quality, itemID, suppressOverlays, isBound);

	self:UpdateLocked();
	self:UpdateCooldown();
end

function BankPanelItemButtonMixin:RefreshItemInfo()
	self.itemInfo = C_Container.GetContainerItemInfo(self:GetBankTabID(), self:GetContainerSlotID());
	self.itemLink = self.itemInfo and self.itemInfo.hyperlink or nil; -- sync cached itemlink info
end

function BankPanelItemButtonMixin:RefreshQuestItemInfo()
	self.questItemInfo = C_Container.GetContainerItemQuestInfo(self:GetBankTabID(), self:GetContainerSlotID());
end

function BankPanelItemButtonMixin:UpdateCooldown()
	local start, duration, enable = C_Container.GetContainerItemCooldown(self:GetBankTabID(), self:GetContainerSlotID());
	CooldownFrame_Set(self.Cooldown, start, duration, enable);
	if ( duration and duration > 0 and enable == 0 ) then
		local r, g, b = 0.4, 0.4, 0.4;
		SetItemButtonTextureVertexColor(self, r, g, b);
	end
end

function BankPanelItemButtonMixin:UpdateLocked()
	SetItemButtonDesaturated(self, self.itemInfo and self.itemInfo.isLocked);
end

function BankPanelItemButtonMixin:UpdateVisualsForBankType()
	self:UpdateBackgroundForBankType();
end

function BankPanelItemButtonMixin:UpdateBackgroundForBankType()
	self.Background:ClearAllPoints();
	if self.bankType == Enum.BankType.Account then
		self.Background:SetPoint("TOPLEFT", -6, 5);
		self.Background:SetPoint("BOTTOMRIGHT", 6, -7);
		self.Background:SetAtlas("warband-bank-slot", TextureKitConstants.IgnoreAtlasSize);
	else
		self.Background:SetPoint("TOPLEFT");
		self.Background:SetPoint("BOTTOMRIGHT");
		local characterBankBackgroundAtlas = self.characterBankBackgroundAtlas or "bags-item-slot64";
		self.Background:SetAtlas(characterBankBackgroundAtlas, TextureKitConstants.IgnoreAtlasSize);
	end
end

function BankPanelItemButtonMixin:SplitStack(amount)
	C_Container.SplitContainerItem(self:GetBankTabID(), self:GetContainerSlotID(), amount);
end

-- BankPanel shows banktype-specific functionality. It is told what bank type to display, and
-- offers generic actions that can be applied to that bank type. It renders items, offers
-- the purchase of new bank slots, etc, all according to the C_Bank API.
BankPanelBaseMixin = CreateFromMixins(CallbackRegistryMixin);

local BankPanelEvents = {
	"ACCOUNT_MONEY",
	"INVENTORY_SEARCH_UPDATE",
	"PLAYER_MONEY",
};

BankPanelBaseMixin:GenerateCallbackEvents(
{
	"BankTabClicked",
	"NewBankTabSelected",
});

function BankPanelBaseMixin:GetBankContainerFrame()
	return BankFrame;
end

function BankPanelBaseMixin:OnLoad()
	CallbackRegistryMixin.OnLoad(self);
	self:AddDynamicEventMethod(self, BankPanelBaseMixin.Event.BankTabClicked, self.OnBankTabClicked);
	self:AddDynamicEventMethod(self, BankPanelBaseMixin.Event.NewBankTabSelected, self.OnNewBankTabSelected);
	self.selectedTabID = nil;
end

function BankPanelBaseMixin:OnShow()
	CallbackRegistrantMixin.OnShow(self);
	FrameUtil.RegisterFrameForEvents(self, BankPanelEvents);
	self:Reset();
end

function BankPanelBaseMixin:OnHide()
	CallbackRegistrantMixin.OnHide(self);
	FrameUtil.UnregisterFrameForEvents(self, BankPanelEvents);

	self.selectedTabID = nil;

	self:CloseAllBankPopups();
	ItemButtonUtil.TriggerEvent(ItemButtonUtil.Event.ItemContextChanged);
end

function BankPanelBaseMixin:CloseAllBankPopups()
	StaticPopup_Hide("ACCOUNT_BANK_DEPOSIT_ALL_NO_REFUND_CONFIRM");
	StaticPopup_Hide("ACCOUNT_BANK_DEPOSIT_NO_REFUND_CONFIRM");
	StaticPopup_Hide("BANK_MONEY_DEPOSIT");
	StaticPopup_Hide("BANK_MONEY_WITHDRAW");
	StaticPopup_Hide("CONFIRM_BUY_BANK_TAB");
	StaticPopupSpecial_Hide(BankCleanUpConfirmationPopup);
end

function BankPanelBaseMixin:HideAllPrompts()
	for _, prompt in ipairs(self.Prompts) do
		prompt:Hide();
	end
end

function BankPanelBaseMixin:OnEvent(event, ...)
	if event == "INVENTORY_SEARCH_UPDATE" then
		self:UpdateSearchResults();
	elseif event == "ACCOUNT_MONEY" then
		if self.bankType == Enum.BankType.Account and self.MoneyFrame then
			self.MoneyFrame:Refresh();
		end
	elseif event == "PLAYER_MONEY" then
		if self.bankType == Enum.BankType.Character and self.MoneyFrame then
			self.MoneyFrame:Refresh();
		end
	end
end

function BankPanelBaseMixin:OnBankTabClicked(clickedTabID)
	self:SelectTab(clickedTabID);
end

function BankPanelBaseMixin:OnNewBankTabSelected(tabID)
	self:RefreshBankPanel();
end

function BankPanelBaseMixin:GetSelectedTabID()
	return self.selectedTabID;
end

function BankPanelBaseMixin:GetTabData(tabID)
	if not self.purchasedBankTabData then
		return;
	end

	for index, tabData in ipairs(self.purchasedBankTabData) do
		if tabData.ID == tabID then
			return tabData;
		end
	end
end

function BankPanelBaseMixin:GetSelectedTabData()
	return self:GetTabData(self.selectedTabID);
end

function BankPanelBaseMixin:SetBankType(bankType)
	self.bankType = bankType;
	if self:IsShown() then
		self:CloseAllBankPopups();
		self:Reset();
	end
end

function BankPanelBaseMixin:GetActiveBankType()
	return self.bankType;
end

function BankPanelBaseMixin:IsBankTypeLocked()
	return C_Bank.FetchBankLockedReason(self.bankType) ~= nil;
end

function BankPanelBaseMixin:SelectTab(tabID)
	local alreadySelected = self.selectedTabID == tabID;
	if not alreadySelected then
		self.selectedTabID = tabID;
		self:TriggerEvent(BankPanelBaseMixin.Event.NewBankTabSelected, tabID);
	end
end

function BankPanelBaseMixin:Reset()
	self:FetchPurchasedBankTabData();
	self:RequestTitleRefresh();
	ItemButtonUtil.TriggerEvent(ItemButtonUtil.Event.ItemContextChanged);
end

function BankPanelBaseMixin:RequestTitleRefresh()
	local bestTitleForBankType = (self:GetActiveBankType() == Enum.BankType.Account) and ACCOUNT_BANK_PANEL_TITLE or BANK;
	self:GetBankContainerFrame():TriggerEvent(BankFrameBaseMixin.Event.TitleUpdateRequested, bestTitleForBankType);
end

function BankPanelBaseMixin:FetchPurchasedBankTabData()
	self.purchasedBankTabData = C_Bank.FetchPurchasedBankTabData(self.bankType);
end

function BankPanelBaseMixin:RefreshAllItemsForSelectedTab()
	for itemButton in self:EnumerateValidItems() do
		itemButton:Refresh();
	end
end

function BankPanelBaseMixin:UpdateSearchResults()
	for itemButton in self:EnumerateValidItems() do
		local itemInfo = C_Container.GetContainerItemInfo(itemButton:GetBankTabID(), itemButton:GetContainerSlotID());
		local isFiltered = itemInfo and itemInfo.isFiltered;
		itemButton:SetMatchesSearch(not isFiltered);
	end
end

function BankPanelBaseMixin:EnumerateValidItems()
	-- Override in children
	return nil;
end

function BankPanelBaseMixin:FindItemButtonByBankTabAndContainerSlotID(bankTabID, containerSlotID)
	for itemButton in self:EnumerateValidItems() do
		if itemButton:GetBankTabID() == bankTabID and itemButton:GetContainerSlotID() == containerSlotID then
			return itemButton;
		end
	end
end

function BankPanelBaseMixin:CanEquipFocusedItem()
	return self.purchasedBankTabData and #self.purchasedBankTabData > 0;
end

function BankPanelBaseMixin:CanDepositItems()
	if not self.purchasedBankTabData or #self.purchasedBankTabData == 0 then
		return false;
	end
	for _, tabData in ipairs(self.purchasedBankTabData) do
		if C_Container.GetContainerNumFreeSlots(tabData.ID) > 0 then
			return true;
		end
	end
	return false;
end

BankPanelPromptMixin = CreateFromMixins(BankPanelSystemMixin);

function BankPanelPromptMixin:OnLoad()
	RaiseFrameLevel(self);
end

function BankPanelPromptMixin:OnShow()
	if self.Refresh then
		self:Refresh();
	end
end

function BankPanelPromptMixin:SetTitle(title)
	self.Title:SetText(title);
end

function BankPanelPromptMixin:SetPromptText(promptText)
	self.PromptText:SetText(promptText);
end

function BankPanelPromptMixin:SetPromptWidth(width)
	self.PromptText:SetWidth(width);
end

local BANK_LOCKED_MESSAGE = {
	[Enum.BankLockedReason.BankConversionFailed] = BANK_LOCKED_REASON_BANK_CONVERSION_FAILED,
	[Enum.BankLockedReason.BankDisabled] = BANK_LOCKED_REASON_BANK_DISABLED,
	[Enum.BankLockedReason.NoAccountInventoryLock] = BANK_LOCKED_REASON_NO_ACCOUNT_INVENTORY_LOCK,
};

BankPanelLockPromptMixin = CreateFromMixins(BankPanelPromptMixin);

function BankPanelLockPromptMixin:OnLoad()
	BankPanelPromptMixin.OnLoad(self);

	self:SetPromptWidth(650);
	self:SetPromptText("");
end

function BankPanelLockPromptMixin:Refresh()
	self:SetPromptText(self:GetBankLockedMessage());
end

function BankPanelLockPromptMixin:GetBankLockedMessage()
	return BANK_LOCKED_MESSAGE[C_Bank.FetchBankLockedReason(self:GetActiveBankType())] or "";
end

BankPanelPurchasePromptMixin = CreateFromMixins(BankPanelPromptMixin);

local BankPurchasePromptEvents = {
	"PLAYER_MONEY",
};

function BankPanelPurchasePromptMixin:OnLoad()
	BankPanelPromptMixin.OnLoad(self);

	self:SetPromptWidth(450);
end

function BankPanelPurchasePromptMixin:OnShow()
	BankPanelPromptMixin.OnShow(self);
	FrameUtil.RegisterFrameForEvents(self, BankPurchasePromptEvents);
end

function BankPanelPurchasePromptMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, BankPurchasePromptEvents);
end

function BankPanelPurchasePromptMixin:OnEvent(event, ...)
	if event == "PLAYER_MONEY" then
		self:Refresh();
	end
end

function BankPanelPurchasePromptMixin:Refresh()
	local bankType = self:GetActiveBankType();
	local tabData = bankType and C_Bank.FetchNextPurchasableBankTabData(bankType) or nil;
	if tabData then
		self:SetTitle(tabData.purchasePromptTitle);
		self:SetPromptText(tabData.purchasePromptBody);
		MoneyFrame_Update(self.TabCostFrame.MoneyDisplay, tabData.tabCost);
		SetMoneyFrameColorByFrame(self.TabCostFrame.MoneyDisplay, tabData.canAfford and "white" or "red");
	end
end

BankPanelAutoDepositFrameMixin = CreateFromMixins(BankPanelSystemMixin);

function BankPanelAutoDepositFrameMixin:SetEnabled(enable)
	local needsReagentCheckbox = self:GetActiveBankType() == Enum.BankType.Account;
	self.IncludeReagentsCheckbox:SetEnabledState(enable and needsReagentCheckbox);

	self.DepositButton:SetEnabledState(enable);
end

BankPanelItemDepositButtonMixin = CreateFromMixins(BankPanelSystemMixin);

function BankPanelItemDepositButtonMixin:GetItemDepositConfirmationPopup()
	if self:GetActiveBankType() == Enum.BankType.Account then
		local depositContainsRefundableItems = ItemUtil.IteratePlayerInventory(function(itemLocation)
			return C_Bank.IsItemAllowedInBankType(Enum.BankType.Account, itemLocation) and C_Item.CanBeRefunded(itemLocation);
		end);
		if depositContainsRefundableItems then
			return "ACCOUNT_BANK_DEPOSIT_ALL_NO_REFUND_CONFIRM";
		end
	end
end

function BankPanelItemDepositButtonMixin:OnClick()
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION);
	self:AutoDepositItems();
end

function BankPanelItemDepositButtonMixin:AutoDepositItems()
	local itemDepositConfirmationPopup = self:GetItemDepositConfirmationPopup();
	if itemDepositConfirmationPopup then
		local textArg1, textArg2 = nil, nil;
		StaticPopup_Show(itemDepositConfirmationPopup, textArg1, textArg2, { bankType = self:GetActiveBankType() });
	else
		C_Bank.AutoDepositItemsIntoBank(self:GetActiveBankType());
	end
end

function BankPanelItemDepositButtonMixin:SetEnabledState(enable)
	self:SetEnabled(enable);
	self:Refresh();
end

function BankPanelItemDepositButtonMixin:Refresh()
	self:UpdateTextForBankType();
end

function BankPanelItemDepositButtonMixin:GetBestTextForBankType()
	return self:GetActiveBankType() == Enum.BankType.Account and ACCOUNT_BANK_DEPOSIT_BUTTON_LABEL or CHARACTER_BANK_DEPOSIT_BUTTON_LABEL;
end

function BankPanelItemDepositButtonMixin:UpdateTextForBankType()
	self:SetText(self:GetBestTextForBankType());
end

BankPanelTabCostMoneyDisplayMixin = {};

function BankPanelTabCostMoneyDisplayMixin:OnLoad()
	SmallMoneyFrame_OnLoad(self);
	MoneyFrame_SetType(self, "STATIC");
end

BankPanelPurchaseTabButtonMixin = CreateFromMixins(BankPanelSystemMixin);

function BankPanelPurchaseTabButtonMixin:GetBankTypeForTabPurchase()
	local overrideBankType = self:GetAttribute("overrideBankType");

	if overrideBankType ~= nil then
		return overrideBankType;
	end

	return self:GetActiveBankType();
end

function BankPanelPurchaseTabButtonMixin:OnClick()
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION);
	local textArg1, textArg2 = nil, nil;
	StaticPopup_Show("CONFIRM_BUY_BANK_TAB", textArg1, textArg2, { bankType = self:GetBankTypeForTabPurchase() });
end

BankPanelMoneyFrameMixin = CreateFromMixins(BankPanelSystemMixin);

function BankPanelMoneyFrameMixin:OnShow()
	self:Refresh();
end

function BankPanelMoneyFrameMixin:SetEnabled(enable)
	self:SetShown(enable);
	self:Refresh();
end

function BankPanelMoneyFrameMixin:Refresh()
	if not self:IsShown() then
		return;
	end

	self:RefreshContents();
	self:UpdateMoneyDisplayAnchoring();
end

function BankPanelMoneyFrameMixin:RefreshContents()
	self.WithdrawButton:Refresh();
	self.DepositButton:Refresh();
	self.MoneyDisplay:Refresh();
end

function BankPanelMoneyFrameMixin:UpdateMoneyDisplayAnchoring()
	local moneyTransferButtonsVisible = self.WithdrawButton:IsShown() and self.DepositButton:IsShown();
	self:SetWidth(moneyTransferButtonsVisible and 394 or 180);
end

BankPanelMoneyFrameMoneyDisplayMixin = CreateFromMixins(BankPanelSystemMixin);

function BankPanelMoneyFrameMoneyDisplayMixin:OnLoad()
	SmallMoneyFrame_OnLoad(self);

	-- We don't want the money popup functionality in the bank panel
	self:DisableMoneyPopupFunctionality();
end

function BankPanelMoneyFrameMoneyDisplayMixin:DisableMoneyPopupFunctionality()
	self.CopperButton:SetScript("OnClick", nop);
	self.SilverButton:SetScript("OnClick", nop);
	self.GoldButton:SetScript("OnClick", nop);
end

function BankPanelMoneyFrameMoneyDisplayMixin:GetBestMoneyType()
	local isAccountBank = self:GetActiveBankType() == Enum.BankType.Account;
	return isAccountBank and "ACCOUNT" or "PLAYER";
end

function BankPanelMoneyFrameMoneyDisplayMixin:Refresh()
	MoneyFrame_SetType(self, self:GetBestMoneyType());
	MoneyFrame_UpdateMoney(self);
end

BankPanelWithdrawMoneyButtonMixin = CreateFromMixins(BankPanelSystemMixin);

function BankPanelWithdrawMoneyButtonMixin:OnClick()
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION);

	StaticPopup_Hide("BANK_MONEY_DEPOSIT");

	local alreadyShown = StaticPopup_Visible("BANK_MONEY_WITHDRAW");
	if alreadyShown then
		StaticPopup_Hide("BANK_MONEY_WITHDRAW");
		return;
	end

	local textArg1, textArg2 = nil, nil;
	StaticPopup_Show("BANK_MONEY_WITHDRAW", textArg1, textArg2, { bankType = self:GetActiveBankType() });
end

function BankPanelWithdrawMoneyButtonMixin:Refresh()
	local bankType = self:GetActiveBankType();
	self.disabledTooltip = self:IsActiveBankTypeLocked() and ACCOUNT_BANK_ERROR_NO_LOCK or nil;

	local moneyTransferSupported = bankType and C_Bank.DoesBankTypeSupportMoneyTransfer(bankType);
	self:SetShown(moneyTransferSupported);

	local canWithdrawMoney = moneyTransferSupported and C_Bank.CanWithdrawMoney(bankType);
	self:SetEnabled(canWithdrawMoney);
end

BankPanelDepositMoneyButtonMixin = CreateFromMixins(BankPanelSystemMixin);

function BankPanelDepositMoneyButtonMixin:OnClick()
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION);

	StaticPopup_Hide("BANK_MONEY_WITHDRAW");

	local alreadyShown = StaticPopup_Visible("BANK_MONEY_DEPOSIT");
	if alreadyShown then
		StaticPopup_Hide("BANK_MONEY_DEPOSIT");
		return;
	end

	local textArg1, textArg2 = nil, nil;
	StaticPopup_Show("BANK_MONEY_DEPOSIT", textArg1, textArg2, { bankType = self:GetActiveBankType() });
end

function BankPanelDepositMoneyButtonMixin:Refresh()
	local bankType = self:GetActiveBankType();
	self.disabledTooltip = self:IsActiveBankTypeLocked() and ACCOUNT_BANK_ERROR_NO_LOCK or nil;

	local moneyTransferSupported = bankType and C_Bank.DoesBankTypeSupportMoneyTransfer(bankType);
	self:SetShown(moneyTransferSupported);

	local canDepositMoney = moneyTransferSupported and C_Bank.CanDepositMoney(bankType);
	self:SetEnabled(canDepositMoney);
end

BankPanelTabSettingsMenuMixin = CreateFromMixins(CallbackRegistryMixin, BankPanelSystemMixin);

BankPanelTabSettingsMenuMixin:GenerateCallbackEvents(
{
	"OpenTabSettingsRequested",
});

function BankPanelTabSettingsMenuMixin:OnLoad()
	CallbackRegistryMixin.OnLoad(self);
	IconSelectorPopupFrameTemplateMixin.OnLoad(self);

	self:AddStaticEventMethod(self, BankPanelTabSettingsMenuMixin.Event.OpenTabSettingsRequested, self.OnOpenTabSettingsRequested);
	self:AddDynamicEventMethod(self:GetBankPanel(), BankPanelBaseMixin.Event.NewBankTabSelected, self.OnNewBankTabSelected);

	local function OnIconSelected(selectionIndex, icon)
		self.BorderBox.SelectedIconArea.SelectedIconButton:SetIconTexture(icon);

		-- Index is not yet set, but we know if an icon in IconSelector was selected it was in the list, so set directly.
		self.BorderBox.SelectedIconArea.SelectedIconText.SelectedIconDescription:SetText(ICON_SELECTION_CLICK);
		self.BorderBox.SelectedIconArea.SelectedIconText.SelectedIconDescription:SetFontObject(GameFontHighlightSmall);
	end
	self.IconSelector:SetSelectedCallback(OnIconSelected);

	self:OverrideInheritedAnchoring();

	self.selectedTabData = nil;
end

function BankPanelTabSettingsMenuMixin:OnOpenTabSettingsRequested(tabID)
	local shown = self:IsShown();
	if not shown then
		self:SetSelectedTab(tabID);
		self:Show();
		return;
	end

	local alreadyEditingTab = shown and self:GetSelectedTabID() == tabID;
	if alreadyEditingTab then
		self:Hide();
	end
end

function BankPanelTabSettingsMenuMixin:OnNewBankTabSelected(tabID)
	if not self:IsShown() or tabID == PURCHASE_TAB_ID then
		return;
	end
	
	self:SetSelectedTab(tabID);
end

function BankPanelTabSettingsMenuMixin:OverrideInheritedAnchoring()
	-- We inherit from IconSelectorPopupFrameTemplate (used by the Macro UI, Guild Bank UI, etc.)
	-- However, we need to make more room for the bank tab "Sort Settings"
	-- Let's update the template layout to make sure everything fits
	NineSliceUtil.ApplyLayoutByName(self.BorderBox, "BankTabSettingsMenuLayout");

	self:SetHeight(594);
	self.IconSelector:ClearAllPoints();
	self.IconSelector:SetPoint("TOPLEFT", self.BorderBox, "TOPLEFT", 21, -196);

	self.BorderBox.IconSelectionText:ClearAllPoints();
	self.BorderBox.IconSelectionText:SetPoint("BOTTOMLEFT", self.IconSelector, "TOPLEFT", 0, 10);

	self.BorderBox.IconTypeDropdown:ClearAllPoints();
	self.BorderBox.IconTypeDropdown:SetPoint("BOTTOMRIGHT", self.IconSelector, "TOPRIGHT", -33, 0);
end

function BankPanelTabSettingsMenuMixin:OnShow()
	CallbackRegistrantMixin.OnShow(self);
	IconSelectorPopupFrameTemplateMixin.OnShow(self);

	self.iconDataProvider = self:RefreshIconDataProvider();

	self:Update();

	self:SetIconFilter(IconSelectorPopupFrameIconFilterTypes.All);

	self.BorderBox.IconSelectorEditBox:SetFocus();
	self.BorderBox.IconSelectorEditBox:OnTextChanged();

	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN);
end

function BankPanelTabSettingsMenuMixin:OnHide()
	CallbackRegistrantMixin.OnHide(self);
	IconSelectorPopupFrameTemplateMixin.OnHide(self);

	if self.iconDataProvider ~= nil then
		self.iconDataProvider:Release();
		self.iconDataProvider = nil;
	end

	self.selectedTabData = nil;

	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB);
end

function BankPanelTabSettingsMenuMixin:RefreshIconDataProvider()
	if self.iconDataProvider == nil then
		self.iconDataProvider = CreateAndInitFromMixin(IconDataProviderMixin, IconDataProviderExtraType.None);
	end

	return self.iconDataProvider;
end

function BankPanelTabSettingsMenuMixin:Update()
	if not self.selectedTabData then
		return;
	end

	self.BorderBox.EditBoxHeaderText:SetText(self.selectedTabData.tabNameEditBoxHeader);
	self.BorderBox.IconSelectorEditBox:SetText(self.selectedTabData.name);
	self.BorderBox.IconSelectorEditBox:HighlightText();

	local defaultIconSelected = self.selectedTabData.icon == QUESTION_MARK_ICON;
	if defaultIconSelected then
		local initialIndex = 1;
		self.IconSelector:SetSelectedIndex(initialIndex);
		self.BorderBox.SelectedIconArea.SelectedIconButton:SetIconTexture(self:GetIconByIndex(initialIndex));
	else
		self.IconSelector:SetSelectedIndex(self:GetIndexOfIcon(self.selectedTabData.icon));
		self.BorderBox.SelectedIconArea.SelectedIconButton:SetIconTexture(self.selectedTabData.icon);
	end

	local getSelection = GenerateClosure(self.iconDataProvider.GetIconByIndex, self.iconDataProvider);
	local getNumSelections = GenerateClosure(self.iconDataProvider.GetNumIcons, self.iconDataProvider);
	self.IconSelector:SetSelectionsDataProvider(getSelection, getNumSelections);
	self.IconSelector:ScrollToSelectedIndex();

	self:SetSelectedIconText();

	self:InitDepositSettingCheckboxes();
	self.DepositSettingsMenu.ExpansionFilterDropdown:Refresh();
end

function BankPanelTabSettingsMenuMixin:SetSelectedTab(selectedTabID)
	local alreadySelected = self:GetSelectedTabID() == selectedTabID;
	if alreadySelected then
		return;
	end

	self.selectedTabData = self:GetBankPanel():GetTabData(selectedTabID);

	if self:IsShown() then
		self:Update();
	end
end

function BankPanelTabSettingsMenuMixin:GetSelectedTabID()
	return self.selectedTabData and self.selectedTabData.ID;
end

function BankPanelTabSettingsMenuMixin:CancelButton_OnClick()
	IconSelectorPopupFrameTemplateMixin.CancelButton_OnClick(self);

	PlaySound(SOUNDKIT.GS_TITLE_OPTION_OK);
end

function BankPanelTabSettingsMenuMixin:OkayButton_OnClick()
	self:UpdateBankTabSettings();
	PlaySound(SOUNDKIT.GS_TITLE_OPTION_OK);

	IconSelectorPopupFrameTemplateMixin.OkayButton_OnClick(self);
end

function BankPanelTabSettingsMenuMixin:UpdateBankTabSettings(itemID)
	-- itemID is optional
	local tabData = self:GetSelectedTabData();
	if not tabData then
		return;
	end

	local bankType = tabData.bankType;
	local tabID = tabData.ID;
	local tabIcon = self:GetNewTabIcon();
	local tabName = self:GetNewTabName();
	local depositFlags = self:GetNewTabDepositFlags();
	C_Bank.UpdateBankTabSettings(bankType, tabID, tabName, tabIcon, depositFlags, itemID);
end

function BankPanelTabSettingsMenuMixin:GetNewTabName()
	return self.BorderBox.IconSelectorEditBox:GetText() or "";
end

function BankPanelTabSettingsMenuMixin:GetNewTabIcon()
	return self.BorderBox.SelectedIconArea.SelectedIconButton:GetIconTexture() or QUESTION_MARK_ICON;
end

function BankPanelTabSettingsMenuMixin:GetNewTabDepositFlags()
	local depositFlags = 0;
	for index, checkBox in ipairs(self.DepositSettingsMenu.DepositSettingsCheckboxes) do
		local isValidSetting = checkBox.settingFlag ~= nil;
		if isValidSetting then
			local setDepositFlag = checkBox:GetChecked();
			depositFlags = FlagsUtil.Combine(depositFlags, checkBox.settingFlag, setDepositFlag);
		end
	end

	local expansionFlags = self.DepositSettingsMenu.ExpansionFilterDropdown:GetFilterValue();
	if expansionFlags then
		local setFlag = true;
		depositFlags = FlagsUtil.Combine(depositFlags, expansionFlags, setFlag);
	end

	return depositFlags;
end

function BankPanelTabSettingsMenuMixin:InitDepositSettingCheckboxes()
	local tabData = self:GetSelectedTabData();
	if not tabData then
		return;
	end

	local depositFlags = tabData.depositFlags;
	for index, checkBox in ipairs(self.DepositSettingsMenu.DepositSettingsCheckboxes) do
		local isValidSetting = checkBox.settingFlag ~= nil;
		checkBox:SetEnabled(isValidSetting);
		checkBox:SetChecked(isValidSetting and FlagsUtil.IsSet(depositFlags, checkBox.settingFlag) or false);
	end
end

function BankPanelTabSettingsMenuMixin:GetSelectedTabData()
	return self.selectedTabData;
end

local BankTabExpansionFilterTypes = {
	["All"] = 0,
	["ExpansionCurrent"] = Enum.BagSlotFlags.ExpansionCurrent,
	["ExpansionLegacy"] = Enum.BagSlotFlags.ExpansionLegacy,
};

local BankTabExpansionFilterOrder = {
	BankTabExpansionFilterTypes.All,
	BankTabExpansionFilterTypes.ExpansionCurrent,
	BankTabExpansionFilterTypes.ExpansionLegacy,
};

local BankTabExpansionFilterTypeNames = {
	[BankTabExpansionFilterTypes.All] = BANK_TAB_EXPANSION_FILTER_ALL,
	[BankTabExpansionFilterTypes.ExpansionCurrent] = BANK_TAB_EXPANSION_FILTER_CURRENT,
	[BankTabExpansionFilterTypes.ExpansionLegacy] = BANK_TAB_EXPANSION_FILTER_LEGACY,
};

BankTabDepositSettingsMenuMixin = {};

function BankTabDepositSettingsMenuMixin:OnLoad()
	self.ExpansionFilterDropdown:SetWidth(110);
end

function BankTabDepositSettingsMenuMixin:OnShow()
	self.ExpansionFilterDropdown:Refresh();
end

BankPanelTabSettingsExpansionFilterDropdownMixin = {};

local function GetCurrentFilterType(tabData)
	local filterType = 0;
	for index, filterValue in ipairs(BankTabExpansionFilterOrder) do
		filterType = FlagsUtil.Combine(filterType, filterValue, FlagsUtil.IsSet(tabData.depositFlags, filterValue));
	end
	return filterType;
end

function BankPanelTabSettingsExpansionFilterDropdownMixin:Refresh()
	local tabData = self:GetSelectedTabData();
	if not tabData then
		return;
	end

	self:SetFilterValue(GetCurrentFilterType(tabData));

	local function IsSelected(filterType)
		return self:GetFilterValue() == filterType;
	end

	local function SetSelected(filterType)
		self:SetFilterValue(filterType);
	end

	self:SetupMenu(function(dropdown, rootDescription)
		rootDescription:SetTag("MENU_BANK_EXPANSION_FILTER");

		for index, filterType in ipairs(BankTabExpansionFilterOrder) do
			rootDescription:CreateRadio(BankTabExpansionFilterTypeNames[filterType], IsSelected, SetSelected, filterType);
		end
	end);
end

function BankPanelTabSettingsExpansionFilterDropdownMixin:GetSelectedTabData()
	local settingsMenu = self:GetParent():GetParent();
	return settingsMenu:GetSelectedTabData();
end

function BankPanelTabSettingsExpansionFilterDropdownMixin:GetFilterValue()
	return self.selectedValue;
end

function BankPanelTabSettingsExpansionFilterDropdownMixin:SetFilterValue(value)
	self.selectedValue = value;
end

BankPanelCheckboxMixin = {};

function BankPanelCheckboxMixin:OnShow()
	self:Init();
end

function BankPanelCheckboxMixin:OnClick()
	local clickSound = self:GetChecked() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON;
	PlaySound(clickSound);
end

function BankPanelCheckboxMixin:Init()
	if self.fontObject then
		self.Text:SetFontObject(self.fontObject);
	end

	if self.textWidth then
		self.Text:SetWidth(self.textWidth);
	end

	if self.maxTextLines then
		self.Text:SetMaxLines(self.maxTextLines);
	end

	if self.text then
		self.Text:SetText(self.text);
	end
end

BankPanelIncludeReagentsCheckboxMixin = CreateFromMixins(BankPanelCheckboxMixin);

function BankPanelIncludeReagentsCheckboxMixin:OnShow()
	BankPanelCheckboxMixin.OnShow(self);
	self:SetChecked(GetCVarBool("bankAutoDepositReagents"));
end

function BankPanelIncludeReagentsCheckboxMixin:OnClick()
	BankPanelCheckboxMixin.OnClick(self);
	SetCVar("bankAutoDepositReagents", self:GetChecked());
end

function BankPanelIncludeReagentsCheckboxMixin:SetEnabledState(enable)
	self:SetEnabled(enable);
	self:Refresh();
end

function BankPanelIncludeReagentsCheckboxMixin:Refresh()
	self:SetShown(self:IsEnabled());
end

BankCleanUpConfirmationPopupMixin = CreateFromMixins(BankPanelSystemMixin);

function BankCleanUpConfirmationPopupMixin:OnShow()
	self:RefreshConfirmationText();
	self:Layout();
	self:RegisterEvent("GLOBAL_MOUSE_DOWN");
	if InputUtil.IsGamepadUIEnabled() then
		GamepadMode.FrameControlsManager:HandlePopupShown(self);
	end
end

function BankCleanUpConfirmationPopupMixin:OnHide()
	self:UnregisterEvent("GLOBAL_MOUSE_DOWN");
	if InputUtil.IsGamepadUIEnabled() then
		GamepadMode.FrameControlsManager:HandlePopupHide(self);
	end
end

function BankCleanUpConfirmationPopupMixin:OnEvent(event)
	if event == "GLOBAL_MOUSE_DOWN" and self:IsShown() and
		not DoesAncestryIncludeAny(self, GetMouseFoci()) then
		StaticPopupSpecial_Hide(self);
	end
end

function BankCleanUpConfirmationPopupMixin:OnLoad()
	self.AcceptButton:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.UI_BAG_SORTING_01);
		local shouldShowConfirmationPopup = not self.HidePopupCheckbox.Checkbox:GetChecked();
		SetCVar("bankConfirmTabCleanUp", shouldShowConfirmationPopup);

		C_Container.SortBank(self:GetActiveBankType());
		StaticPopupSpecial_Hide(self);
	end);

	self.CancelButton:SetScript("OnClick", function()
		StaticPopupSpecial_Hide(self);
	end);

	self.HidePopupCheckbox.Checkbox:SetScript("OnShow", function(self)
		BankPanelCheckboxMixin.OnShow(self);

		-- The player may click the checkbox but then re-enable the popup in the same play session, so let's just refresh it in the OnShow
		local shouldShowConfirmationPopup = GetCVarBool("bankConfirmTabCleanUp");
		self:SetChecked(not shouldShowConfirmationPopup);
	end);

	self:RegisterForTransitions();
end

function BankCleanUpConfirmationPopupMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetupGamepad, self));
end

function BankCleanUpConfirmationPopupMixin:SetupGamepad()
	self.useCustomNavigation = true;
	self.disableFrameFocusPagingWhenFocused = true;

	self.bindings = GamepadMode.CreateBindingGroup("CleanupConfirmationBindings");
	self.bindings:BlockEverything();
	self.bindings:AddFunctionBinding(GAMEPAD_FACE_BOTTOM, function() self.AcceptButton:Click() end);
	self.bindings:AddFunctionBinding(GAMEPAD_FACE_RIGHT, function() self.CancelButton:Click() end);
	self.bindings:AddFunctionBinding(GAMEPAD_FACE_TOP, function() self.HidePopupCheckbox.Checkbox:Click() end);

	self.continueIcon = GamepadMode.AddGamepadIconToButton(self.AcceptButton, GAMEPAD_FACE_BOTTOM);
	self.cancelIcon = GamepadMode.AddGamepadIconToButton(self.CancelButton, GAMEPAD_FACE_RIGHT);
	self.toggleIcon = GamepadMode.AddGamepadIconToButton(self.HidePopupCheckbox.Checkbox, GAMEPAD_FACE_TOP);

	GamepadMode.SetGamepadIconShown(self.continueIcon, false);
	GamepadMode.SetGamepadIconShown(self.cancelIcon, false);
	GamepadMode.SetGamepadIconShown(self.toggleIcon, false);

	self.FocusGamepad = function()
		GamepadMode.SetGamepadIconShown(self.continueIcon, true);
		GamepadMode.SetGamepadIconShown(self.cancelIcon, true);
		GamepadMode.SetGamepadIconShown(self.toggleIcon, true);
		self.toggleIcon:ClearAllPoints();
		self.toggleIcon:SetPoint("RIGHT", self.HidePopupCheckbox.Checkbox, "LEFT", -10, 0);
		GamepadMode.ActivateBindingGroup(self.bindings);
	end

	self.UnfocusGamepad = function()
		GamepadMode.DeactivateBindingGroup(self.bindings);
		GamepadMode.SetGamepadIconShown(self.continueIcon, false);
		GamepadMode.SetGamepadIconShown(self.cancelIcon, false);
		GamepadMode.SetGamepadIconShown(self.toggleIcon, false);
	end
end

function BankCleanUpConfirmationPopupMixin:RefreshConfirmationText()
	local selectedTabData = self:GetBankPanel():GetSelectedTabData();
	self.Text:SetText(selectedTabData and selectedTabData.tabCleanupConfirmation or BANK_CONFIRM_CLEANUP_PROMPT);
end

BankAutoSortButtonMixin = CreateFromMixins(BankPanelSystemMixin);

function BankAutoSortButtonMixin:OnEnter()
	self:ShowBestTooltipForBankType();
end

function BankAutoSortButtonMixin:ShowBestTooltipForBankType()
	GameTooltip:SetOwner(self);

	local bestTooltipTextForBankType = (self:GetActiveBankType() == Enum.BankType.Account) and BAG_CLEANUP_ACCOUNT_BANK or BAG_CLEANUP_BANK;
	GameTooltip:SetText(bestTooltipTextForBankType);
	GameTooltip:Show();
end

function BankAutoSortButtonMixin:OnLeave()
	GameTooltip_Hide();
end

function BankAutoSortButtonMixin:OnClick()
	PlaySound(SOUNDKIT.UI_BAG_SORTING_01);
	self:AutoSortBank();
end

function BankAutoSortButtonMixin:AutoSortBank()
	local bankType = self:GetActiveBankType();
	local hasTabsToSort = bankType and C_Bank.FetchNumPurchasedBankTabs(bankType) > 0;
	if not hasTabsToSort then
		return;
	end

	if GetCVarBool("bankConfirmTabCleanUp") and not self.skipAutoSortConfirmation then
		StaticPopupSpecial_Show(BankCleanUpConfirmationPopup);
	else
		C_Container.SortBank(bankType);
	end
end
