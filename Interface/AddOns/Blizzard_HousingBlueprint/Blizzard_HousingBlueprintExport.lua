----------------- Top-Level Export Panel -----------------
local ExportWhileShownEvents = {
	"HOUSING_BLUEPRINT_EXPORT_FAILURE",
	"HOUSING_BLUEPRINT_EXPORT_SUCCESS",
};

-- Inherits HousingBlueprintBaseFrameMixin
HousingBlueprintExportFrameMixin = {};

function HousingBlueprintExportFrameMixin:OnEvent(event, ...)
	if event == "HOUSING_BLUEPRINT_EXPORT_SUCCESS" then
		local shareCode = ...;
		self:OnExportSuccess(shareCode);
	elseif event == "HOUSING_BLUEPRINT_EXPORT_FAILURE" then
		local result = ...;
		self:OnExportFailure(result);
	end
end

function HousingBlueprintExportFrameMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, ExportWhileShownEvents);
end

function HousingBlueprintExportFrameMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, ExportWhileShownEvents);
end

function HousingBlueprintExportFrameMixin:StartExportFlow()
	-- Don't start in the middle of other ongoing operations
	if HousingFramesUtil.IsBlueprintOperationInProgress() then
		return false;
	end

	self:ClearData();
	self:ShowSelf();
	self:ShowContent(self.InputContent);
	return true;
end

function HousingBlueprintExportFrameMixin:StartRoomExportFlow(roomGUID)
	if not roomGUID then
		return;
	end

	local started = self:StartExportFlow();
	if started then
		self.roomGUID = roomGUID;
		self.InputContent:UpdateStairwellWarning(Enum.HousingBlueprintType.Room, roomGUID);
		self.InputContent:ShowRoomInput();
	end
end

function HousingBlueprintExportFrameMixin:ClearData()
	self:UpdateLoadingState(--[[isWaitingForResult=]]false);
	self.InputContent:ClearData();
	self.SuccessContent:ClearData();
	self.roomGUID = nil;
end

function HousingBlueprintExportFrameMixin:ShowContent(contentFrame)
	self.InputContent:SetShown(self.InputContent == contentFrame);
	self.SuccessContent:SetShown(self.SuccessContent == contentFrame);

	self:MarkDirty();
end

function HousingBlueprintExportFrameMixin:OnSaveClicked()
	if not self.InputContent:IsInputValid() then
		return;
	end

	PlaySound(SOUNDKIT.HOUSING_BLUEPRINTS_BUTTONS);

	self:UpdateLoadingState(--[[isWaitingForResult=]]true);
	local selectedType, nameText = self.InputContent:GetInputValues();

	if selectedType == Enum.HousingBlueprintType.Room then
		local roomGUID = self.roomGUID or C_HousingLayout.GetRoomPlayerIsIn();
		C_HousingBlueprint.ExportRoomBlueprint(nameText, roomGUID);
	else
		C_HousingBlueprint.ExportBlueprint(selectedType, nameText);
	end
end

function HousingBlueprintExportFrameMixin:OnCollectionButtonClicked()
	PlaySound(SOUNDKIT.HOUSING_BLUEPRINTS_BUTTONS);
	if HousingFramesUtil.TryOpenBlueprintCollection() then
		self:HideSelf();
	end
end

function HousingBlueprintExportFrameMixin:UpdateLoadingState(isWaitingForResult)
	self.isWaitingForResult = isWaitingForResult;
	self.LoadingOverlay:SetShown(self.isWaitingForResult);
	self.InputContent:UpdateLoadingState(self.isWaitingForResult);
	self.CloseButton:SetEnabled(not self.isWaitingForResult);

	if isWaitingForResult and (not self.loopSoundHandle) then
		local _, soundHandle = PlaySound(SOUNDKIT.HOUSING_BLUEPRINTS_EXPORT_LOOP);
		self.loopSoundHandle = soundHandle;
	elseif (not isWaitingForResult) and self.loopSoundHandle then
		StopSound(self.loopSoundHandle);
		self.loopSoundHandle = nil;
	end
end

function HousingBlueprintExportFrameMixin:OnExportSuccess(shareCode)
	self:UpdateLoadingState(--[[isWaitingForResult=]]false);
	PlaySound(SOUNDKIT.HOUSING_BLUEPRINTS_EXPORT_SUCCESS);
	local _, nameText = self.InputContent:GetInputValues();
	self.SuccessContent:SetData(HOUSING_BLUEPRINT_EXPORT_NAME_SAVED_FMT:format(nameText), shareCode);
	self:ShowContent(self.SuccessContent);
end

function HousingBlueprintExportFrameMixin:OnExportFailure(result)
	self:UpdateLoadingState(--[[isWaitingForResult=]]false);

	local errorText = HousingResultToErrorText[result];
	if not errorText then
		errorText = ERR_HOUSING_RESULT_BLUEPRINT_GENERIC_EXPORT_ERROR;
	end

	self.InputContent:SetNoticeText(HOUSING_BLUEPRINT_EXPORT_ERROR_FMT:format(errorText), --[[isError=]]true);
end

function HousingBlueprintExportFrameMixin:IsOperationInProgress()
	return self.isWaitingForResult;
end

----------------- Input Content -----------------
HousingBlueprintExportInputContentMixin = {};

function HousingBlueprintExportInputContentMixin:OnLoad()
	self.NameInputBox.Instructions:SetText(HOUSING_BLUEPRINT_EXPORT_NAME_PLACEHOLDER);
	self.NameInputBox:SetMaxLetters(Constants.HousingConsts.BlueprintNameMaxCharacters);
	-- Replace the inherited indentation
	self.NameInputBox.Instructions:SetAllPoints();

	self.NameInputBox:SetScript("OnTextChanged", function()
		InputBoxInstructions_OnTextChanged(self.NameInputBox);
		self:UpdateSaveButton();
	end);

	self.SaveButton:SetScript("OnClick", function()
		self:GetParent():OnSaveClicked();
	end);
end

function HousingBlueprintExportInputContentMixin:OnShow()
	self.TypeDropdown:SetupMenu(function(dropdown, rootDescription)
		local function IsSelected(blueprintType)
			return self.selectedType and self.selectedType == blueprintType;
		end

		local function SetSelected(blueprintType)
			self.selectedType = blueprintType;
			self:UpdateStairwellWarning(blueprintType, C_HousingLayout.GetRoomPlayerIsIn());
			self:UpdateSaveButton();
		end

		local function AddBlueprintTypeOption(blueprintType)
			if C_HousingBlueprint.CanExportTypeFromCurrentLocation(blueprintType) then
				local optionName = HousingBlueprintTypeOptionStrings[blueprintType];
				rootDescription:CreateHighlightRadio(optionName, IsSelected, SetSelected, blueprintType);
			end
		end

		AddBlueprintTypeOption(Enum.HousingBlueprintType.House);
		AddBlueprintTypeOption(Enum.HousingBlueprintType.Interior);
		AddBlueprintTypeOption(Enum.HousingBlueprintType.Exterior);
		AddBlueprintTypeOption(Enum.HousingBlueprintType.Room);
	end);
	self.TypeDropdown:Show();
	self:MarkDirty();
end

function HousingBlueprintExportInputContentMixin:ShowRoomInput()
	self.selectedType = Enum.HousingBlueprintType.Room;
	self.NameInputLabel:Show();
	self.TypeDropdown:Hide();
	self:MarkDirty();
end

function HousingBlueprintExportInputContentMixin:ClearData()
	self.selectedType = nil;
	self.isWaitingForResult = nil;
	self.TypeDropdown:CloseMenu();
	self.NameInputBox:SetText("");
	self.SaveButton:Disable();
	self.SaveButton:SetDisabledTooltip(nil);
	self.ErrorText:Hide();
	self.NameInputLabel:Hide();
end

function HousingBlueprintExportInputContentMixin:UpdateLoadingState(isWaitingForResult)
	self.isWaitingForResult = isWaitingForResult;
	self.NameInputBox:SetEnabled(not isWaitingForResult);
	self.TypeDropdown:SetEnabled(not isWaitingForResult);
	self:UpdateSaveButton();
end

function HousingBlueprintExportInputContentMixin:SetNoticeText(text, isError)
	self.ErrorText:SetText(text);
	if text and text ~= "" then
		local textColor = isError and RED_FONT_COLOR or HIGHLIGHT_FONT_COLOR;
		self.ErrorText:SetTextColor(textColor:GetRGB());
		self.ErrorText:Show();
	else
		self.ErrorText:Hide();
	end
	self:MarkDirty();
end

function HousingBlueprintExportInputContentMixin:IsInputValid()
	return self:IsTypeSelectionValid() and self:IsNameInputValid();
end

function HousingBlueprintExportInputContentMixin:GetInputValues()
	return self.selectedType, self.NameInputBox:GetText();
end

function HousingBlueprintExportInputContentMixin:IsTypeSelectionValid()
	return self.selectedType ~= nil;
end

function HousingBlueprintExportInputContentMixin:IsNameInputValid()
	local nameText = self.NameInputBox:GetText();
	local numChars = strlenutf8(nameText);
	return numChars >= Constants.HousingConsts.BlueprintNameMinCharacters and numChars <= Constants.HousingConsts.BlueprintNameMaxCharacters;
end

function HousingBlueprintExportInputContentMixin:UpdateStairwellWarning(blueprintType, roomGUID)
	if blueprintType == Enum.HousingBlueprintType.Room then
		if C_HousingLayout.RoomHasStairs(roomGUID) then
			self:SetNoticeText(HOUSING_BLUEPRINT_EXPORT_STAIRWELL_WARNING, --[[isError=]]false);
			return;
		end
	end

	self:SetNoticeText("", --[[isError=]]false);
end

function HousingBlueprintExportInputContentMixin:UpdateSaveButton()
	if self.isWaitingForResult then
		self.SaveButton:Disable();
		self.SaveButton:SetDisabledTooltip(nil);
	else
		local isTypeValid = self:IsTypeSelectionValid();
		local isNameValid = self:IsNameInputValid();
		if isTypeValid and isNameValid then
			self.SaveButton:Enable();
			self.SaveButton:SetDisabledTooltip(nil);
		else
			local disabledTooltip = nil;
			if not isTypeValid and not isNameValid then
				disabledTooltip = HOUSING_BLUEPRINT_EXPORT_SAVE_TOOLTIP_TYPE_AND_NAME;
			elseif not isNameValid then
				disabledTooltip = HOUSING_BLUEPRINT_EXPORT_SAVE_TOOLTIP_NAME;
			else
				disabledTooltip = HOUSING_BLUEPRINT_EXPORT_SAVE_TOOLTIP_TYPE;
			end
			self.SaveButton:Disable();
			self.SaveButton:SetDisabledTooltip(disabledTooltip, "ANCHOR_BOTTOM");
		end
	end
end

----------------- Success Content -----------------
HousingBlueprintExportSuccessContentMixin = {};

function HousingBlueprintExportSuccessContentMixin:OnLoad()
	self.ShareCodeBox.EditBox:SetAutoFocus(false);
	self.ShareCodeBox.EditBox:SetReadOnly(true);

	-- Ensure the success content's min size is wide enough for the localized text in both final share buttons, while also keeping them equal sizes
	local chatLinkWidth = self.ChatLinkButton:GetTextWidth() + 40;
	local clipboardWidth =  self.ClipboardButton:GetTextWidth() + 40;
	local largestShareButtonWidth = math.max(chatLinkWidth, clipboardWidth);
	self.minimumWidth = largestShareButtonWidth + largestShareButtonWidth + 10;

	self.ClipboardButton:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.HOUSING_BLUEPRINTS_BUTTONS);
		CopyToClipboard(self.ShareCodeBox.EditBox:GetText());
		ChatFrameUtil.DisplaySystemMessageInPrimary(HOUSING_BLUEPRINT_EXPORT_CLIPBOARD_CONFIRMATION);
	end);

	self.BlueprintsCollectionButton:SetScript("OnClick", function()
		self:GetParent():OnCollectionButtonClicked();
	end);

	self.BlueprintsCollectionButton:Disable();

	self.ChatLinkButton:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.HOUSING_BLUEPRINTS_BUTTONS);
		local blueprintLink = C_HousingBlueprint.GetBlueprintHyperlink(self.ShareCodeBox.EditBox:GetText());
		if not ChatFrameUtil.InsertLink(blueprintLink) then
			ChatFrameUtil.OpenChat(blueprintLink);
		end
	end);
end

function HousingBlueprintExportSuccessContentMixin:OnShow()
	if HousingFramesUtil.IsBlueprintCollectionAvailable() then
		self.BlueprintsCollectionButton:Enable();
	else
		self.BlueprintsCollectionButton:Disable();
		self.BlueprintsCollectionButton:SetDisabledTooltip(HOUSING_BLUEPRINT_EXPORT_BLUEPRINTS_COLLECTION_BUTTON_DISABLED, "ANCHOR_BOTTOM");
	end
end

function HousingBlueprintExportSuccessContentMixin:SetData(savedName, shareCode)
	self.SavedName:SetText(savedName);
	self.ShareCodeBox.EditBox:SetText(shareCode);
end

function HousingBlueprintExportSuccessContentMixin:ClearData()
	self.SavedName:SetText("");
	self.ShareCodeBox.EditBox:SetText("");
end
