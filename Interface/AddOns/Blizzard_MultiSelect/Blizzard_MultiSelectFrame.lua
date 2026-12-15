local MultiSelectWhileShownEvents =
{
	"MULTI_SELECT_DRAG_STATUS_CHANGED",
};

MultiSelectFrameMixin = {};

function MultiSelectFrameMixin:OnLoad()
	self.DragUnderlay:SetScript("OnMouseDown", function ()
		self:StartDrag();
	end);
	self.DragUnderlay:SetScript("OnMouseUp", function ()
		self:StopDrag();
	end);

	self.isDragging = false;
end

function MultiSelectFrameMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, MultiSelectWhileShownEvents);
end

function MultiSelectFrameMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, MultiSelectWhileShownEvents);
	self:StopDrag();
end

function MultiSelectFrameMixin:OnEvent(event, ...)
	if event == "MULTI_SELECT_DRAG_STATUS_CHANGED" then
		local isActive = ...;
		if not isActive and self.isDragging then
			self:StopDrag();
		elseif isActive and not self.isDragging then
			self:StartDrag();
		end
	end
end

function MultiSelectFrameMixin:IsDragActive()
	return self:IsShown() and self.isDragging;
end

function MultiSelectFrameMixin:StartDrag()
	if self.isDragging then
		return;
	end

	self.isDragging = true;

	self.startCursorX, self.startCursorY = GetCursorPosition();

	self.SelectionArea:ClearAllPoints();
	-- May need always OnUpdate if we want cursor change when just hovering with ctrl held, but much more performant to only have it as needed
	self:SetScript("OnUpdate", function() self:UpdateDrag(); end);
	C_MultiSelect.OnMouseDown();
	self:UpdateDrag();
end

function MultiSelectFrameMixin:StopDrag()
	if not self.isDragging then
		return;
	end

	self:SetScript("OnUpdate", nil);
	self.isDragging = false;
	self.startCursorX, self.startCursorY = nil, nil;
	self.lastCursorX, self.lastCursorY = nil, nil;
	self.SelectionArea:ClearAllPoints();
	self.SelectionArea:Hide();
	
	C_MultiSelect.OnMouseUp();
end

local FullAlphaLength = 100;
local ZeroAlphaLength = 30;
function MultiSelectFrameMixin:UpdateDrag()
	if not IsShiftKeyDown() then
		self:StopDrag();
		return;
	end

	-- It's expensive for lua to be constantly pinging C++ every frame for cursor updates
	-- so for now this Update just updates the UI visuals (and listens for Ctrl being let go of)
	-- while the C++ side has its own Update tick function for processing the selection part based on current coordinates
	-- If it turns out there's any amount of desyncing between the two, we can revisit

	local uiScale = UIParent:GetScale();
	local cursorX, cursorY = GetCursorPosition();

	if self.lastCursorX and self.lastCursorY then
		local squaredDistanceFromLast = CalculateDistanceSq(self.lastCursorX, self.lastCursorY, cursorX, cursorY);
		if squaredDistanceFromLast <= 0.0001 then
			return;
		end
	end

	self.lastCursorX, self.lastCursorY = cursorX, cursorY;

	-- Translate cursor coordinates to UI-scaled space (since that'll be the local space of our anchors)
	local startX, startY = self.startCursorX / uiScale, self.startCursorY / uiScale;
	local currX, currY = cursorX / uiScale, cursorY / uiScale;
	local distX = math.abs(startX - currX);
	local distY = math.abs(startY - currY);
	local squaredDistanceFromStart = (distX * distX) + (distY * distY);

	if squaredDistanceFromStart <= 2 then
		-- If too small the rect can become invalid and misbehave, hide in that case
		self.SelectionArea:Hide();
	else
		local startV, startH, currV, currH;
		local leftOfStart = currX < startX;
		local belowStart = currY < startY;

		currH = leftOfStart and "LEFT" or "RIGHT";
		startH = leftOfStart and "RIGHT" or "LEFT";

		currV = belowStart and "BOTTOM" or "TOP";
		startV = belowStart and "TOP" or "BOTTOM";

		local topParent = GetAppropriateTopLevelParent();
		self.SelectionArea:ClearAllPoints();
		self.SelectionArea:SetPoint(currV..currH, topParent, "BOTTOMLEFT", currX, currY);
		self.SelectionArea:SetPoint(startV..startH, topParent, "BOTTOMLEFT", startX, startY);
		self.SelectionArea:Show();

		-- If the shortest side (width or height) of the area is within a certain range, fade the alpha of the FX texture
		-- This prevents some weird artifacts from showing the rotating FX at particularly small sizes
		local shortestLength = math.min(distX, distY);
		local fxAlpha = ClampedPercentageBetween(shortestLength, ZeroAlphaLength, FullAlphaLength);
		self.SelectionArea.Swirl:SetAlpha(fxAlpha);

		-- Keep the rotating FX just larger than the largest side
		-- Since it's rotating around its center, it needs to maintain its aspect ratio (square) rather than resize via anchoring
		local longestLength = math.max(distX, distY);
		local fxSize = longestLength * 1.5;
		self.SelectionArea.Swirl:SetSize(fxSize, fxSize);
	end
end
