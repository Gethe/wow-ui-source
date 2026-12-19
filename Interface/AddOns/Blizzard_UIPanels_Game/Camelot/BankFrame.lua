local GridHeaderMixin = import('Blizzard_PaginatedContainerGrid.GridHeaderMixin');
local GridEntryMixin = import('Blizzard_PaginatedContainerGrid.GridEntryMixin');

StaticPopupDialogs["CONFIRM_BUY_BANK_TAB"] = {
	text = CONFIRM_BUY_BANK_SLOT, 	-- Text is dynamically updated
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

bankFrameWidthOverride = 560;

BankFrameMixin = CreateFromMixins(BankFrameBaseMixin);

function BankFrameMixin:OnShowOrHideBagCost()
	local bankType = self:GetActiveBankType();
	local numPurchasedBankTabs = C_Bank.FetchNumPurchasedBankTabs(bankType);
	if (numPurchasedBankTabs >= C_Bank.FetchMaxNumBankTabs(bankType) or (bankType == Enum.BankType.Account and numPurchasedBankTabs == 0)) then
		self.BankPanel.MoneyDisplay:Hide();
		self.BankPanel.BagCost:Hide();
		self.BankPanel.PurchaseButton:Hide();
	else
		self.BankPanel.MoneyDisplay:Show();
		self.BankPanel.BagCost:Show();
		if not InputUtil:IsGamepadUIEnabled() then
			self.BankPanel.PurchaseButton:Show();
		end
	end

	if InputUtil:IsGamepadUIEnabled() then
		self.BankPanel.PurchaseButton:Hide();
	end
end

function BankFrameMixin:OnLoad()
	BankFrameBaseMixin.OnLoad(self);
	self:RegisterForTransitions();
	self.Background:SetPoint("BOTTOMRIGHT", 0);
end

function BankFrameMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetupGamepad, self));
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitializeGamepad, self));
	InputUtil.RegisterGamepadUninit(self, GenerateClosure(self.UninitializeGamepad, self));
end

function BankFrameMixin:SetupGamepad()
	self.footer = GamepadSharedUtility.CreatePromptedBindingFooter(self, "BankFrameFooter");
	local purchaseSlot = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_LEFT, GenerateClosure(self.BeginSlotPurchaseFlow, self), 	BANKSLOTPURCHASE);
	purchaseSlot:AddCondition(GenerateClosure(self.IsLockedSlotSelected, self));
	purchaseSlot:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	self.footer:AddPromptedBinding(purchaseSlot);
	self.BankPanel:AddGamepadBindings(self.footer);
	self.footer:AddStandardBackPrompt(FRAME_ACTION_CLOSE);
	self.footer:Finalize();
end

function BankFrameMixin:IsLockedSlotSelected()
	local currentButton = SmartNavigation:GetCurrentButton();
	return currentButton and currentButton.IsPurchased and not currentButton:IsPurchased();
end

function BankFrameMixin:InitializeGamepad()
	self.CloseButton:Hide();
	self.BankPanel.MoneyDisplay:Refresh();
	self.Background:SetPoint("BOTTOMRIGHT", 0, 0);
end

function BankFrameMixin:UninitializeGamepad()
	self.CloseButton:Show();
	self.Background:SetPoint("BOTTOMRIGHT", 0, 30);
end

function BankFrameMixin:FocusGamepad()
	self.footer:ShowAndActivateBindings();
	self.BankPanel:FocusGamepad();
end

function BankFrameMixin:UnfocusGamepad()
	self.footer:HideAndDeactivateBindings();
	self.BankPanel:UnfocusGamepad();
end

function BankFrameMixin:OnShow()
	BankFrameBaseMixin.OnShow(self);
	EventRegistry:RegisterFrameEventAndCallback("CURSOR_CHANGED", self.OnCursorChanged, self);
	EventRegistry:RegisterCallback("BankPanelMixin.ShowOrHideBagCost", self.OnShowOrHideBagCost, self);
	self.BankPanel.MoneyDisplay:Refresh();
end

function BankFrameMixin:OnHide()
	EventRegistry:UnregisterFrameEventAndCallback("CURSOR_CHANGED",self);
	EventRegistry:UnregisterCallback("BankPanelMixin.ShowOrHideBagCost", self);
	BankFrameBaseMixin.OnHide(self);
end

function BankFrameMixin:OnCursorChanged()
	if self.footer then
		self.footer:Refresh();
	end
end

function BankFrameMixin:BeginSlotPurchaseFlow()
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION);
	StaticPopup_Show("CONFIRM_BUY_BANK_TAB", nil, nil, { bankType = self:GetActiveBankType() });
end

function BankFrameMixin:GenerateBankTypeTabs()
	BankFrameBaseMixin.GenerateBankTypeTabs(self);
	self:SetTabIDToBankType(1, Enum.BankType.Character);
	-- TODO: Add new templatized tab system from Lior.
	-- self:SetTabIDToBankType(accountBankTabId, Enum.BankType.Account);
end

function BankFrameMixin:SelectDefaultTab()
	BankFrameBaseMixin.SelectDefaultTab(self);
	self:SetTab(1); -- TODO: Default bank choice
	self.BankPanel:AutoPurchaseFirstFreeTab();
end

CamelotBankPanelItemButtonMixin = {};

function CamelotBankPanelItemButtonMixin:Init(gridEntryData)
	GridEntryMixin.Init(self, gridEntryData);
	local bankType = nil; -- Buttons are informed of bank type as part of bank flow.
	BankPanelItemButtonMixin.Init(self, bankType, gridEntryData.containerId, gridEntryData.containerSlotId);
end

function CamelotBankPanelItemButtonMixin:Release()
	GridEntryMixin.Release(self);
	BankPanelItemButtonMixin.Release(self);
end

function CamelotBankPanelItemButtonMixin:Refresh()
	GridEntryMixin.Refresh(self);
	BankPanelItemButtonMixin.Refresh(self);

	local normalTexture = self:GetNormalTexture();
	if normalTexture then
		local normalAtlas = self.itemInfo and "bank-frame-bag-slotframe" or "bank-frame-item-slotframe";
		normalTexture:SetAtlas(normalAtlas, TextureKitConstants.IgnoreAtlasSize);
	end
end

function CamelotBankPanelItemButtonMixin:GetBackgroundTexture()
	return self.Background;
end

BankItemButtonBagMixin = {};

function BankItemButtonBagMixin:OnLoad()
	self:RegisterForDrag("LeftButton");
	self:RegisterForClicks("LeftButtonUp","RightButtonUp");
end

function BankItemButtonBagMixin:OnEnter()
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	if self.DisabledOverlay and self.DisabledOverlay:IsShown() then
		GameTooltip:SetText(self.tooltipText);
	else
		if not self.containerId or not GameTooltip:SetBagItem(self.containerId, self.containerSlotId) then
			GameTooltip:SetText(self.tooltipText);
		end
	end
	GameTooltip:Show();
	CursorUpdate(self);
end

function BankItemButtonBagMixin:OnLeave()
	GameTooltip:Hide();
	ResetCursor();
end

function BankItemButtonBagMixin:OnClickInternal()
	if self.containerId then
		C_Container.PickupContainerItem(self.containerId, self.containerSlotId);
	end
end

function BankItemButtonBagMixin:Pickup()
	self:OnClickInternal();
end

function BankItemButtonBagMixin:OnClick()
	if (IsModifiedClick("PICKUPITEM")) then
		self:Pickup();
	else
		self:OnClickInternal();
	end
end

function BankItemButtonBagMixin:Refresh()
	GridHeaderMixin.Refresh(self);
	if (self:IsPurchased()) then
		-- We have bought this bag!
		self.DisabledOverlay:SetShown(false);
		self.tooltipText = BANK_BAG;
	else
		-- This bag is unbought!
		self.DisabledOverlay:SetShown(true);
		self.tooltipText = BANK_BAG_PURCHASE;
	end
end

function BankItemButtonBagMixin:Release()
	self.DisabledOverlay:SetShown(true);
	self.tooltipText = nil;
	GridHeaderMixin.Release(self);
end

BankBagCostMoneyDisplayMixin = {};

function BankBagCostMoneyDisplayMixin:Refresh()
	local bankType = self:GetParent():GetActiveBankType();
	if(not bankType) then
		return;
	end
	EventRegistry:TriggerEvent("BankPanelMixin.ShowOrHideBagCost");
	local tabData = bankType and C_Bank.FetchNextPurchasableBankTabData(bankType) or nil;
	if tabData then
		MoneyFrame_Update(self, tabData.tabCost);
		SetMoneyFrameColorByFrame(self, tabData.canAfford and "white" or "red");
	end
end

local BankPurchasePromptEvents = {
	"PLAYER_MONEY",
};

function BankBagCostMoneyDisplayMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, BankPurchasePromptEvents);
end

function BankBagCostMoneyDisplayMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, BankPurchasePromptEvents);
end

function BankBagCostMoneyDisplayMixin:OnEvent(event, ...)
	if event == "PLAYER_MONEY" then
		self:Refresh();
	end
end

function BankBagCostMoneyDisplayMixin:OnLoad()
	SmallMoneyFrame_OnLoad(self);
	MoneyFrame_SetType(self, "STATIC");
end

BankFramePurchaseButtonMixin = {};

function BankFramePurchaseButtonMixin:OnClick()
	local bankFrame = self:GetParent():GetBankContainerFrame();
	bankFrame:BeginSlotPurchaseFlow();
end
