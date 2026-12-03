local RefundTimeFormatter = CreateFromMixins(SecondsFormatterMixin);
RefundTimeFormatter:Init(0, SecondsFormatter.Abbreviation.OneLetter, SecondsFormatter.Interval.Minutes, true, true);
RefundTimeFormatter:SetStripIntervalWhitespace(true);
RefundTimeFormatter:SetMinInterval(SecondsFormatter.Interval.Minutes);

Blizzard_HousingCatalogUtil = {};

function Blizzard_HousingCatalogUtil.FormatPrice(price)
	return price .. CatalogShopUtil.GetVCMarkupByCurrencyCode(Constants.CatalogShopVirtualCurrencyConstants.HEARTHSTEEL_VC_CURRENCY_CODE);
end

function Blizzard_HousingCatalogUtil.FormatRefundTime(refundTimeStamp)
	return HOUSING_DECOR_REFUND_TIME_REMAINING:format(RefundTimeFormatter:Format(refundTimeStamp - GetTime()));
end

function Blizzard_HousingCatalogUtil.OpenCatalogShopForProduct(productID)
	if not productID then
		return;
	end

	local function OpenShop()
		if C_HouseEditor.IsHouseEditorActive() then
			C_HouseEditor.LeaveHouseEditor();
		end

		CatalogShopInboundInterface.SelectSpecificProduct(productID);
		CatalogShopInboundInterface.SetShown(true);
	end

	-- Check if player is in preview mode and needs to confirm leaving
	if C_HousingDecor.IsPreviewState() and (C_HousingDecor.GetNumPreviewDecor() > 0) then
		StaticPopup_Show("CONFIRM_DESTROY_PREVIEW_DECOR", nil, nil, OpenShop);
	else
		OpenShop();
	end
end

function Blizzard_HousingCatalogUtil.GetInsideAndIsInvalidIndoorsOutdoors(catalogEntryType, decorID, tryGetOwnedInfo)
	local entryInfo = C_HousingCatalog.GetCatalogEntryInfoByRecordID(catalogEntryType, decorID, tryGetOwnedInfo);
	local currentlyIndoors = C_Housing.IsInsideHouse();
	local invalidIndoors = currentlyIndoors and not entryInfo.isAllowedIndoors;
	local invalidOutdoors = not currentlyIndoors and not entryInfo.isAllowedOutdoors;

	return currentlyIndoors, invalidIndoors, invalidOutdoors;
end

-- Need to deep compare the compound identifier
function Blizzard_HousingCatalogUtil.CompareCatalogEntryVariantIDs(entryVariantID, otherEntryVariantID)
	return entryVariantID.recordID == otherEntryVariantID.recordID and
		entryVariantID.entryType == otherEntryVariantID.entryType and
		entryVariantID.variantIdentifier == otherEntryVariantID.variantIdentifier;
end

-- Quantity goes by variantInfo (if applicable). This is equivalent to numStored when there are no variants.
function Blizzard_HousingCatalogUtil.GetEntryQuantity(entryInfo, variantInfo)
	-- We can only count remainingRedeemable if we're looking at a base variant since
	-- redemptions always give you the base variant.
	local remainingRedeemable = (not variantInfo or (variantInfo.entryVariantID.variantIdentifier == 0)) and entryInfo.remainingRedeemable or 0;
	local numStored = variantInfo and variantInfo.numStored or entryInfo.totalNumStored;
	return numStored + remainingRedeemable;
end

function Blizzard_HousingCatalogUtil.GetEntryNumStored(entryInfo)
	-- For storage counts we count all variants of the decor.
	return entryInfo.totalNumStored + entryInfo.remainingRedeemable;
end

function Blizzard_HousingCatalogUtil.GetEntryTotalOwned(entryInfo)
	return entryInfo.totalNumStored + entryInfo.remainingRedeemable + entryInfo.totalNumPlaced;
end

local CurrencyIconSize = 16;
local TooltipCurrencyIconSize = 20;
local BuyFromUICurrencyLinkType = "currency";

-- Returns the formatted cost string and whether the player can currently afford it.
-- If colorUnaffordable is true, any portion of the cost the player can't afford is shown in red.
-- If useHyperlinks is true, currency icons are hyperlinks so a dialog can show a tooltip for them (see ShowBuyFromUICurrencyTooltip).
function Blizzard_HousingCatalogUtil.FormatBuyFromUIPrice(buyFromUIInfo, colorUnaffordable, useHyperlinks)
	if not buyFromUIInfo.priceAvailable then
		return RETRIEVING_ITEM_INFO, false;
	end

	local parts = {};
	local canAfford = true;

	if buyFromUIInfo.copperCost > 0 then
		local hasEnoughMoney = GetMoney() >= buyFromUIInfo.copperCost;
		canAfford = canAfford and hasEnoughMoney;
		local color = (colorUnaffordable and not hasEnoughMoney) and RED_FONT_COLOR or nil;
		table.insert(parts, GetMoneyString(buyFromUIInfo.copperCost, MoneyStringConstants.SeparateThousands, nil, nil, color));
	end

	for _, currencyCost in ipairs(buyFromUIInfo.currencies) do
		local currencyInfo = C_CurrencyInfo.GetCurrencyInfo(currencyCost.currencyID);
		if not currencyInfo then
			return RETRIEVING_ITEM_INFO, false;
		end

		local hasEnoughCurrency = currencyInfo.quantity >= currencyCost.amount;
		canAfford = canAfford and hasEnoughCurrency;
		local amountText = FormatLargeNumber(currencyCost.amount);
		if colorUnaffordable and not hasEnoughCurrency then
			amountText = RED_FONT_COLOR:WrapTextInColorCode(amountText);
		end

		local iconMarkup = currencyInfo.iconFileID and CreateSimpleTextureMarkup(currencyInfo.iconFileID, CurrencyIconSize, CurrencyIconSize) or "";
		if useHyperlinks and iconMarkup ~= "" then
			iconMarkup = LinkUtil.FormatLink(BuyFromUICurrencyLinkType, iconMarkup, currencyCost.currencyID);
		end
		table.insert(parts, amountText .. " " .. iconMarkup);
	end

	for _, itemCost in ipairs(buyFromUIInfo.items) do
		local hasEnoughItems = C_Item.GetItemCount(itemCost.itemID, false, false, true) >= itemCost.amount;
		canAfford = canAfford and hasEnoughItems;
		local amountText = FormatLargeNumber(itemCost.amount);
		if colorUnaffordable and not hasEnoughItems then
			amountText = RED_FONT_COLOR:WrapTextInColorCode(amountText);
		end

		local iconFileID = C_Item.GetItemIconByID(itemCost.itemID);
		if not iconFileID then
			return RETRIEVING_ITEM_INFO, false;
		end
		local iconMarkup = CreateSimpleTextureMarkup(iconFileID, CurrencyIconSize, CurrencyIconSize);
		table.insert(parts, amountText .. " " .. iconMarkup);
	end

	if #parts == 0 then
		return FREE, canAfford;
	end

	return table.concat(parts, " "), canAfford;
end

-- Handler for dialog hyperlink enter/leave on the currency icons created by FormatBuyFromUIPrice(..., useHyperlinks)
function Blizzard_HousingCatalogUtil.ShowBuyFromUICurrencyTooltip(link, region)
	local linkType, currencyID = strsplit(":", link);
	if linkType ~= BuyFromUICurrencyLinkType then
		return;
	end

	local currencyInfo = C_CurrencyInfo.GetCurrencyInfo(tonumber(currencyID));
	if not currencyInfo then
		return;
	end

	GameTooltip:SetOwner(region, "ANCHOR_CURSOR_RIGHT");
	local iconMarkup = currencyInfo.iconFileID and (CreateSimpleTextureMarkup(currencyInfo.iconFileID, TooltipCurrencyIconSize, TooltipCurrencyIconSize) .. " ") or "";
	GameTooltip_SetTitle(GameTooltip, iconMarkup .. currencyInfo.name);
	GameTooltip:Show();
end

function Blizzard_HousingCatalogUtil.AddDecorEntryTooltipTitle(tooltip, entryInfo, variantInfo)
	local isDyed = false;
	local dyeSlots = variantInfo and variantInfo.dyeSlots or {};
	for index, dyeSlotEntry in ipairs(dyeSlots) do
		if dyeSlotEntry.dyeColorID then
			isDyed = true;
			break;
		end
	end

	local name = isDyed and HOUSING_DECOR_DYED_NAME_FORMAT:format(entryInfo.name) or entryInfo.name;
	local placementCost = HOUSING_DECOR_PLACEMENT_COST_FORMAT:format(entryInfo.placementCost);
	local itemQualityColor = ColorManager.GetColorDataForItemQuality(entryInfo.quality or Enum.ItemQuality.Common).color;
	local wrap = false;
	GameTooltip_AddColoredDoubleLine(tooltip, name, placementCost, itemQualityColor, HIGHLIGHT_FONT_COLOR, wrap);
end

local ContentTrackingAtlasMarkup = CreateAtlasMarkup("waypoint-mappin-minimap-untracked", 16, 16, -3, 0);
function Blizzard_HousingCatalogUtil.AddDecorEntryTooltipTrackingText(tooltip, decorID)
	if not ContentTrackingUtil.IsContentTrackingEnabled() then
		GameTooltip_AddColoredLine(tooltip, CONTENT_TRACKING_DISABLED_TOOLTIP_PROMPT, GRAY_FONT_COLOR);
	elseif C_ContentTracking.IsTrackable(Enum.ContentTrackingType.Decor, decorID) then
		if C_ContentTracking.IsTracking(Enum.ContentTrackingType.Decor, decorID) then
			GameTooltip_AddColoredLine(tooltip, ContentTrackingAtlasMarkup..CONTENT_TRACKING_UNTRACK_TOOLTIP_PROMPT, GREEN_FONT_COLOR);
		else
			GameTooltip_AddInstructionLine(tooltip, ContentTrackingAtlasMarkup..CONTENT_TRACKING_TRACKABLE_TOOLTIP_PROMPT, GREEN_FONT_COLOR);
		end
	else
		GameTooltip_AddDisabledLine(tooltip, ContentTrackingAtlasMarkup..CONTENT_TRACKING_UNTRACKABLE_TOOLTIP_PROMPT, GRAY_FONT_COLOR);
	end
end

function Blizzard_HousingCatalogUtil.TrackHousingDecorID(decorID)
	if C_ContentTracking.IsTracking(Enum.ContentTrackingType.Decor, decorID) then
		C_ContentTracking.StopTracking(Enum.ContentTrackingType.Decor, decorID, Enum.ContentTrackingStopType.Manual);
		PlaySound(SOUNDKIT.CONTENT_TRACKING_STOP_TRACKING);
	else
		local error = C_ContentTracking.StartTracking(Enum.ContentTrackingType.Decor, decorID);
		if error then
			ContentTrackingUtil.DisplayTrackingError(error);
		else 
			PlaySound(SOUNDKIT.CONTENT_TRACKING_START_TRACKING);
			PlaySound(SOUNDKIT.CONTENT_TRACKING_OBJECTIVE_TRACKING_START);
		end
	end
end
