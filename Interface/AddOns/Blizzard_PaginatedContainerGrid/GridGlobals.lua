local GridMixin = import('.Grid')
local GridBaseMixin = import('.GridBaseMixin');
local GridEntryMixin = import('.GridEntryMixin');
local GridFrameLayout = import('.GridFrameLayout');
local GridHeaderMixin = import('.GridHeaderMixin');

-- Set longform, identifiable global names for use in XML templates. I'd like to keep the 
-- classes private so they must be imported. Is there a better way to achieve this?
PaginatedContainerGridMixin = GridMixin;
PaginatedContainerGridBaseMixin = GridBaseMixin;
PaginatedContainerGridEntryMixin = GridEntryMixin;
PaginatedContainerGridLayoutMixin = GridFrameLayout;
PaginatedContainerGridHeaderMixin = GridHeaderMixin;
