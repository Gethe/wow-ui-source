local GridBaseData = import('.GridBaseData');
local GridHeaderVisualState = import('.GridHeaderVisualState');
--[[
	GridHeaderData is the data structure for rendering a GridHeader.

	It contains the minimum data necessary for knowing how to intialize a GridHeader,
	using the structure and format of a Blizzard_PagedContent data provider.
]]
local GridHeaderData = CreateFromMixins(GridBaseData);

GridHeaderData.Create = GenerateClosure(CreateAndInitFromMixin, GridHeaderData);

local function AssertValid(gridHeaderData)
	assert(type(gridHeaderData.id) == "number", "GridHeaderData.id must be a number.");
	assert(GridHeaderVisualState[gridHeaderData.visualState] ~= nil, "GridHeaderData.visualState must be a member of GridHeaderVisualState.")
end

function GridHeaderData:Init(templateKey, containerId, containerSlotId, id, visualState, onEnterCallback, onLeaveCallback)
	GridBaseData.Init(self, templateKey, containerId, containerSlotId);
	self.id = id;
	self.visualState = visualState;
	self.onEnterCallback = onEnterCallback;
	self.onLeaveCallback = onLeaveCallback;
	AssertValid(self);
end

return GridHeaderData;

