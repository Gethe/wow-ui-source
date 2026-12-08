-- SmartNavigation setup shared by rows. A row either navigates to a single part (SetSmartNavPart) or is focusable as a whole
-- with its parts ignored (SetSmartNavFocusable); the vertical jump helper lets a secondary part hand up/down navigation to its sibling.
SettingsSmartNavMixin = {};

function SettingsSmartNavMixin:SetSmartNavCursorAnchor(control)
	local cursorAnchor = CreateAnchor("RIGHT", self, "LEFT", 30);
	SmartNavigation_SetCustomCursorAnchorPointForFrame(control, cursorAnchor);
end

-- Navigation lands on part. Right navigation is ignored unless the row wires part to a sibling itself.
function SettingsSmartNavMixin:SetSmartNavPart(part, keepRightNavigation)
	self:SetSmartNavCursorAnchor(part);

	SmartNavigation_SetButtonFrame(self.Tooltip, part);

	if not keepRightNavigation then
		SmartNavigation_AddIgnoreInputNavigationOverride(part, SMART_NAV_INPUT_DIRECTION.RIGHT);
	end
end

function SettingsSmartNavMixin:SetSmartNavFocusable(...)
	self:SetSmartNavCursorAnchor(self);

	for index = 1, select("#", ...) do
		SmartNavigation_MarkFrameIgnored((select(index, ...)));
	end

	SmartNavigation_MarkFrameFocusable(self);
end

-- Up and down from source continue from where target would navigate.
function SettingsSmartNavMixin:AddSmartNavVerticalJumps(source, target)
	for _, direction in ipairs({SMART_NAV_INPUT_DIRECTION.UP, SMART_NAV_INPUT_DIRECTION.DOWN}) do
		SmartNavigation_AddJumpNavigationOverride(source, direction, function()
			local nextButtonInfo = SmartNavigation:GetButtonInfoInDirection(target, direction);
			return nextButtonInfo and nextButtonInfo.button;
		end);
	end
end

-- Links a part beside the row's main navigation target (the part, or the row itself) so that right navigation reaches it and
-- up and down from it continue past the main target.
function SettingsSmartNavMixin:SetSmartNavCompanion(mainTarget, companion)
	SmartNavigation_AddBidirectionalJumpNavigationOverride(mainTarget, SMART_NAV_INPUT_DIRECTION.RIGHT, companion);
	SmartNavigation_AddIgnoreInputNavigationOverride(companion, SMART_NAV_INPUT_DIRECTION.RIGHT);
	self:AddSmartNavVerticalJumps(companion, mainTarget);
end
