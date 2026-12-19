local ContainerGridLayoutStyle = import('Blizzard_PaginatedContainerGrid.GridLayoutStyle');

BankPanelMixin = CreateFromMixins(BankPanelBaseMixin);

local BankPanelNonGridHeight_GAMEPAD = 166;
local BankPanelNonGridHeight_MKB = 172; -- Space for purchase button
local BankPanelHeadersBelowSpacerHeight = 84 -- Block of space for heaaders. See: SetLayoutStyle(HeadersBelow)
local BankPanelSpacerMinHeight = 1 -- Minimum value of spacer height (XML elements are docked to the spacer, so it must have shape).

local CamelotBankPanelEvents = {
	"BANK_TABS_CHANGED",
	"BAG_UPDATE",
}

function BankPanelMixin:OnLoad()
	BankPanelBaseMixin.OnLoad(self);
	self.PaginatedContainerGrid:Init({
		EntryTemplateName = "CamelotBankItemButtonTemplate",
		EntryInitCallback = GenerateClosure(self.OnGridEntryInit, self),
		EntryReleaseCallback = GenerateClosure(self.OnGridEntryRelease, self),
		HeaderTemplateName = "BankItemButtonBagTemplate",
		HeaderInitCallback = GenerateClosure(self.OnGridHeaderInit, self),
		HeaderReleaseCallback = GenerateClosure(self.OnGridHeaderRelease, self),
		GridRefreshCallback = GenerateClosure(self.OnGridRefresh, self),
		GridRebuildCallback = GenerateClosure(self.OnGridRebuild, self),
	});
	self:RegisterForTransitions();
end

function BankPanelMixin:OnEvent(event, ...)
	BankPanelBaseMixin.OnEvent(self, event, ...);
	if event == "BANK_TABS_CHANGED" then
		local bankType = ...;
		if bankType == self.bankType then
			self:Reset();
			self.PaginatedContainerGrid:RefreshVisibleFrames();
			self.MoneyDisplay:Refresh();
		end
	elseif event == "BAG_UPDATE" then
		if self._promptedFooter then
			self._promptedFooter:Refresh();
		end
	end
end

function BankPanelMixin:Reset()
	BankPanelBaseMixin.Reset(self);
	if self._promptedFooter then
		self._promptedFooter:Refresh();
	end
	self:UpdateFirstRenderState(self.bankType);
end

-- Bank slots begin unpurchased and the first slot (the bank, itself) must do so OnShow().
-- Thus, the initial frame show loads and focuses a slot that is not the top-left slot,
-- but is instead a locked bag slot (subsequently, when the bank slots do appear, the bag
-- slot remains selected and the UX is broken). In response to successful slot purchase,
-- perform a one-time force of focus to the true initial focus target. Also, reset that 
-- state in response to events so smoketests can reset the initial state and recreate it.
function BankPanelMixin:UpdateFirstRenderState(bankType)
	if not bankType then
		return;
	end

	if not self.firstSlotPurchase then
		self.firstSlotPurchase = {};
	end

	if not self.firstSlotPurchase[bankType] then
		self.firstSlotPurchase[bankType] = {
			detected = false,
			handled = false,
		};
	end

	local hasPurchasedFirstSlot = self.purchasedBankTabData and #self.purchasedBankTabData > 0;
	if not hasPurchasedFirstSlot then
		self.firstSlotPurchase[bankType].detected = false;
		self.firstSlotPurchase[bankType].handled = false;
		return;
	end

	self.firstSlotPurchase[bankType].detected = true;

	if InputUtil.IsGamepadUIEnabled() and not self.firstSlotPurchase[bankType].handled then
		local isFocused = GamepadMode.FrameControlsManager:GetActiveFrame() == self:GetBankContainerFrame();
		if isFocused and self.PaginatedContainerGrid:HasActiveEntries() then
			self.firstSlotPurchase[bankType].handled = true;
			SmartNavigation:SelectTopLeftButton();
		end
	end
end

function BankPanelMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetupGamepad, self));
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitializeGamepad, self));
	InputUtil.RegisterGamepadUninit(self, GenerateClosure(self.UninitializeGamepad, self));
	InputUtil.RegisterMKBInit(self, GenerateClosure(self.InitializeMkb, self));
end

function BankPanelMixin:SetupGamepad()
	SmartNavigation_MarkFrameIgnored(self.BankItemSearchBox);
end

function BankPanelMixin:InitializeGamepad()
	self.AutoSortButton:Hide();
	self.MoneyDisplay:SetPoint("RIGHT", self.PurchaseButton, "RIGHT", 0, 0);
	-- Future improvement: This could be driven by a user setting for alternate layouts
	self.PaginatedContainerGrid:SetLayoutStyle(ContainerGridLayoutStyle.HeadersInline);
end

function BankPanelMixin:InitializeMkb()
	self.MoneyDisplay:SetPoint("RIGHT", self.PurchaseButton, "LEFT", -2, 0);
	-- Future improvement: This could be driven by a user setting for alternate layouts
	self.PaginatedContainerGrid:SetLayoutStyle(ContainerGridLayoutStyle.HeadersBelow);
end

function BankPanelMixin:UninitializeGamepad()
	self.AutoSortButton:Show();
end

function BankPanelMixin:FocusGamepad()
	self.PaginatedContainerGrid:FocusGamepad();
	self:UpdateFirstRenderState(self.bankType);
end

function BankPanelMixin:UnfocusGamepad()
	self.PaginatedContainerGrid:UnfocusGamepad();
end

function BankPanelMixin:AddGamepadBindings(promptedBindingFooter)
	self._promptedFooter = promptedBindingFooter;
	promptedBindingFooter:AddPromptedBinding(self.PaginatedContainerGrid:CreateToggleBinding());
	promptedBindingFooter:AddPromptedBinding(self.PaginatedContainerGrid:CreateEquipContainerBinding());
	promptedBindingFooter:AddPromptedBinding(self.PaginatedContainerGrid:CreateJumpBackwardBinding());
	promptedBindingFooter:AddPromptedBinding(self.PaginatedContainerGrid:CreateJumpForwardBinding());
	promptedBindingFooter:AddPromptedBinding(self.PaginatedContainerGrid:CreatePageJumpBinding());
	promptedBindingFooter:AddPromptedBinding(self.BankItemSearchBox:SetupGamepadSearch());
	promptedBindingFooter:AddPromptedBindings(ItemButtonGamepadUtil.CreatePromptedBindings());
	-- Overrides "back" if valid
	local clearPickupItem = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_RIGHT, ClearCursor, FRAME_ACTION_BACK);
	clearPickupItem:AddCondition(CursorHasItem);
	clearPickupItem:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	promptedBindingFooter:AddPromptedBinding(clearPickupItem);
	local cleanUpBank = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_RIGHT_PRESS, GenerateClosure(self.AutoSortButton.OnClick, self.AutoSortButton), BAG_CLEANUP_BANK);
	promptedBindingFooter:AddPromptedBinding(cleanUpBank);
end

function BankPanelMixin:SetBankType(bankType)
	BankPanelBaseMixin.SetBankType(self, bankType);
	if bankType == Enum.BankType.Character then
		self.PaginatedContainerGrid:SetContainers({
			{Enum.BagIndex.CharacterBankTab_1, Enum.BagIndex.Characterbanktab, 1, false},
			{Enum.BagIndex.CharacterBankTab_2, Enum.BagIndex.Characterbanktab, 2, true},
			{Enum.BagIndex.CharacterBankTab_3, Enum.BagIndex.Characterbanktab, 3, true},
			{Enum.BagIndex.CharacterBankTab_4, Enum.BagIndex.Characterbanktab, 4, true},
			{Enum.BagIndex.CharacterBankTab_5, Enum.BagIndex.Characterbanktab, 5, true},
			{Enum.BagIndex.CharacterBankTab_6, Enum.BagIndex.Characterbanktab, 6, true},
			{Enum.BagIndex.CharacterBankTab_7, Enum.BagIndex.Characterbanktab, 7, true},
			{Enum.BagIndex.CharacterBankTab_8, Enum.BagIndex.Characterbanktab, 8, true},
			{Enum.BagIndex.CharacterBankTab_9, Enum.BagIndex.Characterbanktab, 9, true},
		});
	elseif bankType == Enum.BankType.Account then
		self.PaginatedContainerGrid:SetContainers({
			{Enum.BagIndex.AccountBankTab_1, Enum.BagIndex.Accountbanktab, 1, true},
			{Enum.BagIndex.AccountBankTab_2, Enum.BagIndex.Accountbanktab, 2, true},
			{Enum.BagIndex.AccountBankTab_3, Enum.BagIndex.Accountbanktab, 3, true},
			{Enum.BagIndex.AccountBankTab_4, Enum.BagIndex.Accountbanktab, 4, true},
			{Enum.BagIndex.AccountBankTab_5, Enum.BagIndex.Accountbanktab, 5, true},
			{Enum.BagIndex.AccountBankTab_6, Enum.BagIndex.Accountbanktab, 6, true},
			{Enum.BagIndex.AccountBankTab_7, Enum.BagIndex.Accountbanktab, 7, true},
			{Enum.BagIndex.AccountBankTab_8, Enum.BagIndex.Accountbanktab, 8, true},
			{Enum.BagIndex.AccountBankTab_9, Enum.BagIndex.Accountbanktab, 9, true},
		});
	end
end

function BankPanelMixin:OnShow()
	BankPanelBaseMixin.OnShow(self);
	FrameUtil.RegisterFrameForEvents(self, CamelotBankPanelEvents);
end

function BankPanelMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, CamelotBankPanelEvents);
	BankPanelBaseMixin.OnHide(self);
end

function BankPanelMixin:AutoPurchaseFirstFreeTab()
	local tabData = C_Bank.FetchNextPurchasableBankTabData(self.bankType);
	if tabData and tabData.tabCost <= 0 then
		C_Bank.PurchaseBankTab(self.bankType);
	end
end

function BankPanelMixin:OnGridHeaderInit(header)
	header.IsPurchased = GenerateClosure(self.GetTabData, self, header.id);
end

function BankPanelMixin:OnGridHeaderRelease(header)
	header.IsPurchased = nil;
end

function BankPanelMixin:OnGridEntryInit(entry)
	entry:SetBankType(self.bankType);
end

function BankPanelMixin:OnGridEntryRelease(entry)
end

function BankPanelMixin:OnGridRebuild()
	self:UpdateFirstRenderState(self.bankType);
end

function BankPanelMixin:OnGridRefresh(gridWidth, gridHeight, layoutStyle)
	local spacerHeight = (layoutStyle == ContainerGridLayoutStyle.HeadersBelow and BankPanelHeadersBelowSpacerHeight) or BankPanelSpacerMinHeight;
	self.LayoutHeadersBelowSpacer:SetHeight(spacerHeight);
	local newBankFrameHeight;
	if InputUtil.IsGamepadUIEnabled() then
		newBankFrameHeight = BankPanelNonGridHeight_GAMEPAD + gridHeight + spacerHeight;
	else
		newBankFrameHeight = BankPanelNonGridHeight_MKB + gridHeight + spacerHeight;
	end
	self.BagText:SetShown(layoutStyle == ContainerGridLayoutStyle.HeadersBelow);
	self:GetParent():SetSize(self:GetWidth(), newBankFrameHeight);
	self:SetSize(self:GetWidth(), newBankFrameHeight);
	UpdateUIPanelPositions(self:GetParent());
	SmartNavigation:RefreshButtonGroups();
	if self._promptedFooter then
		self._promptedFooter:Refresh();
	end
end

function BankPanelMixin:EnumerateValidItems()
	-- Items are entries in the grid.
	return self.PaginatedContainerGrid:EnumerateValidEntries();
end

function BankPanelMixin:CanEquipFocusedItem()
	if not BankPanelBaseMixin.CanEquipFocusedItem(self) then
		return false;
	end

	local focusedButton = SmartNavigation:GetCurrentButton();
	local focusedItemLocation = focusedButton and focusedButton.GetItemLocation and focusedButton:GetItemLocation();
	local isBag = focusedItemLocation and
		C_Item.DoesItemExist(focusedItemLocation) and
		C_Item.GetItemInventoryType(focusedItemLocation) == Enum.InventoryType.IndexBagType;
	if not isBag then
		return false;
	end

	local bankBagId, firstSlotId = nil, nil;
	if self.bankType == Enum.BankType.Character then
		bankBagId = Enum.BagIndex.Characterbanktab;
		firstSlotId = Enum.BagIndex.CharacterBankTab_1;
	elseif self.bankType == Enum.BankType.Account then
		bankBagId = Enum.BagIndex.Accountbanktab;
		firstSlotId = Enum.BagIndex.AccountBankTab_1;
	end
	for _, tabData in ipairs(self.purchasedBankTabData) do
		if C_Container.GetContainerItemInfo(bankBagId, tabData.ID - firstSlotId + 1) == nil then
			return true;
		end
	end
	return false;
end
