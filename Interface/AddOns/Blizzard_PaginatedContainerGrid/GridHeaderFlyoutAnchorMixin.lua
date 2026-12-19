local GridHeaderFlyoutAnchorMixin = {};

function GridHeaderFlyoutAnchorMixin:Init(id)
	self.id = id;
	self.flyoutDirection = "RIGHT";
end

function GridHeaderFlyoutAnchorMixin:GetID()
	return self.id;
end

function GridHeaderFlyoutAnchorMixin:SetFlyoutDirection(direction)
	self.flyoutDirection = direction;
end

return GridHeaderFlyoutAnchorMixin;
