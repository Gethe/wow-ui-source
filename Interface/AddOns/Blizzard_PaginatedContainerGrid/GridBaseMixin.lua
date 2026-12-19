--[[
	Base class for a frame rendered as part of PaginatedContainerGridMixin.

	Provides basic setup and cleanup logic, and validation to ensure it is usable.
]]
local GridBaseMixin = {};

local function AssertIsItemButton(button)
	assert(type(button.GetNormalTexture) == 'function', "GridBaseMixin requires ItemButton:GetNormalTexture.");
	assert(type(button.GetPushedTexture) == 'function', "GridBaseMixin requires ItemButton:GetPushedTexture.");
	assert(type(button.GetHighlightTexture) == 'function', "GridBaseMixin requires ItemButton:GetHighlightTexture.");
	assert(type(button.GetDisabledTexture) == 'function', "GridBaseMixin requires ItemButton:GetDisabledTexture.");
	assert(type(button.GetItem) == 'function', "GridBaseMixin requires ItemButton:GetItem.");
end

function GridBaseMixin:Grid_OnLoad()
	self._defaultWidth, self._defaultHeight = self:GetSize();
	assert(type(self._defaultWidth) == "number", "For dynamic templates to work, Grid elements must have a defined width.");
	assert(type(self._defaultHeight) == "number", "For dynamic templates to work, Grid elements must have a defined height.");
	self._defaultCellSize = self.cellSize;
	AssertIsItemButton(self);
end

function GridBaseMixin:Init(gridBaseData)
	self.containerId = gridBaseData.containerId;
	self.containerSlotId = gridBaseData.containerSlotId;
	self:SetItemLocation(ItemLocation:CreateFromBagAndSlot(self.containerId, self.containerSlotId));
end

function GridBaseMixin:Release()
	self.containerId = nil;
	self.containerSlotId = nil;
	self.cellSize = self._defaultCellSize;
	self:SetSize(self._defaultWidth, self._defaultHeight);
end

function GridBaseMixin:Refresh()
end

return GridBaseMixin;
