local GridBaseMixin = import('.GridBaseMixin');
local GridEntryMixin = CreateFromMixins(GridBaseMixin);

local ContainerBackgroundOverrideData = {
	[Enum.BagIndex.CharacterBankTab_1] = {atlas = 'bags-item-bankslot64', texture = nil, shouldDesaturate = false},
	[Enum.BagIndex.AccountBankTab_1] = {atlas = 'bags-item-bankslot64', texture = nil, shouldDesaturate = false},
	[Enum.BagIndex.Keyring] = {atlas = nil, texture = [[Interface\ICONS\ui-hud-actionbar-keyring]], shouldDesaturate = true},
	[Enum.BagIndex.Backpack] = {atlas = nil, texture = [[Interface\Icons\ui-hud-actionbar-bag]], shouldDesaturate = true},
};

function GridEntryMixin:Init(gridEntryData)
	GridBaseMixin.Init(self, gridEntryData);
	self.containerId = gridEntryData.containerId;
	self.containerSlotId = gridEntryData.containerSlotId;
	self.isHighlighted = false;
end

function GridEntryMixin:Release()
	self.containerId = nil;
	self.containerSlotId = nil;
	self.isHighlighted = nil;
	GridBaseMixin.Release(self);
end

function GridEntryMixin:GetBackgroundTexture()
	return nil;
end

function GridEntryMixin:Refresh()
	GridBaseMixin.Refresh(self);

	-- Set background image according to container id
	local backgroundTexture = self:GetBackgroundTexture();
	if backgroundTexture then
		local backgroundOverrideData = ContainerBackgroundOverrideData[self.containerId]
		if backgroundOverrideData then
			if backgroundOverrideData.atlas then
				backgroundTexture:SetAtlas(backgroundOverrideData.atlas);
			elseif backgroundOverrideData.texture then
				backgroundTexture:SetTexture(backgroundOverrideData.texture);
			end
		else
			local containerTexture = GetInventoryItemTexture("player", C_Container.ContainerIDToInventoryID(self.containerId));
			backgroundTexture:SetTexture(containerTexture);
		end

		if not backgroundOverrideData or backgroundOverrideData.shouldDesaturate then
			backgroundTexture:SetVertexColor(EMPTY_BAG_SLOT_EFFECT_COLOR:GetRGBA());
			backgroundTexture:SetDesaturation(1);
		else
			backgroundTexture:SetVertexColor(1.0, 1.0, 1.0, 1.0);
			backgroundTexture:SetDesaturation(0);
		end
	end

	if self:IsHighlighted() then
		self:LockHighlight();
	else
		self:UnlockHighlight();
	end

	local isGamepad = InputUtil.IsGamepadUIEnabled();
	self.Highlight:SetShown(isGamepad);
	if isGamepad then
		self:SetHighlightAtlas("ItemSlotFrame_Hover");
		local highlightTexture = self:GetHighlightTexture();
		highlightTexture:SetAllPoints(self);
	end
end

function GridEntryMixin:IsHighlighted()
	return self.isHighlighted;
end

function GridEntryMixin:SetHighlighted(isHighlighted)
	if self.isHighlighted == isHighlighted then
		return;
	end
	self.isHighlighted = isHighlighted;
	self:Refresh();
end

return GridEntryMixin;
