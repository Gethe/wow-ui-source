CharacterSelectListGroupMixin = {};

function CharacterSelectListGroupMixin:OnLoad()
	self.characterButtonPool = CreateFramePool("BUTTON", self.Contents, "CharacterSelectListCharacterTemplate");
	self.emptyCharacterButtonPool = CreateFramePool("FRAME", self.Contents, "CharacterSelectListEmptyCharacterTemplate");
	self.groupButtons = {};
end

function CharacterSelectListGroupMixin:Init(elementData)
	self.Header:Init(elementData);
	self:OnExpandedChanged();

	self.characterButtonPool:ReleaseAll();
	self.emptyCharacterButtonPool:ReleaseAll();
	self.groupButtons = {};

	for _, data in ipairs(elementData.characterData) do
		if data.isEmpty then
			local emptyCharacterButton = self.emptyCharacterButtonPool:Acquire();

			emptyCharacterButton:ClearAllPoints();
			emptyCharacterButton.characterID = data.characterID;
			emptyCharacterButton:Show();

			table.insert(self.groupButtons, emptyCharacterButton);
		else
			local characterButton = self.characterButtonPool:Acquire();
			local inGroup = true;

			characterButton:ClearAllPoints();
			characterButton:SetData(data, inGroup);
			characterButton:Show();

			table.insert(self.groupButtons, characterButton);
		end
	end

	local spacing = -7;
	local initialAnchor = CreateAnchor("TOPLEFT", self.Contents, "TOPLEFT", 0, -9);
	local layout = AnchorUtil.CreateGridLayout(GridLayoutMixin.Direction.TopToBottom, #self.groupButtons, 0, 0, 0, spacing);
	AnchorUtil.ChainLayout(self.groupButtons, initialAnchor, layout);
end

function CharacterSelectListGroupMixin:OnExpandedChanged()
	local elementData = self:GetElementData();

	SetWarbandGroupCollapsedState(elementData.groupID, elementData.collapsed);

	self.Header:OnButtonStateChanged();
	self.Backdrop:SetShown(not elementData.collapsed);
	self.Contents:SetShown(not elementData.collapsed);

	self:SetHeight(elementData.collapsed and elementData.heightCollapsed or elementData.heightExpanded);
end

function CharacterSelectListGroupMixin:AnimatePulse()
    self:CleanupAnimations();
    self.PulseAnim:Restart();
end

function CharacterSelectListGroupMixin:CleanupAnimations()
    self.PulseAnim:Stop();
    self.PulseAnim:OnFinished();
end


CharacterSelectListGroupPulseAnimMixin = {};

function CharacterSelectListGroupPulseAnimMixin:OnPlay()
    self:GetParent().PulseGlow:Show();
end

function CharacterSelectListGroupPulseAnimMixin:OnFinished()
    self:GetParent().PulseGlow:Hide();
end


CharacterSelectListGroupHeaderMixin = CreateFromMixins(ButtonStateBehaviorMixin);

function CharacterSelectListGroupHeaderMixin:OnLoad()
	local x, y = 1, -1;
	self:SetDisplacedRegions(x, y, self.Icon, self.Text);
	self:RegisterForClicks("LeftButtonUp", "RightButtonUp");
end

function CharacterSelectListGroupHeaderMixin:OnShow()
	ButtonStateBehaviorMixin.OnShow(self);

	local config = CharacterSelectUtil.GetConfig();
	self:SetEnabled(config[CharacterSelectUtil.ConfigParam.CharacterListGroupCollapse]);
end

function CharacterSelectListGroupHeaderMixin:OnEnter()
	ButtonStateBehaviorMixin.OnEnter(self);

	self.Highlight:Show();
end

function CharacterSelectListGroupHeaderMixin:OnLeave()
	ButtonStateBehaviorMixin.OnLeave(self);

	self.Highlight:Hide();
end

function CharacterSelectListGroupHeaderMixin:OnClick(button)
	if button == "LeftButton" then
		local parentGroup = self:GetParent();
		local parentGroupElementData = parentGroup:GetElementData();
		parentGroupElementData.collapsed = not parentGroupElementData.collapsed;

		parentGroup:OnExpandedChanged();
	elseif button =="RightButton" then
		-- Mirror how we enable/disable AddGroupButton
		local servicesEnabled = not CharSelectServicesFlowFrame:ShouldDisableButtons();
		local undeleting = CharacterSelect.undeleting;
		local redemptionInProgress = AccountReactivationInProgressDialog:IsShown() or GoldReactivateConfirmationDialog:IsShown() or TokenReactivateConfirmationDialog:IsShown();
		local canEditGroup = servicesEnabled and not undeleting and not redemptionInProgress;

		if not canEditGroup then
			return;
		end

		MenuUtil.CreateContextMenu(self, function(owner, rootDescription)
			rootDescription:SetTag("MENU_CHARACTER_GROUP_OPTIONS");

			local isOnlyGoup = CharacterSelectListUtil.GetTotalGroupCount() == 1;
			local editGroupText = isOnlyGoup and CHARACTER_GROUP_OPTION_RENAME or CHARACTER_GROUP_OPTION_RENAME_DELETE;
			rootDescription:CreateButton(editGroupText, function()
				CharacterListEditGroupFrame:ShowEditGroupFrame(self.groupID, self.groupName, isOnlyGoup);
			end);
		end);
	end
end

function CharacterSelectListGroupHeaderMixin:OnButtonStateChanged()
	local parentGroupElementData = self:GetParent():GetElementData();
	local atlas;
	local textColor;

	if not self:IsEnabled() then
		if parentGroupElementData.collapsed then
			atlas = "glues-characterSelect-icon-plus-disabled";
		else
			atlas = "glues-characterSelect-icon-minus-disabled";
		end
		textColor = DISABLED_FONT_COLOR;
	elseif self:IsDown() then
		if parentGroupElementData.collapsed then
			atlas = "glues-characterSelect-icon-plus-pressed";
		else
			atlas = "glues-characterSelect-icon-minus-pressed";
		end
		textColor = HIGHLIGHT_FONT_COLOR;
	elseif self:IsOver() then
		if parentGroupElementData.collapsed then
			atlas = "glues-characterselect-icon-plus-hover";
		else
			atlas = "glues-characterselect-icon-minus-hover";
		end
		textColor = HIGHLIGHT_FONT_COLOR;
	else
		if parentGroupElementData.collapsed then
			atlas = "glues-characterSelect-icon-plus";
		else
			atlas = "glues-characterSelect-icon-minus";
		end
		textColor = HIGHLIGHT_FONT_COLOR;
	end

	self.Text:SetTextColor(textColor:GetRGBA());
	self.Icon:SetAtlas(atlas, TextureKitConstants.UseAtlasSize);
end

function CharacterSelectListGroupHeaderMixin:Init(elementData)
	self.groupID = elementData.groupID;
	self.groupName = elementData.name;
	self.Text:SetText(self.groupName);
end

function CharacterSelectListGroupHeaderMixin:NarrationGetName()
	return self.groupName;
end

function CharacterSelectListGroupHeaderMixin:NarrationGetContext()
	local parentGroupElementData = self:GetParent():GetElementData();
	if parentGroupElementData.collapsed then
		return NARRATION_GROUP_COLLAPSED;
	else
		return NARRATION_GROUP_EXPANDED;
	end
end


CharacterSelectListCharacterMixin = {};

function CharacterSelectListCharacterMixin:OnLoad()
	self:RegisterForDrag("LeftButton");

	self.Arrow.IntroAnim:SetScript("OnFinished", function()
		self.Arrow.IdleAnim:PlaySynced();
	end);

	self:RegisterForTransitions();
end

-- We echo the various input down to our child frame, to prevent it from eating the input and stopping drag behavior.
-- Note this method is overwridden by CharacterServicesCharacterSelectorMixin at times.
function CharacterSelectListCharacterMixin:OnEnter()
	self.InnerContent:OnEnter(self:IsSelected());
	self:SetTooltipAndShow();
	CharSelectAccountUpgradePanel.UpgradeButton.PointerFrame:Show();
	CharSelectAccountUpgradePanel.UpgradeButton.Glow:Show();
end

function CharacterSelectListCharacterMixin:OnSmartNavSelect()
	-- Character services flows pick the character on click, so focusing one must not select it.
	if CharacterServicesCharacterSelector:IsActive() then
		return;
	end

	CharacterSelectUtil.SelectAtIndex(self:GetCharacterIndex());
end

-- Note this method is overwridden by CharacterServicesCharacterSelectorMixin at times.
function CharacterSelectListCharacterMixin:OnLeave()
	self.InnerContent:OnLeave(self:IsSelected());
	CharSelectAccountUpgradePanel.UpgradeButton.PointerFrame:Hide();
	CharSelectAccountUpgradePanel.UpgradeButton.Glow:Hide();
	GlueTooltip:Hide();
end

-- Note this method is overwridden by CharacterServicesCharacterSelectorMixin at times.
function CharacterSelectListCharacterMixin:OnClick()
	if self:CanSelect() and not self:IsSelected() then
		CharacterSelectUtil.SelectAtIndex(self:GetCharacterIndex());
	end
end

function CharacterSelectListCharacterMixin:OnDoubleClick()
	if self:CanSelect() then
		if not self:IsSelected() then
			CharacterSelectUtil.SelectAtIndex(self:GetCharacterIndex());
		end

		if CharacterSelect_AllowedToEnterWorld() then
			CharacterSelect_EnterWorld();
		end
	end
end

function CharacterSelectListCharacterMixin:NarrationGetName()
	return NarrationUtil.MakeNarrationString(
		self.InnerContent.Text.Name:GetText(),
		self.InnerContent.Text.Info:GetText(),
		self.InnerContent.Text.Status:GetText()
	);
end

function CharacterSelectListCharacterMixin:NarrationGetDescription()
	return self:IsSelected() and NARRATION_STATUS_SELECTED or nil;
end

function CharacterSelectListCharacterMixin:NarrationGetIndexInfo()
	local index = self:GetCharacterIndex();
	local last = true;
	local lastCharacterIndex = CharacterSelectListUtil.GetFirstOrLastCharacterIndex(last);
	local lastIndex = math.max(CharacterSelectListUtil.GetTotalGroupSlotCount() + 1, lastCharacterIndex);
	return NarrationUtil.MakeIndexInfo(index, lastIndex);
end

function CharacterSelectListCharacterMixin:NarrationNavigationShouldSkipTooltips()
	return true;
end

function CharacterSelectListCharacterMixin:SetData(elementData, inGroup)
	self.characterID = elementData.characterID;
	self.characterInfo = CharacterSelectUtil.GetCharacterInfoTable(self.characterID);

	-- This is a hack, something about the PCT tokenization changes are causing character selection to update before any characters are in the list.
	-- Adding this as a workaround and a point at which to help diagnose the failure.
	self.guid = nil;
	if not self.characterInfo then
		return;
	end
	self.guid = self.characterInfo.guid;

	self.isVeteranLocked = false;
	self.isLockedByExpansion = self.characterInfo.isLockedByExpansion;
	self.isAccountLocked = CharacterSelectUtil.IsAccountLocked();

	if inGroup then
		self.InnerContent.Backdrop:SetAtlas("glues-characterSelect-card-camp", TextureKitConstants.UseAtlasSize);
		self.InnerContent.Highlight:SetAtlas("glues-characterselect-card-camp-hover", TextureKitConstants.UseAtlasSize);
	end

	self.InnerContent:SetData(self.characterInfo);

	self:UpdateVASState();

	self:UpdateTimerunningConversionState();

	local filteringByBoostable = CharacterUpgradeCharacterSelectBlock_IsFilteringByBoostable();
	local arrowShown = self:CanSelect() and filteringByBoostable and CharacterUpgradeCharacterSelectBlock_IsCharacterBoostable(self.characterID);
	self:SetArrowButtonShown(arrowShown);

	self:UpdateSelectedState();

	-- Makes sure any overrides from VAS updates via CharacterServicesCharacterSelectorMixin are properly reset.
	self:SetScript("OnClick", CharacterSelectListCharacterMixin.OnClick);
	self:SetScript("OnDoubleClick", CharacterSelectListCharacterMixin.OnDoubleClick);
	self:SetScript("OnEnter", CharacterSelectListCharacterMixin.OnEnter);
	self:SetScript("OnLeave", CharacterSelectListCharacterMixin.OnLeave);
end

function CharacterSelectListCharacterMixin:GetCharacterID()
	return self.characterID;
end

function CharacterSelectListCharacterMixin:GetCharacterInfo()
	return self.characterInfo;
end

local function ShouldHideCharacterListTokens()
	return CharacterServicesFlow_IsShowing() or CharacterSelectUI.CollectionsFrame:IsShown();
end

function CharacterSelectListCharacterMixin:UpdateVASState()
	local paidServiceButton = self.PaidServiceButton;
	local restoreCharacterServiceFrame = self.RestoreCharacterServiceFrame;
	local notificationButton = self.InnerContent.NotificationButton;

	local tooltip1 = nil;
	local tooltip2 = nil;
	notificationButton:SetHasInProgress(false, tooltip1, tooltip2);
	restoreCharacterServiceFrame:Hide();

	if ShouldHideCharacterListTokens() then
		paidServiceButton:Hide();
		return;
	end

	local guid = self.guid;
	local characterInfo = self:GetCharacterInfo();
	local vasServiceState, vasServiceErrors, vasProductInfo = CharacterSelectListUtil.GetVASInfoForGUID(guid);
	local serviceType, disableService;
	if vasServiceState == Enum.VasPurchaseProgress.PaymentPending then
		tooltip1 = CHARACTER_UPGRADE_PROCESSING;
		tooltip2 = CHARACTER_STATE_ORDER_PROCESSING;
		notificationButton:SetHasInProgress(true, tooltip1, tooltip2);
	elseif vasServiceState == Enum.VasPurchaseProgress.ApplyingLicense and #vasServiceErrors > 0 then
		local tooltip, desc;
		local info = StoreFrame_GetVASErrorMessage(guid, vasServiceErrors);
		if info then
			if info.other then
				tooltip = VAS_ERROR_ERROR_HAS_OCCURRED;
			else
				tooltip = VAS_ERROR_ADDRESS_THESE_ISSUES;
			end
			desc = info.desc;
		else
			tooltip = VAS_ERROR_ERROR_HAS_OCCURRED;
			desc = BLIZZARD_STORE_VAS_ERROR_OTHER;
		end

		tooltip1 = "|cffffd200" .. tooltip .. "|r";
		tooltip2 = "|cffff2020" .. desc .. "|r";
		notificationButton:SetHasInProgress(true, tooltip1, tooltip2);
	elseif characterInfo and characterInfo.boostInProgress then
		tooltip1 = CHARACTER_UPGRADE_PROCESSING;
		tooltip2 = CHARACTER_SERVICES_PLEASE_WAIT;
		notificationButton:SetHasInProgress(true, tooltip1, tooltip2);
	elseif vasServiceState == Enum.VasPurchaseProgress.WaitingOnQueue then
		tooltip2 = CHARACTER_SERVICES_PLEASE_WAIT;
		if vasProductInfo then
			tooltip2 = VAS_SERVICE_PROCESSING:format(vasProductInfo.sharedData.name);
			local queueTime = CharacterSelectUtil.GetVASQueueTime(guid);
			if queueTime and queueTime > 0 then
				tooltip2 = tooltip2 .. "|n" .. VAS_PROCESSING_ESTIMATED_TIME:format(SecondsToTime(queueTime * 60, true, false, 2, true));
			end
		end

		tooltip1 = CHARACTER_UPGRADE_PROCESSING;
		notificationButton:SetHasInProgress(true, tooltip1, tooltip2);
	elseif vasServiceState == Enum.VasPurchaseProgress.ProcessingFactionChange then
		tooltip1 = CHARACTER_UPGRADE_PROCESSING;
		tooltip2 = CHARACTER_SERVICES_PLEASE_WAIT;
		notificationButton:SetHasInProgress(true, tooltip1, tooltip2);
	elseif guid and IsCharacterVASLocked(guid) then
		tooltip1 = CHARACTER_UPGRADE_PROCESSING;
		tooltip2 = CHARACTER_SERVICES_PLEASE_WAIT;
		notificationButton:SetHasInProgress(true, tooltip1, tooltip2);
	elseif CharacterSelect.undeleting then
		if self:IsSelected() then
			restoreCharacterServiceFrame:Show();
		end
	elseif characterInfo and characterInfo.hasFactionChange then
		serviceType = PAID_FACTION_CHANGE;
		paidServiceButton.NormalTexture:SetAtlas("glues-characterselect-icon-factionchange", TextureKitConstants.UseAtlasSize);
		paidServiceButton.HighlightTexture:SetAtlas("glues-characterselect-icon-factionchange-hover", TextureKitConstants.UseAtlasSize);
		paidServiceButton.tooltip = PAID_FACTION_CHANGE_TOOLTIP;
		paidServiceButton.disabledTooltip = PAID_FACTION_CHANGE_DISABLED_TOOLTIP;
	elseif characterInfo and characterInfo.hasRaceChange then
		serviceType = PAID_RACE_CHANGE;
		paidServiceButton.NormalTexture:SetAtlas("glues-characterSelect-icon-raceChange", TextureKitConstants.UseAtlasSize);
		paidServiceButton.HighlightTexture:SetAtlas("glues-characterSelect-icon-raceChange-hover", TextureKitConstants.UseAtlasSize);
		paidServiceButton.tooltip = PAID_RACE_CHANGE_TOOLTIP;
		paidServiceButton.disabledTooltip = PAID_RACE_CHANGE_DISABLED_TOOLTIP;
	elseif characterInfo and characterInfo.hasCustomize then
		serviceType = PAID_CHARACTER_CUSTOMIZATION;
		paidServiceButton.NormalTexture:SetAtlas("glues-characterSelect-icon-appearanceChange", TextureKitConstants.UseAtlasSize);
		paidServiceButton.HighlightTexture:SetAtlas("glues-characterSelect-icon-appearanceChange-hover", TextureKitConstants.UseAtlasSize);
		paidServiceButton.tooltip = PAID_CHARACTER_CUSTOMIZE_TOOLTIP;
		paidServiceButton.disabledTooltip = PAID_CHARACTER_CUSTOMIZE_DISABLED_TOOLTIP;
		disableService = characterInfo.customizeDisabled;
	end

	if serviceType then
		paidServiceButton:Show();
		paidServiceButton.serviceType = serviceType;
		if disableService then
			paidServiceButton:Disable();
			paidServiceButton.NormalTexture:SetDesaturated(true);
		elseif not paidServiceButton:IsEnabled() then
			paidServiceButton.NormalTexture:SetDesaturated(false);
			paidServiceButton:Enable();
		end
	else
		paidServiceButton:Hide();
	end
end

function CharacterSelectListCharacterMixin:UpdateTimerunningConversionState()
	if not GameRulesUtil.IsTimerunningSeasonActive() then
		return;
	end

	if not self.EarlyTimerunningConversionButton then
		self.EarlyTimerunningConversionButton = CreateFrame("BUTTON", nil, self, "TimerunningConversionButtonTemplate");
		self.EarlyTimerunningConversionButton:SetPoint("RIGHT", self, "LEFT", -5, 0);
	end

	local earlyTimerunningConversionButton = self.EarlyTimerunningConversionButton;

	if not self:IsSelected() or ShouldHideCharacterListTokens() or CharacterSelect.undeleting then
		earlyTimerunningConversionButton:Hide();
		return;
	end

	local guid = self:GetCharacterGUID();
	if guid then
		local charTimerunningConversionAllowed = IsCharacterTimerunningConversionAllowed(guid);
		-- We currently don't have access to foreign realm characters creation time stamp,
		-- so we only show the conversion button if the character is on the same realm
		if charTimerunningConversionAllowed then
			earlyTimerunningConversionButton:SetPoint("RIGHT", self.PaidServiceButton:IsShown() and self.PaidServiceButton or self ,"LEFT" ,-5, 0);
			earlyTimerunningConversionButton:Show();
		else
			earlyTimerunningConversionButton:Hide();
		end

		local onSameRealm = CharacterSelectUtil.IsSameRealmAsCurrent(self.characterInfo.realmAddress);
		earlyTimerunningConversionButton:SetEnabled(onSameRealm);
		earlyTimerunningConversionButton:DesaturateHierarchy(onSameRealm and 0.0 or 1.0);
	end
end

function CharacterSelectListCharacterMixin:SetArrowButtonShown(shown)
	if shown and not self.Arrow:IsShown() then
		self.Arrow:Show();
		self.Arrow.IntroAnim:Restart();
	elseif not shown and self.Arrow:IsShown() then
		self.Arrow.IntroAnim:Stop();
		self.Arrow.IdleAnim:Stop();
		self.Arrow:Hide();
	end
end

function CharacterSelectListCharacterMixin:UpdateSelectedState()
	self:SetSelectedState(self:IsSelected());
end

function CharacterSelectListCharacterMixin:SetTooltipAndShow()
	GlueTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT", -12, 95);
	if self:GetCharacterIsVeteranLocked() and CharSelectAccountUpgradePanel.UpgradeButton:IsEnabled() then
		GlueTooltip:SetText(CHARSELECT_CHAR_LIMITED_TOOLTIP, nil, nil, nil, nil, true);
		GlueTooltip:Show();
	elseif CharacterSelectUtil.SetTooltipForCharacterInfo(self.characterInfo, self:GetCharacterID()) then
		GlueTooltip:Show();
	else
		GlueTooltip:Hide();
	end
end

function CharacterSelectListCharacterMixin:IsSelected()
	local index = self:GetCharacterIndex();
	return index == CharacterSelect.selectedIndex;
end

function CharacterSelectListCharacterMixin:SetSelectedState(isSelected)
	self.InnerContent.Selected:SetShown(isSelected);

	if not self.characterInfo then
		return;
	end

	local isIconAssigned = self.characterInfo.faction ~= "Neutral";
	local config = CharacterSelectUtil.GetConfig();
	local showFaction = config[CharacterSelectUtil.ConfigParam.CharacterListFaction];
	if isIconAssigned and showFaction then
		self.InnerContent.FactionEmblemSelected:SetShown(isSelected);
		self.InnerContent.FactionEmblem:SetShown(not isSelected);
	end

	-- Gamepad overrides
	if InputUtil.IsGamepadUIEnabled() then
		local showFactionSelected = not (CharacterSelect.isMovingCharacter or CharacterSelect.undeleting or CharacterSelect.pendingUndeleteGuid);
		self.InnerContent.FactionEmblemSelected:SetShown(isSelected and showFactionSelected);
	end
end

function CharacterSelectListCharacterMixin:CanSelect()
	return self.InnerContent.isEnabled;
end

function CharacterSelectListCharacterMixin:MoveCharacter(offset)
	local index = self:GetCharacterIndex();
	CharacterSelectListUtil.ChangeCharacterOrder(index, index + offset);
end

function CharacterSelectListCharacterMixin:SetDropState(isShown)
	self.Drop:SetShown(isShown);
end

function CharacterSelectListCharacterMixin:GetCharacterIndex()
	return CharacterSelectListUtil.GetIndexFromCharID(self.characterID);
end

function CharacterSelectListCharacterMixin:GetCharacterGUID()
	return self.guid;
end

function CharacterSelectListCharacterMixin:GetCharacterIsVeteranLocked()
	return self.isVeteranLocked;
end

-- Called when character models or other UI are being hovered, to mirror that state on this UI.
function CharacterSelectListCharacterMixin:UpdateHighlightUI(isHighlight)
	self.InnerContent:UpdateHighlightUI(isHighlight, self:IsSelected());
end

function CharacterSelectListCharacterMixin:AnimateGlow()
    self:CleanupAnimations();
    self.GlowAnim:Restart();
end

function CharacterSelectListCharacterMixin:AnimateGlowMove()
    self:CleanupAnimations();
    self.GlowMoveAnim:Restart();
end

function CharacterSelectListCharacterMixin:AnimatePulse()
	self:CleanupAnimations();
    self.PulseAnim:Restart();
end

function CharacterSelectListCharacterMixin:CleanupAnimations()
    self.GlowAnim:Stop();
	self.GlowMoveAnim:Stop();
	self.PulseAnim:Stop();
    self.GlowAnim:OnFinished();
	self.GlowMoveAnim:OnFinished();
	self.PulseAnim:OnFinished();
end

function CharacterSelectListCharacterMixin:InitializeGamepad()
	self.InnerContent.DownButton.NormalTexture:Hide();
	self.InnerContent.UpButton.NormalTexture:Hide();
	self.RestoreCharacterServiceFrame.Pointer:Hide();
	self.RestoreCharacterServiceFrame.Button:SetSize(45, 45);
	self.RestoreCharacterServiceFrame:ClearAllPoints();
	self.RestoreCharacterServiceFrame:SetPoint("RIGHT", self, "RIGHT", 0, -15);
end

function CharacterSelectListCharacterMixin:UninitializeGamepad()
	self.InnerContent.DownButton.NormalTexture:Show();
	self.InnerContent.UpButton.NormalTexture:Show();
	self.RestoreCharacterServiceFrame.Pointer:Show();
	self.RestoreCharacterServiceFrame.Button:SetSize(58, 58);
	self.RestoreCharacterServiceFrame:ClearAllPoints();
	self.RestoreCharacterServiceFrame:SetPoint("RIGHT", self,"LEFT", 12, 0);
end

function CharacterSelectListCharacterMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitializeGamepad, self));
	InputUtil.RegisterGamepadUninit(self, GenerateClosure(self.UninitializeGamepad, self));
end

CharacterSelectListCharacterGlowMoveAnimMixin = {};

function CharacterSelectListCharacterGlowMoveAnimMixin:OnPlay()
    self:GetParent().InnerContent.Glow:Show();
end

function CharacterSelectListCharacterGlowMoveAnimMixin:OnFinished()
    self:GetParent().InnerContent.Glow:Hide();
end


CharacterSelectListCharacterGlowAnimMixin = {};

function CharacterSelectListCharacterGlowAnimMixin:OnPlay()
    self:GetParent().InnerContent.Glow:Show();
end

function CharacterSelectListCharacterGlowAnimMixin:OnFinished()
    self:GetParent().InnerContent.Glow:Hide();
end


CharacterSelectListCharacterPulseAnimMixin = {};

function CharacterSelectListCharacterPulseAnimMixin:OnPlay()
	local innerContent = self:GetParent().InnerContent;
	innerContent.PulseGlow:Show();
    innerContent.PulseGlowIcon:Show();
    innerContent.PulseSpread1:Show();
    innerContent.PulseSpread2:Show();
    innerContent.BackdropEmpty:Show();
end

function CharacterSelectListCharacterPulseAnimMixin:OnFinished()
	local innerContent = self:GetParent().InnerContent;
	innerContent.PulseGlow:Hide();
    innerContent.PulseGlowIcon:Hide();
    innerContent.PulseSpread1:Hide();
    innerContent.PulseSpread2:Hide();
    innerContent.BackdropEmpty:Hide();
end


CharacterSelectListCharacterInnerContentMixin = {};

function CharacterSelectListCharacterInnerContentMixin:OnShow()
	self.Text.Name:ClearAllPoints();

	local config = CharacterSelectUtil.GetConfig();
	if config[CharacterSelectUtil.ConfigParam.CharacterListDetails] then
		self.Text.Info:Show();
		self.Text.Status:Show();
		self.Text.Name:SetPoint("TOPLEFT", 14, -14);
	else
		self.Text.Info:Hide();
		self.Text.Status:Hide();
		self.Text.Name:SetPoint("LEFT", self, "LEFT", 14, 0);
	end
end

function CharacterSelectListCharacterInnerContentMixin:OnEnter(isSelected)
	local isHighlight = true;
	self:UpdateHighlightUI(isHighlight, isSelected);

	if isSelected then
		self.FactionEmblemSelected:Hide();
		self:ShowMoveButtons();
	end

	-- Update character model as needed.
	if self.characterInfo then
		MapSceneCharacterHighlightStart(self.characterInfo.guid);
	end
end

function CharacterSelectListCharacterInnerContentMixin:OnLeave(isSelected)
	-- Not calling UpdateHighlightUI as this specific case is more complex, needing to take move button states into account.
	local isMouseOverMoveButton = self.UpButton:IsMouseOver() or self.DownButton:IsMouseOver();
	if isSelected then
		if not isMouseOverMoveButton then
			self.SelectedHighlight:Hide();

			local config = CharacterSelectUtil.GetConfig();
			if config[CharacterSelectUtil.ConfigParam.CharacterListFaction] then
				self.FactionEmblemSelected:Show();
			end
		end
	else
		self.Highlight:Hide();
		self.FactionEmblemHighlight:Hide();
	end

	if not isMouseOverMoveButton then
		self.UpButton:Hide();
		self.DownButton:Hide();

		-- Update character model as needed.
		if self.characterInfo then
			MapSceneCharacterHighlightEnd(self.characterInfo.guid);
		end
	end

	-- Gamepad overrides
	if InputUtil.IsGamepadUIEnabled() and self.FactionEmblemSelected:IsShown() then
		local showFactionSelected = not (CharacterSelect.undeleting or CharacterSelect.pendingUndeleteGuid);
		self.FactionEmblemSelected:SetShown(showFactionSelected);
	end
end

function CharacterSelectListCharacterInnerContentMixin:SetData(characterInfo)
	self.characterInfo = characterInfo;

	self.uncoloredClassName = nil;
	self.coloredClassName = nil;

	self.UpButton:Hide();
	self.DownButton:Hide();

	self.Highlight:Hide();
	self.SelectedHighlight:Hide();
	self.FactionEmblemHighlight:Hide();

	if not self.characterInfo then
		return;
	end

	local guid = nil;
	local characterSelectButton = nil;
	local tooltip1 = nil;
	local tooltip2 = nil;
	local tooltipTextColor = NORMAL_FONT_COLOR;
	self.NotificationButton:SetHasLock(false, guid, characterSelectButton, tooltip1, tooltip2, tooltipTextColor);

	self:UpdateLastLogin(self.characterInfo.lastLoginBuild);
	self:UpdateCharacterDisplayInfo();
	self:UpdateFactionEmblem();

	-- If we are in the middle of a VAS flow, ensure enabled state is correct (handles cases like window size changing during flow).
	-- Gear Update flow doesn't affect enabled state.
	local enabledState = true;
	if CharSelectServicesFlowFrame:IsShown() and CharacterServicesMaster.flow then
		local servicesSelectedCharacterID = CharacterServicesMaster.flow:GetCurrentResults().characterID;
		if servicesSelectedCharacterID then
			enabledState = self:GetParent():GetCharacterID() == servicesSelectedCharacterID;
		end
	end

	self:SetEnabledState(enabledState);
end

function CharacterSelectListCharacterInnerContentMixin:UpdateLastLogin(lastLoginBuild)
	local showlastLoginBuild = IsGMClient() and not HideGMOnly();

	local lastVersionText = self.Text.LastVersion;
	lastVersionText:SetShown(showlastLoginBuild);

	-- If we're not showing the build, don't bother doing nice formatting.
	if showlastLoginBuild then
		local currentVersion = select(4, GetBuildInfo());

		-- Set the Color based on the build being old / new
		if lastLoginBuild < currentVersion then
			lastVersionText:SetTextColor(YELLOW_FONT_COLOR:GetRGBA()) -- Earlier Build
		elseif lastLoginBuild > currentVersion then
			lastVersionText:SetTextColor(RED_FONT_COLOR:GetRGBA()) -- Later Build
		else
			lastVersionText:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGBA()) -- Current Build
		end

		local function GenerateBuildString(buildNumber)
			if buildNumber == 0 then
				return "No Login";
			end

			-- Generate Build String from the Integer.
			local versionParse = { tostring(buildNumber):match("(%d+)(%d%d)(%d%d)$") };

			if #versionParse > 0 then
				for k, v in ipairs(versionParse) do
					versionParse[k] = tonumber(v);
				end

				return table.concat(versionParse, ".");
			else
				return "OLD";
			end
		end

		lastVersionText:SetText(GenerateBuildString(lastLoginBuild));
	end
end

function CharacterSelectListCharacterInnerContentMixin:UpdateCharacterDisplayInfo()
	local mailSenders = nil;
	self.NotificationButton:SetHasMail(false, mailSenders);

	if not self.characterInfo then
		return;
	end

	local characterInfo = self.characterInfo;

	local name = characterInfo.fullName;
	local class = characterInfo.className;
	local level = characterInfo.experienceLevel;
	local guid = characterInfo.guid;
	local zone = characterInfo.areaName or "";
	local areCharServicesShown = CharSelectServicesFlowFrame:IsShown();

	local nameText = self.Text.Name;
	local infoText = self.Text.Info;
	local statusText = self.Text.Status;

	local surnamesEnabled = C_CharacterCreation.AreRegionalUniqueNamesEnabled();

	if not areCharServicesShown then
		nameText:SetTextColor(1, .82, 0, 1);
	end

	local timerunningSeasonID = guid and GetCharacterTimerunningSeasonID(guid);
	local formattedName = CharacterSelectUtil.FormatCharacterName(name, timerunningSeasonID);
    if ( CharacterSelect.undeleting ) then
        nameText:SetFormattedText(CHARACTER_SELECT_NAME_DELETED, formattedName);
	elseif ( characterInfo.isLocked and not surnamesEnabled ) then
        nameText:SetText(formattedName..CHARSELECT_CHAR_INACTIVE_CHAR);
	else
        nameText:SetText(formattedName);
    end

	local vasServiceState, vasServiceErrors, vasProductInfo = CharacterSelectListUtil.GetVASInfoForGUID(guid);
	if self.isAccountLocked then
		self:SetupPadlock();
		statusText:SetFontObject("GlueFontDisableLarge");
		statusText:SetText(zone);
		infoText:SetText(CHARACTER_SELECT_INFO:format(level, class));
	elseif (vasServiceState == Enum.VasPurchaseProgress.ApplyingLicense) and (#vasServiceErrors > 0) then
		infoText:SetText("|cffff2020" .. VAS_ERROR_ERROR_HAS_OCCURRED .. "|r");
		if vasProductInfo and vasProductInfo.sharedData.name then
			statusText:SetText("|cffff2020" .. vasProductInfo.sharedData.name .. "|r");
		else
			statusText:SetText("");
		end
	elseif (vasServiceState == Enum.VasPurchaseProgress.WaitingOnQueue) and not CharacterSelectUtil.GetVASQueueTime(guid) then
		C_StoreGlue.RequestCharacterQueueTime(guid);
	elseif vasServiceState == Enum.VasPurchaseProgress.ProcessingFactionChange then
		infoText:SetText(CHARACTER_UPGRADE_PROCESSING);
		statusText:SetFontObject("GlueFontHighlightLarge");
		statusText:SetText(FACTION_CHANGE_CHARACTER_LIST_LABEL);
	elseif characterInfo.boostInProgress then
		infoText:SetText(CHARACTER_UPGRADE_PROCESSING);
		statusText:SetFontObject("GlueFontHighlightLarge");
		statusText:SetText(CHARACTER_UPGRADE_CHARACTER_LIST_LABEL);
	else
		if characterInfo.isLocked then
			self.isVeteranLocked = true;
		end

		statusText:SetFontObject("GlueFontDisableLarge");

		if characterInfo.isExpansionTrialCharacter then
			if IsExpansionTrial() then
				if characterInfo.isTrialBoostCompleted then
					statusText:SetText(CHARACTER_SELECT_INFO_EXPANSION_TRIAL_BOOST_BUY_EXPANSION);
				else
					statusText:SetText(nil);
				end
			elseif CanUpgradeToCurrentExpansion() then
				statusText:SetText(CHARACTER_SELECT_INFO_EXPANSION_TRIAL_BOOST_BUY_EXPANSION);
			else
				statusText:SetText(CHARACTER_SELECT_INFO_TRIAL_BOOST_APPLY_BOOST_TOKEN);
			end

			if characterInfo.isTrialBoostCompleted or not IsExpansionTrial() then
				infoText:SetText(CHARACTER_SELECT_INFO_EXPANSION_TRIAL_BOOST_LOCKED);
				self:SetupPadlock();

				if not areCharServicesShown then
					nameText:SetTextColor(.5, .5, .5, 1);
				end
			else
				infoText:SetText(CHARACTER_SELECT_INFO_EXPANSION_TRIAL_PLAYABLE);
			end
		elseif characterInfo.isTrialBoost then
			statusText:SetText(CHARACTER_SELECT_INFO_TRIAL_BOOST_APPLY_BOOST_TOKEN);

			if characterInfo.isTrialBoostCompleted then
				infoText:SetText(CHARACTER_SELECT_INFO_TRIAL_BOOST_LOCKED);
				self:SetupPadlock();

				if not areCharServicesShown then
					nameText:SetTextColor(.5, .5, .5, 1);
				end
			else
				infoText:SetText(CHARACTER_SELECT_INFO_TRIAL_BOOST_PLAYABLE);
			end
		else
			local color = CreateColor(GetClassColor(characterInfo.classFilename));
			local coloredClassName = color:WrapTextInColorCode(class);
			if characterInfo.isGhost then
				self.coloredClassName = CHARACTER_SELECT_INFO_GHOST:format(level, coloredClassName);
				self.uncoloredClassName = CHARACTER_SELECT_INFO_GHOST:format(level, class);
			else
				self.coloredClassName = CHARACTER_SELECT_INFO:format(level, coloredClassName);
				self.uncoloredClassName = CHARACTER_SELECT_INFO:format(level, class);
			end
			infoText:SetText(self.coloredClassName);

			if characterInfo.isLockedByExpansion then
				statusText:SetText(CHARACTER_SELECT_INFO_EXPANSION_TRIAL_BOOST_BUY_EXPANSION);
			else
				if areCharServicesShown then
					statusText:SetFontObject("GlueFontHighlightLarge");
					statusText:SetText(characterInfo.realmName);
				elseif IsRPEBoostEligible(self:GetParent():GetCharacterID()) then
					statusText:SetFontObject("GlueFontHighlightLarge");
					statusText:SetText(RPE_CATCH_UP_AVAILABLE);
				else
					statusText:SetFontObject("GlueFontDisableLarge");
					statusText:SetText(zone);
				end
			end

			if characterInfo.isLockedByExpansion or characterInfo.isRevokedCharacterUpgrade then
				self:SetupPadlock();
			end

			mailSenders = characterInfo.mailSenders;
			local showMailNotification = mailSenders and #mailSenders >= 1;
			self.NotificationButton:SetHasMail(showMailNotification, mailSenders);

			local deathIcon = self.Text.graveIcon;
			deathIcon:SetShown(C_GameRules.IsHardcoreActive() and (characterInfo.isGhost or characterInfo.isDead));
			local textWidth = math.min(nameText:GetUnboundedStringWidth(), nameText:GetWidth());
			deathIcon:ClearAllPoints();
			deathIcon:SetPoint("LEFT", nameText, "LEFT", textWidth + 2, 2);
			self.selfFoundIcon:SetShown(C_GameRules.IsSelfFoundAllowed() and characterInfo.isCharacterSelfFound);
		end

		if surnamesEnabled and characterInfo.isLocked then
			statusText:SetText("GlueFontDisableLarge");
			statusText:SetText(CHARSELECT_CHAR_INACTIVE_CHAR);
		end
	end

	-- If we are in realmless and the above has put our realm name in, clear it out
	if C_CharacterServices.IsRealmlessRealmSelectionEnabled() then
		if not characterInfo or not CharSelectServicesFlowFrame:IsShown() then
			return;
		end

		local realmName = characterInfo.realmName;
		if not realmName or realmName == "" or statusText:GetText() ~= realmName then
			return;
		end

		if IsRPEBoostEligible(self:GetParent():GetCharacterID()) then
			statusText:SetFontObject("GlueFontHighlightLarge");
			statusText:SetText(RPE_CATCH_UP_AVAILABLE);
		else
			statusText:SetFontObject("GlueFontDisableLarge");
			statusText:SetText(characterInfo.areaName or "");
		end
	end
end

function CharacterSelectListCharacterInnerContentMixin:SetupPadlock()
	if not self.characterInfo then
		return;
	end

	local characterInfo = self.characterInfo;
	local tooltipTextColor = NORMAL_FONT_COLOR;
	local tooltip1 = nil;
	local tooltip2 = nil;

	if CharacterSelectUtil.IsAccountLocked() then
		tooltip2 = CHARACTER_SELECT_ACCOUNT_LOCKED;
		tooltipTextColor = RED_FONT_COLOR;
	elseif characterInfo.isExpansionTrialCharacter then
		if IsExpansionTrial() or CanUpgradeToCurrentExpansion() then
			-- Player has to upgrade to unlock this character
			tooltip1 = CHARACTER_SELECT_INFO_EXPANSION_TRIAL_BOOST_LOCKED_TOOLTIP_TITLE;
			tooltip2 = CHARACTER_SELECT_INFO_EXPANSION_TRIAL_BOOST_LOCKED_TOOLTIP_TEXT;
		else
			-- Player just needs to boost to get this character
			tooltip1 = CHARACTER_SELECT_INFO_TRIAL_BOOST_LOCKED_TOOLTIP_TITLE;
			tooltip2 = CHARACTER_SELECT_INFO_TRIAL_BOOST_LOCKED_TOOLTIP_TEXT;
		end
	elseif characterInfo.isTrialBoost and characterInfo.isTrialBoostCompleted then
		tooltip1 = CHARACTER_SELECT_INFO_TRIAL_BOOST_LOCKED_TOOLTIP_TITLE;
		tooltip2 = CHARACTER_SELECT_INFO_TRIAL_BOOST_LOCKED_TOOLTIP_TEXT;
	elseif characterInfo.isRevokedCharacterUpgrade then
		tooltip1 = CHARACTER_SELECT_REVOKED_BOOST_TOKEN_LOCKED_TOOLTIP_TITLE;
		tooltip2 = CHARACTER_SELECT_REVOKED_BOOST_TOKEN_LOCKED_TOOLTIP_TEXT;
	elseif characterInfo.isLockedByExpansion then
		tooltip1 = CHARACTER_SELECT_INFO_EXPANSION_TRIAL_BOOST_LOCKED_TOOLTIP_TITLE;
		tooltip2 = CHARACTER_SELECT_INFO_EXPANSION_TRIAL_BOOST_BUY_EXPANSION;
	else
		GMError("Invalid lock type");
	end

	local guid = characterInfo.guid;
	local characterSelectButton = self:GetParent();
	self.NotificationButton:SetHasLock(true, guid, characterSelectButton, tooltip1, tooltip2, tooltipTextColor);
end

function CharacterSelectListCharacterInnerContentMixin:UpdateFactionEmblem()
	local factionEmblem = self.FactionEmblem;
	local factionEmblemHighlight = self.FactionEmblemHighlight;
	local factionEmblemSelected = self.FactionEmblemSelected;

	local config = CharacterSelectUtil.GetConfig();
	local showFaction = config[CharacterSelectUtil.ConfigParam.CharacterListFaction];
	if not self.characterInfo or not showFaction then
		factionEmblem:Hide();
		factionEmblemSelected:Hide();
		return;
	end

	local faction = self.characterInfo.faction;
	local isIconAssigned = faction ~= "Neutral";
	if isIconAssigned then
		if faction == "Alliance" then
			factionEmblem:SetAtlas("glues-characterSelect-icon-faction-alliance", TextureKitConstants.UseAtlasSize);
			factionEmblemHighlight:SetAtlas("glues-characterSelect-icon-faction-alliance-hover", TextureKitConstants.UseAtlasSize);
			factionEmblemSelected:SetAtlas("glues-characterSelect-icon-faction-alliance-selected", TextureKitConstants.UseAtlasSize);
		else
			factionEmblem:SetAtlas("glues-characterselect-icon-faction-horde", TextureKitConstants.UseAtlasSize);
			factionEmblemHighlight:SetAtlas("glues-characterselect-icon-faction-horde-hover", TextureKitConstants.UseAtlasSize);
			factionEmblemSelected:SetAtlas("glues-characterSelect-icon-faction-horde-selected", TextureKitConstants.UseAtlasSize);
		end
	end
	factionEmblem:SetShown(isIconAssigned);
	factionEmblemSelected:SetShown(isIconAssigned);
end

function CharacterSelectListCharacterInnerContentMixin:SetEnabledState(isEnabled)
	local nameText = self.Text.Name;
	local infoText = self.Text.Info;
	local statusText = self.Text.Status;

	if isEnabled then
		nameText:SetTextColor(1, 0.82, 0);
		infoText:SetTextColor(1, 1, 1);
		if self.coloredClassName then
			infoText:SetText(self.coloredClassName);
		end

		if statusText:GetText() == RPE_CATCH_UP_AVAILABLE then
			statusText:SetTextColor(RPE_FONT_COLOR:GetRGBA());
		else
			statusText:SetTextColor(0.5, 0.5, 0.5);
		end
	else
		nameText:SetTextColor(0.25, 0.25, 0.25);
		if self.uncoloredClassName then
			infoText:SetText(self.uncoloredClassName);
		end
		infoText:SetTextColor(0.25, 0.25, 0.25);
		statusText:SetTextColor(0.25, 0.25, 0.25);
	end

	self.FactionEmblem:SetDesaturated(not isEnabled);
	infoText:SetFixedColor(not isEnabled);

	self.isEnabled = isEnabled;
end

function CharacterSelectListCharacterInnerContentMixin:ShowMoveButtons()
	if CharacterSelect.undeleting or CharacterSelectUtil.IsAccountLocked() then
		return;
	end

	if not CharacterSelectListUtil.CanReorder() then
		return;
	end

	if (InputUtil.IsGamepadUIEnabled() and not CharacterSelect.isMovingCharacter) then
		return;
	end

	local upButton = self.UpButton;
	local downButton = self.DownButton;

	upButton:Show();
	downButton:Show();

	local index = self:GetParent():GetCharacterIndex();
	local isFirstButton = index == 1;
	upButton:SetEnabledState(not isFirstButton);

	local last = true;
	local lastCharacterIndex = CharacterSelectListUtil.GetFirstOrLastCharacterIndex(last);
	local lastIndex = math.max(CharacterSelectListUtil.GetTotalGroupSlotCount() + 1, lastCharacterIndex);
	local isLastButton = index == lastIndex;
	downButton:SetEnabledState(not isLastButton);

	-- Gamepad overrides
	if InputUtil.IsGamepadUIEnabled() then
		upButton:SetShown(upButton:IsEnabled());
		downButton:SetShown(downButton:IsEnabled());
	end
end

function CharacterSelectListCharacterInnerContentMixin:SetDragState(isDragging)
	self.Drag:SetShown(isDragging);
	self.Backdrop:SetShown(not isDragging);
	self.Highlight:Hide();
end

-- Called when character models or other UI are being hovered, to mirror that state on this UI.
function CharacterSelectListCharacterInnerContentMixin:UpdateHighlightUI(isHighlight, isSelected)
	self.SelectedHighlight:SetShown(isHighlight and isSelected);
	self.Highlight:SetShown(isHighlight and not isSelected);

	local config = CharacterSelectUtil.GetConfig();
	local showFaction = config[CharacterSelectUtil.ConfigParam.CharacterListFaction];
	self.FactionEmblemHighlight:SetShown(isHighlight and not isSelected and showFaction);
end


CharacterSelectListEmptyCharacterMixin = {};

function CharacterSelectListEmptyCharacterMixin:OnEnter()
	self.InnerContent.Highlight:Show();
end

function CharacterSelectListEmptyCharacterMixin:OnLeave()
	self.InnerContent.Highlight:Hide();
end

function CharacterSelectListEmptyCharacterMixin:GetCharacterID()
	return self.characterID;
end

function CharacterSelectListEmptyCharacterMixin:GetCharacterIndex()
	return CharacterSelectListUtil.GetIndexFromCharID(self.characterID);
end

function CharacterSelectListEmptyCharacterMixin:GetCharacterGUID()
	return nil;
end

function CharacterSelectListEmptyCharacterMixin:SetDropState(isShown)
	self.Drop:SetShown(isShown);
end

function CharacterSelectListEmptyCharacterMixin:SetDragState(dragging)
	self.InnerContent.DragGlow:SetShown(dragging);
end

function CharacterSelectListEmptyCharacterMixin:AnimateGlowFade()
	self:CleanupAnimations();
    self.GlowFadeAnim:Restart();
end

function CharacterSelectListEmptyCharacterMixin:CleanupAnimations()
    self.GlowFadeAnim:Stop();
    self.GlowFadeAnim:OnFinished();
end


CharacterSelectListEmptyCharacterGlowFadeAnimMixin = {};

function CharacterSelectListEmptyCharacterGlowFadeAnimMixin:OnPlay()
    self:GetParent().InnerContent.DragGlow:Show();
end

function CharacterSelectListEmptyCharacterGlowFadeAnimMixin:OnFinished()
    self:GetParent().InnerContent.DragGlow:Hide();
end


CharacterSelectSelfFoundIconMixin = {};

function CharacterSelectSelfFoundIconMixin:OnLoad()
	-- Overridden in Camelot, the only game with the self-found icon art.
end

function CharacterSelectSelfFoundIconMixin:OnEnter()
	GlueTooltip:SetOwner(self, "ANCHOR_LEFT", 0, 0);
	local wrap = true;
	GameTooltip_AddNormalLine(GlueTooltip, SELF_FOUND_TOOLTIP_INFO, wrap);
	GlueTooltip:Show();
end

function CharacterSelectSelfFoundIconMixin:HideTooltip()
	if GlueTooltip:GetOwner() == self then
		GlueTooltip:Hide();
	end
end

CharacterSelectListNotificationButtonMixin = {};

function CharacterSelectListNotificationButtonMixin:OnLoad()
	self.hasNotificationMail = false;
	self.hasNotificationLock = false;
	self.hasNotificationInProgress = false;
end

function CharacterSelectListNotificationButtonMixin:OnEnter()
	self.IconFrame.Icon:SetAtlas(self.formattedIconHover, TextureKitConstants.UseAtlasSize);

	if self.hasNotificationInProgress then
		GlueTooltip:SetOwner(self, "ANCHOR_LEFT");
		GameTooltip_AddHighlightLine(GlueTooltip, self.inProgressTooltip1);

		local wrap = true;
		local leftOffset = 1;
		GameTooltip_AddNormalLine(GlueTooltip, self.inProgressTooltip2, wrap, leftOffset);
		GlueTooltip:Show();
	elseif self.hasNotificationLock then
		GlueTooltip:SetOwner(self, "ANCHOR_LEFT");
		GameTooltip_SetTitle(GlueTooltip, self.lockTooltip1, nil, false);
		GameTooltip_AddColoredLine(GlueTooltip, self.lockTooltip2, self.lockTooltipTextColor);

		if not self.lockCharacterSelectButton.isAccountLocked then
			local requiresPurchase = self:CanUnlockByExpansionPurchase() or not C_CharacterServices.HasRequiredBoostForUnrevoke();
			if requiresPurchase then
				GameTooltip_AddDisabledLine(GlueTooltip, CHARACTER_SELECT_REVOKED_BOOST_TOKEN_LOCKED_TOOLTIP_HELP_SHOP);
			else
				GameTooltip_AddDisabledLine(GlueTooltip, CHARACTER_SELECT_REVOKED_BOOST_TOKEN_LOCKED_TOOLTIP_HELP_USE_BOOST);
			end
		end

		GlueTooltip:Show();
	elseif self.hasNotificationMail then
		if self.mailSenders and #self.mailSenders >= 1 then
			GlueTooltip:SetOwner(self, "ANCHOR_LEFT");
			FormatUnreadMailTooltip(GlueTooltip, HAVE_MAIL_FROM, self.mailSenders);
			GlueTooltip:Show();
		end
	end
end

function CharacterSelectListNotificationButtonMixin:OnLeave()
	self.IconFrame.Icon:SetAtlas(self.formattedIcon, TextureKitConstants.UseAtlasSize);
	GlueTooltip:Hide();
end

function CharacterSelectListNotificationButtonMixin:OnClick()
	if self.hasNotificationLock and not self.hasNotificationInProgress then
		self:OnClickLock();
	end
end

function CharacterSelectListNotificationButtonMixin:SetHasMail(state, mailSenders)
	self.hasNotificationMail = state;
	self.mailSenders = mailSenders;
	self:UpdateNotificationType();
end

function CharacterSelectListNotificationButtonMixin:SetHasLock(state, guid, characterSelectButton, tooltip1, tooltip2, tooltipTextColor)
	self.hasNotificationLock = state;
	self.lockGuid = guid;
	self.lockCharacterSelectButton = characterSelectButton;
	self.lockTooltip1 = tooltip1;
	self.lockTooltip2 = tooltip2;
	self.lockTooltipTextColor = tooltipTextColor;
	self:UpdateNotificationType();
end

function CharacterSelectListNotificationButtonMixin:SetHasInProgress(state, tooltip1, tooltip2)
	self.hasNotificationInProgress = state;
	self.inProgressTooltip1 = tooltip1;
	self.inProgressTooltip2 = tooltip2;
	self:UpdateNotificationType();
end

function CharacterSelectListNotificationButtonMixin:UpdateNotificationType()
	local currentNotificationType = nil;
	if self.hasNotificationInProgress then
		currentNotificationType = "inProgress";
	elseif self.hasNotificationLock then
		currentNotificationType = "lock";
	elseif self.hasNotificationMail then
		currentNotificationType = "mail";
	end

	self:SetShown(currentNotificationType);
	if currentNotificationType then
		self:UpdateIcon(currentNotificationType);
	end

	-- Move the Self-Found icon below the notification icon so the two don't overlap.
	local selfFoundIcon = self:GetParent().selfFoundIcon;
	if selfFoundIcon then
		selfFoundIcon:ClearAllPoints();
		selfFoundIcon:SetPoint("TOPLEFT", -22, currentNotificationType and -42 or -4);
	end
end

function CharacterSelectListNotificationButtonMixin:UpdateIcon(icon)
	self.formattedIcon = ("glues-characterSelect-icon-notify-%s"):format(icon);
	self.formattedIconHover = ("glues-characterSelect-icon-notify-%s-hover"):format(icon);

	self.IconFrame.Icon:SetAtlas(self.formattedIcon, TextureKitConstants.UseAtlasSize);
end

-- Lock specific logic.
function CharacterSelectListNotificationButtonMixin:OnClickLock()
	local isAccountLocked = self.lockCharacterSelectButton.isAccountLocked;
	if not isAccountLocked and self:CanUnlockByExpansionPurchase() then
		ToggleStoreUI();
		local useNewCashShop = C_CatalogShop.IsShop2Enabled();
		if useNewCashShop then
			CatalogShopInboundInterface.SetGamesCategory();
		else
			StoreFrame_SetGamesCategory();
		end
		return;
	end

	self.lockCharacterSelectButton:OnClick();

    if isAccountLocked then
        return;
    end

	if GlobalGlueContextMenu_GetOwner() == self then
		GlobalGlueContextMenu_Release();
	else
		local availableBoostTypes = GetAvailableBoostTypesForCharacterByGUID(self.lockGuid);
		if #availableBoostTypes > 1 then
			local glueContextMenu = GlobalGlueContextMenu_Acquire(self);
			glueContextMenu:SetPoint("TOPRIGHT", self, "TOPLEFT", 15, -12);

			for i, boostType in ipairs(availableBoostTypes) do
				local flowData = C_CharacterServices.GetCharacterServiceDisplayData(boostType);
				local function CharacterSelectLockedButtonContextMenuButton_OnClick()
					CharacterUpgradePopup_BeginCharacterUpgradeFlow(flowData, self.lockGuid);
				end

				glueContextMenu:AddButton(CHARACTER_SELECT_PADLOCK_DROP_DOWN_USE_BOOST:format(flowData.flowTitle), CharacterSelectLockedButtonContextMenuButton_OnClick);
			end

			local function CloseContextMenu()
				GlobalGlueContextMenu_Release();
			end

			glueContextMenu:AddButton(CANCEL, CloseContextMenu);

			glueContextMenu:Show();
		else
			self:ShowBoostUnlockDialog();
		end
	end
end

function CharacterSelectListNotificationButtonMixin:CanUnlockByExpansionPurchase()
	return (self.lockCharacterSelectButton.isLockedByExpansion or IsExpansionTrialCharacter(self.lockGuid)) and CanUpgradeToCurrentExpansion();
end

function CharacterSelectListNotificationButtonMixin:ShowBoostUnlockDialog()
	local serviceInfo = GetServiceCharacterInfo(self.lockGuid);
	if serviceInfo.isTrialBoost and serviceInfo.isTrialBoostCompleted then
		self:CheckApplyBoostToUnlockTrialCharacter(self.lockGuid);
	elseif serviceInfo.isExpansionTrialCharacter then
		self:CheckApplyBoostToUnlockTrialCharacter(self.lockGuid);
	elseif serviceInfo.isRevokedCharacterUpgrade then
		self:CheckApplyBoostToUnrevokeBoost(self.lockGuid);
	end
end

function CharacterSelectListNotificationButtonMixin:CheckApplyBoostToUnlockTrialCharacter(guid)
	local availableBoostTypes = GetAvailableBoostTypesForCharacterByGUID(guid);
	if #availableBoostTypes >= 1 then
		-- We should only ever get in this case if #availableBoostTypes == 1. If there is more than 1 available
		-- boost type then users use a dropdown to choose a boost.
		local flowData = C_CharacterServices.GetCharacterServiceDisplayData(availableBoostTypes[1]);
		CharacterUpgradePopup_BeginCharacterUpgradeFlow(flowData, guid);
	else
		local purchasableBoostType = C_CharacterServices.GetActiveCharacterUpgradeBoostType();
		self:ShowStoreFrameForBoostType(purchasableBoostType, guid, "forClassTrialUnlock");
	end
end

function CharacterSelectListNotificationButtonMixin:CheckApplyBoostToUnrevokeBoost(guid)
	local hasBoost, boostType = C_CharacterServices.HasRequiredBoostForUnrevoke();
	if hasBoost then
		local flowData = C_CharacterServices.GetCharacterServiceDisplayData(boostType);
		CharacterUpgradePopup_BeginCharacterUpgradeFlow(flowData, guid);
	else
		local purchasableBoostType = C_CharacterServices.GetActiveCharacterUpgradeBoostType();
		self:ShowStoreFrameForBoostType(purchasableBoostType, guid, "forUnrevokeBoost");
	end
end

function CharacterSelectListNotificationButtonMixin:ShowStoreFrameForBoostType(boostType, guid, reason)
	if not StoreFrame_IsShown or not StoreFrame_IsShown() then
		ToggleStoreUI();
	end

	local useNewCashShop = C_CatalogShop.IsShop2Enabled();
	if useNewCashShop then
		CatalogShopInboundInterface.SelectBoost(boostType, reason, guid);
	else
		StoreFrame_SelectBoost(boostType, reason, guid);
	end
end


PaidServiceButtonMixin = {};

function PaidServiceButtonMixin:OnClick()
	if CharacterSelectUtil.IsAccountLocked() then
		return;
	end

	local characterID = self:GetParent():GetCharacterID();
	local includeEmptySlots = true;
	local numCharacters = GetNumCharacters(includeEmptySlots);
	if characterID <= 0 or (characterID > numCharacters) then
		-- Somehow our character order got borked, scroll to top and get an updated character list.
		CharacterSelectCharacterFrame.ScrollBox:ScrollToBegin();
		CharacterCreateFrame:ClearPaidServiceInfo();

		CharacterSelectListUtil.GetCharacterListUpdate();
		return;
	end

	CharacterCreateFrame:SetPaidServiceInfo(self.serviceType, characterID);

	PlaySound(SOUNDKIT.GS_CHARACTER_SELECTION_CREATE_NEW);
	GlueParent_SetScreen("charcreate");
end

function PaidServiceButtonMixin:OnEnter()
	GlueTooltip:SetOwner(self, "ANCHOR_LEFT", 4, -8);
	local text = self:IsEnabled() and self.tooltip or self.disabledTooltip;
	GlueTooltip:SetText(text, 1.0, 1.0, 1.0);
end

function PaidServiceButtonMixin:OnLeave()
	GlueTooltip:Hide();
end


RestoreCharacterServiceButtonMixin = {};

function RestoreCharacterServiceButtonMixin:OnClick()
	if CharacterSelectUtil.IsAccountLocked() then
		return;
	end

	PlaySound(SOUNDKIT.GS_CHARACTER_SELECTION_CREATE_NEW);

	local characterID = self:GetParent():GetParent():GetCharacterID();
	local guid = GetCharacterGUID(characterID);
	CharacterSelect.pendingUndeleteGuid = guid;
	local timeStr = SecondsToTime(CHARACTER_UNDELETE_COOLDOWN, false, true, 1, false);
	StaticPopup_Show("UNDELETE_CONFIRM", UNDELETE_CONFIRMATION:format(timeStr));
end

function RestoreCharacterServiceButtonMixin:OnEnter()
	GlueTooltip:SetOwner(self, "ANCHOR_LEFT", 4, -8);
	GlueTooltip:SetText(UNDELETE_SERVICE_TOOLTIP, 1.0, 1.0, 1.0);
end

function RestoreCharacterServiceButtonMixin:OnLeave()
	GlueTooltip:Hide();
end
