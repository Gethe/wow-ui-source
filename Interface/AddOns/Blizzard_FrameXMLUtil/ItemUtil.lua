local FEED_PET_SPELL_ID = 6991;
local ITEM_SELECTION_SOURCE_BAG = 1;
local ITEM_SELECTION_SOURCE_ACTION_BAR_ITEM = 2;

local pendingItemSelectionSource = nil;

local function SetPendingItemSelectionSource(itemSelectionSource)
	pendingItemSelectionSource = itemSelectionSource;
end

local function ClearPendingItemSelectionSource()
	pendingItemSelectionSource = nil;
end

local function GetPendingItemSelectionSource()
	return pendingItemSelectionSource;
end

local function ConsumePendingItemSelectionSource()
	local itemSelectionSource = pendingItemSelectionSource;
	pendingItemSelectionSource = nil;
	return itemSelectionSource;
end

local SetPendingItemSelectionSourceSecure = CreateSecureDelegate(SetPendingItemSelectionSource);
local ClearPendingItemSelectionSourceSecure = CreateSecureDelegate(ClearPendingItemSelectionSource);
local GetPendingItemSelectionSourceSecure = CreateSecureDelegate(GetPendingItemSelectionSource);
local ConsumePendingItemSelectionSourceSecure = CreateSecureDelegate(ConsumePendingItemSelectionSource);

ItemButtonUtil = {};

ItemButtonUtil.ItemContextEnum = {
	Scrapping = 1,
	CleanseCorruption = 2,
	PickRuneforgeBaseItem = 3,
	ReplaceBonusTree = 4,
	SelectRuneforgeItem = 5,
	SelectRuneforgeUpgradeItem = 6,
	Soulbinds = 7,
	MythicKeystone = 8,
	UpgradableItem = 9,
	RunecarverScrapping = 10,
	ItemConversion = 11,
	ItemRecrafting = 12,
	JumpUpgradeTrack = 13,
	BankDepositing = 14,
	Enchanting = 15,
	CheckItemCondition = 16,
	FeedPet = 17,
	GuildBankDepositing = 18,
};

ItemButtonUtil.ItemContextMatchResult = {
	Match = 1,
	Mismatch = 2,
	DoesNotApply = 3,
};

local ItemButtonUtilRegistry = CreateFromMixins(CallbackRegistryMixin);
ItemButtonUtilRegistry:OnLoad();
ItemButtonUtilRegistry:GenerateCallbackEvents(
{
    "ItemContextChanged",
});

ItemButtonUtil.Event = ItemButtonUtilRegistry.Event;

function ItemButtonUtil.RegisterCallback(...)
	return ItemButtonUtilRegistry:RegisterCallback(...);
end

function ItemButtonUtil.UnregisterCallback(...)
	return ItemButtonUtilRegistry:UnregisterCallback(...);
end

function ItemButtonUtil.TriggerEvent(...)
	return ItemButtonUtilRegistry:TriggerEvent(...);
end

function ItemButtonUtil.GetItemContext()
	if ScrappingMachineFrame and ScrappingMachineFrame:IsShown() then
		return ItemButtonUtil.ItemContextEnum.Scrapping;
	elseif ItemInteractionFrame and ItemInteractionFrame:IsShown() and ItemInteractionFrame:GetInteractionType() == Enum.UIItemInteractionType.CleanseCorruption then
		return ItemButtonUtil.ItemContextEnum.CleanseCorruption;
	elseif ItemInteractionFrame and ItemInteractionFrame:IsShown() and ItemInteractionFrame:GetInteractionType() == Enum.UIItemInteractionType.RunecarverScrapping then
		return ItemButtonUtil.ItemContextEnum.RunecarverScrapping;
	elseif ItemInteractionFrame and ItemInteractionFrame:IsShown() and ItemInteractionFrame:GetInteractionType() == Enum.UIItemInteractionType.ItemConversion then
		return ItemButtonUtil.ItemContextEnum.ItemConversion;
	elseif ProfessionsFrame and ProfessionsFrame.CraftingPage:IsVisible() and ProfessionsFrame:GetCurrentRecraftingRecipeID() ~= nil then
		return ItemButtonUtil.ItemContextEnum.ItemRecrafting;
	elseif RuneforgeFrame and RuneforgeFrame:IsShown() then
		return RuneforgeFrame:GetItemContext();
	elseif C_Spell.TargetSpellReplacesBonusTree() then
		return ItemButtonUtil.ItemContextEnum.ReplaceBonusTree;
	elseif SoulbindViewer and SoulbindViewer:IsShown() then
		return ItemButtonUtil.ItemContextEnum.Soulbinds;
	elseif ChallengesKeystoneFrame and ChallengesKeystoneFrame:IsShown() then
		return ItemButtonUtil.ItemContextEnum.MythicKeystone;
	elseif ItemUpgradeFrame and ItemUpgradeFrame:IsShown() then
		return ItemButtonUtil.ItemContextEnum.UpgradableItem;
	elseif C_Spell.TargetSpellJumpsUpgradeTrack() then
		return ItemButtonUtil.ItemContextEnum.JumpUpgradeTrack;
	elseif BankPanel and BankPanel:IsVisible() then
		return ItemButtonUtil.ItemContextEnum.BankDepositing;
	elseif GuildBankFrame and GuildBankFrame:IsShown() and C_Bank then
		return ItemButtonUtil.ItemContextEnum.GuildBankDepositing;
	elseif C_Spell.TargetSpellIsEnchanting() then
		return ItemButtonUtil.ItemContextEnum.Enchanting;
	elseif C_Spell.TargetSpellChecksItemCondition() then
		return ItemButtonUtil.ItemContextEnum.CheckItemCondition;
	elseif C_Spell.GetTargetSpellID() == FEED_PET_SPELL_ID then
		return ItemButtonUtil.ItemContextEnum.FeedPet;
	end
	return nil;
end

function ItemButtonUtil.OpenAndFilterBags(frame)
	ItemButtonUtil.TriggerEvent(ItemButtonUtil.Event.ItemContextChanged);

	local openedCount = OpenAllBagsMatchingContext(frame);
	frame.closeBagsOnHide = openedCount > 0;
end

function ItemButtonUtil.OpenAndFilterCharacterFrame()
	ItemButtonUtil.TriggerEvent(ItemButtonUtil.Event.ItemContextChanged);

	ShowCharacterFrameIfMatchesContext();
end

function ItemButtonUtil.IsItemSelectionSourceTrackingEnabled()
	return false;
end

function ItemButtonUtil.ShouldOpenBagsForEnchantSelection()
	return true;
end

function ItemButtonUtil.MarkItemSelectionFromBag()
	SetPendingItemSelectionSourceSecure(ITEM_SELECTION_SOURCE_BAG);
end

function ItemButtonUtil.MarkItemSelectionFromActionBarItem()
	SetPendingItemSelectionSourceSecure(ITEM_SELECTION_SOURCE_ACTION_BAR_ITEM);
end

function ItemButtonUtil.ClearPendingItemSelectionSource()
	ClearPendingItemSelectionSourceSecure();
end

function ItemButtonUtil.ConsumePendingItemSelectionSource()
	return ConsumePendingItemSelectionSourceSecure();
end

function ItemButtonUtil.GetPendingItemSelectionSource()
	return GetPendingItemSelectionSourceSecure();
end

function ItemButtonUtil.ShouldOpenCharacterFrameForEnchantSelection()
	if not ItemButtonUtil.IsItemSelectionSourceTrackingEnabled() then
		return true;
	end

	local itemSelectionSource = ItemButtonUtil.GetPendingItemSelectionSource();
	return itemSelectionSource == ITEM_SELECTION_SOURCE_BAG;
end

function ItemButtonUtil.CloseFilteredBags(frame)
	ItemButtonUtil.TriggerEvent(ItemButtonUtil.Event.ItemContextChanged);

	if frame.closeBagsOnHide then
		local forceUpdate = true;
		CloseAllBags(frame, forceUpdate);
		frame.closeBagsOnHide = nil;
	end
end

function ItemButtonUtil.HasItemContext()
	return ItemButtonUtil.GetItemContext() ~= nil;
end

function ItemButtonUtil.GetItemContextMatchResultForItem(itemLocation)
	local itemContext = ItemButtonUtil.GetItemContext();
	if itemContext == nil then
		return ItemButtonUtil.ItemContextMatchResult.DoesNotApply;
	end

	if C_Item.DoesItemExist(itemLocation) then
		local function CheckMatch(expr)
			return expr and ItemButtonUtil.ItemContextMatchResult.Match or ItemButtonUtil.ItemContextMatchResult.Mismatch;
		end

		-- Ideally we'd only have 1 context active at a time, perhaps with a priority system.
		if itemContext == ItemButtonUtil.ItemContextEnum.Scrapping then
			return CheckMatch(C_Item.CanScrapItem(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.CleanseCorruption then
			return CheckMatch(C_Item.IsItemCorrupted(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.RunecarverScrapping then
			return CheckMatch(C_LegendaryCrafting.IsRuneforgeLegendary(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.ItemConversion then
			return CheckMatch(C_Item.IsItemConvertibleAndValidForPlayer(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.PickRuneforgeBaseItem then
			return CheckMatch(C_LegendaryCrafting.IsValidRuneforgeBaseItem(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.ReplaceBonusTree then
			return CheckMatch(C_Item.DoesItemMatchBonusTreeReplacement(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.CheckItemCondition then
			return CheckMatch(C_Item.DoesItemMatchSpellItemCondition(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.SelectRuneforgeItem then
			return CheckMatch(RuneforgeUtil.IsUpgradeableRuneforgeLegendary(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.SelectRuneforgeUpgradeItem then
			return CheckMatch(RuneforgeFrame:IsUpgradeItemValidForRuneforgeLegendary(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.Soulbinds then
			local CONDUIT_UPGRADE_ITEMS = { 184359, 187148, 187216, 190184, 190640, 190644, 190956 };
			return CheckMatch(C_Item.IsItemConduit(itemLocation) or tContains(CONDUIT_UPGRADE_ITEMS, C_Item.GetItemID(itemLocation)));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.MythicKeystone then
			return CheckMatch(C_Item.IsItemKeystoneByID(C_Item.GetItemID(itemLocation)) and C_ChallengeMode.CanUseKeystoneInCurrentMap(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.UpgradableItem then
			return CheckMatch(C_ItemUpgrade.CanUpgradeItem(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.ItemRecrafting then
			local itemGUID = C_Item.GetItemGUID(itemLocation);
			if itemGUID and C_TradeSkillUI.IsOriginalCraftRecipeLearned(itemGUID) then
				local recipeID = ProfessionsFrame:GetCurrentRecraftingRecipeID();
				if recipeID and C_TradeSkillUI.DoesRecraftingRecipeAcceptItem(itemLocation, recipeID) then
					return ItemButtonUtil.ItemContextMatchResult.Match;
				end
			end
			return ItemButtonUtil.ItemContextMatchResult.Mismatch;
		elseif itemContext == ItemButtonUtil.ItemContextEnum.JumpUpgradeTrack then
			return CheckMatch(C_Item.DoesItemMatchTrackJump(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.BankDepositing then
			return CheckMatch(C_Bank.IsItemAllowedInBankType(BankFrame:GetActiveBankType(), itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.GuildBankDepositing then
			return CheckMatch(C_Bank.IsItemAllowedInBankType(Enum.BankType.Guild, itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.Enchanting then
			return CheckMatch(C_Item.DoesItemMatchTargetEnchantingSpell(itemLocation));
		elseif itemContext == ItemButtonUtil.ItemContextEnum.FeedPet then
			return CheckMatch(C_PetInfo.CanPetEatItem(C_Item.GetItemID(itemLocation)));
		else
			return ItemButtonUtil.ItemContextMatchResult.DoesNotApply;
		end
	end

	return ItemButtonUtil.ItemContextMatchResult.DoesNotApply;
end

function ItemButtonUtil.GetItemContextMatchResultForContainer(bagID)
	local itemContext = ItemButtonUtil.GetItemContext();
	if itemContext == nil or itemContext == ItemButtonUtil.ItemContextEnum.BankDepositing then
		return ItemButtonUtil.ItemContextMatchResult.DoesNotApply;
	end

	local itemLocation = ItemLocation:CreateEmpty();
	for slotIndex = 1, ContainerFrame_GetContainerNumSlots(bagID) do
		itemLocation:SetBagAndSlot(bagID, slotIndex);
		if ItemButtonUtil.GetItemContextMatchResultForItem(itemLocation) == ItemButtonUtil.ItemContextMatchResult.Match then
			return ItemButtonUtil.ItemContextMatchResult.Match;
		end
	end

	return ItemButtonUtil.ItemContextMatchResult.Mismatch;
end

function ItemButtonUtil.GetItemContextMatchResultForPaperDollFrame()
	if ItemButtonUtil.GetItemContext() == nil then
		return ItemButtonUtil.ItemContextMatchResult.DoesNotApply;
	end

	local itemLocation = ItemLocation:CreateEmpty();
	local numInvSlots = (INVSLOT_LAST_EQUIPPED - INVSLOT_FIRST_EQUIPPED) + 1;
	for slotIndex = 1, numInvSlots do
		itemLocation:SetEquipmentSlot(slotIndex);
		if ItemButtonUtil.GetItemContextMatchResultForItem(itemLocation) == ItemButtonUtil.ItemContextMatchResult.Match then
			return ItemButtonUtil.ItemContextMatchResult.Match;
		end
	end

	return ItemButtonUtil.ItemContextMatchResult.Mismatch;
end

ItemUtil = {};
function ItemUtil.GetItemDetails(itemLink, quantity, isCurrency, lootSource)
	local itemName, itemRarity, itemTexture, _;
	if isCurrency then
		local currencyID = C_CurrencyInfo.GetCurrencyIDFromLink(itemLink);
		local currencyInfo = C_CurrencyInfo.GetCurrencyInfoFromLink(itemLink);
		itemName = currencyInfo.name;
		itemTexture = currencyInfo.iconFileID;
		itemRarity = currencyInfo.quality;
		itemName, itemTexture, quantity, itemRarity = CurrencyContainerUtil.GetCurrencyContainerInfoForAlert(currencyID, quantity, itemName, itemTexture, itemRarity);
		if lootSource == LOOT_SOURCE_GARRISON_CACHE then
			itemName = format(GARRISON_RESOURCES_LOOT, quantity);
		elseif quantity > 1 then
			itemName = format(CURRENCY_QUANTITY_TEMPLATE, quantity, itemName);
		end

		return itemName, itemTexture, quantity, itemRarity, itemLink;
	else
		itemName, itemLink, itemRarity, _, _, _, _, _, _, itemTexture = C_Item.GetItemInfo(itemLink);
		return itemName, itemTexture, quantity, itemRarity, itemLink;
	end
end

function ItemUtil.GetItemHyperlink(itemID)
	local _, link = C_Item.GetItemInfo(itemID);
	return link;
end

function ItemUtil.PickupBagItem(itemLocation)
	local bag, slot = itemLocation:GetBagAndSlot();
	if bag and slot then
		C_Container.PickupContainerItem(bag, slot);
	end
end

function ItemUtil.GetCraftingReagentCount(itemID, characterInventoryOnly)
	local reagentsFromBankAllowed = ReagentsFromBankAllowed();
	local includeBank = reagentsFromBankAllowed;
	local includeUses = false;
	local includeReagentBank = reagentsFromBankAllowed;
	local includeAccountBank = reagentsFromBankAllowed and not characterInventoryOnly;
	return C_Item.GetItemCount(itemID, includeBank, includeUses, includeReagentBank, includeAccountBank);
end

function ItemUtil.IterateBagSlots(bag, callback, includeEmptySlots)
	-- Only includes the backpack and held bag slots.
	for slot = 1, ContainerFrame_GetContainerNumSlots(bag) do
		local itemLocation = ItemLocation:CreateFromBagAndSlot(bag, slot);
		if includeEmptySlots or C_Item.DoesItemExist(itemLocation) then
			if callback(itemLocation) then
				return true;
			end
		end
	end
	return false;
end

function ItemUtil.IterateInventorySlots(firstSlot, lastSlot, callback)
	for slot = firstSlot, lastSlot do
		local itemLocation = ItemLocation:CreateFromEquipmentSlot(slot);
		if C_Item.DoesItemExist(itemLocation) then
			if callback(itemLocation) then
				return;
			end
		end
	end
end

function ItemUtil.IteratePlayerInventory(callback, includeEmptySlots)
	-- Only includes the backpack and held bag slots.
	for bag = Enum.BagIndex.Backpack, NUM_TOTAL_BAG_FRAMES do
		if ItemUtil.IterateBagSlots(bag, callback, includeEmptySlots) then
			return true;
		end
	end

	if(C_ActionBar.ShouldShowKeyring()) then
		if ItemUtil.IterateBagSlots(KEYRING_CONTAINER, callback, includeEmptySlots) then
			return true;
		end
	end

	return false;
end

function ItemUtil.IteratePlayerInventoryAndEquipment(callback)
	local found = ItemUtil.IteratePlayerInventory(callback);
	if not found then
		ItemUtil.IterateInventorySlots(INVSLOT_FIRST_EQUIPPED, INVSLOT_LAST_EQUIPPED, callback);
	end
end

function ItemUtil.FilterOwnedItems(itemIDs)
	local found = {};
	ItemUtil.IteratePlayerInventory(function(itemLocation)
		local itemID = C_Item.GetItemID(itemLocation);
		TableUtil.TrySet(found, itemID);
	end);

	local filtered = {};
	for index, itemID in ipairs(itemIDs) do
		if found[itemID] then
			table.insert(filtered, itemID);
		end
	end
	return filtered;
end

function ItemUtil.DoesAnyItemSlotMatchItemContext()
	local matchFound = false;
	local function ItemSlotMatchItemContextCallback(itemLocation)
		-- If we found a match in our inventory, we don't need to check equipment
		matchFound = matchFound or ItemButtonUtil.GetItemContextMatchResultForItem(itemLocation) == ItemButtonUtil.ItemContextMatchResult.Match;
		return matchFound;
	end

	ItemUtil.IteratePlayerInventoryAndEquipment(ItemSlotMatchItemContextCallback);

	return matchFound;
end

function ItemUtil.CreateItemTransmogInfo(appearanceID, secondaryAppearanceID, illusionID)
	return CreateAndInitFromMixin(ItemTransmogInfoMixin, appearanceID, secondaryAppearanceID, illusionID);
end

function ItemUtil.TransformItemIDsToItems(itemIDs)
	local items = {};
	for index, itemID in ipairs(itemIDs) do
		table.insert(items, Item:CreateFromItemID(itemID));
	end
	return items;
end

function ItemUtil.TransformItemLocationsToItems(itemLocations)
	local items = {};
	for index, itemLocation in ipairs(itemLocations) do
		table.insert(items, Item:CreateFromItemLocation(itemLocation));
	end
	return items;
end

function ItemUtil.TransformItemGUIDsToItems(itemGUIDs)
	local items = {};
	for index, itemGUID in ipairs(itemGUIDs) do
		local item = Item:CreateFromItemGUID(itemGUID);
		table.insert(items, item);
	end
	return items;
end

function ItemUtil.TransformItemLocationItemsToGUIDItems(itemLocations)
	local items = {};
	for index, itemLocation in ipairs(itemLocations) do
		table.insert(items, Item:CreateFromItemLocation(itemLocation));
	end
	return items;
end

function ItemUtil.GetValidatedItemLocation(equipSlot)
	if equipSlot then
		local itemLocation = ItemLocation:CreateFromEquipmentSlot(equipSlot);
		if itemLocation:IsValid() then
			return itemLocation;
		end
	end

	return nil;
end

function ItemUtil.GetEmptyEquipSlotTooltipForSlotName(equipSlotName)
	if equipSlotName then
		return _G[strupper(equipSlotName)];
	end

	return nil;
end

function ItemUtil.GetEmptyEquipSlotTooltip(equipSlot)
	if equipSlot then
		local _, _, _, slotName = C_PaperDollInfo.GetInventorySlotInfoForInvSlot(equipSlot);
		return ItemUtil.GetEmptyEquipSlotTooltipForSlotName(slotName);
	end

	return nil;
end

function ItemUtil.DisplayEquipSlotTooltip(frame, tooltip, equipSlot, suppressComparison, checkRelic)
	if suppressComparison then
		GameTooltip_SuppressAutomaticCompareItem(tooltip);
	end

	local hasItem, hasCooldown, repairCost = tooltip:SetInventoryItem("player", equipSlot);
	if not hasItem then
		-- This SetOwner is needed because calling SetInventoryItem now hides tooltip if there is no item
		tooltip:SetOwner(frame, "ANCHOR_RIGHT");

		local asRelic = checkRelic and UnitHasRelicSlot("player");
		if asRelic then
			tooltip:SetText(RELICSLOT);
		else
			local text = ItemUtil.GetEmptyEquipSlotTooltip(equipSlot);
			tooltip:SetText(text);
			tooltip:Show();
		end
	end
end

function ItemUtil.GetEquipSlotTexture(equipSlot)
	-- First try to look up the equipped item's texture from the equipped item in the slot
	-- If there's no equipment there, then use the paper doll slot texture for an empty slot
	-- If this cooldown item doesn't refer to equipment, don't return a texture.
	if equipSlot then
		local itemLocation = ItemUtil.GetValidatedItemLocation(equipSlot);
		if itemLocation then
			local icon = C_Item.GetItemIcon(itemLocation);
			return icon;
		end

		local _, icon = C_PaperDollInfo.GetInventorySlotInfoForInvSlot(equipSlot);
		return icon;
	end

	return nil;
end

ItemTransmogInfoMixin = {};

function ItemTransmogInfoMixin:Init(appearanceID, secondaryAppearanceID, illusionID)
	self.appearanceID = appearanceID;
	self.secondaryAppearanceID = secondaryAppearanceID or Constants.Transmog.NoTransmogID;
	self.illusionID = illusionID or Constants.Transmog.NoTransmogID;
end

function ItemTransmogInfoMixin:IsEqual(itemTransmogInfo)
	if not itemTransmogInfo then
		return false;
	end
	return self.appearanceID == itemTransmogInfo.appearanceID and self.secondaryAppearanceID == itemTransmogInfo.secondaryAppearanceID and self.illusionID == itemTransmogInfo.illusionID;
end

function ItemTransmogInfoMixin:Clear()
	self.appearanceID = Constants.Transmog.NoTransmogID;
	self.secondaryAppearanceID = Constants.Transmog.NoTransmogID;
	self.illusionID = Constants.Transmog.NoTransmogID;
end

-- There is no slot info in ItemTransmogInfo so the following 3 MainHand functions must be used with correct itemTransmogInfo at call site
function ItemTransmogInfoMixin:ConfigureSecondaryForMainHand(isLegionArtifact)
	if isLegionArtifact then
		self.secondaryAppearanceID = Constants.Transmog.MainHandTransmogIsPairedWeapon;
	else
		self.secondaryAppearanceID = Constants.Transmog.MainHandTransmogIsIndividualWeapon;
	end
end

function ItemTransmogInfoMixin:IsMainHandIndividualWeapon()
	return self.secondaryAppearanceID == Constants.Transmog.MainHandTransmogIsIndividualWeapon;
end

function ItemTransmogInfoMixin:IsMainHandPairedWeapon()
	-- paired weapon can be value Constants.Transmog.MainHandTransmogIsPairedWeapon or greater
	return not self:IsMainHandIndividualWeapon();
end
