local GridLayoutStyle = import('.GridLayoutStyle');

--[[
	Input parameters for initializing a PaginatedContainerGridMixin.

	Value set priority order:
		1. Directly provided overrides
		2. KeyValues from XML on the grid frame
		3. Defaults set here

	Supported parameters:
		LayoutStyle - Layout archetype for the grid itself.
			Styles:
				HeadersInline - Places container slots within the grid itself.
				HeadersBelow - Docks container slots below the grid, centered.
				HeadersPagebreak - Headers occupy a standalone row within the grid.

		CanCollapseFromHeaders - [Gamepad Only] Whether or not headers, if focused,
			enable container collapse via button press.

		CanCollapseFromEntries - [Gamepad Only] Whether or not entries, if focused,
			enable container collapse via button press.

		EntryTemplateName - The XML template to use for initializing headers
			Note: Must inherit `ContainerGridEntryTemplate`

		HeaderTemplateName - The XML template to use for initializing entries
			Note: Must inherit `ContainerGridHeaderTemplate`

		BagDividerTemplateName - The XML template to use for initializing bag dividers

		HeadersBelow_Offset - [HeadersBelow only] Padding between the grid frame and the headers row.

		EntryInitCallback - Callback function that executes when a grid entry is initialized.
			Intended to be used to configure entries accoring to the distinct needs of the consumer.
			Params:
				entry - the intialized grid entry

		EntryReleaseCallback - Callback function that executes when a grid entry is released.
			Intended to be used to clear any actions taken by the consumer on init.
			Params:
				entry - the grid entry to be released

		HeaderInitCallback - Callback function that executes when a grid header is initialized.
			Intended to be used to configure headers accoring to the distinct needs of the consumer.
			Params:
				headers - the intialized grid headers

		HeaderReleaseCallback - Callback function that executes when a grid header is initialized.
			Intended to be used to clear any actions taken by the consumer on int.
			Params:
				header - the grid header to be released

		GridRefreshCallback - Callback function that executes whenever the grid is laid out.
			Params:
				width - width of the grid rect
				height - height of the grid rect
				layoutStyle - current layout style of the grid

		GridRebuildCallback - Callback function that executes whenever the grid data is updated.
]]
local GridParams = {};

GridParams.Create = GenerateClosure(CreateAndInitFromMixin, GridParams);

local GridParameterKeys = {
	"LayoutStyle",
	"CanCollapseFromHeaders",
	"CanCollapseFromEntries",
	"EntryTemplateName",
	"HeaderTemplateName",
	"BagDividerTemplateName",
	"HeadersBelow_Offset",
	"EntryInitCallback",
	"EntryReleaseCallback",
	"HeaderInitCallback",
	"HeaderReleaseCallback",
	"GridRefreshCallback",
	"GridRebuildCallback",
}

function GridParams:Init(frame, overrides)
	-- Set defaults
	self.LayoutStyle = GridLayoutStyle.HeadersInline;
	self.CanCollapseFromHeaders = true;
	self.CanCollapseFromEntries = false;
	self.EntryTemplateName = "ContainerGridEntryTemplate";
	self.HeaderTemplateName = "ContainerGridHeaderTemplate";
	self.BagDividerTemplateName = "BagEndDividerTemplate";
	self.HeadersBelow_Offset = 10;
	self.EntryInitCallback = nil;
	self.EntryReleaseCallback = nil;
	self.HeaderInitCallback = nil;
	self.HeaderReleaseCallback = nil;
	self.GridRefreshCallback = nil;
	self.GridRebuildCallback = nil;

	for _, key in ipairs(GridParameterKeys) do
		-- Set any found overrides in XML frame.
		if frame[key] ~= nil then
			self[key] = frame[key];
		end

		-- Set directly provided overrides
		if overrides and overrides[key] ~= nil then
			self[key] = overrides[key];
		end
	end

	self:AssertValid();
end

function GridParams:AssertValid()
	-- Validate that the params have all required information.
	assert(GridLayoutStyle[self.LayoutStyle] and self.LayoutStyle ~= GridLayoutStyle.Invalid,
		"GridParams.LayoutStyle must be a valid value from Grid.GridLayoutStyle");
	assert(type(self.HeadersBelow_Offset) == "number", "GridParams.HeadersBelow_Offset must be a number.");
	assert(type(self.CanCollapseFromHeaders) == "boolean", "GridParams.CanCollapseFromHeaders must be a boolean.");
	assert(type(self.CanCollapseFromEntries) == "boolean", "GridParams.CanCollapseFromEntries must be a boolean.");
	assert(not self.EntryInitCallback or type(self.EntryInitCallback) == "function",
		"If provided, GridParams.EntryInitCallback must be a function.");
	assert(not self.EntryReleaseCallback or type(self.EntryReleaseCallback) == "function",
		"If provided, GridParams.EntryReleaseCallback must be a function.");
	assert(not self.HeaderInitCallback or type(self.HeaderInitCallback) == "function",
		"If provided, GridParams.HeaderInitCallback must be a function.");
	assert(not self.HeaderReleaseCallback or type(self.HeaderReleaseCallback) == "function",
		"If provided, GridParams.HeaderReleaseCallback must be a function.");
	assert(not self.GridRefreshCallback or type(self.GridRefreshCallback) == "function",
		"If provided, GridParams.GridRefreshCallback must be a function.");
	assert(not self.GridRebuildCallback or type(self.GridRebuildCallback) == "function",
		"If provided, GridParams.GridRebuildCallback must be a function.");
end

return GridParams;
