--[[
	Data class used to initialize container grid frames.

	See: PaginatedontainerGridMixin:SetContainers()
]]
local GridContainerData = {};

GridContainerData.Create = GenerateClosure(CreateAndInitFromMixin, GridContainerData);

local function AssertValid(gridContainerData)
	assert(type(gridContainerData.id) == "number", "GridContainerData.id must be a valid number.");
	assert(type(gridContainerData.containerId) == "number", "GridContainerData.containerId must be a valid number.");
	assert(type(gridContainerData.containerSlotId) == "number", "GridContainerData.containerId must be a valid number.");
	assert(type(gridContainerData.showHeader) == "boolean", "GridContainerData.showHeader must be a valid bool.");
end

function GridContainerData:Init(id, containerId, containerSlotId, showHeader)
	self.id = id;
	self.containerId = containerId;
	self.containerSlotId = containerSlotId;
	self.showHeader = showHeader;
	AssertValid(self);
end

return GridContainerData;
