SuperDistrictMixin = {};

function SuperDistrictMixin:OnLoad()
	SetLoginScreenModel(self);

	self.selectedSuperDistrictID = nil;

	self:RegisterEvent("SUPER_DISTRICT_LIST_UPDATED");

	self.districtButtonPool = CreateFramePoolCollection();
	self.districtButtonPool:CreatePool("CHECKBUTTON", self.ButtonLayout, "SuperDistrictButtonTemplate");

	self.SubRegionDropdown:SetWidth(228);
	local function IsSelected(subRegion)
		return C_Login.GetCurrentSubRegion() == subRegion;
	end
	local function SetSelected(subRegion)
		C_Login.SetCurrentSubRegion(subRegion);
	end
	self.SubRegionDropdown:SetupMenu(function(dropdown, rootDescription)
		rootDescription:SetTag("MENU_LOGIN_SUB_REGION");

		for _, subRegion in ipairs(C_Login.GetSubRegions()) do
			local subRegionDisplayName = C_Login.GetSubRegionDisplayName(subRegion);
			if not subRegionDisplayName or subRegionDisplayName == "" then
				subRegionDisplayName = subRegion;
			end
			rootDescription:CreateRadio(subRegionDisplayName, IsSelected, SetSelected, subRegion);
		end
	end);

	self.SelectButton:SetScript("OnClick", function(...)
		self:ConfirmSuperDistrict();
	end);

	self.CancelButton:SetScript("OnClick", function(...)
		self:OnCancel();
	end);

	self:RefreshSuperDistrictButtons();
	self:UpdateSelection(self.selectedSuperDistrictID);

	self:RegisterForTransitions();
end

function SuperDistrictMixin:OnShow()
	self.SubRegionDropdown:SetShown(#C_Login.GetSubRegions() > 1);
	self:RefreshSuperDistrictButtons();

	local narrationInfo = NarrationUtil.RegionToNarrationInfo(self, NarrationUtil.TriggerType.Notification);
	if narrationInfo then
		EventRegistry:TriggerEvent("Narration.Speak", narrationInfo);
	end
end

function SuperDistrictMixin:NarrationGetName()
	return self.Title:GetText();
end

function SuperDistrictMixin:NarrationGetDescription()
	return self.Description:GetText();
end

function SuperDistrictMixin:NarrationShouldIgnoreFocus()
	return true;
end

function SuperDistrictMixin:OnEvent(event)
	if event == "SUPER_DISTRICT_LIST_UPDATED" then
		self:RefreshSuperDistrictButtons();
	end
end

function SuperDistrictMixin:RefreshSuperDistrictButtons()
	self.districtButtonPool:ReleaseAll();
	self.districtButtons = {};

	local function UpdateSelection(button, ...)
		button:OnClick(...);

		self:UpdateSelection(button.superDistrictID);
	end

	local superDistrictInfos = C_DistrictUtils.GetAvailableSuperDistricts();
	for i, superDistrictInfo in ipairs(superDistrictInfos) do
		local button = self.districtButtonPool:Acquire("SuperDistrictButtonTemplate");
		local superDistrictID = superDistrictInfo.superDistrictID;
		button.superDistrictID = superDistrictID;
		button.layoutIndex = i;
		button:SetupSuperDistrictButton(superDistrictID);
		button:Show();
		table.insert(self.districtButtons, button);

		button:SetScript("OnClick", UpdateSelection);
	end

	self.ButtonLayout:Layout();
end

function SuperDistrictMixin:UpdateSelection(superDistrictID)
	self.selectedSuperDistrictID = superDistrictID;

	local hasSelection = false;
	for i, button in ipairs(self.districtButtons) do
		local isSelected = button.superDistrictID == superDistrictID;
		button:SetChecked(isSelected);
		hasSelection = hasSelection or isSelected;
	end

	self.SelectButton:SetEnabled(hasSelection);
	self.SelectButton:SetDisabledTooltip(hasSelection and nil or SUPER_DISTRICT_SELECT_DISABLED_REASON);
end

function SuperDistrictMixin:ConfirmSuperDistrict()
	CharacterSelectUtil.ChangeSuperDistrict(self.selectedSuperDistrictID);
end

function SuperDistrictMixin:OnCancel()
	local loginState = C_Login.GetState();
	if ( not loginState.connectedToWoW ) then
		C_Login.DisconnectFromServer();
	else
		ExitSuperDistrictSelection();
	end
end

function SuperDistrictMixin:FocusGamepad()
	self.frameFooter:ShowAndActivateBindings();

	for button in self.districtButtonPool:EnumerateActive() do
		if button.layoutIndex == 1 then
			SmartNavigation:SetTargetButtonForFrame(self, button);
			break;
		end
	end
end

function SuperDistrictMixin:UnfocusGamepad()
	self.frameFooter:HideAndDeactivateBindings();
end

function SuperDistrictMixin:SetupGamepad()
	local select = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_BOTTOM, function()
		self:ConfirmSuperDistrict();
	end, ACTION_LABEL_SELECT);

	self.frameFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self, "SuperDistrictFooter");
	self.frameFooter:AddPromptedBinding(select);
	self.frameFooter:AddStandardBackPrompt();
	self.frameFooter:Finalize();
	self.frameFooter.inputLegend:ClearAllPoints();
	self.frameFooter.inputLegend:SetPoint("BOTTOM", self, "BOTTOM", 0, 10);
end

function SuperDistrictMixin:InitializeGamepad()
	self.SelectButton:Hide();
	self.CancelButton:Hide();

	if self:IsShown() then
		GamepadMode.FrameControlsManager:FrameShown(self);
	end
end

function SuperDistrictMixin:UninitializeGamepad()
	self.SelectButton:Show();
	self.CancelButton:Show();
end

function SuperDistrictMixin:SmartNavigationCloseHandler()
	self:OnCancel();
	return true;
end

function SuperDistrictMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetupGamepad, self));
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitializeGamepad, self));
	InputUtil.RegisterGamepadUninit(self, GenerateClosure(self.UninitializeGamepad, self));
end

SuperDistrictButtonMixin = CreateFromMixins(SelectableButtonMixin, DisabledTooltipButtonMixin);

function SuperDistrictButtonMixin:SetDisabledVisuals(disabled)
	self:SetAlpha(disabled and 0.55 or 1.0);
	self.Icon:SetDesaturated(disabled);
	self.Background:SetDesaturated(disabled);
	self.Circle:SetDesaturated(disabled);
end

function SuperDistrictButtonMixin:SetupSuperDistrictButton(superDistrictID)
	self.superDistrictID = superDistrictID;
	local info = C_DistrictUtils.GetSuperDistrictInfo(superDistrictID);

	local disabled = info.disallowLogin or info.noRealmsAvailable;
	self:SetEnabled(not disabled);
	self:SetDisabledVisuals(disabled);
	self:SetMotionScriptsWhileDisabled(disabled);
	self:SetDisabledTooltip(disabled and SUPER_DISTRICT_DISALLOW_LOGIN or nil, "ANCHOR_BOTTOM");
	self:SetScript("OnEnter", self.OnEnter);
	self:SetScript("OnLeave", self.OnLeave);

	self.Title:SetText(info.displayName);
	self.Icon:SetTexture(info.iconFileDataID);
	self.Description:SetText(info.description);

	local backgroundAtlas = "Mode-Selection-Card-Regular";
	if info.overrideBgAtlas and info.overrideBgAtlas ~= "" then
		backgroundAtlas = info.overrideBgAtlas;
	end
	self.Background:SetAtlas(backgroundAtlas);

	local glowAtlas =  "Mode-Selection-Card-Regular-yellow-glow";
	if info.overrideBgGlowAtlas and info.overrideBgGlowAtlas ~= "" then
		glowAtlas = info.overrideBgGlowAtlas
	end
	self:SetCheckedTexture(glowAtlas);
end

function SuperDistrictButtonMixin:OnClick()
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
	self:SetChecked(true);
end

function SuperDistrictButtonMixin:NarrationGetName()
	return self.Title:GetText();
end

function SuperDistrictButtonMixin:NarrationGetContext()
	if not self:IsEnabled() then
		return NARRATION_STATUS_DISABLED_FORMAT:format(NARRATION_OBJECT_BUTTON);
	end

	if self:GetChecked() then
		return NARRATION_STATUS_SELECTED_FORMAT:format(NARRATION_OBJECT_BUTTON);
	end

	return NARRATION_OBJECT_BUTTON;
end

function SuperDistrictButtonMixin:NarrationGetDescription()
	return self.Description:GetText();
end

function SuperDistrictButtonMixin:OnSmartNavSelect()
	self:Click();
end
