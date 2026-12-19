--[[
	Data class used to initialize GridBaseMixin.

	Fed into the initialization function via Blizzard_PagedContent lifecycle method.
]]
local GridBaseData = {};

GridBaseData.Create = GenerateClosure(CreateAndInitFromMixin, GridBaseData);

local function AssertValid(gridBaseData)
	assert(type(gridBaseData.templateKey) == "string", "GridBaseData.templateKey must be a string");
	assert(type(gridBaseData.containerId) == "number", "GridBaseData.containerId must be a number");
	assert(type(gridBaseData.containerSlotId) == "number", "GridBaseData.containerSlotId must be a number");
end

function GridBaseData:Init(templateKey, containerId, containerSlotId)
	self.templateKey = templateKey;
	self.containerId = containerId;
	self.containerSlotId = containerSlotId;
	AssertValid(self);
end

return GridBaseData;
