local GridBaseMixin = import('.GridBaseMixin');
local GridHeaderVisualState = import('.GridHeaderVisualState');
local GridHeaderFlyoutAnchorMixin = import('.GridHeaderFlyoutAnchorMixin');
local GridHeaderMixin = CreateFromMixins(GridBaseMixin);

local HEADER_BORDER_ATLASES = {
	[GridHeaderVisualState.Expanded] = {
		normal = "BagSlotFrame_Expanded_Default",
		pushed = "BagSlotFrame_Expanded_Pushed_",
		disabled = "BagSlotFrame_Expanded_Disabled",
		highlight = "BagSlotFrame_Expanded_Hover",
	},
	[GridHeaderVisualState.Collapsed] = {
		normal = "BagSlotFrame_Collapsed_Default",
		pushed = "BagSlotFrame_Collapsed_Pushed",
		disabled = "BagSlotFrame_Collapsed_Disabled",
		highlight = "BagSlotFrame_Collapsed_Hover",
	},
	[GridHeaderVisualState.Empty] = {
		normal = "BagSlotFrame_Empty_Default",
		pushed = "BagSlotFrame_Empty_Pushed",
		disabled = nil,
		highlight = "BagSlotFrame_Empty_Hover",
	},
};

local function IsBankSlotContainerId(containerId)
	return (containerId >= Enum.BagIndex.CharacterBankTab_1 and containerId <= Enum.BagIndex.CharacterBankTab_9) or
		(containerId >= Enum.BagIndex.AccountBankTab_1 and containerId <= Enum.BagIndex.AccountBankTab_9);
end

local function AppendContainerCandidatesInternal(self, _, items)
	-- The default implementation of EquipmentFlyout reads the 'id'
	-- property from the button that triggers the flyout. For this, that is
	-- a container id, not an inventory slot id. Ignore the input value,
	-- and supply our own, internally.
	return self:AppendContainerCandidates(items);
end

function GridHeaderMixin:Grid_OnLoad()
	GridBaseMixin.Grid_OnLoad(self);
	self.flyoutSettings = {
		parent = self,
		getItemsFunc = GenerateClosure(AppendContainerCandidatesInternal, self),
		onClickFunc = GenerateClosure(self.OnFlyoutOptionClicked, self),
		useItemLocation = true,
		alwaysHideOnClick = true,
		hideFlyoutHighlight = false,
		anchorX = 0,
		anchorY = 0,
		verticalAnchorX = 0,
		verticalAnchorY = 0,
	};
	self.flyoutAnchor = Mixin(CreateFrame("Frame", nil, self), GridHeaderFlyoutAnchorMixin);
	self.flyoutAnchor:ClearAllPoints();
	self.flyoutAnchor:SetAllPoints(self);
end

function GridHeaderMixin:Init(gridHeaderData)
	GridBaseMixin.Init(self, gridHeaderData);
	self.id = gridHeaderData.id;
	self.visualState = gridHeaderData.visualState;
	self.onEnterCallback = gridHeaderData.onEnterCallback;
	self.onLeaveCallback = gridHeaderData.onLeaveCallback;
	self.isHeader = true;
	self.flyoutDirection = nil;
	self.flyoutAnchor:Init(C_Container.ContainerIDToInventoryID(self.id));
end

function GridHeaderMixin:SetFlyoutDirection(direction)
	self.flyoutAnchor:SetFlyoutDirection(direction);
end

function GridHeaderMixin:GetContainerCandidates()
	local candidates = {};
	self:AppendContainerCandidates(candidates);
	return candidates;
end

function GridHeaderMixin:AppendContainerCandidates(items)
	local function AddItemLocationIfValid(itemLocation)
		local inventoryType = C_Item.GetItemInventoryType(itemLocation);
		-- Exclude anything that's not a bag.
		if inventoryType ~= Enum.InventoryType.IndexBagType then
			return;
		end
		-- Exclude invalid item locations
		if not itemLocation:IsBagAndSlot() then
			return;
		end
		-- Confirmed a valid bag candidate.
		items[itemLocation] = C_Item.GetItemLink(itemLocation)
	end

	-- Containers held by the player character
	ItemUtil.IteratePlayerInventory(AddItemLocationIfValid);

	-- Only show bank options if we're acting upon a bank slot.
	if IsBankSlotContainerId(self.id) then
		-- Containers in the character bank
		for containerId = Enum.BagIndex.CharacterBankTab_1, Enum.BagIndex.CharacterBankTab_9 do
			ItemUtil.IterateBagSlots(containerId, AddItemLocationIfValid);
		end
		-- Containers in the account bank
		for containerId = Enum.BagIndex.AccountBankTab_1, Enum.BagIndex.AccountBankTab_9 do
			ItemUtil.IterateBagSlots(containerId, AddItemLocationIfValid);
		end
	end
end

function GridHeaderMixin:OnFlyoutOptionClicked(flyoutButton)
	ClearCursor();
	local selectedItemLocation = flyoutButton:GetItemLocation();
	local selectedContainerId, selectedSlotId = selectedItemLocation:GetBagAndSlot();
	C_Container.PickupContainerItem(selectedContainerId, selectedSlotId);
	if CursorHasItem() then
		local targetInventorySlotId = C_Container.ContainerIDToInventoryID(self.id);
		PickupInventoryItem(targetInventorySlotId);
	end
	ClearCursor();
end

function GridHeaderMixin:ShowEquipFlyout()
	EquipmentFlyout_Show(self.flyoutAnchor);
end

function GridHeaderMixin:SetVisualState(visualState)
	self.visualState = visualState;
end

function GridHeaderMixin:Release()
	if self._didEnter then
		ExecuteFrameScript(self, "OnLeave");
	end
	self.id = nil;
	self.visualState = nil;
	self._didEnter = false;
	self.onEnterCallback = nil;
	self.onLeaveCallback = nil;
	self.isHeader = nil;
	GridBaseMixin.Release(self);
	if EquipmentFlyout_GetFrame().button == self.flyoutAnchor then
		EquipmentFlyout_Hide();
	end
end

function GridHeaderMixin:Grid_OnEnter()
	if self.onEnterCallback then
		self.onEnterCallback(self.id);
	end
	self._didEnter = true;
end

function GridHeaderMixin:Grid_OnLeave()
	if not self._didEnter then
		return;
	end
	self._didEnter = false;
	if self.onLeaveCallback then
		self.onLeaveCallback(self.id);
	end
end

function GridHeaderMixin:Refresh()
	GridBaseMixin.Refresh(self);
	if not InputUtil.IsGamepadUIEnabled() then
		return;
	end
	local atlasSet = HEADER_BORDER_ATLASES[self.visualState];
	local normalTexture = self:GetNormalTexture();
	if normalTexture then
		normalTexture:SetAtlas(atlasSet.normal);
		normalTexture:SetAllPoints(self);
	end

	local pushedTexture = self:GetPushedTexture();
	if pushedTexture then
		pushedTexture:SetAtlas(atlasSet.pushed);
		pushedTexture:SetAllPoints(self);
	end

	local highlightTexture = self:GetHighlightTexture();
	if highlightTexture then
		highlightTexture:SetAtlas(atlasSet.highlight);
		highlightTexture:SetAllPoints(self);
		highlightTexture:SetBlendMode("ADD");
		highlightTexture:SetAlpha(.4);
	end

	local disabledTexture = self:GetDisabledTexture();
	if disabledTexture then
		disabledTexture:SetAtlas(atlasSet.disabled);
	end
end

return GridHeaderMixin;
