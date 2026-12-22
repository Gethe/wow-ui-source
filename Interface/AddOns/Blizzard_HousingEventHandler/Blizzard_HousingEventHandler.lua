-- Helpers for non-Housing code needing to make housing-related API calls while relevant Housing addons may not be loaded (ex: Keybindings)
HousingFramesUtil = {};

HousingFramesUtil.HouseChestTabs = {
	Storage = 1,
	Market = 2,
	Blueprints = 3,
};

function HousingFramesUtil.HideAnyTargetDecorPopups()
	-- Hide any popups that are specific to an actively targeted decor, and therefore don't make sense to open once the target has changed
	StaticPopup_Hide("CONFIRM_COPY_DYED_DECOR");
end

function HousingFramesUtil.IsHousingMarketShopAvailable()
	return C_Housing.IsHousingMarketShopEnabled() and C_StorePublic.IsEnabled() and C_HousingCatalog.HasFeaturedEntries();
end

StaticPopupDialogs["CONFIRM_DESTROY_PREVIEW_DECOR"] = {
	text = HOUSING_PREVIEW_DECOR_WARNING_AR_ONLY,
	button1 = OKAY,
	button2 = CANCEL,
	hideOnEscape = 1,
	timeout = 0,
	exclusive = 1,
	whileDead = 1,

	OnAccept = function(dialog, cb)
		cb();
	end
}

--TODO: eventually we want a more robust "confirm leaving mode" system
--See HouseEditorUI.cpp
function HousingFramesUtil.LeaveHouseEditor()
	HousingFramesUtil.HideAnyTargetDecorPopups();
	if C_HousingDecor.GetNumPreviewDecor() > 0 then
		StaticPopup_Show("CONFIRM_DESTROY_PREVIEW_DECOR", nil, nil, function()
			C_HouseEditor.LeaveHouseEditor();
		end);
	else
		C_HouseEditor.LeaveHouseEditor();
	end
end

function HousingFramesUtil.ToggleHouseEditor()
	if C_HouseEditor.IsHouseEditorActive() then
		HousingFramesUtil.LeaveHouseEditor();
	else
		local initialResult = C_HouseEditor.EnterHouseEditor();
		if initialResult ~= Enum.HousingResult.Success then
			local errorText = HousingResultToErrorText[initialResult];
			if errorText and errorText ~= "" then
				UIErrorsFrame:AddExternalErrorMessage(errorText);
			end
		end
	end
end

function HousingFramesUtil.IsHouseEditorModeAvailable(mode)
	if C_HousingDecor.IsModeDisabledForPreviewState(mode) then
		return false;
	end

	local modeAvailability = C_HouseEditor.GetHouseEditorModeAvailability(mode);
	if modeAvailability ~= Enum.HousingResult.Success then
		return false;
	end

	if not HousingTutorialUtil.HousingDecorQuestTutorialComplete() and not HousingTutorialUtil.IsModeValidForTutorial(mode) then
		return false;
	end

	return true;
end

function HousingFramesUtil.ActivateHouseEditorMode(mode)
	if not HousingFramesUtil.IsHouseEditorModeAvailable(mode) then
		return;
	end

	PlaySound(SOUNDKIT.HOUSING_PRIMARY_MENU_BUTTON_SHORTCUT);

	if C_HouseEditor.IsHouseEditorModeActive(mode) then
		return;
	end

	HousingFramesUtil.HideAnyTargetDecorPopups();
	C_HouseEditor.ActivateHouseEditorMode(mode);
end

function HousingFramesUtil.SetExpertDecorSubmode(submode)
	local expertMode = Enum.HouseEditorMode.ExpertDecor;

	if C_HouseEditor.GetHouseEditorModeAvailability(expertMode) ~= Enum.HousingResult.Success then
		return;
	end

	PlaySound(SOUNDKIT.HOUSING_EXPERTMODE_SUB_MENU_BUTTON_TOGGLE_SHORTCUT);

	if not C_HouseEditor.IsHouseEditorModeActive(expertMode) then
		C_HouseEditor.ActivateHouseEditorMode(expertMode);
	end

	local activeSubmode = C_HousingExpertMode.GetPrecisionSubmode();
	if activeSubmode == submode then
		return;
	end

	C_HousingExpertMode.SetPrecisionSubmode(submode);
end

function HousingFramesUtil.ToggleHousingDashboard()
	if (PlayerIsTimerunning() or not C_Housing.IsHousingServiceEnabled()) then
		return;
	end

	if not HousingDashboardFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingDashboard");
	end

	if (C_PlayerInfo.IsPlayerNPERestricted()) then
		return;
	end

	ToggleFrame(HousingDashboardFrame);
end

do
	CVarCallbackRegistry:SetCVarCachable("housingAdvancedTooltips");
	CVarCallbackRegistry:RegisterCallback("housingAdvancedTooltips", function(cvar, value)
		EventRegistry:TriggerEvent("Housing.AdvancedTooltipsToggled");
	end);
end

function HousingFramesUtil.ToggleAdvancedTooltips()
	local currentlyEnabled = CVarCallbackRegistry:GetCVarValueBool("housingAdvancedTooltips");
	SetCVar("housingAdvancedTooltips", not currentlyEnabled);
end

function HousingFramesUtil.ShouldShowAdvancedTooltips()
	local isCVarEnabled = CVarCallbackRegistry:GetCVarValueBool("housingAdvancedTooltips");
	local isKeyHeld = IsModifiedClick("HOUSINGADVANCEDTOOLTIP");
	-- CVar keeps advanced tooltips toggled on
	-- Holding the modifier key inverts the state of the CVar
	return isCVarEnabled ~= isKeyHeld;
end

function HousingFramesUtil.SetGridEnabled(gridVisible)
	if C_HousingDecor.IsDecorSelected() then
		PlaySound(SOUNDKIT.HOUSING_DECOR_EDIT_OPTION_TOGGLE_GRID);
	end

	C_HousingDecor.SetGridEnabled(gridVisible);
end

function HousingFramesUtil.RemoveSelectedDecor()
	if C_HousingDecor.IsDecorSelected() then
		HousingFramesUtil.HideAnyTargetDecorPopups();
		PlaySound(SOUNDKIT.HOUSING_DECOR_EDIT_OPTION_REMOVE_ITEM);
		C_HousingDecor.RemoveSelectedDecor();
	end
end

function HousingFramesUtil.ToggleGroupSelectedDecor()
	if C_HousingDecor.CanSelectionBeGrouped() then
		C_HousingDecor.ToggleGroupSelectedDecor();
	end
end

StaticPopupDialogs["CONFIRM_COPY_DYED_DECOR"] = {
	text = HOUSING_DECOR_COPY_DYE_WARNING,
	button1 = HOUSING_DECOR_COPY_DYE_CONFIRMATION_CONFIRM,
	button2 = HOUSING_DECOR_COPY_DYE_CONFIRMATION_CANCEL,
	hideOnEscape = 1,
	exclusive = 1,
	selectCallbackByIndex = true,
	OnButton1 = function(self, data)
		-- Confirm
		data.proceedWithCopy = true;
	end,
	OnButton2 = function(self, data)
		-- Cancel
		data.proceedWithCopy = false;
	end,
	OnHide = function(self, data)
		data.callback(data.proceedWithCopy);
	end,
};

function HousingFramesUtil.ShowDyedDecorCopyConfirmation()
	local callback = function(proceedWithCopy)
		if proceedWithCopy ~= nil then
			-- Any value means the player at least acknowledged the popup via a button press
			SetCVar("housingDecorDyeCopyConfirmationShown", true);
		else
			-- If no value, then it was hidden automatically, so don't set popup as acknowledged/seen
			-- And treat as a "no" to proceeding with the copy
			proceedWithCopy = false;
		end
		
		C_HousingDecor.SubmitDyedDecorCopyResponse(proceedWithCopy);
	end
	StaticPopup_Show("CONFIRM_COPY_DYED_DECOR", nil, nil, { callback = callback });
end

function HousingFramesUtil.CopyTargetDecor()
	if C_HousingDecor.CanCopyTargetDecor() then
		HousingFramesUtil.HideAnyTargetDecorPopups();
		C_HousingDecor.CopyTargetDecor();
	end
end

function HousingFramesUtil.PasteCopiedDecor()
	if C_HousingDecor.HasCopiedDecor() then
		HousingFramesUtil.HideAnyTargetDecorPopups();
		C_HousingDecor.PasteCopiedDecor();
	end
end

function HousingFramesUtil.SetGridSnapEnabled(gridSnapEnabled)
	PlaySound(SOUNDKIT.HOUSING_PRIMARY_SUB_MENU_BUTTON_TOGGLE_SHORTCUT);
	C_HousingDecor.SetGridSnapEnabled(gridSnapEnabled);
end

function HousingFramesUtil.SetFreePlaceEnabled(freeplaceEnabled)
	PlaySound(SOUNDKIT.HOUSING_PRIMARY_SUB_MENU_BUTTON_TOGGLE_SHORTCUT);
	C_HousingBasicMode.SetFreePlaceEnabled(freeplaceEnabled);
end

function HousingFramesUtil.ZoomLayoutCamera(zoom)
	local zoomChanged = C_HousingLayout.ZoomLayoutCamera(zoom);

	if zoomChanged then
		PlaySound(zoom and SOUNDKIT.HOUSING_LAYOUT_ZOOM_IN or SOUNDKIT.HOUSING_LAYOUT_ZOOM_OUT);
	end
end

function HousingFramesUtil.MoveLayoutCameraFloor(up)
	local currentFloor = C_HousingLayout.GetViewedFloor();
	local newFloor = up and (currentFloor + 1) or (currentFloor - 1);

	if C_HousingLayout.CanSetViewedFloor(newFloor) then
		PlaySound(up and SOUNDKIT.HOUSING_VIEW_FLOOR_UP or SOUNDKIT.HOUSING_VIEW_FLOOR_DOWN);
		C_HousingLayout.SetViewedFloor(newFloor);
	end
end

function HousingFramesUtil.RotateBasicDecorSelection(direction)
	if C_HousingBasicMode.IsDecorSelected() then
		C_HousingBasicMode.RotateDecor(direction);
	elseif C_HousingBasicMode.IsHouseExteriorSelected() then
		C_HousingBasicMode.RotateHouseExterior(direction);
	else
		-- Nothing selected, early out & avoid playing sound
		return;
	end

	PlaySound(SOUNDKIT.HOUSING_ROTATE_ITEM);
end

function HousingFramesUtil.PreviewHousingCatalogEntryInfo(entryInfo, variantInfo)
	if not entryInfo then
		return false;
	end
	if not HousingModelPreviewFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingModelPreview");
	end
	if HousingModelPreviewFrame then
		HousingModelPreviewFrame:ShowCatalogEntryInfo(entryInfo, variantInfo);
		return true;
	end

	return false;
end

function HousingFramesUtil.PreviewHousingCatalogEntryVariantID(entryVariantID)
	if not C_HousingCatalog or not entryVariantID then
		return false;
	end

	local catalogEntryInfo = C_HousingCatalog.GetCatalogEntryInfo(entryVariantID);
	return HousingFramesUtil.PreviewHousingCatalogEntryInfo(catalogEntryInfo, C_HousingCatalog.GetCatalogEntryVariantInfo(entryVariantID));
end

function HousingFramesUtil.PreviewHousingDecorID(decorID)
	if not C_HousingCatalog or not decorID then
		return false;
	end

	local catalogEntryInfo = C_HousingCatalog.GetCatalogEntryInfoByRecordID(Enum.HousingCatalogEntryType.Decor, decorID);
	return HousingFramesUtil.PreviewHousingCatalogEntryInfo(catalogEntryInfo);
end

-- Preview the model for a catalog entry by its corresponding Item
-- itemIdentifier can be an item id, name, or link
function HousingFramesUtil.PreviewHousingItem(itemIdentifier)
	if not C_HousingCatalog or not itemIdentifier then
		return false;
	end

	local catalogEntryInfo = C_HousingCatalog.GetCatalogEntryInfoByItem(itemIdentifier);
	return HousingFramesUtil.PreviewHousingCatalogEntryInfo(catalogEntryInfo);
end

function HousingFramesUtil.HandleRotateBasicDecorSelectionLeftKeybind(keystate)
	if C_HousingBasicMode.IsDecorSelected() or C_HousingBasicMode.IsHouseExteriorSelected() then
		if keystate == "down" then
			HousingFramesUtil.RotateBasicDecorSelection(1);
		end
	else
		local key = GetBindingKey("HOUSING_BASICDECOR_ROTATELEFT");
		local baseBinding = C_KeyBindings.GetBindingByKey(key, Enum.BindingContext.None);
		if baseBinding ~= "NONE" then
			RunBinding(baseBinding, keystate);
		end
	end
end

function HousingFramesUtil.HandleRotateBasicDecorSelectionRightKeybind(keystate)
	if C_HousingBasicMode.IsDecorSelected() or C_HousingBasicMode.IsHouseExteriorSelected() then
		if keystate == "down" then
			HousingFramesUtil.RotateBasicDecorSelection(-1);
		end
	else
		local key = GetBindingKey("HOUSING_BASICDECOR_ROTATERIGHT");
		local baseBinding = C_KeyBindings.GetBindingByKey(key, Enum.BindingContext.None);
		if baseBinding ~= "NONE" then
			RunBinding(baseBinding, keystate);
		end
	end
end

function HousingFramesUtil.OpenFrameToTaskID(taskID)
	if not HousingDashboardFrame or not HousingDashboardFrame:IsShown() then
		HousingFramesUtil.ToggleHousingDashboard();
	end
	if HousingDashboardFrame then
		HousingDashboardFrame:OpenInitiativesFrameToTaskID(taskID);
	end
end

StaticPopupDialogs["HOUSING_FIXTURE_DECOR_ACTION_CONFIRM"] = {
	text = HOUSING_FIXTURE_ATTACHED_DECOR_CONFIRMATION,
	button1 = HOUSING_FIXTURE_ATTACHED_DECOR_CONFIRMATION_STORE,
	button2 = HOUSING_FIXTURE_ATTACHED_DECOR_CONFIRMATION_DETACH,
	selectCallbackByIndex = true,
	closeButton = true,
	closeButtonIsHide = true,

	OnButton1 = function(self, data)
		if data.callback then
			data.callback(Enum.HousingFixtureDecorAction.Store);
		end
		self:Hide();
	end,
	OnButton2 = function(self, data)
		if data.callback then
			data.callback(Enum.HousingFixtureDecorAction.Detach);
		end
		self:Hide();
	end,
	OnCloseClicked = function (self, data)
		if data.callback then
			data.callback(nil);
		end
		self:Hide();
	end,
	hideOnEscape = 0,
};

function HousingFramesUtil.ShowFixtureDecorActionConfirmation(callback)
	StaticPopup_Show("HOUSING_FIXTURE_DECOR_ACTION_CONFIRM", nil, nil, { callback = callback });
end

function HousingFramesUtil.IsBlueprintOperationInProgress()
	if not HousingBlueprintImportFrame then
		return false;
	end

	return HousingBlueprintImportFrame:IsOperationInProgress() 
		or HousingBlueprintExportFrame:IsOperationInProgress() 
		or HousingBlueprintRenameFrame:IsOperationInProgress();
end

function HousingFramesUtil.ShowBlueprintExport()
	if not HousingBlueprintExportFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingBlueprint");
	end

	HousingBlueprintExportFrame:StartExportFlow();
end

function HousingFramesUtil.ShowBlueprintRoomExport(roomGUID)
	if not HousingBlueprintExportFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingBlueprint");
	end

	HousingBlueprintExportFrame:StartRoomExportFlow(roomGUID);
end

function HousingFramesUtil.ShowBlueprintImport(optionalShareCode)
	if not HousingBlueprintImportFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingBlueprint");
	end

	HousingBlueprintImportFrame:StartImportFlow(optionalShareCode);
end

function HousingFramesUtil.IsBlueprintCollectionAvailable()
	if not C_Housing.IsInsideHouse() and C_HouseEditor.IsHouseEditorActive() then
		-- Can't open blueprint collections while editing your exterior
		return false;
	end
	return true;
end

function HousingFramesUtil.TryOpenBlueprintCollection()
	if not HousingFramesUtil.IsBlueprintCollectionAvailable() then
		HousingFramesUtil.openBlueprintsOnEditorOpen = false;
		return false;
	end

	if C_Housing.IsInsideHouse() and HousingFramesUtil.IsHouseEditorModeAvailable(Enum.HouseEditorMode.Layout) then
		if C_HouseEditor.IsHouseEditorModeActive(Enum.HouseEditorMode.Layout) and HouseEditorFrame then
			HousingFramesUtil.openBlueprintsOnEditorOpen = false;
			HouseEditorFrame:TryShowHouseStorageTab(HousingFramesUtil.HouseChestTabs.Blueprints);
		else
			HousingFramesUtil.openBlueprintsOnEditorOpen = true;
			C_HouseEditor.ActivateHouseEditorMode(Enum.HouseEditorMode.Layout);
		end
	else
		if not HousingDashboardFrame then
			C_AddOns.LoadAddOn("Blizzard_HousingDashboard");
		end
		EventRegistry:TriggerEvent("HousingDashboard.OpenToCollectionFrame");
	end

	
	return true;
end

-- Handler for events that may fire while relevant Housing addons may not be loaded
HousingEventHandlerMixin = {}

function HousingEventHandlerMixin:Init()
end

function HousingEventHandlerMixin:OnPlotEntered()
	if not HousingControlsFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingControls");
	end
end

function HousingEventHandlerMixin:OnEditorModeChanged(...)
	HousingFramesUtil.HideAnyTargetDecorPopups();

	if not HouseEditorFrame then
		C_AddOns.LoadAddOn("Blizzard_HouseEditor");
		HouseEditorFrame:OnEvent("HOUSE_EDITOR_MODE_CHANGED", ...);
	end

	if HousingFramesUtil.openBlueprintsOnEditorOpen then
		HousingFramesUtil.TryOpenBlueprintCollection();
	end
end

-- Handler for this is here rather than in HouseEditorFrame since the failure may be preventing the HouseEditor from even being activated
function HousingEventHandlerMixin:OnEditorModeChangeFailed(...)
	local result = ...;
	if result ~= Enum.HousingResult.Success then
		local errorMessage = ERR_HOUSE_EDITOR_MODE_FAILED;

		local resultText = HousingResultToErrorText[result];
		if resultText and resultText ~= "" then
			errorMessage = ERR_HOUSE_EDITOR_MODE_FAILED_FMT:format(resultText);
		end
		UIErrorsFrame:AddExternalErrorMessage(errorMessage);
	end
end

function HousingEventHandlerMixin:OpenCornerstone()
	if not HousingCornerstoneFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingCornerstone");
	end

	local plotPurchaseable = C_HousingNeighborhood.IsPlotAvailableForPurchase();
	local plotMine = C_HousingNeighborhood.IsPlotOwnedByPlayer();

	if plotPurchaseable then
		ShowUIPanel(HousingCornerstonePurchaseFrame);
	elseif plotMine then
		--ShowUIPanel(HousingCornerstoneFrame);
		ShowUIPanel(HousingCornerstoneVisitorFrame);
	else
		ShowUIPanel(HousingCornerstoneVisitorFrame);
	end
end

function HousingEventHandlerMixin:OpenCharter(neighborhoodInfo, signatures, numSignaturesRequired)
	if not HousingCharterFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingCharter");
	end
	HousingCharterFrame:SetCharterInfo(neighborhoodInfo, signatures, numSignaturesRequired);
	ShowUIPanel(HousingCharterFrame);
end

function HousingEventHandlerMixin:OpenCharterSignatureRequest(neighborhoodInfo)
	if not HousingCharterRequestSignatureDialog then
		C_AddOns.LoadAddOn("Blizzard_HousingCharter");
	end
	HousingCharterRequestSignatureDialog:SetNeighborhoodInfo(neighborhoodInfo);
	StaticPopupSpecial_Show(HousingCharterRequestSignatureDialog);
end

function HousingEventHandlerMixin:OpenCreateGuildNeighborhoodUI(locationName)
	if not HousingCreateGuildNeighborhoodFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingCreateNeighborhood");
	end
	HousingCreateGuildNeighborhoodFrame:SetActiveLocationAndGuild(locationName);
	ShowUIPanel(HousingCreateGuildNeighborhoodFrame);
end

function HousingEventHandlerMixin:OpenCreateCharterNeighborhoodUI(locationName)
	if not HousingCreateNeighborhoodCharterFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingCreateNeighborhood");
	end
	HousingCreateNeighborhoodCharterFrame:SetActiveLocation(locationName);
	ShowUIPanel(HousingCreateNeighborhoodCharterFrame);
end

function HousingEventHandlerMixin:OpenCreateCharterNeighborhoodConfirmation(neighborhoodName, locationName)
	if not HousingCreateCharterNeighborhoodConfirmationFrame then
		C_AddOns.LoadAddOn("Blizzard_HousingCreateNeighborhood");
	end
	HousingCreateCharterNeighborhoodConfirmationFrame:SetCharterInfo(neighborhoodName, locationName);
	ShowUIPanel(HousingCreateCharterNeighborhoodConfirmationFrame);
end

StaticPopupDialogs["HOUSING_BULLETIN_EVICTED_CONFIRMATION"] = {
	text = HOUSING_BULLETINBOARD_EVICTED_CONFIRMATION_TEXT,
	button1 = HOUSING_BULLETINBOARD_EVICT_CONFIRMATION_CONFIRM,
};

function HousingEventHandlerMixin:ShowPlayerEvictedConfirmation()
	StaticPopup_Show("HOUSING_BULLETIN_EVICTED_CONFIRMATION");
end

StaticPopupDialogs["HOUSING_TRANSFER_OWNER_REQUEST_CONFIRMATION"] = {
	text = HOUSING_TRANSFER_OWNERSHIP_REQUEST_DIALOG,
	button1 = HOUSING_TRANSFER_OWNERSHIP_CONFIRM,
	button2 = HOUSING_TRANSFER_OWNERSHIP_REJECT,
	OnAccept = function(self)
		C_Housing.AcceptNeighborhoodOwnership();
		self:Hide();
	end,
	OnCancel = function (self)
		C_Housing.DeclineNeighborhoodOwnership();
		self:Hide();
	end,
};

function HousingEventHandlerMixin:ShowOwnershipTransferRequestConfirmation(neighborhoodName, currentOwnerName)
	StaticPopup_Show("HOUSING_TRANSFER_OWNER_REQUEST_CONFIRMATION", currentOwnerName, neighborhoodName);
end

StaticPopupDialogs["HOUSING_LAYOUT_STAIRS_DIRECTION_CONFIRM"] = {
	text = HOUSING_LAYOUT_STAIRS_CONFIRMATION,
	button1 = HOUSING_LAYOUT_STAIRS_UP,
	button2 = HOUSING_LAYOUT_STAIRS_DOWN,
	selectCallbackByIndex = true,
	closeButton = true,
	closeButtonIsHide = true,

	OnButton1 = function(self, data)
		C_HousingLayout.ConfirmStairChoice(Enum.HousingLayoutStairDirection.Up);
		self:Hide();
	end,
	OnButton2 = function(self, data)
		C_HousingLayout.ConfirmStairChoice(Enum.HousingLayoutStairDirection.Down);
		self:Hide();
	end,
	OnCloseClicked = function (self)
		C_HousingLayout.ConfirmStairChoice(nil);
		self:Hide();
	end,
	hideOnEscape = 0,
};

function HousingEventHandlerMixin:ShowStairDirectionConfirmation()
	StaticPopup_Show("HOUSING_LAYOUT_STAIRS_DIRECTION_CONFIRM");
end

function HousingEventHandlerMixin:ShowHousingItemAcquiredAlert(itemType, itemName, icon)
	local rewardData = {};
	rewardData.itemType = itemType;
	rewardData.itemName = itemName;
	rewardData.icon = icon;

	HousingItemEarnedAlertFrameSystem:AddAlert(rewardData);
end

function HousingEventHandlerMixin:OnResetHouseFailed(result)
	local errorMessage = ERR_HOUSE_RESET_FAILED;

	local resultText = HousingResultToErrorText[result];
	if resultText and resultText ~= "" then
		errorMessage = ERR_HOUSE_RESET_FAILED_FMT:format(resultText);
	end
	UIErrorsFrame:AddExternalErrorMessage(errorMessage);
end

StaticPopupDialogs["HOUSING_SHOWCASE_CONFIRM_PENDING_VOTE"] = {
	text = HOUSING_SHOWCASE_PENDING_VOTE_DIALOG,
	button1 = HOUSING_SHOWCASE_PENDING_VOTE_DIALOG_CONFIRM,
	button2 = HOUSING_SHOWCASE_PENDING_VOTE_DIALOG_CANCEL,
	OnAccept = function(self)
		C_HousingShowcase.ConfirmPendingVote();
		self:Hide();
	end,
};

function HousingEventHandlerMixin:ShowShowcasePendingVoteConfirmation()
	StaticPopup_Show("HOUSING_SHOWCASE_CONFIRM_PENDING_VOTE");
end

function HousingEventHandlerMixin:OnDecorCopyResponse(result)
	if result == Enum.HousingResult.Success then
		PlaySound(SOUNDKIT.HOUSING_COPY_SUCCESS);
	else
		local errorMessage = ERR_HOUSING_DECOR_COPY_FAILED;
		local resultText = HousingResultToErrorText[result];
		if resultText and resultText ~= "" then
			errorMessage = ERR_HOUSING_DECOR_COPY_FAILED_FMT:format(resultText);
		end

		PlaySound(SOUNDKIT.HOUSING_COPYPASTE_FAILURE);
		ChatFrameUtil.DisplaySystemMessageInPrimary(errorMessage);
		UIErrorsFrame:AddExternalErrorMessage(errorMessage);
	end
end

local function ProcessDecorItemCountString(dyeItemCounts)
	if not dyeItemCounts or TableIsEmpty(dyeItemCounts) then
		return nil, 0;
	end

	-- Sort by dye item id so the dyes are always presented in a consistent order
	local dyeItemIDs = GetKeysArray(dyeItemCounts);
	table.sort(dyeItemIDs, function(a, b) return a < b; end)
	
	local totalConsumed = 0;
	local dyeStrings = {};
	for _, dyeItemID in ipairs(dyeItemIDs) do
		local consumedCount = dyeItemCounts[dyeItemID];

		local dyeItemName = C_Item.GetItemNameByID(dyeItemID);
		if dyeItemName then
			if consumedCount > 1 then
				dyeItemName = HOUSING_DECOR_COPY_DYE_SUCCESS_MESSAGE_ENTRY:format(dyeItemName, consumedCount);
			end
			table.insert(dyeStrings, dyeItemName);
			totalConsumed = totalConsumed + consumedCount;
		end
	end
	if #dyeStrings > 0 then
		local allDyes = table.concat(dyeStrings, ", ");
		return allDyes, totalConsumed;
	end
	return nil, 0;
end

function HousingEventHandlerMixin:OnDecorPasteSuccess(pasteResults)
	local decorMessage = nil;
	if pasteResults.numMissingDecor == 0 then
		-- "all placed"
		decorMessage = HOUSING_DECOR_PASTE_SUCCESS_MESSAGE_ALL;
	else
		local totalCopiedDecor = pasteResults.numMissingDecor + pasteResults.numPlacedDecor;
		-- "x out of y placed"
		decorMessage = HOUSING_DECOR_PASTE_DECOR_SKIPPED_MESSAGE_COUNT:format(pasteResults.numPlacedDecor, totalCopiedDecor);
	end

	local dyeMessage = nil;
	local allDyesStr, dyesConsumed = ProcessDecorItemCountString(pasteResults.consumedDyeItemCounts);
	if pasteResults.numMissingDyes and pasteResults.numMissingDyes > 0 then
		if dyesConsumed and dyesConsumed > 0 then
			local totalCopiedDyes = pasteResults.numMissingDyes + dyesConsumed;
			-- "x out of y applied"
			dyeMessage = HOUSING_DECOR_COPY_DYE_SKIPPED_MESSAGE_COMPARE:format(dyesConsumed, totalCopiedDyes);
		else
			-- "x not applied"
			dyeMessage = HOUSING_DECOR_COPY_DYE_SKIPPED_MESSAGE_COUNT:format(pasteResults.numMissingDyes);
		end
	end

	if decorMessage and dyeMessage then
		-- Intentionally one after the other on one line, as both are full sentences and we want to keep them grouped as part of the same paste attempt
		ChatFrameUtil.DisplaySystemMessageInPrimary(decorMessage.." "..dyeMessage);
	elseif decorMessage then
		ChatFrameUtil.DisplaySystemMessageInPrimary(decorMessage);
	elseif dyeMessage then
		ChatFrameUtil.DisplaySystemMessageInPrimary(dyeMessage);
	end

	if allDyesStr then
		-- "dyes consumed: a, b, c"
		ChatFrameUtil.DisplaySystemMessageInPrimary(HOUSING_DECOR_COPY_DYE_SUCCESS_MESSAGE:format(allDyesStr));
	end
end

function HousingEventHandlerMixin:OnDecorPasteFailure(result)
	local errorMessage = ERR_HOUSING_DECOR_PASTE_FAILED;
	if result == Enum.HousingResult.DecorNotFoundInStorage then
		errorMessage = wasMultipleTargets and ERR_HOUSING_DECOR_PASTE_FAILED_STORAGE_MULTIPLE or ERR_HOUSING_DECOR_PASTE_FAILED_STORAGE;
	else
		local resultText = HousingResultToErrorText[result];
		if resultText and resultText ~= "" then
			errorMessage = ERR_HOUSING_DECOR_PASTE_FAILED_FMT:format(resultText);
		end
	end

	PlaySound(SOUNDKIT.HOUSING_COPYPASTE_FAILURE);
	ChatFrameUtil.DisplaySystemMessageInPrimary(errorMessage);
	UIErrorsFrame:AddExternalErrorMessage(errorMessage);
end

local HousingEventHandler = CreateAndInitFromMixin(HousingEventHandlerMixin);
EventRegistry:RegisterFrameEventAndCallback("HOUSE_PLOT_ENTERED", HousingEventHandler.OnPlotEntered, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("HOUSE_EDITOR_MODE_CHANGED", HousingEventHandler.OnEditorModeChanged, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("HOUSE_EDITOR_MODE_CHANGE_FAILURE", HousingEventHandler.OnEditorModeChangeFailed, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("OPEN_PLOT_CORNERSTONE", HousingEventHandler.OpenCornerstone, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("OPEN_NEIGHBORHOOD_CHARTER", HousingEventHandler.OpenCharter, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("OPEN_NEIGHBORHOOD_CHARTER_SIGNATURE_REQUEST", HousingEventHandler.OpenCharterSignatureRequest, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("OPEN_CREATE_GUILD_NEIGHBORHOOD_UI", HousingEventHandler.OpenCreateGuildNeighborhoodUI, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("OPEN_CREATE_CHARTER_NEIGHBORHOOD_UI", HousingEventHandler.OpenCreateCharterNeighborhoodUI, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("OPEN_CHARTER_CONFIRMATION_UI", HousingEventHandler.OpenCreateCharterNeighborhoodConfirmation, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("SHOW_PLAYER_EVICTED_DIALOG", HousingEventHandler.ShowPlayerEvictedConfirmation, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("SHOW_NEIGHBORHOOD_OWNERSHIP_TRANSFER_DIALOG", HousingEventHandler.ShowOwnershipTransferRequestConfirmation, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("SHOW_STAIR_DIRECTION_CONFIRMATION", HousingEventHandler.ShowStairDirectionConfirmation, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("NEW_HOUSING_ITEM_ACQUIRED", HousingEventHandler.ShowHousingItemAcquiredAlert, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("HOUSE_RESET_FAILED", HousingEventHandler.OnResetHouseFailed, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("SHOWCASE_SHOW_PENDING_VOTE_DIALOG", HousingEventHandler.ShowShowcasePendingVoteConfirmation, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("HOUSING_DECOR_COPY_RESPONSE", HousingEventHandler.OnDecorCopyResponse, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("HOUSING_DECOR_PASTE_SUCCESS", HousingEventHandler.OnDecorPasteSuccess, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("HOUSING_DECOR_PASTE_FAILURE", HousingEventHandler.OnDecorPasteFailure, HousingEventHandler);
EventRegistry:RegisterFrameEventAndCallback("SHOW_DYED_DECOR_COPY_CONFIRMATION", HousingFramesUtil.ShowDyedDecorCopyConfirmation, HousingFramesUtil);
