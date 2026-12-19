--[[
	Data class used to initialize GridEntryMixin.

	Fed into the initialization function via Blizzard_PagedContent lifecycle method.
]]
local GridBaseData = import('.GridBaseData');
local GridEntryData = CreateFromMixins(GridBaseData);

GridEntryData.Create = GenerateClosure(CreateAndInitFromMixin, GridEntryData);

function GridEntryData:Init(templateKey, containerId, containerSlotId)
	GridBaseData.Init(self, templateKey, containerId, containerSlotId);
end

return GridEntryData;
