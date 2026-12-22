PROFESSIONS_SCHEMATIC_REAGENTS_Y_OFFSET = 0; -- Extra space for localization.

StaticPopupDialogs["PROFESSIONS_RECRAFT_REPLACE_OPTIONAL_REAGENT"] = {
	text = "",
	button1 = ACCEPT,
	button2 = CANCEL,

	OnShow = function(dialog, data)
		dialog:SetText(PROFESSIONS_RECRAFTING_REPLACE_OPTIONAL:format(data.name));
	end,

	OnAccept = function(dialog, data)
		data.callback();
	end,

	showAlert = 1,
	hideOnEscape = 1,
	timeout = 0,
	exclusive = 1,
	whileDead = 1,
};

local cooldownFormatter = CreateFromMixins(SecondsFormatterMixin);
cooldownFormatter:Init(
	SecondsFormatterConstants.ZeroApproximationThreshold,
	SecondsFormatter.Abbreviation.None,
	SecondsFormatterConstants.DontRoundUpLastUnit,
	SecondsFormatterConstants.DontConvertToLower);
cooldownFormatter:SetDesiredUnitCount(2);

local LayoutEntry = EnumUtil.MakeEnum("Cooldown", "Description", "Source", "FirstCraftBonus");

local function CreateVerticalLayoutOrganizer(anchor, xPadding, yPadding)
	local OrganizerMixin = {entries = {}};

	xPadding = xPadding or 0;
	yPadding = yPadding or 0;

	function OrganizerMixin:Add(frame, order, xPadding, yPadding)
		table.insert(self.entries, {
			frame = frame,
			order = order,
			xPadding = xPadding or 0,
			yPadding = yPadding or 0,
		});
	end

	function OrganizerMixin:Layout()
		table.sort(self.entries, function(lhs, rhs)
			return lhs.order < rhs.order;
		end);

		local relative = nil;
		for index, entry in ipairs(self.entries) do
			entry.frame:ClearAllPoints();

			if relative then
				local x = xPadding + entry.xPadding;
				local y = -(yPadding + entry.yPadding);
				entry.frame:SetPoint("TOPLEFT", relative, "BOTTOMLEFT", x, y);
			else
				entry.frame:SetPoint(anchor:Get());
			end
			relative = entry.frame;
		end
	end

	return CreateFromMixins(OrganizerMixin);
end

ProfessionsRecipeSchematicFormMixin = CreateFromMixins(CallbackRegistryMixin);

ProfessionsRecipeSchematicFormMixin:GenerateCallbackEvents(
{
    "UseBestQualityModified",
    "AllocationsModified",
});

local ProfessionsRecipeFormEvents =
{
    "NEW_RECIPE_LEARNED",
	"TRACKED_RECIPE_UPDATE",
	"TRADE_SKILL_ITEM_UPDATE",
	"CRAFTING_DETAILS_UPDATE",
	"TRADE_SKILL_FAVORITES_CHANGED",
	"PLAYER_EQUIPMENT_CHANGED",
};

function ProfessionsRecipeSchematicFormMixin:OnLoad()
	CallbackRegistryMixin.OnLoad(self);

	self.elapsed = 0;

	local resetFunc = nil;
	local forbidden = false;
	local postCreate = GenerateClosure(self.OnReagentSlotCreated, self);
	self.reagentSlotPool = CreateFramePool("FRAME", self, "ProfessionsReagentSlotTemplate", resetFunc, forbidden, postCreate);
	self.selectedRecipeLevels = {};

	self.RecraftingRequiredTools:SetPoint("TOPLEFT", self.RecraftingOutputText, "BOTTOMLEFT", 0, -4);

	self.AllocateBestQualityCheckbox.Text:SetText(LIGHTGRAY_FONT_COLOR:WrapTextInColorCode(PROFESSIONS_USE_BEST_QUALITY_REAGENTS));
	self.AllocateBestQualityCheckbox:SetScript("OnClick", function(button, buttonName, down)
		local checked = button:GetChecked();
		Professions.SetShouldAllocateBestQualityReagents(checked);

		self:TriggerEvent(ProfessionsRecipeSchematicFormMixin.Event.UseBestQualityModified, checked);

		self:UpdateAllSlots();

		-- Trick to re-fire the OnEnter script to update the tooltip.
		self.AllocateBestQualityCheckbox:Hide();
		self.AllocateBestQualityCheckbox:Show();
		PlaySound(SOUNDKIT.UI_PROFESSION_USE_BEST_REAGENTS_CHECKBOX);
	end);

	self.AllocateBestQualityCheckbox:SetScript("OnEnter", function(button)
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT");
		local checked = button:GetChecked();
		if checked then
			GameTooltip_AddNormalLine(GameTooltip, PROFESSIONS_USE_LOWEST_QUALITY_REAGENTS);
		else
			GameTooltip_AddNormalLine(GameTooltip, PROFESSIONS_USE_HIGHEST_QUALITY_REAGENTS);
		end
		GameTooltip:Show();
	end);
	self.AllocateBestQualityCheckbox:SetScript("OnLeave", GameTooltip_Hide);

	self.TrackRecipeCheckbox.Text:SetText(LIGHTGRAY_FONT_COLOR:WrapTextInColorCode(PROFESSIONS_TRACK_RECIPE));
	self.TrackRecipeCheckbox:SetPoint("TOPRIGHT", -(self.TrackRecipeCheckbox.Text:GetStringWidth() + 20), -16);
	self.TrackRecipeCheckbox:SetScript("OnClick", function(button, buttonName, down)
		local currentRecipeInfo = self:GetRecipeInfo();
		local checked = button:GetChecked();

		local isRecraft = self.transaction:IsRecraft();
		C_TradeSkillUI.SetRecipeTracked(currentRecipeInfo.recipeID, checked, isRecraft);
		PlaySound(SOUNDKIT.UI_PROFESSION_TRACK_RECIPE_CHECKBOX);
	end);

	self.RecipeLevelBar:SetPoint("TOPLEFT", self.OutputText, "TOPRIGHT", 57, 0);

	self.Stars:SetPoint("TOPLEFT", self.OutputText, "TOPLEFT", 0, -15);
	self.Stars:SetScript("OnLeave", GameTooltip_Hide);

	self.RecipeLevelDropdown:SetSelectionCallback(function(recipeInfo, level)
		self:SetSelectedRecipeLevel(recipeInfo.recipeID, level);
		self:Init(recipeInfo);
	end);

	self.statsChangedHandler = GenerateClosure(self.OnAllocationsChanged, self);

	local function SetFavoriteTooltip(button)
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT");
		GameTooltip_AddHighlightLine(GameTooltip, button:GetChecked() and BATTLE_PET_UNFAVORITE or BATTLE_PET_FAVORITE);
		GameTooltip:Show();
	end

	self.FavoriteButton:SetScript("OnClick", function(button, buttonName, down)
		local checked = button:GetChecked();
		local currentRecipeInfo = self:GetRecipeInfo();
		C_TradeSkillUI.SetRecipeFavorite(currentRecipeInfo.recipeID, checked);

		self.FavoriteButton:SetIsFavorite(checked);
		PlaySound(SOUNDKIT.UI_PROFESSION_TRACK_RECIPE_CHECKBOX);

		SetFavoriteTooltip(button);
	end);

	self.FavoriteButton:SetScript("OnEnter", function(button)
		SetFavoriteTooltip(button);
	end);

	self.FavoriteButton:SetScript("OnLeave", GameTooltip_Hide);

	self.FirstCraftBonus:SetScript("OnEnter", function()
		GameTooltip:SetOwner(self.FirstCraftBonus, "ANCHOR_RIGHT");
		GameTooltip_AddNormalLine(GameTooltip, PROFESSIONS_FIRST_CRAFT_DESCRIPTION);
		GameTooltip:Show();
	end);

	-- Ensure all frames are in a default state when no recipe is set so when the frame is shown
	-- it doesn't look broken while waiting on the current recipe to be set.
	local recipeInfo, isRecraftOverride = nil, nil;
	self:Init(recipeInfo, isRecraftOverride);
end

function ProfessionsRecipeSchematicFormMixin:OnShow()
    FrameUtil.RegisterFrameForEvents(self, ProfessionsRecipeFormEvents);

	local recipeInfo = self:GetRecipeInfo();
	if recipeInfo then
		-- Details, including optional reagent unlocks, may have changed due to purchasing specialization points
		self:Init(recipeInfo, self.isRecraftOverride);
		self:UpdateDetailsStats();
	end

	FrameUtil.RegisterUpdateFunction(self, .75, GenerateClosure(self.Update, self));
end

function ProfessionsRecipeSchematicFormMixin:OnHide()
    FrameUtil.UnregisterFrameForEvents(self, ProfessionsRecipeFormEvents);

	ItemButtonUtil.TriggerEvent(ItemButtonUtil.Event.ItemContextChanged);

	self.QualityDialog:Close();

	self:CancelEquippedToolsLoad();

	FrameUtil.UnregisterUpdateFunction(self);
end

function ProfessionsRecipeSchematicFormMixin:IsCurrentRecipe(recipeID)
	local currentRecipeInfo = self:GetRecipeInfo();
	local isCurrent = currentRecipeInfo and currentRecipeInfo.recipeID == recipeID;
	return isCurrent, currentRecipeInfo;
end

function ProfessionsRecipeSchematicFormMixin:OnEvent(event, ...)
	if event == "NEW_RECIPE_LEARNED" then
		local recipeID, recipeLevel, baseRecipeID = ...;
		local isCurrent, currentRecipeInfo = self:IsCurrentRecipe(baseRecipeID);
		if isCurrent then
			self:SetSelectedRecipeLevel(baseRecipeID, recipeLevel);
			self:Init(currentRecipeInfo);
		end
	elseif event == "TRACKED_RECIPE_UPDATE" then
		local recipeID, tracked = ...
		local isCurrent = self:IsCurrentRecipe(recipeID);
		if isCurrent then
			self.TrackRecipeCheckbox:SetChecked(tracked);
		end
	elseif event == "TRADE_SKILL_ITEM_UPDATE" then
		if self.transaction and self.transaction:IsRecraft() then
			local itemGUID = ...;
			if itemGUID == self.transaction:GetRecraftAllocation() then
				local clearExpected = true;
				self.transaction:SanitizeRecraftAllocation(clearExpected);
				self.transaction:SanitizeOptionalAllocations();
			end
		end
	elseif event == "CRAFTING_DETAILS_UPDATE" then
		self:UpdateDetailsStats();
	elseif event == "TRADE_SKILL_FAVORITES_CHANGED" then
		local isFavorite, recipeID  = ...;
		local isCurrent = self:IsCurrentRecipe(recipeID);
		if isCurrent and self.FavoriteButton:IsShown() then
			self.FavoriteButton:SetChecked(isFavorite);
			self.FavoriteButton:SetIsFavorite(isFavorite);
		end
	elseif event == "PLAYER_EQUIPMENT_CHANGED" then
		-- The pending load may no longer match the equipped tools.
		if self:CancelEquippedToolsLoad() then
			self:Refresh();
		end
	end
end

function ProfessionsRecipeSchematicFormMixin:SetMaximized()
	self:Refresh();

	self.Details:SetMaximized();
end

function ProfessionsRecipeSchematicFormMixin:SetMinimized()
	self:Refresh();

	self.Details:SetMinimized();
end

function ProfessionsRecipeSchematicFormMixin:Update()
	if self.UpdateCooldown then
		self.UpdateCooldown();
	end

	if self.UpdateRequiredTools then
		self.UpdateRequiredTools();
	end
end

function ProfessionsRecipeSchematicFormMixin:Refresh()
	local recipeInfo = self:GetRecipeInfo();
	if recipeInfo then
		-- Details may have changed due to purchasing specialization points
		self:Init(recipeInfo);
		self:UpdateDetailsStats();
	end
end

-- Refresh bonuses in case tool items were evicted
function ProfessionsRecipeSchematicFormMixin:EnsureEquippedToolsLoaded()
	local professionInfo = Professions.GetProfessionInfo();
	local slots = professionInfo.profession and C_TradeSkillUI.GetProfessionSlots(professionInfo.profession);
	if not slots then
		return true;
	end

	local missingItemIDs = {};
	for _, slot in ipairs(slots) do
		local itemID = GetInventoryItemID("player", slot);
		if itemID and not C_Item.IsItemDataCachedByID(itemID) then
			table.insert(missingItemIDs, itemID);
		end
	end

	if #missingItemIDs == 0 then
		return true;
	end

	if not self.equippedToolsContainer then
		local container = ContinuableContainer:Create();
		self.equippedToolsContainer = container;
		for _, itemID in ipairs(missingItemIDs) do
			container:AddContinuable(Item:CreateFromItemID(itemID));
		end
		container:ContinueOnLoad(function()
			self.equippedToolsContainer = nil;
			self:Refresh();
		end);
	end
	return false;
end

function ProfessionsRecipeSchematicFormMixin:CancelEquippedToolsLoad()
	if self.equippedToolsContainer then
		self.equippedToolsContainer:Cancel();
		self.equippedToolsContainer = nil;
		return true;
	end
	return false;
end

function ProfessionsRecipeSchematicFormMixin:GetRecipeOperationInfo()
	local recipeInfo = self.currentRecipeInfo;
	if not recipeInfo then
		return nil;
	end

	local toolsLoaded = self:EnsureEquippedToolsLoaded();
	if not toolsLoaded and self.lastOperationRecipeID == recipeInfo.recipeID then
		return self.lastOperationInfo;
	end

	local operationInfo = self:CalculateRecipeOperationInfo();
	if toolsLoaded then
		self.lastOperationInfo = operationInfo;
		self.lastOperationRecipeID = recipeInfo.recipeID;
	end
	return operationInfo;
end

function ProfessionsRecipeSchematicFormMixin:CalculateRecipeOperationInfo()
	local recipeInfo = self.currentRecipeInfo;
	if recipeInfo then
		if self.recipeSchematic.recipeType == Enum.TradeskillRecipeType.Gathering then
			return C_TradeSkillUI.GetGatheringOperationInfo(recipeInfo.recipeID);
		elseif self.recipeSchematic.hasCraftingOperationInfo then
			local recraftItemGUID, recraftOrderID = self.transaction:GetRecraftAllocation();
			local attemptToApplyConcentration = self.transaction:IsApplyingConcentration();

			local function GetCraftingOperationInfo(applyConcentration)
				if recraftOrderID then
					return C_TradeSkillUI.GetCraftingOperationInfoForOrder(recipeInfo.recipeID, self.transaction:CreateCraftingReagentInfoTbl(), recraftOrderID, applyConcentration);
				else
					return C_TradeSkillUI.GetCraftingOperationInfo(recipeInfo.recipeID, self.transaction:CreateCraftingReagentInfoTbl(), self.transaction:GetAllocationItemGUID(), applyConcentration);
				end
			end

			local operationInfo = GetCraftingOperationInfo(attemptToApplyConcentration);
			if not operationInfo and attemptToApplyConcentration then
				-- Changing reagents can increase the concentration cost and cause the operation to fail.
				-- Retry without concentration and disable concentration if the operation succeeds without it.
				operationInfo = GetCraftingOperationInfo(false);
				if operationInfo then
					self.transaction:SetApplyConcentration(false);
				end
			end
			return operationInfo;
		end
	end
end

-- OverrideQuality has to be passed into GameTooltip:SetRecipeResultItem in order for applyConcentration to be respected.
-- Otherwise, the tooltip code automatically determines the current output item quality without applying concentration.
function ProfessionsRecipeSchematicFormMixin:GetOutputOverrideQualityID()
	local operationInfo = self:GetRecipeOperationInfo();
	if not operationInfo or not self.currentRecipeInfo.qualityIDs then
		return nil;
	end

	return self.currentRecipeInfo.qualityIDs[operationInfo.craftingQuality];
end

function ProfessionsRecipeSchematicFormMixin:ClearTransaction()
	self.transaction = nil;
end

local RequirementTypeToString =
{
	[Enum.RecipeRequirementType.SpellFocus] = "SpellFocusRequirement",
	[Enum.RecipeRequirementType.Totem] = "TotemRequirement",
	[Enum.RecipeRequirementType.Area] = "AreaRequirement",
};
local StringToRequirementType = tInvert(RequirementTypeToString);

local function FormatRequirements(requirements)
	local formattedRequirements = {};
	for index, recipeRequirement in ipairs(requirements) do
		table.insert(formattedRequirements, LinkUtil.FormatLink(RequirementTypeToString[recipeRequirement.type], recipeRequirement.name));
		table.insert(formattedRequirements, recipeRequirement.met);
	end
	return formattedRequirements;
end

local function SetTextToFit(fontString, text, maxWidth, multiline)
	fontString:SetHeight(200);
	fontString:SetText(text);

	fontString:SetWidth(maxWidth);
	if not multiline then
		fontString:SetWidth(fontString:GetStringWidth());
	end

	fontString:SetHeight(fontString:GetStringHeight());
end

function ProfessionsRecipeSchematicFormMixin:Init(recipeInfo, isRecraftOverride)
	local xPadding = 0;
	local yPadding = 4;
	local anchor = AnchorUtil.CreateAnchor("TOPLEFT", self.OutputIcon, "BOTTOMLEFT", -1, -12);
	local organizer = CreateVerticalLayoutOrganizer(anchor, xPadding, yPadding);

	self.UpdateRequiredTools = nil;
	self.UpdateCooldown = nil;

	self.OutputIcon:Hide();
	self.OutputText:Hide();
	self.OutputSubText:Hide();
	self.Description:Hide();
	self:ClearRecipeDescription();

	self.RecraftingDescription:Hide();
	self.RequiredTools:Hide();
	self.RecraftingRequiredTools:Hide();
	self.RecraftingOutputText:Hide();
	self.Stars:SetScript("OnEnter", nil);
	self.Stars:Hide();
	self.RecipeLevelBar:Hide();
	self.RecipeLevelDropdown:Hide();
	self.MinimizedCooldown:Hide();
	self.MinimizedCooldown:SetText("");
	self.Cooldown:Hide();
	self.Cooldown:SetText("");
	self.RecipeSourceButton:Hide();
	self.FirstCraftBonus:Hide();
	self.FavoriteButton:Hide();
	self.TrackRecipeCheckbox:Hide();
	self.AllocateBestQualityCheckbox:Hide();

	self.Reagents:Hide();
	self.OptionalReagents:Hide();
	self.FinishingReagents:Hide();
	self.Concentrate:Hide();
	self.Details:Hide();

	self.currentRecipeInfo = recipeInfo;

	local minimized = ProfessionsUtil.IsCraftingMinimized();
	if self.NineSlice then
		self.NineSlice:SetShown(not self.isInspection and not minimized);
	end

	local hasRecipe = recipeInfo ~= nil;

	local extraSlotFrames = self.extraSlotFrames or {};
	for _, frame in ipairs(extraSlotFrames) do
		frame:SetShown(false);
	end

	if not hasRecipe then
		self.Details:CancelAllAnims();
		return;
	end

	local recipeID = recipeInfo.recipeID;
	local isRecipeInfoRecraft = recipeInfo.isRecraft;
	local isRecraft = isRecraftOverride;
	if isRecraft == nil then
		isRecraft = isRecipeInfoRecraft;
	end
	self.isRecraftOverride = isRecraftOverride;

	local recraftTransitionData = Professions.GetRecraftingTransitionData();
	if self.isInspection then
		recraftTransitionData = nil;
	end

	if recraftTransitionData and isRecraftOverride == nil then
		isRecraft = true;
	end

	local newTransaction = not self.transaction or (self.transaction:GetRecipeID() ~= recipeID);
	if not newTransaction and (self.transaction and self.transaction:IsRecraft()) and isRecraftOverride == nil then
		isRecraft = true;
	end

	self.isRecraft = isRecraft;

	if newTransaction then
		self.QualityDialog:Close();
	end

	ItemButtonUtil.TriggerEvent(ItemButtonUtil.Event.ItemContextChanged);

	self.RecraftingDescription:SetShown(isRecipeInfoRecraft);

	if isRecraft then
		self.RecraftingOutputText:Show();
	else
		self.OutputIcon:Show();
		self.OutputText:Show();
		if self.isInspection then
			self.OutputText:SetPoint("LEFT", self.OutputIcon, "RIGHT", 14, 0);
		else
			self.OutputText:SetPoint("LEFT", self.OutputIcon, "RIGHT", 14, 17);
		end
	end

	if minimized or self.isInspection then
		self.OutputIcon:SetPoint("TOPLEFT", 28, -33);
		self.RecraftingOutputText:SetPoint("TOPLEFT", 28, -12);
	else
		self.OutputIcon:SetPoint("TOPLEFT", 28, -28);
		self.RecraftingOutputText:SetPoint("TOPLEFT", 28, -32);
	end

	local showFavoriteButton = not self.isInspection and self.canShowFavoriteButton and recipeInfo.learned and not isRecraft and not C_TradeSkillUI.IsNPCCrafting();
	self.FavoriteButton:SetShown(showFavoriteButton);
	if showFavoriteButton then
		local isFavorite = C_TradeSkillUI.IsRecipeFavorite(recipeID);
		self.FavoriteButton:SetChecked(isFavorite);
		self.FavoriteButton:SetIsFavorite(isFavorite);

		self.FavoriteButton:ClearAllPoints();

		if minimized then
			self.FavoriteButton:SetPoint("TOPRIGHT", -10, -10);
		else
			self.FavoriteButton:SetPoint("LEFT", self.OutputText, "RIGHT", 4, 1);
		end
	end

	self.recipeSchematic = ProfessionsUtil.GetRecipeSchematic(recipeID, isRecraft, self:GetCurrentRecipeLevel());
	local isSalvage = self.recipeSchematic.recipeType == Enum.TradeskillRecipeType.Salvage;

	if newTransaction then
		self.transaction = CreateProfessionsRecipeTransaction(self.recipeSchematic);
		self.transaction:SetRecraft(isRecraft);
	else
		-- Remove allocation handlers while we're initializing the form
		-- otherwise we're going to flood the details stats panel with
		-- irrelevant events. Altrnatively, the details panel could
		-- defer handling the changed event until end of frame, but it
		-- would first need to be guaranteed that no state is accessed
		-- off the details frame that would not have been set as expected.
		self.transaction:SetAllocationsChangedHandler(nil);

		if self.transaction:IsRecraft() == nil then
			self.transaction:SetRecraft(isRecraft);
		end
	end

	local function AllocateModification(slotIndex, reagentSlotSchematic)
		local modification = self.transaction:GetModification(reagentSlotSchematic.dataSlotIndex);
		if Professions.IsValidModification(modification) then
			self.transaction:OverwriteAllocation(slotIndex, modification.reagent, reagentSlotSchematic:GetQuantityRequired(modification.reagent));
		end
	end

	if recraftTransitionData then
		self.transaction:SetRecraftAllocation(recraftTransitionData.itemGUID);

		if newTransaction then
			for slotIndex, reagentSlotSchematic in ipairs(self.recipeSchematic.reagentSlotSchematics) do
				if reagentSlotSchematic.dataSlotType == Enum.TradeskillSlotDataType.ModifiedReagent then
					AllocateModification(slotIndex, reagentSlotSchematic);
				end
			end
		end
	end

	local shouldShowTrackRecipe = InputUtil.IsMKBUIEnabled() and not (minimized or self.isInspection) and self.showTrackRecipe and self.transaction:HasReagentSlots() and Professions.CanTrackRecipe(recipeInfo);
	self.TrackRecipeCheckbox:SetShown(shouldShowTrackRecipe);
	self.TrackRecipeCheckbox:SetChecked(C_TradeSkillUI.IsRecipeTracked(recipeInfo.recipeID, isRecraft));

	-- If the item we're creating has no quality then default to using the lowest quality
	-- reagents. If so, also hide the check box so that the player doesn't reactivate the option for no benefit.
	local alwaysUsesLowestQuality = recipeInfo.alwaysUsesLowestQuality;
	local shouldAllocateBest = not alwaysUsesLowestQuality and Professions.ShouldAllocateBestQualityReagents();

	if newTransaction or not self.transaction:IsManuallyAllocated() then
		self.transaction:SanitizeOptionalAllocations();
		-- Unless the allocation has been manually changed, the 'best quality reagent' option is used to
		-- auto-allocate the reagents.
		Professions.AllocateAllBasicReagents(self.transaction, shouldAllocateBest);
	else
		-- We still need to sanitize the transaction to remove allocations we no longer have even if
		-- we're manually allocating. When we run out of a reagent, we expect the allocation to be
		-- removed.
		self.transaction:SanitizeAllocations();
	end

	-- Verifies that targets are still valid, and that the item modifications
	-- for the item are updated if a recraft target.
	self.transaction:SanitizeTargetAllocations();

	if self.QualityDialog:IsShown() then
		local slotIndex = self.QualityDialog:GetSlotIndex();
		local allocationsCopy = self.transaction:GetAllocationsCopy(slotIndex);
		self.QualityDialog:ReinitAllocations(allocationsCopy);
	end

	local isCooldownOrganized = false;
	local function UpdateCooldown()
		local function UpdateText(fontString)
			if recipeInfo.disabled then
				fontString:SetTextColor(RED_FONT_COLOR.r, RED_FONT_COLOR.g, RED_FONT_COLOR.b);
				fontString:SetText(recipeInfo.disabledReason);
				return true;
			end

			cooldownFormatter:SetMinInterval(SecondsFormatter.Interval.Seconds);

			local cooldown, isDayCooldown, charges, maxCharges = C_TradeSkillUI.GetRecipeCooldown(recipeID);
			if maxCharges and charges and maxCharges > 0 and (charges > 0 or not cooldown) then
				if charges < maxCharges and cooldown then
					cooldownFormatter:SetConvertToLower(true);
					fontString:SetFormattedText(TRADESKILL_CHARGES_REMAINING_NEXT_USE:format(charges, maxCharges, cooldownFormatter:Format(cooldown)));
				else
					fontString:SetFormattedText(TRADESKILL_CHARGES_REMAINING, charges, maxCharges);
				end
				fontString:SetTextColor(HIGHLIGHT_FONT_COLOR.r, HIGHLIGHT_FONT_COLOR.g, HIGHLIGHT_FONT_COLOR.b);
				return true;
			end

			if cooldown then
				local function SetCooldownRemaining(cooldown)
					fontString:SetText(COOLDOWN_REMAINING.." "..cooldownFormatter:Format(cooldown));
				end

				if not isDayCooldown then
					cooldownFormatter:SetConvertToLower(false);
					SetCooldownRemaining(cooldown);
				elseif cooldown > SECONDS_PER_DAY then
					cooldownFormatter:SetConvertToLower(false);
					cooldownFormatter:SetMinInterval(SecondsFormatter.Interval.Hours);
					SetCooldownRemaining(cooldown);
				else
					fontString:SetText(COOLDOWN_EXPIRES_AT_MIDNIGHT);
				end

				fontString:SetTextColor(RED_FONT_COLOR.r, RED_FONT_COLOR.g, RED_FONT_COLOR.b);
				return true;
			end

			fontString:SetText("");
			return false;
		end

		local cooldownFontString;
		if minimized then
			cooldownFontString = self.MinimizedCooldown;
		else
			cooldownFontString = self.Cooldown;
		end

		local shown = UpdateText(cooldownFontString);
		cooldownFontString:SetShown(shown);
		if shown then
			if minimized then
				local anchorTo;
				if #C_TradeSkillUI.GetRecipeRequirements(recipeID) > 0 then
					anchorTo = isRecraft and self.RecraftingRequiredTools or self.RequiredTools;
				elseif self.RecraftingOutputText:IsShown() then
					anchorTo = self.RecraftingOutputText;
				else
					anchorTo = self.OutputText;
				end

				self.MinimizedCooldown:SetPoint("TOPLEFT", anchorTo, "BOTTOMLEFT", 0, -5);
			else
				if not isCooldownOrganized then
					isCooldownOrganized = true;
					organizer:Add(self.Cooldown, LayoutEntry.Cooldown);
					organizer:Layout();
				end
			end
		end
	end

	if not self.isInspection then
		self.UpdateCooldown = UpdateCooldown;
		UpdateCooldown();
	end

	local sourceText, sourceTextIsForNextRank;
	if not recipeInfo.learned then
		sourceText = C_TradeSkillUI.GetRecipeSourceText(recipeID);
	elseif recipeInfo.nextRecipeID then
		sourceText = C_TradeSkillUI.GetRecipeSourceText(recipeInfo.nextRecipeID);
		sourceTextIsForNextRank = true;
	end

	if (not (minimized or self.isInspection or isRecraft)) and sourceText then
		if sourceTextIsForNextRank then
			self.RecipeSourceButton.Text:SetText(TRADESKILL_NEXT_RANK_HEADER);
		else
			self.RecipeSourceButton.Text:SetText(TRADESKILL_UNLEARNED_RECIPE_HEADER);
		end

		self.RecipeSourceButton:SetScript("OnEnter", function()
			GameTooltip:SetOwner(self.RecipeSourceButton.Text, "ANCHOR_RIGHT");
			GameTooltip:SetCustomWordWrapMinWidth(350);
			GameTooltip_AddHighlightLine(GameTooltip, sourceText);
			GameTooltip:Show();
		end);

		self.RecipeSourceButton:Show();
		organizer:Add(self.RecipeSourceButton, LayoutEntry.Source, 0, 10);
	end

	if not (minimized or self.isInspection or isRecraft) and recipeInfo.learned and (not self.RecipeSourceButton:IsVisible()) and C_TradeSkillUI.IsRecipeFirstCraft(recipeID) then
		self.FirstCraftBonus:Show();
		organizer:Add(self.FirstCraftBonus, LayoutEntry.FirstCraftBonus, 0, 10);
	end

	if self.loader then
		self.loader:Cancel();
	end
	self.OutputIcon.hasItem = false;
	self.loader = CreateProfessionsRecipeLoader(self.recipeSchematic, function()
		if not (minimized or self.isInspection or isRecraft) then
			self:UpdateRecipeDescription();
		end

		-- Description needs to be included in layout since other frames are anchored to it.
		organizer:Add(self.Description, LayoutEntry.Description, 0, 5);
		organizer:Layout();

		self:UpdateOutputItem();
	end);

	self.OutputIcon:SetScript("OnEnter", function()
		GameTooltip:SetOwner(self.OutputIcon, "ANCHOR_RIGHT");
		local reagentInfos = self.transaction:CreateCraftingReagentInfoTbl();

		self.OutputIcon:SetScript("OnUpdate", function()
			GameTooltip:SetRecipeResultItem(self.recipeSchematic.recipeID, reagentInfos, self.transaction:GetAllocationItemGUID(), self:GetCurrentRecipeLevel(), self:GetOutputOverrideQualityID());
			InputUtil.CursorUpdate(self.OutputIcon);
		end);
	end);

	self.OutputIcon:SetScript("OnLeave", function()
		GameTooltip_Hide();
		ResetCursor();
		self.OutputIcon:SetScript("OnUpdate", nil);
	end);

	self.OutputIcon:SetScript("OnClick", function()
		local outputItemInfo = C_TradeSkillUI.GetRecipeOutputItemData(recipeID, self.transaction:CreateCraftingReagentInfoTbl(), self.transaction:GetAllocationItemGUID(), self:GetOutputOverrideQualityID());
		HandleModifiedItemClick(outputItemInfo.hyperlink);
	end);

	if Professions.HasRecipeRanks(recipeInfo) then
		if not minimized then
			local rank = Professions.GetRecipeRankLearned(recipeInfo);

			self.Stars:SetScript("OnEnter", function()
				GameTooltip:SetOwner(self.Stars, "ANCHOR_TOPLEFT");
				GameTooltip:SetRecipeRankInfo(recipeID, rank);
				GameTooltip:Show();
			end);

			for index, star in ipairs(self.Stars.Stars) do
				star.Earned:SetShown(index <= rank);
			end

			self.Stars:Show();
		end
	elseif recipeInfo.unlockedRecipeLevel then
		-- The current recipe info won't have updated experience and recipe level information,
		-- so we need to fetch an updated state.
		local updatedRecipeInfo = C_TradeSkillUI.GetRecipeInfo(recipeID);

		if not minimized then
			self.RecipeLevelBar:SetExperience(updatedRecipeInfo);
		end

		if not self:GetCurrentRecipeLevel() then
			self:SetSelectedRecipeLevel(recipeID, updatedRecipeInfo.unlockedRecipeLevel);
		end

		if not minimized then
			self.RecipeLevelDropdown:SetRecipeInfo(updatedRecipeInfo, self:GetCurrentRecipeLevel());
			self.RecipeLevelDropdown:Show();
			self.RecipeLevelBar:Show();
		end
	end

	self.RecraftingRequiredTools:Hide();
	self.RequiredTools:Hide();
	if not self.isInspection then
		if #C_TradeSkillUI.GetRecipeRequirements(recipeID) > 0 then
			local fontString = isRecraft and self.RecraftingRequiredTools or self.RequiredTools;
			fontString:Show();

			self.UpdateRequiredTools = function()
				-- Requirements need to be fetched on every update because it contains the updated
				-- .met field that we need to colorize the string correctly.
				local requirements = C_TradeSkillUI.GetRecipeRequirements(recipeID);
				if (#requirements > 0) then
					local requirementsText = StringUtil.JoinAlternatingConditionalColor(", ", RED_FONT_COLOR, unpack(FormatRequirements(requirements)));
					local maxWidth, multiline = self:GetRequiredToolsTextLayout(minimized);
					SetTextToFit(fontString, PROFESSIONS_REQUIRED_TOOLS:format(requirementsText), maxWidth, multiline);
				else
					fontString:SetText("");
				end
			end

			self.UpdateRequiredTools();
		end

		if self.Stars:IsShown() then
			self.RequiredTools:SetPoint("TOPLEFT", self.OutputText, "BOTTOMLEFT", 0, -20);
		else
			self.RequiredTools:SetPoint("TOPLEFT", self.OutputText, "BOTTOMLEFT", 0, -4);
		end
	end

	self.reagentSlotPool:ReleaseAll();
	self.reagentSlots = {};
	self.Reagents:Show();

	local slotParents =
	{
		[Enum.CraftingReagentType.Basic] = self.Reagents,
		[Enum.CraftingReagentType.Modifying] = self.OptionalReagents,
	};

	if minimized then
		slotParents[Enum.CraftingReagentType.Finishing] = self.FinishingReagents;
	else
		slotParents[Enum.CraftingReagentType.Finishing] = self.Details.CraftingChoicesContainer.FinishingReagentSlotContainer;
	end

	if isRecraft then
		self.recraftSlot:Show();
		self.recraftSlot:Init(self.transaction);

		self.recraftSlot.InputSlot:SetScript("OnMouseDown", function(button, buttonName, down)
			if buttonName == "LeftButton" then
				-- If the user currently has an item on the cursor that could transition to recraft, drop it here instead of opening the flyout.
				if self.recraftSlot.InputSlot:CheckDropCursorItemOnSlot() then
					return;
				end

				if IsProfessionsItemFlyoutOpen() then
					CloseProfessionsItemFlyout();
					return;
				end

				local behavior = CreateProfessionsRecraftFlyout(self.transaction);
				local flyout = OpenProfessionsItemFlyout(self.recraftSlot.InputSlot, self, behavior);

				local function OnFlyoutItemSelected(o, flyout, elementData)
					Professions.TransitionToRecraft(elementData.itemGUID);

					local itemLocation = C_Item.GetItemLocation(elementData.itemGUID);
					C_Sound.PlayItemSound(Enum.ItemSoundType.Drop, itemLocation);
				end

				flyout:RegisterCallback(ProfessionsFlyoutMixin.Event.ItemSelected, OnFlyoutItemSelected, slot);
			end
		end);

		self.recraftSlot.InputSlot:SetScript("OnEnter", function()
			GameTooltip:SetOwner(self.recraftSlot.InputSlot, "ANCHOR_RIGHT");

			local itemGUID = self.transaction:GetRecraftAllocation();
			if itemGUID then
				GameTooltip:SetItemByGUID(itemGUID);
				GameTooltip_AddBlankLineToTooltip(GameTooltip);
				GameTooltip_AddInstructionLine(GameTooltip, RECRAFT_REAGENT_TOOLTIP_CLICK_TO_REPLACE);
			else
				GameTooltip_AddInstructionLine(GameTooltip, RECRAFT_REAGENT_TOOLTIP_CLICK_TO_ADD);
			end
			GameTooltip:Show();
		end);

		self.recraftSlot.OutputSlot:SetScript("OnEnter", function()
			local itemGUID = self.transaction:GetRecraftAllocation();
			if itemGUID then
				GameTooltip:SetOwner(self.recraftSlot.OutputSlot, "ANCHOR_RIGHT");

				local reagentInfos = self.transaction:CreateCraftingReagentInfoTbl();
				GameTooltip:SetRecipeResultItem(self.recipeSchematic.recipeID, reagentInfos, self.transaction:GetRecraftAllocation(), self:GetCurrentRecipeLevel(), self:GetOutputOverrideQualityID());
			end
		end);

		self.recraftSlot.OutputSlot:SetScript("OnClick", function()
			local itemGUID = self.transaction:GetRecraftAllocation();
			if itemGUID then
				local reagentInfos = self.transaction:CreateCraftingReagentInfoTbl();
				local optionalReagents = self.transaction:CreateOptionalCraftingReagentInfoTbl();
				local outputItemInfo = C_TradeSkillUI.GetRecipeOutputItemData(self.recipeSchematic.recipeID, reagentInfos, itemGUID);
				if outputItemInfo and outputItemInfo.hyperlink then
					HandleModifiedItemClick(outputItemInfo.hyperlink);
				end
			end
		end);
	end

	if isRecipeInfoRecraft then
		self.RecraftingDescription:SetPoint("TOPLEFT", self.recraftSlot, "BOTTOMLEFT");
		self.RecraftingDescription:SetTextColor(GRAY_FONT_COLOR:GetRGB());
	end

	for slotIndex, reagentSlotSchematic in ipairs(self.recipeSchematic.reagentSlotSchematics) do
		if isRecraft or not reagentSlotSchematic.hiddenInCraftingForm then
			local reagentType = reagentSlotSchematic.reagentType;
			-- modifying-required slots cannot be correctly ordered by their logical slot indices, but design wants them at the top.
			local isModifyingRequiredSlot = ProfessionsUtil.IsReagentSlotModifyingRequired(reagentSlotSchematic);
			local sectionType = (isModifyingRequiredSlot and Enum.CraftingReagentType.Basic) or reagentType;

			local slots = self.reagentSlots[sectionType];
			if not slots then
				slots = {};
				self.reagentSlots[sectionType] = slots;
			end

			local slot = self.reagentSlotPool:Acquire();
			if isModifyingRequiredSlot then
				table.insert(slots, 1, slot);
			else
				table.insert(slots, slot);
			end

			slot:SetParent(slotParents[sectionType]);

			slot.CustomerState:SetShown(false);
			slot:Init(self.transaction, reagentSlotSchematic);
			slot:Show();

			if reagentType == Enum.CraftingReagentType.Basic then
				if Professions.GetReagentInputMode(reagentSlotSchematic) == Professions.ReagentInputMode.Quality then
					slot.Button:SetScript("OnClick", function(button, buttonName, down)
						if slot:IsLoading() then
							return;
						end

						if IsShiftKeyDown() then
							local qualityIndex = Professions.FindFirstQualityAllocated(self.transaction, reagentSlotSchematic) or 1;
							Professions.HandleQualityReagentLink(recipeID, reagentSlotSchematic, qualityIndex);
							return;
						end

						if not Professions.InLocalCraftingMode() then
							return;
						end

						if not slot:IsUnallocatable() and not self.isInspection then
							if buttonName == "LeftButton" then
								local function OnAllocationsAccepted(dialog, allocations, reagentSlotSchematic)
									self.transaction:OverwriteAllocations(reagentSlotSchematic.slotIndex, allocations);
									self.transaction:SetManuallyAllocated(true);

									slot:Update();

									self:TriggerEvent(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified);
								end

								self.QualityDialog:RegisterCallback(ProfessionsQualityDialogMixin.Event.Accepted, OnAllocationsAccepted, slot);

								local allocationsCopy = self.transaction:GetAllocationsCopy(slotIndex);
								local disallowZeroAllocations = true;
								self.QualityDialog:Open(recipeID, reagentSlotSchematic, allocationsCopy, slotIndex, disallowZeroAllocations, self.transaction:ShouldUseCharacterInventoryOnly());
							end
						end
					end);

					slot.Button:SetScript("OnEnter", function()
						if slot:IsLoading() then
							return;
						end

						GameTooltip:SetOwner(slot.Button, "ANCHOR_RIGHT");
						local noInstruction = self.isInspection;
						Professions.SetupReagentQualityPickerTooltip(slot, self.transaction, noInstruction);
						GameTooltip:Show();
					end);
				else
					slot.Button:SetScript("OnClick", function(button, buttonName, down)
						if slot:IsLoading() then
							return;
						end

						if IsShiftKeyDown() then
							Professions.HandleFixedReagentLink(recipeID, reagentSlotSchematic);
						end
					end);

					slot.Button:SetScript("OnEnter", function()
						if slot:IsLoading() then
							return;
						end

						GameTooltip:SetOwner(slot.Button, "ANCHOR_RIGHT");
						local reagent = slot.Button:GetReagent();
						if reagent.currencyID then
							GameTooltip:SetCurrencyByID(reagent.currencyID);
						else
							GameTooltip:SetRecipeReagentItem(recipeID, reagentSlotSchematic.dataSlotIndex);
						end
						GameTooltip:Show();
					end);
				end
			elseif not (self.isInspection and reagentType == Enum.CraftingReagentType.Finishing) then
				local locked, lockedReason;

				if not self.isInspection then
					locked, lockedReason = Professions.GetReagentSlotStatus(reagentSlotSchematic, recipeInfo);
				end
				slot.Button:SetLocked(locked);

				slot.Button:SetScript("OnEnter", function()
					if slot:IsLoading() then
						return;
					end

					GameTooltip:SetOwner(slot.Button, "ANCHOR_RIGHT");

					local slotInfo = reagentSlotSchematic.slotInfo;

					if locked then
						local title;
						if reagentType == Enum.CraftingReagentType.Finishing then
							title = FINISHING_REAGENT_TOOLTIP_TITLE:format(slotInfo.slotText);
						else
							title = slotInfo.slotText or OPTIONAL_REAGENT_POSTFIX;
						end

						GameTooltip_SetTitle(GameTooltip, title);
						GameTooltip_AddErrorLine(GameTooltip, lockedReason);
					else
						local suppressInstruction = slot:IsUnallocatable();
						local exchangeOnly = self.transaction:HasModification(reagentSlotSchematic.dataSlotIndex);
						Professions.SetupOptionalReagentTooltip(slot, self.transaction, reagentSlotSchematic, suppressInstruction, exchangeOnly);

						if slot.Button.InputOverlay.AddIcon:IsShown() then
							slot.Button.InputOverlay.AddIconHighlight:SetShown(not suppressInstruction);
						end
					end
					GameTooltip:Show();
				end);

				slot.Button:SetScript("OnMouseDown", function(button, buttonName, down)
					if slot:IsLoading() then
						return;
					end

					if locked then
						return;
					end

					if slot:IsUnallocatable() then
						return;
					end

					if buttonName == "LeftButton" then
						if IsProfessionsItemFlyoutOpen() then
							CloseProfessionsItemFlyout();
							return;
						end

						local behavior = CreateProfessionsMCRFlyout(self.transaction, reagentSlotSchematic, slot);
						local flyout = OpenProfessionsItemFlyout(slot.Button, self, behavior);

						local function OnUndoClicked(o, flyout)
							AllocateModification(slotIndex, reagentSlotSchematic);

							slot:RestoreOriginalReagent();

							self:TriggerEvent(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified);
						end

						local function OnFlyoutItemShiftClicked(o, flyout, elementData)
							local handled, link = Professions.HandleReagentLink(elementData.reagent);
							if not handled then
								Professions.TriggerReagentClickedEvent(link);
							end
						end

						local function OnFlyoutItemSelected(o, flyout, elementData)
							local reagent = elementData.reagent;

							local function AllocateFlyoutItem()
								local transaction = self.transaction;
								local count = ProfessionsUtil.GetReagentQuantityInPossession(reagent, transaction:ShouldUseCharacterInventoryOnly());
								if count == 0 then
									return;
								end

								local quantityRequired = reagentSlotSchematic:GetQuantityRequired(reagent);
								if reagentSlotSchematic.required and (count < quantityRequired) then
									return;
								end

								transaction:OverwriteAllocation(slotIndex, reagent, quantityRequired);

								slot:SetReagent(reagent);

								self:TriggerEvent(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified);
							end

							Professions.ConfirmRecraftReagentReplacement(self.transaction, reagentSlotSchematic, reagent, AllocateFlyoutItem);
						end

						flyout:RegisterCallback(ProfessionsFlyoutMixin.Event.ItemSelected, OnFlyoutItemSelected, slot);
						flyout:RegisterCallback(ProfessionsFlyoutMixin.Event.ShiftClicked, OnFlyoutItemShiftClicked, slot);
						flyout:RegisterCallback(ProfessionsFlyoutMixin.Event.UndoClicked, OnUndoClicked, slot);
					elseif buttonName == "RightButton" then
						if self.transaction:HasAnyAllocations(slotIndex) then
							local function Deallocate()
								self.transaction:ClearAllocations(slotIndex);

								slot:ClearReagent();

								self:TriggerEvent(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified);
							end

							Professions.ConfirmRecraftReagentReplacement(self.transaction, reagentSlotSchematic, nil, Deallocate);
						end
					end
				end);
			end
		end
	end

	if isSalvage then
		if not self.salvageSlot then
			self.salvageSlot = CreateFrame("FRAME", nil, self, "ProfessionsReagentSalvageTemplate");
			table.insert(self.extraSlotFrames, self.salvageSlot);
		end

		self.salvageSlot:SetParent(self.Reagents);
		self.salvageSlot:Init(self.transaction, self.recipeSchematic.quantityMax);
		self.salvageSlot:Show();

		self.salvageSlot.Button:SetScript("OnMouseDown", function(button, buttonName, down)
			if self.salvageSlot:IsLoading() then
				return;
			end

			if buttonName == "LeftButton" then
				if IsProfessionsItemFlyoutOpen() then
					CloseProfessionsItemFlyout();
					return;
				end

				local behavior = CreateProfessionsSalvageFlyout(self.transaction);
				local flyout = OpenProfessionsItemFlyout(self.salvageSlot.Button, self, behavior);

				local function OnFlyoutItemSelected(o, flyout, elementData)
					local item = elementData.item;
					if ItemUtil.GetCraftingReagentCount(item:GetItemID(), self.transaction:ShouldUseCharacterInventoryOnly()) == 0 then
						return;
					end

					item.debugItemID = item:GetItemID();
					self.transaction:SetSalvageAllocation(item);

					self.salvageSlot:SetItem(item);

					self:TriggerEvent(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified);
				end

				flyout:RegisterCallback(ProfessionsFlyoutMixin.Event.ItemSelected, OnFlyoutItemSelected, slot);
			elseif buttonName == "RightButton" then
				self.transaction:ClearSalvageAllocations();

				self.salvageSlot:ClearReagent();

				self:TriggerEvent(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified);
			end
		end);

		self.salvageSlot.Button:SetScript("OnEnter", function()
			if self.salvageSlot:IsLoading() then
				return;
			end

			GameTooltip:SetOwner(self.salvageSlot.Button, "ANCHOR_RIGHT");

			local salvageItem = self.transaction:GetSalvageAllocation();
			if salvageItem then
				local itemID = salvageItem:GetItemID();
				if itemID then
					GameTooltip:SetItemByID(itemID);
					GameTooltip_AddBlankLineToTooltip(GameTooltip);
					GameTooltip_AddInstructionLine(GameTooltip, SALVAGE_REAGENT_TOOLTIP_CLICK_TO_REMOVE);
				end
			else
				GameTooltip_AddInstructionLine(GameTooltip, SALVAGE_REAGENT_TOOLTIP_CLICK_TO_ADD);
			end
			GameTooltip:Show();
		end);
	end

	local isEnchant = (self.recipeSchematic.recipeType == Enum.TradeskillRecipeType.Enchant) and not C_TradeSkillUI.IsRuneforging();
	if isEnchant then
		if not self.enchantSlot then
			self.enchantSlot = CreateFrame("FRAME", nil, self, "ProfessionsReagentEnchantTemplate");
			table.insert(self.extraSlotFrames, self.enchantSlot);
		end

		self.enchantSlot:SetParent(self.OptionalReagents);
		self.enchantSlot:Init(self.transaction);
		self.enchantSlot:Show();

		self.enchantSlot.Button:SetScript("OnMouseDown", function(button, buttonName, down)
			if self.enchantSlot:IsLoading() then
				return;
			end

			if buttonName == "LeftButton" then
				if IsProfessionsItemFlyoutOpen() then
					CloseProfessionsItemFlyout();
					return;
				end

				local behavior = CreateProfessionsEnchantFlyout(self.transaction);
				local flyout = OpenProfessionsItemFlyout(self.enchantSlot.Button, self, behavior);

				local function OnFlyoutItemSelected(o, flyout, elementData)
					local item = elementData.item;
					if ItemUtil.GetCraftingReagentCount(item:GetItemID(), self.transaction:ShouldUseCharacterInventoryOnly()) == 0 then
						return;
					end

					self.transaction:SetEnchantAllocation(item);

					self.enchantSlot:SetItem(item);

					self:TriggerEvent(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified);
				end

				flyout:RegisterCallback(ProfessionsFlyoutMixin.Event.ItemSelected, OnFlyoutItemSelected, slot);
			elseif buttonName == "RightButton" then
				self.transaction:ClearEnchantAllocations();

				self.enchantSlot:ClearReagent();

				self:TriggerEvent(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified);
			end
		end);

		self.enchantSlot.Button:SetScript("OnEnter", function(button)
			if self.enchantSlot:IsLoading() then
				return;
			end

			GameTooltip:SetOwner(button, "ANCHOR_RIGHT");

			local item = self.transaction:GetEnchantAllocation();
			if item then
				GameTooltip:SetItemByGUID(item:GetItemGUID());
				GameTooltip_AddBlankLineToTooltip(GameTooltip);
				GameTooltip_AddInstructionLine(GameTooltip, ENCHANT_TARGET_TOOLTIP_CLICK_TO_REPLACE);
			else
				GameTooltip_AddInstructionLine(GameTooltip, ENCHANT_TARGET_TOOLTIP_CLICK_TO_ADD);
			end
			GameTooltip:Show();
		end);
	end

	local basicSlots = {};
	if isSalvage then
		table.insert(basicSlots, self.salvageSlot);
	end

	do
		local addBasics = self:GetSlotsByReagentType(Enum.CraftingReagentType.Basic);
		if addBasics then
			tAppendAll(basicSlots, addBasics);
		end
	end

	local optionalSlots;
	if isEnchant then
		optionalSlots = {self.enchantSlot};
		self.OptionalReagents:SetText(PROFESSIONS_REAGENT_CONTAINER_ENCHANT_LABEL);
	else
		optionalSlots = self:GetSlotsByReagentType(Enum.CraftingReagentType.Modifying);
		self.OptionalReagents:SetText(PROFESSIONS_OPTIONAL_REAGENT_CONTAINER_LABEL);
	end

	if #basicSlots > 0 then
		self.Reagents:Show();

		self.Reagents:ClearAllPoints();
		if isRecraft then
			local offsetY = minimized and -148 or -168;
			self.Reagents:SetPoint("TOPLEFT", 28, offsetY + PROFESSIONS_SCHEMATIC_REAGENTS_Y_OFFSET);
		else
			local offset = (self.RecipeSourceButton:IsShown() or self.FirstCraftBonus:IsShown()) and -50 or -20;
			self.Reagents:SetPoint("TOPLEFT", self.Description, "BOTTOMLEFT", 0, offset);
		end
	else
		self.Reagents:Hide();
	end

	local professionInfo = Professions.GetProfessionInfo();
	local operationInfo;
	local professionLearned = not self.isInspection and professionInfo.skillLevel > 0;
	if professionLearned then
		operationInfo = self:GetRecipeOperationInfo();
	end

	local finishingSlots = self:GetSlotsByReagentType(Enum.CraftingReagentType.Finishing);

	do
		local spacingX = self.forCraftingOrders and 35 or 5;
		local spacingY = -5;
		local stride = isRecraft and 3 or 4;
		local direction = GridLayoutMixin.Direction.TopLeftToBottomRightVertical;
		Professions.LayoutReagentSlots(basicSlots, self.Reagents, spacingX, spacingY, stride, direction);
	end

	Professions.LayoutAndShowReagentSlotContainer(optionalSlots, self.OptionalReagents);

	local hasConcentration = operationInfo ~= nil and operationInfo.concentrationCurrencyID ~= 0;

	if minimized then
		if self.OptionalReagents:IsShown() then
			self.FinishingReagents:SetPoint("TOPLEFT", self.OptionalReagents, "TOPLEFT", 186, 0);
		else
			self.FinishingReagents:SetPoint("TOPLEFT", self.Reagents, "BOTTOMLEFT", 0, -20);
		end
		Professions.LayoutAndShowReagentSlotContainer(finishingSlots, self.FinishingReagents);

		self.Concentrate:SetShown(hasConcentration and recipeInfo.supportsQualities);

		if self.Concentrate:IsShown() then
			self.Concentrate.ConcentrateToggleButton:SetOperationInfo(operationInfo);
			self.Concentrate.ConcentrateToggleButton:SetRecipeInfo(recipeInfo);
			self.Concentrate.ConcentrateToggleButton:SetTransaction(self.transaction);
		end
	else
		-- Finishing reagents are displayed in the details panel instead.
		self.FinishingReagents:Hide();
		self.Concentrate:Hide();
	end

	self:InitDetails(recipeInfo);
	self:UpdateRecraftSlot(operationInfo);

	local shouldShowAllocateBestQuality = (not minimized) and (not alwaysUsesLowestQuality) and professionLearned and Professions.DoesSchematicIncludeReagentQualities(self.recipeSchematic);
	self.AllocateBestQualityCheckbox:SetShown(shouldShowAllocateBestQuality);
	if shouldShowAllocateBestQuality then
		self.AllocateBestQualityCheckbox:SetChecked(shouldAllocateBest);
	end

	self.transaction:SetAllocationsChangedHandler(self.statsChangedHandler);

	organizer:Layout();

	if self.postInit then
		self.postInit();
	end
end

function ProfessionsRecipeSchematicFormMixin:GetOutputItemMaxWidth()
	local minimized = ProfessionsUtil.IsCraftingMinimized();
	return minimized and 250 or 800;
end

function ProfessionsRecipeSchematicFormMixin:ShouldAllowMultiline()
	return ProfessionsUtil.IsCraftingMinimized();
end

function ProfessionsRecipeSchematicFormMixin:UpdateOutputItem()
	local reagentInfos = self.transaction:CreateCraftingReagentInfoTbl();
	local outputItemInfo = C_TradeSkillUI.GetRecipeOutputItemData(self.transaction:GetRecipeID(), reagentInfos, self.transaction:GetAllocationItemGUID());
	local text;
	if outputItemInfo.hyperlink then
		local item = Item:CreateFromItemLink(outputItemInfo.hyperlink);
		if item:IsItemDataCached() then
			text = WrapTextInColor(item:GetItemName(), item:GetItemQualityColor().color);
		else
			item:ContinueOnItemLoad(function()
				self:UpdateOutputItem();
			end);
		end
	end
	if not text then
		text = WrapTextInColor(self.recipeSchematic.name, NORMAL_FONT_COLOR);
	end

	local currentRecipeInfo = self:GetRecipeInfo();
	local isRecipeInfoRecraft = currentRecipeInfo and currentRecipeInfo.isRecraft;
	local maxWidth = self:GetOutputItemMaxWidth();
	local multiline = self:ShouldAllowMultiline();
	if isRecipeInfoRecraft then
		SetTextToFit(self.RecraftingOutputText, PROFESSIONS_CRAFTING_RECRAFTING, maxWidth, multiline);
	elseif self.isRecraft then
		SetTextToFit(self.RecraftingOutputText, PROFESSIONS_CRAFTING_FORM_RECRAFTING_HEADER:format(text), maxWidth, multiline);
	else
		SetTextToFit(self.OutputText, text, maxWidth, multiline);
	end

	Professions.SetupOutputIcon(self.OutputIcon, self.transaction, outputItemInfo);
end

function ProfessionsRecipeSchematicFormMixin:InitDetails(recipeInfo)
	local minimized = ProfessionsUtil.IsCraftingMinimized();
	local finishingSlots = self:GetSlotsByReagentType(Enum.CraftingReagentType.Finishing);
	local professionInfo = Professions.GetProfessionInfo();
	local operationInfo;
	local professionLearned = not self.isInspection and professionInfo.skillLevel > 0;
	if professionLearned then
		operationInfo = self:GetRecipeOperationInfo();
	end

	local hasFinishingSlots = finishingSlots ~= nil;
	local hasConcentration = operationInfo ~= nil and operationInfo.concentrationCurrencyID ~= 0;

	if professionLearned and Professions.InLocalCraftingMode() and recipeInfo.supportsCraftingStats and ((operationInfo ~= nil and #operationInfo.bonusStats > 0) or recipeInfo.supportsQualities or recipeInfo.isGatheringRecipe or hasFinishingSlots) then
		if not minimized then
			Professions.LayoutFinishingSlots(finishingSlots, self.Details.CraftingChoicesContainer.FinishingReagentSlotContainer);
		end

		if not (minimized and not recipeInfo.supportsQualities) then
			self.Details:ClearAllPoints();
			if minimized then
				self.Details:SetPoint("BOTTOM", self, "BOTTOM", 0, 4);
			elseif recipeInfo.isGatheringRecipe then
				self.Details:SetPoint("TOPLEFT", self.Description, "BOTTOMLEFT", 0, -30);
			else
				self.Details:SetPoint("TOPRIGHT", self, "TOPRIGHT", -20, -125);
			end

			self.Details:SetData(self.transaction, recipeInfo, hasFinishingSlots, hasConcentration);
			self.Details:Show();
			self:UpdateDetailsStats(operationInfo);
		end
	else
		self.Details:Hide();
	end
end

function ProfessionsRecipeSchematicFormMixin:OnAllocationsChanged()
	local operationInfo = self:GetRecipeOperationInfo();

	-- Change in Allocations can affect whether Details appears or not at all due to bonus stats changing based on allocations
	self:InitDetails(self.currentRecipeInfo);

	-- Adding optional reagents can change output item quality.
	self:UpdateOutputItem();

	self:UpdateRecraftSlot(operationInfo);
end

function ProfessionsRecipeSchematicFormMixin:UpdateRecraftSlot(operationInfo)
	if self.recraftSlot and self.recraftSlot:IsShown() then
		if not operationInfo then
			operationInfo = self:GetRecipeOperationInfo();
		end

		if operationInfo then
			local qualityInfo = C_TradeSkillUI.GetRecipeItemQualityInfo(operationInfo.recipeID, operationInfo.craftingQuality);
			SetItemCraftingQualityOverlayOverride(self.recraftSlot.OutputSlot, qualityInfo);
		end
	end
end

function ProfessionsRecipeSchematicFormMixin:UpdateDetailsStats(operationInfo)
	if self.Details:IsShown() and self.Details:HasData() then
		if not operationInfo then
			operationInfo = self:GetRecipeOperationInfo();
		end

		if operationInfo then
			self.Details:SetStats(operationInfo, self.currentRecipeInfo.supportsQualities, self.currentRecipeInfo.isGatheringRecipe);
			self:UpdateRecipeDescription();
		end
	end
end

function ProfessionsRecipeSchematicFormMixin:ClearRecipeDescription()
	self.Description:SetText("");
	self.Description:SetHeight(1);
end

function ProfessionsRecipeSchematicFormMixin:UpdateRecipeDescription()
	if not ProfessionsUtil.IsCraftingMinimized() and not self.transaction:IsRecraft() and not self.isRecraftOverride then
		local spell = Spell:CreateFromSpellID(self.currentRecipeInfo.recipeID);
		local reagentInfos = self.transaction:CreateCraftingReagentInfoTbl();
		local description = C_TradeSkillUI.GetRecipeDescription(spell:GetSpellID(), reagentInfos, self.transaction:GetAllocationItemGUID());

		-- If an embedded icon is present, substitute a small vertical offset so the icon is centered with the adjacent text.
		local textureID, height = string.match(description, "|T(%d+):(%d+)|t");
		if textureID then
			local size = height or 24;
			local xOffset, yOffset = 0, 3;
			description = string.gsub(description, "|T.*|t", CreateSimpleTextureMarkup(textureID, size, size, xOffset, yOffset));
		end

		if description and description ~= "" then
			self.Description:SetText(description);

			self.Description:SetWidth(self:GetDescriptionWidth());
			self.Description:SetHeight(600);
			self.Description:SetHeight(self.Description:GetStringHeight() + 1);
			self.Description:Show();
			return;
		end
	end

	self:ClearRecipeDescription();
end

function ProfessionsRecipeSchematicFormMixin:GetDescriptionWidth()
	local width = 460;
	-- Prevent Description overlap with Details panel if shown.
	if self.Details:IsShown() then
		width = 340;
	end
	return width;
end

function ProfessionsRecipeSchematicFormMixin:GetRequiredToolsTextLayout(minimized)
	local maxWidth = minimized and 250 or 800;
	local multiline = minimized;
	return maxWidth, multiline;
end

function ProfessionsRecipeSchematicFormMixin:OnReagentSlotCreated(_slot)
	-- derived
end

function ProfessionsRecipeSchematicFormMixin:SetSelectedRecipeLevel(recipeID, recipeLevel)
	self.selectedRecipeLevels[recipeID] = recipeLevel;
end

function ProfessionsRecipeSchematicFormMixin:GetSelectedRecipeLevel(recipeID)
	return self.selectedRecipeLevels[recipeID];
end

function ProfessionsRecipeSchematicFormMixin:GetTransaction()
	return self.transaction;
end

function ProfessionsRecipeSchematicFormMixin:GetRecipeInfo()
	return self.currentRecipeInfo;
end

function ProfessionsRecipeSchematicFormMixin:SetOutputSubText(text)
	self.OutputSubText:SetText(text);
	self.OutputSubText:Show();
end

function ProfessionsRecipeSchematicFormMixin:UpdateAllSlots()
	for slot in self.reagentSlotPool:EnumerateActive() do
		slot:Update();
	end
end

function ProfessionsRecipeSchematicFormMixin:GetSlots()
	local slots = {};
	for slot in self.reagentSlotPool:EnumerateActive() do
		table.insert(slots, slot);
	end
	return slots;
end

function ProfessionsRecipeSchematicFormMixin:GetSlotsByReagentType(reagentType)
	return self.reagentSlots[reagentType];
end

function ProfessionsRecipeSchematicFormMixin:GetCurrentRecipeLevel()
	return self.currentRecipeInfo and self:GetSelectedRecipeLevel(self.currentRecipeInfo.recipeID);
end

function ProfessionsRecipeSchematicFormMixin:OnHyperlinkEnter(link, text, fontString, left, bottom, width, height)
	local requirementType = StringToRequirementType[link];
	if requirementType == Enum.RecipeRequirementType.Totem or requirementType == Enum.RecipeRequirementType.SpellFocus then
		GameTooltip:SetOwner(self, "ANCHOR_PRESERVE");
		GameTooltip:ClearAllPoints();
		GameTooltip:SetPoint("BOTTOMLEFT", fontString, "TOPLEFT", left + width, bottom);
		local sourceText = (requirementType == Enum.RecipeRequirementType.Totem) and PROFESSIONS_REQUIREMENT_TOOL or PROFESSIONS_REQUIREMENT_TABLE;
		GameTooltip_AddNormalLine(GameTooltip, sourceText);
		GameTooltip:Show();
	end
end

function ProfessionsRecipeSchematicFormMixin:OnHyperlinkLeave()
	GameTooltip_Hide();
end

function ProfessionsRecipeSchematicFormMixin:HandleTalentChangeUpdate()
	if not self.currentRecipeInfo then
		return;
	end

	self:ClearTransaction();
	self:Init(self.currentRecipeInfo);

	EventRegistry:TriggerEvent("ProfessionsRecipeListMixin.Event.RefreshCraftableCount");
end

ProfessionsFavoriteButtonMixin = {};

function ProfessionsFavoriteButtonMixin:SetIsFavorite(isFavorite)
	local atlas = isFavorite and "auctionhouse-icon-favorite" or "auctionhouse-icon-favorite-off";
	self.NormalTexture:SetAtlas(atlas);

	self.HighlightTexture:SetAtlas(atlas);
	self.HighlightTexture:SetAlpha(isFavorite and 0.2 or 0.4);
end
