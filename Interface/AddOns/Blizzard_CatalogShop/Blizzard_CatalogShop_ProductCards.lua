local BYOB_CARD_ALPHA_NORMAL = 1.0;
local BYOB_CARD_ALPHA_DIMMED = 0.5;

--------------------------------------------------
-- CATALOG SHOP SECTION HEADER MIXIN
CatalogShopSectionHeaderMixin = {};
function CatalogShopSectionHeaderMixin:OnLoad()
end

function CatalogShopSectionHeaderMixin:Init()
end

function CatalogShopSectionHeaderMixin:SetHeaderText(elementData)
	if not elementData then
		return;
	end
	local sectionInfo = C_CatalogShop.GetCategorySectionInfo(elementData.categoryID, elementData.sectionID);
	if not sectionInfo then
		return;
	end
	self.headerText:SetText(sectionInfo.displayName);
end
function CatalogShopSectionHeaderMixin:UpdateTimeRemaining()
	-- Currently nothing to do for headers with time remaining.
end


--------------------------------------------------
-- CatalogShopSectionHeaderOptOutLinkMixin
CatalogShopSectionHeaderOptOutLinkMixin = {};
function CatalogShopSectionHeaderOptOutLinkMixin:OnLoad()
	self.Help:SetScript("OnEnter", self.OnInfoButton_Enter);
	self.Help:SetScript("OnLeave", self.OnInfoButton_Leave);
	self.Help:SetScript("OnClick", self.OnInfoButton_OnClick);
end

function CatalogShopSectionHeaderOptOutLinkMixin:OnClick(button)
end

function CatalogShopSectionHeaderOptOutLinkMixin:Init()
end

function CatalogShopSectionHeaderOptOutLinkMixin:SetHeaderText(elementData)
	if not elementData then
		return;
	end
	local sectionInfo = C_CatalogShop.GetCategorySectionInfo(elementData.categoryID, elementData.sectionID);
	if not sectionInfo then
		return;
	end
	self.headerText:SetText(sectionInfo.displayName);
	self.Help.tooltipHeader = sectionInfo.displayName;
end

function CatalogShopSectionHeaderOptOutLinkMixin:OnInfoButton_Enter()
	CatalogShopFrame:ShowTooltip(self, self.tooltipHeader, CATALOG_SHOP_PERSONALIZE_OPT_OUT_TOOLTIP);

end

function CatalogShopSectionHeaderOptOutLinkMixin:OnInfoButton_Leave()
	CatalogShopFrame:HideTooltip();
end

function CatalogShopSectionHeaderOptOutLinkMixin:OnInfoButton_OnClick()
	C_CatalogShop.OnLegalPersonalizedOptOutClicked();
end

function CatalogShopSectionHeaderOptOutLinkMixin:UpdateTimeRemaining()
	-- Currently nothing to do for headers with time remaining.
end

--------------------------------------------------
-- SMALL CATALOG SHOP SERVICES CARD MIXIN
SmallCatalogShopServicesCardMixin = {};
function SmallCatalogShopServicesCardMixin:OnLoad()
	SmallCatalogShopProductCardMixin.OnLoad(self);
end

local function ServicesCardLayout(card)
	local displayInfo = C_CatalogShop.GetCatalogShopProductDisplayInfo(card.productInfo.catalogShopProductID);

	-- Skip services-specific display for unknown (cross-game) licenses
	if displayInfo.hasUnknownLicense then
		return;
	end

	local container = card.ForegroundContainer;

	container.CircleIcon:Show();
	CatalogShopUtil.SetServicesContainerIcon(container.CircleIcon, displayInfo);
	container.CircleIconBorder:Show();

	if card.productInfo.bundleChildrenSize > 1 then
		container.ProductCounter:Show();
		container.ProductCounterText:Show();
		container.ProductCounterText:SetText(card.productInfo.bundleChildrenSize);
	end
end

function SmallCatalogShopServicesCardMixin:Layout()
	SmallCatalogShopProductCardMixin.Layout(self);
	ServicesCardLayout(self);
end


--------------------------------------------------
-- SMALL CATALOG SHOP SUBSCRIPTION CARD MIXIN
-- Both sub time and game time have the same display type, but their Atlases are distinct
SmallCatalogShopSubscriptionCardMixin = {};
function SmallCatalogShopSubscriptionCardMixin:OnLoad()
	SmallCatalogShopProductCardMixin.OnLoad(self);
end

local function SubTimeAndGameTimeCardLayout(card, useWideCardSettings)
	local container = card.ForegroundContainer;
	local displayInfo = C_CatalogShop.GetCatalogShopProductDisplayInfo(card.productInfo.catalogShopProductID);

	-- Subs and game time don't typically interact with the license system. Deferred time might, but the license can be ignored here.
	-- We shouldn't need to early exit like in other unknown license scenarios.

	local atlasWidth = 140;
	local atlasHeight = 140;

	container.RectIcon:ClearAllPoints();
	container.RectIcon:SetPoint("CENTER", 0, 40);
	container.RectIcon:SetSize(atlasWidth, atlasHeight);

	if card.productInfo.wideCardBGOverrideProductURL == nil or not useWideCardSettings then
		local timeTexture = CatalogShopUtil.GetTimeTexture(card.productInfo, card.productInfo.cardDisplayData.productType);
		if timeTexture then
			container.RectIcon:Show();
			container.RectIcon:SetAtlas(timeTexture);
		end
	else
		container.RectIcon:Hide();
	end
end

function SmallCatalogShopSubscriptionCardMixin:Layout()
	SmallCatalogShopProductCardMixin.Layout(self);
	SubTimeAndGameTimeCardLayout(self);
end


--------------------------------------------------
-- SMALL CATALOG SHOP GAME TIME CARD MIXIN
-- Both sub time and game time have the same display type, but their Atlases are distinct
SmallCatalogShopGameTimeCardMixin = {};
function SmallCatalogShopGameTimeCardMixin:OnLoad()
	SmallCatalogShopProductCardMixin.OnLoad(self);
end

function SmallCatalogShopGameTimeCardMixin:Layout()
	SmallCatalogShopProductCardMixin.Layout(self);
	SubTimeAndGameTimeCardLayout(self);
end


--------------------------------------------------
-- SMALL CATALOG SHOP TENDER CARD MIXIN
SmallCatalogShopTenderCardMixin = {};
function SmallCatalogShopTenderCardMixin:OnLoad()
	SmallCatalogShopProductCardMixin.OnLoad(self);
end

local function TenderCardLayout(card)
	local container = card.ForegroundContainer;
	local displayInfo = C_CatalogShop.GetCatalogShopProductDisplayInfo(card.productInfo.catalogShopProductID);
	local quantity = displayInfo and displayInfo.quantity or nil;

	-- Skip tender-specific display for unknown (cross-game) licenses or if the quantity is missing
	if displayInfo.hasUnknownLicense or (not quantity) then
		container.RectIcon:Hide();
		return;
	end

	container.RectIcon:ClearAllPoints();
	container.RectIcon:SetPoint("CENTER", 0, 40);

	local subTexture;
	subTexture = "tender-"..quantity;
	local atlasWidth = 140;
	local atlasHeight = 140;
	container.RectIcon:SetSize(atlasWidth, atlasHeight);

	if subTexture then
		container.RectIcon:Show();
		container.RectIcon:SetAtlas(subTexture);
	else
		container.RectIcon:Hide();
	end
end

function SmallCatalogShopTenderCardMixin:Layout()
	SmallCatalogShopProductCardMixin.Layout(self);
	TenderCardLayout(self);
end


--------------------------------------------------
-- SMALL CATALOG SHOP TOYS CARD MIXIN
SmallCatalogShopToysCardMixin = {};
function SmallCatalogShopToysCardMixin:OnLoad()
	SmallCatalogShopProductCardMixin.OnLoad(self);
end

local function ToysCardLayout(card)
	local displayInfo = C_CatalogShop.GetCatalogShopProductDisplayInfo(card.productInfo.catalogShopProductID);

	-- Skip toy-specific display for unknown (cross-game) licenses
	if displayInfo.hasUnknownLicense then
		return;
	end

	local container = card.ForegroundContainer;
	container.RectIcon:ClearAllPoints();
	container.RectIcon:SetPoint("CENTER", 0, 40);
	container.RectIcon:SetSize(85, 85);

	container.RectIcon:Show();
	container.RectIcon:SetTexture(displayInfo.iconFileDataID);
	container.SquareIconBorder:Show();
end

function SmallCatalogShopToysCardMixin:Layout()
	SmallCatalogShopProductCardMixin.Layout(self);
	ToysCardLayout(self);
end


--------------------------------------------------
-- SMALL CATALOG SHOP DECOR CARD MIXIN
SmallCatalogShopDecorCardMixin = {};
function SmallCatalogShopDecorCardMixin:OnLoad()
	SmallCatalogShopProductCardMixin.OnLoad(self);
end

local function DecorCardLayout(card)
	local displayInfo = C_CatalogShop.GetCatalogShopProductDisplayInfo(card.productInfo.catalogShopProductID);

	-- Skip decor-specific display for unknown (cross-game) licenses
	if displayInfo.hasUnknownLicense then
		return;
	end

	local container = card.ForegroundContainer;
	container.RectIcon:ClearAllPoints();
	container.RectIcon:SetPoint("CENTER", 0, 40);
	container.RectIcon:SetSize(150, 150);

	container.RectIcon:Show();
	container.RectIcon:SetTexture(displayInfo.iconFileDataID);
	container.SquareIconBorder:Hide();
end

function SmallCatalogShopDecorCardMixin:Layout()
	SmallCatalogShopProductCardMixin.Layout(self);
	DecorCardLayout(self);
end

--------------------------------------------------
-- SMALL CATALOG SHOP ROOM CARD MIXIN
SmallCatalogShopRoomCardMixin = {};
function SmallCatalogShopRoomCardMixin:OnLoad()
	SmallCatalogShopProductCardMixin.OnLoad(self);
end

local function RoomCardLayout(card)
	local displayInfo = C_CatalogShop.GetCatalogShopProductDisplayInfo(card.productInfo.catalogShopProductID);

	-- Skip room-specific display for unknown (cross-game) licenses
	if displayInfo.hasUnknownLicense then
		return;
	end

	local container = card.ForegroundContainer;
	container.RectIcon:ClearAllPoints();
	container.RectIcon:SetPoint("CENTER", 0, 40);
	container.RectIcon:SetSize(150, 150);

	container.RectIcon:Show();
	container.RectIcon:SetAtlas(displayInfo.houseTextureAtlas);
	container.SquareIconBorder:Hide();	-- Its expected the texture altas element is the bordered version
end

function SmallCatalogShopRoomCardMixin:Layout()
	SmallCatalogShopProductCardMixin.Layout(self);
	RoomCardLayout(self);
end

--------------------------------------------------
-- SMALL CATALOG SHOP EXTERIOR Type CARD MIXIN
SmallCatalogShopExteriorTypeCardMixin = {};
function SmallCatalogShopExteriorTypeCardMixin:OnLoad()
	SmallCatalogShopProductCardMixin.OnLoad(self);
end

local function ExteriorTypeLayout(card)
	local displayInfo = C_CatalogShop.GetCatalogShopProductDisplayInfo(card.productInfo.catalogShopProductID);

	-- Skip room-specific display for unknown (cross-game) licenses
	if displayInfo.hasUnknownLicense then
		return;
	end

	local container = card.ForegroundContainer;
	container.RectIcon:ClearAllPoints();
	container.RectIcon:SetPoint("CENTER", 0, 40);
	container.RectIcon:SetSize(150, 150);

	container.RectIcon:Show();
	container.RectIcon:SetTexture(displayInfo.iconFileDataID);
	container.SquareIconBorder:Hide();	-- Its expected the texture altas element is the bordered version
end

function SmallCatalogShopExteriorTypeCardMixin:Layout()
	SmallCatalogShopProductCardMixin.Layout(self);
	ExteriorTypeLayout(self);
end


--------------------------------------------------
-- SMALL CATALOG SHOP ACCESS CARD MIXIN
SmallCatalogShopAccessCardMixin = {};
function SmallCatalogShopAccessCardMixin:OnLoad()
	SmallCatalogShopProductCardMixin.OnLoad(self);
end

local function AccessCardLayout(card)
	local container = card.ForegroundContainer;
	local displayInfo = C_CatalogShop.GetCatalogShopProductDisplayInfo(card.productInfo.catalogShopProductID);

	-- Skip access-specific display for unknown (cross-game) licenses
	if displayInfo.hasUnknownLicense then
		return;
	end

	local atlasWidth = 140;
	local atlasHeight = 140;

	container.RectIcon:ClearAllPoints();
	container.RectIcon:SetPoint("CENTER", 0, 40);
	container.RectIcon:SetSize(atlasWidth, atlasHeight);

	if card.productInfo.previewIconTexture then
		container.RectIcon:Show();
		container.RectIcon:SetAtlas(card.productInfo.previewIconTexture);
	else
		container.RectIcon:Hide();
	end
end

function SmallCatalogShopAccessCardMixin:Layout()
	SmallCatalogShopProductCardMixin.Layout(self);
	AccessCardLayout(self);
end


--------------------------------------------------
-- SMALL CATALOG SHOP BYOB CARD MIXIN
local function HidePriceElements(container)
	container.Price:Hide();
	container.DiscountSaleTag:Hide();
	container.DiscountAmount:Hide();
	container.DiscountPrice:Hide();
	container.OriginalPrice:Hide();
	container.Strikethrough:Hide();
end

SmallCatalogShopBYOBCardMixin = {};
function SmallCatalogShopBYOBCardMixin:OnLoad()
	SmallCatalogShopProductCardMixin.OnLoad(self);
end

function SmallCatalogShopBYOBCardMixin:Init()
	self.selectedForBYOB:SetChecked(false);
end

function SmallCatalogShopBYOBCardMixin:OnEnter()
	SmallCatalogShopProductCardMixin.OnEnter(self);

	if self.productInfo and self.productInfo.isFullyOwned then
		local tooltip = CatalogShopFrame:GetAppropriateTooltip();
		tooltip:SetOwner(self, "ANCHOR_NONE");
		tooltip:ClearAllPoints();
		tooltip:SetPoint("BOTTOMLEFT", self, "TOPRIGHT", -15, -16);
		GameTooltip_AddNormalLine(tooltip, self.productInfo.purchaseEligibilityText);
		tooltip:Show();
	end
end

function SmallCatalogShopBYOBCardMixin:OnLeave()
	CatalogShopDefaultProductCardMixin.OnLeave(self);
	CatalogShopFrame:HideTooltip();
end

-- Dims the card's child frames but not the checkbox; the card itself stays at full alpha.
function SmallCatalogShopBYOBCardMixin:SetContentAlpha(alpha)
	self:SetAlpha(BYOB_CARD_ALPHA_NORMAL);
	for _, child in ipairs({self:GetChildren()}) do
		if child ~= self.selectedForBYOB then
			child:SetAlpha(alpha);
		end
	end
end


function SmallCatalogShopBYOBCardMixin:Layout()
	SmallCatalogShopProductCardMixin.Layout(self);
	AccessCardLayout(self);
	HidePriceElements(self.ForegroundContainer);
	self.ForegroundContainer.PurchasedIcon:Hide();

	local isFullyOwned = self.productInfo.isFullyOwned

	if isFullyOwned then
		self.selectedForBYOB:Hide();
		self:SetContentAlpha(BYOB_CARD_ALPHA_DIMMED);
	else
		self.selectedForBYOB:Show();
		self:SetContentAlpha(BYOB_CARD_ALPHA_NORMAL);

		local selectionGroupIndex = self.productInfo.selectionGroupIndex;
		local productID = self.productInfo.catalogShopProductID

		local isChecked = BYOBInterface.IsProductChecked(selectionGroupIndex, productID);
		self.selectedForBYOB:SetChecked(isChecked);

		self:UpdateChoiceState();
	end
end

function SmallCatalogShopBYOBCardMixin:UpdateChoiceState()
	if self.productInfo.isFullyOwned then
		return;
	end

	local selectionGroupIndex = self.productInfo.selectionGroupIndex;
	local productID = self.productInfo.catalogShopProductID;
	local isEnabled = BYOBInterface.IsProductChoiceEnabled(selectionGroupIndex, productID);
	self.selectedForBYOB:SetEnabled(isEnabled);
	self:SetContentAlpha(isEnabled and BYOB_CARD_ALPHA_NORMAL or BYOB_CARD_ALPHA_DIMMED);
end

function SmallCatalogShopBYOBCardMixin:UpdateBYOBSelection(isChecked)
	local productID = self.productInfo.catalogShopProductID;
	local selectionGroupIndex = self.productInfo.selectionGroupIndex;
	EventRegistry:TriggerEvent("BYOBSelectionGroup.UpdateProductChecked", selectionGroupIndex, productID, isChecked );
end

BYOBCheckboxMixin = {};
function BYOBCheckboxMixin:OnEnter()
	if self:IsEnabled() then
		return;
	end

	local tooltip = CatalogShopFrame:GetAppropriateTooltip();
	tooltip:SetOwner(self, "ANCHOR_NONE");
	tooltip:SetPoint("BOTTOMLEFT", self, "TOPRIGHT", -6, -6);
	GameTooltip_AddErrorLine(tooltip, CATALOG_SHOP_BYOB_MAX_SELECTED);
	tooltip:Show();
end

function BYOBCheckboxMixin:OnLeave()
	CatalogShopFrame:HideTooltip();
end

function BYOBCheckboxMixin:OnClick()
	local isChecked = self:GetChecked();
	if isChecked then
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
	else
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF);
	end
	self:GetParent():UpdateBYOBSelection(isChecked);
end


--------------------------------------------------
-- DETAILS DEFAULT CATALOG SHOP PRODUCT CARD MIXIN
DetailsCatalogShopProductCardMixin = {};
function DetailsCatalogShopProductCardMixin:OnLoad()
	SmallCatalogShopProductCardMixin.OnLoad(self);
end

function DetailsCatalogShopProductCardMixin:Layout()
	SmallCatalogShopProductCardMixin.Layout(self);

	local container = self.ForegroundContainer;

	local divider = container.DividerTop;
	divider:SetShown(true);
	divider:ClearAllPoints();
	divider:SetPoint("TOP", container, "BOTTOM", 0, 83);
	divider:SetPoint("LEFT", 0, 0);
	divider:SetPoint("RIGHT", 0, 0);

	local nameElement = container.Name;
	nameElement:ClearAllPoints();
	nameElement:SetJustifyH("CENTER");
	nameElement:SetJustifyV("MIDDLE");
	nameElement:SetPoint("TOP", divider, "TOP", 0, -6);
	nameElement:SetPoint("LEFT", 15, 0);
	nameElement:SetPoint("RIGHT", -15, 0);
	nameElement:SetPoint("BOTTOM", 0, 25);

	HidePriceElements(container);

	local timeRemaining = container.TimeRemaining;
	timeRemaining:Hide();

	local background = self.BackgroundContainer.Background;
	background:ClearAllPoints();
	background:SetPoint("TOPLEFT", 12, -12);
	background:SetPoint("BOTTOMRIGHT", -13, 11);
end

--------------------------------------------------
-- DETAILS CATALOG SHOP SERVICES CARD MIXIN
DetailsCatalogShopServicesCardMixin = {};
function DetailsCatalogShopServicesCardMixin:OnLoad()
	DetailsCatalogShopProductCardMixin.OnLoad(self);
end

function DetailsCatalogShopServicesCardMixin:Layout()
	DetailsCatalogShopProductCardMixin.Layout(self);
	ServicesCardLayout(self);
end

--------------------------------------------------
-- DETAILS CATALOG SHOP SUBSCRIPTION CARD MIXIN
DetailsCatalogShopSubscriptionCardMixin = {};
function DetailsCatalogShopSubscriptionCardMixin:OnLoad()
	DetailsCatalogShopProductCardMixin.OnLoad(self);
end

function DetailsCatalogShopSubscriptionCardMixin:Layout()
	DetailsCatalogShopProductCardMixin.Layout(self);
	SubTimeAndGameTimeCardLayout(self);
end

--------------------------------------------------
-- DETAILS CATALOG SHOP GAME TIME CARD MIXIN
DetailsCatalogShopGameTimeCardMixin = {};
function DetailsCatalogShopGameTimeCardMixin:OnLoad()
	DetailsCatalogShopProductCardMixin.OnLoad(self);
end

function DetailsCatalogShopGameTimeCardMixin:Layout()
	DetailsCatalogShopProductCardMixin.Layout(self);
	SubTimeAndGameTimeCardLayout(self);
end

--------------------------------------------------
-- DETAILS CATALOG SHOP TENDER CARD MIXIN
DetailsCatalogShopTenderCardMixin = {};
function DetailsCatalogShopTenderCardMixin:OnLoad()
	DetailsCatalogShopProductCardMixin.OnLoad(self);
end

function DetailsCatalogShopTenderCardMixin:Layout()
	DetailsCatalogShopProductCardMixin.Layout(self);
	TenderCardLayout(self);
end

--------------------------------------------------
-- DETAILS CATALOG SHOP TOYS CARD MIXIN
DetailsCatalogShopToysCardMixin = {};
function DetailsCatalogShopToysCardMixin:OnLoad()
	DetailsCatalogShopProductCardMixin.OnLoad(self);
end

function DetailsCatalogShopToysCardMixin:Layout()
	DetailsCatalogShopProductCardMixin.Layout(self);
	ToysCardLayout(self);
end

--------------------------------------------------
-- DETAILS CATALOG SHOP DECOR CARD MIXIN
DetailsCatalogShopDecorCardMixin = {};
function DetailsCatalogShopDecorCardMixin:OnLoad()
	DetailsCatalogShopProductCardMixin.OnLoad(self);
end

function DetailsCatalogShopDecorCardMixin:Layout()
	DetailsCatalogShopProductCardMixin.Layout(self);
	DecorCardLayout(self);
end

--------------------------------------------------
-- DETAILS CATALOG SHOP ROOM CARD MIXIN
DetailsCatalogShopRoomCardMixin = {};
function DetailsCatalogShopRoomCardMixin:OnLoad()
	DetailsCatalogShopProductCardMixin.OnLoad(self);
end

function DetailsCatalogShopRoomCardMixin:Layout()
	DetailsCatalogShopProductCardMixin.Layout(self);
	RoomCardLayout(self);
end

--------------------------------------------------
-- DETAILS CATALOG SHOP EXTERIOR TYPE CARD MIXIN
DetailsCatalogShopExteriorTypeCardMixin = {};
function DetailsCatalogShopExteriorTypeCardMixin:OnLoad()
	DetailsCatalogShopProductCardMixin.OnLoad(self);
end

function DetailsCatalogShopExteriorTypeCardMixin:Layout()
	DetailsCatalogShopProductCardMixin.Layout(self);
	ExteriorTypeLayout(self);
end

--------------------------------------------------
-- DETAILS CATALOG SHOP ACCESS CARD MIXIN
DetailsCatalogShopAccessCardMixin = {};
function DetailsCatalogShopAccessCardMixin:OnLoad()
	DetailsCatalogShopProductCardMixin.OnLoad(self);
end

function DetailsCatalogShopAccessCardMixin:Layout()
	DetailsCatalogShopProductCardMixin.Layout(self);
	AccessCardLayout(self);
end


--------------------------------------------------
-- WIDE CATALOG SHOP SUBSCRIPTION CARD MIXIN
WideSubscriptionCatalogShopCardMixin = {};
function WideSubscriptionCatalogShopCardMixin:OnLoad()
	WideCatalogShopProductCardMixin.OnLoad(self);
end

function WideSubscriptionCatalogShopCardMixin:Layout()
	WideCatalogShopProductCardMixin.Layout(self);
	self:UpdateTimeRemaining();
	SubTimeAndGameTimeCardLayout(self, self.useWideCardSettings);
end

--------------------------------------------------
-- WIDE CATALOG SHOP GAME TIME CARD MIXIN
WideGameTimeCatalogShopCardMixin = {};
function WideGameTimeCatalogShopCardMixin:OnLoad()
	WideCatalogShopProductCardMixin.OnLoad(self);
end

function WideGameTimeCatalogShopCardMixin:Layout()
	WideCatalogShopProductCardMixin.Layout(self);
	self:UpdateTimeRemaining();
	SubTimeAndGameTimeCardLayout(self, self.useWideCardSettings);
end

--------------------------------------------------
-- WOW TOKEN CATALOG SHOP CARD MIXIN
WideWoWTokenCatalogShopCardMixin = {};
function WideWoWTokenCatalogShopCardMixin:OnLoad()
	WideCatalogShopProductCardMixin.OnLoad(self);
end

function WideWoWTokenCatalogShopCardMixin:OnShow()
	CatalogShopDefaultProductCardMixin.OnShow(self);

	local animContainer = self.AnimContainer;
	animContainer:SetShown(true);
end

function WideWoWTokenCatalogShopCardMixin:Layout()
	WideCatalogShopProductCardMixin.Layout(self);
	self:UpdateTimeRemaining();

	local wowTokenFrame = self.WoWTokenFrame;
	local price = C_WowTokenPublic.GetCurrentMarketPrice();
	if (price) then
		wowTokenFrame.CurrentMarketPrice:SetText(string.format(TOKEN_CURRENT_AUCTION_VALUE, GetSecureMoneyString(price, true)));
	else
		wowTokenFrame.CurrentMarketPrice:SetText(string.format(TOKEN_CURRENT_AUCTION_VALUE, TOKEN_MARKET_PRICE_NOT_AVAILABLE));
	end
	wowTokenFrame.CurrentMarketPrice:ClearAllPoints();
	wowTokenFrame.CurrentMarketPrice:SetPoint("TOPLEFT", 0, -20);
	wowTokenFrame.CurrentMarketPrice:SetPoint("TOPRIGHT", 0, -20);

	local container = self.ForegroundContainer;
	local divider = container.DividerTop;
	divider:SetShown(true);
	divider:ClearAllPoints();
	divider:SetPoint("TOP", container, "BOTTOM", 0, 86);
	divider:SetPoint("LEFT", 0, 0);
	divider:SetPoint("RIGHT", 0, 0);
end
