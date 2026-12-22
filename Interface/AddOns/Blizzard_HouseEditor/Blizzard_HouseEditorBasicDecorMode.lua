local BasicDecorModeShownEvents =
{
	"HOUSING_BASIC_MODE_SELECTED_TARGET_CHANGED",
	"HOUSING_BASIC_MODE_HOVERED_TARGET_CHANGED",
	"HOUSING_BASIC_MODE_PLACEMENT_FLAGS_UPDATED",
	"GLOBAL_MOUSE_UP",
	"UPDATE_BINDINGS",
	"HOUSING_DECOR_PLACE_FAILURE",
	"HOUSING_DECOR_PLACE_SUCCESS",
	"HOUSE_EXTERIOR_POSITION_SUCCESS",
	"HOUSING_DECOR_FREE_PLACE_STATUS_CHANGED",
	"HOUSING_DECOR_GRID_STATUS_CHANGED",
	"HOUSING_DECOR_GRID_SNAP_STATUS_CHANGED",
	"HOUSING_DECOR_REMOVED",
	"HOUSING_DECOR_GRID_SNAP_OCCURRED",
	"HOUSING_DECOR_GROUP_TOGGLED",
	"HOUSING_DECOR_COPY_RESPONSE",
	"HOUSING_DECOR_MULTISELECT_AVAILABILITY_CHANGED",
	"HOUSING_DECOR_GROUPING_AVAILABILITY_CHANGED",
	"HOUSING_DECOR_COPY_PASTE_AVAILABILITY_CHANGED",
	"HOUSING_DECOR_MULTISELECT_ADDED",
	"HOUSING_DECOR_MULTISELECT_RELEASED",
};

HouseEditorBasicDecorModeMixin = CreateFromMixins(BaseHouseEditorModeMixin);

function HouseEditorBasicDecorModeMixin:OnLoad()
	self.DecorMoveOverlay:SetScript("OnMouseUp", function()
		if C_HousingBasicMode.IsPlacingNewDecor() then
			C_HousingBasicMode.FinishPlacingNewDecor();
		elseif C_HousingBasicMode.IsDecorSelected() then
			C_HousingBasicMode.CommitDecorMovement();
		elseif C_HousingBasicMode.IsHouseExteriorSelected() then
			C_HousingBasicMode.CommitHouseExteriorPosition();
		end
	end);

	self.commitNewDecorOnMouseUp = true;

	self:UpdateShownInstructions();
	
	EventRegistry:RegisterCallback("HousingMarketEvents.SetCartFrameShown", self.OnCartFrameSetShown, self);
end

function HouseEditorBasicDecorModeMixin:SetEditorContainer(editorContainer)
	self.editorContainer = editorContainer;
end

function HouseEditorBasicDecorModeMixin:OnEvent(event, ...)
	if event == "HOUSING_BASIC_MODE_SELECTED_TARGET_CHANGED" then
		local selected, targetType, isPreview, isMultiselect = ...;
		HousingFramesUtil.HideAnyTargetDecorPopups();
		if selected then
			self:OnTargetSelected();
			if targetType == Enum.HousingBasicModeTargetType.Decor and not isMultiselect then
				-- If initial selection for a multiselect then sound will be covered by HOUSING_DECOR_MULTISELECT_ADDED
				self:PlaySelectedSoundForDecorInfo(C_HousingBasicMode.GetSelectedDecorInfo(), isPreview);
			elseif targetType == Enum.HousingBasicModeTargetType.House then
				self:PlaySelectedSoundForHouse();
			end
		else
			self:OnTargetUnselected();
		end
	elseif event == "HOUSING_BASIC_MODE_HOVERED_TARGET_CHANGED" then
		local isHovering, targetType = ...;
		if isHovering then
			if not self.editorContainer.MultiSelectFrame:IsDragActive() then
				PlaySound(SOUNDKIT.HOUSING_HOVER_PLACED_DECOR);
			end
			if targetType == Enum.HousingBasicModeTargetType.Decor then
				self:OnDecorHovered();
			end
		else
			GameTooltip:Hide();
		end
		self:UpdateShownInstructions();
	elseif event == "HOUSING_BASIC_MODE_PLACEMENT_FLAGS_UPDATED" then
		local targetType, placementFlags = ...;
		self:OnPlacementFlagsUpdate(targetType, placementFlags);
	elseif event == "GLOBAL_MOUSE_UP" then
		local button = ...;
		if button == "LeftButton" then
			if C_HousingBasicMode.IsPlacingNewDecor() then
				if self.commitNewDecorOnMouseUp then
					C_HousingBasicMode.FinishPlacingNewDecor();
				else
					self.commitNewDecorOnMouseUp = true;
				end
			elseif C_HousingBasicMode.IsDecorSelected() and self.draggingPreviewDecor then
				C_HousingBasicMode.CommitDecorMovement() --if it's unsuccessful it will just revert to click-to-place.
				self.draggingPreviewDecor = false;
			end
		end
	elseif event == "HOUSING_DECOR_PLACE_FAILURE" then
		local result = ...;
		local errStr = HousingResultToErrorText[result];
		if errStr then
			UIErrorsFrame:AddExternalErrorMessage(errStr);
		end

		if (result == Enum.HousingResult.CollisionInvalid or result == Enum.HousingResult.PlacementTargetInvalid) and not C_CVar.GetCVarBitfield("closedInfoFramesAccountWide", Enum.FrameTutorialAccount.HousingInvalidCollision) then
			local helpTipInfo = {
				text = string.format(HOUSING_PLACEMENT_COLLISION_ERROR_HELPTIP, (GetBindingKey("HOUSING_TOGGLEDECORNUDGEMODE") or NPE_UNBOUND_KEYBIND)),
				buttonStyle = HelpTip.ButtonStyle.Close,
				targetPoint = HelpTip.Point.RightEdgeCenter,
				cvarBitfield = "closedInfoFramesAccountWide",
				bitfieldFlag = Enum.FrameTutorialAccount.HousingInvalidCollision,
				autoHideWhenTargetHides = true,
				acknowledgeOnHide = true,
			};

			HelpTip:Show(self.SubButtonBar.FreePlaceButton, helpTipInfo);
		end

		PlaySound(SOUNDKIT.HOUSING_INVALID_PLACEMENT);
	elseif event == "HOUSING_DECOR_PLACE_SUCCESS" then
		local placementInfo = ...;
		if placementInfo.isMultiple then
			PlaySound(SOUNDKIT.HOUSING_PLACE_ITEM_MULTIPLE);
		else
			self:PlayPlacedSoundForSize(placementInfo.size, placementInfo.isPreview);
		end
	elseif event == "HOUSE_EXTERIOR_POSITION_SUCCESS" then
		self:PlayPlacementSoundForHouse();
	elseif event == "UPDATE_BINDINGS" then
		self:UpdateKeybinds();
	elseif event == "HOUSING_DECOR_FREE_PLACE_STATUS_CHANGED" then
		self.SubButtonBar.FreePlaceButton:UpdateState();
	elseif event == "HOUSING_DECOR_GRID_SNAP_STATUS_CHANGED" then
		self.SubButtonBar.SnapButton:UpdateState();
	elseif event == "HOUSING_DECOR_REMOVED" then
		PlaySound(SOUNDKIT.HOUSING_ERASE_OBJECT);
	elseif event == "HOUSING_DECOR_GRID_SNAP_OCCURRED" then
		PlaySound(SOUNDKIT.HOUSING_DRAG_ITEM_OVER_GRID);
	elseif event == "HOUSING_DECOR_GROUP_TOGGLED" then
		local isGrouped = ...;
		-- Can't use C_HousingDecor.IsSelectionGrouped because it won't return true until after the grouping processes on the server
		-- So have to have the UI be predictive about it, like for every other kind of moving/placing
		self.Instructions.GroupInstruction:SetActive(isGrouped);
		
		local groupSound = isGrouped and SOUNDKIT.HOUSING_DECOR_GROUP or SOUNDKIT.HOUSING_DECOR_UNGROUP;
		PlaySound(groupSound);
	elseif event == "HOUSING_DECOR_COPY_RESPONSE" then
		self:UpdateShownInstructions();
	elseif event == "HOUSING_DECOR_MULTISELECT_AVAILABILITY_CHANGED"
		or event == "HOUSING_DECOR_GROUPING_AVAILABILITY_CHANGED"
		or event == "HOUSING_DECOR_COPY_PASTE_AVAILABILITY_CHANGED" then
		self:UpdateShownInstructions();
		if event == "HOUSING_DECOR_MULTISELECT_AVAILABILITY_CHANGED" then
			local isEnabled = ...;
			self.editorContainer.MultiSelectFrame:SetShown(isEnabled);
		end
	elseif event == "HOUSING_DECOR_MULTISELECT_ADDED" then
		PlaySound(SOUNDKIT.HOUSING_DECOR_MULTISELECT_ADD);
	elseif event == "HOUSING_DECOR_MULTISELECT_RELEASED" then
		PlaySound(SOUNDKIT.HOUSING_DECOR_MULTISELECT_RELEASE);
	end
end

function HouseEditorBasicDecorModeMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, BasicDecorModeShownEvents);

	self:UpdateKeybinds();
	self.Instructions:UpdateAllVisuals();

	if C_HousingBasicMode.IsDecorSelected() or C_HousingBasicMode.IsHouseExteriorSelected() then
		self:OnTargetSelected();
	else
		self:OnTargetUnselected();
	end

	self.editorContainer.MultiSelectFrame:SetShown(C_HousingDecor.IsDecorMultiselectAvailable());

	C_KeyBindings.ActivateBindingContext(Enum.BindingContext.HousingEditorBasicDecorMode);
	C_KeyBindings.ActivateBindingContext(Enum.BindingContext.HousingEditorBasicAndExpertDecorMode);
end

function HouseEditorBasicDecorModeMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, BasicDecorModeShownEvents);

	self.editorContainer.MultiSelectFrame:Hide();

	C_KeyBindings.DeactivateBindingContext(Enum.BindingContext.HousingEditorBasicDecorMode);
	C_KeyBindings.DeactivateBindingContext(Enum.BindingContext.HousingEditorBasicAndExpertDecorMode);
end

function HouseEditorBasicDecorModeMixin:OnCartFrameSetShown(cartShown)
	self.Instructions:SetShown(not cartShown);
end

function HouseEditorBasicDecorModeMixin:OnTargetSelected()
	self:UpdateShownInstructions();

	self.DecorMoveOverlay:Show();
	self.editorContainer:HideHouseStorage();
end

function HouseEditorBasicDecorModeMixin:OnTargetUnselected()
	self:UpdateShownInstructions();
	self.DecorMoveOverlay:Hide();
	self.editorContainer:ShowHouseStorage();
end

function HouseEditorBasicDecorModeMixin:UpdateKeybinds()
	self:UpdateCombinedInstructions();
	self.Instructions:UpdateAllControls();
end

function HouseEditorBasicDecorModeMixin:UpdateShownInstructions()
	local anythingIsSelected = C_HousingBasicMode.IsAnythingSelected();
	local isDecorSelected = anythingIsSelected and C_HousingBasicMode.IsDecorSelected();

	self:SetInstructionsShown(self.Instructions.SelectedInstructions, anythingIsSelected);
	self:SetInstructionsShown(self.Instructions.UnselectedInstructions, not anythingIsSelected);
	
	local shouldShowRemove = false;
	if isDecorSelected then
		local info = C_HousingBasicMode.GetSelectedDecorInfo();
		shouldShowRemove = not info or info.canBeRemoved;
	end
	self.Instructions.RemoveInstruction:SetShown(shouldShowRemove);

	local showGroupToggle = isDecorSelected and C_HousingDecor.IsDecorGroupingAvailable() and C_HousingDecor.CanSelectionBeGrouped();
	self.Instructions.GroupInstruction:SetActive(showGroupToggle and C_HousingDecor.IsSelectionGrouped());
	self.Instructions.GroupInstruction:SetShown(showGroupToggle);

	-- Copying can be done when hovering OR selecting a valid decor
	local isCopyPasteAvailable = C_HousingDecor.IsDecorCopyPasteAvailable();
	self.Instructions.CopyInstruction:SetShown(isCopyPasteAvailable);
	self.Instructions.PasteInstruction:SetShown(isCopyPasteAvailable);
	self.Instructions.CopyInstruction:SetEnabled(isCopyPasteAvailable and C_HousingDecor.CanCopyTargetDecor());
	self.Instructions.PasteInstruction:SetEnabled(isCopyPasteAvailable and C_HousingDecor.HasCopiedDecor());

	-- If multiselect isn't available then hide it (it will have been otherwise shown as part of the UnselectedInstructions group)
	if not C_HousingDecor.IsDecorMultiselectAvailable() then
		self.Instructions.MultiselectInstruction:Hide();
	end
	
	self:UpdateCombinedInstructions();
	
	self.Instructions:UpdateLayout();
end

local MouseWheelOptions = {
	["MOUSEWHEELUP"] = true,
	["MOUSEWHEELDOWN"] = true,
};
function HouseEditorBasicDecorModeMixin:UpdateCombinedInstructions()
	if C_HousingBasicMode.IsAnythingSelected() then
		local rotateInstructions = {
			self.Instructions.RotateLeftInstruction,
			self.Instructions.RotateRightInstruction,
		};
		self.Instructions:UpdateCombinedInstructions(rotateInstructions, self.Instructions.RotateCombinedInstruction, MouseWheelOptions);
	end
end

function HouseEditorBasicDecorModeMixin:SetInstructionsShown(instructionSet, shouldShow)
	for _, instruction in ipairs(instructionSet) do
		instruction:SetShown(shouldShow);
	end
end

function HouseEditorBasicDecorModeMixin:TryHandleEscape()
	local decorPlacementInProgress = C_HousingBasicMode.IsPlacingNewDecor() or C_HousingBasicMode.IsDecorSelected();
	local housePlacementInProgress = C_HousingBasicMode.IsHouseExteriorSelected();
	if decorPlacementInProgress or housePlacementInProgress then
		C_HousingBasicMode.CancelActiveEditing();

		if decorPlacementInProgress then
			PlaySound(SOUNDKIT.HOUSING_PLACE_ITEM_CANCEL);
		else
			PlaySound(SOUNDKIT.HOUSING_PLACE_HOUSE_CANCEL);
		end

		return true;
	end
	return false;
end

function HouseEditorBasicDecorModeMixin:ShowDecorInstanceTooltip(decorInstanceInfo)
	GameTooltip:SetOwner(self, "ANCHOR_CURSOR");
	self:AddDecorInstanceTooltipTitle(GameTooltip, decorInstanceInfo);

	local anyText = self:TryAddDecorInstanceTooltipPetBedLines(GameTooltip, decorInstanceInfo);

	anyText = self:TryAddDecorInstanceTooltipAdvancedLines(GameTooltip, decorInstanceInfo) or anyText;

	if decorInstanceInfo.groupID then
		self:MaybeAddTooltipSpacer(GameTooltip, anyText);
		GameTooltip_AddColoredLine(GameTooltip, HOUSING_DECOR_TOOLTIP_GROUPED, HOUSING_GROUPED_TEXT_COLOR);
		anyText = true;
	end
	
	self:TryAddDecorInstanceTooltipLockedLines(GameTooltip, decorInstanceInfo, anyText);

	GameTooltip:Show();
	return GameTooltip;
end

function HouseEditorBasicDecorModeMixin:OnPlacementFlagsUpdate(targetType, placementFlags)
	local showingAnyTooltips = false;
	if targetType ~= Enum.HousingBasicModeTargetType.None then
		showingAnyTooltips = self:TryShowInvalidPlacementTooltip(placementFlags);
	end

	if not showingAnyTooltips and GameTooltip:GetOwner() == self then
		GameTooltip:Hide();
	end
end

local invalidCollisionFlagsMask = bit.bor(Enum.HousingDecorPlacementRestriction.InvalidCollision, Enum.HousingDecorPlacementRestriction.InvalidTarget);
function HouseEditorBasicDecorModeMixin:TryShowInvalidPlacementTooltip(placementFlags)
	if FlagsUtil.IsSet(placementFlags, Enum.HousingDecorPlacementRestriction.OutsidePlotBounds) then
		GameTooltip:SetOwner(self, "ANCHOR_CURSOR_RIGHT");
		GameTooltip_SetTitle(GameTooltip, HOUSING_PLACEMENT_OUTSIDE_PLOT_ERROR_TITLE, ERROR_COLOR);
		GameTooltip:Show();
		return true;
	elseif FlagsUtil.IsSet(placementFlags, Enum.HousingDecorPlacementRestriction.InvalidLightOverlap) then
		GameTooltip:SetOwner(self, "ANCHOR_CURSOR_RIGHT");
		GameTooltip_SetTitle(GameTooltip, HOUSING_PLACEMENT_LIGHT_OVERLAP_ERROR_TITLE, ERROR_COLOR);
		GameTooltip:Show();
		return true;
	elseif FlagsUtil.IsSet(placementFlags, Enum.HousingDecorPlacementRestriction.ChildOutsideBounds) then
		GameTooltip:SetOwner(self, "ANCHOR_CURSOR_RIGHT");
		-- Post 12.0.0, add a new more specific tooltip string rather than using the generic error code one
		GameTooltip_SetTitle(GameTooltip, ERR_HOUSING_RESULT_BOUNDS_FAILURE_ATTACHMENT, ERROR_COLOR);
		GameTooltip:Show();
		return true;
	elseif FlagsUtil.IsAnySet(placementFlags, invalidCollisionFlagsMask) then
		GameTooltip:SetOwner(self, "ANCHOR_CURSOR_RIGHT");
		GameTooltip_SetTitle(GameTooltip, HOUSING_PLACEMENT_COLLISION_ERROR_TITLE, ERROR_COLOR);
		local toggleCollisionBinding = GetBindingKey("HOUSING_TOGGLEDECORNUDGEMODE") or NPE_UNBOUND_KEYBIND;
		GameTooltip_AddHighlightLine(GameTooltip, string.format(HOUSING_PLACEMENT_COLLISION_ERROR_SUBTITLE, toggleCollisionBinding));
		GameTooltip:Show();
		return true;
	end

	return false;
end

-- Iherits HouseEditorSubmodeButtonMixin
HouseEditorSnapButtonMixin = {};

function HouseEditorSnapButtonMixin:IsActive()
	return C_HousingDecor.IsGridSnapEnabled();
end
function HouseEditorSnapButtonMixin:EnterMode()
	C_HousingDecor.SetGridSnapEnabled(true);
end

function HouseEditorSnapButtonMixin:LeaveMode()
	C_HousingDecor.SetGridSnapEnabled(false);
end

-- Iherits HouseEditorSubmodeButtonMixin
HouseEditorGridVisibilityButtonMixin = {};

function HouseEditorGridVisibilityButtonMixin:IsActive()
	return C_HousingDecor.IsGridEnabled();
end

function HouseEditorGridVisibilityButtonMixin:EnterMode()
	C_HousingDecor.SetGridEnabled(true);
end

function HouseEditorGridVisibilityButtonMixin:LeaveMode()
	C_HousingDecor.SetGridEnabled(false);
end

-- Iherits HouseEditorSubmodeButtonMixin
HouseEditorFreePlaceButtonMixin = {};

function HouseEditorFreePlaceButtonMixin:IsActive()
	return C_HousingBasicMode.IsFreePlaceEnabled();
end

function HouseEditorFreePlaceButtonMixin:EnterMode()
	C_HousingBasicMode.SetFreePlaceEnabled(true);
end

function HouseEditorFreePlaceButtonMixin:LeaveMode()
	C_HousingBasicMode.SetFreePlaceEnabled(false);
end
