local TRINKET_SLOTS = { INVSLOT_TRINKET1, INVSLOT_TRINKET2 };
local TRINKET_EQUIP_LOC = "INVTYPE_TRINKET";
local HELPTIP_SYSTEM = "PvPTrinketBagBar";
local REQUIRED_TRINKET_COUNT = 2;
local HIDE_HELPTIPS_CVAR = "hideHelptips";

-- These fire often, so they are only registered while the help tip can show.
local ACTIVE_FRAME_EVENTS = { "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "GET_ITEM_INFO_RECEIVED" };
local ACTIVE_REGISTRY_EVENTS = { "ContainerFrame.OpenBag", "ContainerFrame.CloseBag", "MainMenuBarManager.OnExpandChanged" };

CVarCallbackRegistry:SetCVarCachable(HIDE_HELPTIPS_CVAR);

PvPTrinketHelpTipMixin = {};

function PvPTrinketHelpTipMixin:Init()
	self.dismissed = false;
	self.isActive = false;

	EventRegistry:RegisterFrameEventAndCallback("PLAYER_ENTERING_WORLD", self.OnPlayerEnteringWorld, self);
	EventRegistry:RegisterFrameEventAndCallback("UPDATE_ACTIVE_BATTLEFIELD", self.Refresh, self);
	CVarCallbackRegistry:RegisterCallback(HIDE_HELPTIPS_CVAR, self.Refresh, self);
end

function PvPTrinketHelpTipMixin:OnPlayerEnteringWorld()
	self.dismissed = false;
	self:Refresh();
end

function PvPTrinketHelpTipMixin:OnHelpTipAcknowledged()
	self.dismissed = true;
	self:Refresh();
end

function PvPTrinketHelpTipMixin:GetHelpTipSystem()
	return HELPTIP_SYSTEM;
end

-- Returns the PvP item set ID of a PvP trinket, or nil for any other item.
function PvPTrinketHelpTipMixin:GetPvPTrinketSetID(itemLink)
	-- The instant lookup is cheap and rejects non-trinkets before the full item info query.
	local _, _, _, equipLoc = C_Item.GetItemInfoInstant(itemLink);
	if equipLoc ~= TRINKET_EQUIP_LOC then
		return nil;
	end

	local _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, setID = C_Item.GetItemInfo(itemLink);
	if not setID then
		return nil;
	end

	local setFlags = C_Item.GetItemSetFlags(setID);
	if not setFlags then
		return nil;
	end

	local pvpSetFlag = Enum.Itemsetflags.RequiresPvPTalentsActive;
	local isPvPSet = FlagsUtil.IsSet(setFlags, pvpSetFlag);
	if not isPvPSet then
		return nil;
	end

	return setID;
end

-- Returns a set of the equipped PvP trinket item IDs and the number of them equipped per item set ID.
function PvPTrinketHelpTipMixin:GetEquippedTrinketItemIDs()
	local equippedItemIDs = {};
	local equippedCountBySet = {};
	for _, slot in ipairs(TRINKET_SLOTS) do
		local itemLink = GetInventoryItemLink("player", slot);
		if itemLink then
			local setID = self:GetPvPTrinketSetID(itemLink);
			local itemID = GetInventoryItemID("player", slot);
			if setID and not equippedItemIDs[itemID] then
				equippedItemIDs[itemID] = true;
				equippedCountBySet[setID] = (equippedCountBySet[setID] or 0) + 1;
			end
		end
	end

	return equippedItemIDs, equippedCountBySet;
end

function PvPTrinketHelpTipMixin:IsSetComplete(equippedCountBySet)
	for _, equippedCount in pairs(equippedCountBySet) do
		if equippedCount >= REQUIRED_TRINKET_COUNT then
			return true;
		end
	end

	return false;
end

-- Returns PvP trinkets in the standard bags as { itemID, slotIndex, setID } arrays keyed by bag ID.
function PvPTrinketHelpTipMixin:GetBagTrinkets()
	local bagTrinkets = {};
	for bagID = Enum.BagIndex.Backpack, Constants.InventoryConstants.NumBagSlots do
		local numSlots = C_Container.GetContainerNumSlots(bagID);
		for slotIndex = 1, numSlots do
			local itemInfo = C_Container.GetContainerItemInfo(bagID, slotIndex);
			if itemInfo then
				local setID = self:GetPvPTrinketSetID(itemInfo.hyperlink);
				if setID then
					bagTrinkets[bagID] = bagTrinkets[bagID] or {};
					table.insert(bagTrinkets[bagID], { itemID = itemInfo.itemID, slotIndex = slotIndex, setID = setID });
				end
			end
		end
	end

	return bagTrinkets;
end

-- Returns the bag and slot of the first unequipped PvP trinket whose item set the owned trinkets can complete.
function PvPTrinketHelpTipMixin:FindTargetTrinket(equippedItemIDs, equippedCountBySet, bagTrinkets)
	local ownedCountBySet = {};
	for setID, equippedCount in pairs(equippedCountBySet) do
		ownedCountBySet[setID] = equippedCount;
	end

	local countedItemIDs = {};
	local candidates = {};
	for bagID = Enum.BagIndex.Backpack, Constants.InventoryConstants.NumBagSlots do
		local trinkets = bagTrinkets[bagID];
		if trinkets then
			for _, trinket in ipairs(trinkets) do
				local itemID = trinket.itemID;
				if not equippedItemIDs[itemID] and not countedItemIDs[itemID] then
					countedItemIDs[itemID] = true;
					local setID = trinket.setID;
					ownedCountBySet[setID] = (ownedCountBySet[setID] or 0) + 1;
					table.insert(candidates, { bagID = bagID, slotIndex = trinket.slotIndex, setID = setID });
				end
			end
		end
	end

	for _, candidate in ipairs(candidates) do
		local setID = candidate.setID;
		local equippedCount = equippedCountBySet[setID] or 0;
		if equippedCount < REQUIRED_TRINKET_COUNT and ownedCountBySet[setID] >= REQUIRED_TRINKET_COUNT then
			return candidate.bagID, candidate.slotIndex;
		end
	end

	return nil, nil;
end

function PvPTrinketHelpTipMixin:IsHelpTipAllowed()
	if self.dismissed then
		return false;
	end

	local isPVPMap = C_PvP.IsPVPMap();
	if not isPVPMap then
		return false;
	end

	return HelpTip:AreHelpTipsEnabled();
end

function PvPTrinketHelpTipMixin:SetActive(isActive)
	if self.isActive == isActive then
		return;
	end

	self.isActive = isActive;

	if isActive then
		for _, event in ipairs(ACTIVE_FRAME_EVENTS) do
			EventRegistry:RegisterFrameEventAndCallback(event, self.Update, self);
		end

		for _, event in ipairs(ACTIVE_REGISTRY_EVENTS) do
			EventRegistry:RegisterCallback(event, self.Update, self);
		end
	else
		for _, event in ipairs(ACTIVE_FRAME_EVENTS) do
			EventRegistry:UnregisterFrameEventAndCallback(event, self);
		end

		for _, event in ipairs(ACTIVE_REGISTRY_EVENTS) do
			EventRegistry:UnregisterCallback(event, self);
		end

		self:HideHelpTip();
	end
end

function PvPTrinketHelpTipMixin:Refresh()
	local isAllowed = self:IsHelpTipAllowed();
	self:SetActive(isAllowed);
	if isAllowed then
		self:Update();
	end
end

function PvPTrinketHelpTipMixin:GetVisibleBagButton(bagID)
	for _, bagButton in MainMenuBarBagManager:EnumerateBagButtons() do
		local buttonBagID = bagButton:GetBagID();
		if buttonBagID == bagID and bagButton:IsVisible() then
			return bagButton;
		end
	end

	return nil;
end

function PvPTrinketHelpTipMixin:GetVisibleExpandToggle()
	if BagBarExpandToggle and BagBarExpandToggle:IsVisible() then
		return BagBarExpandToggle;
	end

	return nil;
end

-- Only exists while the bag holding the slot is open.
function PvPTrinketHelpTipMixin:GetVisibleItemButton(bagID, slotIndex)
	local itemButton = ContainerFrameUtil_GetItemButtonAndContainer(bagID, slotIndex);
	if itemButton and itemButton:IsVisible() then
		return itemButton;
	end

	return nil;
end

function PvPTrinketHelpTipMixin:FindTargetButton()
	local equippedItemIDs, equippedCountBySet = self:GetEquippedTrinketItemIDs();
	local isSetComplete = self:IsSetComplete(equippedCountBySet);
	if isSetComplete then
		return nil;
	end

	local bagTrinkets = self:GetBagTrinkets();
	local targetBagID, targetSlotIndex = self:FindTargetTrinket(equippedItemIDs, equippedCountBySet, bagTrinkets);
	if not targetBagID then
		return nil;
	end

	local itemButton = self:GetVisibleItemButton(targetBagID, targetSlotIndex);
	if itemButton then
		return itemButton;
	end

	local bagButton = self:GetVisibleBagButton(targetBagID);
	if bagButton then
		return bagButton;
	end

	-- A collapsed bag bar hides the equipped-bag buttons, leaving the backpack and the expand toggle.
	local backpackButton = self:GetVisibleBagButton(Enum.BagIndex.Backpack);
	if backpackButton then
		return backpackButton;
	end

	return self:GetVisibleExpandToggle();
end

function PvPTrinketHelpTipMixin:Update()
	local targetButton = self:FindTargetButton();
	if not targetButton then
		self:HideHelpTip();
		return;
	end

	local helpTipText = HELPTIP_EQUIP_PVP_TRINKETS;
	if HelpTip:IsShowing(targetButton, helpTipText) then
		return;
	end

	-- The target can change while the tip is already showing, e.g. from a bag button to an item button.
	self:HideHelpTip();

	local helpTipInfo = {
		text = helpTipText,
		buttonStyle = HelpTip.ButtonStyle.Close,
		targetPoint = HelpTip.Point.LeftEdgeCenter,
		offsetX = 8,
		system = HELPTIP_SYSTEM,
		onAcknowledgeCallback = self.OnHelpTipAcknowledged,
		callbackArg = self,
		autoHideWhenTargetHides = true,
	};
	HelpTip:Show(targetButton, helpTipInfo, targetButton);
end

function PvPTrinketHelpTipMixin:HideHelpTip()
	local text = nil;
	local system = self:GetHelpTipSystem();
	HelpTip:HideAllSystem(system, text);
end

CreateAndInitFromMixin(PvPTrinketHelpTipMixin);
