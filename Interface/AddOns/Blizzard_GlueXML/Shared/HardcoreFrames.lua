HardcorePopUpFrameMixin = {};

HARDCORE_POPUP_SCREEN = {
    REALM_SELECT        = 1,
    CHARACTER_SELECT    = 2,
}

function HardcorePopUpFrameMixin:SetBodyText(text)
	self.ScrollBox.Text:SetText(text);
    self.ScrollBox:FullUpdate(ScrollBoxConstants.UpdateImmediately);
	self.ScrollBox:ScrollToBegin();
end

function HardcorePopUpFrameMixin:Reset()
	self:SetBodyText("");
    self.screen = nil;
    self.realmInfo = nil;
end

function HardcorePopUpFrameMixin:OnLoad()
	NineSliceUtil.ApplyLayoutByName(self.Border, "Dialog");
	ScrollUtil.InitScrollBoxWithScrollBar(self.ScrollBox, self.ScrollBar, CreateScrollBoxLinearView());
    self.screen = nil;
    self.realmInfo = nil;
	self:RegisterForTransitions();
end

function HardcorePopUpFrameMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetupGamepad, self));
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitGamepad, self));
end

function HardcorePopUpFrameMixin:NarrationShouldIgnoreFocus()
	-- The warning text is announced when the popup opens and shouldn't restart on mouse over.
	return true;
end

function HardcorePopUpFrameMixin:NarrationGetName()
	return self.ScrollBox.Text:NarrationGetName();
end

function HardcorePopUpFrameMixin:OnShow()
	-- A visible fraction of 1 means all of the warning text fits without scrolling.
	self.ScrollBar:SetShown(self.ScrollBar:GetVisibleExtentPercentage() ~= 1);

	GlueParent_AddModalFrame(self);

	-- Wait a frame so the HTML text data is laid out and the popup focus change doesn't interrupt the announcement.
	RunNextFrame(function()
		if not self:IsShown() then
			return;
		end

		local narrationInfo = NarrationUtil.RegionToNarrationInfo(self, NarrationUtil.TriggerType.Notification);
		if narrationInfo then
			EventRegistry:TriggerEvent("Narration.Speak", narrationInfo);
		end
	end);
end

function HardcorePopUpFrameMixin:OnHide()
	GlueParent_RemoveModalFrame(self);
    self:Reset();
end

function HardcorePopUpFrameMixin:InitGamepad()
	-- Use Smart Navigation for scrolling, but not for selecting buttons.
	SmartNavigation_MarkFrameIgnored(self);
end

function HardcorePopUpFrameMixin:SetupGamepad()
	self.gamepadBindings = GamepadMode.CreateBindingGroup("HardcoreWarningBindings");
	self.gamepadBindings:BlockDpadAndFaceButtons();
	self.gamepadBindings:AddFunctionBinding(GAMEPAD_FACE_BOTTOM, function()
		self.AcceptButton:Click();
	end);
	self.gamepadBindings:AddFunctionBinding(GAMEPAD_FACE_RIGHT, function()
		self.DeclineButton:Click();
	end);

	self.acceptIcon = GamepadMode.AddGamepadIconToButton(self.AcceptButton, GAMEPAD_FACE_BOTTOM);
	self.declineIcon = GamepadMode.AddGamepadIconToButton(self.DeclineButton, GAMEPAD_FACE_RIGHT);
end

function HardcorePopUpFrameMixin:FocusGamepad()
	GamepadMode.ActivateBindingGroup(self.gamepadBindings);
	GamepadMode.SetGamepadIconShown(self.acceptIcon, true);
	GamepadMode.SetGamepadIconShown(self.declineIcon, true);

	SmartNavigation:SetScrollFrameForFrame(self, self.ScrollBox);
	GamepadScrollBarHint:SetOwner(self.ScrollBar.Track.Thumb, "CENTER");
	GamepadScrollBarHint:Show();
end

function HardcorePopUpFrameMixin:UnfocusGamepad()
	GamepadMode.DeactivateBindingGroup(self.gamepadBindings);
	GamepadMode.SetGamepadIconShown(self.acceptIcon, false);
	GamepadMode.SetGamepadIconShown(self.declineIcon, false);
	SmartNavigation:SetScrollFrameForFrame(self, nil);
	GamepadScrollBarHint:Hide();
end

function HardcorePopUpFrameMixin:SetRealmInfo(realmInfo)
    self.selectedRealm = realmInfo;
end

function HardcorePopUpFrameMixin:ShowRealmSelectionWarning()
	self:SetBodyText(HTML_START .. HARDCORE_WARNING .. HTML_END);
    self:SetSize(510, 240);
    self.ScrollBox:SetSize(430,220);
    self.screen = HARDCORE_POPUP_SCREEN.REALM_SELECT;
    self:Show();
end

function HardcorePopUpFrameMixin:ShowCharacterCreationWarning()
	self:SetSize(510, 580);
	self.ScrollBox:SetSize(430, 470);
	self:SetBodyText(HTML_START .. HARDCORE_CHARACTER_CREATE_WARNING .. HARDCORE_CHARACTER_CREATE_WARNING_TWO .. HTML_END);
	self.screen = HARDCORE_POPUP_SCREEN.CHARACTER_SELECT;
	self:Show();
end

HardcorePopUpDeclineButtonMixin = {};

function HardcorePopUpDeclineButtonMixin:OnClick()
	self:GetParent():Hide();
end

CharacterReincarnatePopUpDialogMixin = {};

function CharacterReincarnatePopUpDialogMixin:OnLoad()
    self:RegisterEvent("CHARACTER_LIST_UPDATE");
    self:RegisterEvent("CHARACTER_DELETION_RESULT");
end

function CharacterReincarnatePopUpDialogMixin:ShowWarning()
    local guid, name, className, level = C_Reincarnation.GetReincarnatingCharacter();
    CharacterReincarnatePopUpText1:SetFormattedText(REINCARNATE_CHARACTER_CONFIRMATION, name, level, className);
    CharacterReincarnatePopUpText1:SetHeight(16 + CharacterDeleteText1:GetHeight() + CharacterDeleteText2:GetHeight() + 23 + CharacterDeleteEditBox:GetHeight() + 8 + CharacterDeleteButton1:GetHeight() + 16);
    CharacterReincarnatePopUpButton1:Disable();
    self:Show()
end

function CharacterReincarnatePopUpDialogMixin:OnEvent(event, ...)
    if (event == "CHARACTER_LIST_UPDATE" or event == "CHARACTER_DELETION_RESULT") then
        self:Hide();
    end
end
