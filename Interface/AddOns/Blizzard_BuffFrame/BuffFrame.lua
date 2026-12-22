BUFF_MAX_DISPLAY = 32;
DEBUFF_MAX_DISPLAY = 16;

BUFF_TOOLTIP_DELAY = 0.0;
BUFF_TOOLTIP_DISPLAY_TIME = 4.0;
BUFF_TOOLTIP_QUEUE_SIZE = 3;

CVarCallbackRegistry:SetCVarCachable("buffDurations");
CVarCallbackRegistry:SetCVarCachable("consolidateBuffs");
CVarCallbackRegistry:SetCVarCachable("collapseExpandBuffs");
CVarCallbackRegistry:SetCVarCachable("displayTemporaryEnchantIcon");
CVarCallbackRegistry:SetCVarCachable("GamepadShowAutoAuraTooltip");
CVarCallbackRegistry:SetCVarCachable("buffWarningTime");

local s_spellIDToHelpTipInfo = {
	-- Pandaria remix Timerunner's Advantage
	[440393] = {
		text = TIMERUNNING_TIMERUNNERS_ADVANTAGE_TUTORIAL,
		buttonStyle = HelpTip.ButtonStyle.Close,
		cvarBitfield = "closedInfoFramesAccountWide",
		bitfieldFlag = Enum.FrameTutorialAccount.TimerunnersAdvantage,
		targetPoint = HelpTip.Point.BottomEdge,
		alignment = HelpTip.Alignment.Center,
	},
};


--AubrieTODO: These texture mappings are sort of bad so for temp enchantments we are only showing temp enchants for weapon..
--Which just seems wrong, so I still have to talk to designers and see if we want to invest in a system to show temp enchants other than weapon
local textureMapping = {
	[1] = 16,	--Main hand
	[2] = 17,	--Off-hand
	[3] = 18,	--Ranged
};

local CollapseAndExpandButton_Orientation_Horizontal = 0;
local CollapseAndExpandButton_Orientation_Vertical = 1;
local CollapseAndExpandButton_ExpandDirection_Left = 0;
local CollapseAndExpandButton_ExpandDirection_Right = 1;
local CollapseAndExpandButton_ExpandDirection_Down = CollapseAndExpandButton_ExpandDirection_Left;
local CollapseAndExpandButton_ExpandDirection_Up = CollapseAndExpandButton_ExpandDirection_Right;

local HORIZONTAL_LAYOUT_AURA_WIDTH = 30;
local HORIZONTAL_LAYOUT_AURA_HEIGHT = 40;
local VERTICAL_LAYOUT_AURA_WIDTH = 60;
local VERTICAL_LAYOUT_AURA_HEIGHT = 30;

AuraContainerWarningFaderMixin = {};

function AuraContainerWarningFaderMixin:Init(period, minAlpha, maxAlpha)
	self.period = period;
	self.minAlpha = minAlpha;
	self.maxAlpha = maxAlpha;

	self.Animation:SetDuration(self.period / 2);
	self:Play();
end

function AuraContainerWarningFaderMixin:GetSmoothAlpha()
	return Lerp(self.minAlpha, self.maxAlpha, self.Animation:GetSmoothProgress());
end

AuraContainerMixin = {};

function AuraContainerMixin:OnLoad()
	self.WarningFader:Init(self.auraWarningFlashPeriod, self.auraWarningMinAlpha, self.auraWarningMaxAlpha);

	self.layoutAuras = {};
	self.isLayoutDirty = true;
end

function AuraContainerMixin:GetAuraWarningAlphaForDuration(duration)
	if (duration and duration < CVarCallbackRegistry:GetCVarNumberOrDefault("buffWarningTime")) then
		return self.WarningFader:GetSmoothAlpha();
	else
		return self.auraWarningMaxAlpha;
	end
end

local function IsAuraEnabled(aura)
	return aura.hasValidInfo or aura.isExample or aura.isAuraAnchor;
end

local function GetAuraGridAnchorPoint(addIconsToRight, addIconsToTop)
	if addIconsToTop then
		return addIconsToRight and "BOTTOMLEFT" or "BOTTOMRIGHT";
	end

	return addIconsToRight and "TOPLEFT" or "TOPRIGHT";
end

local function SetAuraContainerLayoutValue(container, key, value)
	if container[key] ~= value then
		container[key] = value;
		container.isLayoutDirty = true;
	end
end

function AuraContainerMixin:InvalidateLayout()
	self.isLayoutDirty = true;
end

function AuraContainerMixin:SetIsHorizontal(isHorizontal)
	SetAuraContainerLayoutValue(self, "isHorizontal", isHorizontal);
end

function AuraContainerMixin:SetIconStride(iconStride)
	SetAuraContainerLayoutValue(self, "iconStride", iconStride);
end

function AuraContainerMixin:SetIconPadding(iconPadding)
	SetAuraContainerLayoutValue(self, "iconPadding", iconPadding);
end

function AuraContainerMixin:SetIconScale(iconScale)
	SetAuraContainerLayoutValue(self, "iconScale", iconScale);
end

function AuraContainerMixin:SetAddIconsToRight(addIconsToRight)
	SetAuraContainerLayoutValue(self, "addIconsToRight", addIconsToRight);
end

function AuraContainerMixin:SetAddIconsToTop(addIconsToTop)
	SetAuraContainerLayoutValue(self, "addIconsToTop", addIconsToTop);
end

-- Every aura occupies a uniform cell, so only auras from the first changed slot onward need anchoring unless a layout setting changed.
function AuraContainerMixin:UpdateGridLayout(auras, doNotAnchorDisabledFrames)
	-- Collect the auras to anchor, noting the first slot that differs from the last layout.
	local layoutAuras = self.layoutAuras;
	local numLayoutAuras = 0;
	local numEnabledAuras = 0;
	local firstChangedIndex = nil;
	for auraIndex = 1, #auras do
		local aura = auras[auraIndex];
		local isEnabled = IsAuraEnabled(aura);
		if isEnabled then
			numEnabledAuras = numEnabledAuras + 1;
		end

		if isEnabled or not doNotAnchorDisabledFrames then
			numLayoutAuras = numLayoutAuras + 1;
			if layoutAuras[numLayoutAuras] ~= aura then
				layoutAuras[numLayoutAuras] = aura;
				firstChangedIndex = firstChangedIndex or numLayoutAuras;
			end
		end
	end

	-- Dropping trailing auras leaves the remaining auras in their cells, so it does not require re-anchoring.
	for index = #layoutAuras, numLayoutAuras + 1, -1 do
		layoutAuras[index] = nil;
	end

	local isLayoutDirty = self.isLayoutDirty;
	local isSizeDirty = isLayoutDirty or numEnabledAuras ~= self.layoutNumEnabledAuras;
	if not isSizeDirty and not firstChangedIndex then
		return;
	end

	self.isLayoutDirty = false;
	self.layoutNumEnabledAuras = numEnabledAuras;

	local isHorizontal = self.isHorizontal;
	local iconStride = math.max(self.iconStride or 1, 1);
	local iconPadding = self.iconPadding or 0;
	local iconScale = self.iconScale or 1;
	local addIconsToRight = self.addIconsToRight;
	local addIconsToTop = self.addIconsToTop;

	local auraWidth = HORIZONTAL_LAYOUT_AURA_WIDTH;
	local auraHeight = HORIZONTAL_LAYOUT_AURA_HEIGHT;
	local durationPoint = addIconsToTop and "BOTTOM" or "TOP";
	local durationRelativePoint = addIconsToTop and "TOP" or "BOTTOM";
	if not isHorizontal then
		auraWidth = VERTICAL_LAYOUT_AURA_WIDTH;
		auraHeight = VERTICAL_LAYOUT_AURA_HEIGHT;
		durationPoint = addIconsToRight and "LEFT" or "RIGHT";
		durationRelativePoint = addIconsToRight and "RIGHT" or "LEFT";
	end

	local iconPoint = durationPoint;

	if isSizeDirty then
		self:GetParent():UpdateSize(auraWidth, auraHeight, iconStride, iconPadding, iconScale, isHorizontal, numEnabledAuras);
	end

	local startIndex = isLayoutDirty and 1 or firstChangedIndex;
	if not startIndex then
		return;
	end

	-- Icons fill a line along the primary axis (rows when horizontal, columns when vertical) and wrap after iconStride icons.
	local anchorPoint = GetAuraGridAnchorPoint(addIconsToRight, addIconsToTop);
	local xStep = (auraWidth + iconPadding) * (addIconsToRight and 1 or -1);
	local yStep = (auraHeight + iconPadding) * (addIconsToTop and 1 or -1);
	for index = startIndex, numLayoutAuras do
		local aura = layoutAuras[index];
		aura:SetScale(iconScale);
		aura:SetSize(auraWidth, auraHeight);

		aura.Icon:ClearAllPoints();
		aura.Icon:SetPoint(iconPoint, aura, iconPoint);

		aura.Duration:ClearAllPoints();
		aura.Duration:SetPoint(durationPoint, aura.Icon, durationRelativePoint);

		local primaryIndex = (index - 1) % iconStride;
		local secondaryIndex = math.floor((index - 1) / iconStride);
		local column = isHorizontal and primaryIndex or secondaryIndex;
		local row = isHorizontal and secondaryIndex or primaryIndex;
		aura:ClearAllPoints();
		aura:SetPoint(anchorPoint, self, anchorPoint, column * xStep, row * yStep);
	end
end

AuraFrameMixin = {};

function AuraFrameMixin:AuraFrame_OnLoad()
	-- Create aura buttons
	self.auraFrames = {};

	for i = 1, self.maxAuras do
		local auraFrame = CreateFrame("BUTTON", nil, self.AuraContainer, "AuraButtonTemplate");
		table.insert(self.auraFrames, auraFrame);
	end

	for _, anchorframe in ipairs(self.PrivateAuraAnchors or {}) do
		table.insert(self.auraFrames, anchorframe);
	end

	self:UpdateGridLayout();
end

-- Override this in frames which inherit AuraFrameMixin if needed
function AuraFrameMixin:IsExpanded()
	return true;
end

function AuraFrameMixin:Update()
	self:UpdateAuras();
	self:UpdateAuraButtons();
end

-- Override this in frames which inherit AuraFrameMixin
function AuraFrameMixin:UpdateAuras()
	self.auraInfo = {};
end

function AuraFrameMixin:UpdateAuraButtons()
	local nextAuraInfoIndex = 1;
	for _, auraFrame in ipairs(self.auraFrames) do
		if not auraFrame.isAuraAnchor then
			auraFrame.isExample = false;

			auraFrame.hasValidInfo = false;
			if not self.auraInfo then
				auraFrame:Hide();
			else
				-- Get the auraInfo for the next showable aura
				local auraInfo;
				while nextAuraInfoIndex <= #self.auraInfo do
					local potentialAuraInfo = self.auraInfo[nextAuraInfoIndex];
					nextAuraInfoIndex = nextAuraInfoIndex + 1;

					-- Aura is only showable if we're expanded or the aura isn't hidden when collapsed
					if (self:ShouldShowAura(potentialAuraInfo)) then
						auraInfo = potentialAuraInfo;
						break;
					end
				end

				-- If we found a showable aura then set the button to that aura and show it, otherwise hide the button
				auraFrame:SetShown(auraInfo ~= nil);
				if auraInfo then
					auraFrame.hasValidInfo = true;
					auraFrame:Update(auraInfo);
				end
			end
		end
	end

	if InputUtil.IsGamepadUIEnabled() and SmartNavigation:GetActiveFrame() == self then
		-- Unfocus if there are no buffs available.
		if not self:HasActiveAura() then
			local otherFrame = (self == BuffFrame) and DebuffFrame or BuffFrame;
			if not otherFrame:SetGamepadFocus() then
				self:ClearGamepadFocus();
			end
			return;
		end

		-- Select the last aura button if an invalid button is selected after update.
		local currentButton = SmartNavigation:GetCurrentButton();
		if currentButton and not currentButton:IsShown() then
			local lastAuraFrame = self:GetLastActiveAuraFrame();
			SmartNavigation:SelectButton(lastAuraFrame);
		end
	end
end

function AuraFrameMixin:ShouldShowAura(potentialAuraInfo)
	-- Aura is only showable if we're expanded or the aura isn't hidden when collapsed
	return self:IsExpanded() or not potentialAuraInfo.hideUnlessExpanded;
end

function AuraFrameMixin:UpdateGridLayout()
	-- Anchor first, since that can resize the collapse button that the container's size calculation reads.
	self:UpdateAuraContainerAnchor();
	self.AuraContainer:UpdateGridLayout(self.auraFrames, self.doNotAnchorDisabledFrames);
end

function AuraFrameMixin:UpdateAuraContainerAnchor()
	-- Override this as necessary
	self.AuraContainer:ClearAllPoints();
end

function AuraFrameMixin:UpdateSize(auraWidth, auraHeight, perRow, iconPadding, scale, isHorizontal, numEnabledAuras)
	local numAuraIconsHorizontal, numAuraIconsVertical;
	if (self.ignoreDisabledAurasForSize) then
		-- Count only icons that have a visible aura.
		numAuraIconsHorizontal = math.min(perRow, numEnabledAuras);
		numAuraIconsVertical = math.ceil(numEnabledAuras / perRow);
	else
		-- Count ALL icons, even if they do not have a visible aura.
		numAuraIconsHorizontal = perRow;
		numAuraIconsVertical = math.ceil(self.maxAuras / perRow);
	end

	local frameWidth = (auraWidth + iconPadding) * (isHorizontal and numAuraIconsHorizontal or numAuraIconsVertical);
	local frameHeight = (auraHeight + iconPadding) * (isHorizontal and (numAuraIconsVertical) or numAuraIconsHorizontal);

	local expandButtonWidth = self.CollapseAndExpandButton and self.CollapseAndExpandButton:GetWidth() or 0;
	local expandButtonHeight = self.CollapseAndExpandButton and  self.CollapseAndExpandButton:GetHeight() or 0;
	local totalWidth = isHorizontal and frameWidth + expandButtonWidth or frameWidth;
	local totalHeight = not isHorizontal and frameHeight + expandButtonHeight or frameHeight;
	self:SetSize(totalWidth * scale, totalHeight * scale);
end

function AuraFrameMixin:HasActiveAura()
	return #self.auraInfo >= 1;
end

function AuraFrameMixin:GetLastActiveAuraFrame()
	local lastActiveAuraFrame;
	for _, auraFrame in ipairs(self.auraFrames) do
		if auraFrame.hasValidInfo then
			lastActiveAuraFrame = auraFrame;
		else
			break;
		end
	end

	return lastActiveAuraFrame;
end

AuraFrameEventListenerMixin = {};

function AuraFrameEventListenerMixin:AuraFrameEventListener_OnLoad()
	self:RegisterUnitEvent("UNIT_AURA", "player", "vehicle");
	self:RegisterEvent("GROUP_ROSTER_UPDATE");
	self:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED");
	self:RegisterEvent("PLAYER_ENTERING_WORLD");
	self:RegisterEvent("PLAYER_IN_COMBAT_CHANGED");
end

function AuraFrameEventListenerMixin:AuraFrameEventListener_OnEvent(event, ...)
	if event == "PLAYER_ENTERING_WORLD" then
		self:Update();
	elseif event == "UNIT_AURA" then
		local unit, unitAuraUpdateInfo = ...;
		local hasAurasToUpdate = unitAuraUpdateInfo ~= nil
							and (unitAuraUpdateInfo.isFullUpdate
								or (unitAuraUpdateInfo.addedAuras ~= nil and #unitAuraUpdateInfo.addedAuras > 0)
								or (unitAuraUpdateInfo.removedAuraInstanceIDs ~= nil and #unitAuraUpdateInfo.removedAuraInstanceIDs > 0)
								or (unitAuraUpdateInfo.updatedAuraInstanceIDs ~= nil and #unitAuraUpdateInfo.updatedAuraInstanceIDs > 0));

		if unit == PlayerFrame.unit and hasAurasToUpdate then
			self:Update(unitAuraUpdateInfo);
		end
	elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_SPECIALIZATION_CHANGED" then
		self:Update();
	elseif event == "PLAYER_IN_COMBAT_CHANGED" then
		self:UpdateShownState();
	end
end

AuraFrameEditModeMixin = CreateFromMixins(AuraFrameMixin);

function AuraFrameEditModeMixin:SetIsEditing(isEditing)
	if self.isInEditMode ~= isEditing then
		self.isInEditMode = isEditing;
		self:UpdateShownState();
	end
end

function AuraFrameEditModeMixin:IsEditing()
	return self.isInEditMode;
end

function AuraFrameEditModeMixin:UpdateAuraButtons()
	if self:TryEditModeUpdateAuraButtons() then
		return;
	end

	AuraFrameMixin.UpdateAuraButtons(self);
end

function AuraFrameEditModeMixin:ShouldBeShown()
	-- Override as needed
	if self:IsEditing() then
		return true;
	end

	if self.visibleSetting then
		if self.visibleSetting == Enum.CooldownViewerVisibleSetting.Always then
			return true;
		elseif self.visibleSetting == Enum.CooldownViewerVisibleSetting.InCombat then
			local isInCombat = UnitAffectingCombat("player");
			return isInCombat;
		elseif self.visibleSetting == Enum.CooldownViewerVisibleSetting.Hidden then
			return false;
		else
			assertsafe(false, "Unknown value for visible setting: %s", tostring(self.visibleSetting));
		end
	end

	return true;
end

function AuraFrameEditModeMixin:UpdateShownState()
	-- Override as needed
	local shouldBeShown = self:ShouldBeShown();
	if shouldBeShown ~= self:IsShown() then
		self:SetShown(shouldBeShown);
		if shouldBeShown then
			self:Update();
		end
	end
end

function AuraFrameEditModeMixin:TryEditModeUpdateAuraButtons()
	if self:IsEditing() then
		if not self.hasInitializedForEditMode then
			if not self.iconDataProvider then
				local spellIconsOnly = true;
				self.iconDataProvider = CreateAndInitFromMixin(IconDataProviderMixin, IconDataProviderExtraType.Spellbook, spellIconsOnly);
			end

			local iconDataProviderNumIcons = self.iconDataProvider:GetNumIcons();

			for index, auraFrame in ipairs(self.auraFrames) do
				if auraFrame.isAuraAnchor then
					auraFrame:Hide();
				else
					auraFrame.isExample = true;
					auraFrame:UpdateAuraType(self.exampleAuraType);
					auraFrame.Duration:SetFontObject(DEFAULT_AURA_DURATION_FONT);
					auraFrame.Duration:SetFormattedText(SecondsToTimeAbbrev(index * 60));
					auraFrame.Duration:Show();
					auraFrame.Icon:SetTexture(self.iconDataProvider:GetIconByIndex(math.random(1, iconDataProviderNumIcons)));
					auraFrame:Show();
				end
			end

			-- Example auras reuse the live aura buttons, whose duration anchors can differ from the grid layout.
			self.AuraContainer:InvalidateLayout();
			self:UpdateGridLayout();

			self.hasInitializedForEditMode = true;
		end

		if self:HasSetting(Enum.EditModeAuraFrameSetting.ShowDispelType) then
			local showDispelType = self:GetSettingValueBool(Enum.EditModeAuraFrameSetting.ShowDispelType);
			-- Make a table to cycle through setting fake dispelTypes
			local dispelIndex = 0;
			local dispelTypes = GetKeysArray(AuraUtil.GetDebuffDisplayInfoTable());
			-- Apply the dispelTypes to the aura frames
			for index, auraFrame in ipairs(self.auraFrames) do
				if not auraFrame.isAuraAnchor then
					dispelIndex = dispelIndex + 1;
					if dispelIndex > #dispelTypes then
						dispelIndex = 1;
					end
					AuraUtil.SetAuraBorderAtlas(auraFrame.DebuffBorder, dispelTypes[dispelIndex], showDispelType);
				end
			end
		end
	else
		if self.hasInitializedForEditMode then
			for _, auraFrame in ipairs(self.PrivateAuraAnchors or {}) do
				auraFrame:Show();
			end
		end
		self.hasInitializedForEditMode = false;
	end
	return self.hasInitializedForEditMode;
end

function AuraFrameEditModeMixin:UpdatePrivateAuraAnchors()
	-- override as necessary
end

BaseAuraFrameMixin = {};

function BaseAuraFrameMixin:SetGamepadFocus()
	if InputUtil.IsGamepadUIEnabled() and self:IsShown() and self:HasActiveAura() then
		GamepadMode.FrameControlsManager:FrameShown(self);
		return true;
	end
end

function BaseAuraFrameMixin:ClearGamepadFocus()
	if InputUtil.IsGamepadUIEnabled() then
		GamepadMode.FrameControlsManager:FrameHidden(self);
	end
end

function BaseAuraFrameMixin:GetIconLimitSettingEnum()
	return Enum.EditModeAuraFrameSetting.IconLimitBuffFrame;
end

function BaseAuraFrameMixin:UpdateAuraContainerAnchor()
	AuraFrameMixin.UpdateAuraContainerAnchor(self);

	if self.AuraContainer.addIconsToRight then
		if self.AuraContainer.addIconsToTop then
			self.AuraContainer:SetPoint("BOTTOMLEFT");
		else
			self.AuraContainer:SetPoint("TOPLEFT");
		end
	else
		if self.AuraContainer.addIconsToTop then
			self.AuraContainer:SetPoint("BOTTOMRIGHT");
		else
			self.AuraContainer:SetPoint("TOPRIGHT");
		end
	end
end

function BaseAuraFrameMixin:UpdateGridLayout(icons)
	icons = icons or self.auraFrames;
	self:UpdateAuraContainerAnchor();
	self.AuraContainer:UpdateGridLayout(icons, self.doNotAnchorDisabledFrames);
end

BuffFrameMixin = CreateFromMixins(BaseAuraFrameMixin);

function BuffFrameMixin:OnLoad()
	self:RegisterEvent("WEAPON_ENCHANT_CHANGED");
	self:RegisterEvent("WEAPON_SLOT_CHANGED");

	CVarCallbackRegistry:RegisterCallback("consolidateBuffs", self.OnConsolidationSettingsChanged, self);
	CVarCallbackRegistry:RegisterCallback("collapseExpandBuffs", self.OnConsolidationSettingsChanged, self);

	self.isExpanded = true;
	self.numHideableBuffs = 0;

	-- Throttle for OnUpdate when checking when buffs should "fall out" of the collapsed/consolidated container.
	self.hiddenBuffUpdateTimer = 0;
	self.hiddenBuffUpdatePeriod = 0.2;
	if InputUtil.IsGamepadUIEnabled() then
		self.auraTooltipQueue = {}
	end

	self:RegisterForTransitions();
end

function BuffFrameMixin:OnEvent(event, ...)
	if event == "WEAPON_ENCHANT_CHANGED" or event == "WEAPON_SLOT_CHANGED" then
		self:Update();
	end
end

-- Only registered when we have hidden buffs.
function BuffFrameMixin:OnUpdate(elapsed)
	self.hiddenBuffUpdateTimer = self.hiddenBuffUpdateTimer - elapsed;
	if (self.hiddenBuffUpdateTimer > 0) then
		-- Maybe next time...
		return;
	end

	-- Loop over our auraInfos and check if they should still be hideUnlessExpanded.
	local needsAuraUpdate = false;
	for _, auraInfo in ipairs(self.auraInfo) do
		if (auraInfo.hideUnlessExpanded and (auraInfo.expirationTime and auraInfo.expirationTime > 0)) then
			local timeLeft = (auraInfo.expirationTime - GetTime());
			if (timeLeft <= BUFF_DURATION_WARNING_TIME) then
				auraInfo.hideUnlessExpanded = false;
				self.numHideableBuffs = self.numHideableBuffs - 1;
				needsAuraUpdate = true;
			end
		end
	end

	-- If any auraInfos changed state, process those updates.
	if (needsAuraUpdate) then
		self:SyncToConsolidatedBuffs();
		self:UpdateAuraButtons();
	end

	-- Cancel the OnUpdate if we no longer need it.
	if (not self:HasHiddenBuffs()) then
		self:SetScript("OnUpdate", nil);
	end

	-- Don't forget to reset the timer!
	self:ResetHiddenBuffUpdateTimer();

	if self.footer then
		self.footer:Refresh();
	end
end

function BuffFrameMixin:ResetHiddenBuffUpdateTimer()
	self.hiddenBuffUpdateTimer = self.hiddenBuffUpdatePeriod;
end

function BuffFrameMixin:OnConsolidationSettingsChanged()
	self:UpdateGridLayout();
	self:Update();
end

function BuffFrameMixin:UpdateGridLayout()
	local layoutAuraIcons = self.auraFrames;
	if (self.ConsolidatedBuffs:ShouldShow()) then
		-- If we're using the consolidateBuffs functionality, start with
		-- the buff consolidation icon and then append all auraFrames after it.
		layoutAuraIcons = { self.ConsolidatedBuffs };
		tAppendAll(layoutAuraIcons, self.auraFrames);
	end

	BaseAuraFrameMixin.UpdateGridLayout(self, layoutAuraIcons);
end

function BuffFrameMixin:UpdateAuraContainerAnchor()
	AuraFrameMixin.UpdateAuraContainerAnchor(self);

	self.CollapseAndExpandButton:ClearAllPoints();

	if self.AuraContainer.isHorizontal then
		self.CollapseAndExpandButton.orientation = CollapseAndExpandButton_Orientation_Horizontal;
		self.CollapseAndExpandButton.expandDirection = self.AuraContainer.addIconsToRight
														and CollapseAndExpandButton_ExpandDirection_Right
														or CollapseAndExpandButton_ExpandDirection_Left;

		if self.AuraContainer.addIconsToRight then
			if self.AuraContainer.addIconsToTop then
				-- Put CollapseAndExpandButton in bottom left, facing right
				self.AuraContainer:SetPoint("BOTTOMLEFT", self.CollapseAndExpandButton, "BOTTOMRIGHT");
				self.CollapseAndExpandButton:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT");
			else
				-- Put CollapseAndExpandButton in top left, facing right
				self.AuraContainer:SetPoint("TOPLEFT", self.CollapseAndExpandButton, "TOPRIGHT");
				self.CollapseAndExpandButton:SetPoint("TOPLEFT", self, "TOPLEFT");
			end
		else
			if self.AuraContainer.addIconsToTop then
				-- Put CollapseAndExpandButton in bottom right, facing left
				self.AuraContainer:SetPoint("BOTTOMRIGHT", self.CollapseAndExpandButton, "BOTTOMLEFT");
				self.CollapseAndExpandButton:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT");
			else
				-- Put CollapseAndExpandButton in top right, facing left
				self.AuraContainer:SetPoint("TOPRIGHT", self.CollapseAndExpandButton, "TOPLEFT");
				self.CollapseAndExpandButton:SetPoint("TOPRIGHT", self, "TOPRIGHT");
			end
		end
	else
		self.CollapseAndExpandButton.orientation = CollapseAndExpandButton_Orientation_Vertical;
		self.CollapseAndExpandButton.expandDirection = self.AuraContainer.addIconsToTop
														and CollapseAndExpandButton_ExpandDirection_Up
														or CollapseAndExpandButton_ExpandDirection_Down;

		if self.AuraContainer.addIconsToRight then
			if self.AuraContainer.addIconsToTop then
				-- Put CollapseAndExpandButton in bottom left, facing up
				self.AuraContainer:SetPoint("BOTTOMLEFT", self.CollapseAndExpandButton, "TOPLEFT");
				self.CollapseAndExpandButton:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT");
			else
				-- Put CollapseAndExpandButton in top left, facing down
				self.AuraContainer:SetPoint("TOPLEFT", self.CollapseAndExpandButton, "BOTTOMLEFT");
				self.CollapseAndExpandButton:SetPoint("TOPLEFT", self, "TOPLEFT");
			end
		else
			if self.AuraContainer.addIconsToTop then
				-- Put CollapseAndExpandButton in bottom right, facing up
				self.AuraContainer:SetPoint("BOTTOMRIGHT", self.CollapseAndExpandButton, "TOPRIGHT");
				self.CollapseAndExpandButton:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT");
			else
				-- Put CollapseAndExpandButton in top right, facing down
				self.AuraContainer:SetPoint("TOPRIGHT", self.CollapseAndExpandButton, "BOTTOMRIGHT");
				self.CollapseAndExpandButton:SetPoint("TOPRIGHT", self, "TOPRIGHT");
			end
		end
	end
	self.CollapseAndExpandButton:SetScale(self.AuraContainer.iconScale or 1);
	self.CollapseAndExpandButton:UpdateOrientation();
end

function BuffFrameMixin:Update(unitAuraUpdateInfo)
	-- Aura tooltip is currently only used for GamepadUI
	if self.auraTooltipQueue ~= nil and unitAuraUpdateInfo ~= nil and not unitAuraUpdateInfo.isFullUpdate and CVarCallbackRegistry:GetCVarValueBool("GamepadShowAutoAuraTooltip") then
		for _, addedAura in ipairs(unitAuraUpdateInfo.addedAuras or {}) do
			self:AddAuraForTooltip(addedAura.auraInstanceID, addedAura.isHarmful);
		end
		for _, updatedAuraID in ipairs(unitAuraUpdateInfo.updatedAuraInstanceIDs or {}) do
			self:AddAuraForTooltip(updatedAuraID);
		end
		for _, removedAuraID in ipairs(unitAuraUpdateInfo.removedAuraInstanceIDs or {}) do
			self:RemoveAuraForTooltip(removedAuraID);
		end
		self:ShowNextAuraForTooltip();
	end
	AuraFrameEditModeMixin.Update(self);

	self:RefreshConsolidationFrameVisibility();

	if self.footer then
		self.footer:Refresh();
	end
end

function BuffFrameMixin:IsExpanded()
	if (self.CollapseAndExpandButton:IsEnabled()) then
		return self.isExpanded;
	elseif (self.ConsolidatedBuffs:IsEnabled()) then
		-- If we have ConsolidatedBuffs enabled, we're always collapsed.
		return false;
	else
		-- If neither CollapseAndExpand nor ConsolidatedBuffs is enabled,
		-- we're just a normal buff frame! Always expanded.
		return true;
	end
end

function BuffFrameMixin:HasHiddenBuffs()
	return not self:IsExpanded() and self.numHideableBuffs > 0;
end

function BuffFrameMixin:RefreshConsolidationFrameVisibility()
	self.ConsolidatedBuffs:SetShown(self.ConsolidatedBuffs:ShouldShow());
	self.CollapseAndExpandButton:SetShown(self.numHideableBuffs > 0 and self.CollapseAndExpandButton:IsEnabled() and not InputUtil.IsGamepadUIEnabled());

	if (self.CollapseAndExpandButton:IsEnabled()) then
		self.CollapseAndExpandButton:SetChecked(self.isExpanded);
		self.CollapseAndExpandButton:UpdateOrientation();
	end
end

function BuffFrameMixin:UpdateAuraButtons()
	AuraFrameEditModeMixin.UpdateAuraButtons(self);

	if self:IsEditing() then
		self.CollapseAndExpandButton:SetShown(self.CollapseAndExpandButton:IsEnabled());
		self.CollapseAndExpandButton:SetChecked(true);
		self.CollapseAndExpandButton:UpdateOrientation();
	else
		self:RefreshConsolidationFrameVisibility();
	end
end

function BuffFrameMixin:UpdatePlayerBuffs()
	local usePackedAura = true;
	local auraIndex = 0;
	AuraUtil.ForEachAura(PlayerFrame.unit, "HELPFUL", self.maxAuras, function(auraData)
		local timeLeft = (auraData.expirationTime - GetTime());
		local hideUnlessExpanded = (auraData.duration == 0) or (auraData.expirationTime == 0) or ((timeLeft) > BUFF_DURATION_WARNING_TIME); --Aubrie TODO filter with a flag on the aura.

		if hideUnlessExpanded then
			self.numHideableBuffs = self.numHideableBuffs + 1;
		end

		local helpTipInfo = s_spellIDToHelpTipInfo[auraData.spellId];
		local auraInfoIndex = #self.auraInfo + 1; -- Note that if we started with auras in self.auraInfo (e.g., Weapon Enchants), this may be offset from auraIndex.
		auraIndex = auraIndex + 1;

		self.auraInfo[auraInfoIndex] = {
			auraType = "Buff",
			auraInstanceID = auraData.auraInstanceID,
			debuffType = auraData.dispelName,
			index = auraIndex,
			texture = auraData.icon,
			count = auraData.applications,
			hideUnlessExpanded = hideUnlessExpanded,
			duration = auraData.duration,
			expirationTime = auraData.expirationTime,
			timeMod = auraData.timeMod,
			helpTipInfo = helpTipInfo
		};

		return #self.auraInfo > self.maxAuras;
	end, usePackedAura);
end

--AubrieTODO: Figure out how we want to refactor this function to include non-weapon enchants..
function BuffFrameMixin:UpdateTemporaryEnchantmentBuffs()

	for slotName,slotID in pairs(Enum.WeaponSlot) do
		local enchants = C_Item.GetWeaponEnchantInfo(slotID);

		for _,enchant in pairs(enchants) do
			if #self.auraInfo > self.maxAuras then
				break;
			end
			if enchant.hasEnchant then
				-- Show buff durations if necessary
				if enchant.timeLeft then
					enchant.timeLeft = enchant.timeLeft / 1000;
				end
				local expirationTime =  GetTime() + enchant.timeLeft;

				local hideUnlessExpanded = enchant.timeLeft > BUFF_DURATION_WARNING_TIME;
				if hideUnlessExpanded then
					self.numHideableBuffs = self.numHideableBuffs + 1;
				end

				local aura = {
					auraType = "TempEnchant",
					texture = GetInventoryItemTexture("player", textureMapping[slotID + 1]),
					count = enchant.charges,
					hideUnlessExpanded = hideUnlessExpanded,
					expirationTime = expirationTime,
					ID = textureMapping[slotID + 1],
					OnCancel = GenerateClosure(C_Spell.CancelItemTempEnchantment, slotID, enchant.enchantType or 0)
				};

				if CVarCallbackRegistry:GetCVarValueBool("displayTemporaryEnchantIcon") then
					aura.texture = enchant.enchantIconID;
				end

				table.insert(self.auraInfo, aura);
			end
		end
	end
end

function BuffFrameMixin:UpdateAuras()
	AuraFrameEditModeMixin.UpdateAuras(self);

	-- Update our auraInfo.
	self.numHideableBuffs = 0;
	self:UpdateTemporaryEnchantmentBuffs();
	self:UpdatePlayerBuffs();

	-- Sync to ConsolidatedBuffs frame, if needed.
	self:SyncToConsolidatedBuffs();

	-- If we have any hidden buffs, start a periodic OnUpdate script so that we can know when they "fall out" of the hidden state.
	local onUpdateScript = self:HasHiddenBuffs() and self.OnUpdate or nil;
	self:SetScript("OnUpdate", onUpdateScript);
	self:ResetHiddenBuffUpdateTimer();

	if self.footer then
		self.footer:Refresh();
	end
end

function BuffFrameMixin:SetBuffsExpandedState(expanded)
	self.isExpanded = expanded;
	self:Update();
end

function BuffFrameMixin:SyncToConsolidatedBuffs()
	if (self.ConsolidatedBuffs:IsEnabled()) then
		local shownStatusChanged = self.ConsolidatedBuffs:UpdateConsolidatedAuraCount(self.numHideableBuffs);
		if (shownStatusChanged) then
			self:UpdateGridLayout();
		end
		self.ConsolidatedBuffs:UpdateConsolidatedAuras(self.auraInfo);
	end
end

function BuffFrameMixin:CancelSelectedBuff()
	local focusedButton = SmartNavigation:GetCurrentButton();
	if focusedButton then
		focusedButton:Click("RightButton");
	end
end

function BuffFrameMixin:IsCancelSelectedBuffContextActionValid()
	local focusedButton = SmartNavigation:GetCurrentButton();
	if focusedButton then
		if focusedButton.auraType == "TempEnchant" then
			return true;
		end

		if focusedButton.auraType == "Buff" then
			local auraInstanceID = focusedButton.buttonInfo and focusedButton.buttonInfo.auraInstanceID;
			if not auraInstanceID then
				return false;
			end

			local filter = AuraUtil.CreateFilterString(AuraUtil.AuraFilters.Helpful, AuraUtil.AuraFilters.Cancelable);
			return not C_UnitAuras.IsAuraFilteredOutByInstanceID(PlayerFrame.unit, auraInstanceID, filter);
		end
	end

	return false;
end

function BuffFrameMixin:SetupGamepad()
	local cancelBuff = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_LEFT, GenerateClosure(self.CancelSelectedBuff, self), CONTEXT_ACTION_LABEL_CANCEL_BUFF);
	cancelBuff:AddButtonContext("ButtonContext_AuraButton");
	cancelBuff:AddCondition(GenerateClosure(self.IsCancelSelectedBuffContextActionValid, self));

	self.footer = GamepadSharedUtility.CreatePromptedBindingFooter(GameTooltip, "BuffFrameFooter")
	self.footer:AddPromptedBinding(cancelBuff);
	self.footer:AddStandardBackPrompt();
	self.footer:Finalize();
end

function BuffFrameMixin:FocusGamepad()
	self:ClearAuraTooltipQueue();
	self.footer:ShowAndActivateBindings();
	SmartNavigation:RegisterCallback("HitBottomEdge", DebuffFrame.SetGamepadFocus, DebuffFrame);
end

function BuffFrameMixin:UnfocusGamepad()
	SmartNavigation:UnregisterCallback("HitBottomEdge", DebuffFrame);
	self:ClearGamepadFocus();
	self.footer:HideAndDeactivateBindings();
end

function BuffFrameMixin:InitializeGamepad()
	self.CollapseAndExpandButton:Hide();
end

function BuffFrameMixin:UninitializeGamepad()
	self:RefreshConsolidationFrameVisibility();
end

function BuffFrameMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetupGamepad, self));
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitializeGamepad, self));
	InputUtil.RegisterGamepadUninit(self, GenerateClosure(self.UninitializeGamepad, self));
end

function BuffFrameMixin:SmartNavigationCloseHandler()
	self:ClearGamepadFocus();
end

function BuffFrameMixin:GetNextAuraForTooltip()
	return self.auraTooltipQueue and self.auraTooltipQueue[1];
end

function BuffFrameMixin:ShowNextAuraForTooltip()
	local nextAuraID = self:GetNextAuraForTooltip();
	if self.auraTooltipQueue == nil or nextAuraID == nil or self.auraTooltipTimer ~= nil then
		return;
	end

	local delay = BUFF_TOOLTIP_DELAY;
	local timer = BUFF_TOOLTIP_DISPLAY_TIME;
	local frames = {self.auraFrames, DebuffFrame.auraFrames, ExternalDefensivesFrame.auraFrames}
	local function showTooltipFunc()
		for _, frameAuraFrames in ipairs(frames) do
			for _, auraFrame in ipairs(frameAuraFrames) do
				if auraFrame.hasValidInfo and auraFrame.buttonInfo ~= nil and auraFrame.buttonInfo.auraInstanceID == nextAuraID then
					BuffFrameTooltip:SetOwner(auraFrame, "ANCHOR_BOTTOMLEFT");
					BuffFrameTooltip:SetFrameLevel(auraFrame:GetFrameLevel() + 2);
					BuffFrameTooltip:SetUnitAuraByAuraInstanceID(PlayerFrame.unit, nextAuraID);
					return;
				end
			end
		end
	end;

	local function hideTooltipFunc()
		self:RemoveAuraForTooltip(nextAuraID);
		self:ShowNextAuraForTooltip();
	end

	self.auraTooltipTimer = C_Timer.NewTimer(delay, showTooltipFunc);
	C_Timer.After(timer + delay, hideTooltipFunc);
end

function BuffFrameMixin:AddAuraForTooltip(addedAuraInstanceID, highPriority)
	if self.auraTooltipQueue == nil or addedAuraInstanceID == nil then
		return;
	end
	if not self:ShouldProcessTooltipQueue() then
		return;
	end
	if table.contains(self.auraTooltipQueue, addedAuraInstanceID) or #self.auraTooltipQueue >= BUFF_TOOLTIP_QUEUE_SIZE then
		return;
	end

	if highPriority then
		self:RemoveAuraForTooltip(self:GetNextAuraForTooltip());
		table.insert(self.auraTooltipQueue, 1, addedAuraInstanceID);
	else
		table.insert(self.auraTooltipQueue, addedAuraInstanceID);
	end
end

function BuffFrameMixin:RemoveAuraForTooltip(removedAuraInstanceID)
	if self.auraTooltipQueue == nil or removedAuraInstanceID == nil then
		return;
	end
	if removedAuraInstanceID == self:GetNextAuraForTooltip() then
		BuffFrameTooltip:Hide();
		if self.auraTooltipTimer ~= nil then
			self.auraTooltipTimer:Cancel();
			self.auraTooltipTimer = nil;
		end
	end
	table.removevalue(self.auraTooltipQueue, removedAuraInstanceID);
end

function BuffFrameMixin:ClearAuraTooltipQueue()
	self.auraTooltipQueue = {};
	BuffFrameTooltip:Hide();

	if self.auraTooltipTimer then
		self.auraTooltipTimer:Cancel();
		self.auraTooltipTimer = nil;
	end
end

function BuffFrameMixin:ShouldProcessTooltipQueue()
	local function IsAuraFrame(frame, recurse)
		if not frame then
			return false;
		end

		if frame == self
			or (DebuffFrame and frame == DebuffFrame)
			or (ExternalDefensivesFrame and frame == ExternalDefensivesFrame)
		then
			return true;
		end

		return recurse and IsAuraFrame(frame:GetParent(), true) or false;
	end

	local function IsAnyAuraButtonFrame(frames)
		for _, frame in ipairs(frames) do
			-- Only consider aura buttons within the frames we care about
			if frame.auraType and IsAuraFrame(frame, true) then
				return true;
			end
		end
		return false;
	end

	return InputUtil.IsGamepadUIEnabled()
		and not IsAuraFrame(SmartNavigation:GetActiveFrame())
		and not IsAnyAuraButtonFrame(GetMouseFoci());
end

DebuffFrameMixin = { };

function DebuffFrameMixin:OnLoad()
	self.maxAuras = DEBUFF_MAX_DISPLAY;

	self:RegisterForTransitions();
end

function DebuffFrameMixin:Update() -- Override
	AuraFrameEditModeMixin.Update(self);

	if PlayerFrame.unit ~= self.unit then
		self:UpdatePrivateAuraAnchors(PlayerFrame.unit);
		self.unit = PlayerFrame.unit;
	end
end

function DebuffFrameMixin:UpdatePrivateAuraAnchors(unit)
	unit = unit or PlayerFrame.unit;
	local showDispelType = self.AuraContainer.showDispelType;
	for _, anchor in ipairs(self.PrivateAuraAnchors) do
		anchor:SetUnit(unit, showDispelType);
	end
end

function DebuffFrameMixin:UpdateAuraButtons()  -- Override
	AuraFrameEditModeMixin.UpdateAuraButtons(self);
	self:UpdateGridLayout();
end

function DebuffFrameMixin:UpdateAuras()
	AuraFrameEditModeMixin.UpdateAuras(self);

	self.deadlyDebuffInfo = {};

	AuraUtil.ForEachAura(PlayerFrame.unit, "HARMFUL", self.maxAuras, function(auraData)
		local index = #self.auraInfo + 1;
		-- TODO:: Rename usages in this file to match packed auraData names, then just use packed aura everywhere
		self.auraInfo[index] = {
			auraType = "Debuff",
			auraInstanceID = auraData.auraInstanceID,
			debuffType = auraData.dispelName,
			index = index,
			texture = auraData.icon,
			count = auraData.applications,
			duration = auraData.duration,
			expirationTime = auraData.expirationTime,
			timeMod = auraData.timeMod,
		};

		local deadlyDebuffInfo = C_Spell.GetDeadlyDebuffInfo and C_Spell.GetDeadlyDebuffInfo(auraData.spellId);
		if(deadlyDebuffInfo) then
			local deadlyDebuff = {
				auraType = "DeadlyDebuff",
				debuffType = auraData.dispelName,
				texture = auraData.icon,
				count = auraData.applications,
				duration = auraData.duration,
				expirationTime = auraData.expirationTime,
				timeMod = auraData.timeMod,
				spellID = auraData.spellId,
				soundKitID = deadlyDebuffInfo.soundKitID,
				auraInstanceID = auraData.auraInstanceID,
				warningText = deadlyDebuffInfo.warningText,
				priority = deadlyDebuffInfo.priority,
				criticalTimeRemainingMs = deadlyDebuffInfo.criticalTimeRemainingMs,
				criticalStacks = deadlyDebuffInfo.criticalStacks
			};
			table.insert(self.deadlyDebuffInfo, deadlyDebuff);
		end
	end, true);
	self:UpdateDeadlyDebuffs();
	local onUpdateScript = #self.deadlyDebuffInfo > 0 and self.UpdateDeadlyDebuffs or nil;
	self:SetScript("OnUpdate", onUpdateScript);
end

function DebuffFrameMixin:UpdateDeadlyDebuffs()
	local mostCriticalDebuffIndex = nil;

	local currentTime = GetTime();
	local function IsCritical(index)
		local info = self.deadlyDebuffInfo[index];

		if not info.criticalTimeRemainingMs and not info.criticalStacks then
			return true; -- No critical period specified is always critical
		end

		local hasValidDurationInfo = info.duration > 0 and info.expirationTime > 0;
		if hasValidDurationInfo then
			local criticalTimeS = info.criticalTimeRemainingMs and (info.criticalTimeRemainingMs / 1000);
			if criticalTimeS and criticalTimeS >= (info.expirationTime - currentTime) then
				return true;
			end
		end

		if info.criticalStacks and info.criticalStacks <= info.count then
			return true;
		end

		return false;
	end

	for i = 1, #self.deadlyDebuffInfo do
		if IsCritical(i) then
			if not mostCriticalDebuffIndex then
				mostCriticalDebuffIndex = i;
			else
				local timeRemaining1 = self.deadlyDebuffInfo[i].expirationTime - currentTime;
				local timeRemaining2 = self.deadlyDebuffInfo[mostCriticalDebuffIndex].expirationTime - currentTime;

				local priority1 = self.deadlyDebuffInfo[i].priority;
				local priority2 = self.deadlyDebuffInfo[mostCriticalDebuffIndex].priority;

				if priority1 < priority2 then
					mostCriticalDebuffIndex = i;
				elseif timeRemaining1 < timeRemaining2 then
					mostCriticalDebuffIndex = i;
				end
			end
		end
	end

	if mostCriticalDebuffIndex then
		DeadlyDebuffFrame:Setup(self.deadlyDebuffInfo[mostCriticalDebuffIndex]);
		RaidWarningUtil.UpdateCenterScreenAnchors();
	else
		DeadlyDebuffFrame:Hide();
	end
end

function DebuffFrameMixin:GetIconLimitSettingEnum()
	return Enum.EditModeAuraFrameSetting.IconLimitDebuffFrame;
end

function DebuffFrameMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetupGamepad, self));
end

function DebuffFrameMixin:SetupGamepad()
	self.footer = GamepadSharedUtility.CreatePromptedBindingFooter(GameTooltip, "DebuffFrameFooter");
	self.footer:AddStandardBackPrompt();
	self.footer:Finalize();
end

function DebuffFrameMixin:FocusGamepad()
	self.footer:ShowAndActivateBindings();
	SmartNavigation:RegisterCallback("HitTopEdge", BuffFrame.SetGamepadFocus, BuffFrame);
end

function DebuffFrameMixin:UnfocusGamepad()
	SmartNavigation:UnregisterCallback("HitTopEdge", BuffFrame);
	self:ClearGamepadFocus();
	self.footer:HideAndDeactivateBindings();
end

function DebuffFrameMixin:SmartNavigationCloseHandler()
	self:ClearGamepadFocus();
end

-- If you make changes to this, consider making the same changes to PrivateAuraMixin
AuraButtonMixin = { };

function AuraButtonMixin:OnLoad()
	self:RegisterForClicks("LeftButtonUp", "RightButtonUp");
	self:UpdateAuraType(nil);
	self:SetupDebuffBorderTexture();
end

function AuraButtonMixin:OnClick(button)
	if self.isExample then
		return;
	end

	if self.auraType == "Buff" then
		EventRegistry:TriggerEvent("BuffButton.OnClick", self, button);

		if button == "RightButton" then
			CancelUnitBuff(PlayerFrame.unit, self.buttonInfo.index, self:GetFilter());
		end
	elseif self.auraType == "Debuff" or self.auraType == "DeadlyDebuff" then
		EventRegistry:TriggerEvent("BuffButton.OnClick", self, button);
	elseif self.auraType == "TempEnchant" then
		if button == "RightButton" then
			if self.buttonInfo.OnCancel then
				self.buttonInfo.OnCancel();
			end
		end
	end
end

function AuraButtonMixin:OnEnter()
	if self.isExample then
		return;
	end

	if InputUtil.IsGamepadUIEnabled() and BuffFrame then
		BuffFrame:ClearAuraTooltipQueue();
	end

	if self.auraType == "TempEnchant" then
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT");
		GameTooltip:SetInventoryItem("player", self:GetID());
		return;
	end

	GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT");
	GameTooltip:SetFrameLevel(self:GetFrameLevel() + 2);

	if self.deadlyInstanceID then
		GameTooltip:SetUnitDebuffByAuraInstanceID(PlayerFrame.unit, self.deadlyInstanceID, self:GetFilter());
	elseif self.buttonInfo.auraInstanceID then
		GameTooltip:SetUnitAuraByAuraInstanceID(PlayerFrame.unit, self.buttonInfo.auraInstanceID);
	else
		GameTooltip:SetUnitAura(PlayerFrame.unit, self.buttonInfo.index, self:GetFilter());
	end
end

function AuraButtonMixin:OnLeave()
	if self.isExample then
		return;
	end

	GameTooltip:Hide();
end

function AuraButtonMixin:CalculateTimeLeft(elapsed)
	local expirationTime = self.buttonInfo.expirationTime or 0;
	local timeMod = self.buttonInfo.timeMod or 0;
	local timeLeft = expirationTime - GetTime();

	if timeMod > 0 then
		timeLeft = timeLeft / timeMod;
	end

	self.timeLeft = math.max(timeLeft, 0);
end

function AuraButtonMixin:OnUpdate(elapsed)
	if self.isExample then
		return;
	end

	if not self.buttonInfo then
		return;
	end

	if self.auraType == "TempEnchant" then
		-- Update duration
		if not PlayerFrame.unit or PlayerFrame.unit ~= "player" then
			self:Hide();
			return;
		end

		if GameTooltip:IsOwned(self) then
			self:OnEnter();
		end
	end

	-- Update the warning flash alpha.
	local containerFrame = self:GetParent();
	if (containerFrame and containerFrame.GetAuraWarningAlphaForDuration) then
		local auraWarningAlpha = containerFrame:GetAuraWarningAlphaForDuration(self.timeLeft);
		self:SetAlpha(auraWarningAlpha);
	end

	-- Update duration
	self:CalculateTimeLeft();
	securecall(self.UpdateDuration, self, self.timeLeft); -- Taint issue with SecondsToTimeAbbrev

	if SMALLER_AURA_DURATION_FONT_MIN_THRESHOLD then
		local aboveMinThreshold = self.timeLeft > SMALLER_AURA_DURATION_FONT_MIN_THRESHOLD;
		local belowMaxThreshold = not SMALLER_AURA_DURATION_FONT_MAX_THRESHOLD or self.timeLeft < SMALLER_AURA_DURATION_FONT_MAX_THRESHOLD;
		if aboveMinThreshold and belowMaxThreshold then
			self.Duration:SetFontObject(SMALLER_AURA_DURATION_FONT);
			self.Duration:SetPoint("TOP", self, "BOTTOM", 0, SMALLER_AURA_DURATION_OFFSET_Y);
		else
			self.Duration:SetFontObject(DEFAULT_AURA_DURATION_FONT);
			self.Duration:SetPoint("TOP", self, "BOTTOM");
		end
	end

	if GameTooltip:IsOwned(self) and not self:GetID() then
		if GameTooltip:IsOwned(self) then
			if self.deadlyInstanceID then
				GameTooltip:SetUnitDebuffByAuraInstanceID(PlayerFrame.unit, self.deadlyInstanceID, self:GetFilter());
			elseif self.buttonInfo.auraInstanceID then
				GameTooltip:SetUnitAuraByAuraInstanceID(PlayerFrame.unit, self.buttonInfo.auraInstanceID);
			else
				GameTooltip:SetUnitAura(PlayerFrame.unit, self.buttonInfo.index, self:GetFilter());
			end
		end
	end
end

function AuraButtonMixin:UpdateAuraType(auraType)
	self.auraType = auraType;

	self.Symbol:Hide();

	if self.auraType == "Buff" then
		self.DebuffBorder:Hide();
		self.TempEnchantBorder:Hide();
	elseif self.auraType == "Debuff" or self.auraType == "DeadlyDebuff" then
		-- reset to "None" by only passing the border region
		AuraUtil.SetAuraBorderAtlas(self.DebuffBorder);
		self.DebuffBorder:Show();
		self.TempEnchantBorder:Hide();
	elseif self.auraType == "TempEnchant" then
		self.DebuffBorder:Hide();
		self.TempEnchantBorder:Show();
	end
end

function AuraButtonMixin:GetFilter()
	if self.isExample then
		return nil;
	end

	if self.auraType == "Buff" or self.auraType == "TempEnchant" then
		return "HELPFUL";
	elseif self.auraType == "Debuff" or self.auraType == "DeadlyDebuff" then
		return "HARMFUL";
	end

	return nil;
end

function AuraButtonMixin:UpdateExpirationTime(buttonInfo)
	if self.isExample then
		return;
	end

	if buttonInfo.expirationTime and buttonInfo.expirationTime > 0 then
		self.Duration:SetShown(CVarCallbackRegistry:GetCVarValueBool("buffDurations"));

		local timeLeft = (buttonInfo.expirationTime - GetTime());
		if buttonInfo.timeMod and buttonInfo.timeMod > 0 then
			self.timeMod = buttonInfo.timeMod;
			timeLeft = timeLeft / buttonInfo.timeMod;
		end

		if not self.timeLeft then
			self.timeLeft = timeLeft;
			self:SetScript("OnUpdate", self.OnUpdate);
		else
			self.timeLeft = timeLeft;
		end
	else
		self.Duration:Hide();
		self:SetScript("OnUpdate", nil);
		self.timeLeft = nil;
		self:SetAlpha(1.0);
	end
end

function AuraButtonMixin:Update(buttonInfo)
	if self.isExample then
		return;
	end

	self:UpdateAuraType(buttonInfo.auraType);

	self.buttonInfo = buttonInfo;
	self.unit = PlayerFrame.unit;

	if self.auraType == "TempEnchant" then
		self.Icon:SetTexture(self.buttonInfo.texture);
		self:UpdateExpirationTime(buttonInfo);

		if buttonInfo.count > 1 then
			self.Count:SetText(buttonInfo.count);
			self.Count:Show();
		else
			self.Count:Hide();
		end

		return;
	end

	if self:GetFilter() == "HARMFUL" then
		local containerFrame = self:GetParent();
		AuraUtil.SetAuraBorderAtlas(self.DebuffBorder, buttonInfo.debuffType, containerFrame.showDispelType);
		AuraUtil.SetAuraSymbol(self.Symbol, buttonInfo.debuffType);
	end

	self:UpdateExpirationTime(buttonInfo);
	self.Icon:SetTexture(buttonInfo.texture);

	if buttonInfo.count > 1 then
		self.Count:SetText(buttonInfo.count);
		self.Count:Show();
	else
		self.Count:Hide();
	end

	local helpTipInfo = buttonInfo.helpTipInfo;
	if helpTipInfo and not GetCVarBitfield(helpTipInfo.cvarBitfield, helpTipInfo.bitfieldFlag) then
		HelpTip:Show(self, buttonInfo.helpTipInfo, self);
	end

	if GameTooltip:IsOwned(self) then
		if self.deadlyInstanceID then
			GameTooltip:SetUnitDebuffByAuraInstanceID(self.unit, self.deadlyInstanceID, self:GetFilter());
		elseif buttonInfo.auraInstanceID then
			GameTooltip:SetUnitAuraByAuraInstanceID(PlayerFrame.unit, buttonInfo.auraInstanceID);
		else
			GameTooltip:SetUnitAura(self.unit, buttonInfo.index, self:GetFilter());
		end
	end
end

function AuraButtonMixin:GetID()
	if self.isExample then
		return nil;
	end

	return self.buttonInfo.ID;
end

function AuraButtonMixin:UpdateDuration(timeLeft)
	if self.isExample then
		return;
	end

	local show = timeLeft and CVarCallbackRegistry:GetCVarValueBool("buffDurations");
	self.Duration:SetShown(show);

	if show then
		self.Duration:SetFormattedText(SecondsToTimeAbbrev(timeLeft));

		local color = (timeLeft < BUFF_DURATION_WARNING_TIME) and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR;
		self.Duration:SetVertexColor(color.r, color.g, color.b);
	end
end

function AuraButtonMixin:SetupDebuffBorderTexture()
	-- nothing by default
end

CollapseAndExpandButtonMixin = { };

function CollapseAndExpandButtonMixin:OnLoad()
	self.orientation = CollapseAndExpandButton_Orientation_Horizontal;
	self.expandDirection = CollapseAndExpandButton_ExpandDirection_Left;

	self:SetChecked(true);
	self:UpdateOrientation();
end

function CollapseAndExpandButtonMixin:OnClick()
	self:GetParent():SetBuffsExpandedState(self:GetChecked());
	self:UpdateOrientation();
end

function CollapseAndExpandButtonMixin:IsEnabled()
	-- Treat these options as mutually exclusive.
	return CVarCallbackRegistry:GetCVarValueBool("collapseExpandBuffs") and not CVarCallbackRegistry:GetCVarValueBool("consolidateBuffs");
end

function CollapseAndExpandButtonMixin:UpdateOrientation()
	local isChecked = self:GetChecked();
	local rotation;

	if self.orientation == CollapseAndExpandButton_Orientation_Horizontal then
		local leftRotation = math.pi;
		local rightRotation = 0;
		if self.expandDirection == CollapseAndExpandButton_ExpandDirection_Left then
			rotation = isChecked and leftRotation or rightRotation;
		else
			rotation = isChecked and rightRotation or leftRotation;
		end

		self:SetSize(15, 30);
	else
		local downRotation = 3 * math.pi / 2;
		local upRotation = math.pi / 2;
		if self.expandDirection == CollapseAndExpandButton_ExpandDirection_Down then
			rotation = isChecked and downRotation or upRotation;
		else
			rotation = isChecked and upRotation or downRotation;
		end

		self:SetSize(30, 15);
	end

	self:GetNormalTexture():SetRotation(rotation);
	self:GetHighlightTexture():SetRotation(rotation);
	self:GetPushedTexture():SetRotation(rotation);
end

DeadlyDebuffFrameMixin = {};

function DeadlyDebuffFrameMixin:OnShow()
	RaidWarningUtil.UpdateCenterScreenAnchors();
end

function DeadlyDebuffFrameMixin:OnHide()
	self.lastSpellID = nil;
	RaidWarningUtil.UpdateCenterScreenAnchors();
end

function DeadlyDebuffFrameMixin:Setup(deadlyDebuffInfo)
	self.Debuff.deadlyInstanceID = deadlyDebuffInfo.auraInstanceID;
	self.Debuff:Update(deadlyDebuffInfo);
	self.WarningText:SetText(deadlyDebuffInfo.warningText)

	if deadlyDebuffInfo.soundKitID and deadlyDebuffInfo.spellID ~= self.lastSpellID then
		PlaySound(deadlyDebuffInfo.soundKitID);
	end

	self.lastSpellID = deadlyDebuffInfo.spellID;

	self:Show();
end

BuffFramePrivateAuraAnchorMixin = {};

function BuffFramePrivateAuraAnchorMixin:SetUnit(unit, showDispelType)
	self.unit = unit; -- This is really just for debugging now.

	if self.anchorID then
		C_UnitAuras.RemovePrivateAuraAnchor(self.anchorID);
		self.anchorID = nil;
	end

	if unit then
		local iconAnchor =
		{
			point = "CENTER",
			relativeTo = self.Icon,
			relativePoint = "CENTER",
			offsetX = 0,
			offsetY = 0,
		};
		local durationAnchor =
		{
			point = "CENTER",
			relativeTo = self.Duration,
			relativePoint = "CENTER",
			offsetX = 0,
			offsetY = 0,
		};

		local privateAnchorArgs = {
			unitToken = unit,
			auraIndex = self.auraIndex,
			parent = self,
			showCooldownFrame = false,
			showCooldownEdge = false,
			showCountdownNumbers = false,
			showDispelIcon = showDispelType,
			isContainer = false,
			iconInfo =
			{
				iconAnchor = iconAnchor,
				iconWidth = self.Icon:GetWidth(),
				iconHeight = self.Icon:GetHeight(),
			},
			durationAnchor = durationAnchor;
		};

		self.anchorID = C_UnitAuras.AddPrivateAuraAnchor(privateAnchorArgs);
	end
end

ConsolidatedBuffsMixin = {};

function ConsolidatedBuffsMixin:OnLoad()
	self:UpdateAuraType("Buff");
	self.Icon:SetTexture("Interface\\Buttons\\BuffConsolidation");
	self.Icon:SetTexCoord(0.109375, 0.390625, 0.21875, 0.78125);

	self.consolidatedAuraCount = 0;
end

function ConsolidatedBuffsMixin:OnEnter()
	self.Tooltip.Auras:UpdateAuraButtons();
	self.Tooltip.Auras:UpdateGridLayout();
	self.Tooltip:Show();
end

function ConsolidatedBuffsMixin:OnHide()
	self.Tooltip:Hide();
end

function ConsolidatedBuffsMixin:UpdateConsolidatedAuraCount(numConsolidatedAuras)
	local prevShownStatus = self:ShouldShow();
	self.consolidatedAuraCount = numConsolidatedAuras;
	self.Count:SetText(self.consolidatedAuraCount);

	local newShownStatus = self:ShouldShow();
	self:SetShown(newShownStatus);

	-- Return whether our shown status has changed.
	return prevShownStatus ~= newShownStatus;
end

function ConsolidatedBuffsMixin:UpdateConsolidatedAuras(auraInfo)
	self.Tooltip.Auras.auraInfo = auraInfo;
	self.Tooltip:UpdateAurasAndLayout();
end

function ConsolidatedBuffsMixin:IsEnabled()
	return CVarCallbackRegistry:GetCVarValueBool("consolidateBuffs");
end

function ConsolidatedBuffsMixin:ShouldShow()
	return self:IsEnabled() and self.consolidatedAuraCount > 0;
end

ConsolidatedBuffsTooltipMixin = {};

function ConsolidatedBuffsTooltipMixin:OnLoad()
	TooltipBackdropTemplateMixin.TooltipBackdropOnLoad(self);

	self.Auras:SetScale(0.8);
	self.mouseOverMargin = 10; -- Extra margin for how far away the mouse has to move before we hide the tooltip.

	self:UpdateAurasAndLayout();
end

function ConsolidatedBuffsTooltipMixin:OnUpdate()
	if ( not self:IsMouseOver(self.mouseOverMargin, -self.mouseOverMargin, -self.mouseOverMargin, self.mouseOverMargin) and
		 not self:GetParent():IsMouseOver(self.mouseOverMargin, -self.mouseOverMargin, -self.mouseOverMargin, self.mouseOverMargin) ) then
		self:Hide();
	end
end

function ConsolidatedBuffsTooltipMixin:UpdateAurasAndLayout()
	self.Auras:Update();
	self:Layout(); -- Resize tooltip to auras.
end

ConsolidatedBuffsTooltipAurasMixin = {};

function ConsolidatedBuffsTooltipAurasMixin:OnLoad()
	self.AuraContainer:SetAddIconsToRight(true);
	self.AuraContainer:SetIconStride(5);
	self.AuraContainer:ClearAllPoints();
	self.AuraContainer:SetPoint("TOPLEFT");

	self.auraInfo = {};
end

function ConsolidatedBuffsTooltipAurasMixin:ShouldShowAura(potentialAuraInfo)
	-- For ConsolidatedBuffs, we only show auras that are flagged to be hidden/collapsed.
	return potentialAuraInfo.hideUnlessExpanded;
end

function ConsolidatedBuffsTooltipAurasMixin:Update()
	self:UpdateAuraButtons();
	self:UpdateGridLayout();
end

function ConsolidatedBuffsTooltipAurasMixin:UpdateAuraContainerAnchor()
	-- We can use default anchors since this is always within the tooltip,
	-- so this function doesn't have to do anything.
end
