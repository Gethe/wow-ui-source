local ExpertDecorModeShownEvents =
{
	"HOUSING_DECOR_PRECISION_SUBMODE_CHANGED",
	"HOUSING_EXPERT_MODE_SELECTED_TARGET_CHANGED",
	"HOUSING_EXPERT_MODE_HOVERED_TARGET_CHANGED",
	"HOUSING_DECOR_PRECISION_MANIPULATION_STATUS_CHANGED",
	"HOUSING_DECOR_PRECISION_MANIPULATION_EVENT",
	"HOUSING_DECOR_GROUP_TOGGLED",
	"UPDATE_BINDINGS",
	"HOUSING_DECOR_PLACE_FAILURE",
	"HOUSING_DECOR_COPY_RESPONSE",
	"HOUSING_DECOR_MULTISELECT_AVAILABILITY_CHANGED",
	"HOUSING_DECOR_GROUPING_AVAILABILITY_CHANGED",
	"HOUSING_DECOR_COPY_PASTE_AVAILABILITY_CHANGED",
	"HOUSING_DECOR_MULTISELECT_ADDED",
	"HOUSING_DECOR_MULTISELECT_RELEASED",
};

HouseEditorExpertDecorModeMixin = CreateFromMixins(BaseHouseEditorModeMixin);

function HouseEditorExpertDecorModeMixin:OnLoad()
	self.PlacedDecorListButton:SetListFrame(self.PlacedDecorList);
end

function HouseEditorExpertDecorModeMixin:TryHandleEscape()
	local decorPlacementInProgress = C_HousingExpertMode.IsDecorSelected();
	local housePlacementInProgress = C_HousingExpertMode.IsHouseExteriorSelected();
	if decorPlacementInProgress or housePlacementInProgress then
		C_HousingExpertMode.CancelActiveEditing();

		if decorPlacementInProgress then
			PlaySound(SOUNDKIT.HOUSING_PLACE_ITEM_CANCEL);
		else
			PlaySound(SOUNDKIT.HOUSING_PLACE_HOUSE_CANCEL);
		end

		return true;
	end
	return false;
end

function HouseEditorExpertDecorModeMixin:SetEditorContainer(editorContainer)
	self.editorContainer = editorContainer;
end

function HouseEditorExpertDecorModeMixin:OnEvent(event, ...)
	if event == "HOUSING_DECOR_PRECISION_SUBMODE_CHANGED" then
		self:StopLoopingSound();
		local activeSubmode = ...;
		local forceUpdateState = false;
		self:UpdateActiveSubmode(activeSubmode, forceUpdateState);
	elseif event == "HOUSING_EXPERT_MODE_SELECTED_TARGET_CHANGED" then
		HousingFramesUtil.HideAnyTargetDecorPopups();
		self.isManipulating = false;
		self:UpdateShownInstructions();
		local forceUpdateState = true;
		self:UpdateActiveSubmode(C_HousingExpertMode.GetPrecisionSubmode(), forceUpdateState);
		self:UpdateMultiSelectVisibility();

		local anythingSelect, targetType = ...;
		if anythingSelect and targetType == Enum.HousingExpertModeTargetType.Decor then
			local isPreview = false; -- For now we don't have preview state in expert mode
			self:PlaySelectedSoundForDecorInfo(C_HousingExpertMode.GetSelectedDecorInfo(), isPreview);
		elseif anythingSelect and targetType == Enum.HousingExpertModeTargetType.House then
			self:PlaySelectedSoundForHouse();
		end
	elseif event == "HOUSING_EXPERT_MODE_HOVERED_TARGET_CHANGED" then
		local isHovering, targetType = ...;
		if isHovering then
			if not self.editorContainer.MultiSelectFrame:IsDragActive() then
				PlaySound(SOUNDKIT.HOUSING_HOVER_PLACED_DECOR);
			end
			if targetType == Enum.HousingExpertModeTargetType.Decor then
				self:OnDecorHovered();
			end
		else
			GameTooltip:Hide();
		end
		self:UpdateShownInstructions();
	elseif event == "HOUSING_DECOR_PRECISION_MANIPULATION_STATUS_CHANGED" then
		self.isManipulating = ...;
		self:UpdateShownInstructions();
		self:UpdateMultiSelectVisibility();
	elseif event == "HOUSING_DECOR_PLACE_FAILURE" then
		local result = ...;
		local errStr = HousingResultToErrorText[result];
		if errStr then
			UIErrorsFrame:AddExternalErrorMessage(errStr);
		end
		PlaySound(SOUNDKIT.HOUSING_INVALID_PLACEMENT);
	elseif event == "UPDATE_BINDINGS" then
		self:UpdateCombinedInstructions();
		self:UpdateKeybinds();
	elseif event == "HOUSING_DECOR_PRECISION_MANIPULATION_EVENT" then
		local manipulatorEvent = ...;
		self:HandleManipulatorEvent(manipulatorEvent);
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
			self:UpdateMultiSelectVisibility();
		end
	elseif event == "HOUSING_DECOR_MULTISELECT_ADDED" then
		PlaySound(SOUNDKIT.HOUSING_DECOR_MULTISELECT_ADD);
	elseif event == "HOUSING_DECOR_MULTISELECT_RELEASED" then
		PlaySound(SOUNDKIT.HOUSING_DECOR_MULTISELECT_RELEASE);
	end
end

function HouseEditorExpertDecorModeMixin:UpdateMultiSelectVisibility()
	self.editorContainer.MultiSelectFrame:SetShown(not self.isManipulating and C_HousingDecor.IsDecorMultiselectAvailable());
end

function HouseEditorExpertDecorModeMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, ExpertDecorModeShownEvents);
	EventRegistry:TriggerEvent("HouseEditor.HouseStorageSetShown", false);
	local forceUpdateState = true;
	self:UpdateActiveSubmode(C_HousingExpertMode.GetPrecisionSubmode(), forceUpdateState);
	self.isManipulating = false;
	self:UpdateShownInstructions();
	self:UpdateKeybinds();
	C_KeyBindings.ActivateBindingContext(Enum.BindingContext.HousingEditorExpertDecorMode);
	C_KeyBindings.ActivateBindingContext(Enum.BindingContext.HousingEditorBasicAndExpertDecorMode);

	self.PlacedDecorListButton:Show();

	self:UpdateMultiSelectVisibility();
end

function HouseEditorExpertDecorModeMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, ExpertDecorModeShownEvents);
	C_KeyBindings.DeactivateBindingContext(Enum.BindingContext.HousingEditorExpertDecorMode);
	C_KeyBindings.DeactivateBindingContext(Enum.BindingContext.HousingEditorBasicAndExpertDecorMode);
	self:StopLoopingSound();
	self.PlacedDecorListButton:Hide();
	self.PlacedDecorList:Hide();
	self.editorContainer.MultiSelectFrame:Hide();
end

function HouseEditorExpertDecorModeMixin:HandleManipulatorEvent(manipulatorEvent)
	local currentSubmode = C_HousingExpertMode.GetPrecisionSubmode();
	local isTranslateOrRotate = currentSubmode == Enum.HousingPrecisionSubmode.Translate or currentSubmode == Enum.HousingPrecisionSubmode.Rotate; 

	--these are only for translate and rotate per sound design
	--(scale has mouse down and mouse up but has to be handled separately anyway)
	if isTranslateOrRotate then 
		if manipulatorEvent == Enum.TransformManipulatorEvent.Hover then
			if not self.antiHoverSpamTimer and not self:IsLoopingSound() then --dont play the hover sound if you rehover while dragging
				PlaySound(SOUNDKIT.HOUSING_EXPERTMODE_AXIS_HOVER);
				self.antiHoverSpamTimer = true;

				--this is necessary because there are overlapping parts to the
				--3d models that cause it to play "double" and not sound good.
				--for instance, the overlapping rotation models, or the "head" of the translate arrows
				--revisit this when we have final art because it may no longer be an issue.
				C_Timer.After(0.25, function()
					self.antiHoverSpamTimer = false;
				end);
			end
		elseif manipulatorEvent == Enum.TransformManipulatorEvent.Start then
			PlaySound(SOUNDKIT.HOUSING_EXPERTMODE_AXIS_SELECT_KEYDOWN);
			self:StartLoopingSound();
		elseif manipulatorEvent == Enum.TransformManipulatorEvent.Complete or manipulatorEvent == Enum.TransformManipulatorEvent.Cancel	then
			PlaySound(SOUNDKIT.HOUSING_EXPERTMODE_AXIS_SELECT_KEYUP);
			self:StopLoopingSound();
		end
	end
end

function HouseEditorExpertDecorModeMixin:IsLoopingSound()
	return not not self.loopingSoundEffectHandle;
end

function HouseEditorExpertDecorModeMixin:StartLoopingSound()
	self.loopingSoundEffectHandle = select(2, PlaySound(SOUNDKIT.HOUSING_EXPERTMODE_WHILE_HOLDING_AXIS));
end

function HouseEditorExpertDecorModeMixin:StopLoopingSound()
	if self:IsLoopingSound() then
		StopSound(self.loopingSoundEffectHandle);
		self.loopingSoundEffectHandle = nil;
	end
end

function HouseEditorExpertDecorModeMixin:UpdateKeybinds()
	self.Instructions:UpdateAllControls();
end

function HouseEditorExpertDecorModeMixin:UpdateActiveSubmode(activeSubmode, forceUpdateState)
	for _, submodeButton in ipairs(self.SubmodeBar.Buttons) do
		if submodeButton.submode then
			submodeButton:SetActive(submodeButton.submode == activeSubmode, forceUpdateState);
		end
	end

	self.SubmodeBar.ResetButton:UpdateState();

	self.activeSubmode = activeSubmode;
	self:UpdateShownInstructions();
end

function HouseEditorExpertDecorModeMixin:UpdateShownInstructions()
	local anythingIsSelected = C_HousingExpertMode.IsAnythingSelected();
	local isDecorSelected = anythingIsSelected and C_HousingExpertMode.IsDecorSelected();
	local isManipulating = self.isManipulating;
	local activeSubmode = C_HousingExpertMode.GetPrecisionSubmode();

	self:SetInstructionShown(self.Instructions.UnselectedInstructions, not anythingIsSelected and not isManipulating, activeSubmode);
	self:SetInstructionShown(self.Instructions.SelectedInstructions, anythingIsSelected and not isManipulating, activeSubmode);
	self:SetInstructionShown(self.Instructions.ManipulatingInstructions, isManipulating, activeSubmode);
	self:SetInstructionShown(self.Instructions.SelectedOrManipulatingInstructions, anythingIsSelected or isManipulating, activeSubmode);

	local shouldShowRemove = false;
	if isDecorSelected then
		local info = C_HousingExpertMode.GetSelectedDecorInfo();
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

local ArrowKeyOptions = {
	["LEFT"] = true,
	["RIGHT"] = true,
	["UP"] = true,
	["DOWN"] = true,
};
function HouseEditorExpertDecorModeMixin:UpdateCombinedInstructions()
	local isTargetSelected = C_HousingExpertMode.IsDecorSelected() or C_HousingExpertMode.IsHouseExteriorSelected();
	local activeSubmode = C_HousingExpertMode.GetPrecisionSubmode();

	if isTargetSelected and activeSubmode == Enum.HousingPrecisionSubmode.Translate then
		local horizontalMoveInstructions = {
			self.Instructions.MoveForwardInstruction,
			self.Instructions.MoveBackInstruction,
			self.Instructions.MoveLeftInstruction,
			self.Instructions.MoveRightInstruction,
		};
		self.Instructions:UpdateCombinedInstructions(horizontalMoveInstructions, self.Instructions.MoveCombinedInstruction, ArrowKeyOptions);
	end
end

function HouseEditorExpertDecorModeMixin:SetInstructionShown(instructionSet, shouldShow, activeSubmode)
	if instructionSet then
		for _, instruction in ipairs(instructionSet) do
			instruction:SetShown(shouldShow and ((not instruction.submode) or (instruction.submode == activeSubmode)));
		end
	end
end

function HouseEditorExpertDecorModeMixin:ShowDecorInstanceTooltip(decorInstanceInfo)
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

function HouseEditorExpertDecorModeMixin:PlaySelectedSoundForSize(size, _isPreview)
	self:PlaySoundForSize(size,
		SOUNDKIT.HOUSING_EXPERTMODE_ITEM_SELECT,
		SOUNDKIT.HOUSING_EXPERTMODE_ITEM_SELECT,
		SOUNDKIT.HOUSING_EXPERTMODE_ITEM_SELECT
	);
end

function HouseEditorExpertDecorModeMixin:PlaySelectedHouseSoundForSize(size)
	self:PlaySoundForHouseSize(size,
		SOUNDKIT.HOUSING_EXPERTMODE_HOUSE_SELECT,
		SOUNDKIT.HOUSING_EXPERTMODE_HOUSE_SELECT,
		SOUNDKIT.HOUSING_EXPERTMODE_HOUSE_SELECT
	);
end

-- Inherits HouseEditorSubmodeButtonMixin
ExpertDecorSubmodeButtonMixin = {};

function ExpertDecorSubmodeButtonMixin:SetActive(active, forceUpdateState)
	if self.isActive == active and not forceUpdateState then
		return;
	end

	self.isActive = active;
	self:UpdateState();
end

function ExpertDecorSubmodeButtonMixin:CheckEnabled()
	local restriction = C_HousingExpertMode.GetPrecisionSubmodeRestriction(self.submode);
	if restriction == Enum.HousingExpertSubmodeRestriction.None then
		return true;
	end

	return false, HousingExpertSubmodeRestrictionStrings[restriction];
end

function ExpertDecorSubmodeButtonMixin:IsActive()
	return self.isActive;
end

function ExpertDecorSubmodeButtonMixin:EnterMode()
	C_HousingExpertMode.SetPrecisionSubmode(self.submode);
end

function ExpertDecorSubmodeButtonMixin:LeaveMode()
	-- These are not toggled off
	return;
end

function ExpertDecorSubmodeButtonMixin:PlayEnterSound()
	PlaySound(SOUNDKIT.HOUSING_EXPERTMODE_SUB_MENU_BUTTON_TOGGLE);
end

-- Inherits HouseEditorSubmodeButtonMixin
ExpertDecorResetButtonMixin = {};

function ExpertDecorResetButtonMixin:CheckEnabled()
	local activeSubmode = C_HousingExpertMode.GetPrecisionSubmode();
	-- Translation submode does not currently allow resetting
	if activeSubmode == Enum.HousingPrecisionSubmode.Translate then
		return false;
	end

	return C_HousingExpertMode.IsDecorSelected() or C_HousingExpertMode.IsHouseExteriorSelected();
end

function ExpertDecorResetButtonMixin:IsActive()
	return false;
end

function ExpertDecorResetButtonMixin:OnClick()
	local activeSubmodeOnly = not IsShiftKeyDown();
	PlaySound(SOUNDKIT.HOUSING_EXPERTMODE_RESET_CHANGES);
	C_HousingExpertMode.ResetPrecisionChanges(activeSubmodeOnly);
end
