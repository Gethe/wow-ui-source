StaticPopupDialogs["CONFIRM_BUY_OUTFIT_SLOT"] = {
	text = CONFIRM_BUY_OUTFIT_SLOT,
	button1 = YES,
	button2 = NO,
	OnAccept = function(_dialog, _data)
		-- Check if player can afford.
		local nextOutfitCost = C_TransmogOutfitInfo.GetNextOutfitCost();
		if GetMoney() < nextOutfitCost then
			UIErrorsFrame:AddMessage(ERR_TRANSMOG_OUTFIT_SLOT_CANNOT_AFFORD, RED_FONT_COLOR.r, RED_FONT_COLOR.g, RED_FONT_COLOR.b);
			return;
		end

		TransmogFrame.OutfitPopup.mode = IconSelectorPopupFrameModes.New;
		TransmogFrame.OutfitPopup:Show();
	end,
	OnShow = function(dialog, _data)
		local nextOutfitCost = C_TransmogOutfitInfo.GetNextOutfitCost();
		MoneyFrame_Update(dialog.MoneyFrame, nextOutfitCost);
	end,
	hasMoneyFrame = 1,
	timeout = 0,
	hideOnEscape = 1
};

StaticPopupDialogs["TRANSMOG_OUTFIT_INVALID_NAME"] = {
	text = TRANSMOG_OUTFIT_INVALID_NAME,
	button1 = OKAY,
	button2 = CANCEL,
	OnAccept = function(_dialog, data)
		TransmogFrame.OutfitPopup.mode = data.mode;
		TransmogFrame.OutfitPopup.outfitData = data.outfitData;
		TransmogFrame.OutfitPopup:Show();
	end,
	timeout = 0,
	hideOnEscape = 1
};

StaticPopupDialogs["TRANSMOG_PENDING_CHANGES"] = {
	text = TRANSMOG_PENDING_CHANGES,
	button1 = OKAY,
	button2 = CANCEL,
	OnAccept = function(_dialog, data)
		if data.confirmCallback then
			data.confirmCallback();
		end
	end,
	timeout = 0,
	hideOnEscape = 1
};

StaticPopupDialogs["CONFIRM_TRANSMOG_USABLE_DISCOUNT"] = {
	text = TRANSMOG_USABLE_DISCOUNT_CONFIRM,
	button1 = TRANSMOG_USABLE_DISCOUNT_CLAIM,
	button2 = TRANSMOG_USABLE_DISCOUNT_USE_GOLD,
	button3 = CANCEL,
	selectCallbackByIndex = true,
	OnButton1 = function()
		PlaySound(SOUNDKIT.UI_TRANSMOG_APPLY_V2);

		local useAvailableDiscount = true;
		C_TransmogOutfitInfo.CommitAndApplyAllPending(useAvailableDiscount);
	end,
	OnButton2 = function()
		PlaySound(SOUNDKIT.UI_TRANSMOG_APPLY_V2);

		local useAvailableDiscount = false;
		C_TransmogOutfitInfo.CommitAndApplyAllPending(useAvailableDiscount);
	end,
	OnButton3 = function()
	end,
	OnShow = function(dialog, _data)
		-- Disable 'Use Gold' button if player cannot afford.
		local cost, _modifierFlags = C_TransmogOutfitInfo.GetPendingTransmogCost();
		local canAfford = cost and cost <= GetMoney();
		dialog:GetButton2():SetEnabled(canAfford);
	end,
	timeout = 0,
	hideOnEscape = 1
};


TransmogFrameMixin = {
	DYNAMIC_EVENTS = {
		"TRANSMOG_OUTFITS_CHANGED",
		"TRANSMOG_DISPLAYED_OUTFIT_CHANGED",
		"VIEWED_TRANSMOG_OUTFIT_SLOT_REFRESH",
		"VIEWED_TRANSMOG_OUTFIT_SITUATIONS_CHANGED",
		"PLAYER_SPECIALIZATION_CHANGED",
		"DISPLAY_SIZE_CHANGED",
		"UI_SCALE_CHANGED"
	};
	STATIC_POPUPS = {
		"CONFIRM_BUY_OUTFIT_SLOT",
		"TRANSMOG_OUTFIT_INVALID_NAME",
		"TRANSMOG_PENDING_CHANGES",
		"CONFIRM_TRANSMOG_USABLE_DISCOUNT",
		"CONFIRM_DELETE_TRANSMOG_CUSTOM_SET",
		"TRANSMOG_CUSTOM_SET_NAME",
		"TRANSMOG_CUSTOM_SET_CONFIRM_OVERWRITE"
	};
	HELP_PLATE_INFO = {
		FramePos = { x = 0,	y = -21 },
		-- Base positions and sizes to reference, as the transmog frame uses the 'checkFit' UIPanel setting to adjust its scale.
		-- Actual positions and sizes set in RefreshHelpPlate.
		FrameSizeBase = { width = 1618, height = 861 },
		[1] = { ButtonPosBase = { x = 133, y = -328 }, HighLightBoxBase = { x = 3, y = -99, width = 308, height = 758 }, ToolTipDir = "DOWN", ToolTipText = TRANSMOG_HELP_1 },
		[2] = { ButtonPosBase = { x = 618, y = -328 }, HighLightBoxBase = { x = 315, y = -3, width = 651, height = 854 }, ToolTipDir = "DOWN", ToolTipText = TRANSMOG_HELP_2 },
		[3] = { ButtonPosBase = { x = 1269, y = -328 }, HighLightBoxBase = { x = 970, y = -3, width = 644, height = 854 }, ToolTipDir = "DOWN", ToolTipText = TRANSMOG_HELP_3 },
	};
};

local OUTFIT_FOCUS = "Outfit";
local CHARACTER_FOCUS = "Character";
local WARDROBE_FOCUS = "Wardrobe";
local GAMEPAD_ROTATION_SPEED = 300;
local GAMEPAD_ZOOM_SPEED = 10;

function TransmogFrameMixin:OnLoad()
	self:SetPortraitAtlasRaw("transmog-icon-ui");
	self:SetTitle(TRANSMOGRIFY);

	self.HelpPlateButton:SetScript("OnClick", function()
		if not HelpPlate.IsShowingHelpInfo(self.HELP_PLATE_INFO) then
			self:RefreshHelpPlate();
			HelpPlate.Show(self.HELP_PLATE_INFO, self, self.HelpPlateButton);
		else
			local userToggled = true;
			HelpPlate.Hide(userToggled);
		end
	end);

	self.OutfitCollection.MoneyFrame.TooltipOverlay:SetScript("OnEnter", function()
		local costModifierTooltip = self.OutfitCollection:GetCostModifierTooltip();
		if costModifierTooltip then
			GameTooltip:SetOwner(self.OutfitCollection.MoneyFrame.TooltipOverlay, "ANCHOR_RIGHT");
			GameTooltip:SetText(costModifierTooltip);
		end
	end);

	self.OutfitCollection.MoneyFrame.TooltipOverlay:SetScript("OnLeave", GameTooltip_Hide);

	self.WardrobeCollection.GetSelectedSlotCallback = GenerateClosure(self.CharacterPreview.GetSelectedSlotData, self.CharacterPreview);
	self.WardrobeCollection.GetCurrentTransmogInfoCallback = GenerateClosure(self.CharacterPreview.GetCurrentTransmogInfo, self.CharacterPreview);
	self.WardrobeCollection.GetItemTransmogInfoListCallback = GenerateClosure(self.CharacterPreview.GetItemTransmogInfoList, self.CharacterPreview);
	self.WardrobeCollection.GetSlotFrameCallback = GenerateClosure(self.CharacterPreview.GetSlotFrame, self.CharacterPreview);

	self:RegisterForTransitions();
end

function TransmogFrameMixin:OnShow()
	PlaySound(SOUNDKIT.UI_TRANSMOG_OPEN_WINDOW);

	FrameUtil.RegisterFrameForEvents(self, self.DYNAMIC_EVENTS);

	local selectActiveOutfit = true;
	self:RefreshOutfits(selectActiveOutfit);
	self:UpdateCostDisplay();
end

function TransmogFrameMixin:OnHide()
	PlaySound(SOUNDKIT.UI_TRANSMOG_CLOSE_WINDOW);

	FrameUtil.UnregisterFrameForEvents(self, self.DYNAMIC_EVENTS);

	-- Clean up any open dialogs.
	for _index, popup in ipairs(self.STATIC_POPUPS) do
		if StaticPopup_Visible(popup) then
			StaticPopup_Hide(popup);
		end
	end
	self.OutfitPopup:Hide();

	local userToggled = false;
	HelpPlate.Hide(userToggled);

	-- Reset any pending changes.
	C_TransmogOutfitInfo.ClearAllPendingTransmogs();
	C_TransmogOutfitInfo.ClearAllPendingSituations();

	C_PlayerInteractionManager.ClearInteraction(Enum.PlayerInteractionType.Transmogrifier);

	if InputUtil.IsGamepadUIEnabled() then
		self.currentFocus = nil;
	end
end

function TransmogFrameMixin:OnEvent(event, ...)
	if event == "TRANSMOG_OUTFITS_CHANGED" then
		local newOutfitID = ...;
		local selectActiveOutfit = false;
		self:RefreshOutfits(selectActiveOutfit);

		if newOutfitID then
			self.OutfitCollection:AnimateOutfitAdded(newOutfitID);
		end
	elseif event == "TRANSMOG_DISPLAYED_OUTFIT_CHANGED" then
		local selectActiveOutfit = false;
		self:RefreshOutfits(selectActiveOutfit);
	elseif event == "VIEWED_TRANSMOG_OUTFIT_SLOT_REFRESH" or event == "VIEWED_TRANSMOG_OUTFIT_SITUATIONS_CHANGED" then
		self:UpdateCostDisplay();
	elseif event == "PLAYER_SPECIALIZATION_CHANGED" then
		self:RefreshSlots();
	elseif event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED" then
		self:RefreshHelpPlate();
	end
end

function TransmogFrameMixin:RefreshOutfits(selectActiveOutfit)
	-- Build up the list of outfits.
	local dataProvider = CreateDataProvider();
	local outfitsInfo = C_TransmogOutfitInfo.GetOutfitsInfo();
	if outfitsInfo then
		for _index, outfitInfo in ipairs(outfitsInfo) do
			local onClickCallback = function()
				self.WardrobeCollection:SetToItemsTab();
			end;

			local onEditCallback = function()
				local popupData = {
					outfitID = outfitInfo.outfitID,
					name = outfitInfo.name,
					icon = outfitInfo.icon
				};

				self.OutfitPopup.mode = IconSelectorPopupFrameModes.Edit;
				self.OutfitPopup.outfitData = popupData;
				self.OutfitPopup:Show();

				HelpTip:HideAllSystem("TransmogOutfitCollection");
			end;

			local outfitData = {
				outfitID = outfitInfo.outfitID,
				name = outfitInfo.name,
				situationCategories = outfitInfo.situationCategories,
				icon = outfitInfo.icon,
				isEventOutfit = outfitInfo.isEventOutfit,
				onClickCallback = onClickCallback,
				onEditCallback = onEditCallback
			};

			dataProvider:Insert(outfitData);
		end
	end

	self.OutfitCollection:Refresh(dataProvider, selectActiveOutfit);
end

function TransmogFrameMixin:RefreshSlots()
	-- Some action was done that could have changed slot info (weapon options, enabled state, etc.). Refresh things to reflect any new state.
	local clearCurrentOptionInfo = false;
	self.CharacterPreview:RefreshSlotOptions(clearCurrentOptionInfo);
	self.CharacterPreview:RefreshSlots();

	-- Update collection in case the selected slot changed.
	self.WardrobeCollection:UpdateSlot(self.CharacterPreview:GetSelectedSlotData());
end

function TransmogFrameMixin:RefreshHelpPlate()
	local relativeScale = self:GetEffectiveScale() / HelpPlate.GetEffectiveScale();

	self.HELP_PLATE_INFO.FrameSize = {
		width = self.HELP_PLATE_INFO.FrameSizeBase.width * relativeScale,
		height = self.HELP_PLATE_INFO.FrameSizeBase.height * relativeScale
	};

	local function UpdateHelpPlateSection(helpPlate)
		helpPlate.ButtonPos = {
			x = helpPlate.ButtonPosBase.x * relativeScale,
			y = helpPlate.ButtonPosBase.y * relativeScale
		};
		helpPlate.HighLightBox = {
			x = helpPlate.HighLightBoxBase.x * relativeScale,
			y = helpPlate.HighLightBoxBase.y * relativeScale,
			width = helpPlate.HighLightBoxBase.width * relativeScale,
			height = helpPlate.HighLightBoxBase.height * relativeScale
		};
	end

	UpdateHelpPlateSection(self.HELP_PLATE_INFO[1]);
	UpdateHelpPlateSection(self.HELP_PLATE_INFO[2]);
	UpdateHelpPlateSection(self.HELP_PLATE_INFO[3]);

	if HelpPlate.IsShowingHelpInfo(self.HELP_PLATE_INFO) then
		HelpPlate.Show(self.HELP_PLATE_INFO, self, self.HelpPlateButton);
	end
end

function TransmogFrameMixin:UpdateCostDisplay()
	local cost, modifierFlags = C_TransmogOutfitInfo.GetPendingTransmogCost();
	SetMoneyFrameColorByFrame(self.OutfitCollection.MoneyFrame.Money, "white");

	local costModifierTooltip = nil;
	if modifierFlags then
		local auraModifier = FlagsUtil.IsSet(modifierFlags, Enum.TransmogOutfitCostModifiersApplied.AuraDiscountApplied);
		local outfitModifier = FlagsUtil.IsSet(modifierFlags, Enum.TransmogOutfitCostModifiersApplied.OutfitCostModifierApplied);
		local voidElfModifier = FlagsUtil.IsSet(modifierFlags, Enum.TransmogOutfitCostModifiersApplied.VoidRacialDiscountApplied);

		if auraModifier or outfitModifier or voidElfModifier then
			SetMoneyFrameColorByFrame(self.OutfitCollection.MoneyFrame.Money, "green");

			if cost == 0 then
				costModifierTooltip = TRANSMOG_COST_MODIFIER_TOOLTIP_FREE;
			end
		end

		if not costModifierTooltip then
			if auraModifier and outfitModifier and voidElfModifier then
				-- Uses aura + void elf text.
				costModifierTooltip = TRANSMOG_COST_MODIFIER_TOOLTIP_AURA_VOID_ELF;
			elseif auraModifier and outfitModifier then
				costModifierTooltip = TRANSMOG_COST_MODIFIER_TOOLTIP_AURA_OUTFIT;
			elseif auraModifier and voidElfModifier then
				costModifierTooltip = TRANSMOG_COST_MODIFIER_TOOLTIP_AURA_VOID_ELF;
			elseif outfitModifier and voidElfModifier then
				costModifierTooltip = TRANSMOG_COST_MODIFIER_TOOLTIP_OUTFIT_VOID_ELF;
			elseif auraModifier then
				costModifierTooltip = TRANSMOG_COST_MODIFIER_TOOLTIP_AURA;
			elseif outfitModifier then
				costModifierTooltip = TRANSMOG_COST_MODIFIER_TOOLTIP_OUTFIT;
			elseif voidElfModifier then
				costModifierTooltip = TRANSMOG_COST_MODIFIER_TOOLTIP_VOID_ELF;
			end
		end
	end
	self.OutfitCollection:SetCostModifierTooltip(costModifierTooltip);

	local canApply = false;
	local canClear = false;
	self.OutfitCollection:SetSaveOutfitDisabledTooltip(nil);
	if cost then
		canClear = true;

		local canAfford = cost <= GetMoney();
		canApply = canAfford or C_TransmogOutfitInfo.IsUsableDiscountAvailable();

		if not canAfford then
			SetMoneyFrameColorByFrame(self.OutfitCollection.MoneyFrame.Money, "red");
			self.OutfitCollection:SetSaveOutfitDisabledTooltip(TRANSMOG_SAVE_OUTFIT_CANNOT_AFFORD_TOOLTIP);
		end
	end

	-- Always show 0 copper.
	MoneyFrame_Update(self.OutfitCollection.MoneyFrame.Money, cost or 0, true);
	self.OutfitCollection.SaveOutfitButton:SetEnabled(canApply);
	self.CharacterPreview.ClearAllPendingButton:SetShown(canClear and InputUtil.IsMKBUIEnabled());

	if canApply and not C_TransmogOutfitInfo.IsUsableDiscountAvailable() then
		local offsetX = 10;
		local offsetY = 0;
		GlowEmitterFactory:Show(self.OutfitCollection.SaveOutfitButton, GlowEmitterMixin.Anims.NPE_RedButton_GreenGlow, offsetX, offsetY);
	else
		GlowEmitterFactory:Hide(self.OutfitCollection.SaveOutfitButton);
	end

	if InputUtil.IsGamepadUIEnabled() then
		self.outfitsFooter:Refresh();
		self.characterPreviewFooter:Refresh();
		self.wardrobeFooter:Refresh();
	end
end

function TransmogFrameMixin:SelectSlot(slotFrame, forceRefresh)
	-- Visually update selected slot
	self.CharacterPreview:UpdateSlot(slotFrame.slotData, forceRefresh);

	-- It is possible that when updating the character preview slot, we noticed slotFrame is no longer valid (is now disabled etc.) and have selected a new slot in that flow.
	-- Do not update the wardrobe collection with the now stale data in such case.
	local selectedSlotData = self.CharacterPreview:GetSelectedSlotData();
	if selectedSlotData ~= slotFrame.slotData then
		return;
	end

	-- Navigate to correct items in collection.
	self.WardrobeCollection:UpdateSlot(slotFrame.slotData, forceRefresh);
end

function TransmogFrameMixin:GetViewedOutfitIcons()
	return self.CharacterPreview:GetCurrentTransmogIcons();
end

function TransmogFrameMixin:ToggleSheathe()
	self.CharacterPreview:ToggleSheathe();
end

local INPUT_THRESHOLD = 0.5;
local STICK_RESET_THRESHOLD = 0.25;
function TransmogFrameMixin:NavigateSection(x, y, directionHandlers)
	self.waitingForStickReset = self.waitingForStickReset or false;

	if self.waitingForStickReset then
		if math.abs(x) <= STICK_RESET_THRESHOLD and math.abs(y) <= STICK_RESET_THRESHOLD then
			self.waitingForStickReset = false;
		else
			return;
		end
	end

	local directionHandler;
	if math.abs(x) >= math.abs(y) then
		if x >= INPUT_THRESHOLD then
			directionHandler = directionHandlers.right;
		elseif x <= -INPUT_THRESHOLD then
			directionHandler = directionHandlers.left;
		end
	else
		if y >= INPUT_THRESHOLD then
			directionHandler = directionHandlers.up;
		elseif y <= -INPUT_THRESHOLD then
			directionHandler = directionHandlers.down;
		end
	end

	if directionHandler then
		directionHandler();
		self.waitingForStickReset = true;
	end
end

local function IsDescendantOf(frame, ancestor)
	while frame do
		if frame == ancestor then
			return true;
		end

		frame = frame:GetParent();
	end

	return false;
end

function TransmogFrameMixin:GetNavigationSections()
	return {
		{ frame = self.OutfitCollection, focusKey = OUTFIT_FOCUS },
		{ frame = self.CharacterPreview, focusKey = CHARACTER_FOCUS },
		{ frame = self.WardrobeCollection, focusKey = WARDROBE_FOCUS },
	};
end

function TransmogFrameMixin:FocusSection(sectionIndex, isStickNavigation, direction)
	local sections = self:GetNavigationSections();
	local section = sections[sectionIndex];
	if not section or not section.frame:IsShown() then
		return;
	end

	local initialButton = self.returnSlotButton or section.frame:GetFirstButtonForSection(isStickNavigation, direction);
	if not initialButton then
		return;
	end

	self:ClearSectionBindings();

	self.currentFocus = section.focusKey;
	SmartNavigation:EnterFocusGroup(section.focusKey, nil, initialButton, nil);
	SmartNavigation:SelectButton(initialButton);
	self.returnSlotButton = nil;

	if section.focusKey == OUTFIT_FOCUS then
		self.outfitsFooter:ShowAndActivateBindings();
		local outfitList = self.OutfitCollection.OutfitList;
		SmartNavigation:SetScrollFrameForFrame(self, outfitList.ScrollBox);
		GamepadScrollBarHint:SetOwner(outfitList.ScrollBar.Track.Thumb, "CENTER");
		GamepadScrollBarHint:Show();
	elseif section.focusKey == CHARACTER_FOCUS then
		self.characterPreviewFooter:ShowAndActivateBindings();
		self.cameraFooter:ShowAndActivateBindings();
		GamepadMode.ActivateBindingGroup(self.cameraBindings);
	elseif section.focusKey == WARDROBE_FOCUS then
		self.wardrobeFooter:ShowAndActivateBindings();
		self.TabIndicators:Show();
		self:RefreshTabIndicators();
		self:SetWardrobePageIconsShown(true);
	end
end

function TransmogFrameMixin:UpdatePagedContentNavigation(pagedContent, tabID)
	local wardrobe = self.WardrobeCollection;
	local function NavigatePage(button, direction)
		if SmartNavigation:GetActiveFrame() ~= self or not self:IsWardrobeFocused()
			or TabSystemOwnerMixin.GetTab(wardrobe) ~= tabID then
			return;
		end

		local currentX, currentY = button:GetCenter();
		if not currentX or not currentY then
			return;
		end

		for _, otherButton in ipairs(pagedContent:GetFrames()) do
			local _, otherY = otherButton:GetCenter();
			if otherButton ~= button and otherButton:IsShown() and otherY then
				if direction == SMART_NAV_INPUT_DIRECTION.DOWN and otherY < currentY - 1 then
					return;
				elseif direction == SMART_NAV_INPUT_DIRECTION.UP and otherY > currentY + 1 then
					return;
				end
			end
		end

		local pagingControls = pagedContent.PagingControls;
		local currentPage = pagingControls:GetCurrentPage();
		local maxPages = pagingControls:GetMaxPages();
		if (direction == SMART_NAV_INPUT_DIRECTION.DOWN and currentPage >= maxPages)
			or (direction == SMART_NAV_INPUT_DIRECTION.UP and currentPage <= 1) then
			return;
		end

		if direction == SMART_NAV_INPUT_DIRECTION.DOWN then
			pagingControls:NextPage();
		else
			pagingControls:PreviousPage();
		end

		SmartNavigation:RefreshButtonGroups();

		-- Keep the horizontal position when possible
		local targetButton;
		local targetRowY;
		local targetButtonX;
		local targetFrames = pagedContent:GetFrames();
		for _, targetFrame in ipairs(targetFrames) do
			local targetX, targetY = targetFrame:GetCenter();
			if targetFrame:IsShown() and targetX and targetY then
				local isEdgeRow = not targetRowY
					or (direction == SMART_NAV_INPUT_DIRECTION.DOWN and targetY > targetRowY)
					or (direction == SMART_NAV_INPUT_DIRECTION.UP and targetY < targetRowY);
				if isEdgeRow then
					targetRowY = targetY;
					targetButton = targetFrame;
					targetButtonX = targetX;
				elseif targetY == targetRowY and math.abs(targetX - currentX) < math.abs(targetButtonX - currentX) then
					targetButton = targetFrame;
					targetButtonX = targetX;
				end
			end
		end

		if targetButton then
			SmartNavigation:SelectButton(targetButton);
		end

		return true;
	end

	for _, button in ipairs(pagedContent:GetFrames()) do
		SmartNavigation_AddJumpNavigationOverride(button, SMART_NAV_INPUT_DIRECTION.DOWN, function()
			return NavigatePage(button, SMART_NAV_INPUT_DIRECTION.DOWN);
		end);
		SmartNavigation_AddJumpNavigationOverride(button, SMART_NAV_INPUT_DIRECTION.UP, function()
			return NavigatePage(button, SMART_NAV_INPUT_DIRECTION.UP);
		end);
	end
end

function TransmogFrameMixin:NavigateHorizontalSection(direction, isStickNavigation)
	if SmartNavigation:GetActiveFrame() ~= self then
		return;
	end

	local currentButton = SmartNavigation:GetCurrentButton();
	if not currentButton then
		return;
	end

	local navigationSections = self:GetNavigationSections();
	local currentSectionIndex;
	for index, section in ipairs(navigationSections) do
		if IsDescendantOf(currentButton, section.frame) then
			currentSectionIndex = index;
			break;
		end
	end

	if not currentSectionIndex then
		return;
	end

	local sectionIndex = currentSectionIndex + direction;
	if sectionIndex < 1 or sectionIndex > #navigationSections then
		return;
	end
	
	self:FocusSection(sectionIndex, isStickNavigation, direction);
end

function TransmogFrameMixin:NavigateVerticalSection(direction)
	if SmartNavigation:GetActiveFrame() ~= self then
		return;
	end

	local currentButton = SmartNavigation:GetCurrentButton();
	if not currentButton then
		return;
	end

	local focusedSectionKey;
	for _, section in ipairs(self:GetNavigationSections()) do
		if IsDescendantOf(currentButton, section.frame) then
			focusedSectionKey = section.focusKey;
			break;
		end
	end

	if focusedSectionKey == OUTFIT_FOCUS then
		local outfitList = self.OutfitCollection.OutfitList.ScrollBox;
		local dataProvider = outfitList:GetDataProvider();
		local elementIndex = direction > 0 and 1 or dataProvider:GetSize();
		local elementData = dataProvider:Find(elementIndex);
		if not elementData then
			return;
		end

		local alignment = direction > 0 and ScrollBoxConstants.AlignBegin or ScrollBoxConstants.AlignEnd;
		outfitList:ScrollToElementData(elementData, alignment);
		RunNextFrame(function()
			if SmartNavigation:GetActiveFrame() ~= self or not self:IsOutfitFocused() then
				return;
			end

			local outfitFrame = outfitList:FindFrame(elementData);
			local outfitButton = outfitFrame and outfitFrame.OutfitButton;
			if outfitButton and outfitButton:IsShown() then
				SmartNavigation:SelectButton(outfitButton);
			end
		end);
		return;
	end

	-- Vertical paging only applies to the wardrobe grid tabs.
	if focusedSectionKey ~= WARDROBE_FOCUS then
		return;
	end

	local wardrobe = self.WardrobeCollection;
	local currentTab = TabSystemOwnerMixin.GetTab(wardrobe);
	local pagedContent;
	if currentTab == wardrobe.itemsTabID then
		pagedContent = wardrobe.TabContent.ItemsFrame.PagedContent;
	elseif currentTab == wardrobe.setsTabID then
		pagedContent = wardrobe.TabContent.SetsFrame.PagedContent;
	elseif currentTab == wardrobe.customSetsTabID then
		pagedContent = wardrobe.TabContent.CustomSetsFrame.PagedContent;
	else
		return;
	end

	local pagingControls = pagedContent.PagingControls;
	if direction > 0 then
		pagingControls:PreviousPage();
	else
		pagingControls:NextPage();
	end
end

function TransmogFrameMixin:NavigatePreviousSection(isStickNavigation)
	local direction = -1;
	self:NavigateHorizontalSection(direction, isStickNavigation);
end

function TransmogFrameMixin:NavigateNextSection(isStickNavigation)
	local direction = 1;
	self:NavigateHorizontalSection(direction, isStickNavigation);
end

function TransmogFrameMixin:NavigateUp()
	local direction = 1;
	self:NavigateVerticalSection(direction);
end

function TransmogFrameMixin:NavigateDown()
	local direction = -1;
	self:NavigateVerticalSection(direction);
end

function TransmogFrameMixin:SetUpNavigation()
	local TransmogFrameSectionHandlers = {
		left = function()
			self:NavigatePreviousSection(true);
		end,

		right = function()
			self:NavigateNextSection(true);
		end,

		up = function()
			self:NavigateUp();
		end,

		down = function()
			self:NavigateDown();
		end,
	};

	self.navigateTransmogFrameSection = GamepadMode.CreateBindingGroup("TransmogNavigateSection");
	self.navigateTransmogFrameSection:AddAxisBinding(GAMEPAD_STICK_LEFT,
		function(x, y)
			self:NavigateSection(x, y, TransmogFrameSectionHandlers);
		end
	);
end

function TransmogFrameMixin:SetUpTabbing()
	local wardrobe = self.WardrobeCollection;
	local tabs = {
		wardrobe:GetTabButton(wardrobe.itemsTabID),
		wardrobe:GetTabButton(wardrobe.setsTabID),
		wardrobe:GetTabButton(wardrobe.customSetsTabID),
		wardrobe:GetTabButton(wardrobe.situationsTabID),
	};
	self.TabIndicators:SetUpTabs(tabs);
end

function TransmogFrameMixin:RefreshTabIndicators()
	self.TabIndicators:UpdateTabVisibility();

	local currentTabID = self.WardrobeCollection:GetTab();
	local currentTabButton = self.WardrobeCollection:GetTabButton(currentTabID);
	local visibleIndex = tIndexOf(self.TabIndicators.visibleTabs, currentTabButton);
	if visibleIndex then
		self.TabIndicators:SetCurrentIndex(visibleIndex);
		self.TabIndicators:UpdateTabIndicators();
	end
end

function TransmogFrameMixin:SetWardrobePageIconsShown(show)
	self.WardrobeCollection.TabContent.ItemsFrame.PagedContent.PagingIcon:SetShown(show);
	self.WardrobeCollection.TabContent.SetsFrame.PagedContent.PagingIcon:SetShown(show);
	self.WardrobeCollection.TabContent.CustomSetsFrame.PagedContent.PagingIcon:SetShown(show);
end

function TransmogFrameMixin:SetUpCursorRotation()
	-- North facing cursor for bottom slots
	SmartNavigation_SetClampedCursorRotationForFrame(self.CharacterPreview.BottomSlots, 270);

	-- West facing cursor for right slots
	SmartNavigation_SetClampedCursorRotationForFrame(self.CharacterPreview.RightSlots, 180);
end

function TransmogFrameMixin:SetUpOutfitBindings()
	local function CanChangeNameOrIcon()
		if SmartNavigation:GetCurrentButtonContext() ~= "ButtonContext_TransmogOutfitButton" or C_TransmogOutfitInfo.InTransmogEvent() then
			return false;
		end

		local currentButton = SmartNavigation:GetCurrentButton();
		local element = currentButton and currentButton:GetParent();
		return element ~= nil and element.OpenEditPopup ~= nil;
	end

	local function ChangeNameOrIcon()
		if not CanChangeNameOrIcon() then
			return;
		end

		GamepadMode.FrameControlsManager:SuspendFrame();

		local currentButton = SmartNavigation:GetCurrentButton();
		local element = currentButton:GetParent();
		element:OpenEditPopup();
	end

	local function CanPurchaseSlot()
		return self.OutfitCollection.PurchaseOutfitButton:IsEnabled();
	end

	local function PurchaseSlot()
		if CanPurchaseSlot() then
			self.OutfitCollection.PurchaseOutfitButton:Click();
		end
	end

	local function CanUsePurchaseSlotBinding()
		return CanChangeNameOrIcon() or CanPurchaseSlot();
	end

	local function CanBindOutfit()
		return SmartNavigation:GetCurrentButtonContext() == "ButtonContext_TransmogOutfitButton";
	end

	local function BindOutfit()
		local currentButton = SmartNavigation:GetCurrentButton();
		if not currentButton or not CanBindOutfit() then
			return;
		end

		local outfitID;
		if currentButton == self.OutfitCollection.ShowEquippedGearSpellFrame.Button then
			outfitID = 0;
		else
			local element = currentButton:GetParent();
			local elementData = element and element:GetElementData();
			outfitID = elementData and elementData.outfitID;
		end
		
		if outfitID then
			GamepadMode.FrameControlsManager:SuspendFrame();
			GamepadActionBarEditFrame:BindOutfit(outfitID);
		end
	end

	local function CanSaveOutfit()
		return self.OutfitCollection.SaveOutfitButton:IsEnabled();
	end

	local function SaveOutfit()
		if CanSaveOutfit() then
			self.OutfitCollection.SaveOutfitButton:Click();
		end
	end

	local function CanUseOutfitBinding()
		return CanBindOutfit() or CanSaveOutfit();
	end

	local holdTime = 0.5;
	local function ToggleOutfitLock()
		local currentButton = SmartNavigation:GetCurrentButton();
		if not currentButton then
			return;
		end

		if currentButton == self.OutfitCollection.ShowEquippedGearSpellFrame.Button then
			if currentButton:IsShown() and currentButton:IsEnabled() then
				currentButton:Click("RightButton");
			end
			return;
		end

		local outfitFrame = currentButton:GetParent();
		local outfitIcon = outfitFrame and outfitFrame.OutfitIcon;
		if outfitIcon and outfitIcon:IsShown() and outfitIcon:IsEnabled() then
			outfitIcon:Click("RightButton");
		end
	end

	local toggleOutfitLock = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_BOTTOM, holdTime,
		GenerateClosure(SmartNavigation.Click, SmartNavigation), ToggleOutfitLock, FRAME_ACTION_TOGGLE_OUTFIT_LOCK);
	toggleOutfitLock:AddButtonContext("ButtonContext_TransmogOutfitButton");
	toggleOutfitLock:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);

	local purchaseSlot = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_TOP, holdTime, nil, nil, TRANSMOG_PURCHASE_OUTFIT_SLOT);
	purchaseSlot:AddCondition(CanPurchaseSlot);

	local purchaseSlotIcon = GamepadMode.AddGamepadIconToButton(self.OutfitCollection.PurchaseOutfitButton, GAMEPAD_FACE_TOP, { isHoldAction = true, });
	local purchaseSlotIconBinding = purchaseSlot:AddCustomPromptBinding({
		conditions = { CanUsePurchaseSlotBinding },
		frame = purchaseSlotIcon,
	});
	purchaseSlot:AddCustomPromptHoldFunction(purchaseSlotIconBinding, {
		holdTime = holdTime,
		onTap = ChangeNameOrIcon,
		onHeld = PurchaseSlot,
	});

	local changeNameOrIconAction = GamepadSharedUtility.CreateExtensiblePromptedBinding(GAMEPAD_FACE_TOP, "ChangeNameOrIcon");
	changeNameOrIconAction:AddFooterBinding({
		label = TRANSMOG_EDIT_OUTFIT_SLOT,
		buttonContexts = { "ButtonContext_TransmogOutfitButton" },
		conditions = { CanChangeNameOrIcon },
	});

	local saveOutfit = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_LEFT, holdTime, nil, nil, TRANSMOG_SAVE_OUTFIT);
	saveOutfit:AddCondition(CanSaveOutfit);

	local saveOutfitIcon = GamepadMode.AddGamepadIconToButton(self.OutfitCollection.SaveOutfitButton, GAMEPAD_FACE_LEFT, { isHoldAction = true });
	local saveOutfitIconBinding = saveOutfit:AddCustomPromptBinding({
		conditions = { CanUseOutfitBinding },
		frame = saveOutfitIcon,
	});
	saveOutfit:AddCustomPromptHoldFunction(saveOutfitIconBinding, {
		holdTime = holdTime,
		onTap = BindOutfit,
		onHeld = SaveOutfit,
	});

	local bindPrompt = GamepadSharedUtility.CreateExtensiblePromptedBinding(GAMEPAD_FACE_LEFT, "BindOutfitPrompt");
	bindPrompt:AddFooterBinding({
		label = CONTEXT_ACTION_LABEL_BIND_TO_GAMEPAD_ACTION_BAR,
		buttonContexts = { "ButtonContext_TransmogOutfitButton" },
	});

	self.outfitsFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self, "TransmogOutfitsFooter");
	self.outfitsFooter:AddStandardBackPrompt(FRAME_ACTION_CLOSE);
	self.outfitsFooter:AddStandardSelectPrompt();
	self.outfitsFooter:AddPromptedBinding(toggleOutfitLock);
	self.outfitsFooter:AddPromptedBinding(changeNameOrIconAction);
	self.outfitsFooter:AddPromptedBinding(saveOutfit);
	self.outfitsFooter:AddPromptedBinding(bindPrompt);
	self.outfitsFooter:AddPromptedBinding(purchaseSlot);
	self.outfitsFooter:Finalize();
end

function TransmogFrameMixin:SetUpCharacterPreviewBindings()
	local function OpenSlotSettings()
		local currentButton = SmartNavigation:GetCurrentButton();

		if currentButton and currentButton.FlyoutDropdown then
			currentButton.FlyoutDropdown:OpenMenu();
		end
	end

	local function CanOpenSlotSettings()
		local currentButton = SmartNavigation:GetCurrentButton();
		return currentButton and currentButton.FlyoutDropdown and currentButton.FlyoutDropdown:IsShown();
	end

	local function UndoSlotChanges()
		local currentButton = SmartNavigation:GetCurrentButton();
		if not currentButton then
			return;
		end

		currentButton:OnClick("RightButton");
	end

	local function CanUndoSlotChanges()
		local currentButton = SmartNavigation:GetCurrentButton();
		local outfitSlotInfo = currentButton:GetSlotInfo();

		return outfitSlotInfo and outfitSlotInfo.hasPending;
	end

	local function UndoAllChanges()
		self.CharacterPreview.ClearAllPendingButton:Click();
	end

	local function CanUndoAllChanges()
		local cost = C_TransmogOutfitInfo.GetPendingTransmogCost();
		return cost and cost > 0;
	end

	local function CanSaveOutfit()
		return self.OutfitCollection.SaveOutfitButton:IsEnabled();
	end

	local function SaveOutfit()
		if CanSaveOutfit() then
			self.OutfitCollection.SaveOutfitButton:Click();
		end
	end

	local function CanUseSaveorSettingsBinding()
		return CanOpenSlotSettings() or CanSaveOutfit();
	end

	local function Select()
		local currentButton = SmartNavigation:GetCurrentButton();
		if not currentButton then
			return;
		end

		-- Focus Wardrobe section and select currently assigned appearance for slot
		if currentButton.buttonContext == "ButtonContext_TransmogAppearanceSlot" then
			currentButton:OnSelect();
			self:NavigateNextSection(false);

			local itemsFrame = self.WardrobeCollection.TabContent.ItemsFrame;
			local slotInfo = currentButton:GetSlotInfo();
			local targetButton;
			if slotInfo then
				if slotInfo.displayType == Enum.TransmogOutfitDisplayType.Unassigned then
					targetButton = itemsFrame.DisplayTypes.DisplayTypeUnassignedButton;
				elseif slotInfo.displayType == Enum.TransmogOutfitDisplayType.Equipped then
					targetButton = itemsFrame.DisplayTypes.DisplayTypeEquippedButton;
				else
					targetButton = itemsFrame:PageToTransmogID(slotInfo.transmogID);
				end
			end

			if targetButton and targetButton:IsShown() then
				SmartNavigation:RefreshButtonGroups();
				SmartNavigation:SelectButton(targetButton);
			end
			self.returnSlotButton = currentButton;
			self.wardrobeFooter:Refresh();
			return;
		end

		currentButton:Click();
	end

	local holdTime = 0.5;
	local undoAllChanges = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_TOP, holdTime, UndoSlotChanges, UndoAllChanges, TRANSMOGRIFY_CLEAR_ALL_PENDING);
	undoAllChanges:AddCondition(CanUndoAllChanges);
	undoAllChanges:AddButtonContext("ButtonContext_TransmogAppearanceSlot");

	local undoSlotChanges = GamepadSharedUtility.CreateExtensiblePromptedBinding(GAMEPAD_FACE_TOP, "UndoSlotChanges");
	undoSlotChanges:AddFooterBinding({
		label = RESET,
		buttonContexts = { "ButtonContext_TransmogAppearanceSlot" },
		conditions = { CanUndoSlotChanges },
	});

	local saveOutfit = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_LEFT, holdTime, nil, nil, TRANSMOG_SAVE_OUTFIT);
	saveOutfit:AddCondition(CanSaveOutfit);

	local saveOutfitIcon = GamepadMode.AddGamepadIconToButton(self.OutfitCollection.SaveOutfitButton, GAMEPAD_FACE_LEFT, { isHoldAction = true });
	local saveOutfitIconBinding = saveOutfit:AddCustomPromptBinding({
		conditions = { CanUseSaveorSettingsBinding },
		frame = saveOutfitIcon,
	});
	saveOutfit:AddCustomPromptHoldFunction(saveOutfitIconBinding, {
		holdTime = holdTime,
		onTap = OpenSlotSettings,
		onHeld = SaveOutfit,
	});

	local slotSettings = GamepadSharedUtility.CreateExtensiblePromptedBinding(GAMEPAD_FACE_LEFT, "SlotSettingsPrompt");
	slotSettings:AddFooterBinding({
		label = SETTINGS,
		conditions = { CanOpenSlotSettings },
	});

	local select = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_BOTTOM, Select, ACTION_LABEL_SELECT);

	self.characterPreviewFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self, "TransmogCharacterPreviewFooter");
	self.characterPreviewFooter:AddStandardBackPrompt(FRAME_ACTION_CLOSE);
	self.characterPreviewFooter:AddPromptedBinding(select);
	self.characterPreviewFooter:AddPromptedBinding(saveOutfit);
	self.characterPreviewFooter:AddPromptedBinding(slotSettings);
	self.characterPreviewFooter:AddPromptedBinding(undoAllChanges);
	self.characterPreviewFooter:AddPromptedBinding(undoSlotChanges);

	local footerAnchor = CreateAnchor("TOPLEFT", self.CharacterPreview, "BOTTOMLEFT");
	self.characterPreviewFooter:SetCustomAnchor(footerAnchor);
	self.characterPreviewFooter:Finalize();
end

function TransmogFrameMixin:SetUpWardrobeBindings()
	local function CanUndoAllChanges()
		local cost = C_TransmogOutfitInfo.GetPendingTransmogCost();
		return cost and cost > 0;
	end

	local function CanOpenMoreMenu()
		local currentTab = TabSystemOwnerMixin.GetTab(self.WardrobeCollection);
		if currentTab == self.WardrobeCollection.situationsTabID then
			return false;
		end

		local buttonContext = SmartNavigation:GetCurrentButtonContext();
		return buttonContext == "ButtonContext_TransmogItemModel" or buttonContext == "ButtonContext_TransmogSetModel";
	end

	local function OpenMoreMenu()
		if not CanOpenMoreMenu() then
			return;
		end

		local currentButton = SmartNavigation:GetCurrentButton();
		currentButton:OnMouseUp("RightButton");
	end

	local function CanUndoSituationChanges()
		return TabSystemOwnerMixin.GetTab(self.WardrobeCollection) == self.WardrobeCollection.situationsTabID
			and C_TransmogOutfitInfo.HasPendingOutfitSituations();
	end

	local function CanUndo()
		local currentTab = TabSystemOwnerMixin.GetTab(self.WardrobeCollection);
		if currentTab == self.WardrobeCollection.situationsTabID then
			return CanUndoSituationChanges();
		end

		return CanUndoAllChanges();
	end

	local function CanUseTopFaceBinding()
		return CanOpenMoreMenu() or CanUndo();
	end

	local function UndoAllChanges()
		if not CanUndo() then
			return;
		end

		local currentTab = TabSystemOwnerMixin.GetTab(self.WardrobeCollection);
		if currentTab == self.WardrobeCollection.situationsTabID then
			self.WardrobeCollection.TabContent.SituationsFrame.UndoButton:Click();
			return;
		end

		if CanUndoAllChanges() then
			self.CharacterPreview.ClearAllPendingButton:Click();
		end
	end

	local function CanSaveOutfit()
		local currentTab = TabSystemOwnerMixin.GetTab(self.WardrobeCollection);
		if currentTab == self.WardrobeCollection.situationsTabID then
			return false;
		end

		return self.OutfitCollection.SaveOutfitButton:IsEnabled();
	end

	local function SaveOutfit()
		if CanSaveOutfit() then
			self.OutfitCollection.SaveOutfitButton:Click();
		end
	end

	local function Back()
		if self.returnSlotButton then
			self:NavigatePreviousSection(false);
			return;
		end

		self.CloseButton:Click();
	end

	local function CanApplySituationChanges()
		local applyButton = self.WardrobeCollection.TabContent.SituationsFrame.ApplyButton;
		return TabSystemOwnerMixin.GetTab(self.WardrobeCollection) == self.WardrobeCollection.situationsTabID
			and applyButton:IsShown() and applyButton:IsEnabled();
	end

	local function ApplySituationChanges()
		if CanApplySituationChanges() then
			self.WardrobeCollection.TabContent.SituationsFrame.ApplyButton:Click();
		end
	end

	local function OpenFilterDropdown()
		self.WardrobeCollection.TabContent.ItemsFrame.FilterButton:OpenMenu();
	end

	local holdTime = 0.5;
	local undoAllChanges = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_TOP, holdTime, nil, nil, TRANSMOGRIFY_CLEAR_ALL_PENDING);
	undoAllChanges:AddCondition(CanUndo);
	undoAllChanges:SetLabelFunction(function()
		if TabSystemOwnerMixin.GetTab(self.WardrobeCollection) == self.WardrobeCollection.situationsTabID then
			return TRANSMOG_SITUATIONS_UNDO;
		end

		return TRANSMOGRIFY_CLEAR_ALL_PENDING;
	end);

	local undoAllChangesIconBinding = undoAllChanges:AddCustomPromptBinding({
		frame = self.WardrobeCollection.TabContent.SituationsFrame.GamepadUndoButton,
		conditions = { CanUseTopFaceBinding },
		-- Input eligibility is shared, but this icon belongs only to situation undo.
		visibilityType = function()
			return CanUndoSituationChanges() and PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE
				or PromptedBindingMixin.VISIBILITY_TYPE.NEVER;
		end,
	});
	undoAllChanges:AddCustomPromptHoldFunction(undoAllChangesIconBinding, {
		holdTime = holdTime,
		onTap = OpenMoreMenu,
		onHeld = UndoAllChanges,
	});

	local moreAction = GamepadSharedUtility.CreateExtensiblePromptedBinding(GAMEPAD_FACE_TOP, "MoreAction");
	moreAction:AddFooterBinding({
		label = CONTEXT_ACTION_LABEL_MORE_ACTIONS,
		buttonContexts = { "ButtonContext_TransmogItemModel", "ButtonContext_TransmogSetModel" },
		conditions = { CanOpenMoreMenu },
		visibilityType = PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE,
	});

	local saveOutfit = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_LEFT, holdTime, nil, nil, TRANSMOG_SAVE_OUTFIT);
	saveOutfit:AddCondition(CanSaveOutfit);
	saveOutfit:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);

	local saveOutfitIcon = GamepadMode.AddGamepadIconToButton(self.OutfitCollection.SaveOutfitButton, GAMEPAD_FACE_LEFT, { isHoldAction = true });
	local saveOutfitIconBinding = saveOutfit:AddCustomPromptBinding({
		conditions = { CanSaveOutfit },
		frame = saveOutfitIcon,
		visibilityType = PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE,
	});
	saveOutfit:AddCustomPromptHoldFunction(saveOutfitIconBinding, {
		holdTime = holdTime,
		onHeld = SaveOutfit,
	});

	local applySituationChanges = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_LEFT, ApplySituationChanges, TRANSMOG_SITUATIONS_APPLY, "ApplySituationChanges");
	applySituationChanges:AddFooterBinding({
		label = TRANSMOG_SITUATIONS_APPLY,
		conditions = { CanApplySituationChanges },
		visibilityType = PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE,
	});

	local applySituationChangesIcon = GamepadMode.AddGamepadIconToButton(self.WardrobeCollection.TabContent.SituationsFrame.ApplyButton, GAMEPAD_FACE_LEFT);
	applySituationChanges:AddCustomPromptBinding({
		conditions = { CanApplySituationChanges },
		frame = applySituationChangesIcon,
		visibilityType = PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE,
	});

	local back = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_RIGHT, Back);
	back:SetLabelFunction(function()
		if self.returnSlotButton then
			return FRAME_ACTION_BACK;
		end

		return FRAME_ACTION_CLOSE;
	end);

	local openDropdown = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_MENU_RIGHT, OpenFilterDropdown,  nil);
	openDropdown:SetCustomPromptFrame(self.WardrobeCollection.TabContent.ItemsFrame.DropdownIcon);

	local focusSearch = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_MENU_LEFT, function() self.WardrobeCollection.TabContent.ItemsFrame.SearchBox:SetFocus(); end,  nil);
	focusSearch:SetCustomPromptFrame(self.WardrobeCollection.TabContent.ItemsFrame.SearchBoxIcon);

	self.wardrobeFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self, "TransmogWardrobeFooter");
	self.wardrobeFooter:AddStandardSelectPrompt();
	self.wardrobeFooter:AddPromptedBinding(back);
	self.wardrobeFooter:AddPromptedBinding(undoAllChanges);
	self.wardrobeFooter:AddPromptedBinding(moreAction);
	self.wardrobeFooter:AddPromptedBinding(saveOutfit);
	self.wardrobeFooter:AddPromptedBinding(applySituationChanges);
	self.wardrobeFooter:AddPromptedBinding(openDropdown);
	self.wardrobeFooter:AddPromptedBinding(focusSearch);
	self.wardrobeFooter:SetAlignmentType(PromptedBindingFooterMixin.ALIGNMENT_TYPE.RIGHT);
	self.wardrobeFooter:Finalize();
end

function TransmogFrameMixin:SetUpCameraBindings()
	local function Reset()
		self.CharacterPreview.ModelScene:Reset();
	end

	self.cameraBindings = GamepadMode.CreateBindingGroup("CameraBindings");
	self.cameraBindings:AddAxisBinding(GAMEPAD_STICK_RIGHT, GenerateClosure(self.CharacterPreview.SetZoomAndRotateSpeeds, self.CharacterPreview));
	self.cameraBindings:AddFunctionBinding(GAMEPAD_STICK_RIGHT_PRESS, Reset);

	local rotateCamera = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_RIGHT_HORIZONTAL, nil, ACTION_LABEL_ROTATE);
	local zoomCamera = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_RIGHT_VERTICAL, nil, FRAME_ACTION_ZOOM);
	local resetCamera = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_RIGHT_PRESS, nil, RESET_CAMERA);	

	self.cameraFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self, "TransmogCameraFooter");
	self.cameraFooter:AddPromptedBinding(rotateCamera);
	self.cameraFooter:AddPromptedBinding(zoomCamera);
	self.cameraFooter:AddPromptedBinding(resetCamera);

	local footerAnchor = CreateAnchor("TOPRIGHT", self.CharacterPreview, "TOPRIGHT", -20, -5);
	self.cameraFooter:SetCustomAnchor(footerAnchor);
	self.cameraFooter:SetBackgroundArtHidden(true);
	self.cameraFooter:Finalize();
end

function TransmogFrameMixin:SetUpSearch()
	local searchBox = self.WardrobeCollection.TabContent.ItemsFrame.SearchBox;

	local function ClearText()
		searchBox:SetText("");
		searchBox:SetFocus();
	end

	local function HasText()
		return searchBox:GetText() ~= "";
	end

	local function Back()
		searchBox:ClearFocus();
	end

	local clear = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_LEFT, ClearText, NARRATION_OBJECT_CLEAR_BUTTON);
	clear:AddCondition(HasText);

	local back = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_RIGHT, Back, BACK);

	local unfocusSearch = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_MENU_LEFT, Back, nil);
	unfocusSearch:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.NEVER);

	local search = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_BOTTOM, Back, SEARCH);
	search:AddCondition(HasText);

	local searchBoxFooter = GamepadSharedUtility.CreatePromptedBindingFooter(searchBox, "TransmogSearchBoxFooter");
	searchBoxFooter:AddPromptedBinding(search);
	searchBoxFooter:AddPromptedBinding(clear);
	searchBoxFooter:AddPromptedBinding(back);
	searchBoxFooter:AddPromptedBinding(unfocusSearch);
	searchBoxFooter:Finalize();
	searchBoxFooter.inputLegend:SetFrameStrata("HIGH");

	local function OnSearchBoxFocusGained()
		GamepadMode.FrameControlsManager:SuspendFrame();
		GamepadMode.FrameControlsManager:FrameShown(searchBox);
		searchBoxFooter:ShowAndActivateBindings();
	end

	local function OnSearchBoxFocusLost()
		searchBoxFooter:HideAndDeactivateBindings();
		GamepadMode.FrameControlsManager:FrameHidden(searchBox);
		GamepadMode.FrameControlsManager:UnsuspendFrame();
	end

	local function OnTextChanged()
		searchBoxFooter:Refresh();
	end

	SmartNavigation_MarkFrameIgnored(searchBox.clearButton);
	searchBox:HookScript("OnEditFocusGained", OnSearchBoxFocusGained);
	searchBox:HookScript("OnEditFocusLost", OnSearchBoxFocusLost);
	searchBox:HookScript("OnTextChanged", OnTextChanged);
end

function TransmogFrameMixin:SetUpGamepad()
	self.currentFocus = nil;
	for _, section in ipairs(self:GetNavigationSections()) do
		SmartNavigation_MarkFrameSubSection(section.frame, section.focusKey);
	end

	local function RegisterPagedContentNavigation(pagedContent, tabID)
		pagedContent:RegisterCallback(PagedContentFrameBaseMixin.Event.OnUpdate, function()
			self:UpdatePagedContentNavigation(pagedContent, tabID);
			SmartNavigation:RefreshButtonGroups();
		end, self);
		self:UpdatePagedContentNavigation(pagedContent, tabID);
	end

	RegisterPagedContentNavigation(self.WardrobeCollection.TabContent.ItemsFrame.PagedContent, self.WardrobeCollection.itemsTabID);
	RegisterPagedContentNavigation(self.WardrobeCollection.TabContent.CustomSetsFrame.PagedContent, self.WardrobeCollection.customSetsTabID);

	self:SetUpOutfitBindings();
	self:SetUpCharacterPreviewBindings();
	self:SetUpCameraBindings();
	self:SetUpWardrobeBindings();

	self:SetUpNavigation();
	self:SetUpTabbing();
	self:SetUpCursorRotation();
	self:SetUpSearch();
end

function TransmogFrameMixin:FocusOutfit()
	local sectionIndex = 1;
	self:FocusSection(sectionIndex);
end

function TransmogFrameMixin:FocusCharacter()
	local sectionIndex = 2;
	self:FocusSection(sectionIndex);
end

function TransmogFrameMixin:FocusWardrobe()
	local sectionIndex = 3;
	self:FocusSection(sectionIndex);
end

function TransmogFrameMixin:IsOutfitFocused()
	return self.currentFocus == OUTFIT_FOCUS;
end

function TransmogFrameMixin:IsCharacterFocused()
	return self.currentFocus == CHARACTER_FOCUS;
end

function TransmogFrameMixin:IsWardrobeFocused()
	return self.currentFocus == WARDROBE_FOCUS;
end

function TransmogFrameMixin:ClearSectionBindings()
	self.outfitsFooter:HideAndDeactivateBindings();
	self.characterPreviewFooter:HideAndDeactivateBindings();
	self.cameraFooter:HideAndDeactivateBindings();
	self.wardrobeFooter:HideAndDeactivateBindings();
	GamepadMode.DeactivateBindingGroup(self.cameraBindings);
	self.CharacterPreview:SetZoomAndRotateSpeeds(0, 0);

	GamepadScrollBarHint:Hide();
	SmartNavigation:SetScrollFrameForFrame(self, nil);
	self.TabIndicators:Hide();
	self:SetWardrobePageIconsShown(false);
end

function TransmogFrameMixin:ClearBindings()
	self:ClearSectionBindings();
	GamepadMode.DeactivateBindingGroup(self.navigateTransmogFrameSection);

	SmartNavigation:UnregisterCallback("HitRightEdge", self);
	SmartNavigation:UnregisterCallback("HitLeftEdge", self);
end

function TransmogFrameMixin:FocusGamepad()
	GamepadMode.ActivateBindingGroup(self.navigateTransmogFrameSection);
	SmartNavigation:RegisterCallback("HitLeftEdge", self.NavigatePreviousSection, self, false);
	SmartNavigation:RegisterCallback("HitRightEdge", self.NavigateNextSection, self, false);
	self.waitingForStickReset = false;

	local sectionIndexToRestore;
	for sectionIndex, section in ipairs(self:GetNavigationSections()) do
		if section.focusKey == self.currentFocus then
			sectionIndexToRestore = sectionIndex;
			break;
		end
	end

	if sectionIndexToRestore then
		self:FocusSection(sectionIndexToRestore);
	else
		self:FocusOutfit();
	end
end

function TransmogFrameMixin:UnfocusGamepad()
	self:ClearBindings();
end

function TransmogFrameMixin:SetUpPagingArt(tabContentFrame)
	local pagingControls = tabContentFrame.PagedContent.PagingControls;
	local prevPageButton = pagingControls.PrevPageButton;
	local nextPageButton = pagingControls.NextPageButton;

	pagingControls:ClearAllPoints();
	pagingControls:SetPoint("BOTTOMRIGHT", tabContentFrame.PagedContent, "BOTTOMRIGHT", 0, 5);

	prevPageButton:SetNormalAtlas("ui-journeys-delve-arrow-big-left");
	prevPageButton:SetHighlightAtlas("ui-journeys-delve-arrow-big-left", "ADD");
	prevPageButton:SetDisabledAtlas("ui-journeys-delve-arrow-big-left-disable");
	prevPageButton:SetPushedAtlas("ui-journeys-delve-arrow-big-left-pressed");
	prevPageButton:GetNormalTexture():SetRotation(-math.pi / 2);
	prevPageButton:GetHighlightTexture():SetRotation(-math.pi / 2);
	prevPageButton:GetDisabledTexture():SetRotation(-math.pi / 2);
	prevPageButton:GetPushedTexture():SetRotation(-math.pi / 2);
	prevPageButton:SetWidth(20);

	nextPageButton:SetNormalAtlas("ui-journeys-delve-arrow-big-left");
	nextPageButton:SetHighlightAtlas("ui-journeys-delve-arrow-big-left", "ADD");
	nextPageButton:SetDisabledAtlas("ui-journeys-delve-arrow-big-left-disable");
	nextPageButton:SetPushedAtlas("ui-journeys-delve-arrow-big-left-pressed");
	nextPageButton:GetNormalTexture():SetRotation(math.pi / 2);
	nextPageButton:GetHighlightTexture():SetRotation(math.pi / 2);
	nextPageButton:GetDisabledTexture():SetRotation(math.pi / 2);
	nextPageButton:GetPushedTexture():SetRotation(math.pi / 2);
	nextPageButton:SetWidth(20);
end

function TransmogFrameMixin:InitializeGamepad()
	-- Hide unnecessary TransmogFrame elements for gamepad.
	self.CloseButton:Hide();
	self.CharacterPreview.ModelScene.ControlFrame:Hide();

	local situationsFrame = self.WardrobeCollection.TabContent.SituationsFrame;
	situationsFrame.UndoButton:ClearAllPoints();
	situationsFrame.UndoButton:SetPoint("LEFT", situationsFrame.GamepadUndoButton, "RIGHT");

	local itemsFrame = self.WardrobeCollection.TabContent.ItemsFrame;
	itemsFrame.FilterButton:SetHeight(25);
	itemsFrame.FilterButton:ClearAllPoints();
	itemsFrame.FilterButton:SetPoint("TOPRIGHT", itemsFrame, "TOPRIGHT", -45, -24);

	itemsFrame.SearchBox:SetSize(385, 25);
	itemsFrame.SearchBox:ClearAllPoints();
	itemsFrame.SearchBox:SetPoint("RIGHT", itemsFrame.DropdownIcon, "LEFT", -3, 0);

	self:SetUpPagingArt(itemsFrame);
	self:SetUpPagingArt(self.WardrobeCollection.TabContent.SetsFrame);
	self:SetUpPagingArt(self.WardrobeCollection.TabContent.CustomSetsFrame);
end

function TransmogFrameMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetUpGamepad, self));
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitializeGamepad, self));
end

TransmogOutfitCollectionMixin = {
	DYNAMIC_EVENTS = {
		"VIEWED_TRANSMOG_OUTFIT_CHANGED",
		"VIEWED_TRANSMOG_OUTFIT_SLOT_SAVE_SUCCESS"
	};
	HELPTIP_INFO = {
		[Enum.FrameTutorialAccount.TransmogOutfits] =
		{
			text = TRANSMOG_OUTFITS_HELPTIP,
			buttonStyle = HelpTip.ButtonStyle.Close,
			targetPoint = HelpTip.Point.RightEdgeTop,
			alignment = HelpTip.Alignment.Center,
			offsetX = -33,
			offsetY = -33,
			system = "TransmogOutfitCollection",
			acknowledgeOnHide = true,
			cvarBitfield = "closedInfoFramesAccountWide",
			bitfieldFlag = Enum.FrameTutorialAccount.TransmogOutfits
		},
		[Enum.FrameTutorialAccount.TransmogTrialOfStyle] =
		{
			text = TRANSMOG_TRIAL_OF_STYLE_HELPTIP,
			buttonStyle = HelpTip.ButtonStyle.Close,
			targetPoint = HelpTip.Point.RightEdgeTop,
			alignment = HelpTip.Alignment.Center,
			offsetX = -33,
			offsetY = -33,
			system = "TransmogOutfitCollection",
			acknowledgeOnHide = true,
			cvarBitfield = "closedInfoFramesAccountWide",
			bitfieldFlag = Enum.FrameTutorialAccount.TransmogTrialOfStyle
		}
	};
};

function TransmogOutfitCollectionMixin:OnLoad()
	local view = CreateScrollBoxListLinearView();

	view:SetElementInitializer("TransmogOutfitEntryTemplate", function(frame, elementData)
		frame:Init(elementData);
	end);

	local padTop = 8;
	local pad = 0;
	local spacing = 2;
	view:SetPadding(padTop, pad, pad, pad, spacing);

	ScrollUtil.InitScrollBoxListWithScrollBar(self.OutfitList.ScrollBox, self.OutfitList.ScrollBar, view);

	local scrollBox = self.OutfitList.ScrollBox;
	scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnUpdate, function()
		self:RefreshSmartNavJumps();
	end, self);

	scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnReleasedFrame, function(_, frame)
		SmartNavigation_ClearJumpNavigationOverridesInDirection(frame.OutfitButton, SMART_NAV_INPUT_DIRECTION.DOWN);
		SmartNavigation_ClearJumpNavigationOverridesInDirection(frame.OutfitIcon, SMART_NAV_INPUT_DIRECTION.DOWN);
		SmartNavigation_ClearJumpNavigationOverridesInDirection(self.PurchaseOutfitButton, SMART_NAV_INPUT_DIRECTION.UP);
		SmartNavigation_ClearJumpNavigationOverridesInDirection(frame.OutfitButton, SMART_NAV_INPUT_DIRECTION.UP);
	end, self);


	ScrollUtil.AddResizableChildrenBehavior(self.OutfitList.ScrollBox);

	self.PurchaseOutfitButton:SetScript("OnMouseDown", function(button)
		button.Icon:SetPoint("LEFT", 16, -2);
	end);

	self.PurchaseOutfitButton:SetScript("OnMouseUp", function(button)
		button.Icon:SetPoint("LEFT", 14, 0);
	end);

	self.PurchaseOutfitButton:SetScript("OnEnter", function(button)
		if not button:IsEnabled() then
			GameTooltip_ShowDisabledTooltip(GameTooltip, button, TRANSMOG_PURCHASE_OUTFIT_SLOT_TOOLTIP_DISABLED:format(C_TransmogOutfitInfo.GetMaxNumberOfUsableOutfits()), "ANCHOR_RIGHT");
		end
	end);

	self.PurchaseOutfitButton:SetScript("OnLeave", GameTooltip_Hide);

	self.PurchaseOutfitButton:SetScript("OnClick", function()
		StaticPopup_Show("CONFIRM_BUY_OUTFIT_SLOT");
		HelpTip:HideAllSystem("TransmogOutfitCollection");
	end);

	self:InitSaveOutfitElements();
end

function TransmogOutfitCollectionMixin:InitSaveOutfitElements()
	self.SaveOutfitButton:SetScript("OnEnter", function(button)
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT");

		local disabledTooltip = self:GetSaveOutfitDisabledTooltip();
		if disabledTooltip then
			GameTooltip_AddErrorLine(GameTooltip, disabledTooltip);
		else
			GameTooltip_AddNormalLine(GameTooltip, TRANSMOG_SAVE_OUTFIT_TOOLTIP);
		end
		GameTooltip:Show();
	end);

	self.SaveOutfitButton:SetScript("OnLeave", GameTooltip_Hide);

	self.SaveOutfitButton:SetScript("OnClick", function()
		local cost, _modifierFlags = C_TransmogOutfitInfo.GetPendingTransmogCost();
		if C_TransmogOutfitInfo.IsUsableDiscountAvailable() and cost and cost > 0 then
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION);

			StaticPopup_Show("CONFIRM_TRANSMOG_USABLE_DISCOUNT");
		else
			PlaySound(SOUNDKIT.UI_TRANSMOG_APPLY_V2);

			local useAvailableDiscount = false;
			C_TransmogOutfitInfo.CommitAndApplyAllPending(useAvailableDiscount);
		end

		HelpTip:HideAllSystem("TransmogOutfitCollection");
	end);

	SmallMoneyFrame_OnLoad(self.MoneyFrame.Money);
	MoneyFrame_SetType(self.MoneyFrame.Money, "STATIC");
end

function TransmogOutfitCollectionMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, self.DYNAMIC_EVENTS);

	self.canScrollToOutfit = true;
	self.OutfitList.ScrollBox:ScrollToBegin();

	self:RefreshUsableDiscountText();
end

function TransmogOutfitCollectionMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, self.DYNAMIC_EVENTS);
end

function TransmogOutfitCollectionMixin:OnEvent(event, ...)
	if event == "VIEWED_TRANSMOG_OUTFIT_CHANGED" then
		self:UpdateSelectedOutfit();
	elseif event == "VIEWED_TRANSMOG_OUTFIT_SLOT_SAVE_SUCCESS" then
		local _slot, _type, _option = ...;

		self:RefreshUsableDiscountText();

		-- Already set to true, do not restart animations if multiple slots are changing.
		if self:GetOutfitSavedState() then
			return;
		end

		self:AnimateViewedOutfitSaved();
	end
end

function TransmogOutfitCollectionMixin:Refresh(dataProvider, selectActiveOutfit)
	self.OutfitList.ScrollBox:SetDataProvider(dataProvider, ScrollBoxConstants.RetainScrollPosition);
	self:UpdateShowEquippedGearButton();

	self:CheckShowHelptips();

	-- Active outfit is the outfit the player is wearing out in the world, viewed is what is being viewed in the transmog frame.
	local viewedOutfitID = C_TransmogOutfitInfo.GetCurrentlyViewedOutfitID();
	local outfitID = selectActiveOutfit and C_TransmogOutfitInfo.GetActiveOutfitID() or viewedOutfitID;
	if outfitID == 0 then
		local firstElementData = dataProvider:Find(1);
		if firstElementData then
			outfitID = firstElementData.outfitID;
		end
	end

	-- Make sure to set the viewed outfit when first opening the frame, otherwise only call if it changed.
	if selectActiveOutfit or outfitID ~= viewedOutfitID then
		C_TransmogOutfitInfo.ChangeViewedOutfit(outfitID);
	end

	-- Check to see if we can purchase more outfits (the outfit list might now be at the max number of slots allowed).
	local source = Enum.TransmogOutfitEntrySource.PlayerPurchased;
	local unlockedOutfitCount = C_TransmogOutfitInfo.GetNumberOfOutfitsUnlockedForSource(source);
	local maxOutfitCount = C_TransmogOutfitInfo.GetMaxNumberOfTotalOutfitsForSource(source);
	local hasOutfitsToPurchase = unlockedOutfitCount < maxOutfitCount;
	local hasOutfitsToSelect = C_TransmogOutfitInfo.GetMaxNumberOfUsableOutfits() > 1;

	self.PurchaseOutfitButton:SetEnabled(hasOutfitsToPurchase);
	self.PurchaseOutfitButton.Icon:SetDesaturated(not hasOutfitsToPurchase);
end

function TransmogOutfitCollectionMixin:RefreshUsableDiscountText()
	self.UsableDiscountText:SetShown(C_TransmogOutfitInfo.IsUsableDiscountAvailable());
end

function TransmogOutfitCollectionMixin:CheckShowHelptips()
	local showTrialOfStyleHelptip = not GetCVarBitfield("closedInfoFramesAccountWide", Enum.FrameTutorialAccount.TransmogTrialOfStyle) and C_TransmogOutfitInfo.TransmogEventActive();

	-- Use OutfitList as the parent for helptips here instead of any scroll box element to prevent the help tip being masked.
	if not GetCVarBitfield("closedInfoFramesAccountWide", Enum.FrameTutorialAccount.TransmogOutfits) then
		local helptipInfo = self.HELPTIP_INFO[Enum.FrameTutorialAccount.TransmogOutfits];
		if showTrialOfStyleHelptip then
			helptipInfo.onAcknowledgeCallback = function()
				self:CheckShowHelptips();
			end;
		end

		HelpTip:Show(self.OutfitList, helptipInfo);
	elseif showTrialOfStyleHelptip then
		HelpTip:Show(self.OutfitList, self.HELPTIP_INFO[Enum.FrameTutorialAccount.TransmogTrialOfStyle]);
	end
end

function TransmogOutfitCollectionMixin:UpdateShowEquippedGearButton()
	local overlayFX = self.ShowEquippedGearSpellFrame.OverlayFX;

	local activeOutfit = C_TransmogOutfitInfo.IsEquippedGearOutfitDisplayed();
	overlayFX.OverlayActive:SetShown(activeOutfit);
	self.ShowEquippedGearSpellFrame.Label:SetFontObject(activeOutfit and "GameFontHighlight" or "GameFontNormal");

	local isLockedOutfit = C_TransmogOutfitInfo.IsEquippedGearOutfitLocked();
	overlayFX.OverlayLocked:SetShown(isLockedOutfit);
	overlayFX.OverlayLocked:ShowAutoCastEnabled(isLockedOutfit);

	-- Trial of Style visuals
	local inTransmogEvent = C_TransmogOutfitInfo.InTransmogEvent();
	self.ShowEquippedGearSpellFrame.Button:SetEnabled(not inTransmogEvent);
	self.ShowEquippedGearSpellFrame.Button.Icon:SetDesaturated(inTransmogEvent);
end

function TransmogOutfitCollectionMixin:UpdateSelectedOutfit()
	local viewedOutfitID = C_TransmogOutfitInfo.GetCurrentlyViewedOutfitID();

	if self.canScrollToOutfit then
		local alignment = ScrollBoxConstants.AlignNearest;
		self:ScrollToOutfit(viewedOutfitID, alignment);
		self.canScrollToOutfit = false;
	end

	self.OutfitList.ScrollBox:ForEachFrame(function(frame)
		local elementData = frame:GetElementData();
		if elementData then
			frame:SetSelected(elementData.outfitID == viewedOutfitID);
		end
	end);
end

function TransmogOutfitCollectionMixin:ScrollToOutfit(outfitID, alignment)
	local scrollBox = self.OutfitList.ScrollBox;
	local elementData = scrollBox:FindElementDataByPredicate(function(elementData)
		return elementData.outfitID == outfitID;
	end);

	if elementData then
		scrollBox:ScrollToElementData(elementData, alignment);
	end
end

function TransmogOutfitCollectionMixin:AnimateViewedOutfitSaved()
	local outfitSaved = true;
	self:SetOutfitSavedState(outfitSaved);

	local viewedOutfitID = C_TransmogOutfitInfo.GetCurrentlyViewedOutfitID();
	local alignment = ScrollBoxConstants.AlignBegin;
	self:ScrollToOutfit(viewedOutfitID, alignment);

	self.OutfitList.ScrollBox:ForEachFrame(function(frame)
		local elementData = frame:GetElementData();
		if elementData and elementData.outfitID == viewedOutfitID then
			local animSaved = frame.OutfitButton.AnimSaved;
			animSaved:SetScript("OnFinished", function()
				animSaved:SetScript("OnFinished", nil);
				outfitSaved = false;
				self:SetOutfitSavedState(outfitSaved);
			end);
			animSaved:Restart();
		end
	end);
end

function TransmogOutfitCollectionMixin:AnimateOutfitAdded(outfitID)
	local alignment = ScrollBoxConstants.AlignBegin;
	self:ScrollToOutfit(outfitID, alignment);

	self.OutfitList.ScrollBox:ForEachFrame(function(frame)
		local elementData = frame:GetElementData();
		if elementData and elementData.outfitID == outfitID then
			frame.OutfitButton.AnimNew:Restart();
		end
	end);
end

function TransmogOutfitCollectionMixin:GetOutfitSavedState()
	return self.outfitSaved;
end

function TransmogOutfitCollectionMixin:SetOutfitSavedState(outfitSaved)
	self.outfitSaved = outfitSaved;
end

function TransmogOutfitCollectionMixin:GetSaveOutfitDisabledTooltip()
	return self.saveOutfitDisabledTooltip;
end

function TransmogOutfitCollectionMixin:SetSaveOutfitDisabledTooltip(tooltip)
	self.saveOutfitDisabledTooltip = tooltip;
end

function TransmogOutfitCollectionMixin:GetCostModifierTooltip()
	return self.costModifierTooltip;
end

function TransmogOutfitCollectionMixin:SetCostModifierTooltip(tooltip)
	self.costModifierTooltip = tooltip;
end

function TransmogOutfitCollectionMixin:GetCurrentlyViewedOutfitEntry()
	local viewedOutfitID = C_TransmogOutfitInfo.GetCurrentlyViewedOutfitID();
	local outfitButtons = self.OutfitList.ScrollBox;
	local selectedOutfit;

	outfitButtons:ForEachFrame(function(frame)
		local elementData = frame:GetElementData();
		if elementData and elementData.outfitID == viewedOutfitID then
			selectedOutfit = frame;
			return;
		end
	end);

	return selectedOutfit;
end

function TransmogOutfitCollectionMixin:GetFirstButtonForSection()
	local outfitButtons = self.OutfitList.ScrollBox;
	local selectedOutfit = self:GetCurrentlyViewedOutfitEntry() or outfitButtons[1];
	return selectedOutfit and selectedOutfit.OutfitButton;
end

function TransmogOutfitCollectionMixin:RefreshSmartNavJumps()
	local scrollBox = self.OutfitList.ScrollBox;

	-- Clear previous overrides
	for _, frame in ipairs(scrollBox:GetFrames()) do
		-- Cross-section navigation is handled by HitRightEdge so the focus group changes with the selection.
		SmartNavigation_ClearJumpNavigationOverridesInDirection(frame.OutfitButton, SMART_NAV_INPUT_DIRECTION.RIGHT);
	end
	SmartNavigation_ClearJumpNavigationOverridesInDirection(self.PurchaseOutfitButton, SMART_NAV_INPUT_DIRECTION.UP);

	-- Add jump override for last outft button
	local dataProvider = scrollBox:GetDataProvider();
	if not dataProvider or dataProvider:GetSize() == 0 then
		return;
	end

	local firstElementData = dataProvider:Find(1);
	local firstFrame = scrollBox:FindFrame(firstElementData);
	if firstFrame then
		SmartNavigation_AddJumpNavigationOverride(firstFrame.OutfitButton, SMART_NAV_INPUT_DIRECTION.UP, self.ShowEquippedGearSpellFrame.Button);
	end

	local lastElementData = dataProvider:Find(dataProvider:GetSize());
	local lastFrame = scrollBox:FindFrame(lastElementData);
	if not lastFrame then
		return;
	end
end

ShowEquippedGearSpellFrameMixin = {};

function ShowEquippedGearSpellFrameMixin:OnLoad()
	UIPanelSpellButtonFrameMixin.OnLoad(self);

	local drawBling = false;
	self.Button.Cooldown:SetDrawBling(drawBling);

	self.Button.Icon:ClearAllPoints();
	self.Button.Icon:SetSize(36, 36);
	self.Button.Icon:SetPoint("CENTER");

	self.Button.buttonContext = "ButtonContext_TransmogOutfitButton";

	self.Button:ClearPushedTexture();
	self.Button:SetHighlightAtlas("transmog-outfit-spellframe", "ADD");
	self:ApplyOverrides(); 
end

function ShowEquippedGearSpellFrameMixin:ApplyOverrides()
	-- overridden
end

function ShowEquippedGearSpellFrameMixin:OnIconClick(_button, buttonName)
	-- If already active and normally clicking, nothing will happen so don't possibly show pending dialog.
	local activeOutfit = C_TransmogOutfitInfo.IsEquippedGearOutfitDisplayed();
	if activeOutfit and buttonName == "LeftButton" then
		return;
	end

	local toggleLock = false;
	if buttonName == "RightButton" then
		toggleLock = true;
	end

	C_TransmogOutfitInfo.ClearDisplayedOutfit(Enum.TransmogSituationTrigger.Manual, toggleLock);
end

function ShowEquippedGearSpellFrameMixin:OnIconDragStart()
	-- PickupOutfit with outfitID of 0 is a special case for this spell.
	C_TransmogOutfitInfo.PickupOutfit(0);
end


TransmogOutfitPopupMixin = {};

-- Overridden.
function TransmogOutfitPopupMixin:OnShow()
	IconSelectorPopupFrameTemplateMixin.OnShow(self);

	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN);
	self.BorderBox.IconSelectorEditBox:SetFocus();
	self.iconDataProvider = CreateAndInitFromMixin(IconDataProviderMixin, IconDataProviderExtraType.Transmog);
	self:SetIconFilter(IconSelectorPopupFrameIconFilterTypes.All);
	self:Update();
	self.BorderBox.IconSelectorEditBox:OnTextChanged();

	local function OnIconSelected(_selectionIndex, icon)
		self.BorderBox.SelectedIconArea.SelectedIconButton:SetIconTexture(icon);

		-- Index is not yet set, but we know if an icon in IconSelector was selected it was in the list, so set directly.
		if InputUtil.IsMKBUIEnabled() then
			self.BorderBox.SelectedIconArea.SelectedIconText.SelectedIconDescription:SetText(ICON_SELECTION_CLICK);
		else
			local iconAtlas = InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture(GAMEPAD_STICK_RIGHT_PRESS);
			local inputIcon = CreateAtlasMarkup(iconAtlas, 35, 35, 0, 5);
			self.BorderBox.SelectedIconArea.SelectedIconText.SelectedIconDescription:SetText(ICON_SELECTION_GAMEPAD:format(inputIcon));
		end
		self.BorderBox.SelectedIconArea.SelectedIconText.SelectedIconDescription:SetFontObject(GameFontHighlightSmall);
	end
	self.IconSelector:SetSelectedCallback(OnIconSelected);

	if InputUtil.IsGamepadUIEnabled() then
		local returnButton;
		if (self.openedFromContextActionMenu) then
			returnButton = GamepadSharedUtility.ContextActionManager:GetPreviousFocusedButton();
			self.openedFromContextActionMenu = nil;
		end
		self:GiveGamepadFocus(TransmogFrame, returnButton);
	end
end

-- Overridden.
function TransmogOutfitPopupMixin:OnHide()
	IconSelectorPopupFrameTemplateMixin.OnHide(self);

	self.outfitData = nil;
end

-- Overridden.
function TransmogOutfitPopupMixin:Update()
	if self.mode == IconSelectorPopupFrameModes.New then
		self.BorderBox.IconSelectorEditBox:SetText("");

		local initialIndex = 1;
		self.IconSelector:SetSelectedIndex(initialIndex);
		self.BorderBox.SelectedIconArea.SelectedIconButton:SetIconTexture(self:GetIconByIndex(initialIndex));
	elseif self.mode == IconSelectorPopupFrameModes.Edit and self.outfitData then
		self.BorderBox.IconSelectorEditBox:SetText(self.outfitData.name);
		self.BorderBox.IconSelectorEditBox:HighlightText();

		self.IconSelector:SetSelectedIndex(self:GetIndexOfIcon(self.outfitData.icon));
		self.BorderBox.SelectedIconArea.SelectedIconButton:SetIconTexture(self.outfitData.icon);
	end

	local getSelection = GenerateClosure(self.GetIconByIndex, self);
	local getNumSelections = GenerateClosure(self.GetNumIcons, self);
	self.IconSelector:SetSelectionsDataProvider(getSelection, getNumSelections);
	self.IconSelector:ScrollToSelectedIndex();

	self:SetSelectedIconText();
end

-- Overridden.
function TransmogOutfitPopupMixin:OkayButton_OnClick()
	local iconTexture = self.BorderBox.SelectedIconArea.SelectedIconButton:GetIconTexture();
	local text = self.BorderBox.IconSelectorEditBox:GetText();

	-- Validate name.
	if not C_TransmogOutfitInfo.IsValidTransmogOutfitName(text) then
		local dialogData = {
			mode = self.mode,
			outfitData = self.outfitData
		};
		StaticPopup_Show("TRANSMOG_OUTFIT_INVALID_NAME", nil, nil, dialogData);
	else
		if self.mode == IconSelectorPopupFrameModes.New then
			C_TransmogOutfitInfo.AddNewOutfit(text, iconTexture);
		elseif self.mode == IconSelectorPopupFrameModes.Edit and self.outfitData then
			C_TransmogOutfitInfo.CommitOutfitInfo(self.outfitData.outfitID, text, iconTexture);
		end
	end

	-- Run at the end, as this will hide the frame and thus clear outfitData.
	IconSelectorPopupFrameTemplateMixin.OkayButton_OnClick(self);
end


TransmogCharacterMixin = {
	DYNAMIC_EVENTS = {
		"VIEWED_TRANSMOG_OUTFIT_SLOT_SAVE_SUCCESS",
		"VIEWED_TRANSMOG_OUTFIT_CHANGED",
		"VIEWED_TRANSMOG_OUTFIT_SLOT_REFRESH",
		"VIEWED_TRANSMOG_OUTFIT_SLOT_OPTION_CHANGED",
		"VIEWED_TRANSMOG_OUTFIT_SECONDARY_SLOTS_CHANGED",
		"TRANSMOG_DISPLAYED_OUTFIT_CHANGED",
		"PLAYER_EQUIPMENT_CHANGED"
	};
	HELPTIP_INFO = {
		text = TRANSMOG_WEAPON_OPTIONS_HELPTIP,
		buttonStyle = HelpTip.ButtonStyle.Close,
		targetPoint = HelpTip.Point.TopEdgeCenter,
		alignment = HelpTip.Alignment.Center,
		system = "TransmogCharacter",
		acknowledgeOnHide = true,
		cvarBitfield = "closedInfoFramesAccountWide",
		bitfieldFlag = Enum.FrameTutorialAccount.TransmogWeaponOptions
	};
};

function TransmogCharacterMixin:OnLoad()
	self.SavedFrame.Anim:SetScript("OnFinished", function()
		self.SavedFrame:Hide();
	end);

	self:InitClearAllPendingButton();
	self:InitToggleOptions();

	local function OnSlotReleased(pool, slot)
		slot:Release();
		Pool_HideAndClearAnchors(pool, slot);
	end
	self.CharacterAppearanceSlotFramePool = CreateFramePool("BUTTON", self, "TransmogAppearanceSlotTemplate", OnSlotReleased);
	self.CharacterIllusionSlotFramePool = CreateFramePool("BUTTON", self, "TransmogIllusionSlotTemplate", OnSlotReleased);

	self.ModelScene.ControlFrame:SetModelScene(self.ModelScene);
	self.ModelScene:SetScript("OnDressModel", function()
		-- This fires once per item added or removed, so a single refresh can trigger it many times.
		-- QueueAuraVisualKitRefresh coalesces them into one pass once the actor has settled.
		self:QueueAuraVisualKitRefresh();
	end);
end

function TransmogCharacterMixin:InitToggleOptions()
	self.ToggleOptions.HideIgnoredToggle.Checkbox:SetScript("OnClick", function()
		local toggledOn = not GetCVarBool("transmogHideIgnoredSlots");
		if toggledOn then
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
		else
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF);
		end

		SetCVar("transmogHideIgnoredSlots", toggledOn);
		self:RefreshHideIgnoredToggle();
		self:RefreshSlots();
	end);

	self.ToggleOptions.SheatheWeaponToggle.Checkbox:SetScript("OnClick", function()
		local actor = self.ModelScene:GetPlayerActor();
		if not actor then
			return;
		end

		local toggledOn = not actor:GetSheathed();
		if toggledOn then
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
		else
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF);
		end
		
		self:ToggleSheathe();
	end);

	self.ToggleOptions.SheatheWeaponToggle.Checkbox:SetScript("OnEnter", function(button)
		local bindingAvailableFormat = "%s %s";
		local keyStringFormat = WrapTextInColor("(%s)", NORMAL_FONT_COLOR);
		local tooltipText = FormatBindingKeyIntoText(TRANSMOG_SHEATHE_WEAPON_TOOLTIP, "TOGGLESHEATH", bindingAvailableFormat, keyStringFormat);

		GameTooltip:SetOwner(button, "ANCHOR_RIGHT");
		GameTooltip_AddHighlightLine(GameTooltip, tooltipText);
		GameTooltip:Show();
	end);

	self.ToggleOptions.SheatheWeaponToggle.Checkbox:SetScript("OnLeave", GameTooltip_Hide);

	self.ToggleOptions.PreviewedWeaponToggle.Checkbox:SetScript("OnClick", function()
		local toggledOn = not GetCVarBool("transmogPreviewedWeaponToggle");
		if toggledOn then
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
		else
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF);
		end

		SetCVar("transmogPreviewedWeaponToggle", toggledOn);
		self:RefreshPreviewedWeaponToggle();
		self:RefreshSlots();
	end);
end

function TransmogCharacterMixin:InitClearAllPendingButton()
	self.ClearAllPendingButton:SetScript("OnMouseDown", function(button)
		button.Icon:SetPoint("CENTER", 2, -2);
	end);

	self.ClearAllPendingButton:SetScript("OnMouseUp", function(button)
		button.Icon:SetPoint("CENTER");
	end);

	self.ClearAllPendingButton:SetScript("OnEnter", function(button)
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT");
		GameTooltip:SetText(TRANSMOGRIFY_CLEAR_ALL_PENDING);
	end);

	self.ClearAllPendingButton:SetScript("OnLeave", GameTooltip_Hide);

	self.ClearAllPendingButton:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.UI_TRANSMOG_REVERTING_GEAR_SLOT);
		C_TransmogOutfitInfo.ClearAllPendingTransmogs();
	end);
end

function TransmogCharacterMixin:OnShow()
	local hasAlternateForm, inAlternateForm = C_PlayerInfo.GetAlternateFormInfo();
	if hasAlternateForm then
		self:RegisterUnitEvent("UNIT_FORM_CHANGED", "player");
		self.inAlternateForm = inAlternateForm;
	end
	if C_GameRules.IsWoWHack() then
		self:RegisterUnitEvent("UNIT_AURA", "player");
	end
	FrameUtil.RegisterFrameForEvents(self, self.DYNAMIC_EVENTS);

	self.ModelScene:TransitionToModelSceneID(290, CAMERA_TRANSITION_TYPE_IMMEDIATE, CAMERA_MODIFICATION_TYPE_DISCARD, true);
	self:RefreshPlayerModel();
	self:RefreshHideIgnoredToggle();
	self:RefreshSheatheWeaponToggle();
	self:RefreshPreviewedWeaponToggle();
end

function TransmogCharacterMixin:OnHide()
	self:UnregisterEvent("UNIT_FORM_CHANGED");
	self:UnregisterEvent("UNIT_AURA");
	FrameUtil.UnregisterFrameForEvents(self, self.DYNAMIC_EVENTS);

	self:SetSelectedSlotData(nil);
end

function TransmogCharacterMixin:OnEvent(event, ...)
	if event == "UNIT_FORM_CHANGED" then
		self:HandleFormChanged();
	elseif event == "UNIT_AURA" then
		self:Refresh();
	elseif event == "VIEWED_TRANSMOG_OUTFIT_SLOT_SAVE_SUCCESS" then
		local slot, type, _option = ...;
		local slotFrame = self:GetSlotFrame(slot, type);
		if slotFrame then
			slotFrame:OnTransmogrifySuccess();

			if not self.SavedFrame:IsShown() then
				self.SavedFrame:Show();
				self.SavedFrame.Anim:Restart();
			end
		end
	elseif event == "VIEWED_TRANSMOG_OUTFIT_SLOT_REFRESH" or event == "TRANSMOG_DISPLAYED_OUTFIT_CHANGED" then
		self:RefreshSlots();
	elseif event == "PLAYER_EQUIPMENT_CHANGED" then
		local clearCurrentOptionInfo = true;
		self:RefreshSlotOptions(clearCurrentOptionInfo);
		self:RefreshSelectedSlot();
	elseif event == "VIEWED_TRANSMOG_OUTFIT_CHANGED" or event == "VIEWED_TRANSMOG_OUTFIT_SECONDARY_SLOTS_CHANGED" then
		self:SetupSlots();
		self:RefreshSelectedSlot();
	elseif event == "VIEWED_TRANSMOG_OUTFIT_SLOT_OPTION_CHANGED" then
		local slot, option = ...;
		local appearanceType = Enum.TransmogType.Appearance;
		local slotFrame = self:GetSlotFrame(slot, appearanceType);
		if slotFrame then
			slotFrame:SetCurrentOption(option);

			local illusionSlotFrame = slotFrame:GetIllusionSlotFrame();
			if illusionSlotFrame then
				illusionSlotFrame:SetCurrentOptionInfo(slotFrame:GetCurrentOptionInfo());
			end
		end
	end
end

function TransmogCharacterMixin:Refresh()
	self:RefreshPlayerModel();
	self:RefreshSlots();
end

function TransmogCharacterMixin:HandleFormChanged()
	if IsUnitModelReadyForUI("player") then
		local _hasAlternateForm, inAlternateForm = C_PlayerInfo.GetAlternateFormInfo();
		if self.inAlternateForm ~= inAlternateForm then
			self.inAlternateForm = inAlternateForm;
			self:Refresh();
		end
	end
end

function TransmogCharacterMixin:ToggleSheathe()
	local actor = self.ModelScene:GetPlayerActor();
	if not actor then
		return;
	end

	actor:SetSheathed(not actor:GetSheathed());
	self:RefreshSheatheWeaponToggle();
end

function TransmogCharacterMixin:SetupSlots()
	self.CharacterAppearanceSlotFramePool:ReleaseAll();
	self.CharacterIllusionSlotFramePool:ReleaseAll();

	local slotGroupData = C_TransmogOutfitInfo.GetSlotGroupInfo();
	if not slotGroupData then
		return;
	end

	for _index, groupData in ipairs(slotGroupData) do
		self:SetupSlotSection(groupData);
	end

	if self.selectedSlotData then
		-- Make sure we are selecting the same slot after refreshing our frames, if the slot still exists.
		local slotFrameFound = false;
		if self.selectedSlotData.transmogLocation then
			local slot = self.selectedSlotData.transmogLocation:GetSlot();
			local slotFrame = self:GetSlotFrame(slot, self.selectedSlotData.transmogLocation:GetType());

			if not slotFrame then
				-- Try to select the primary slot if this was the secondary slot that is now hidden
				local linkedSlotsInfo = C_TransmogOutfitInfo.GetLinkedSlotInfo(slot);
				if linkedSlotsInfo and slot == linkedSlotsInfo.secondarySlotInfo.slot then
					slotFrame = self:GetSlotFrame(linkedSlotsInfo.primarySlotInfo.slot, linkedSlotsInfo.primarySlotInfo.type);
				end
			end

			if slotFrame then
				slotFrameFound = true;
				slotFrame:SetSelected(true);
				self:SetSelectedSlotData(slotFrame.slotData);
			end
		end

		if not slotFrameFound then
			-- Whatever slot we were selecting is no longer present.
			self:SetSelectedSlotData(nil);
		end
	end
end

function TransmogCharacterMixin:SetupSlotSection(groupData)
	-- The bottom group contains weapon appearances and their illusions.
	-- WoWHack's weapons are handled differently, so we skip the bottom group for them
	-- and disallow transmogging them.
	if C_GameRules.IsWoWHack() and groupData.position == Enum.TransmogOutfitSlotPosition.Bottom then
		return;
	end

	local parentFrame;
	if groupData.position == Enum.TransmogOutfitSlotPosition.Left then
		parentFrame = self.LeftSlots;
	elseif groupData.position == Enum.TransmogOutfitSlotPosition.Right then
		parentFrame = self.RightSlots;
	elseif groupData.position == Enum.TransmogOutfitSlotPosition.Bottom then
		parentFrame = self.BottomSlots;
	end

	-- Appearance slots.
	for index, appearanceInfo in ipairs(groupData.appearanceSlotInfo) do
		local slotFrame = self.CharacterAppearanceSlotFramePool:Acquire();

		local transmogLocation = TransmogUtil.GetTransmogLocation(appearanceInfo.slotName, appearanceInfo.type, appearanceInfo.isSecondary);
		local slotData = {
			transmogLocation = transmogLocation,
			transmogFrame = TransmogFrame,
			currentOptionInfo = nil,
			-- Appearance specific fields.
			optionsInfo = nil,
			artifactOptionsInfo = nil
		};
		slotFrame.layoutIndex = index;
		slotFrame.FlyoutDropdown:InitTransmogFlyout(groupData.position);

		slotFrame:Init(slotData);
		slotFrame:SetParent(parentFrame);
		slotFrame:Show();
	end

	-- Illusion slots, should only be created once their corresponding appearance slot is in place as they need to anchor off of it.
	local illusionAnchorOffset = 19;
	local appearanceType = Enum.TransmogType.Appearance;
	for _index, illusionInfo in ipairs(groupData.illusionSlotInfo) do
		local slotFrame = self:GetSlotFrame(illusionInfo.slot, appearanceType);
		assertsafe(slotFrame ~= nil);
		if slotFrame then
			local illusionSlotFrame = self.CharacterIllusionSlotFramePool:Acquire();
			slotFrame:SetIllusionSlotFrame(illusionSlotFrame);

			local transmogLocation = TransmogUtil.GetTransmogLocation(illusionInfo.slotName, illusionInfo.type, illusionInfo.isSecondary);
			local illusionSlotData = {
				transmogLocation = transmogLocation,
				transmogFrame = TransmogFrame,
				currentOptionInfo = slotFrame:GetCurrentOptionInfo()
			};

			illusionSlotFrame:Init(illusionSlotData);
			illusionSlotFrame:SetParent(slotFrame);
			illusionSlotFrame:SetFrameLevel(300);
			if groupData.position == Enum.TransmogOutfitSlotPosition.Left then
				illusionSlotFrame:SetPoint("RIGHT", slotFrame, "LEFT", -illusionAnchorOffset, 0);
			elseif groupData.position == Enum.TransmogOutfitSlotPosition.Right then
				illusionSlotFrame:SetPoint("LEFT", slotFrame, "RIGHT", illusionAnchorOffset, 0);
			elseif groupData.position == Enum.TransmogOutfitSlotPosition.Bottom then
				illusionSlotFrame:SetPoint("TOP", slotFrame, "BOTTOM", 0, illusionAnchorOffset);
			end
			illusionSlotFrame:Show();
		end
	end

	parentFrame:Layout();
end

function TransmogCharacterMixin:RefreshHideIgnoredToggle()
	local hideIgnored = GetCVarBool("transmogHideIgnoredSlots");
	self.ToggleOptions.HideIgnoredToggle.Checkbox:SetChecked(hideIgnored);
	self.ToggleOptions.HideIgnoredToggle.Text:SetFontObject(hideIgnored and "GameFontHighlight" or "GameFontNormal");
end

function TransmogCharacterMixin:RefreshSheatheWeaponToggle()
	local actor = self.ModelScene:GetPlayerActor();
	if not actor then
		return;
	end

	self.ToggleOptions.SheatheWeaponToggle.Checkbox:SetChecked(actor:GetSheathed());
	self.ToggleOptions.SheatheWeaponToggle.Text:SetFontObject(actor:GetSheathed() and "GameFontHighlight" or "GameFontNormal");
end

function TransmogCharacterMixin:RefreshPreviewedWeaponToggle()
	if not C_TransmogOutfitInfo.CanPlayerTransmogSlot(Enum.TransmogOutfitSlot.WeaponRanged) then
		self.ToggleOptions.PreviewedWeaponToggle:Hide();
		return;
	end
	
	local showRanged = GetCVarBool("transmogPreviewedWeaponToggle");
	self.ToggleOptions.PreviewedWeaponToggle.Checkbox:SetChecked(showRanged);
	self.ToggleOptions.PreviewedWeaponToggle.Text:SetFontObject(showRanged and "GameFontHighlight" or "GameFontNormal");
end

function TransmogCharacterMixin:RefreshPlayerModel()
	local modelScene = self.ModelScene;
	if modelScene.previousActor then
		modelScene.previousActor:ClearModel();
		modelScene.previousActor = nil;
	end

	local actor = modelScene:GetPlayerActor();
	if actor then
		local sheatheWeapons = false;
		local autoDress = true;
		local hideWeapons = false;
		actor:SetModelByUnit("player", sheatheWeapons, autoDress, hideWeapons, PlayerUtil.ShouldUseNativeFormInModelScene());
		modelScene.previousActor = actor;

		-- Rebuilding the model rebuilds the actor's character component, dropping any kits applied to it.
		-- In WoWHack the gear appearance comes entirely from those kits, so the actor can finish dressing
		-- without any items and never fire OnDressModel. Queue the refresh so the kits are always reapplied.
		self:QueueAuraVisualKitRefresh();
	end
end

function TransmogCharacterMixin:ApplyAuraVisualKits(actor)
	if not actor then
		return;
	end

	local activeSpellVisualKitIDs;
	if C_GameRules.IsWoWHack() then
		-- WoWHack uses Spell Visual Kits to provide the appearance of Gear, so we need to apply the kits to the model scene
		activeSpellVisualKitIDs = C_WoWHackAppearance.GetPlayerAuraSpellVisualKitIDs();
	end

	for _, spellVisualKitID in ipairs(activeSpellVisualKitIDs or {}) do
		actor:SetSpellVisualKit(spellVisualKitID);
	end
end

-- This should be called when we want the Spell Visual Kits to be applied after a model has been dressed
function TransmogCharacterMixin:QueueAuraVisualKitRefresh()
	if self.auraVisualKitRefreshPending then
		return;
	end

	self.auraVisualKitRefreshPending = true;
	RunNextFrame(function()
		self.auraVisualKitRefreshPending = false;
		if self:IsShown() then
			self:ApplyAuraVisualKits(self.ModelScene:GetPlayerActor());
		end
	end);
end

function TransmogCharacterMixin:RefreshSlotOptions(clearCurrentOptionInfo)
	for slotFrame in self.CharacterAppearanceSlotFramePool:EnumerateActive() do
		if clearCurrentOptionInfo then
			slotFrame:SetCurrentOptionInfo(slotFrame.DEFAULT_OPTION_INFO);
		end

		slotFrame:RefreshOptions();
	end
end

function TransmogCharacterMixin:RefreshSlots()
	local actor = self.ModelScene:GetPlayerActor();
	if not actor then
		return;
	end

	-- Force the character preview to use the ranged weapon if the ranged toggle is enabled or we have the ranged slot selected
	local mainOrOHSlotSelected = self.selectedSlotData and self.selectedSlotData.transmogLocation:IsEitherHand();
	local rangedSlotSelected = self.selectedSlotData and self.selectedSlotData.transmogLocation:IsRangedSlot();
	local previewRangedSlotWeapon = C_PaperDollInfo.IsRangedSlotShown() and ((GetCVarBool("transmogPreviewedWeaponToggle") and not mainOrOHSlotSelected) or rangedSlotSelected);

	for slotFrame in self.CharacterAppearanceSlotFramePool:EnumerateActive() do
		slotFrame:Update();
		local slotInfo = slotFrame:GetSlotInfo();

		-- Slot that was selected is now disabled, will need to select a new slot.
		local selectedSlotTransmogLocation = self.selectedSlotData and self.selectedSlotData.transmogLocation or nil;
		local appearanceSlotTransmogLocation = slotFrame:GetTransmogLocation();
		if appearanceSlotTransmogLocation and selectedSlotTransmogLocation and appearanceSlotTransmogLocation:IsEqual(selectedSlotTransmogLocation) and not slotFrame:IsEnabled() then
			self:SetSelectedSlotData(nil);
		end

		local illusionSlotFrame = slotFrame:GetIllusionSlotFrame();
		if illusionSlotFrame then
			illusionSlotFrame:Update();

			local illusionSlotTransmogLocation = illusionSlotFrame:GetTransmogLocation();
			if illusionSlotTransmogLocation and selectedSlotTransmogLocation and illusionSlotTransmogLocation:IsEqual(selectedSlotTransmogLocation) and not illusionSlotFrame:IsEnabled() then
				self:SetSelectedSlotData(nil);
			end
		end

		-- Only attempt to set a slot's appearance on the actor if this is not a secondary slot (the primary slot will handle things for it).
		local linkedSlotInfo = C_TransmogOutfitInfo.GetLinkedSlotInfo(slotFrame.slotData.transmogLocation:GetSlot());
		if not linkedSlotInfo or linkedSlotInfo.primarySlotInfo.slot == slotFrame.slotData.transmogLocation:GetSlot() then
			-- Secondary slots.
			local secondaryAppearanceID = Constants.Transmog.NoTransmogID;
			if linkedSlotInfo then
				-- Use primary slot option.
				local outfitSlotInfo = C_TransmogOutfitInfo.GetViewedOutfitSlotInfo(linkedSlotInfo.secondarySlotInfo.slot, linkedSlotInfo.secondarySlotInfo.type, slotFrame:GetCurrentOptionInfo().type);
				if outfitSlotInfo then
					secondaryAppearanceID = outfitSlotInfo.transmogID;
				end
			end

			-- Illusions.
			local illusionID = Constants.Transmog.NoTransmogID;
			if illusionSlotFrame then
				local illusionSlotInfo = illusionSlotFrame:GetSlotInfo();
				if illusionSlotInfo and illusionSlotInfo.warning ~= Enum.TransmogOutfitSlotWarning.WeaponDoesNotSupportIllusions then
					illusionID = illusionSlotInfo.transmogID;
				end
			end

			local transmogLocation = slotFrame:GetTransmogLocation();
			if transmogLocation then
				local slotID = transmogLocation:GetSlotID();
				if slotID ~= nil then
					local appearanceID = slotFrame:GetEffectiveTransmogID();
					local itemTransmogInfo = nil;
					if appearanceID ~= 0 or secondaryAppearanceID ~= 0 or illusionID ~= 0 then
						itemTransmogInfo = ItemUtil.CreateItemTransmogInfo(appearanceID, secondaryAppearanceID, illusionID);
					end
					local currentItemTransmogInfo = actor:GetItemTransmogInfo(slotID);

					-- Need the main category for mainhand.
					local mainHandCategoryID;
					local isLegionArtifact = false;
					if transmogLocation:IsMainHand() and appearanceID ~= 0 then
						mainHandCategoryID = C_TransmogOutfitInfo.GetItemModifiedAppearanceEffectiveCategory(appearanceID);
						isLegionArtifact = TransmogUtil.IsCategoryLegionArtifact(mainHandCategoryID);
						itemTransmogInfo:ConfigureSecondaryForMainHand(isLegionArtifact);
					end

					-- Update only if there is a change or it can recurse (offhand is processed first and mainhand might override offhand).
					if (itemTransmogInfo and not itemTransmogInfo:IsEqual(currentItemTransmogInfo)) or isLegionArtifact then
						-- if we are replacing, we need to reset the sheathing location for removal
					
						if transmogLocation:IsEitherHand() or transmogLocation:IsRangedSlot() then
							actor:SetSheathedCategory(slotID, Enum.TransmogOutfitSlotOptionSheatheCategory.Default);
						end

						if appearanceID == Constants.Transmog.NoTransmogID then
							actor:UndressSlot(slotID);
						else
							local isRangedSlotWeapon = transmogLocation:IsRangedSlot();
							local isRangedMainHandWeapon = mainHandCategoryID and TransmogUtil.IsCategoryRangedWeapon(mainHandCategoryID);
							local slotToSetID = slotID;
							if isRangedSlotWeapon or isRangedMainHandWeapon then
								-- Don't specify a slot for ranged weapons.
								slotToSetID = nil;
							end

							if previewRangedSlotWeapon and not transmogLocation:IsEitherHand() then
								-- If we want to display the ranged weapon, SetItemTransmogInfo on everything BUT MH/OH
								actor:SetItemTransmogInfo(itemTransmogInfo, slotToSetID);
							elseif not previewRangedSlotWeapon and not isRangedSlotWeapon then
								-- If we want to display MH/OH, SetItemTransmogInfo on everything BUT ranged slot
								actor:SetItemTransmogInfo(itemTransmogInfo, slotToSetID);
							end
						end
					end

					-- If this is a weapon slot, make sure that the current sheathing type is reflected correctly.
					if transmogLocation:IsEitherHand() or transmogLocation:IsRangedSlot() then
						actor:SetSheathedCategory(slotID, slotInfo and slotInfo.sheatheCategory or Enum.TransmogOutfitSlotOptionSheatheCategory.Default);
					end
				end
			end
		end
	end

	-- Select valid slot now that everything has updated if needed.
	if not self.selectedSlotData then
		self:SetInitialSelectedSlot();
	end

	self:ApplyAuraVisualKits(actor);
	self:RefreshSmartNavJumps();
end

function TransmogCharacterMixin:RefreshSelectedSlot()
	if not self.selectedSlotData then
		return;
	end

	local slotFrame = self:GetSlotFrame(self.selectedSlotData.transmogLocation:GetSlot(), self.selectedSlotData.transmogLocation:GetType());
	if slotFrame then
		local forceRefresh = true;
		TransmogFrame:SelectSlot(slotFrame, forceRefresh);
	end
end

function TransmogCharacterMixin:RefreshSmartNavJumps()
	local leftSlotButtons = self.LeftSlots:GetLayoutChildren();
	local rightSlotButtons = self.RightSlots:GetLayoutChildren();
	local bottomSlotButtons = self.BottomSlots:GetLayoutChildren();

	-- Clear previous overrides
	for _, button in ipairs(leftSlotButtons) do
		SmartNavigation_ClearJumpNavigationOverrides(button);
	end
	
	for _, button in ipairs(bottomSlotButtons) do
		SmartNavigation_ClearJumpNavigationOverrides(button);
	end

	for _, button in ipairs(rightSlotButtons) do
		SmartNavigation_ClearJumpNavigationOverrides(button);
	end

	-- Add slot jump overrides
	local lastLeftSlotButton = leftSlotButtons[#leftSlotButtons];
	local firstBottomSlotButton = bottomSlotButtons[1];
	local lastBottomSlotButton = bottomSlotButtons[#bottomSlotButtons];
	
	local lastRightSlotButton = rightSlotButtons[#rightSlotButtons];

	SmartNavigation_AddJumpNavigationOverride(lastBottomSlotButton, SMART_NAV_INPUT_DIRECTION.RIGHT, lastRightSlotButton);
	SmartNavigation_AddBidirectionalJumpNavigationOverride(lastLeftSlotButton, SMART_NAV_INPUT_DIRECTION.DOWN, firstBottomSlotButton);

	SmartNavigation_AddBidirectionalJumpNavigationOverride(leftSlotButtons[2], SMART_NAV_INPUT_DIRECTION.RIGHT, rightSlotButtons[1]);
	SmartNavigation_AddBidirectionalJumpNavigationOverride(leftSlotButtons[3], SMART_NAV_INPUT_DIRECTION.RIGHT, rightSlotButtons[2]);
	SmartNavigation_AddBidirectionalJumpNavigationOverride(leftSlotButtons[4], SMART_NAV_INPUT_DIRECTION.RIGHT, rightSlotButtons[3]);
	SmartNavigation_AddBidirectionalJumpNavigationOverride(leftSlotButtons[5], SMART_NAV_INPUT_DIRECTION.RIGHT, rightSlotButtons[4]);
	SmartNavigation_AddJumpNavigationOverride(leftSlotButtons[6], SMART_NAV_INPUT_DIRECTION.RIGHT, rightSlotButtons[4]);
	SmartNavigation_AddJumpNavigationOverride(bottomSlotButtons[2], SMART_NAV_INPUT_DIRECTION.UP, lastLeftSlotButton);
end

function TransmogCharacterMixin:SetInitialSelectedSlot()
	local function FindValidSlotToSelect(slotsParent)
		for _index, slotFrame in ipairs(slotsParent:GetLayoutChildren()) do
			if slotFrame:IsEnabled() and slotFrame:GetTransmogLocation():IsAppearance() then
				local fromOnClick = false;
				slotFrame:OnSelect(fromOnClick);
				return true;
			end
		end
		return false;
	end

	local selectionFound = FindValidSlotToSelect(self.LeftSlots);

	if not selectionFound then
		selectionFound = FindValidSlotToSelect(self.BottomSlots);
	end

	if not selectionFound then
		selectionFound = FindValidSlotToSelect(self.RightSlots);
	end

	return selectionFound;
end

function TransmogCharacterMixin:ShouldForceRefreshOnSlotUpdate(slotData)
	if not C_PaperDollInfo.IsRangedSlotShown() or
	not self.selectedSlotData or
	not self.selectedSlotData.transmogLocation then
		return false
	end

	local selectedDataRanged = self.selectedSlotData.transmogLocation:IsRangedSlot();
	local selectedDataEitherHand = self.selectedSlotData.transmogLocation:IsEitherHand();

	local slotDataRanged = slotData.transmogLocation:IsRangedSlot();
	local slotDataEitherHand = slotData.transmogLocation:IsEitherHand();

	if  (selectedDataEitherHand and not slotDataEitherHand) or -- Came from MhOh - going to Ranged / Gear
		(selectedDataRanged and not slotDataRanged) or -- Came from Ranged - going to MhOh / Gear
		((not selectedDataEitherHand and not selectedDataRanged) and (slotDataEitherHand or slotDataRanged)) then -- Came from Gear - going to MhOh / Ranged
		return true;
	end

	return false;
end

function TransmogCharacterMixin:UpdateSlot(slotData, forceRefresh)
	if not slotData then
		self:SetSelectedSlotData(nil);
		return;
	end

	if not self.selectedSlotData or (slotData.transmogLocation and self.selectedSlotData.transmogLocation and not slotData.transmogLocation:IsEqual(self.selectedSlotData.transmogLocation)) then
		if self.selectedSlotData and self.selectedSlotData.transmogLocation:IsEitherHand() and not GetCVarBitfield("closedInfoFramesAccountWide", Enum.FrameTutorialAccount.TransmogWeaponOptions) then
			-- If the previous selected slot was either hand slot, and the associated help tip hasn't been acknowledged, mark it as seen as it should have been viewed by now.
			HelpTip:HideAllSystem("TransmogCharacter");
		end

		forceRefresh = self:ShouldForceRefreshOnSlotUpdate(slotData);

		self:SetSelectedSlotData(slotData);
		local showHelptip = self.selectedSlotData.transmogLocation:IsEitherHand() and not GetCVarBitfield("closedInfoFramesAccountWide", Enum.FrameTutorialAccount.TransmogWeaponOptions);
		for slotFrame in self.CharacterAppearanceSlotFramePool:EnumerateActive() do
			local selected = slotFrame.slotData.transmogLocation and self.selectedSlotData.transmogLocation and slotFrame.slotData.transmogLocation:IsEqual(self.selectedSlotData.transmogLocation);
			slotFrame:SetSelected(selected);

			if showHelptip and selected then
				-- Help tip parent is dependent on if the flyout dropdown is shown or not.
				local helpTipParent = slotFrame.FlyoutDropdown:IsShown() and slotFrame.FlyoutDropdown or slotFrame;
				HelpTip:Show(helpTipParent, self.HELPTIP_INFO);
			end
		end

		for slotFrame in self.CharacterIllusionSlotFramePool:EnumerateActive() do
			slotFrame:SetSelected(slotFrame.slotData.transmogLocation and self.selectedSlotData.transmogLocation and slotFrame.slotData.transmogLocation:IsEqual(self.selectedSlotData.transmogLocation));
		end

		if forceRefresh then
			self:RefreshSlots();
		end
	elseif forceRefresh then
		self:SetSelectedSlotData(slotData);
		-- Refresh the visuals on the actor.
		self:RefreshSlots();
	end
end

function TransmogCharacterMixin:GetSelectedSlotData()
	return self.selectedSlotData;
end

function TransmogCharacterMixin:SetSelectedSlotData(slotData)
	self.selectedSlotData = slotData;
end

function TransmogCharacterMixin:GetSlotFrame(slot, type)
	for slotFrame in self.CharacterAppearanceSlotFramePool:EnumerateActive() do
		if slotFrame.slotData.transmogLocation and slotFrame.slotData.transmogLocation:GetSlot() == slot and slotFrame.slotData.transmogLocation:GetType() == type then
			return slotFrame;
		end
	end

	for slotFrame in self.CharacterIllusionSlotFramePool:EnumerateActive() do
		if slotFrame.slotData.transmogLocation and slotFrame.slotData.transmogLocation:GetSlot() == slot and slotFrame.slotData.transmogLocation:GetType() == type then
			return slotFrame;
		end
	end

	return nil;
end

function TransmogCharacterMixin:GetCurrentTransmogInfo()
	local transmogInfo = {};
	for slotFrame in self.CharacterAppearanceSlotFramePool:EnumerateActive() do
		local transmogLocation = slotFrame:GetTransmogLocation();
		local slotInfo = slotFrame:GetSlotInfo();
		if transmogLocation and not transmogLocation:IsSecondary() and slotInfo and slotInfo.transmogID ~= Constants.Transmog.NoTransmogID then
			transmogInfo[transmogLocation] = {
				transmogID = slotInfo.transmogID,
				hasPending = slotInfo.hasPending
			};
		end

		local illusionSlotFrame = slotFrame:GetIllusionSlotFrame();
		if illusionSlotFrame then
			local illusionTransmogLocation = illusionSlotFrame:GetTransmogLocation();
			local illusionSlotInfo = illusionSlotFrame:GetSlotInfo();

			if illusionTransmogLocation and not illusionTransmogLocation:IsSecondary() and illusionSlotInfo and illusionSlotInfo.transmogID ~= Constants.Transmog.NoTransmogID then
				transmogInfo[illusionTransmogLocation] = {
					transmogID = illusionSlotInfo.transmogID,
					hasPending = illusionSlotInfo.hasPending
				};
			end
		end
	end

	return transmogInfo;
end

function TransmogCharacterMixin:GetCurrentTransmogIcons()
	local transmogIcons = {};
	for slotFrame in self.CharacterAppearanceSlotFramePool:EnumerateActive() do
		local slotFrameIcons = slotFrame:GetCurrentIcons();
		for _index, slotFrameIcon in ipairs(slotFrameIcons) do
			table.insert(transmogIcons, slotFrameIcon);
		end
	end

	return transmogIcons;
end

-- Used for custom set data formats.
function TransmogCharacterMixin:GetItemTransmogInfoList()
	local actor = self.ModelScene:GetPlayerActor();
	if not actor then
		return nil;
	end

	return actor:GetItemTransmogInfoList();
end

function TransmogCharacterMixin:GetFirstButtonForSection(isStickNavigation, direction)
	local slots = self.LeftSlots;
	-- D-pad entry from the wardrobe should land on the adjacent side of the character preview
	if isStickNavigation == false and direction and direction < 0 then
		slots = self.RightSlots;
	end

	local slotButtons = slots:GetLayoutChildren();
	return slotButtons and slotButtons[1];
end

function TransmogCharacterMixin:SetZoomAndRotateSpeeds(rotation, zoom)
	self.rotationSpeed = rotation * GAMEPAD_ROTATION_SPEED;
	self.zoomSpeed = zoom * GAMEPAD_ZOOM_SPEED;

	if rotation ~= 0 or zoom ~= 0 then
		self:SetScript("OnUpdate", self.OnUpdate);
	else
		self:SetScript("OnUpdate", nil);
	end
end

function TransmogCharacterMixin:OnUpdate(elapsed)
	local camera = self.ModelScene:GetActiveCamera();
	if camera then
		camera:AdjustYaw(self.rotationSpeed * elapsed, 0);
		camera:ZoomBy(self.zoomSpeed * elapsed);
	end
end

TransmogWardrobeMixin = {
	HELPTIP_INFO = {
		[Enum.FrameTutorialAccount.TransmogSets] =
		{
			text = TRANSMOG_SETS_HELPTIP,
			buttonStyle = HelpTip.ButtonStyle.Close,
			targetPoint = HelpTip.Point.BottomEdgeCenter,
			alignment = HelpTip.Alignment.Center,
			offsetY = 5,
			system = "TransmogWardrobe",
			acknowledgeOnHide = true,
			cvarBitfield = "closedInfoFramesAccountWide",
			bitfieldFlag = Enum.FrameTutorialAccount.TransmogSets
		},
		[Enum.FrameTutorialAccount.TransmogCustomSets] =
		{
			text = TRANSMOG_CUSTOM_SETS_HELPTIP,
			buttonStyle = HelpTip.ButtonStyle.Close,
			targetPoint = HelpTip.Point.BottomEdgeCenter,
			alignment = HelpTip.Alignment.Center,
			offsetY = 5,
			system = "TransmogWardrobe",
			acknowledgeOnHide = true,
			cvarBitfield = "closedInfoFramesAccountWide",
			bitfieldFlag = Enum.FrameTutorialAccount.TransmogCustomSets
		},
		[Enum.FrameTutorialAccount.TransmogSituations] =
		{
			text = TRANSMOG_SITUATIONS_HELPTIP,
			buttonStyle = HelpTip.ButtonStyle.Close,
			targetPoint = HelpTip.Point.BottomEdgeCenter,
			alignment = HelpTip.Alignment.Center,
			offsetY = 5,
			system = "TransmogWardrobe",
			acknowledgeOnHide = true,
			cvarBitfield = "closedInfoFramesAccountWide",
			bitfieldFlag = Enum.FrameTutorialAccount.TransmogSituations
		},
		[Enum.FrameTutorialAccount.TransmogCustomSetsMigration] =
		{
			text = TRANSMOG_CUSTOM_SETS_MIGRATION_HELPTIP,
			buttonStyle = HelpTip.ButtonStyle.Close,
			targetPoint = HelpTip.Point.BottomEdgeCenter,
			alignment = HelpTip.Alignment.Center,
			offsetY = 5,
			system = "TransmogWardrobe",
			acknowledgeOnHide = true,
			cvarBitfield = "closedInfoFramesAccountWide",
			bitfieldFlag = Enum.FrameTutorialAccount.TransmogCustomSetsMigration
		}
	};
};

function TransmogWardrobeMixin:OnLoad()
	TabSystemOwnerMixin.OnLoad(self);
	self:SetTabSystem(self.TabHeaders);

	self.itemsTabID = self:AddNamedTab(TRANSMOG_TAB_ITEMS, self.TabContent.ItemsFrame);
	self.setsTabID = self:AddNamedTab(TRANSMOG_TAB_SETS, self.TabContent.SetsFrame);
	self.customSetsTabID = self:AddNamedTab(TRANSMOG_TAB_CUSTOM_SETS, self.TabContent.CustomSetsFrame);
	self.situationsTabID = self:AddNamedTab(TRANSMOG_TAB_SITUATIONS, self.TabContent.SituationsFrame);

	self:UpdateTabs();
	self.TabContent.ItemsFrame:Init(self);
	self.TabContent.SetsFrame:Init(self);
	self.TabContent.CustomSetsFrame:Init(self);
end

function TransmogWardrobeMixin:OnShow()
	self:SetToDefaultAvailableTab();

	-- Situation info may have changed in between showing transmog frame.
	self.TabContent.SituationsFrame:Init();
	self:UpdateTabs();
end

function TransmogWardrobeMixin:OnHide()
	self.TabContent.ItemsFrame:Reset();
end

function TransmogWardrobeMixin:UpdateTabs()
	self.TabHeaders:SetTabShown(self.itemsTabID, true);
	self.TabHeaders:SetTabShown(self.setsTabID, C_TransmogSets:HasAnyValidSets());
	self.TabHeaders:SetTabShown(self.customSetsTabID, true);
	self.TabHeaders:SetTabShown(self.situationsTabID, true);
end

function TransmogWardrobeMixin:SetToDefaultAvailableTab()
	self:SetToItemsTab();
end

function TransmogWardrobeMixin:SetToItemsTab()
	if TabSystemOwnerMixin.GetTab(self) ~= self.itemsTabID then
		self:SetTab(self.itemsTabID);
	end
end

function TransmogWardrobeMixin:SetTab(tabID)
	TabSystemOwnerMixin.SetTab(self, tabID);

	self:CheckShowHelptips(tabID);

	if InputUtil.IsGamepadUIEnabled() then
		local targetButton = self:GetFirstButtonForTab();
		SmartNavigation:SelectButton(targetButton);

		TransmogFrame.wardrobeFooter:Refresh();
		TransmogFrame:RefreshTabIndicators();
	end
end

function TransmogWardrobeMixin:CheckShowHelptips(tabID)
	-- Hide any showing wardrobe helptips.
	HelpTip:HideAllSystem("TransmogWardrobe");

	local helpTipParent = self:GetTabButton(tabID);
	local bitfieldFlag;

	-- Only show custom set migration helptip if the player has any custom sets, otherwise mark it as seen and check the other tips.
	if not GetCVarBitfield("closedInfoFramesAccountWide", Enum.FrameTutorialAccount.TransmogCustomSetsMigration) then
		local customSets = C_TransmogCollection.GetCustomSets();
		if #customSets > 0 then
			bitfieldFlag = Enum.FrameTutorialAccount.TransmogCustomSetsMigration;
			helpTipParent = self:GetTabButton(self.customSetsTabID);
		else
			local helptipInfo = self.HELPTIP_INFO[Enum.FrameTutorialAccount.TransmogCustomSetsMigration];
			if helptipInfo then
				SetCVarBitfield(helptipInfo.cvarBitfield, helptipInfo.bitfieldFlag, true);
			end
		end
	end

	if not bitfieldFlag then
		if tabID == self.setsTabID then
			bitfieldFlag = Enum.FrameTutorialAccount.TransmogSets;
		elseif tabID == self.customSetsTabID then
			bitfieldFlag = Enum.FrameTutorialAccount.TransmogCustomSets;
		elseif tabID == self.situationsTabID then
			bitfieldFlag = Enum.FrameTutorialAccount.TransmogSituations;
		end
	end

	if bitfieldFlag and not GetCVarBitfield("closedInfoFramesAccountWide", bitfieldFlag) then
		local helptipInfo = self.HELPTIP_INFO[bitfieldFlag];
		if not helptipInfo then
			return;
		end

		HelpTip:Show(helpTipParent, helptipInfo);
	end
end

function TransmogWardrobeMixin:UpdateSlot(slotData, forceRefresh)
	self.TabContent.ItemsFrame:UpdateSlot(slotData, forceRefresh);
	self:SetToItemsTab();
end

function TransmogWardrobeMixin:GetFirstButtonForSection()
	local currentTabID = self:GetTab();
	return self:GetFirstButtonForTab(currentTabID);
end

function TransmogWardrobeMixin:GetFirstButtonForTab()
	SmartNavigation:RefreshButtonGroups();
	local targetButton;

	if TabSystemOwnerMixin.GetTab(self) == self.itemsTabID then
		local wardrobeItems = self.TabContent.ItemsFrame.PagedContent:GetFrames();
		targetButton = wardrobeItems[1] or self.TabContent.ItemsFrame.DisplayTypes.DisplayTypeUnassignedButton;
	elseif TabSystemOwnerMixin.GetTab(self) == self.setsTabID then
		local wardrobeSets = self.TabContent.SetsFrame.PagedContent:GetFrames();
		targetButton = wardrobeSets[1] or nil;
	elseif TabSystemOwnerMixin.GetTab(self) == self.customSetsTabID then
		local customWardrobeSets = self.TabContent.CustomSetsFrame.PagedContent:GetFrames();
		targetButton = customWardrobeSets[1] or self.TabContent.CustomSetsFrame.NewCustomSetButton;
	elseif TabSystemOwnerMixin.GetTab(self) == self.situationsTabID then
		targetButton = self.TabContent.SituationsFrame.DefaultsButton;
	end

	return targetButton;
end

TransmogWardrobeItemsMixin = {
	DYNAMIC_EVENTS = {
		"TRANSMOG_SEARCH_UPDATED",
		"TRANSMOG_COLLECTION_UPDATED",
		"UI_SCALE_CHANGED",
		"DISPLAY_SIZE_CHANGED",
		"TRANSMOG_COLLECTION_CAMERA_UPDATE",
		"VIEWED_TRANSMOG_OUTFIT_CHANGED",
		"VIEWED_TRANSMOG_OUTFIT_SLOT_REFRESH",
		"VIEWED_TRANSMOG_OUTFIT_SECONDARY_SLOTS_CHANGED",
		"VIEWED_TRANSMOG_OUTFIT_SLOT_SAVE_SUCCESS",
		"PLAYER_EQUIPMENT_CHANGED"
	};
	COLLECTION_TEMPLATES = {
		["COLLECTION_ITEM"] = { template = "TransmogItemModelTemplate", initFunc = TransmogItemModelMixin.Init, resetFunc = TransmogItemModelMixin.Reset }
	};
	WEAPON_DROPDOWN_WIDTH = 168;
	WEAPON_SHEATHE_DROPDOWN_WIDTH = 190;
};

function TransmogWardrobeItemsMixin:OnLoad()
	self:InitFilterButton();
	self.PagedContent:SetElementTemplateData(self.COLLECTION_TEMPLATES);
	self.SearchBox:SetSearchType(self.searchType);
	self.WeaponDropdown:SetWidth(self.WEAPON_DROPDOWN_WIDTH);
	self.WeaponSheatheDropdown:SetWidth(self.WEAPON_SHEATHE_DROPDOWN_WIDTH);

	local function SetPendingDisplayTypeForSlot(displayType)
		local selectedSlotData = self:GetSelectedSlotCallback();
		if not selectedSlotData or not selectedSlotData.transmogLocation then
			return;
		end

		local transmogID = Constants.Transmog.NoTransmogID;
		C_TransmogOutfitInfo.SetPendingTransmog(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.transmogLocation:GetType(), selectedSlotData.currentOptionInfo.type, transmogID, displayType);
	end

	local displayTypeUnassignedButton = self.DisplayTypes.DisplayTypeUnassignedButton;
	local displayTypeEquippedButton = self.DisplayTypes.DisplayTypeEquippedButton;

	displayTypeUnassignedButton.SavedFrame.Anim:SetScript("OnFinished", function()
		displayTypeUnassignedButton.SavedFrame:Hide();
	end);

	displayTypeUnassignedButton:SetScript("OnLeave", GameTooltip_Hide);

	displayTypeUnassignedButton:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.UI_TRANSMOG_ITEM_CLICK);
		SetPendingDisplayTypeForSlot(Enum.TransmogOutfitDisplayType.Unassigned);
	end);

	displayTypeEquippedButton.SavedFrame.Anim:SetScript("OnFinished", function()
		displayTypeEquippedButton.SavedFrame:Hide();
	end);

	displayTypeEquippedButton:SetScript("OnEnter", function(button)
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT");
		GameTooltip_AddHighlightLine(GameTooltip, TRANSMOG_SLOT_DISPLAY_TYPE_EQUIPPED);
		GameTooltip_AddNormalLine(GameTooltip, TRANSMOG_SLOT_DISPLAY_TYPE_EQUIPPED_TOOLTIP);
		GameTooltip:Show();
	end);

	displayTypeEquippedButton:SetScript("OnLeave", GameTooltip_Hide);

	displayTypeEquippedButton:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.UI_TRANSMOG_ITEM_CLICK);
		SetPendingDisplayTypeForSlot(Enum.TransmogOutfitDisplayType.Equipped);
	end);

	self.SecondaryAppearanceToggle.Checkbox:SetScript("OnClick", function(button)
		local selectedSlotData = self:GetSelectedSlotCallback();
		if not selectedSlotData or not selectedSlotData.transmogLocation then
			return;
		end

		local toggledOn = button:GetChecked();
		if toggledOn then
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
		else
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF);
		end
		C_TransmogOutfitInfo.SetSecondarySlotState(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.currentOptionInfo.type, toggledOn);
		self.SecondaryAppearanceToggle.Text:SetFontObject(toggledOn and "GameFontHighlight" or "GameFontNormal");
	end);

	self:Reset();
	self.DisplayTypes:Layout();
end

function TransmogWardrobeItemsMixin:OnShow()
	local hasAlternateForm, inAlternateForm = C_PlayerInfo.GetAlternateFormInfo();
	if hasAlternateForm then
		self:RegisterUnitEvent("UNIT_FORM_CHANGED", "player");
		self.inAlternateForm = inAlternateForm;
	end
	FrameUtil.RegisterFrameForEvents(self, self.DYNAMIC_EVENTS);

	self:Refresh();
end

function TransmogWardrobeItemsMixin:OnHide()
	self:UnregisterEvent("UNIT_FORM_CHANGED");
	FrameUtil.UnregisterFrameForEvents(self, self.DYNAMIC_EVENTS);
end

function TransmogWardrobeItemsMixin:OnEvent(event, ...)
	if event == "UNIT_FORM_CHANGED" then
		self:HandleFormChanged();
	elseif event == "TRANSMOG_SEARCH_UPDATED" then
		local searchType, collectionType = ...;
		if searchType == self.searchType and collectionType == self.activeCategoryID then
			self:RefreshCollectionEntries();

			if self.jumpToTransmogID then
				self:PageToTransmogID(self.jumpToTransmogID);
				self.jumpToTransmogID = nil;
			end
		end
	elseif event == "TRANSMOG_COLLECTION_UPDATED" then
		self:RefreshCollectionEntries();
	elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" or event == "TRANSMOG_COLLECTION_CAMERA_UPDATE" then
		self:RefreshCameras();
	elseif event == "VIEWED_TRANSMOG_OUTFIT_CHANGED" then
		self:RefreshActiveSlotTitle();
		self:RefreshDisplayTypeButtons();
		self:RefreshSecondaryAppearanceToggle();
		self:RefreshCameras();
		self:RefreshPagedEntry();
	elseif event == "VIEWED_TRANSMOG_OUTFIT_SLOT_REFRESH" then
		self:RefreshDisplayTypeButtons();
		self:RefreshCollectionEntries();
		self:RefreshWeaponSheatheDropdown();
	elseif event == "VIEWED_TRANSMOG_OUTFIT_SECONDARY_SLOTS_CHANGED" then
		self:RefreshActiveSlotTitle();
		self:RefreshCameras();
	elseif event == "VIEWED_TRANSMOG_OUTFIT_SLOT_SAVE_SUCCESS" then
		local slot, type, option = ...;
		local selectedSlotData = self:GetSelectedSlotCallback();
		if not selectedSlotData or not selectedSlotData.transmogLocation then
			return;
		end

		-- Already set to true, do not stomp if multiple slots are changing.
		if self:GetOutfitSlotSavedState() then
			return;
		end

		local outfitSlotSaved = selectedSlotData.transmogLocation:GetSlot() == slot and selectedSlotData.transmogLocation:GetType() == type and selectedSlotData.currentOptionInfo.type == option;
		self:SetOutfitSlotSavedState(outfitSlotSaved);
	elseif event == "PLAYER_EQUIPMENT_CHANGED" then
		self:RefreshDisplayTypeButtons();
	end
end

function TransmogWardrobeItemsMixin:OnKeyDown(key)
	if key == WARDROBE_PREV_VISUAL_KEY or key == WARDROBE_NEXT_VISUAL_KEY or key == WARDROBE_UP_VISUAL_KEY or key == WARDROBE_DOWN_VISUAL_KEY then
		self:UpdateSelectedVisualFromKeyPress(key);
		return false;
	end
	return true;
end

function TransmogWardrobeItemsMixin:Init(wardrobeCollection)
	self.wardrobeCollection = wardrobeCollection;
end

function TransmogWardrobeItemsMixin:InitFilterButton()
	self.FilterButton:SetText(SOURCES);

	self.FilterButton:SetupMenu(function(_dropdown, rootDescription)
		rootDescription:SetTag("MENU_TRANSMOG_ITEMS_FILTER");

		rootDescription:CreateButton(CHECK_ALL, function()
			C_TransmogCollection.SetAllSourceTypeFilters(true);
			return MenuResponse.Refresh;
		end);

		rootDescription:CreateButton(UNCHECK_ALL, function()
			C_TransmogCollection.SetAllSourceTypeFilters(false);
			return MenuResponse.Refresh;
		end);

		local function IsChecked(filter)
			return C_TransmogCollection.IsSourceTypeFilterChecked(filter);
		end

		local function SetChecked(filter)
			C_TransmogCollection.SetSourceTypeFilter(filter, not IsChecked(filter));
		end

		for filterIndex = 1, C_TransmogCollection.GetNumTransmogSources() do
			if (C_TransmogCollection.IsValidTransmogSource(filterIndex)) then
				rootDescription:CreateCheckbox(_G["TRANSMOG_SOURCE_"..filterIndex], IsChecked, SetChecked, filterIndex);
			end
		end
	end);

	self.FilterButton:SetIsDefaultCallback(function()
		return C_TransmogCollection.IsUsingDefaultFilters();
	end);

	self.FilterButton:SetDefaultCallback(function()
		return C_TransmogCollection.SetDefaultFilters();
	end);
end

function TransmogWardrobeItemsMixin:Reset()
	self.activeCategoryID = nil;
	self.lastWeaponCategoryID = nil;
	self.transmogLocation = nil;
	self.weaponSheatheCategoryID = nil;
	self.itemCollectionEntries = nil;
	self.chosenVisualSources = {};
	self.PagedContent:SetDataProvider(CreateDataProvider());
end

function TransmogWardrobeItemsMixin:HandleFormChanged()
	if IsUnitModelReadyForUI("player") then
		local _hasAlternateForm, inAlternateForm = C_PlayerInfo.GetAlternateFormInfo();
		if self.inAlternateForm ~= inAlternateForm then
			self.inAlternateForm = inAlternateForm;
			self:RefreshCollectionEntries();
		end
	end
end

function TransmogWardrobeItemsMixin:Refresh()
	self:RefreshActiveSlotTitle();
	self:RefreshFilterButtons();
	self:RefreshWeaponDropdown();
	self:RefreshDisplayTypeButtons();
	self:RefreshSecondaryAppearanceToggle();
	self:RefreshWeaponSheatheDropdown();
	self:RefreshCollectionEntries();
end

function TransmogWardrobeItemsMixin:RefreshActiveSlotTitle()
	local selectedSlotData = self:GetSelectedSlotCallback();
	if not selectedSlotData or not selectedSlotData.transmogLocation then
		self.ActiveSlotTitle:SetText("");
		return;
	end

	local slot = _G[selectedSlotData.transmogLocation:GetSlotName()];
	local option = nil;
	if selectedSlotData.transmogLocation:IsIllusion() then
		slot = WEAPON_ENCHANTMENT;
	else
		-- Use option name if set.
		-- Use different names if slots are split.
		if selectedSlotData.currentOptionInfo.type ~= Enum.TransmogOutfitSlotOption.None then
			option = selectedSlotData.currentOptionInfo.name;
		elseif C_TransmogOutfitInfo.GetSecondarySlotState(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.currentOptionInfo.type) then
			if selectedSlotData.transmogLocation:GetSlot() == Enum.TransmogOutfitSlot.ShoulderRight then
				slot = RIGHTSHOULDERSLOT;
			elseif selectedSlotData.transmogLocation:GetSlot() == Enum.TransmogOutfitSlot.ShoulderLeft then
				slot = LEFTSHOULDERSLOT;
			end
		end
	end

	local formattedTitle = slot;
	if option then
		formattedTitle = TRANSMOG_ACTIVE_SLOT_TITLE_FORMAT:gsub("$slot", slot);
		formattedTitle = formattedTitle:gsub("$option", option);
	end
	self.ActiveSlotTitle:SetText(formattedTitle);
end

function TransmogWardrobeItemsMixin:RefreshFilterButtons()
	local selectedSlotData = self:GetSelectedSlotCallback();
	if not selectedSlotData or not selectedSlotData.transmogLocation or selectedSlotData.transmogLocation:IsIllusion() then
		self.SearchBox:Hide();
		self.FilterButton:Hide();
		return;
	end

	self.SearchBox:Show();
	self.FilterButton:Show();

	-- Reapply current search, in case the collection has changed.
	self.SearchBox:UpdateSearch();
end

function TransmogWardrobeItemsMixin:RefreshWeaponDropdown()
	if not self.activeCategoryID then
		self.WeaponDropdown:Hide();
		return;
	end

	local selectedSlotData = self:GetSelectedSlotCallback();
	if not selectedSlotData or not selectedSlotData.transmogLocation or selectedSlotData.transmogLocation:IsIllusion() then
		self.WeaponDropdown:Hide();
		return;
	end

	local activeCollectionInfo = C_TransmogOutfitInfo.GetCollectionInfoForSlotAndOption(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.currentOptionInfo.type, self.activeCategoryID);
	if not activeCollectionInfo or not activeCollectionInfo.isWeapon then
		self.WeaponDropdown:Hide();
		return;
	end

	local validCategories = {};
	for categoryID = FIRST_TRANSMOG_COLLECTION_WEAPON_TYPE, LAST_TRANSMOG_COLLECTION_WEAPON_TYPE do
		local collectionInfo = C_TransmogOutfitInfo.GetCollectionInfoForSlotAndOption(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.currentOptionInfo.type, categoryID);
		if collectionInfo and collectionInfo.isWeapon then
			validCategories[categoryID] = collectionInfo.name;
		end
	end

	-- Only show weapon dropdown if there are more than 1 options to choose from.
	if table.count(validCategories) <= 1 then
		self.WeaponDropdown:Hide();
		return;
	end

	self.WeaponDropdown:Show();

	local function IsSelected(categoryID)
		return categoryID == self.activeCategoryID;
	end

	local function SetSelected(categoryID)
		if categoryID ~= self.activeCategoryID then
			self:SetActiveCategory(categoryID);

			-- Reapply current search on new collection.
			self:RefreshFilterButtons();
		end
	end

	self.WeaponDropdown:SetupMenu(function(_dropdown, rootDescription)
		rootDescription:SetTag("MENU_TRANSMOG_WEAPONS_FILTER");

		for categoryID, name in pairs(validCategories) do
			rootDescription:CreateRadio(name, IsSelected, SetSelected, categoryID);
		end
	end);
end

function TransmogWardrobeItemsMixin:RefreshDisplayTypeButtons()
	local unassignedButton = self.DisplayTypes.DisplayTypeUnassignedButton;
	local equippedButton = self.DisplayTypes.DisplayTypeEquippedButton;

	local selectedSlotData = self:GetSelectedSlotCallback();
	if not selectedSlotData or not selectedSlotData.transmogLocation then
		unassignedButton:Hide();
		equippedButton:Hide();
		return;
	end

	local outfitSlotInfo = C_TransmogOutfitInfo.GetViewedOutfitSlotInfo(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.transmogLocation:GetType(), selectedSlotData.currentOptionInfo.type);
	if not outfitSlotInfo then
		unassignedButton:Hide();
		equippedButton:Hide();
		return;
	end

	-- Slightly different logic if the current weapon option is an artifact option.
	local artifactOptionSelected = false;
	local artifactOptionsInfo = selectedSlotData.artifactOptionsInfo;
	if not artifactOptionsInfo and selectedSlotData.transmogLocation:IsIllusion() then
		-- Illusions have no knowledge of possible weapon options, try to grab them here.
		local _optionsInfo;
		_optionsInfo, artifactOptionsInfo = C_TransmogOutfitInfo.GetOptionsForSlot(selectedSlotData.transmogLocation:GetSlot());
	end

	if artifactOptionsInfo then
		for _index, artifactOptionInfo in ipairs(artifactOptionsInfo) do
			if artifactOptionInfo.type == selectedSlotData.currentOptionInfo.type then
				artifactOptionSelected = true;
				break;
			end
		end
	end

	unassignedButton:Show();
	equippedButton:SetShown(not artifactOptionSelected);

	local function SetDisplayTypeButtonState(displayTypeButton, selected)
		local stateAtlas;
		if selected then
			displayTypeButton.IconFrame.Border:SetAtlas("transmog-appearance-circFrame-active", TextureKitConstants.UseAtlasSize);
			displayTypeButton:SetNormalAtlas("common-button-tertiary-depressed-normal", TextureKitConstants.IgnoreAtlasSize);
			displayTypeButton:SetNormalFontObject("GameFontHighlight");

			if outfitSlotInfo.hasPending then
				stateAtlas = "common-button-tertiary-depressed-normal-glow-purple";
			else
				stateAtlas = "common-button-tertiary-depressed-normal-purple";
			end
		else
			displayTypeButton.IconFrame.Border:SetAtlas("transmog-appearance-circframe", TextureKitConstants.UseAtlasSize);
			displayTypeButton:SetNormalAtlas("common-button-tertiary-normal", TextureKitConstants.IgnoreAtlasSize);
			displayTypeButton:SetNormalFontObject("GameFontNormal");
		end

		if stateAtlas then
			displayTypeButton.StateTexture:SetAtlas(stateAtlas, TextureKitConstants.IgnoreAtlasSize);
			displayTypeButton.StateTexture:Show();

			if outfitSlotInfo.hasPending then
				displayTypeButton.PendingFrame:Show();
				displayTypeButton.PendingFrame.Anim:Restart();
			else
				displayTypeButton.PendingFrame.Anim:Stop();
				displayTypeButton.PendingFrame:Hide();
			end

			if self:GetOutfitSlotSavedState() then
				displayTypeButton.SavedFrame:Show();
				displayTypeButton.SavedFrame.Anim:Restart();

				local outfitSlotSaved = false;
				self:SetOutfitSlotSavedState(outfitSlotSaved);
			end
		else
			displayTypeButton.StateTexture:Hide();

			displayTypeButton.PendingFrame.Anim:Stop();
			displayTypeButton.PendingFrame:Hide();
		end

		-- Do not show hover or click states when selected.
		displayTypeButton:SetEnabled(not selected);
	end

	local unassignedAtlas;
	if selectedSlotData.transmogLocation:IsIllusion() then
		unassignedAtlas = "transmog-appearance-unassigned-enchant";
	else
		unassignedAtlas = C_TransmogOutfitInfo.GetUnassignedDisplayAtlasForSlot(selectedSlotData.transmogLocation:GetSlot());
	end

	-- Unassigned Button.
	local buttonText = artifactOptionSelected and TRANSMOG_SLOT_DISPLAY_TYPE_UNASSIGNED_ARTIFACT or TRANSMOG_SLOT_DISPLAY_TYPE_UNASSIGNED;
	local tooltipText = artifactOptionSelected and TRANSMOG_SLOT_DISPLAY_TYPE_UNASSIGNED_ARTIFACT_TOOLTIP or TRANSMOG_SLOT_DISPLAY_TYPE_UNASSIGNED_TOOLTIP;

	unassignedButton:SetText(buttonText);
	unassignedButton:SetScript("OnEnter", function(button)
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT");
		GameTooltip_AddHighlightLine(GameTooltip, buttonText);
		GameTooltip_AddNormalLine(GameTooltip, tooltipText);
		GameTooltip:Show();
	end);

	unassignedButton.IconFrame.Icon:SetAtlas(unassignedAtlas, TextureKitConstants.UseAtlasSize);

	local isUnassigned = outfitSlotInfo.displayType == Enum.TransmogOutfitDisplayType.Unassigned;
	SetDisplayTypeButtonState(unassignedButton, isUnassigned);

	-- Equipped Button.
	if equippedButton:IsShown() then
		local equippedIcon = equippedButton.IconFrame.Icon;
		if outfitSlotInfo.warning ~= Enum.TransmogOutfitSlotWarning.Ok then
			equippedIcon:SetAtlas(unassignedAtlas, TextureKitConstants.UseAtlasSize);
		else
			local textureName = GetInventoryItemTexture("player", selectedSlotData.transmogLocation:GetSlotID());
			if textureName then
				equippedIcon:SetTexture(textureName);
			else
				equippedIcon:SetAtlas(unassignedAtlas, TextureKitConstants.UseAtlasSize);
			end
		end

		local isEquipped = outfitSlotInfo.displayType == Enum.TransmogOutfitDisplayType.Equipped;
		SetDisplayTypeButtonState(equippedButton, isEquipped);
	end
end

function TransmogWardrobeItemsMixin:RefreshSecondaryAppearanceToggle()
	local selectedSlotData = self:GetSelectedSlotCallback();
	if not selectedSlotData or not selectedSlotData.transmogLocation then
		return;
	end

	local slot = selectedSlotData.transmogLocation:GetSlot();
	local hasSecondary = C_TransmogOutfitInfo.SlotHasSecondary(slot);
	if hasSecondary then
		self.SecondaryAppearanceToggle:Show();
		local toggledOn = C_TransmogOutfitInfo.GetSecondarySlotState(slot, selectedSlotData.currentOptionInfo.type);
		self.SecondaryAppearanceToggle.Checkbox:SetChecked(toggledOn);
		self.SecondaryAppearanceToggle.Text:SetFontObject(toggledOn and "GameFontHighlight" or "GameFontNormal");
	else
		self.SecondaryAppearanceToggle:Hide();
	end
end

function TransmogWardrobeItemsMixin:RefreshWeaponSheatheDropdown()
	local defaultSheatheCategory = nil;
	self:SetWeaponSheatheCategory(defaultSheatheCategory);

	local selectedSlotData = self:GetSelectedSlotCallback();
	if not selectedSlotData or not selectedSlotData.transmogLocation or selectedSlotData.transmogLocation:IsIllusion() or not (selectedSlotData.transmogLocation:IsEitherHand() or selectedSlotData.transmogLocation:IsRangedSlot()) then
		self.WeaponSheatheDropdown:Hide();
		return;
	end

	local outfitSlotInfo = C_TransmogOutfitInfo.GetViewedOutfitSlotInfo(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.transmogLocation:GetType(), selectedSlotData.currentOptionInfo.type);
	if not outfitSlotInfo or outfitSlotInfo.transmogID == Constants.Transmog.NoTransmogID or outfitSlotInfo.displayType == Enum.TransmogOutfitDisplayType.Unassigned then
		self.WeaponSheatheDropdown:Hide();
		return;
	end

	self:SetWeaponSheatheCategory(outfitSlotInfo.sheatheCategory);

	local categoryInfo = C_TransmogOutfitInfo.GetAllTransmogOutfitOptionSheatheCategoryInfo(outfitSlotInfo.transmogID);
	if not categoryInfo or #categoryInfo <= 1 then
		self.WeaponSheatheDropdown:Hide();
		return;
	end

	self.WeaponSheatheDropdown:Show();

	local function IsSelected(categoryID)
		return categoryID == self.weaponSheatheCategoryID;
	end

	local function SetSelected(categoryID)
		if categoryID ~= self.weaponSheatheCategoryID then
			self:SetWeaponSheatheCategory(categoryID);

			C_TransmogOutfitInfo.SetPendingTransmogSheatheCategory(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.currentOptionInfo.type, self.weaponSheatheCategoryID);
		end
	end

	self.WeaponSheatheDropdown:SetupMenu(function(_dropdown, rootDescription)
		rootDescription:SetTag("MENU_TRANSMOG_WEAPONS_SHEATHE_FILTER");

		for _index, category in ipairs(categoryInfo) do
			rootDescription:CreateRadio(category.categoryName, IsSelected, SetSelected, category.sheatheCategory);
		end
	end);
end

function TransmogWardrobeItemsMixin:RefreshCollectionEntries()
	if not self.transmogLocation or not self.activeCategoryID then
		return;
	end

	if self.transmogLocation:IsIllusion() then
		self.itemCollectionEntries = C_TransmogCollection.GetIllusions(self.activeCategoryID);
	else
		local selectedSlotData = self:GetSelectedSlotCallback();
		self.itemCollectionEntries = C_TransmogCollection.GetCategoryAppearances(self.activeCategoryID, self.transmogLocation:GetData(), selectedSlotData.currentOptionInfo.type);
	end

	local retainCurrentPage = true;
	self:SetCollectionEntries(self.itemCollectionEntries, retainCurrentPage);
end

function TransmogWardrobeItemsMixin:RefreshCameras()
	self.PagedContent:ForEachFrame(function(frame)
		frame:RefreshItemCamera();
	end);
end

function TransmogWardrobeItemsMixin:RefreshPagedEntry()
	local selectedSlotData = self:GetSelectedSlotCallback();
	if not selectedSlotData or not selectedSlotData.transmogLocation then
		return;
	end

	local outfitSlotInfo = C_TransmogOutfitInfo.GetViewedOutfitSlotInfo(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.transmogLocation:GetType(), selectedSlotData.currentOptionInfo.type);
	if not outfitSlotInfo or outfitSlotInfo.displayType == Enum.TransmogOutfitDisplayType.Unassigned or outfitSlotInfo.displayType == Enum.TransmogOutfitDisplayType.Equipped then
		self.PagedContent.PagingControls:SetCurrentPage(1);
	else
		self:PageToTransmogID(outfitSlotInfo.transmogID);
	end
end

function TransmogWardrobeItemsMixin:SelectVisual(visualID)
	if not self.transmogLocation then
		return;
	end

	local sourceID;
	if self.transmogLocation:IsAppearance() then
		local mustBeUsable = true;
		sourceID = self:GetAnAppearanceSourceFromVisual(visualID, mustBeUsable);
	else
		for _index, itemEntry in ipairs(self.itemCollectionEntries) do
			if itemEntry.visualID == visualID then
				sourceID = itemEntry.sourceID;
				break;
			end
		end
	end

	-- Artifacts from other specs will not have something valid
	if sourceID ~= Constants.Transmog.NoTransmogID then
		local selectedSlotData = self:GetSelectedSlotCallback();
		if not selectedSlotData or not selectedSlotData.transmogLocation then
			return;
		end

		local displayType = Enum.TransmogOutfitDisplayType.Assigned;
		if selectedSlotData.transmogLocation:IsAppearance() then
			if C_TransmogCollection.IsAppearanceHiddenVisual(sourceID) then
				displayType = Enum.TransmogOutfitDisplayType.Hidden;
			end
		else
			if C_TransmogCollection.IsSpellItemEnchantmentHiddenVisual(sourceID) then
				displayType = Enum.TransmogOutfitDisplayType.Hidden;
			end
		end
		C_TransmogOutfitInfo.SetPendingTransmog(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.transmogLocation:GetType(), selectedSlotData.currentOptionInfo.type, sourceID, displayType);

		PlaySound(SOUNDKIT.UI_TRANSMOG_ITEM_CLICK);
	end
end

function TransmogWardrobeItemsMixin:UpdateSelectedVisualFromKeyPress(key)
	local selectedSlotData = self:GetSelectedSlotCallback();
	if not selectedSlotData or not selectedSlotData.transmogLocation then
		return;
	end

	-- Keyboard navigation only works if selecting something in the paged grid.
	local outfitSlotInfo = C_TransmogOutfitInfo.GetViewedOutfitSlotInfo(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.transmogLocation:GetType(), selectedSlotData.currentOptionInfo.type);
	if not outfitSlotInfo or outfitSlotInfo.transmogID == NoTransmogID or outfitSlotInfo.displayType == Enum.TransmogOutfitDisplayType.Unassigned or outfitSlotInfo.displayType == Enum.TransmogOutfitDisplayType.Equipped then
		return;
	end

	-- Get the current index relative to the entire displayed collection.
	local startingIndex = self.PagedContent:FindIndexByPredicate(function(elementData)
		if selectedSlotData.transmogLocation:IsAppearance() then
			local mustBeUsable = true;
			local sourceID = self:GetAnAppearanceSourceFromVisual(elementData.appearanceInfo.visualID, mustBeUsable);

			return sourceID == outfitSlotInfo.transmogID;
		else
			return elementData.appearanceInfo.sourceID == outfitSlotInfo.transmogID;
		end
	end);

	-- Could happen if the selected item is filtered out.
	if startingIndex == nil then
		return;
	end

	-- Find the updated target index that we should navigate to.
	local contentSize = self.PagedContent:GetSize();
	local templateKey = "COLLECTION_ITEM";
	local viewIndex = 1;
	local maxColumns, maxRows = self.PagedContent:TryGetMaxGridCountForTemplateInView(templateKey, viewIndex);
	if maxColumns == nil or maxRows == nil then
		return;
	end

	-- If moving would go past the ends, cap to the end. If on the end to start, wrap to the other cap.
	-- Moving up/down jumps a whole row.
	local targetIndex = startingIndex;
	if key == WARDROBE_PREV_VISUAL_KEY then
		targetIndex = targetIndex - 1;
		if targetIndex <= 0 then
			targetIndex = contentSize;
		end
	elseif key == WARDROBE_NEXT_VISUAL_KEY then
		targetIndex = targetIndex + 1;
		if targetIndex > contentSize then
			targetIndex = 1;
		end
	elseif key == WARDROBE_UP_VISUAL_KEY then
		if targetIndex == 1 then
			targetIndex = contentSize;
		else
			targetIndex = targetIndex - maxColumns;
			if targetIndex <= 0 then
				targetIndex = 1;
			end
		end
	elseif key == WARDROBE_DOWN_VISUAL_KEY then
		if targetIndex == contentSize then
			targetIndex = 1;
		else
			targetIndex = targetIndex + maxColumns;
			if targetIndex > contentSize then
				targetIndex = contentSize;
			end
		end
	end

	if targetIndex == startingIndex then
		return;
	end

	-- Select and page to new index.
	local targetElementData = self.PagedContent:GetElementDataByIndex(targetIndex);
	if self.transmogLocation:IsAppearance() then
		local mustBeUsable = true;
		local sourceID = self:GetAnAppearanceSourceFromVisual(targetElementData.appearanceInfo.visualID, mustBeUsable);

		local itemID = C_Transmog.GetItemIDForSource(sourceID);
		if not itemID then
			return;
		end

		-- Handles sparse cases, ensures things can be validly selected.
		local item = Item:CreateFromItemID(itemID);
		item:ContinueOnItemLoad(function()
			-- Since the player may have run another key press while waiting here on a previous item, make sure the starting info is still the same to ensure a valid state.
			local currentOutfitSlotInfo = C_TransmogOutfitInfo.GetViewedOutfitSlotInfo(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.transmogLocation:GetType(), selectedSlotData.currentOptionInfo.type);
			if currentOutfitSlotInfo.transmogID ~= outfitSlotInfo.transmogID or currentOutfitSlotInfo.displayType == Enum.TransmogOutfitDisplayType.Unassigned or currentOutfitSlotInfo.displayType == Enum.TransmogOutfitDisplayType.Equipped then
				return;
			end

			self:SelectVisual(targetElementData.appearanceInfo.visualID);
			self:RefreshPagedEntry();
		end);
	else
		self:SelectVisual(targetElementData.appearanceInfo.visualID);
		self:RefreshPagedEntry();
	end
end

function TransmogWardrobeItemsMixin:GetAnAppearanceSourceFromVisual(visualID, mustBeUsable)
	if not self.transmogLocation or not self.activeCategoryID then
		return nil;
	end

	local sourceID = self:GetChosenVisualSource(visualID);
	if sourceID == Constants.Transmog.NoTransmogID then
		local sources = CollectionWardrobeUtil.GetSortedAppearanceSources(visualID, self.activeCategoryID, self.transmogLocation);
		for _index, source in ipairs(sources) do
			-- First 1 if it doesn't have to be usable
			if not mustBeUsable or self:IsAppearanceUsableForActiveCategory(source) then
				sourceID = source.sourceID;
				break;
			end
		end
	end
	return sourceID;
end

function TransmogWardrobeItemsMixin:GetChosenVisualSource(visualID)
	return self.chosenVisualSources[visualID] or Constants.Transmog.NoTransmogID;
end

function TransmogWardrobeItemsMixin:SetChosenVisualSource(visualID, sourceID)
	self.chosenVisualSources[visualID] = sourceID;
end

function TransmogWardrobeItemsMixin:ValidateChosenVisualSources()
	for visualID, sourceID in pairs(self.chosenVisualSources) do
		if sourceID ~= Constants.Transmog.NoTransmogID then
			local keep = false;
			local sourceInfo = C_TransmogCollection.GetSourceInfo(sourceID);
			if sourceInfo and sourceInfo.isCollected and not sourceInfo.useError then
				keep = true;
			end

			if not keep then
				self.chosenVisualSources[visualID] = Constants.Transmog.NoTransmogID;
			end
		end
	end
end

function TransmogWardrobeItemsMixin:IsAppearanceUsableForActiveCategory(appearanceInfo)
	if not self.activeCategoryID then
		return false;
	end

	local inLegionArtifactCategory = TransmogUtil.IsCategoryLegionArtifact(self.activeCategoryID);
	return CollectionWardrobeUtil.IsAppearanceUsable(appearanceInfo, inLegionArtifactCategory);
end

function TransmogWardrobeItemsMixin:GetAppearanceNameTextAndColor(appearanceInfo)
	if not self.activeCategoryID then
		return nil, nil;
	end

	local inLegionArtifactCategory = TransmogUtil.IsCategoryLegionArtifact(self.activeCategoryID);
	return CollectionWardrobeUtil.GetAppearanceNameTextAndColor(appearanceInfo, inLegionArtifactCategory);
end

function TransmogWardrobeItemsMixin:SetAppearanceTooltip(frame)
	GameTooltip:SetOwner(frame, "ANCHOR_RIGHT");
	self.tooltipModel = frame;
	self.tooltipVisualID = frame:GetAppearanceInfo().visualID;
	self:RefreshAppearanceTooltip();
end

function TransmogWardrobeItemsMixin:RefreshAppearanceTooltip()
	if not self.tooltipVisualID or not self.transmogLocation or not self.activeCategoryID then
		return;
	end

	local sources = CollectionWardrobeUtil.GetSortedAppearanceSourcesForClass(self.tooltipVisualID, C_TransmogCollection.GetClassFilter(), self.activeCategoryID, self.transmogLocation);

	local hasValidSourceForEquippedItem = false;
	for i = 1, #sources do
		if sources[i].isValidForEquippedItem then
			hasValidSourceForEquippedItem = true;
			break
		end
	end

	local showWarningsAsError = false;
	local noValidSourceWarning = nil;
	if not hasValidSourceForEquippedItem then
		noValidSourceWarning = TRANSMOGRIFY_INVALID_ITEM_LOW_LEVEL;
		showWarningsAsError = true;
	end

	local appearanceData = {
		sources = sources,
		primarySourceID = self:GetChosenVisualSource(self.tooltipVisualID),
		selectedIndex = nil,
		showUseError = true,
		inLegionArtifactCategory = TransmogUtil.IsCategoryLegionArtifact(self.activeCategoryID),
		subheaderString = nil,
		warningString = noValidSourceWarning or CollectionWardrobeUtil.GetBestVisibilityWarning(self.tooltipModel, self.transmogLocation, sources),
		showWarningAsError = showWarningsAsError,
		showTrackingInfo = false,
		slotType = nil
	}

	local _tooltipSourceIndex, _tooltipCycle = CollectionWardrobeUtil.SetAppearanceTooltip(GameTooltip, appearanceData);
end

function TransmogWardrobeItemsMixin:ClearAppearanceTooltip()
	self.tooltipModel = nil;
	self.tooltipVisualID = nil;
	GameTooltip:Hide();
end

function TransmogWardrobeItemsMixin:SetCollectionEntries(entries, retainCurrentPage)
	local compareEntries = function(element1, element2)
		local source1 = element1.appearanceInfo;
		local source2 = element2.appearanceInfo;
		return CollectionWardrobeUtil.CompareAppearance(element1.appearanceInfo, element2.appearanceInfo);
	end

	local collectionElements = {};
	for _index, itemEntry in ipairs(entries) do
		if (itemEntry.isUsable and itemEntry.isCollected) or itemEntry.alwaysShowItem then
			local element = {
				templateKey = "COLLECTION_ITEM",
				appearanceInfo = itemEntry,
				collectionFrame = self
			};
			table.insert(collectionElements, element);
		end
	end

	table.sort(collectionElements, compareEntries);

	local collectionData = {{elements = collectionElements}};
	local dataProvider = CreateDataProvider(collectionData);
	self.PagedContent:SetDataProvider(dataProvider, retainCurrentPage);
end

function TransmogWardrobeItemsMixin:UpdateSlot(slotData, forceRefresh)
	if not slotData then
		return;
	end

	local transmogLocation = slotData.transmogLocation;
	if transmogLocation then
		local outfitSlotInfo = C_TransmogOutfitInfo.GetViewedOutfitSlotInfo(transmogLocation:GetSlot(), transmogLocation:GetType(), slotData.currentOptionInfo.type);
		if outfitSlotInfo then
			local isUnassignedOrEquipped = outfitSlotInfo.displayType == Enum.TransmogOutfitDisplayType.Unassigned or outfitSlotInfo.displayType == Enum.TransmogOutfitDisplayType.Equipped;
			if not transmogLocation:IsEqual(self.transmogLocation) or forceRefresh then
				self:SetActiveSlot(transmogLocation, forceRefresh);

				-- If initially setting to a new category and not one of the display type buttons, make sure we can correctly page to the entry we want once search filters update.
				if not isUnassignedOrEquipped then
					self.jumpToTransmogID = outfitSlotInfo.transmogID;
				end
			end

			if isUnassignedOrEquipped then
				self.PagedContent.PagingControls:SetCurrentPage(1);
			else
				self:PageToTransmogID(outfitSlotInfo.transmogID);
			end
		end
	end

	-- Force update filters to show collected or not.
	C_TransmogCollection.SetCollectedShown(transmogLocation ~= nil);
end

function TransmogWardrobeItemsMixin:GetActiveSlotInfo()
	return TransmogUtil.GetInfoForEquippedSlot(self.transmogLocation);
end

function TransmogWardrobeItemsMixin:SetActiveSlot(transmogLocation, forceRefresh)
	self:SetTransmogLocation(transmogLocation);
	local activeSlotInfo = self:GetActiveSlotInfo();

	-- Figure out a category.
	local categoryID;
	local useLastWeaponCategory = not forceRefresh and self.transmogLocation:IsEitherHand() and self.lastWeaponCategoryID and self:IsValidWeaponCategoryForSlot(self.lastWeaponCategoryID);
	if useLastWeaponCategory then
		categoryID = self.lastWeaponCategoryID;
	elseif activeSlotInfo.selectedSourceID ~= Constants.Transmog.NoTransmogID then
		local appearanceSourceInfo = C_TransmogCollection.GetAppearanceSourceInfo(activeSlotInfo.selectedSourceID);
		categoryID = appearanceSourceInfo and appearanceSourceInfo.category;
		if categoryID and not self:IsValidWeaponCategoryForSlot(categoryID) then
			categoryID = nil;
		end
	end

	if not categoryID then
		if self.transmogLocation:IsEitherHand() or self.transmogLocation:IsRangedSlot() then
			-- Find the first valid weapon category.
			for weaponCategoryID = FIRST_TRANSMOG_COLLECTION_WEAPON_TYPE, LAST_TRANSMOG_COLLECTION_WEAPON_TYPE do
				if self:IsValidWeaponCategoryForSlot(weaponCategoryID) then
					categoryID = weaponCategoryID;
					break;
				end
			end
		else
			categoryID = self.transmogLocation:GetArmorCategoryID();
		end
	end

	if categoryID and categoryID ~= self.activeCategoryID then
		self:SetActiveCategory(categoryID);
	end

	self:Refresh();
end

function TransmogWardrobeItemsMixin:IsValidWeaponCategoryForSlot(categoryID)
	local selectedSlotData = self:GetSelectedSlotCallback();
	if not selectedSlotData or not selectedSlotData.transmogLocation then
		return false;
	end

	local collectionInfo = C_TransmogOutfitInfo.GetCollectionInfoForSlotAndOption(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.currentOptionInfo.type, categoryID);
	return collectionInfo and collectionInfo.isWeapon;
end

function TransmogWardrobeItemsMixin:PageToTransmogID(transmogID)
	if transmogID == Constants.Transmog.NoTransmogID then
		self.PagedContent.PagingControls:SetCurrentPage(1);
		return;
	end

	return self.PagedContent:GoToElementByPredicate(function(elementData)
		if self.transmogLocation:IsAppearance() then
			local mustBeUsable = true;
			local sourceID = self:GetAnAppearanceSourceFromVisual(elementData.appearanceInfo.visualID, mustBeUsable);

			return sourceID == transmogID;
		else
			return elementData.appearanceInfo.sourceID == transmogID;
		end
	end);
end

function TransmogWardrobeItemsMixin:GetActiveCategory()
	return self.activeCategoryID;
end

function TransmogWardrobeItemsMixin:SetActiveCategory(categoryID)
	if self.activeCategoryID == categoryID then
		return;
	end

	self.activeCategoryID = categoryID;

	local selectedSlotData = self:GetSelectedSlotCallback();
	if not selectedSlotData or not selectedSlotData.transmogLocation or not self.transmogLocation then
		return;
	end

	if self.transmogLocation:IsAppearance() then
		C_TransmogCollection.SetSearchAndFilterCategory(self.activeCategoryID);
		local collectionInfo = C_TransmogOutfitInfo.GetCollectionInfoForSlotAndOption(selectedSlotData.transmogLocation:GetSlot(), selectedSlotData.currentOptionInfo.type, self.activeCategoryID);
		if collectionInfo and collectionInfo.isWeapon then
			self.lastWeaponCategoryID = self.activeCategoryID;
		end
	end
end

function TransmogWardrobeItemsMixin:GetTransmogLocation()
	return self.transmogLocation;
end

function TransmogWardrobeItemsMixin:SetTransmogLocation(transmogLocation)
	self.transmogLocation = transmogLocation;
end

function TransmogWardrobeItemsMixin:GetWeaponSheatheCategory()
	return self.weaponSheatheCategoryID;
end

function TransmogWardrobeItemsMixin:SetWeaponSheatheCategory(categoryID)
	if self.weaponSheatheCategoryID == categoryID then
		return;
	end

	self.weaponSheatheCategoryID = categoryID;
end

function TransmogWardrobeItemsMixin:GetActiveSlot()
	return self.transmogLocation and self.transmogLocation:GetSlotName();
end

function TransmogWardrobeItemsMixin:HasActiveSecondaryAppearance()
	local secondaryAppearanceToggle = self.SecondaryAppearanceToggle;
	return secondaryAppearanceToggle:IsShown() and secondaryAppearanceToggle.Checkbox:GetChecked();
end

function TransmogWardrobeItemsMixin:GetOutfitSlotSavedState()
	return self.outfitSlotSaved;
end

function TransmogWardrobeItemsMixin:SetOutfitSlotSavedState(outfitSlotSaved)
	self.outfitSlotSaved = outfitSlotSaved;
end

function TransmogWardrobeItemsMixin:GetSelectedSlotCallback()
	return self.wardrobeCollection.GetSelectedSlotCallback();
end

function TransmogWardrobeItemsMixin:GetSlotFrameCallback(slot, type)
	return self.wardrobeCollection.GetSlotFrameCallback(slot, type);
end


TransmogWardrobeSetsMixin = {
	DYNAMIC_EVENTS = {
		"TRANSMOG_SEARCH_UPDATED",
		"TRANSMOG_COLLECTION_UPDATED",
		"TRANSMOG_SETS_UPDATE_FAVORITE",
		"UI_SCALE_CHANGED",
		"DISPLAY_SIZE_CHANGED",
		"VIEWED_TRANSMOG_OUTFIT_SLOT_SAVE_SUCCESS"
	};
	COLLECTION_TEMPLATES = {
		["COLLECTION_SET"] = { template = "TransmogSetModelTemplate", initFunc = TransmogSetModelMixin.Init, resetFunc = TransmogSetModelMixin.Reset }
	};
};

function TransmogWardrobeSetsMixin:OnLoad()
	self:InitFilterButton();
	self.PagedContent:SetElementTemplateData(self.COLLECTION_TEMPLATES);
	self.SearchBox:SetSearchType(self.searchType);
	self.setsDataProvider = CreateFromMixins(WardrobeSetsDataProviderMixin);
end

function TransmogWardrobeSetsMixin:OnShow()
	local hasAlternateForm, inAlternateForm = C_PlayerInfo.GetAlternateFormInfo();
	if hasAlternateForm then
		self:RegisterUnitEvent("UNIT_FORM_CHANGED", "player");
		self.inAlternateForm = inAlternateForm;
	end
	FrameUtil.RegisterFrameForEvents(self, self.DYNAMIC_EVENTS);

	self:Refresh();
end

function TransmogWardrobeSetsMixin:OnHide()
	self:UnregisterEvent("UNIT_FORM_CHANGED");
	FrameUtil.UnregisterFrameForEvents(self, self.DYNAMIC_EVENTS);
end

function TransmogWardrobeSetsMixin:OnEvent(event, ...)
	if event == "UNIT_FORM_CHANGED" then
		self:HandleFormChanged();
	elseif event == "TRANSMOG_SEARCH_UPDATED" then
		local searchType, _collectionType = ...;
		if searchType == self.searchType then
			self:RefreshCollectionEntries();
		end
	elseif event == "TRANSMOG_COLLECTION_UPDATED" or event == "TRANSMOG_SETS_UPDATE_FAVORITE" then
		self:Refresh();
	elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
		self:RefreshCameras();
	elseif event == "VIEWED_TRANSMOG_OUTFIT_SLOT_SAVE_SUCCESS" then
		local _slot, _type, _option = ...;

		-- Already set to true, do not stomp if multiple slots are changing.
		if self:GetOutfitSlotSavedState() then
			return;
		end

		local appliedSetID, _hasPending = self:GetFirstMatchingSetID();
		local outfitSlotSaved = appliedSetID ~= nil;
		self:SetOutfitSlotSavedState(outfitSlotSaved);
	end
end

function TransmogWardrobeSetsMixin:Init(wardrobeCollection)
	self.wardrobeCollection = wardrobeCollection;
end

function TransmogWardrobeSetsMixin:InitFilterButton()
	self.FilterButton:SetupMenu(function(_dropdown, rootDescription)
		rootDescription:SetTag("MENU_TRANSMOG_SETS_FILTER");

		local function SetSetsFilter(filter)
			C_TransmogSets.SetSetsFilter(filter, not C_TransmogSets.GetSetsFilter(filter));
		end

		rootDescription:CreateCheckbox(COLLECTED, C_TransmogSets.GetSetsFilter, SetSetsFilter, LE_TRANSMOG_SET_FILTER_COLLECTED);
		rootDescription:CreateCheckbox(NOT_COLLECTED, C_TransmogSets.GetSetsFilter, SetSetsFilter, LE_TRANSMOG_SET_FILTER_UNCOLLECTED);
		rootDescription:CreateDivider();
		rootDescription:CreateCheckbox(TRANSMOG_SET_PVE, C_TransmogSets.GetSetsFilter, SetSetsFilter, LE_TRANSMOG_SET_FILTER_PVE);
		rootDescription:CreateCheckbox(TRANSMOG_SET_PVP, C_TransmogSets.GetSetsFilter, SetSetsFilter, LE_TRANSMOG_SET_FILTER_PVP);
	end);

	self.FilterButton:SetIsDefaultCallback(function()
		return C_TransmogSets.IsUsingDefaultSetsFilters();
	end);

	self.FilterButton:SetDefaultCallback(function()
		return C_TransmogSets.SetDefaultSetsFilters();
	end);
end

function TransmogWardrobeSetsMixin:HandleFormChanged()
	if IsUnitModelReadyForUI("player") then
		local _hasAlternateForm, inAlternateForm = C_PlayerInfo.GetAlternateFormInfo();
		if self.inAlternateForm ~= inAlternateForm then
			self.inAlternateForm = inAlternateForm;
			self:RefreshCollectionEntries();
		end
	end
end

function TransmogWardrobeSetsMixin:Refresh()
	self:RefreshHasAvailableSets();
	self:RefreshCollectionEntries();
end

function TransmogWardrobeSetsMixin:RefreshHasAvailableSets()
	-- Various UI updates if there are no valid sets owned by the player to show in the sets tab.
	local hasAvailableSets = C_TransmogSets.HasAvailableSets();
	self.FilterButton:SetShown(hasAvailableSets);
	self.SearchBox:SetShown(hasAvailableSets);
	self.PagedContent.NoEntriesText:SetShown(not hasAvailableSets);
end

function TransmogWardrobeSetsMixin:RefreshCollectionEntries()
	self.setsDataProvider:ClearSets();

	local collectionElements = {};
	local availableSets = self.setsDataProvider:GetAvailableSets();
	for _index, availableSet in ipairs(availableSets) do
		local element = {
			templateKey = "COLLECTION_SET",
			set = availableSet,
			sourceData = self.setsDataProvider:GetSetSourceData(availableSet.setID),
			collectionFrame = self
		};
		table.insert(collectionElements, element);
	end

	local collectionData = {{elements = collectionElements}};
	local dataProvider = CreateDataProvider(collectionData);
	local retainCurrentPage = true;
	self.PagedContent:SetDataProvider(dataProvider, retainCurrentPage);
end

function TransmogWardrobeSetsMixin:RefreshCameras()
	self.PagedContent:ForEachFrame(function(frame)
		frame:RefreshSetCamera();
	end);
end

function TransmogWardrobeSetsMixin:GetFirstMatchingSetID()
	local appliedSetID, hasPending;

	local transmogInfo = self:GetCurrentTransmogInfoCallback();
	local usableSets = self.setsDataProvider:GetUsableSets();
	for _index, usableSet in ipairs(usableSets) do
		local setMatched = false;
		hasPending = false;
		for transmogLocation, info in pairs(transmogInfo) do
			if transmogLocation:IsAppearance() then
				local sourceIDs = C_TransmogOutfitInfo.GetSourceIDsForSlot(usableSet.setID, transmogLocation:GetSlot());
				-- If there are no sources for a slot, that slot is considered matched.
				local slotMatched = #sourceIDs == 0;
				for _indexSourceIDs, sourceID in ipairs(sourceIDs) do
					if info.transmogID == sourceID then
						slotMatched = true;
						if not hasPending and info.hasPending then
							hasPending = true;
						end
						break;
					end
				end

				setMatched = slotMatched;
				if not setMatched then
					break;
				end
			end
		end

		if setMatched then
			appliedSetID = usableSet.setID;
			break;
		end
	end

	return appliedSetID, hasPending;
end

function TransmogWardrobeSetsMixin:GetOutfitSlotSavedState()
	return self.outfitSlotSaved;
end

function TransmogWardrobeSetsMixin:SetOutfitSlotSavedState(outfitSlotSaved)
	self.outfitSlotSaved = outfitSlotSaved;
end

function TransmogWardrobeSetsMixin:GetCurrentTransmogInfoCallback()
	return self.wardrobeCollection.GetCurrentTransmogInfoCallback();
end


TransmogWardrobeCustomSetsMixin = {
	DYNAMIC_EVENTS = {
		"TRANSMOG_CUSTOM_SETS_CHANGED",
		"UI_SCALE_CHANGED",
		"DISPLAY_SIZE_CHANGED",
		"VIEWED_TRANSMOG_OUTFIT_SLOT_SAVE_SUCCESS",
		"VIEWED_TRANSMOG_OUTFIT_SLOT_REFRESH"
	};
	COLLECTION_TEMPLATES = {
		["COLLECTION_CUSTOM_SET"] = { template = "TransmogCustomSetModelTemplate", initFunc = TransmogCustomSetModelMixin.Init, resetFunc = TransmogCustomSetModelMixin.Reset }
	};
};

function TransmogWardrobeCustomSetsMixin:OnLoad()
	self.PagedContent:SetElementTemplateData(self.COLLECTION_TEMPLATES);

	self.NewCustomSetButton:SetScript("OnClick", function()
		local data = { name = "", customSetID = nil, itemTransmogInfoList = self:GetItemTransmogInfoListCallback() };
		StaticPopup_Show("TRANSMOG_CUSTOM_SET_NAME", nil, nil, data);
	end);

	self.NewCustomSetButton:SetScript("OnEnter", function(button)
		local showTooltip = self.NewCustomSetButton.Text:IsTruncated() or self.NewCustomSetButton.disabledTooltip;
		if showTooltip then
			GameTooltip:SetOwner(button, "ANCHOR_RIGHT");

			if self.NewCustomSetButton.Text:IsTruncated() then
				local text = self.NewCustomSetButton.Text:GetText();
				if text then
					GameTooltip_AddNormalLine(GameTooltip, text);
				end
			end

			if self.NewCustomSetButton.disabledTooltip then
				GameTooltip_AddErrorLine(GameTooltip, self.NewCustomSetButton.disabledTooltip);
			end

			GameTooltip:Show();
		end
	end);

	self.NewCustomSetButton:SetScript("OnLeave", GameTooltip_Hide);
end

function TransmogWardrobeCustomSetsMixin:OnShow()
	local hasAlternateForm, inAlternateForm = C_PlayerInfo.GetAlternateFormInfo();
	if hasAlternateForm then
		self:RegisterUnitEvent("UNIT_FORM_CHANGED", "player");
		self.inAlternateForm = inAlternateForm;
	end
	FrameUtil.RegisterFrameForEvents(self, self.DYNAMIC_EVENTS);

	self:RefreshNewCustomSetButton();
	self:RefreshCollectionEntries();
end

function TransmogWardrobeCustomSetsMixin:OnHide()
	self:UnregisterEvent("UNIT_FORM_CHANGED");
	FrameUtil.UnregisterFrameForEvents(self, self.DYNAMIC_EVENTS);
end

function TransmogWardrobeCustomSetsMixin:OnEvent(event, ...)
	if event == "UNIT_FORM_CHANGED" then
		self:HandleFormChanged();
	elseif event == "TRANSMOG_CUSTOM_SETS_CHANGED" then
		self:RefreshNewCustomSetButton();
		self:RefreshCollectionEntries();
	elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
		self:RefreshCameras();
	elseif event == "VIEWED_TRANSMOG_OUTFIT_SLOT_SAVE_SUCCESS" then
		local _slot, _type, _option = ...;

		-- Already set to true, do not stomp if multiple slots are changing.
		if self:GetOutfitSlotSavedState() then
			return;
		end

		local appliedCustomSetID, _hasPending = self:GetFirstMatchingCustomSetID();
		local outfitSlotSaved = appliedCustomSetID ~= nil;
		self:SetOutfitSlotSavedState(outfitSlotSaved);
	elseif event == "VIEWED_TRANSMOG_OUTFIT_SLOT_REFRESH" then
		self:RefreshNewCustomSetButton();
	end
end

function TransmogWardrobeCustomSetsMixin:Init(wardrobeCollection)
	self.wardrobeCollection = wardrobeCollection;
end

function TransmogWardrobeCustomSetsMixin:HandleFormChanged()
	if IsUnitModelReadyForUI("player") then
		local _hasAlternateForm, inAlternateForm = C_PlayerInfo.GetAlternateFormInfo();
		if self.inAlternateForm ~= inAlternateForm then
			self.inAlternateForm = inAlternateForm;
			self:RefreshCollectionEntries();
		end
	end
end

function TransmogWardrobeCustomSetsMixin:RefreshNewCustomSetButton()
	-- Enable the new custom set button if not at max custom sets, and there is at least 1 valid slot apperance to make a custom set from.
	self.NewCustomSetButton.disabledTooltip = nil;

	local customSets = C_TransmogCollection.GetCustomSets();
	if #customSets >= C_TransmogCollection.GetNumMaxCustomSets() then
		self.NewCustomSetButton.disabledTooltip = TRANSMOG_CUSTOM_SET_NEW_TOOLTIP_DISABLED_MAX_COUNT;
	else
		local itemTransmogInfoList = self:GetItemTransmogInfoListCallback();
		if not TransmogUtil.IsValidItemTransmogInfoList(itemTransmogInfoList) then
			self.NewCustomSetButton.disabledTooltip = TRANSMOG_CUSTOM_SET_NEW_TOOLTIP_DISABLED;
		end
	end

	self.NewCustomSetButton:SetEnabled(self.NewCustomSetButton.disabledTooltip == nil);
end

function TransmogWardrobeCustomSetsMixin:RefreshCollectionEntries()
	local compareEntries = function(element1, element2)
		if element1.isCollected ~= element2.isCollected then
			return element1.isCollected;
		end

		local customSetName1, _customSetIcon1 = C_TransmogCollection.GetCustomSetInfo(element1.customSetID);
		local customSetName2, _customSetIcon2 = C_TransmogCollection.GetCustomSetInfo(element2.customSetID);
		return customSetName1 < customSetName2;
	end

	local collectionElements = {};
	local customSets = C_TransmogCollection.GetCustomSets();
	for _indexCustomSet, customSetID in ipairs(customSets) do
		local isCollected = TransmogUtil.IsCustomSetCollected(customSetID);

		local element = {
			templateKey = "COLLECTION_CUSTOM_SET",
			customSetID = customSetID,
			isCollected = isCollected,
			collectionFrame = self
		};
		table.insert(collectionElements, element);
	end
	table.sort(collectionElements, compareEntries);

	local collectionData = {{elements = collectionElements}};
	local dataProvider = CreateDataProvider(collectionData);
	local retainCurrentPage = true;
	self.PagedContent:SetDataProvider(dataProvider, retainCurrentPage);

	self.PagedContent.NoEntriesText:SetShown(TableIsEmpty(collectionElements));
end

function TransmogWardrobeCustomSetsMixin:RefreshCameras()
	self.PagedContent:ForEachFrame(function(frame)
		frame:RefreshSetCamera();
	end);
end

function TransmogWardrobeCustomSetsMixin:GetFirstMatchingCustomSetID()
	local appliedCustomSetID, hasPending;

	local customSets = C_TransmogCollection.GetCustomSets();
	for _indexCustomSet, customSetID in ipairs(customSets) do
		if TransmogUtil.IsCustomSetCollected(customSetID) then
			local customSetTransmogInfo = C_TransmogCollection.GetCustomSetItemTransmogInfoList(customSetID);

			local customSetMatched = false;
			hasPending = false;

			local slotMatched = false;
			for slotID, customSetInfo in ipairs(customSetTransmogInfo) do
				-- Should we check this slot? (filters out non appearances like neck slot, as well as slots not set in the custom set).
				local slot = C_TransmogOutfitInfo.GetTransmogOutfitSlotFromInventorySlot(slotID - 1);

				-- Weapon slots are special here, as there is ambiguity with weapon options.
				local isValidSlot = slot ~= nil and slot ~= Constants.TransmogOutfitDataConsts.TRANSMOG_OUTFIT_SLOT_NONE and not C_TransmogOutfitInfo.IsSlotWeaponSlot(slot);
				if isValidSlot and customSetInfo.appearanceID ~= Constants.Transmog.NoTransmogID then
					slotMatched = false;

					local appearanceType = Enum.TransmogType.Appearance;
					local option = Enum.TransmogOutfitSlotOption.None;
					local outfitInfo = C_TransmogOutfitInfo.GetViewedOutfitSlotInfo(slot, appearanceType, option);
					if outfitInfo.transmogID ~= customSetInfo.appearanceID then
						break;
					end

					-- Secondary slot check (if present)
					if customSetInfo.secondaryAppearanceID ~= Constants.Transmog.NoTransmogID then
						local linkedSlotInfo = C_TransmogOutfitInfo.GetLinkedSlotInfo(slot);
						if linkedSlotInfo then
							local secondaryOutfitInfo = C_TransmogOutfitInfo.GetViewedOutfitSlotInfo(linkedSlotInfo.secondarySlotInfo.slot, linkedSlotInfo.secondarySlotInfo.type, option);
							if secondaryOutfitInfo and secondaryOutfitInfo.transmogID ~= customSetInfo.secondaryAppearanceID then
								break;
							end
						end
					end

					slotMatched = true;
					if not hasPending and outfitInfo.hasPending then
						hasPending = true;
					end
				end
			end

			customSetMatched = slotMatched;
			if customSetMatched then
				appliedCustomSetID = customSetID;
				break;
			end
		end
	end

	return appliedCustomSetID, hasPending;
end

function TransmogWardrobeCustomSetsMixin:GetOutfitSlotSavedState()
	return self.outfitSlotSaved;
end

function TransmogWardrobeCustomSetsMixin:SetOutfitSlotSavedState(outfitSlotSaved)
	self.outfitSlotSaved = outfitSlotSaved;
end

function TransmogWardrobeCustomSetsMixin:GetCurrentTransmogInfoCallback()
	return self.wardrobeCollection.GetCurrentTransmogInfoCallback();
end

function TransmogWardrobeCustomSetsMixin:GetItemTransmogInfoListCallback()
	return self.wardrobeCollection.GetItemTransmogInfoListCallback();
end


TransmogWardrobeSituationsMixin = {
	DYNAMIC_EVENTS = {
		"VIEWED_TRANSMOG_OUTFIT_SITUATIONS_CHANGED"
	};
};

function TransmogWardrobeSituationsMixin:OnLoad()
	self.SituationFramePool = CreateFramePool("FRAME", self.Situations, "TransmogSituationTemplate", nil);

	self.DefaultsButton:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION);
		C_TransmogOutfitInfo.ResetOutfitSituations();
	end);

	self.EnabledToggle.Checkbox:SetScript("OnClick", function()
		local toggledOn = not C_TransmogOutfitInfo.GetOutfitSituationsEnabled();
		if toggledOn then
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
		else
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF);
		end
		C_TransmogOutfitInfo.SetOutfitSituationsEnabled(toggledOn);
		self:Refresh();
	end);

	self.ApplyButton:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION);
		C_TransmogOutfitInfo.CommitPendingSituations();
	end);

	self.UndoButton:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.IG_INVENTORY_ROTATE_CHARACTER);
		C_TransmogOutfitInfo.ClearAllPendingSituations();
	end);
end

function TransmogWardrobeSituationsMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, self.DYNAMIC_EVENTS);

	self:Refresh();
end

function TransmogWardrobeSituationsMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, self.DYNAMIC_EVENTS);
end

function TransmogWardrobeSituationsMixin:OnEvent(event, ...)
	if event == "VIEWED_TRANSMOG_OUTFIT_SITUATIONS_CHANGED" then
		self:Refresh();
	end
end

function TransmogWardrobeSituationsMixin:Init()
	-- Set up situation dropdowns separately from any outfit's data.
	self.SituationFramePool:ReleaseAll();

	local situationsData = C_TransmogOutfitInfo.GetUISituationCategoriesAndOptions();
	if situationsData then
		for index, data in ipairs(situationsData) do
			local situationFrame = self.SituationFramePool:Acquire();
			local situationData = {
				triggerID = data.triggerID,
				name = data.name,
				description = data.description,
				isRadioButton = data.isRadioButton,
				groupData = data.groupData
			};
			situationFrame.layoutIndex = index;

			situationFrame:Init(situationData);
			situationFrame:Show();
		end
		self.Situations:Layout();
	end
end

function TransmogWardrobeSituationsMixin:Refresh()
	local situationsEnabled = C_TransmogOutfitInfo.GetOutfitSituationsEnabled();
	self.EnabledToggle.Checkbox:SetChecked(situationsEnabled);
	self.EnabledToggle.Text:SetFontObject(situationsEnabled and "GameFontHighlight" or "GameFontNormal");
	local titleFontColor = situationsEnabled and NORMAL_FONT_COLOR or GRAY_FONT_COLOR;
	local dropdownFontColor = situationsEnabled and RED_FONT_COLOR or GRAY_FONT_COLOR;
	local formattedDefaultText = dropdownFontColor:WrapTextInColorCode(TRANSMOG_SITUATIONS_NO_VALID_OPTIONS);

	local situationsAreValid = true;
	for situationFrame in self.SituationFramePool:EnumerateActive() do
		situationFrame.Title:SetTextColor(titleFontColor:GetRGB());
		situationFrame.Dropdown:SetEnabled(situationsEnabled);
		situationFrame.Dropdown:SetDefaultText(formattedDefaultText);
		-- Open menus already update in place, regenerating can reaquire their pooled buttons in a different order.
		if not situationFrame.Dropdown:IsMenuOpen() then
			situationFrame.Dropdown:GenerateMenu();
		end
		if situationsAreValid and not situationFrame:IsValid() then
			situationsAreValid = false;
		end
	end

	local disabledTooltip = nil;
	local disabledTooltipAnchor = nil;
	if not situationsAreValid then
		disabledTooltip = TRANSMOG_SITUATIONS_APPLY_DISABLED_TOOLTIP;
		disabledTooltipAnchor = "ANCHOR_RIGHT";
	end
	self.ApplyButton:SetDisabledTooltip(disabledTooltip, disabledTooltipAnchor);

	local hasPending = C_TransmogOutfitInfo.HasPendingOutfitSituations();
	self.ApplyButton:SetEnabled(hasPending and (situationsAreValid or not situationsEnabled));
	self.UndoButton:SetShown(hasPending);

	if InputUtil.IsGamepadUIEnabled() then
		TransmogFrame.wardrobeFooter:Refresh();
	end
end
