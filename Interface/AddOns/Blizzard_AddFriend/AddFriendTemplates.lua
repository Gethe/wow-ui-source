BattleNetInviteFrameMixin = {};

StaticPopupDialogs["BATTLE_NET_FRIEND_UPGRADE"] = {
	text = BATTLE_NET_FRIEND_UPGRADE_PROMPT,
	button1 = YES,
	button2 = NO,
	OnAccept = function()
		C_BattleNet.SendTitleFriendUpgradeInvite();
	end,
	OnCancel = function()
		C_BattleNet.CancelTitleFriendUpgradeInvite();
	end,
	timeout = 0,
	exclusive = 1,
	whileDead = 1,
	hideOnEscape = 1,
};

EventRegistry:RegisterFrameEventAndCallback("BATTLE_NET_FRIEND_UPGRADE_PROMPT_SHOW", function(_owner, targetName)
	-- Hide any previous prompt directly so its OnCancel doesn't clear the new pending invite
	StaticPopup_Hide("BATTLE_NET_FRIEND_UPGRADE");
	StaticPopup_Show("BATTLE_NET_FRIEND_UPGRADE", targetName);
end);

function BattleNetInviteFrameMixin:OnLoad()
	self.exclusive = true;
	self.hideOnEscape = true;

	UserScaledElementMixin.OnLoad_UserScaledElement(self);

	self:RegisterEvent("CONFIRM_BATTLE_NET_FRIEND_INVITE_SHOW");

	EventRegistry:RegisterCallback("BattleNetInviteFrame.TitleFriendInviteByNameRequested", self.OnTitleFriendInviteByNameRequested, self);
	EventRegistry:RegisterCallback("BattleNetInviteFrame.BattleTagFriendInviteByIDRequested", self.OnBattleTagFriendInviteByIDRequested, self);
	EventRegistry:RegisterCallback("BattleNetInviteFrame.BattleTagFriendInviteToRecentAllyRequested", self.OnBattleTagFriendInviteToRecentAllyRequested, self);

	self.SendButton:SetScript("OnClick", function()
		if self.sendInviteCallback then
			self.sendInviteCallback();
		end

		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
		StaticPopupSpecial_Hide(self);
	end);

	self.CancelButton:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
		StaticPopupSpecial_Hide(self);
	end);
end

function BattleNetInviteFrameMixin:OnEvent(event, ...)
	if event == "CONFIRM_BATTLE_NET_FRIEND_INVITE_SHOW" then
		local name, friendLevel = ...;
		-- BNCheckBattleTagInviteToUnit should have already set the target so SendVerifiedBattleNetFriendInvite takes no arguments
		self:ShowInviteConfirmation(name, friendLevel, C_BattleNet.SendVerifiedBattleNetFriendInvite);
	end
end

function BattleNetInviteFrameMixin:OnHide()
	self:Reset();
end

function BattleNetInviteFrameMixin:Reset()
	self.sendInviteCallback = nil;
end

function BattleNetInviteFrameMixin:OnTitleFriendInviteByNameRequested(targetCharacterName)
	local sendInviteCallback = GenerateClosure(C_BattleNet.SendTitleFriendInviteByName, targetCharacterName);
	self:ShowInviteConfirmation(targetCharacterName, Enum.BattleNetFriendLevel.Title, sendInviteCallback);
end

function BattleNetInviteFrameMixin:OnBattleTagFriendInviteByIDRequested(bnetIDAccount, accountName)
	local sendInviteCallback = GenerateClosure(BNSendFriendInviteByID, bnetIDAccount);
	self:ShowInviteConfirmation(BNet_GetAccountNameForDisplay(accountName, bnetIDAccount), Enum.BattleNetFriendLevel.BattleTag, sendInviteCallback);
end

function BattleNetInviteFrameMixin:OnBattleTagFriendInviteToRecentAllyRequested(recentAllyGUID, recentAllyFullName)
	local sendInviteCallback = GenerateClosure(C_BattleNet.SendBattleTagFriendInviteToRecentAlly, recentAllyGUID);
	self:ShowInviteConfirmation(recentAllyFullName, Enum.BattleNetFriendLevel.BattleTag, sendInviteCallback);
end

function BattleNetInviteFrameMixin:ShowInviteConfirmation(name, friendLevel, sendInviteCallback)
	self.InviteeName:SetText(name);
	self:SetTextForFriendLevel(friendLevel);

	if not self:IsShown() then
		StaticPopupSpecial_Show(self);
	end

	self.sendInviteCallback = sendInviteCallback;
end

function BattleNetInviteFrameMixin:SetTextForFriendLevel(friendLevel)
	local text = "";
	if friendLevel == Enum.BattleNetFriendLevel.BattleTag then
		text = BATTLE_TAG_REQUEST;
	elseif friendLevel == Enum.BattleNetFriendLevel.Title then
		text = TITLE_FRIEND_REQUEST;
	end

	self.InviteText:SetText(text);
end

function AddFriendFrame_Show()
	local name = nil;
	if not C_Glue.IsOnGlueScreen() then
		name = GetUnitName("target", true);
	end

	if ( name and UnitIsHumanPlayer("target") and UnitCanCooperate("player", "target") and C_FriendList.IsLegacyFriendSystemEnabled() and not C_FriendList.GetFriendInfo(name) ) then
		C_FriendList.AddFriend(name);
		PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON);
	else
		local _, battleTag, _, _, _, _, isRIDEnabled = BNGetInfo();
		if ( ( battleTag or isRIDEnabled ) and BNFeaturesEnabledAndConnected() ) then
			AddFriendEntryFrame_Init(true);
			AddFriendFrame.editFocus = AddFriendNameEditBox;
			if InGlue() then
				StaticPopup_Show("ADD_FRIEND");
			else
				StaticPopupSpecial_Show(AddFriendFrame);
				if ( GetCVarBool("addFriendInfoShown") ) then
					AddFriendFrame:ShowEntry();
				else
					AddFriendFrame:ShowInfo();
				end
			end
		else
			if C_FriendList.IsLegacyFriendSystemEnabled() then
				StaticPopup_Show("ADD_FRIEND");
			elseif not InGlue() then
				UIErrorsFrame:AddExternalErrorMessage(BATTLENET_UNAVAILABLE);
			end
		end
	end
end

AddFriendFrameMixin = {};

function AddFriendFrameMixin:OnLoad()
	self.exclusive = true;
	self.hideOnEscape = true;
	self:RegisterForTransitions();
end

function AddFriendFrameMixin:OnShow()
	local infoContainer = self.InfoFrame.InfoContainer;

	local areRealIDFriendsEnabled = C_BattleNet.AreRealIDFriendsEnabled();
	local leftTextContainer = infoContainer.LeftTextContainer;
	leftTextContainer.Title:SetText(areRealIDFriendsEnabled and BATTLETAG_OR_REAL_ID_LABEL or BATTLETAG_LABEL);
	leftTextContainer.Description:SetText(areRealIDFriendsEnabled and BATTLETAG_AND_REAL_ID_DESCRIPTION or BATTLETAG_DESCRIPTION);

	local areTitleFriendsEnabled = C_BattleNet.AreTitleFriendsEnabled();
	infoContainer.RightTextContainer.Description:SetText(areTitleFriendsEnabled and WOW_FRIEND_DESCRIPTION or CHARACTER_FRIEND_INFO);

	if InputUtil.IsGamepadUIEnabled() then
		GamepadMode.FrameControlsManager:FrameShown(self);
	end
end

function AddFriendFrameMixin:OnHide()
	self.editFocus = nil;
	PlaySound(SOUNDKIT.IG_MAINMENU_CLOSE);

	if InputUtil.IsGamepadUIEnabled() then
		GamepadMode.FrameControlsManager:FrameHidden(self);
	end
end

function AddFriendFrameMixin:Resize()
	self:Layout();
end

function AddFriendFrameMixin:ShowInfo()
	AddFriendInfoFrame:Show();
	AddFriendEntryFrame:Hide();
	self:Resize();
	PlaySound(SOUNDKIT.IG_MAINMENU_OPEN);
end

function AddFriendFrameMixin:ShowEntry()
	AddFriendInfoFrame:Hide();
	if ( BNFeaturesEnabledAndConnected() ) then
		self.BNconnected = true;
		AddFriendEntryFrame.OptionsContainer.LeftTextContainer.Title:SetAlpha(1);
		AddFriendEntryFrame.OptionsContainer.LeftTextContainer.Description:SetTextColor(1, 1, 1);
		AddFriendEntryFrame.OptionsContainer.LeftTextContainer.IconHolder.SecondaryIcon:SetVertexColor(1, 1, 1);
		AddFriendEntryFrame.OptionsContainer.LeftTextContainer.IconHolder.FriendIcon:SetVertexColor(1, 1, 1);
		local _, battleTag, _, _, _, _, isRIDEnabled = BNGetInfo();
		if ( battleTag and isRIDEnabled ) then
			AddFriendEntryFrame.OptionsContainer.LeftTextContainer.Title:SetText(BATTLETAG_OR_REAL_ID_LABEL);
			AddFriendEntryFrame.OptionsContainer.LeftTextContainer.Description:SetText(REALID_BATTLETAG_FRIEND_LABEL);
			AddFriendNameEditBoxFill:SetText(ENTER_NAME_OR_BATTLETAG_OR_EMAIL);
		elseif ( isRIDEnabled ) then
			AddFriendEntryFrame.OptionsContainer.LeftTextContainer.Title:SetText(REAL_ID);
			AddFriendEntryFrame.OptionsContainer.LeftTextContainer.Description:SetText(REALID_FRIEND_LABEL);
			AddFriendNameEditBoxFill:SetText(ENTER_NAME_OR_EMAIL);
		elseif ( battleTag ) then
			AddFriendEntryFrame.OptionsContainer.LeftTextContainer.Title:SetText(BATTLETAG_LABEL);
			AddFriendEntryFrame.OptionsContainer.LeftTextContainer.Description:SetText(BATTLETAG_FRIEND_LABEL);
			AddFriendNameEditBoxFill:SetText(ENTER_CHARACTER_NAME_OR_BATTLETAG);
		end
	else
		self.BNconnected = nil;
		AddFriendEntryFrame.OptionsContainer.LeftTextContainer.Title:SetAlpha(0.35);
		AddFriendEntryFrame.OptionsContainer.LeftTextContainer.Description:SetText(BATTLENET_UNAVAILABLE);
		AddFriendEntryFrame.OptionsContainer.LeftTextContainer.Description:SetTextColor(1, 0, 0);
		AddFriendEntryFrame.OptionsContainer.LeftTextContainer.IconHolder.SecondaryIcon:SetVertexColor(.4, .4, .4);
		AddFriendEntryFrame.OptionsContainer.LeftTextContainer.IconHolder.FriendIcon:SetVertexColor(.4, .4, .4);
	end
	if ( self.editFocus ) then
		self.editFocus:SetFocus();
	end
	AddFriendEntryFrame:Show();

	if InputUtil.IsGamepadUIEnabled() then
		AddFriendNameEditBox:SetFocus();
	end

	self:Resize();
	PlaySound(SOUNDKIT.IG_MAINMENU_OPEN);
end

function AddFriendFrameMixin:SetErrorMessageShown(shown)
	self.EntryFrame.EditBoxContainer.ErrorMessage:SetShown(shown);
end

function AddFriendFrameMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetupGamepad, self));
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitGamepad, self));
end

function AddFriendFrameMixin:SetupGamepad()
	self.useCustomNavigation = true;

	local function Back()
		if AddFriendEntryFrameCancelButton:IsVisible() then
			AddFriendEntryFrameCancelButton:Click()
		elseif AddFriendInfoFrame.OkayButton:IsVisible() then
			AddFriendInfoFrame.OkayButton:Click();
		end
	end

	self.binding = GamepadMode.CreateBindingGroup("AddFriendFrameBindings");
	self.binding:AddFunctionBinding(GAMEPAD_FACE_BOTTOM, function() AddFriendEntryFrameAcceptButton:Click() end);
	self.binding:AddFunctionBinding(GAMEPAD_FACE_RIGHT, Back);
	self.binding:AddFunctionBinding(GAMEPAD_MENU_RIGHT, function() AddFriendEntryFrameInfoButton:Click() end);

	AddFriendEntryFrameAcceptButton:SetHeight(25);
	AddFriendEntryFrameCancelButton:SetHeight(25);
	AddFriendInfoFrame.OkayButton:SetHeight(25);

	self.sendRequestIcon = GamepadMode.AddGamepadIconToButton(AddFriendEntryFrameAcceptButton, GAMEPAD_FACE_BOTTOM);
	self.cancelIcon = GamepadMode.AddGamepadIconToButton(AddFriendEntryFrameCancelButton, GAMEPAD_FACE_RIGHT);
	self.okayIcon = GamepadMode.AddGamepadIconToButton(AddFriendInfoFrame.OkayButton, GAMEPAD_FACE_RIGHT);
end

function AddFriendFrameMixin:InitGamepad()
	self.CloseButton:Hide();
	AddFriendEntryFrame.InfoIcon:Show();
end

function AddFriendFrameMixin:FocusGamepad()
	GamepadMode.ActivateBindingGroup(self.binding);
	GamepadMode.SetGamepadIconShown(self.sendRequestIcon, true);
	GamepadMode.SetGamepadIconShown(self.cancelIcon, true);
	GamepadMode.SetGamepadIconShown(self.okayIcon, true);
end

function AddFriendFrameMixin:UnfocusGamepad()
	GamepadMode.DeactivateBindingGroup(self.binding);
	GamepadMode.SetGamepadIconShown(self.sendRequestIcon, false);
	GamepadMode.SetGamepadIconShown(self.cancelIcon, false);
	GamepadMode.SetGamepadIconShown(self.okayIcon, false);
end

function AddFriendNameEditBox_OnTextChanged(self, userInput)
	if ( not AutoCompleteEditBox_OnTextChanged(self, userInput) ) then
		local text = self:GetText();
		if ( text ~= "" ) then
			AddFriendNameEditBoxFill:Hide();
			if ( AddFriendFrame.BNconnected ) then
				AddFriendEntryFrame_Init();
			end
			local isRealIDFriendRequest = C_BattleNet.GetFriendLevelFromInviteText(text) == Enum.BattleNetFriendLevel.RealID;
			local isBlockedRealIDFriendRequest = isRealIDFriendRequest and not C_BattleNet.AreRealIDFriendsEnabled();
			AddFriendEntryFrameAcceptButton:SetEnabled(not isBlockedRealIDFriendRequest);
			AddFriendFrame:SetErrorMessageShown(isBlockedRealIDFriendRequest);
		else
			AddFriendEntryFrame_Init();
			AddFriendNameEditBoxFill:Show();
			AddFriendEntryFrameAcceptButton:Disable();
			AddFriendFrame:SetErrorMessageShown(false);
		end
	end
end

function AddFriendEntryFrame_Init(clearText)
	AddFriendEntryFrameAcceptButton:SetText(SEND_REQUEST);
	AddFriendEntryFrame.OptionsContainer.RightTextContainer.Title:SetAlpha(1);
	AddFriendEntryFrame.OptionsContainer.RightTextContainer.Description:SetAlpha(1);
	AddFriendEntryFrame.OptionsContainer.RightTextContainer.IconHolder.SecondaryIcon:SetVertexColor(1, 1, 1);
	AddFriendEntryFrame.OptionsContainer.RightTextContainer.IconHolder.FriendIcon:SetVertexColor(1, 1, 1);
	if ( AddFriendFrame.BNconnected ) then
		AddFriendEntryFrame.OptionsContainer.OrLabel:SetVertexColor(1, 1, 1);
	else
		AddFriendEntryFrame.OptionsContainer.OrLabel:SetVertexColor(0.3, 0.3, 0.3);
	end
	if ( clearText ) then
		AddFriendNameEditBox:SetText("");
	end
end

function AddFriendFrame_Accept()
	local name = AddFriendNameEditBox:GetText();
	if ( AddFriendFrame_IsValidBattlenetName(name) and AddFriendFrame.BNconnected ) then
		BNSendFriendInvite(name, "");
	elseif C_BattleNet.AreTitleFriendsEnabled() then
		C_BattleNet.SendTitleFriendInviteByName(name);
	elseif C_FriendList.IsLegacyFriendSystemEnabled() then
		C_FriendList.AddFriend(name);
	else
		UIErrorsFrame:AddExternalErrorMessage(ERR_SYSTEM_DISABLED);
	end
	StaticPopupSpecial_Hide(AddFriendFrame);
end

function AddFriendFrame_IsValidBattlenetName(text)
	local _, battleTag, _, _, _, _, isRIDEnabled = BNGetInfo();
	if ( isRIDEnabled and string.find(text, "@") ) then
		return true;
	end
	if ( battleTag and string.find(text, "#") ) then
		return true;
	end
	return false;
end

function GlueAddFriendAccept(name)
	if ( IsValidBattlenetName(name) ) then
		BNSendFriendInvite(name, "");
	elseif C_BattleNet.AreTitleFriendsEnabled() then
		C_BattleNet.SendTitleFriendInviteByName(name);
	elseif C_FriendList.IsLegacyFriendSystemEnabled() then
		C_FriendList.AddFriend(name);
	end
end

function IsValidBattlenetName(text)
	local _, battleTag, _, _, _, _, isRIDEnabled = BNGetInfo();
	if ( isRIDEnabled and string.find(text, "@") ) then
		return true;
	end
	if ( battleTag and string.find(text, "#") ) then
		return true;
	end
	return false;
end

AddFriendIconHolderMixin = {};

function AddFriendIconHolderMixin:OnLoad()
	if self.secondaryIconAtlas then
		self.SecondaryIcon:SetAtlas(self.secondaryIconAtlas, TextureKitConstants.UseAtlasSize);
	end
end

AddFriendEntryFrameInfoButtonMixin = {};

function AddFriendEntryFrameInfoButtonMixin:OnLoad()
	UserScaledElementMixin.OnLoad_UserScaledElement(self);

	-- Unlike other buttons that use this button template, this one scales with font size
	-- Let's reanchor the assets so they scale properly
	self:InitResizableTextures();
end

function AddFriendEntryFrameInfoButtonMixin:InitResizableTextures()
	self.texture:ClearAllPoints();
	self.texture:SetPoint("TOPLEFT", self);
	self.texture:SetPoint("BOTTOMRIGHT", self);

	self.HighlightTexture:ClearAllPoints();
	self.HighlightTexture:SetPoint("TOPLEFT", self);
	self.HighlightTexture:SetPoint("BOTTOMRIGHT", self);
end

function AddFriendEntryFrameInfoButtonMixin:OnClick()
	if AddFriendNameEditBox:HasFocus() then
		AddFriendFrame.editFocus = AddFriendNameEditBox;
	else
		AddFriendFrame.editFocus = nil;
	end
	AddFriendFrame:ShowInfo();
end

AddFriendCloseButtonMixin = {};

function AddFriendCloseButtonMixin:OnClick()
	StaticPopupSpecial_Hide(AddFriendFrame);
end
