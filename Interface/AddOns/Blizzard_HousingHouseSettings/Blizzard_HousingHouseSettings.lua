HousingHouseSettingsFrameMixin = {}

local HouseSettingsFrameShownEvents =
{
	"PLAYER_CHARACTER_LIST_UPDATED",
	"CURRENT_HOUSE_INFO_RECIEVED",
	"VISIT_CODE_GENERATED",
};

local HouseAccessFlags =
{
	Enum.HouseSettingFlags.HouseAccessNeighbors,
	Enum.HouseSettingFlags.HouseAccessGuild,
	Enum.HouseSettingFlags.HouseAccessFriends,
	Enum.HouseSettingFlags.HouseAccessParty,
};

local PlotAccessFlags =
{
	Enum.HouseSettingFlags.PlotAccessNeighbors,
	Enum.HouseSettingFlags.PlotAccessGuild,
	Enum.HouseSettingFlags.PlotAccessFriends,
	Enum.HouseSettingFlags.PlotAccessParty,
};

local BlueprintExportFlags =
{
	Enum.HouseSettingFlags.BlueprintExportNeighbors,
	Enum.HouseSettingFlags.BlueprintExportGuild,
	Enum.HouseSettingFlags.BlueprintExportFriends,
	Enum.HouseSettingFlags.BlueprintExportParty,
};

local GuestbookAccessFlags =
{
	Enum.HouseSettingFlags.GuestbookAccessNeighbors,
	Enum.HouseSettingFlags.GuestbookAccessGuild,
	Enum.HouseSettingFlags.GuestbookAccessFriends,
	Enum.HouseSettingFlags.GuestbookAccessParty,
};

function HousingHouseSettingsFrameMixin:OnLoad()
	self.PlotAccess:SetupOptions(HOUSING_HOUSE_SETTINGS_PLOTACCESS, PlotAccessFlags, Enum.HouseSettingFlags.PlotAccessAnyone);
	self.PlotAccess:SetOptionSelectedCallback(self.OnAccessChanged);
	self.PlotAccess:SetupAccessTypeDropdown();
	self.PlotAccess:SetTooltipText(HOUSING_HOUSE_SETTINGS_PLOTACCESS_TOOLTIP);

	self.HouseAccess:SetupOptions(HOUSING_HOUSE_SETTINGS_HOUSEACCESS, HouseAccessFlags, Enum.HouseSettingFlags.HouseAccessAnyone);
	self.HouseAccess:SetOptionSelectedCallback(self.OnAccessChanged);
	self.HouseAccess:SetupAccessTypeDropdown();
	self.HouseAccess:SetTooltipText(HOUSING_HOUSE_SETTINGS_HOUSEACCESS_TOOLTIP);

	self.BlueprintExport:SetupOptions(HOUSING_HOUSE_SETTINGS_BLUEPRINTEXPORT, BlueprintExportFlags, Enum.HouseSettingFlags.BlueprintExportAnyone);
	self.BlueprintExport:SetOptionSelectedCallback(self.OnAccessChanged);
	self.BlueprintExport:SetupAccessTypeDropdown();
	self.BlueprintExport:SetTooltipText(HOUSING_HOUSE_SETTINGS_BLUEPRINTEXPORT_TOOLTIP);

	self.GuestbookAccess:SetupOptions(HOUSING_HOUSE_SETTINGS_GUESTBOOK, GuestbookAccessFlags, Enum.HouseSettingFlags.GuestbookAccessAnyone);
	self.GuestbookAccess:SetOptionSelectedCallback(self.OnAccessChanged);
	self.GuestbookAccess:SetupAccessTypeDropdown();
	self.GuestbookAccess:SetTooltipText(HOUSING_HOUSE_SETTINGS_GUESTBOOK_TOOLTIP);

	self.IgnoreListButton:SetScript("OnClick", self.OnIgnoreListClicked);
	self.AbandonHouseButton:SetScript("OnClick", GenerateClosure(self.OnAbandonHouseClicked, self));
	self.SaveButton:SetScript("OnClick", GenerateClosure(self.OnSaveClicked, self));

	self.HouseOwnerDropdown:SetWidth(200);
	self.VisitCodeButton:SetScript("OnClick", function()
		C_Housing.RequestNewVisitCode();
		self.VisitCodeButton:Hide();
	end);
	self.VisitCodeEditBoxContainer.VisitCodeBox.EditBox:SetAutoFocus(false);
	self.VisitCodeEditBoxContainer.ClipboardButton:SetScript("OnClick", function()
		CopyToClipboard(self.VisitCodeEditBoxContainer.VisitCodeBox.EditBox:GetText());
	end);
	self.VisitCodeEditBoxContainer.RefreshButton:SetScript("OnClick", function()
		C_Housing.RequestNewVisitCode();
	end);
end

function HousingHouseSettingsFrameMixin:SetHouseInfo(houseInfo)
	--If the plotID is -1 we failed to fetch the info for this house from the server
	--disable house settings until we get current house settings
	if houseInfo.plotID == -1 then
		self.HouseNameText:SetText("");
		self.PlotAccess:DisableSettings();
		self.HouseAccess:DisableSettings();
		self.BlueprintExport:DisableSettings();
		self.AbandonHouseButton:Disable();
		self.SaveButton:Disable();
		return;
	end
	self.houseInfo = houseInfo;
	self.HouseNameText:SetText(houseInfo.houseName);

	if houseInfo.privateVisitCode and houseInfo.privateVisitCode ~= "" then
		self.VisitCodeEditBoxContainer.VisitCodeBox.EditBox:SetText(houseInfo.privateVisitCode);
		self.VisitCodeEditBoxContainer:Show();
		self.VisitCodeButton:Hide();
	else
		self.VisitCodeEditBoxContainer:Hide();
		self.VisitCodeButton:Show();
	end
	local selectedSettings = C_Housing.GetHousingAccessFlags();
	self.PlotAccess:SetSelectedSettings(selectedSettings);
	self.HouseAccess:SetSelectedSettings(selectedSettings);
	self.BlueprintExport:SetSelectedSettings(selectedSettings);
	self.GuestbookAccess:SetSelectedSettings(selectedSettings);
	self.AbandonHouseButton:Enable();
	if self.selectedOwnerID and self.selectedOwnerID ~= -1 then
		self.SaveButton:Enable();
	end
end

function HousingHouseSettingsFrameMixin:OnEvent(event, ...)
	if event == "PLAYER_CHARACTER_LIST_UPDATED" then
		local characterList, currentOwnerIndex = ...;
		self:SetupOwnerDropdown(characterList, currentOwnerIndex);
	elseif event == "CURRENT_HOUSE_INFO_RECIEVED" then
		local houseInfo = ...;
		self:SetHouseInfo(houseInfo);
		C_Housing.RequestPlayerCharacterList();
	elseif event == "CURRENT_HOUSE_INFO_UPDATED" then
		local houseInfo = ...;
		self:SetHouseInfo(houseInfo);
	elseif event == "VISIT_CODE_GENERATED" then
		local visitcode = ...;
		self.VisitCodeEditBoxContainer.VisitCodeBox.EditBox:SetText(visitcode);
		self.VisitCodeEditBoxContainer:Show();
	end
end

function HousingHouseSettingsFrameMixin:OnOwnerSelected(houseOwnerID)
	self.selectedOwnerID = houseOwnerID;
	local text, color = self:GetSelectedOwnerText();
	self.HouseOwnerDropdown:OverrideText(text);
	self.HouseOwnerDropdown.Text:SetTextColor(color.r, color.g, color.b);
end

function HousingHouseSettingsFrameMixin:SetupOwnerDropdown(characterList, currentOwnerIndex)
	self.selectedOwnerID = currentOwnerIndex;
	self.characterList = characterList;

	self.HouseOwnerDropdown:SetupMenu(function(dropdown, rootDescription)
		local extent = 20;
		local maxHousesShown = 8;
		local maxScrollExtent = extent * maxHousesShown;
		rootDescription:SetScrollMode(maxScrollExtent);

		for houseOwnerID = 1, #characterList do
			local function OnClick()
				self:OnOwnerSelected(houseOwnerID);
			end;
			local charInfo = characterList[houseOwnerID];
			local classInfo = C_CreatureInfo.GetClassInfo(charInfo.classID);
			local color = (classInfo and RAID_CLASS_COLORS[classInfo.classFile]) or NORMAL_FONT_COLOR;
			local button = rootDescription:CreateButton(charInfo.characterName, OnClick);
			button:AddInitializer(function(button, description, menu)
				button.fontString:SetTextColor(color.r, color.g, color.b);
			end);
			if charInfo.error ~= Enum.HouseOwnerError.None then
				button:SetEnabled(false);
				button:SetOnEnter(function(self)
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
					GameTooltip:SetText(HouseOwnerErrorTypeStrings[charInfo.error], RED_FONT_COLOR:GetRGB());
					GameTooltip:Show();
				end);
				button:SetOnLeave(function(self)
					GameTooltip:Hide();
				end);
			end
		end
	end);

	local text, color = self:GetSelectedOwnerText();
	self.HouseOwnerDropdown:OverrideText(text);
	self.HouseOwnerDropdown.Text:SetTextColor(color.r, color.g, color.b);

	--If the selected index is -1 we failed to fetch the player's list of characters from the server, re-request it
	if self.selectedOwnerID == -1 then
		self.HouseOwnerDropdown:Disable();
		self.SaveButton:Disable();
		C_Housing.RequestPlayerCharacterList();
	else
		if self.houseInfo then
			self.SaveButton:Enable();
		end
		self.HouseOwnerDropdown:Enable();
	end
end

function HousingHouseSettingsFrameMixin:GetSelectedOwnerText()
	if self.selectedOwnerID == -1 then
		return "", RED_FONT_COLOR;
	end
	local charInfo = self.characterList[self.selectedOwnerID];
	local classInfo = C_CreatureInfo.GetClassInfo(charInfo.classID);
	local color = (classInfo and RAID_CLASS_COLORS[classInfo.classFile]) or NORMAL_FONT_COLOR;
	return charInfo.characterName, color;
end

function HousingHouseSettingsFrameMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, HouseSettingsFrameShownEvents);
	C_Housing.RequestCurrentHouseInfo();
	PlaySound(SOUNDKIT.HOUSING_SETTINGS_OPEN_MENU);
end

function HousingHouseSettingsFrameMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, HouseSettingsFrameShownEvents);
	PlaySound(SOUNDKIT.HOUSING_SETTINGS_CLOSE_MENU);
	StaticPopupSpecial_Hide(AbandonHouseConfirmationDialog);

	HousingControlsFrame.OwnerControlFrame.SettingsButton:UpdateState();
end

function HousingHouseSettingsFrameMixin:OnAccessChanged()
	--TODO: save out a dirty bool in case we want a popup when closing the panel with pending changes instead of saving?
end

function HousingHouseSettingsFrameMixin:OnIgnoreListClicked()
	--friends frame can't open while house settings is showing
	HideUIPanel(HousingHouseSettingsFrame);
	ToggleFriendsFrame(FRIEND_TAB_FRIENDS);
	ToggleIgnorePanel();
	PlaySound(SOUNDKIT.HOUSING_BULLETIN_BOARD_BUTTONS);
end

function HousingHouseSettingsFrameMixin:OnAbandonHouseClicked()
	PlaySound(SOUNDKIT.HOUSING_SETTINGS_RELINQUISH_BUTTON);
	AbandonHouseConfirmationDialog:SetHouseInfo(self.houseInfo);
	StaticPopupSpecial_Show(AbandonHouseConfirmationDialog);
end

function HousingHouseSettingsFrameMixin:OnSaveClicked()
	PlaySound(SOUNDKIT.HOUSING_SETTINGS_SAVE_BUTTON);
	--save button shouldn't be enabled if the character list is nil, but if we get here, don't try to use it
	if self.characterList then
		local newOwnerGUID = self.characterList[self.selectedOwnerID].playerGUID;
		local accessSettings = FlagsUtil.Combine(self.PlotAccess.selectedOptions, self.HouseAccess.selectedOptions, true);
		accessSettings = FlagsUtil.Combine(accessSettings, self.BlueprintExport.selectedOptions, true);
		accessSettings = FlagsUtil.Combine(accessSettings, self.GuestbookAccess.selectedOptions, true);
		C_Housing.SaveHouseSettings(newOwnerGUID, accessSettings);
	end
	HideUIPanel(self);
end

HouseSettingsAccessOptionsMixin = {}

function HouseSettingsAccessOptionsMixin:SetSelectedSettings(currentlySelectedSettings)
	self.selectedOptions = 0;
	if FlagsUtil.IsSet(currentlySelectedSettings, self.anyoneAccessFlag) then
		self:ToggleAnyoneAcessType();
	else
		for _i, accessType in pairs(self.accessTypes) do
			if FlagsUtil.IsSet(currentlySelectedSettings, accessType) then
				local isSet = true;
				local skipSFX = true;
				self:OptionSelected(accessType, isSet, skipSFX);
			end
		end
	end
	self.AccessTypeDropdown:Update();
	self.AccessTypeDropdown:Enable();
end

function HouseSettingsAccessOptionsMixin:DisableSettings()
	self.AccessTypeDropdown:Disable();
end

function HouseSettingsAccessOptionsMixin:SetTooltipText(tooltipText)
	self.tooltipText = tooltipText;
end

function HouseSettingsAccessOptionsMixin:OnEnter()
	GameTooltip:SetOwner(self, "ANCHOR_TOP");
	GameTooltip_AddNormalLine(GameTooltip, self.tooltipText);
	GameTooltip:Show();
end

function HouseSettingsAccessOptionsMixin:OnLeave()
	GameTooltip:Hide();
end

function HouseSettingsAccessOptionsMixin:SetupAccessTypeDropdown()

	self.AccessTypeDropdown:SetWidth(200);

	self.AccessTypeDropdown:SetupMenu(function(dropdown, rootDescription)

		rootDescription:CreateButton(UNCHECK_ALL, function() self:UncheckAll() end);
		rootDescription:CreateSpacer();
		rootDescription:CreateCheckbox(HOUSING_HOUSE_SETTINGS_ANYONE, function() return self:IsOptionSelected(self.anyoneAccessFlag) end, function()
			self:ToggleAnyoneAcessType() end);
		rootDescription:CreateDivider();
		for _i, accessType in pairs(self.accessTypes) do
			rootDescription:CreateCheckbox(HousingAccessTypeStrings[accessType], function() return self:IsOptionSelected(accessType) end, function()
			self:OptionSelected(accessType, not self:IsOptionSelected(accessType)) end);
		end

	end);

	self.AccessTypeDropdown:SetDefaultText(HOUSING_HOUSE_SETTINGS_NOONE);
	self.AccessTypeDropdown:SetSelectionText(function(selections)
		if self:IsOptionSelected(self.anyoneAccessFlag) then
			return HOUSING_HOUSE_SETTINGS_ANYONE;
		end


	end);
end

function HouseSettingsAccessOptionsMixin:ToggleAnyoneAcessType()
	if self:IsOptionSelected(self.anyoneAccessFlag) then
		local skipSFX = true;
		self:OptionSelected(self.anyoneAccessFlag, false, skipSFX);
	else
		self.selectedOptions = 0;
		self.selectedOptions = FlagsUtil.Combine(self.selectedOptions, self.anyoneAccessFlag, true);
		for _i, accessType in pairs(self.accessTypes) do
			self.selectedOptions = FlagsUtil.Combine(self.selectedOptions, accessType, true);
		end
	end
end

function HouseSettingsAccessOptionsMixin:UncheckAll()
	self.selectedOptions = 0;
end

function HouseSettingsAccessOptionsMixin:SetupOptions(label, accessTypes, anyoneAccessFlag)
	self.accessTypes = accessTypes;
	self.anyoneAccessFlag = anyoneAccessFlag;
	self.selectedOptions = 0;
	self.Label:SetText(label);

end

function HouseSettingsAccessOptionsMixin:SetOptionSelectedCallback(callbackFunction)
	self.callbackFunction = callbackFunction;
end

function HouseSettingsAccessOptionsMixin:OptionSelected(accessType, isChecked, skipSFX)
	self.selectedOptions = FlagsUtil.Combine(self.selectedOptions, accessType, isChecked);
	if not isChecked then
		--anyone can only be true when all other flags are true
		self.selectedOptions = FlagsUtil.Combine(self.selectedOptions, self.anyoneAccessFlag, false);
	end

	if not skipSFX then
		PlaySound(SOUNDKIT.HOUSING_SETTINGS_TOGGLE_CHECKBOX);
	end

	if self.callbackFunction then
		self.callbackFunction(self.selectedOptions);
	end
end

function HouseSettingsAccessOptionsMixin:IsOptionSelected(accessType)
	return FlagsUtil.IsSet(self.selectedOptions, accessType);
end

AbandonHouseConfirmationDialogMixin = {}

function AbandonHouseConfirmationDialogMixin:OnLoad()
	self.ConfirmButton:SetText(HOUSING_HOUSE_SETTINGS_ABANDON_CONFIRM);
	self.CancelButton:SetText(HOUSING_HOUSE_SETTINGS_ABANDON_CANCEL);
	self.ConfirmButton:SetScript("OnClick", GenerateClosure(self.OnConfirmClicked, self));
	self.CancelButton:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.HOUSING_SETTINGS_RELINQUISH_BUTTON_CANCEL);
		StaticPopupSpecial_Hide(AbandonHouseConfirmationDialog);
	end);
	SmallMoneyFrame_OnLoad(self.RefundContainer.RefundMoneyFrame);
	MoneyFrame_SetType(self.RefundContainer.RefundMoneyFrame, "STATIC");
end

function AbandonHouseConfirmationDialogMixin:SetHouseInfo(houseInfo)
	self.houseInfo = houseInfo;
	self.HouseName:SetText(houseInfo.houseName);

	--Money frame STATIC info does not force show when set to 0, swap to using GUILD_REPAIR which is identical to STATIC except it shows 0 values
	local refundAmount =  C_Housing.GetCurrentHouseRefundAmount();
	if refundAmount == 0 then
		MoneyFrame_SetType(self.RefundContainer.RefundMoneyFrame, "GUILD_REPAIR");
	else
		MoneyFrame_SetType(self.RefundContainer.RefundMoneyFrame, "STATIC");
	end
	MoneyFrame_Update("AbandonHouseRefundMoneyFrame", refundAmount);
end

function AbandonHouseConfirmationDialogMixin:OnConfirmClicked()
	PlaySound(SOUNDKIT.HOUSING_SETTINGS_RELINQUISH_BUTTON_CONFIRMATION);

	C_Housing.RelinquishHouse(self.houseInfo.houseGUID);
	HideUIPanel(HousingHouseSettingsFrame);
end
