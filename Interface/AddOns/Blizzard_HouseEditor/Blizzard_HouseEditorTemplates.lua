BaseHouseEditorModeMixin = {};

function BaseHouseEditorModeMixin:BaseOnShow()
	if C_HousingDecor.IsHoveringDecor() then
		self:OnDecorHovered();
	elseif C_HousingDecor.IsHouseExteriorHovered() then
		self:OnHouseHovered();
	elseif C_HousingCustomizeMode.IsHoveringRoomComponent() then
		self:OnRoomComponentHovered();
	end

	EventRegistry:RegisterCallback("Housing.AdvancedTooltipsToggled", function() self:OnAdvancedTooltipsToggled(); end, self);
end

function BaseHouseEditorModeMixin:BaseOnHide()
	EventRegistry:UnregisterCallback("Housing.AdvancedTooltipsToggled", self);
	if GameTooltip:GetOwner() == self then
		GameTooltip:Hide();
	end
end

function BaseHouseEditorModeMixin:GetModeType()
	return self.modeType;
end

function BaseHouseEditorModeMixin:OnDecorHovered()
	local decorInstanceInfo = C_HousingDecor.GetHoveredDecorInfo();
	if not decorInstanceInfo then
		return;
	end

	local tooltip = self:ShowDecorInstanceTooltip(decorInstanceInfo);

	EventRegistry:TriggerEvent("HousingDecorInstance.MouseOver", self, tooltip);
end

function BaseHouseEditorModeMixin:OnHouseHovered()
	local tooltip = self:ShowHouseTooltip(decorInstanceInfo);
end

function BaseHouseEditorModeMixin:OnRoomComponentHovered()
	local roomComponentInfo = C_HousingCustomizeMode.GetHoveredRoomComponentInfo();
	if not roomComponentInfo then
		return;
	end

	local tooltip = self:ShowRoomComponentTooltip(roomComponentInfo);

	EventRegistry:TriggerEvent("HousingRoomComponentInstance.MouseOver", self, tooltip);
end

function BaseHouseEditorModeMixin:BaseOnKeyDown(key)
	-- If advanced tooltip key is held down, refresh tooltip info
	if C_HousingDecor.IsHoveringDecor() and GetBaseMetaKey(key) == GetModifiedClick("HOUSINGADVANCEDTOOLTIP") then
		self:OnDecorHovered();
		-- Must return false here so that we get the KeyUp for it, thankfully doesn't block any keybinds that use the modifier + another key
		return false;
	end
	return true;
end

function BaseHouseEditorModeMixin:BaseOnKeyUp(key)
	-- If advanced tooltip key is released, refresh tooltip info
	if C_HousingDecor.IsHoveringDecor() and GetBaseMetaKey(key) == GetModifiedClick("HOUSINGADVANCEDTOOLTIP") then
		self:OnDecorHovered();
	end
	return true;
end

function BaseHouseEditorModeMixin:OnAdvancedTooltipsToggled()
	if C_HousingDecor.IsHoveringDecor() then
		self:OnDecorHovered();
	end
end

function BaseHouseEditorModeMixin:MaybeAddTooltipSpacer(tooltip, addBlankLine)
	-- Super simple helper just so we don't need these 3 lines all over (or one long collapsed line)
	if addBlankLine then
		GameTooltip_AddBlankLineToTooltip(tooltip);
	end
end

function BaseHouseEditorModeMixin:TryAddDecorInstanceTooltipLockedLines(tooltip, decorInstanceInfo, addSpacer)
	if decorInstanceInfo.isLocked then
		self:MaybeAddTooltipSpacer(tooltip, addSpacer);
		GameTooltip_AddErrorLine(tooltip, ERR_HOUSING_DECOR_LOCKED);
		return true;
	elseif not decorInstanceInfo.canBeRemoved then
		self:MaybeAddTooltipSpacer(tooltip, addSpacer);
		GameTooltip_AddErrorLine(tooltip, HOUSING_DECOR_CANNOT_REMOVE);
		return true;
	end

	return false;
end

function BaseHouseEditorModeMixin:TryAddDecorInstanceTooltipPetBedLines(tooltip, decorInstanceInfo)
	if not decorInstanceInfo.canAttachPet then
		return false;
	end

	local petName = HIGHLIGHT_FONT_COLOR:WrapTextInColorCode(DECOR_INSTANCE_TOOLTIP_PET_BED_UNASSIGNED);
	local assignedPetName = C_HousingDecor.GetDecorAssignedPetName(decorInstanceInfo.decorGUID);
	if assignedPetName then
		petName = assignedPetName;
	end
	GameTooltip_AddNormalLine(tooltip, string.format(DECOR_INSTANCE_TOOLTIP_PET_BED, petName));

	return true;
end

function BaseHouseEditorModeMixin:AddDecorInstanceTooltipTitle(tooltip, decorInstanceInfo)
	if HousingFramesUtil.ShouldShowAdvancedTooltips() then
		local catalogInfo = C_HousingCatalog.GetCatalogEntryInfoByRecordID(Enum.HousingCatalogEntryType.Decor, decorInstanceInfo.decorID);
		if catalogInfo then
			local placementCost = HOUSING_DECOR_PLACEMENT_COST_FORMAT:format(catalogInfo.placementCost);
			GameTooltip_AddColoredDoubleLine(tooltip, decorInstanceInfo.name, placementCost, HIGHLIGHT_FONT_COLOR, HIGHLIGHT_FONT_COLOR, --[[wrap=]]false);
			return;
		end
	end

	GameTooltip_SetTitle(tooltip, decorInstanceInfo.name, nil, --[[wrap=]]false);
end

function BaseHouseEditorModeMixin:TryAddDecorInstanceTooltipAdvancedLines(tooltip, decorInstanceInfo)
	if not HousingFramesUtil.ShouldShowAdvancedTooltips() then
		return false;
	end

	local anythingAdded = false;

	-- Storage count
	local catalogInfo = C_HousingCatalog.GetCatalogEntryInfoByRecordID(Enum.HousingCatalogEntryType.Decor, decorInstanceInfo.decorID);
	if catalogInfo then
		local totalStored = Blizzard_HousingCatalogUtil.GetEntryNumStored(catalogInfo);
		GameTooltip_AddNormalLine(tooltip, string.format(HOUSING_DECOR_TOOLTIP_STORAGE_COUNT, totalStored));
		anythingAdded = true;
	end

	-- List of applied dyes
	if decorInstanceInfo.dyeSlots and #decorInstanceInfo.dyeSlots > 0 then
		local dyeStrings = {};
		for dyeSlotIndex, dyeSlotInfo in ipairs(decorInstanceInfo.dyeSlots) do
			local dyeColorID = dyeSlotInfo.dyeColorID;
			local dyeColorInfo = (dyeColorID and dyeColorID ~= 0) and C_DyeColor.GetDyeColorInfo(dyeColorID) or nil;
			if dyeColorInfo then
				local dyeStr = string.format(HOUSING_DECOR_TOOLTIP_DYES_ENTRY, dyeSlotInfo.dyeColorName, dyeColorInfo.numOwned);

				if dyeColorInfo.numOwned <= 0 then
					dyeStr = RED_FONT_COLOR:WrapTextInColorCode(dyeStr);
				end

				tinsert(dyeStrings, dyeStr);
			end
		end
		if #dyeStrings > 0 then
			GameTooltip_AddBlankLineToTooltip(tooltip);
			anythingAdded = true;
		end

		if #dyeStrings == 1 then
			local dyeEntry = dyeStrings[1];
			GameTooltip_AddNormalLine(tooltip, string.format(HOUSING_DECOR_TOOLTIP_DYES_FORMAT_SINGLE, dyeEntry));
		elseif #dyeStrings > 1 then
			local allDyes = table.concat(dyeStrings, ", ");
			GameTooltip_AddNormalLine(tooltip, string.format(HOUSING_DECOR_TOOLTIP_DYES_FORMAT_MULTIPLE, allDyes));
		end
	end

	return anythingAdded;
end

function BaseHouseEditorModeMixin:PlaySelectedSoundForDecorInfo(decorInfo, isPreview)
	if decorInfo then -- We may not have an info in the case of newly placed decor
		self:PlaySelectedSoundForSize(decorInfo.size, isPreview);
	end
end

function BaseHouseEditorModeMixin:PlaySelectedSoundForHouse()
	local houseExteriorSize = C_HouseExterior.GetCurrentHouseExteriorSize();
	self:PlaySelectedHouseSoundForSize(houseExteriorSize);
end

function BaseHouseEditorModeMixin:PlayPlacementSoundForHouse()
	local houseExteriorSize = C_HouseExterior.GetCurrentHouseExteriorSize();
	self:PlayPlacedHouseSoundForSize(houseExteriorSize);
end

function BaseHouseEditorModeMixin:PlaySoundForSize(size, small, medium, large)
	local sound;
	if size == Enum.HousingCatalogEntrySize.Tiny or size == Enum.HousingCatalogEntrySize.Small then
		sound = small;
	elseif size == Enum.HousingCatalogEntrySize.Medium or size == Enum.HousingCatalogEntrySize.None then
		sound = medium;
	else
		sound = large;
	end
	PlaySound(sound);
end

function BaseHouseEditorModeMixin:PlaySoundForHouseSize(size, small, medium, large)
	local sound;
	if size == Enum.HousingFixtureSize.Small or size == Enum.HousingFixtureSize.Any then
		sound = small;
	elseif size == Enum.HousingFixtureSize.Medium or size == Enum.HousingFixtureSize.None then
		sound = medium;
	else
		sound = large;
	end
	PlaySound(sound);
end

function BaseHouseEditorModeMixin:PlaySelectedSoundForSize(size, isPreview)
	if isPreview then
		self:PlaySoundForSize(size,
			SOUNDKIT.HOUSING_MARKET_SELECT_ITEM_SMALL,
			SOUNDKIT.HOUSING_MARKET_SELECT_ITEM_MEDIUM,
			SOUNDKIT.HOUSING_MARKET_SELECT_ITEM_LARGE
		);
	else
		self:PlaySoundForSize(size,
			SOUNDKIT.HOUSING_SELECT_ITEM_SMALL,
			SOUNDKIT.HOUSING_SELECT_ITEM_MEDIUM,
			SOUNDKIT.HOUSING_SELECT_ITEM_LARGE
		);
	end
end

function BaseHouseEditorModeMixin:PlayPlacedSoundForSize(size, isPreview)
	if isPreview then
		self:PlaySoundForSize(size,
			SOUNDKIT.HOUSING_MARKET_PLACE_ITEM_SMALL,
			SOUNDKIT.HOUSING_MARKET_PLACE_ITEM_MEDIUM,
			SOUNDKIT.HOUSING_MARKET_PLACE_ITEM_LARGE
		);
	else
		self:PlaySoundForSize(size,
			SOUNDKIT.HOUSING_PLACE_ITEM_SMALL,
			SOUNDKIT.HOUSING_PLACE_ITEM_MEDIUM,
			SOUNDKIT.HOUSING_PLACE_ITEM_LARGE
		);
	end
end

function BaseHouseEditorModeMixin:PlaySelectedHouseSoundForSize(size)
	self:PlaySoundForHouseSize(size,
		SOUNDKIT.HOUSING_SELECT_HOUSE_SMALL,
		SOUNDKIT.HOUSING_SELECT_HOUSE_MEDIUM,
		SOUNDKIT.HOUSING_SELECT_HOUSE_LARGE
	);
end

function BaseHouseEditorModeMixin:PlayPlacedHouseSoundForSize(size)
	self:PlaySoundForHouseSize(size,
		SOUNDKIT.HOUSING_PLACE_HOUSE_SMALL,
		SOUNDKIT.HOUSING_PLACE_HOUSE_MEDIUM,
		SOUNDKIT.HOUSING_PLACE_HOUSE_LARGE
	);
end

function BaseHouseEditorModeMixin:ShowDecorInstanceTooltip(decorInstanceInfo)
	-- Optional
	return nil;
end

function BaseHouseEditorModeMixin:ShowHouseTooltip()
	-- Optional
	return nil;
end

function BaseHouseEditorModeMixin:ShowInvalidPlacementDecorTooltip(invalidPlacementInfo)
	-- Optional
	return nil;
end

function BaseHouseEditorModeMixin:ShowInvalidPlacementHouseTooltip(invalidPlacementInfo)
	-- Optional
	return nil;
end

function BaseHouseEditorModeMixin:ShowRoomComponentTooltip(componentInfo)
	-- Optional
	return nil;
end

function BaseHouseEditorModeMixin:TryHandleEscape()
	-- Required
	assert(false);
end

HouseEditorInstructionsContainerMixin = {};

function HouseEditorInstructionsContainerMixin:OnLoad()
	self:UpdateAllVisuals();
end

function HouseEditorInstructionsContainerMixin:UpdateAllVisuals()
	self:CallOnChildrenThenUpdateLayout("UpdateVisuals");
end

function HouseEditorInstructionsContainerMixin:UpdateAllControls()
	self:CallOnChildrenThenUpdateLayout("UpdateControl");
end

function HouseEditorInstructionsContainerMixin:CallOnChildrenThenUpdateLayout(functionName)
	local widestControlWidth;
	local childFrames = {self:GetChildren()};
	for _, child in ipairs(childFrames) do
		child[functionName](child);
	end

	self:UpdateLayout();
end

function HouseEditorInstructionsContainerMixin:UpdateLayout()
	self:MarkDirty();
end

function HouseEditorInstructionsContainerMixin:Layout()
	local widestControlWidth = 0;
	local layoutChildren = self:GetLayoutChildren();
	for _, child in ipairs(layoutChildren) do
		local controlWidth = child:GetControlWidth();
		if controlWidth > widestControlWidth then
			widestControlWidth = controlWidth;
		end
	end

	for _, child in ipairs(layoutChildren) do
		child:SetControlWidth(widestControlWidth);
	end

	LayoutMixin.Layout(self);
end

-- If all individual instructions are bound to the provided valid keys, the single combined instruction will be shown instead
-- Otherwise the combined is hidden and the individual instructions are shown
-- Useful for showing multiple instructions that can be displayed as one cleaner icon depending on their bindings (ex: arrow keys)
function HouseEditorInstructionsContainerMixin:UpdateCombinedInstructions(individualInstructions, combinedInstruction, validKeys)
	local allBoundToCombinableKeys = true;
	for _, instruction in ipairs(individualInstructions) do
		if not instruction.keybindName then
			allBoundToCombinableKeys = false;
			break;
		end

		local key = GetBindingKey(instruction.keybindName);
		if not key or not validKeys[key] then
			allBoundToCombinableKeys = false;
			break;
		end
	end

	for _, instruction in ipairs(individualInstructions) do
		instruction:SetShown(not allBoundToCombinableKeys);
	end

	combinedInstruction:SetShown(allBoundToCombinableKeys);

	self:MarkDirty();
end


-- Icons that should be used in place of the text for certain keybinds
local AlternateKeybindIcons = {
	["MOUSEWHEELUP"] = "housing-hotkey-icon-mousewheel-up",
	["MOUSEWHEELDOWN"] = "housing-hotkey-icon-mousewheel-down",
	["LEFT"] = "housing-hotkey-icon-arrow-left",
	["RIGHT"] = "housing-hotkey-icon-arrow-right",
	["UP"] = "housing-hotkey-icon-arrow-up",
	["DOWN"] = "housing-hotkey-icon-arrow-down",
};

HouseEditorInstructionMixin = {};

function HouseEditorInstructionMixin:OnLoad()
	self:UpdateVisuals();
end

function HouseEditorInstructionMixin:UpdateVisuals()
	self:UpdateControl();
	self:UpdateInstruction();
end

function HouseEditorInstructionMixin:GetControlWidth()
	return self.InstructionText:GetUnboundedStringWidth();
end

function HouseEditorInstructionMixin:SetControlWidth(width)
	self.InstructionText:SetWidth(width);
end

function HouseEditorInstructionMixin:SetEnabled(enabled)
	self:SetAlpha(enabled and 1 or 0.4);
end

function HouseEditorInstructionMixin:UpdateControl()
	local bindingText = nil;
	local bindingIcon = nil;
	if self.keybindName then
		local keybindKey = GetBindingKey(self.keybindName);
		if keybindKey and AlternateKeybindIcons[keybindKey] then
			bindingIcon = AlternateKeybindIcons[keybindKey];
		end

		bindingText = GetBindingKeyForAction(self.keybindName);
	elseif self.controlText then
		bindingText = self.controlText;
	end

	if not self.iconAtlas and (not bindingText or bindingText == "") then
		bindingText = HOUSE_EDITOR_INSTRUCTION_UNBOUND;
	end

	self.Control.Connector:Hide();

	if bindingIcon then
		-- Icon standing in for an active keybind (ex: left arrow icon)
		self.Control.Icon:SetAtlas(bindingIcon);
		self.Control.Icon:Show();
		self.Control.Text:Hide();
		self.Control.Background:Hide();
		self.Control:SetWidth(self.Control.Icon:GetWidth());
	elseif self.iconAtlas and bindingText and bindingText ~= "" then
		-- Both an explicit icon and keybind text (ex: modifier + mouse click)
		self.Control.Text:SetText(bindingText);
		self.Control.Text:Show();
		self.Control.Background:Show();
		self.Control.Connector:Show();
		self.Control.Icon:SetAtlas(self.iconAtlas);
		self.Control.Icon:Show();

		local textWidth = self.Control.Text:GetStringWidth() + 26;
		local controlWidth = textWidth + self.Control.Icon:GetWidth() + 8;
		self.Control.Background:SetWidth(textWidth);
		self.Control:SetWidth(controlWidth);
	elseif bindingText and bindingText ~= "" then
		-- Just keybind or "unbound" text
		self.Control.Text:SetText(bindingText);
		self.Control.Text:Show();
		self.Control.Background:Show();
		self.Control.Icon:Hide();

		local textWidth = (self.Control.Text:GetStringWidth()) + 26;
		self.Control.Background:SetWidth(textWidth);
		self.Control:SetWidth(textWidth);
	else
		if self.iconAtlas then
			self.Control.Icon:SetAtlas(self.iconAtlas);
			self.Control.Icon:Show();
			self.Control:SetWidth(self.Control.Icon:GetWidth());
		else
			self.Control.Icon:Hide();
		end
		self.Control.Text:Hide();
		self.Control.Background:Hide();
	end

	self:MarkDirty();
end

function HouseEditorInstructionMixin:UpdateInstruction()
	if self.instructionText then
		self.InstructionText:SetText(self.instructionText);
		self.InstructionText:Show();
	else
		self.InstructionText:Hide();
	end
	self:MarkDirty();
end

HouseEditorStatefulInstructionMixin = CreateFromMixins(HouseEditorInstructionMixin);

function HouseEditorStatefulInstructionMixin:SetActive(active)
	if active == self.isActive then
		return;
	end

	self.isActive = active;
	self:UpdateInstruction();
end

function HouseEditorStatefulInstructionMixin:IsActive()
	return self.isActive;
end

function HouseEditorStatefulInstructionMixin:OnShow()
	-- If we have an active/inactive state, check it every time we show
	self:UpdateInstruction();
end

function HouseEditorStatefulInstructionMixin:UpdateInstruction()
	if  self.instructionTextActive and self.instructionTextInactive then
		local isActive = self:IsActive();
		self.InstructionText:SetText(isActive and self.instructionTextActive or self.instructionTextInactive);
		self.InstructionText:Show();
		self:MarkDirty();
	else
		HouseEditorInstructionMixin.UpdateInstruction(self);
	end
end

HouseEditorBudgetCountMixin = {};

function HouseEditorBudgetCountMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, self.updateEvents);
	self:UpdateCount();
	self:Layout();
end

function HouseEditorBudgetCountMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, self.updateEvents);
end

function HouseEditorBudgetCountMixin:OnEvent(event, ...)
	-- If other non-update events get added, this will need to check that events is in updateEvents
	self:UpdateCount(event);
	self:Layout();
end

function HouseEditorBudgetCountMixin:OnEnter()
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM");
	GameTooltip_AddHighlightLine(GameTooltip, self.tooltipText);
	GameTooltip:Show();
end

function HouseEditorBudgetCountMixin:OnLeave()
	GameTooltip:Hide();
end

HouseEditorDecorCountMixin = {};

function HouseEditorDecorCountMixin:OnLoad()
	self.updateEvents = {"HOUSING_NUM_DECOR_PLACED_CHANGED", "HOUSE_LEVEL_CHANGED"};
	-- Start with the safe, neutral, fallback tooltip
	self.tooltipText =  HOUSING_DECOR_BUDGET_TOOLTIP;
end

function HouseEditorDecorCountMixin:OnShow()
	self.Icon:SetAtlas(C_Housing.IsInsideHouse() and "house-decor-budget-icon" or "house-decor-exteriorbudget-icon")
	HouseEditorBudgetCountMixin.OnShow(self);
end

function HouseEditorDecorCountMixin:UpdateCount()
	local decorPlaced = C_HousingDecor.GetSpentPlacementBudget();
	local maxDecor = C_HousingDecor.GetMaxPlacementBudget();
	self.Text:SetText(HOUSING_DECOR_PLACED_COUNT_FMT:format(decorPlaced, maxDecor));
	-- Update tooltip text with context-appropriate base and populate with updated count info
	local petDecorPlaced = C_HousingDecor.GetSpentPetPlacementBudget();
	local maxPetDecor = C_HousingDecor.GetMaxPetPlacementBudget();
	local baseTooltip = C_Housing.IsInsideHouse() and HOUSING_DECOR_BUDGET_TOOLTIP_INDOOR or HOUSING_DECOR_BUDGET_TOOLTIP_OUTDOOR;
	self.tooltipText =  baseTooltip:format(decorPlaced, maxDecor, petDecorPlaced, maxPetDecor);
end

HouseEditorPetCountMixin = {};

function HouseEditorPetCountMixin:OnLoad()
	self.updateEvents = {"HOUSING_NUM_DECOR_PLACED_CHANGED", "HOUSING_BASIC_MODE_SELECTED_TARGET_CHANGED"};
	self.tooltipText =  nil;
	self.Text:Hide();
	self.Icon:Hide();
end

function HouseEditorPetCountMixin:UpdateCount(event)
	if event and event == "HOUSING_BASIC_MODE_SELECTED_TARGET_CHANGED" then
		local shouldShowBudget = false;
		if C_HousingBasicMode.IsDecorSelected() then
			local info = C_HousingBasicMode.GetSelectedDecorInfo();
			shouldShowBudget = info and info.canAttachPet;
		end
		self.Text:SetShown(shouldShowBudget);
		self.Icon:SetShown(shouldShowBudget);
	else
		local decorPlaced = C_HousingDecor.GetSpentPetPlacementBudget();
		local maxDecor = C_HousingDecor.GetMaxPetPlacementBudget();
		self.Text:SetText(HOUSING_DECOR_PLACED_COUNT_FMT:format(decorPlaced, maxDecor));
	end
end

HouseEditorRoomCountMixin = {};

function HouseEditorRoomCountMixin:OnLoad()
	self.updateEvents = {"HOUSING_LAYOUT_ROOM_RECEIVED", "HOUSING_LAYOUT_ROOM_REMOVED", "HOUSE_LEVEL_CHANGED"};
	self.tooltipText = HOUSING_LAYOUT_NUM_ROOMS_TOOLTIP;
end

function HouseEditorRoomCountMixin:UpdateCount()
	local currentSpentBudget = C_HousingLayout.GetSpentPlacementBudget();
	local roomPlacementBudget = C_HousingLayout.GetRoomPlacementBudget();
	self.Text:SetText(HOUSING_LAYOUT_NUM_ROOMS:format(currentSpentBudget, roomPlacementBudget));
end
