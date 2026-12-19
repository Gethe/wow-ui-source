local PURCHASE_TAB_ID = -1;

BankPanelMixin = CreateFromMixins(BankPanelBaseMixin);

local MainlineBankPanelEvents = {
	"BAG_UPDATE",
	"BANK_TAB_SETTINGS_UPDATED",
	"ITEM_LOCK_CHANGED",
	"BANK_TABS_CHANGED",
};

function BankPanelMixin:OnLoad()
	BankPanelBaseMixin.OnLoad(self);
	self.bankTabPool = CreateFramePool("BUTTON", self, "BankPanelTabTemplate");

	local function BankItemButtonResetter(itemButtonPool, itemButton)
		itemButton.isInitialized = false;
		Pool_HideAndClearAnchors(itemButtonPool, itemButton);
	end

	local itemButtonTemplate = self.itemButtonTemplate or "BankItemButtonTemplate";
	self.itemButtonPool = CreateFramePool("ItemButton", self, itemButtonTemplate, BankItemButtonResetter);
end

function BankPanelMixin:OnShow()
	BankPanelBaseMixin.OnShow(self);
	FrameUtil.RegisterFrameForEvents(self, MainlineBankPanelEvents);
end

function BankPanelMixin:OnHide()
	BankPanelBaseMixin.OnHide(self);
	FrameUtil.UnregisterFrameForEvents(self, MainlineBankPanelEvents);
	self.TabSettingsMenu:Hide();
end

function BankPanelMixin:SetItemDisplayEnabled(enable)
	if not enable then
		self.itemButtonPool:ReleaseAll();
	end

	if(self.AutoDepositFrame) then
		local autoDepositSupported = C_Bank.DoesBankTypeSupportAutoDeposit(self.bankType);
		self.AutoDepositFrame:SetEnabled(enable and autoDepositSupported);
		self.AutoDepositFrame:SetShown(enable and autoDepositSupported);
	end
end

function BankPanelBaseMixin:HideAllPrompts()
	for _, prompt in ipairs(self.Prompts) do
		prompt:Hide();
	end
end

function BankPanelMixin:RefreshBankPanel()
	self:HideAllPrompts();

	if self:ShouldShowLockPrompt() then
		self:ShowLockPrompt();
		return;
	end

	if self:ShouldShowPurchasePrompt() then
		self:ShowPurchasePrompt();
		return;
	end

	local noTabSelected = self.selectedTabID == nil;
	if noTabSelected then
		return;
	end

	self:SetHeaderEnabled(true);
	self:SetItemDisplayEnabled(true);
	self:SetMoneyFrameEnabled(true);
	self:GenerateItemSlotsForSelectedTab();
end

function BankPanelMixin:SetMoneyFrameEnabled(enable)
	if self.MoneyFrame then
		self.MoneyFrame:SetEnabled(enable);
	end
end

function BankPanelMixin:SetHeaderEnabled(enabled)
	if self.Header then
		self.Header:SetShown(enabled);

		if enabled then
			self:RefreshHeaderText();
		end
	end
end

function BankPanelMixin:MarkDirty()
	self._isDirty = true;
	self:SetScript("OnUpdate", self.OnUpdate);
end

function BankPanelMixin:Clean()
	if not self._isDirty then
		return;
	end

	local hasItemSlots = self.itemButtonPool:GetNumActive() > 0;
	if hasItemSlots then
		self:RefreshAllItemsForSelectedTab();
	else
		-- Newly purchased bank tabs may need to have item slots generated
		self:GenerateItemSlotsForSelectedTab();
	end

	self._isDirty = false;
	self:SetScript("OnUpdate", nil);
end

function BankPanelMixin:OnUpdate()
	self:Clean();
end

function BankPanelMixin:OnEvent(event, ...)
	BankPanelBaseMixin.OnEvent(self, event, ...);
	-- Generic "Bank tabs have changed" event. Beyond the bank type, the specific change is
	-- unknown, and may or may not be relevant. Reconstruct state.
	if event == "BANK_TABS_CHANGED"	then
		local bankType = ...;
		if bankType == self.bankType then
			self:Reset();
		end
	elseif event == "BANK_TAB_SETTINGS_UPDATED" then
		local bankType = ...;
		if bankType == self.bankType then
			self.TabSettingsMenu:Hide();
			self:FetchPurchasedBankTabData();
			self:RefreshBankTabs();
			self:RefreshHeaderText();
		end
	elseif event == "BAG_UPDATE" then
		local containerID = ...;
		if self.selectedTabID == containerID then
			self:MarkDirty();
		end
	elseif event == "ITEM_LOCK_CHANGED" then
		local containerID, containerSlotID = ...;
		local itemButton = self:FindItemButtonByBankTabAndContainerSlotID(containerID, containerSlotID);
		if itemButton then
			itemButton:Refresh();
		end
	end
end

function BankPanelMixin:InitializePurchaseTab(bankType)
	if(self.PurchaseTab) then
		local purchaseTabData =
		{
			ID = PURCHASE_TAB_ID,
			bankType = bankType,
		};
		self.PurchaseTab:Init(purchaseTabData);
	end
end

function BankPanelMixin:SetBankType(bankType)
	self:InitializePurchaseTab(bankType);
	BankPanelBaseMixin.SetBankType(self, bankType);
end

function BankPanelMixin:RefreshHeaderText()
	if(self.Header) then
		local selectedBankTabData = self:GetTabData(self.selectedTabID);
		self.Header.Text:SetText(selectedBankTabData and selectedBankTabData.name or "");
	end
end

function BankPanelMixin:ShouldShowLockPrompt()
	return self:IsBankTypeLocked();
end

function BankPanelMixin:ShowLockPrompt()
	self.TabSettingsMenu:Hide();
	self:SetHeaderEnabled(false);
	self:SetItemDisplayEnabled(false);
	self:SetMoneyFrameEnabled(false);
	self.LockPrompt:Show();
end

function BankPanelMixin:ShouldShowPurchasePrompt()
	return self.PurchaseTab and self.PurchaseTab:IsSelected() and C_Bank.CanPurchaseBankTab(self.bankType);
end

function BankPanelMixin:ShowPurchasePrompt()
	self.TabSettingsMenu:Hide();
	self:SetHeaderEnabled(false);
	self:SetItemDisplayEnabled(false);
	self:SetMoneyFrameEnabled(false);
	self.PurchasePrompt:Show();
end

function BankPanelMixin:Reset()
	BankPanelBaseMixin.Reset(self);
	self:SelectFirstAvailableTab();
	self:RefreshBankTabs();
	self:RefreshBankPanel();
end

function BankPanelMixin:SelectFirstAvailableTab()
	local hasPurchasedTabs = self.purchasedBankTabData and #self.purchasedBankTabData > 0;
	if hasPurchasedTabs then
		self:SelectTab(self.purchasedBankTabData[1].ID);
	elseif C_Bank.CanPurchaseBankTab(self.bankType) then
		self:SelectTab(PURCHASE_TAB_ID);
	end
end

function BankPanelMixin:RefreshBankTabs()
	self.bankTabPool:ReleaseAll();

	local lastBankTab;
	-- List purchased tabs first...
	if self.purchasedBankTabData then
		for index, bankTabData in ipairs(self.purchasedBankTabData) do
			local newBankTab = self.bankTabPool:Acquire();

			if lastBankTab == nil then
				newBankTab:SetPoint("TOPLEFT", self, "TOPRIGHT", 2, -25);
			else
				newBankTab:SetPoint("TOPLEFT", lastBankTab, "BOTTOMLEFT", 0, -17);
			end
			
			newBankTab:Init(bankTabData);
			newBankTab:Show();
			lastBankTab = newBankTab;
		end
	end

	-- ...followed by the button to purchase a new tab (if applicable)
	local showPurchaseTab = not self:IsBankTypeLocked() and not C_Bank.HasMaxBankTabs(self.bankType);
	if showPurchaseTab then
		if lastBankTab == nil then
			self.PurchaseTab:SetPoint("TOPLEFT", self, "TOPRIGHT", 2, -25);
		else
			self.PurchaseTab:SetPoint("TOPLEFT", lastBankTab, "BOTTOMLEFT", 0, -17);
		end

		self.PurchaseTab:SetEnabledState(C_Bank.CanPurchaseBankTab(self.bankType));
		self.PurchaseTab:Show();
	else
		self.PurchaseTab:Hide();
	end
end

function BankPanelMixin:GenerateAndPlaceOnePageOfItemButtons(numColumns, totalSlots, bagID, isFirstButton, currentColumn, slotIDOffset, firstButtonXOffset)
	local useUniformItemSlotSpacing = self.useUniformItemSlotSpacing;
	local numSubColumns = 2;
	local lastCreatedButton = nil;
	local rowStartButton = nil;
	for containerSlotID = slotIDOffset + 1, slotIDOffset + totalSlots do
		local button = self.itemButtonPool:Acquire();
		local needNewRow = (containerSlotID % numColumns) == 1;
		if isFirstButton then
			local xOffset, yOffset = firstButtonXOffset, -63;
			button:SetPoint("TOPLEFT", self, "TOPLEFT", currentColumn * xOffset, yOffset);
			rowStartButton = button;
			isFirstButton = false;
		elseif needNewRow then
			local xOffset, yOffset = 0, -10;
			button:SetPoint("TOPLEFT", rowStartButton, "BOTTOMLEFT", xOffset, yOffset);
			rowStartButton = button;
			currentColumn = 1;
		else
			currentColumn = currentColumn + 1;

			local xOffset, yOffset = 8, 0;
			if not useUniformItemSlotSpacing then
				-- We reached the last subcolumn, time to add space for a new "big" column
				local startNewBigColumn = (currentColumn % numSubColumns == 1);
				if startNewBigColumn then
					xOffset = 19;
				end
			else
				xOffset = 13;
			end
			button:SetPoint("TOPLEFT", lastCreatedButton, "TOPRIGHT", xOffset, yOffset);
		end
		lastCreatedButton = button;
		button:Init(self.bankType, bagID, containerSlotID - slotIDOffset);
		button:Show();
	end
end

function BankPanelMixin:GenerateItemSlotsForSelectedTab()
	self.itemButtonPool:ReleaseAll();

	if not self.selectedTabID or self.selectedTabID == PURCHASE_TAB_ID then
		EventRegistry:TriggerEvent("BankPanelMixin.PageInfoChanged", 1);
		return;
	end

	EventRegistry:TriggerEvent("BankPanelMixin.PageInfoChanged", 1);
		local numColumns = 14;
		local totalSlots = C_Container.GetContainerNumSlots(self.selectedTabID);
		local isFirstButton = true;
		local currentColumn = 1;
		local slotIDOffset = 0;
		local firstButtonXOffset = 26;
		self:GenerateAndPlaceOnePageOfItemButtons(numColumns, totalSlots, self.selectedTabID, isFirstButton, currentColumn, slotIDOffset, firstButtonXOffset);
end

function BankPanelMixin:EnumerateValidItems()
	return self.itemButtonPool:EnumerateActive();
end
