CooldownViewerDraggedItemBaseMixin = {};

local draggedItemInstance;

function CooldownViewerDraggedItemBaseMixin:OnUpdate()
	if self.gamepadAnchor then
		return;
	end

	local topLevel = GetAppropriateTopLevelParent();
	local x, y = InputUtil.GetCursorPosition(topLevel);
	self:SetPoint("TOPLEFT", topLevel, "BOTTOMLEFT", x, y);
end

function CooldownViewerDraggedItemBaseMixin:SetGamepadAnchor(frame)
	self.gamepadAnchor = frame;
	if frame then
		self:SetPoint("TOPLEFT", frame, "TOPRIGHT", -12, 10);
	end
end

function CooldownViewerDraggedItemBaseMixin:SetToCursor(iconFileID)
	self.Icon:SetTexture(iconFileID);
	self:Show();
end

function CooldownViewerDraggedItem_Pickup(iconFileID, gamepadAnchor)
	if not draggedItemInstance then
		draggedItemInstance = CreateFrame("Frame", nil, GetAppropriateTopLevelParent(), "CooldownViewerDraggedItemBaseTemplate");
	end

	draggedItemInstance:SetGamepadAnchor(gamepadAnchor);
	draggedItemInstance:SetToCursor(iconFileID);
end

function CooldownViewerDraggedItem_SetGamepadAnchor(frame)
	if draggedItemInstance then
		draggedItemInstance:SetGamepadAnchor(frame);
	end
end

function CooldownViewerDraggedItem_Clear()
	if draggedItemInstance then
		draggedItemInstance.gamepadAnchor = nil;
		draggedItemInstance:StopMovingOrSizing();
		draggedItemInstance:Hide();
	end
end

function CooldownViewerDraggedItem_SetIsLegalTarget(isLegal)
	if draggedItemInstance then
		if isLegal then
			draggedItemInstance.Icon:SetVertexColor(1, 1, 1);
		else
			draggedItemInstance.Icon:SetVertexColor(ERROR_COLOR:GetRGB());
		end
	end
end
