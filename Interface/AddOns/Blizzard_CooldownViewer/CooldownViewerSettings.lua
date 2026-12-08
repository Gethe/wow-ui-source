local REORDER_MARKER_BEFORE_TARGET = false;
local REORDER_MARKER_AFTER_TARGET = true;

local GROUP_BUFFS_TAB_MIN_ITEMS = 2;

COOLDOWN_BAR_DEFAULT_COLOR = CreateColor(1, 0.5, 0.25);

StaticPopupDialogs["REVERT_COOLDOWN_LAYOUT_CHANGES"] = {
	text = COOLDOWN_VIEWER_SETTINGS_DIALOG_TEXT_REVERT_CHANGES,
	button1 = YES,
	button2 = NO,
	OnAccept = function(dialog, data)
		data:ResetToRestorePoint();
	end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1
};

StaticPopupDialogs["RESET_COOLDOWN_LAYOUT_TO_DEFAULT"] = {
	text = COOLDOWN_VIEWER_SETTINGS_DIALOG_TEXT_RESET_LAYOUT_TO_DEFAULT,
	button1 = YES,
	button2 = NO,
	OnAccept = function(dialog, data)
		data:ResetCurrentToDefaults();
	end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1
};

CVarCallbackRegistry:SetCVarCachable("cooldownViewerShowUnlearned");
local function IsShowingUnlearned()
	return CVarCallbackRegistry:GetCVarValueBool("cooldownViewerShowUnlearned");
end

local function SetShowUnlearned(show)
	if show ~= IsShowingUnlearned() then
		SetCVar("cooldownViewerShowUnlearned", show);
		CooldownViewerSettings:RefreshVisibleCategories();
	end
end

local function ToggleSetShowUnlearned()
	SetShowUnlearned(not IsShowingUnlearned());
end

local function MatchesCooldownCategory(cooldownInfo, displayCategory)
	local isInvisible = CDM_HIDE_INVISIBLE_ITEMS and cooldownInfo.isInvisible;
	return not isInvisible and displayCategory:MatchesCategory(cooldownInfo.category) and (cooldownInfo.isKnown or IsShowingUnlearned());
end

local CooldownViewerCategoryMixin = {};
function CooldownViewerCategoryMixin:Init(category, title, filter)
	self.category = category; -- It's possible to use multiple categories, the first one is the "main" category
	self.title = title;
	self.filter = filter;
end

function CooldownViewerCategoryMixin:GetCategory()
	if type(self.category) == "table" then
		return self.category[1];
	end

	return self.category;
end

function CooldownViewerCategoryMixin:MatchesCategory(category)
	if type(self.category) == "table" then
		for index, cat in ipairs(self.category) do
			if cat == category then
				return true;
			end
		end
	else
		return self.category == category;
	end
end

function CooldownViewerCategoryMixin:GetTitle()
	return self.title;
end

function CooldownViewerCategoryMixin:ShouldDisplayInfo(info)
	return self.filter(info, self);
end

function CooldownViewerCategoryMixin:SetCollapsed(collapsed)
	self.isCollapsed = collapsed;
end

function CooldownViewerCategoryMixin:IsCollapsed()
	return self.isCollapsed;
end

function CooldownViewerCategoryMixin:WillDisableCooldownsAssignedToThisCategory()
	return CooldownViewerUtil.IsDisabledCategory(self:GetCategory());
end

function CooldownViewerCategoryMixin:GetCategoryAssignmentText()
	if self:WillDisableCooldownsAssignedToThisCategory() then
		return COOLDOWN_VIEWER_SETTINGS_ASSIGN_TO_EMPTY_CATEGORY;
	else
		return COOLDOWN_VIEWER_SETTINGS_ASSIGN_TO_CATEGORY:format(self:GetTitle());
	end
end

function CooldownViewerCategoryMixin:GetItemDisplayType()
	if self:GetCategory() == Enum.CooldownViewerCategory.TrackedBar then
		return "bar";
	end

	return "icon";
end

local cooldownCategories = nil;
do
	local function MakeCategory(...)
		return CreateAndInitFromMixin(CooldownViewerCategoryMixin, ...);
	end

	cooldownCategories = {
		MakeCategory(Enum.CooldownViewerCategory.Essential, COOLDOWN_VIEWER_SETTINGS_CATEGORY_ESSENTIAL, MatchesCooldownCategory),
		MakeCategory(Enum.CooldownViewerCategory.Utility, COOLDOWN_VIEWER_SETTINGS_CATEGORY_UTILITY, MatchesCooldownCategory),
		MakeCategory(Enum.CooldownViewerCategory.TrackedBuff, COOLDOWN_VIEWER_SETTINGS_CATEGORY_TRACKED_BUFF, MatchesCooldownCategory),
		MakeCategory(Enum.CooldownViewerCategory.TrackedBar, COOLDOWN_VIEWER_SETTINGS_CATEGORY_TRACKED_BARS, MatchesCooldownCategory),
		MakeCategory({ Enum.CooldownViewerCategory.EquipSlotEssential, Enum.CooldownViewerCategory.SpecAgnosticEssential }, COOLDOWN_VIEWER_SETTINGS_CATEGORY_EQUIP_ACTIVE, MatchesCooldownCategory),
		MakeCategory({ Enum.CooldownViewerCategory.EquipSlotTracked, Enum.CooldownViewerCategory.SpecAgnosticTracked }, COOLDOWN_VIEWER_SETTINGS_CATEGORY_EQUIP_PASSIVE, MatchesCooldownCategory),
		MakeCategory(Enum.CooldownViewerCategory.HiddenActive, COOLDOWN_VIEWER_SETTINGS_CATEGORY_NOT_IN_BAR, MatchesCooldownCategory),
		MakeCategory(Enum.CooldownViewerCategory.HiddenPassive, COOLDOWN_VIEWER_SETTINGS_CATEGORY_NOT_IN_BAR, MatchesCooldownCategory),
	};
end

function CreateCategoryObjectLookup()
	local lookup = {};
	for index, object in ipairs(cooldownCategories) do
		lookup[object:GetCategory()] = object;
	end

	return lookup;
end

CooldownViewerBaseReorderTargetMixin = {};

function CooldownViewerBaseReorderTargetMixin:OnEnter()
	EventRegistry:TriggerEvent("CooldownViewerSettings.OnEnterItem", self);
end

function CooldownViewerBaseReorderTargetMixin:GetBestCooldownItemTarget(_mouseX, _mouseY)
	-- This can be overridden in derived mixins
	return self;
end

CooldownViewerSettingsItemMixin = CreateFromMixins(CooldownViewerItemDataMixin, CooldownViewerBaseReorderTargetMixin, CooldownViewerVisualAlertTargetMixin);

function CooldownViewerSettingsItemMixin:RefreshData()
	if not self:IsEmptyCategory() then
		self:RefreshSpellTexture();
		self:RefreshIconState();
	else
		if InputUtil.IsGamepadUIEnabled() then
			SmartNavigation_ClearIgnoreStatus(self);
		end

		self.Icon:SetAtlas("cdm-empty");
		self.Icon:SetDesaturated(false);
		self:RefreshAlertTypeOverlay();
	end
end

function CooldownViewerSettingsItemMixin:RefreshSpellTexture()
	local texture = self:GetSpellTexture();
	self.Icon:SetTexture(texture);

	-- Issues with unmapped spell categories (potions/healthstones) show with no icons so don't allow focus.
	if InputUtil.IsGamepadUIEnabled() then
		if texture then
			SmartNavigation_ClearIgnoreStatus(self);
		else
			SmartNavigation_MarkFrameIgnored(self);
		end
	end
end

function CooldownViewerSettingsItemMixin:RefreshIconState()
	local info = self:GetCooldownInfo();
	if info then
		self.Icon:SetDesaturated(not info.isKnown or self:IsReorderLocked());
		self:RefreshAlertTypeOverlay();
	end
end

function CooldownViewerSettingsItemMixin:SetOrderIndex(orderIndex)
	self.orderIndex = orderIndex;
end

function CooldownViewerSettingsItemMixin:GetOrderIndex()
	return self.orderIndex;
end

function CooldownViewerSettingsItemMixin:SetTooltipAnchor(tooltip)
	tooltip:SetOwner(self, "ANCHOR_RIGHT");
end

function CooldownViewerSettingsItemMixin:OnDragStart()
	if not self:IsEmptyCategory() then
		self:BeginOrderChange();
	end
end

function CooldownViewerSettingsItemMixin:OnMouseUp(button, upInside)
	if self:IsEmptyCategory() then
		return;
	end

	if upInside then
		if button == "LeftButton" then
			local eatNextGlobalMouseUp = button;
			self:BeginOrderChange(eatNextGlobalMouseUp);
		elseif button == "RightButton" then
			self:DisplayContextMenu();
		end
	end
end

function CooldownViewerSettingsItemMixin:OnEnter()
	if not CooldownViewerSettings.isGamepadReorder then
		CooldownViewerItemDataMixin.OnEnter(self);
	end
	CooldownViewerBaseReorderTargetMixin.OnEnter(self);
end

function CooldownViewerSettingsItemMixin:OnSmartNavClick()
	local settings = CooldownViewerSettings;
	if settings:IsReordering() then
		settings:EndOrderChange();
	elseif not self:IsEmptyCategory() then
		local eatNextGlobalMouseUp = nil;
		local isGamepad = true;
		self:BeginOrderChange(eatNextGlobalMouseUp, isGamepad);
	end
end

function CooldownViewerSettingsItemMixin:RefreshTooltip(...)
	if not self:IsEmptyCategory() then
		CooldownViewerItemDataMixin.RefreshTooltip(self, ...);
	else
		local tooltip = GetAppropriateTooltip();
		GameTooltip_SetTitle(tooltip, COOLDOWN_VIEWER_SETTINGS_EMPTY_SLOT_TOOLTIP);
	end
end

function CooldownViewerSettingsItemMixin:SetReorderLocked(locked)
	self.reorderLocked = locked;
	self:RefreshData();
end

function CooldownViewerSettingsItemMixin:IsReorderLocked()
	return self.reorderLocked;
end

function CooldownViewerSettingsItemMixin:UpdateReorderMarkerPosition(marker, cursorX, _cursorY)
	marker:SetVertical();

	local centerX = self:GetCenter();
	if cursorX < centerX then
		marker:SetPoint("CENTER", self, "LEFT", -4, 0);
		return REORDER_MARKER_BEFORE_TARGET;
	else
		marker:SetPoint("CENTER", self, "RIGHT", 4, 0);
		return REORDER_MARKER_AFTER_TARGET;
	end
end

function CooldownViewerSettingsItemMixin:BeginOrderChange(eatNextGlobalMouseUp, isGamepad)
	EventRegistry:TriggerEvent("CooldownViewerSettings.BeginOrderChange", self, eatNextGlobalMouseUp, isGamepad);
end

function CooldownViewerSettingsItemMixin:PlayAlertSample(alert)
	local soundSubType = "Gameplay SFX";
	CooldownViewerAlert_PlayAlert(self, self:GetNameText(), alert, soundSubType);
end

do
	local function GetCooldownItemAlertButtonData(layoutManager, cooldownItem)
		local numAlerts = layoutManager:GetNumAlerts(cooldownItem:GetCooldownID(), Enum.CDMLayoutMode.AccessOnly);
		local maxAlerts = layoutManager:GetMaxNumAlertsPerItem();
		local status = layoutManager:GetAddAlertStatus(cooldownItem:GetCooldownID());

		-- The layout manager doesn't really care about spellcasting info, so it doesn't
		-- check which alert types can be added, that has to be checked by the UI that's about to add them
		if status == Enum.CooldownLayoutStatus.Success then
			if not cooldownItem:CanTriggerAnyAlertType() then
				status = Enum.CooldownLayoutStatus.NoValidAlerts;
			end
		end

		return numAlerts, maxAlerts, status;
	end

	local function GetNewAlertButtonText(numAlerts, maxAlerts, enabled)
		if enabled and numAlerts == 0 then
			return COOLDOWN_VIEWER_SETTINGS_ADD_NEW_ALERT;
		else
			return COOLDOWN_VIEWER_SETTINGS_ADD_ALERT:format(numAlerts, maxAlerts);
		end
	end

	local function AddNewAndClearAlertButtons(layoutManager, cooldownItem, rootDescription)
		local numAlerts, maxAlerts, addAlertStatus = GetCooldownItemAlertButtonData(layoutManager, cooldownItem);
		local addAlertEnabled = addAlertStatus == Enum.CooldownLayoutStatus.Success;
		local text = GetNewAlertButtonText(numAlerts, maxAlerts, addAlertEnabled);

		local disabledTooltipCallback;
		if not addAlertEnabled then
			disabledTooltipCallback = function(tooltip, elementDescription)
				GameTooltip_SetTitle(tooltip, MenuUtil.GetElementText(elementDescription));
				GameTooltip_AddErrorLine(tooltip, CooldownViewerSettings:GetActionStatusText(Enum.CooldownLayoutAction.AddAlert, addAlertStatus));
			end;
		end

		CooldownViewerContextMenu_AddNewAlertButton(rootDescription, text, addAlertEnabled, function()
			CooldownViewerSettingsEditAlert:DisplayForCooldown(cooldownItem);
		end, disabledTooltipCallback);

		if numAlerts > 1 then
			local removeAllAlerts = rootDescription:CreateButton(COOLDOWN_VIEWER_SETTINGS_CLEAR_ALL_ALERTS, function()
				cooldownItem:RemoveAllAlerts();
			end);

			removeAllAlerts:AddInitializer(function(button, description, menu)
				local texture = button:AttachTexture();
				texture:SetSize(16, 16);
				texture:SetPoint("LEFT");
				texture:SetTexture([[Interface\Buttons\UI-GroupLoot-Pass-Up]]);
				button.fontString:ClearAllPoints();
				button.fontString:SetPoint("LEFT", texture, "RIGHT", 3, 0);
			end);
		end
	end

	local function AddExistingAlertButtons(layoutManager, cooldownItem, rootDescription)
		local alerts = layoutManager:GetAlerts(cooldownItem:GetCooldownID(), Enum.CDMLayoutMode.AccessOnly);
		if not alerts then
			return 0;
		end

		for _, alert in ipairs(alerts) do
			local payloadText = CooldownViewerAlert_GetPayloadText(alert);
			local eventText = CooldownViewerAlert_GetEventText(alert);
			local alertType = CooldownViewerAlert_GetType(alert);

			CooldownViewerContextMenu_AddAlertEntryButton(rootDescription, alertType, payloadText, eventText,
				function()
					CooldownViewerSettingsEditAlert:DisplayForAlert(cooldownItem, alert);
				end,
				function()
					cooldownItem:RemoveAlert(alert);
				end,
				function()
					cooldownItem:PlayAlertSample(alert);
				end
			);
		end

		return #alerts;
	end

	function CooldownViewerSettingsItemMixin:DisplayContextMenu()
		MenuUtil.CreateContextMenu(self, function(owner, rootDescription)
			rootDescription:SetTag("MENU_COOLDOWN_SETTINGS_ITEM");

			local layoutManager = CooldownViewerSettings:GetLayoutManager();

			if AddExistingAlertButtons(layoutManager, self, rootDescription) > 0 then
				rootDescription:CreateDivider();
			end

			AddNewAndClearAlertButtons(layoutManager, self, rootDescription);

			rootDescription:CreateDivider();

			-- Display category reassignment
			local menuCategories = CooldownViewerSettings:GetValidAssignmentCategories(self);
			for index, category in ipairs(menuCategories) do
				local changeCategoryButton = rootDescription:CreateButton(category:GetCategoryAssignmentText(), function()
					self:AssignToCategory(category);
				end);

				local changeCategoryStatus = layoutManager:GetCooldownCategoryChangeStatus(self:GetCooldownID(), category:GetCategory());
				local enableChangeCategoryButton = changeCategoryStatus == Enum.CooldownLayoutStatus.Success;
				changeCategoryButton:SetEnabled(enableChangeCategoryButton);

				if not enableChangeCategoryButton  then
					changeCategoryButton:SetTooltip(function(tooltip, elementDescription)
						GameTooltip_SetTitle(tooltip, MenuUtil.GetElementText(elementDescription));
						GameTooltip_AddErrorLine(tooltip, CooldownViewerSettings:GetActionStatusText(Enum.CooldownLayoutAction.ChangeCategory, changeCategoryStatus));
					end);
				end
			end
		end);
	end
end

function CooldownViewerSettingsItemMixin:GetAllAlertTypes()
	local alerts = CooldownViewerSettings:GetLayoutManager():GetAlerts(self:GetCooldownID(), Enum.CDMLayoutMode.AccessOnly);
	if alerts and #alerts > 0 then
		local alertTypes = {};
		for _, alert in ipairs(alerts) do
			alertTypes[CooldownViewerAlert_GetType(alert)] = true;
		end

		return tInvertToArray(alertTypes);
	end

	return nil;
end

function CooldownViewerSettingsItemMixin:RemoveAlert(alert)
	CooldownViewerSettings:GetLayoutManager():RemoveAlert(self:GetCooldownID(), alert);
	self:RefreshAlertTypeOverlay();
end

function CooldownViewerSettingsItemMixin:RemoveAllAlerts()
	CooldownViewerSettings:GetLayoutManager():RemoveAllAlerts(self:GetCooldownID());
	self:RefreshAlertTypeOverlay();
end

function CooldownViewerSettingsItemMixin:AssignToCategory(category)
	local cooldownID = self:GetCooldownID();
	local status = CooldownViewerSettings:GetDataProvider():SetCooldownToCategory(cooldownID, category:GetCategory());
	CooldownViewerSettings:CheckDisplayActionStatus(Enum.CooldownLayoutAction.ChangeCategory, status);
	CooldownViewerSettings:RefreshLayout();

	-- Sets suspendedButton to our moved cooldown, needed so focus returns to it after exiting the context menu since repooling will give you stale location.
	if InputUtil.IsGamepadUIEnabled() then
		local movedItem = CooldownViewerSettings:FindItemForCooldownID(cooldownID);
		if not movedItem or not movedItem:IsVisible() then
			movedItem = CooldownViewerSettings:GetFirstGamepadItem();
		end

		CooldownViewerSettings.suspendedButton = movedItem;
	end
end

function CooldownViewerSettingsItemMixin:CheckCreateFilterOverlay(filterOverlayKey, anchorToRegion)
	local overlay = self[filterOverlayKey];
	if not overlay then
		overlay = self:CreateTexture(nil, "OVERLAY", nil, 7);
		overlay:SetColorTexture(0, 0, 0, 0.8);
		overlay:SetAllPoints(anchorToRegion);
		self[filterOverlayKey] = overlay;
	end

	return overlay;
end

function CooldownViewerSettingsItemMixin:ApplyFilter(passesFilter)
	if passesFilter or self:IsEmptyCategory() then
		if self.FilterOverlay then
			self.FilterOverlay:Hide();
		end
	else
		self:CheckCreateFilterOverlay("FilterOverlay", self.Icon);
		self.FilterOverlay:Show();
	end
end

function CooldownViewerSettingsItemMixin:SetAsCooldown(cooldownID, orderIndex)
	self.emptyCategory = nil;

	local forceSet = true;
	self:SetCooldownID(cooldownID, forceSet);
	self:SetOrderIndex(orderIndex);
end

function CooldownViewerSettingsItemMixin:SetAsEmptyCategory(category)
	self.emptyCategory = category;
	self:ClearCooldownID();
	self:SetOrderIndex(1);

	self:RefreshData();
end

function CooldownViewerSettingsItemMixin:IsEmptyCategory()
	return self:GetEmptyCategory() ~= nil;
end

function CooldownViewerSettingsItemMixin:GetEmptyCategory()
	return self.emptyCategory;
end

function CooldownViewerSettingsItemMixin:GetCategory()
	local emptyCategory = self:GetEmptyCategory();
	if emptyCategory then
		return emptyCategory:GetCategory();
	end

	local cooldownInfo = self:GetCooldownInfo();
	if cooldownInfo then
		return cooldownInfo.category;
	end

	return nil;
end

function CooldownViewerSettingsItemMixin:GetDefaultCategory()
	local emptyCategory = self:GetEmptyCategory();
	if emptyCategory then
		return emptyCategory:GetCategory();
	end

	local category = self:GetDefaultCooldownCategory();
	return category;
end

function CooldownViewerSettingsItemMixin:GetTextureFileID()
	return self.Icon:GetTextureFileID();
end

local isItemCategory = {
	[Enum.CooldownViewerCategory.Essential] = false,
	[Enum.CooldownViewerCategory.Utility] = false,
	[Enum.CooldownViewerCategory.TrackedBuff] = false,
	[Enum.CooldownViewerCategory.TrackedBar] = false,
	[Enum.CooldownViewerCategory.EquipSlotEssential] = true,
	[Enum.CooldownViewerCategory.SpecAgnosticEssential] = true,
	[Enum.CooldownViewerCategory.EquipSlotTracked] = true,
	[Enum.CooldownViewerCategory.SpecAgnosticTracked] = true,
	[Enum.CooldownViewerCategory.HiddenActive] = false,
	[Enum.CooldownViewerCategory.HiddenPassive] = false,
};

local legalOriginalSourceCategoryToTargetCategory = {
	[Enum.CooldownViewerCategory.Essential] = {
		[Enum.CooldownViewerCategory.Utility] = true,
		[Enum.CooldownViewerCategory.HiddenActive] = true,
	},

	[Enum.CooldownViewerCategory.Utility] = {
		[Enum.CooldownViewerCategory.Essential] = true,
		[Enum.CooldownViewerCategory.HiddenActive] = true,
	},

	[Enum.CooldownViewerCategory.EquipSlotEssential] = {
		[Enum.CooldownViewerCategory.Essential] = true,
		[Enum.CooldownViewerCategory.Utility] = true,
		[Enum.CooldownViewerCategory.SpecAgnosticEssential] = true,
	},

	[Enum.CooldownViewerCategory.SpecAgnosticEssential] = {
		[Enum.CooldownViewerCategory.Essential] = true,
		[Enum.CooldownViewerCategory.Utility] = true,
		[Enum.CooldownViewerCategory.EquipSlotEssential] = true,
	},

	[Enum.CooldownViewerCategory.HiddenActive] = {
		[Enum.CooldownViewerCategory.Essential] = true,
		[Enum.CooldownViewerCategory.Utility] = true,
	},

	[Enum.CooldownViewerCategory.TrackedBuff] = {
		[Enum.CooldownViewerCategory.TrackedBar] = true,
		[Enum.CooldownViewerCategory.HiddenPassive] = true,
	},

	[Enum.CooldownViewerCategory.TrackedBar] = {
		[Enum.CooldownViewerCategory.TrackedBuff] = true,
		[Enum.CooldownViewerCategory.HiddenPassive] = true,
	},

	[Enum.CooldownViewerCategory.EquipSlotTracked] = {
		[Enum.CooldownViewerCategory.TrackedBuff] = true,
		[Enum.CooldownViewerCategory.TrackedBar] = true,
		[Enum.CooldownViewerCategory.SpecAgnosticTracked] = true,
	},

	[Enum.CooldownViewerCategory.SpecAgnosticTracked] = {
		[Enum.CooldownViewerCategory.TrackedBuff] = true,
		[Enum.CooldownViewerCategory.TrackedBar] = true,
		[Enum.CooldownViewerCategory.EquipSlotTracked] = true,
	},

	[Enum.CooldownViewerCategory.HiddenPassive] = {
		[Enum.CooldownViewerCategory.TrackedBuff] = true,
		[Enum.CooldownViewerCategory.TrackedBar] = true,
	}
};

function CooldownViewerSettingsItemMixin:CanCategoryBeTargetForSourceCategory(targetCategory, sourceCategory)
	if targetCategory and sourceCategory then
		-- Identical categories can always be reordered
		if targetCategory == sourceCategory then
			return true;
		end

		local legalTargets = legalOriginalSourceCategoryToTargetCategory[sourceCategory];
		return legalTargets and legalTargets[targetCategory];
	end

	return false;
end

function CooldownViewerSettingsItemMixin:CanBeTargetFor(sourceItem)
	local targetCategory = self:GetCategory();
	local sourceCategory = sourceItem:GetDefaultCategory();
	return self:CanCategoryBeTargetForSourceCategory(targetCategory, sourceCategory);
end

function CooldownViewerSettingsItemMixin:UsesDynamicAppearance()
	-- Only show texture/tooltip info from the cooldownInfo data, don't use runtime/combat data.
	return false;
end

CooldownViewerSettingsBarItemMixin = CreateFromMixins(CooldownViewerSettingsItemMixin);

function CooldownViewerSettingsBarItemMixin:RefreshData()
	CooldownViewerSettingsItemMixin.RefreshData(self);

	if not self:IsEmptyCategory() then
		self.Bar.Name:SetText(self:GetNameText());
		self.Bar.FillTexture:SetAlpha(1);
	else
		self.Bar.Name:SetText("");
		self.Bar.FillTexture:SetAlpha(0);
	end
end

function CooldownViewerSettingsBarItemMixin:RefreshIconState()
	CooldownViewerSettingsItemMixin.RefreshIconState(self);

	local isDisabled = not self:IsKnown() or self:IsReorderLocked();
	self.Bar.FillTexture:SetVertexColor((isDisabled and DISABLED_FONT_COLOR or COOLDOWN_BAR_DEFAULT_COLOR):GetRGB());
end

function CooldownViewerSettingsBarItemMixin:ApplyFilter(passesFilter)
	CooldownViewerSettingsItemMixin.ApplyFilter(self, passesFilter);

	if passesFilter or self:IsEmptyCategory() then
		if self.BarFilterOverlay then
			self.BarFilterOverlay:Hide();
		end
	else
		self:CheckCreateFilterOverlay("BarFilterOverlay", self.Bar);
		self.BarFilterOverlay:Show();
	end
end

function CooldownViewerSettingsBarItemMixin:UpdateReorderMarkerPosition(marker, _cursorX, cursorY)
	marker:SetHorizontal();

	local _, centerY = self:GetCenter();
	if cursorY < centerY then
		marker:SetPoint("CENTER", self, "BOTTOM", 0, -5);
		return REORDER_MARKER_AFTER_TARGET;
	else
		marker:SetPoint("CENTER", self, "TOP", 0, 5);
		return REORDER_MARKER_BEFORE_TARGET;
	end
end

function CooldownViewerSettingsBarItemMixin:GetAlertTargetFrame()
	return self.AlertTarget;
end

CooldownViewerContainerReorderTargetMixin = CreateFromMixins(CooldownViewerBaseReorderTargetMixin);

function CooldownViewerContainerReorderTargetMixin:GetBestCooldownItemTarget(cursorX, cursorY)
	return self:GetNearestItemToCursorWeighted(cursorX, cursorY);
end

CooldownViewerSettingsCategoryMixin = CreateFromMixins(CooldownViewerContainerReorderTargetMixin);

function CooldownViewerSettingsCategoryMixin:OnLoad()
	local itemResetCallback = function(pool, itemFrame)
		Pool_HideAndClearAnchors(pool, itemFrame);
		itemFrame:ClearCooldownID();
	end

	self.itemPool = CreateFramePool("Frame", self.Container, self:GetItemTemplate(), itemResetCallback);

	self.Header:SetClickHandler(function(_header, button)
		if button == "LeftButton" then
			self:ToggleCollapsed();
		end
	end);

	-- While reordering, a header is a drop target rather than a collapse toggle.
	self.Header.OnSmartNavClick = function()
		local settings = CooldownViewerSettings;
		if settings:IsReordering() then
			local sourceItem = settings:GetReorderSourceItem();
			local cooldownID = sourceItem:GetCooldownID();
			local category = self:GetCategoryObject();
			local isValid = tContains(settings:GetValidAssignmentCategories(sourceItem), category);
			if not isValid and category:GetCategory() ~= sourceItem:GetCategory() then
				PlaySound(SOUNDKIT.COOLDOWN_LAYOUT_MANAGER_PLACEMENT_ERROR);
			end

			settings:CancelOrderChange();

			if isValid then
				sourceItem:AssignToCategory(category);

				-- Nothing is suspended during a drag, so refocus the moved item directly.
				settings:ResetGamepadCursorLocation(settings:FindItemForCooldownID(cooldownID));
			end
		else
			self:ToggleCollapsed();
		end
	end;

	self.Header:SetTitleColor(false, NORMAL_FONT_COLOR);
	self.Header:SetTitleColor(true, NORMAL_FONT_COLOR);
	self:SetupGridLayoutParams();
end

function CooldownViewerSettingsCategoryMixin:OnShow()
	self:RegisterEvent("SPELL_UPDATE_ICON");
end

function CooldownViewerSettingsCategoryMixin:OnHide()
	self:UnregisterEvent("SPELL_UPDATE_ICON");
end

function CooldownViewerSettingsCategoryMixin:OnEvent(event, ...)
	if event == "SPELL_UPDATE_ICON" then
		self:RefreshSpellIcons();
	end
end

function CooldownViewerSettingsCategoryMixin:GetItemTemplate()
	return "CooldownViewerSettingsItemTemplate";
end

function CooldownViewerSettingsCategoryMixin:SetupGridLayoutParams()
	local container = self.Container;
	container.childXPadding = 8;
	container.childYPadding = 8;
	container.isHorizontal = true;
	container.stride = 7;
	container.layoutFramesGoingRight = true;
	container.layoutFramesGoingUp = false;
	container.alwaysUpdateLayout = true;
end

local categoryToNewTagID = {
	[Enum.CooldownViewerCategory.EquipSlotEssential] = "ADVANCED_COOLDOWN_SETTINGS1",
	[Enum.CooldownViewerCategory.SpecAgnosticEssential] = "ADVANCED_COOLDOWN_SETTINGS1",
	[Enum.CooldownViewerCategory.EquipSlotTracked] = "ADVANCED_COOLDOWN_SETTINGS1",
	[Enum.CooldownViewerCategory.SpecAgnosticTracked] = "ADVANCED_COOLDOWN_SETTINGS1",
}

function CooldownViewerSettingsCategoryMixin:Init(categoryObj)
	self.categoryObj = categoryObj;
	self.Header:SetHeaderText(categoryObj:GetTitle());
	self.Header:SetNewTagID(categoryToNewTagID[categoryObj:GetCategory()]);
end

function CooldownViewerSettingsCategoryMixin:GetCategoryObject()
	return self.categoryObj;
end

function CooldownViewerSettingsCategoryMixin:ShouldDisplayInfo(info)
	return self:GetCategoryObject():ShouldDisplayInfo(info);
end

function CooldownViewerSettingsCategoryMixin:SetCollapsed(collapsed)
	self:GetCategoryObject():SetCollapsed(collapsed);
	self.Header:UpdateCollapsedState(collapsed);
	self.Container:SetShown(not collapsed);
	self:Layout();
end

function CooldownViewerSettingsCategoryMixin:ToggleCollapsed()
	self:SetCollapsed(not self:IsCollapsed());
end

function CooldownViewerSettingsCategoryMixin:IsCollapsed()
	return self:GetCategoryObject():IsCollapsed();
end

function CooldownViewerSettingsCategoryMixin:RefreshLayout()
	self.itemPool:ReleaseAll();

	local dataProvider = CooldownViewerSettings:GetDataProvider();
	for index, cooldownID in ipairs(dataProvider:GetOrderedCooldownIDs()) do
		local info = dataProvider:GetCooldownInfoForID(cooldownID);
		if self:ShouldDisplayInfo(info) then
			local item = self.itemPool:Acquire();
			item.layoutIndex = index;

			item:SetAsCooldown(cooldownID, index);
			item:Show();
		end
	end

	if not self:IsDisplayingAnyItems() then
		local emptyItem = self.itemPool:Acquire();
		emptyItem.layoutIndex = 1;
		emptyItem:SetAsEmptyCategory(self:GetCategoryObject());
		emptyItem:Show();
	end

	self.Container:Layout();
	self:ApplyFilter();
end

function CooldownViewerSettingsCategoryMixin:GetNearestItemToCursorWeighted(cursorX, cursorY)
	local nearestItem = nil;
	local nearestVertical = math.huge;
	local nearestHorizontal = math.huge;

	for item in self.itemPool:EnumerateActive() do
		local itemLeft, itemRight, itemBottom, itemTop = RegionUtil.GetSides(item);
		local itemCenterX = (itemLeft + itemRight) / 2;
		local itemCenterY = (itemBottom + itemTop) / 2;
		local horizontalDistance = math.abs(itemCenterX - cursorX);
		local verticalDistance = math.abs(itemCenterY - cursorY);
		if cursorY > itemBottom and cursorY < itemTop then
			verticalDistance = 0;
		end

		if verticalDistance < nearestVertical or (nearestVertical == verticalDistance and horizontalDistance < nearestHorizontal) then
			nearestItem = item;
			nearestVertical = verticalDistance;
			nearestHorizontal = horizontalDistance;
		end
	end

	return nearestItem;
end

function CooldownViewerSettingsCategoryMixin:ApplyFilter()
	local viewerSettings = CooldownViewerSettings;
	local filterText = viewerSettings:GetFilterText();

	for item in self.itemPool:EnumerateActive() do
		item:ApplyFilter(viewerSettings:DoesCooldownMatchTextFilter(item, filterText));
	end
end

function CooldownViewerSettingsCategoryMixin:RefreshSpellIcons()
	for item in self.itemPool:EnumerateActive() do
		if not item:IsEmptyCategory() then
			item:RefreshSpellTexture();
		end
	end
end

function CooldownViewerSettingsCategoryMixin:IsDisplayingAnyItems()
	return self.itemPool:GetNumActive() > 0;
end

function CooldownViewerSettingsCategoryMixin:GetFirstItem()
	return CooldownViewerUtil.GetFirstItemInPool(self.itemPool, function(item)
		return not item:IsEmptyCategory() and not SmartNavigation_IsFrameIgnored(item);
	end);
end

CooldownViewerSettingsBarCategoryMixin = CreateFromMixins(CooldownViewerSettingsCategoryMixin);

function CooldownViewerSettingsBarCategoryMixin:GetItemTemplate()
	return  "CooldownViewerSettingsBarItemTemplate";
end

function CooldownViewerSettingsBarCategoryMixin:SetupGridLayoutParams()
	local container = self.Container;
	container.childXPadding = 0;
	container.childYPadding = 10;
	container.isHorizontal = true;
	container.stride = 1;
	container.layoutFramesGoingRight = true;
	container.layoutFramesGoingUp = false;
	container.alwaysUpdateLayout = true;
end

CooldownViewerSettingsContentMixin = {};

CooldownViewerSettingsMixin = {};

function CooldownViewerSettingsMixin:GetExtraPanelWidth()
	local tabWidth = self.SpellsTab:GetWidth();
	local padding = 7;
	return tabWidth + padding;
end

function CooldownViewerSettingsMixin:OnLoad()
	RegisterUIPanel(self, { area = "left", pushable = 1, extraWidth = self:GetExtraPanelWidth(), whileDead = 1});

	self:SetTitle(COOLDOWN_VIEWER_SETTINGS_TITLE);
	self.categoryObjects = CreateCategoryObjectLookup();
	self.categoryPool = CreateFramePoolCollection();
	self.categoryPool:CreatePool("Frame", self.CooldownScroll.Content, "CooldownViewerSettingsCategoryTemplate");
	self.categoryPool:CreatePool("Frame", self.CooldownScroll.Content, "CooldownViewerSettingsBarCategoryTemplate");
	self.displayedCategories = {};

	self:SetLayoutManager(CreateFromMixins(CooldownViewerLayoutManagerMixin));
	self:SetDataProvider(CreateFromMixins(CooldownViewerSettingsDataProviderMixin));
	self:SetSerializer(CreateFromMixins(CooldownViewerDataStoreSerializationMixin));

	self:SetupTabs();
	self:RegisterForTransitions();
	self:SetupEventHandlers();
	self:SetupSettingsMenu();
	self:SetupPanelButtons();
	self:SetupScrollFrame();
	self:SetupEventEditFrame();
	self:SetupLayoutManagerDialog();

	self.allowDataLoad = false;

	local function MarkAllowedAndLoadCooldownSettings()
		self.allowDataLoad = true;
		self:LoadCooldownSettings();
	end

	EventUtil.ContinueAfterAllEvents(MarkAllowedAndLoadCooldownSettings, "VARIABLES_LOADED", "PLAYER_ENTERING_WORLD", "COOLDOWN_VIEWER_DATA_LOADED");
end

function CooldownViewerSettingsMixin:LoadCooldownSettings()
	assertsafe(self.allowDataLoad, "Attempt to load settings before requirements were met");
	if self.allowDataLoad then
		local manager = self:GetLayoutManager();
		local dataProvider = self:GetDataProvider();
		local serializer = self:GetSerializer();

		-- Defer notifications until everything has been rebuilt so listeners never observe a half-loaded layout manager.
		manager:LockNotifications();

		manager:Init(dataProvider, serializer);
		serializer:Init(manager);
		dataProvider:Init(manager);

		-- Just loaded, there's nothing that could be pending.
		-- Doing this here because it's always the last step in the load process
		manager:SetHasPendingChanges(false);

		local forceNotify = true;
		manager:UnlockNotifications(forceNotify);
	end
end

function CooldownViewerSettingsMixin:GetDataProvider()
	return self.dataProvider;
end

function CooldownViewerSettingsMixin:SetDataProvider(provider)
	self.dataProvider = provider;
end

function CooldownViewerSettingsMixin:GetLayoutManager()
	return self.layoutManager;
end

function CooldownViewerSettingsMixin:SetLayoutManager(manager)
	self.layoutManager = manager;
end

function CooldownViewerSettingsMixin:GetSerializer()
	return self.dataSerialization;
end

function CooldownViewerSettingsMixin:SetSerializer(serializer)
	self.dataSerialization = serializer;
end

function CooldownViewerSettingsMixin:SetupTabs()
	local function TabHandler(tab, button, upInside)
		if button == "LeftButton" and upInside then
			self:SetDisplayMode(tab.displayMode);
		end
	end

	for i, tabButton in ipairs(self.TabButtons) do
		tabButton:SetCustomOnMouseUpHandler(TabHandler);
	end

	if InputUtil.IsGamepadUIEnabled() then
		self.TabIndicators:SetUpTabs(self.TabButtons);
	end
end

function CooldownViewerSettingsMixin:MarkTabsSeen()
	for i, tabButton in ipairs(self.TabButtons) do
		-- Only tabs that can display a new tag implement MarkSeen.
		if tabButton.MarkSeen then
			tabButton:MarkSeen();
		end
	end
end

function CooldownViewerSettingsMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetupGamepad, self));
end

function CooldownViewerSettingsMixin:SetupGamepad()
	self.UndoButton:Hide();
	self.gamepadFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self, "CooldownViewerSettingsFooter");

	local function CanRevertChanges()
		return self:GetLayoutManager():CanUseRestorePoint();
	end
	local function RevertChanges()
		self:CancelActiveDrag();
		StaticPopup_Show("REVERT_COOLDOWN_LAYOUT_CHANGES", nil, nil, self);
	end

	local holdTime = 0.5;
	local revertChanges = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(GAMEPAD_FACE_LEFT, holdTime, nil, RevertChanges, COOLDOWN_VIEWER_SETTINGS_BUTTON_REVERT_CHANGES);
	revertChanges:AddCondition(CanRevertChanges);

	local function GetContextMenuItem()
		local button = SmartNavigation:GetCurrentButton();
		if button and button.DisplayContextMenu and not (button.IsEmptyCategory and button:IsEmptyCategory()) then
			return button;
		end
	end
	local function CanOpenContextMenu()
		return GetContextMenuItem() ~= nil and not self:IsReordering() and not self.GroupBuffFilter:IsDraggingItem();
	end
	local function OpenContextMenu()
		GetContextMenuItem():DisplayContextMenu();
	end

	local moreActions = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_TOP, OpenContextMenu, CONTEXT_ACTION_LABEL_MORE_ACTIONS);
	moreActions:AddCondition(CanOpenContextMenu);
	moreActions:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);

	-- Room for the prompt icon to the left of the dropdown.
	self.LayoutDropdown:SetPoint("BOTTOMLEFT", 34, 3);

	local layoutsIcon = CreateFrame("Frame", nil, self, "InputIconTextureFrameTemplate");
	layoutsIcon:SetInputKey(GAMEPAD_MENU_RIGHT);
	layoutsIcon:SetSize(22, 22);
	layoutsIcon:SetPoint("RIGHT", self.LayoutDropdown, "LEFT", -7, 0);
	layoutsIcon:Hide();

	local openLayouts = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_MENU_RIGHT, function()
		self:CancelActiveDrag();
		self.LayoutDropdown:OpenMenu();
	end, nil);
	openLayouts:SetCustomPromptFrame(layoutsIcon);

	self.SearchBox:HookScript("OnEditFocusGained", function() self:CancelActiveDrag(); end);

	self.gamepadFooter:AddStandardSelectPrompt();
	self.gamepadFooter:AddStandardBackPrompt();
	self.gamepadFooter:AddPromptedBinding(moreActions);
	self.gamepadFooter:AddPromptedBinding(revertChanges);
	self.gamepadFooter:AddPromptedBinding(openLayouts);
	self.gamepadFooter:AddPromptedBinding(self.SearchBox:SetupGamepadSearch());
	self.gamepadFooter:Finalize();
end

function CooldownViewerSettingsMixin:FocusGamepad()
	self.gamepadFooter:ShowAndActivateBindings();
	self.TabIndicators:Show();
	self:UpdateTabIndicators();
end

function CooldownViewerSettingsMixin:UnfocusGamepad()
	self.gamepadFooter:HideAndDeactivateBindings();
	self.TabIndicators:Hide();
end

-- Indicators only have valid tab data while shown.
function CooldownViewerSettingsMixin:UpdateTabIndicators()
	if not self.TabIndicators:IsShown() then
		return;
	end

	for i, tab in ipairs(self.TabButtons) do
		if tab.displayMode == self.displayMode then
			self.TabIndicators:SetCurrentIndex(i);
		end
	end

	self.TabIndicators:UpdateTabIndicators();
end

function CooldownViewerSettingsMixin:CancelActiveDrag()
	if self:IsReordering() then
		self:CancelOrderChange();
		return true;
	elseif self.GroupBuffFilter:IsDraggingItem() then
		self.GroupBuffFilter:CancelGroupBuffItemDrag();
		return true;
	end

	return false;
end

function CooldownViewerSettingsMixin:SmartNavigationCloseHandler()
	return self:CancelActiveDrag();
end

function CooldownViewerSettingsMixin:SmartNavigationOnSelect(button)
	if self.isGamepadReorder then
		if button.GetOrderIndex then
			self:SetGamepadReorderCursorItem(button);
			CooldownViewerDraggedItem_SetGamepadAnchor(self.ReorderMarker);
		else
			self:ClearGamepadReorderCursorItem();
			self:SetReorderTarget(nil);
			self:SetReorderTargetItem(nil);
			self.ReorderMarker:Hide();
			CooldownViewerDraggedItem_SetGamepadAnchor(button);
		end
	elseif self.GroupBuffFilter:IsDraggingGamepadItem() then
		CooldownViewerDraggedItem_SetGamepadAnchor(button);
	end
end

function CooldownViewerSettingsMixin:SetGamepadReorderCursorItem(item)
	self:ClearGamepadReorderCursorItem();
	self.gamepadCursorItem = item;
	SmartNavigation_SetCustomCursorAnchorPointForFrame(item, CreateAnchor("RIGHT", self.ReorderMarker, "LEFT"));
end

-- Items are pooled, so the override must be removed before they're reused.
function CooldownViewerSettingsMixin:ClearGamepadReorderCursorItem()
	if self.gamepadCursorItem then
		SmartNavigation_SetCustomCursorAnchorPointForFrame(self.gamepadCursorItem, nil);
		self.gamepadCursorItem = nil;
	end
end

function CooldownViewerSettingsMixin:UpdateGroupBuffsTabState()
	local groupBuffItems = C_CooldownViewer.GetGroupBuffItems();
	local isDisabled = #groupBuffItems < GROUP_BUFFS_TAB_MIN_ITEMS;
	local groupBuffsTab = self.GroupBuffsTab;

	groupBuffsTab:SetTooltipTextSetupFunction(function(tooltip)
		
		if isDisabled then
			GameTooltip_SetTitle(tooltip, COOLDOWN_VIEWER_SETTINGS_TAB_GROUP_AURAS);
			local wrap = true;
			GameTooltip_AddNormalLine(tooltip, COOLDOWN_VIEWER_SETTINGS_TAB_GROUP_AURAS_DISABLED_TOOLTIP, wrap);
			return true; -- Handled
		end

		return false; -- Let the default handler take care of it
	end);

	if isDisabled then
		if not groupBuffsTab.isTabDisabled then
			groupBuffsTab.isTabDisabled = true;

			if self.displayMode == "groupBuffs" then
				self:SetDisplayMode("spells");
			end
		end

		groupBuffsTab:SetMouseClickEnabled(false);
		groupBuffsTab.Icon:SetDesaturated(true);
		groupBuffsTab.Icon:SetAlpha(0.5);

	elseif groupBuffsTab.isTabDisabled then
		groupBuffsTab.isTabDisabled = false;

		groupBuffsTab:SetMouseClickEnabled(true);
		groupBuffsTab.Icon:SetDesaturated(false);
		groupBuffsTab.Icon:SetAlpha(1);
	end

	self:UpdateTabIndicators();
end

function CooldownViewerSettingsMixin:SetupEventHandlers()
	self:AddDynamicEventMethod(EventRegistry, "CooldownViewerSettings.BeginOrderChange", self.BeginOrderChange);
	self:AddDynamicEventMethod(EventRegistry, "CooldownViewerSettings.OnEnterItem", self.OnEnterItem);
	self:AddDynamicEventMethod(EventRegistry, "CooldownViewerSettings.OnDataChanged", self.RefreshLayout);
	self:AddDynamicEventMethod(EventRegistry, "CooldownViewerSettings.OnPendingChanges", self.UpdateSaveButtonStates);

	self:RegisterEvent("COOLDOWN_VIEWER_DATA_SAVED");
end

function CooldownViewerSettingsMixin:SetupSettingsMenu()
	self.SettingsDropdown:SetupMenu(function(owner, rootDescription)
		rootDescription:SetTag("COOLDOWN_VIEWER_SETTINGS_MENU");

		rootDescription:CreateCheckbox(COOLDOWN_VIEWER_SETTINGS_SHOW_UNLEARNED, IsShowingUnlearned, ToggleSetShowUnlearned);

		rootDescription:CreateButton(COOLDOWN_VIEWER_SETTINGS_RESET_LAYOUT_TO_DEFAULT, function()
			StaticPopup_Show("RESET_COOLDOWN_LAYOUT_TO_DEFAULT", nil, nil, self);
		end);

		rootDescription:CreateButton(COOLDOWN_VIEWER_SETTINGS_SHOW_OPTIONS, function()
			CooldownViewerSettings:ShowOptionsPanel();
		end);

		EditModeManagerFrame:CreateEnterEditModeMenuButton(rootDescription, HUD_EDIT_MODE_MENU);
	end);
end

function CooldownViewerSettingsMixin:CreateNewLayoutFromDialog(dialog)
	self:SaveCurrentLayout(); -- Auto-save the current layout if the user makes a new layout

	local layoutName = dialog:GetEditBoxText();
	local layoutInfo = dialog:GetLayoutInfo();

	if layoutInfo then
		self:ImportLayoutFromDialog(dialog);
	else
		local newLayout, status = self:GetLayoutManager():AddLayout(layoutName, CooldownViewerUtil.GetCurrentClassAndSpecTag());
		self:CheckDisplayActionStatus(Enum.CooldownLayoutAction.AddLayout, status, layoutName);

		if newLayout then
			self:SetActiveLayoutByID(CooldownManagerLayout_GetID(newLayout));
		end
	end
end

function CooldownViewerSettingsMixin:RenameLayoutFromDialog(dialog)
	self:GetLayoutManager():RenameLayout(dialog:GetLayoutIndex(), dialog:GetEditBoxText());
	self:SaveCurrentLayout();
end

function CooldownViewerSettingsMixin:DeleteLayoutFromDialog(dialog)
	self:GetLayoutManager():RemoveLayout(dialog:GetLayoutIndex());
	self:GetDataProvider():SwitchToBestLayoutForSpec();
	self:SaveCurrentLayout();
end

function CooldownViewerSettingsMixin:ImportLayoutFromDialog(dialog)
	self:GetLayoutManager():ImportLayout(dialog:GetEditBoxText(), dialog:GetLayoutInfo());
end

function CooldownViewerSettingsMixin:CopyLayoutToClipboard(layout)
	if layout then
		local layoutName = CooldownManagerLayout_GetName(layout);
		if self:GetLayoutManager():CopyLayoutToClipboard(layout) then
			ChatFrameUtil.DisplaySystemMessageInPrimary(COOLDOWN_VIEWER_SETTINGS_COPY_TO_CLIPBOARD_NOTICE:format(layoutName));
		end
	end
end

function CooldownViewerSettingsMixin:IsCharacterSpecificLayout(layout)
	return (layout.layoutType == Enum.EditModeLayoutType.Character);
end

function CooldownViewerSettingsMixin:GetLayoutName(layout)
	return layout.layoutName;
end

function CooldownViewerSettingsMixin:ValidateLayoutNameFromDialog(dialog)
	local editBoxText = dialog:GetEditBoxText();

	local hasValidInput = UserInputNonEmpty(editBoxText);
	if not hasValidInput then
		return false, COOLDOWN_VIEWER_SETTINGS_ERROR_ENTER_NAME;
	end

	if not self:GetLayoutManager():IsValidLayoutName(editBoxText) then
		return false, COOLDOWN_VIEWER_SETTINGS_ERROR_ENTER_NAME; -- TODO: Add custom string for this?
	end

	return true;
end

function CooldownViewerSettingsMixin:CanCreateNewLayoutFromDialog(dialog)
	local manager = self:GetLayoutManager();
	if manager:AreLayoutsFullyMaxed() then
		local maxLayoutsErrorText = COOLDOWN_VIEWER_SETTINGS_ERROR_MAX_LAYOUTS:format(manager:GetMaxLayoutsForType(Enum.CooldownLayoutType.Character), manager:GetMaxLayoutsForType(Enum.CooldownLayoutType.Account));
		return false, maxLayoutsErrorText;
	end

	local layoutType = dialog:GetDesiredLayoutType();
	if manager:AreLayoutsOfTypeMaxed(layoutType) then
		if layoutType == Enum.CooldownLayoutType.Character then
			local maxCharLayoutsErrorText = COOLDOWN_VIEWER_SETTINGS_ERROR_MAX_CHAR_LAYOUTS:format(Constants.EditModeConsts.EditModeMaxLayoutsPerType);

			return false, maxCharLayoutsErrorText;
		else
			local maxAccountLayoutsErrorText = COOLDOWN_VIEWER_SETTINGS_ERROR_MAX_ACCOUNT_LAYOUTS:format(Constants.EditModeConsts.EditModeMaxLayoutsPerType);
			return false, maxAccountLayoutsErrorText;
		end
	end

	return self:ValidateLayoutNameFromDialog(dialog);
end

function CooldownViewerSettingsMixin:CanRenameLayoutFromDialog(dialog)
	return self:ValidateLayoutNameFromDialog(dialog);
end

function CooldownViewerSettingsMixin:CanImportFromDialog(dialog)
	local isEnabled, disabledTooltip = self:CanCreateNewLayoutFromDialog(dialog);
	if not isEnabled then
		return isEnabled, disabledTooltip;
	end

	if not dialog:GetLayoutInfo() then
		return false, COOLDOWN_VIEWER_SETTINGS_ERROR_ENTER_IMPORT_STRING_AND_NAME;
	end

	return true;
end

function CooldownViewerSettingsMixin:SetupLayoutManagerDropdown()
	self.LayoutDropdown:SetWidth(220);

	local layoutManager = self:GetLayoutManager();

	local function IsSelected(index)
		return layoutManager:GetActiveLayoutID() == index;
	end

	local function SetSelected(index)
		self:CheckSaveCurrentLayout();
		self:SetActiveLayoutByID(index);
	end

	local function IsStarterSelected()
		return layoutManager:GetActiveLayoutID() == nil;
	end

	local function SetStarterSelected()
		self:UseDefaultLayout();
	end

	-- Up/down from a row's buttons moves to the neighboring row, not the nearest button.
	local function SetVerticalNavigationToRow(row, rowButton)
		for _, direction in ipairs({ SMART_NAV_INPUT_DIRECTION.UP, SMART_NAV_INPUT_DIRECTION.DOWN }) do
			SmartNavigation_AddJumpNavigationOverride(rowButton, direction, function()
				if rowButton:GetParent() ~= row then
					return nil;
				end

				local info = SmartNavigation:GetButtonInfoInDirection(row, direction);
				return info and info.button or true;
			end);
		end
	end

	self.LayoutDropdown:SetupMenu(function(dropdown, rootDescription)
		rootDescription:SetTag("MENU_COOLDOWN_SETTINGS_LAYOUTS");

		local lastLayoutType = nil;
		local addedCharacterSpecificHeader = false;
		for layoutID, layoutInfo in layoutManager:EnumerateLayouts() do
			local index = CooldownManagerLayout_GetID(layoutInfo);
			local layoutType = CooldownManagerLayout_GetType(layoutInfo);
			local layoutName = CooldownManagerLayout_GetName(layoutInfo);

			if layoutType == Enum.CooldownLayoutType.Character and not addedCharacterSpecificHeader then
				addedCharacterSpecificHeader = true;
				local characterName = GetClassColoredTextForUnit("player", COOLDOWN_VIEWER_SETTINGS_CHARACTER_LAYOUTS_HEADER:format(UnitNameUnmodified("player")));
				rootDescription:CreateTitle(characterName);
			end

			if lastLayoutType and lastLayoutType ~= layoutType then
				rootDescription:CreateDivider();
			end

			lastLayoutType = layoutType;

			local isUserLayout = layoutType == Enum.CooldownLayoutType.Account or layoutType == Enum.CooldownLayoutType.Character;
			local layoutButton = rootDescription:CreateRadio(layoutName, IsSelected, SetSelected, index);

			local canActivateLayout = layoutManager:CanActivateLayout(layoutInfo);
			layoutButton:SetEnabled(canActivateLayout);
			if not canActivateLayout then
				layoutButton:SetTooltip(function(tooltip, elementDescription)
					GameTooltip_SetTitle(tooltip, COOLDOWN_VIEWER_SETTINGS_ERROR_CANNOT_SWITCH_TO_LAYOUT);

					local whoIsItFor = CooldownViewerUtil.GetClassAndSpecTagText(CooldownManagerLayout_GetClassAndSpecTag(layoutInfo)) or UNKNOWN;
					if whoIsItFor then
						GameTooltip_AddErrorLine(tooltip, COOLDOWN_VIEWER_SETTINGS_ERROR_CANNOT_SWITCH_TO_LAYOUT_TOOLTIP_LINE:format(layoutName, whoIsItFor));
					end
				end);
			end

			if isUserLayout then
				-- Copy layout
				local copyLayoutButton = layoutButton:CreateButton(COOLDOWN_VIEWER_SETTINGS_COPY_LAYOUT, function()
					CooldownViewerLayoutDialog:ShowNewLayoutDialog(layoutManager:CopyLayout(layoutInfo));
				end);

				local copyLayoutDisableOnMaxLayouts = true;
				local copyLayoutDisableOnActiveChanges = false;
				EditModeLayoutManagerUtil.SetElementDescriptionEnabledState(copyLayoutButton, copyLayoutDisableOnMaxLayouts, copyLayoutDisableOnActiveChanges, layoutManager);

				-- Rename layout
				layoutButton:CreateButton(COOLDOWN_VIEWER_SETTINGS_RENAME_LAYOUT, function()
					CooldownViewerLayoutDialog:ShowRenameLayoutDialog(layoutID, layoutInfo);
				end);

				layoutButton:DeactivateSubmenu();

				layoutButton:AddInitializer(function(button, description, menu)
					local settingsButton = MenuTemplates.AttachAutoHideGearButton(button);
					MenuTemplates.SetUtilityButtonLockedEnabledState(settingsButton, true);
					MenuTemplates.SetUtilityButtonTooltipText(settingsButton, COOLDOWN_VIEWER_SETTINGS_RENAME_OR_COPY_LAYOUT);
					MenuTemplates.SetUtilityButtonAnchor(settingsButton, MenuVariants.GearButtonAnchor, button);
					MenuTemplates.SetUtilityButtonClickHandler(settingsButton, function()
						description:ForceOpenSubmenu();
					end);

					local deleteLayoutButton = MenuTemplates.AttachAutoHideCancelButton(button);
					MenuTemplates.SetUtilityButtonLockedEnabledState(deleteLayoutButton, true);
					MenuTemplates.SetUtilityButtonTooltipText(deleteLayoutButton, COOLDOWN_VIEWER_SETTINGS_DELETE_LAYOUT);
					MenuTemplates.SetUtilityButtonAnchor(deleteLayoutButton, MenuVariants.CancelButtonAnchor, settingsButton);
					MenuTemplates.SetUtilityButtonClickHandler(deleteLayoutButton, function()
						CooldownViewerLayoutDialog:ShowDeleteLayoutDialog(layoutID, layoutInfo);
						menu:Close();
					end);

					SetVerticalNavigationToRow(button, settingsButton);
					SetVerticalNavigationToRow(button, deleteLayoutButton);
				end);
			end
		end

		-- Only add the initial divider if layouts existed.
		if lastLayoutType then
			rootDescription:CreateDivider();
		end

		-- use starter layout
		rootDescription:CreateRadio(BLUE_FONT_COLOR:WrapTextInColorCode(COOLDOWN_VIEWER_SETTINGS_USE_STARTER_LAYOUT), IsStarterSelected, SetStarterSelected, 0);

		-- new layout
		local newLayoutDisableOnMaxLayouts = true;
		local newLayoutDisableOnActiveChanges = false;
		local disabled = EditModeLayoutManagerUtil.GetDisableReason(newLayoutDisableOnMaxLayouts, newLayoutDisableOnActiveChanges, layoutManager) ~= nil;
		local newLayoutButton = rootDescription:CreateButton(EditModeLayoutManagerUtil.GetNewLayoutText(disabled), function()
			CooldownViewerLayoutDialog:ShowNewLayoutDialog();
		end);
		EditModeLayoutManagerUtil.SetElementDescriptionEnabledState(newLayoutButton, newLayoutDisableOnMaxLayouts, newLayoutDisableOnActiveChanges, layoutManager);

		-- import layout
		local importLayoutDisableOnMaxLayouts = true;
		local importLayoutDisableOnActiveChanges = false;
		local importLayoutButton = rootDescription:CreateButton(COOLDOWN_VIEWER_SETTINGS_IMPORT_LAYOUT, function()
			CooldownViewerImportLayoutDialog:ShowImportLayoutDialog();
		end);
		EditModeLayoutManagerUtil.SetElementDescriptionEnabledState(importLayoutButton, importLayoutDisableOnMaxLayouts, importLayoutDisableOnActiveChanges, layoutManager);

		-- share
		local copyLayoutButton = rootDescription:CreateButton(COOLDOWN_VIEWER_SETTINGS_COPY_TO_CLIPBOARD, function()
			self:CopyLayoutToClipboard(layoutManager:GetActiveLayout());
		end);

		local canCopyLayout = layoutManager:GetActiveLayout() ~= nil;
		copyLayoutButton:SetEnabled(canCopyLayout);

		if not canCopyLayout then
			copyLayoutButton:SetTooltip(function(tooltip, elementDescription)
				GameTooltip_SetTitle(tooltip, COOLDOWN_VIEWER_SETTINGS_ERROR_CANNOT_COPY_DEFAULT_LAYOUT);
				GameTooltip_AddErrorLine(tooltip, COOLDOWN_VIEWER_SETTINGS_ERROR_CANNOT_COPY_DEFAULT_LAYOUT_LINE);
			end);
		end
	end);
end

function CooldownViewerSettingsMixin:SetupPanelButtons()
	self.UndoButton:SetOnClickHandler(function(_layoutButton, _button, _isDown)
		StaticPopup_Show("REVERT_COOLDOWN_LAYOUT_CHANGES", nil, nil, self);
	end);

	self.UndoButton:SetCustomTextFormatter(function(button, enabled, highlight)
		return COOLDOWN_VIEWER_SETTINGS_BUTTON_REVERT_CHANGES .. " " .. CreateAtlasMarkup(enabled and "common-icon-undo" or "common-icon-undo-disable");
	end);
end

function CooldownViewerSettingsMixin:SetupScrollFrame()
	local originalHandler = self.CooldownScroll:GetScript("OnScrollRangeChanged");
	self.CooldownScroll:SetScript("OnScrollRangeChanged", function(scrollFrame, horizontalRange, verticalRange)
		if originalHandler then
			originalHandler(scrollFrame, horizontalRange, verticalRange);
		end

		self:CheckAddScrollFramePadding();
	end);

	self.ReorderMarker = self.CooldownScroll.Content.ReorderMarker;
end

function CooldownViewerSettingsMixin:SetupEventEditFrame()
	CooldownViewerSettingsEditAlert:SetOwner(self);
	GroupBuffFilterEditVisualAlert:SetOwner(self);
end

function CooldownViewerSettingsMixin:SetupLayoutManagerDialog()
	CooldownViewerLayoutDialog:SetLayoutManager(self:GetLayoutManager());
	CooldownViewerLayoutDialog:SetModeData({
		newLayout = {
			title = COOLDOWN_VIEWER_SETTINGS_NAME_LAYOUT_DIALOG_TITLE,
			acceptText = SAVE,
			cancelText = CANCEL,
			disabledAcceptTooltip = COOLDOWN_VIEWER_SETTINGS_ERROR_ENTER_NAME,
			needsEditbox = true,
			needsCharacterSpecific = false, -- TODO: Will enable account layouts later
			onCancelEvent = nil,
			onAcceptCallback = function(_layoutManager, dialog)
				return self:CreateNewLayoutFromDialog(dialog);
			end,
			updateAcceptCallback = function(_layoutManager, dialog)
				return self:CanCreateNewLayoutFromDialog(dialog);
			end,
		},

		renameLayout = {
			title = COOLDOWN_VIEWER_SETTINGS_RENAME_LAYOUT_DIALOG_TITLE,
			acceptText = SAVE,
			cancelText = CANCEL,
			disabledAcceptTooltip = nil,
			needsEditbox = true,
			useLayoutNameForEditBox = true,
			needsCharacterSpecific = false, -- Account specific doesn't apply to this dialog
			onAcceptCallback = function(_layoutManager, dialog)
				return self:RenameLayoutFromDialog(dialog);
			end,
			updateAcceptCallback = function(_layoutManager, dialog)
				return self:ValidateLayoutNameFromDialog(dialog);
			end,
		},

		deleteLayout = {
			title = COOLDOWN_VIEWER_SETTINGS_DELETE_LAYOUT_DIALOG_TITLE,
			acceptText = YES,
			cancelText = NO,
			disabledAcceptTooltip = nil,
			needsEditbox = false,
			needsCharacterSpecific = false,
			onAcceptCallback = function(_layoutManager, dialog)
				return self:DeleteLayoutFromDialog(dialog);
			end,
			updateAcceptCallback = function() return true; end,
		},
	});

	CooldownViewerImportLayoutDialog:SetLayoutManager(self:GetLayoutManager());
	CooldownViewerImportLayoutDialog:SetModeData({
		importLayout = {
			title = COOLDOWN_VIEWER_SETTINGS_IMPORT_LAYOUT_DIALOG_TITLE,
			importEditBoxLabel = COOLDOWN_VIEWER_SETTINGS_IMPORT_LAYOUT_DIALOG_EDIT_BOX_LABEL,
			nameEditBoxLabel = COOLDOWN_VIEWER_SETTINGS_IMPORT_LAYOUT_LINK_DIALOG_EDIT_BOX_LABEL,
			instructionsLabel = COOLDOWN_VIEWER_SETTINGS_IMPORT_LAYOUT_INSTRUCTIONS,
			acceptText = COOLDOWN_VIEWER_SETTINGS_IMPORT_LAYOUT,
			cancelText = CANCEL,
			disabledAcceptTooltip = COOLDOWN_VIEWER_SETTINGS_ERROR_ENTER_IMPORT_STRING_AND_NAME,
			needsCharacterSpecific = false, -- TODO: Will enable account layouts later

			onAcceptCallback = function(_layoutManager, dialog)
				self:ImportLayoutFromDialog(dialog);
			end,

			onCancelCallback = function(_layoutManager, dialog)
				dialog:DeleteImportedLayouts();
			end,

			updateAcceptCallback = function(_layoutManager, dialog)
				return self:CanImportFromDialog(dialog);
			end,
		},
	});
end

function CooldownViewerSettingsMixin:IsReordering()
	return self:GetReorderSourceItem() ~= nil;
end

function CooldownViewerSettingsMixin:BeginOrderChange(cooldownItem, eatNextGlobalMouseUp, isGamepad)
	if self:IsReordering() then
		return;
	end

	PlaySound(SOUNDKIT.UI_CURSOR_PICKUP_OBJECT);

	self:SetReorderSourceItem(cooldownItem);
	self:SetReorderTarget(cooldownItem);
	self.reorderOffset = 0;
	self.eatNextGlobalMouseUp = eatNextGlobalMouseUp;
	self.isGamepadReorder = isGamepad;

	cooldownItem:SetReorderLocked(true);
	CooldownViewerDraggedItem_Pickup(cooldownItem:GetTextureFileID(), isGamepad and cooldownItem or nil);

	self:SetScript("OnUpdate", self.OnUpdate);

	self:RegisterEvent("GLOBAL_MOUSE_UP");

	if isGamepad then
		-- The marker needs anchors before the cursor can anchor to it.
		self:UpdateReorderMarker();
		SmartNavigation:ReselectCurrentButton();
	end
end

function CooldownViewerSettingsMixin:EndOrderChange()
	local sourceItem = self:GetReorderSourceItem();
	local targetItem = self:GetReorderTargetItem();
	if targetItem and sourceItem ~= targetItem then
		if not targetItem:CanBeTargetFor(sourceItem) then
			PlaySound(SOUNDKIT.COOLDOWN_LAYOUT_MANAGER_PLACEMENT_ERROR);
		elseif targetItem:IsEmptyCategory() then
			local status = self:GetDataProvider():SetCooldownToCategory(sourceItem:GetCooldownID(), targetItem:GetEmptyCategory():GetCategory());
			self:CheckDisplayActionStatus(Enum.CooldownLayoutAction.ChangeCategory, status);
		else
			local status = self:GetDataProvider():ChangeOrderIndex(sourceItem:GetOrderIndex(), targetItem:GetOrderIndex(), self.reorderOffset);
			self:CheckDisplayActionStatus(Enum.CooldownLayoutAction.ChangeOrder, status);
		end
	end

	local wasGamepad = self.isGamepadReorder;
	local cooldownID = sourceItem:GetCooldownID();
	self:CancelOrderChange();
	self:RefreshLayout();

	if wasGamepad then
		-- Pooled frames are reused, so the cursor may sit on a different cooldown after the refresh.
		self:ResetGamepadCursorLocation(self:FindItemForCooldownID(cooldownID));
	end
end

function CooldownViewerSettingsMixin:CancelOrderChange(cooldownItem, ...)
	PlaySound(SOUNDKIT.UI_CURSOR_DROP_OBJECT);

	local wasGamepad = self.isGamepadReorder;

	self:GetReorderSourceItem():SetReorderLocked(false);
	self.ReorderMarker:Hide();
	self:ClearReorderTargets();
	self.isGamepadReorder = nil;

	CooldownViewerDraggedItem_Clear();

	self:SetScript("OnUpdate", nil);

	self:UnregisterEvent("GLOBAL_MOUSE_UP");

	if wasGamepad then
		self:ClearGamepadReorderCursorItem();
		SmartNavigation:ReselectCurrentButton();
	end
end

function CooldownViewerSettingsMixin:OnEnterItem(cooldownItem)
	-- A gamepad reorder only follows the SmartNav focus, not mouse hover.
	if self.isGamepadReorder and cooldownItem ~= SmartNavigation:GetCurrentButton() then
		return;
	end

	self:SetReorderTarget(cooldownItem);
end

function CooldownViewerSettingsMixin:SetReorderTarget(cooldownItem)
	if self:IsReordering() then
		self.reorderTarget = cooldownItem;
	end
end

function CooldownViewerSettingsMixin:GetReorderTarget()
	return self.reorderTarget;
end

function CooldownViewerSettingsMixin:SetReorderTargetItem(item)
	if self:IsReordering() then
		self.reorderTargetItem = item;
	end
end

function CooldownViewerSettingsMixin:GetReorderTargetItem()
	return self.reorderTargetItem;
end

function CooldownViewerSettingsMixin:SetReorderSourceItem(item)
	assertsafe(item:GetCooldownInfo() ~= nil, "Source cooldown must have valid info, id: " .. tostring(item:GetCooldownID()));
	self.reorderSourceItem = item;
end

function CooldownViewerSettingsMixin:GetReorderSourceItem()
	return self.reorderSourceItem;
end

function CooldownViewerSettingsMixin:ClearReorderTargets()
	self.reorderTarget = nil;
	self.reorderTargetItem = nil;
	self.reorderSourceItem = nil;
end

function CooldownViewerSettingsMixin:OnUpdate(_elapsed)
	assertsafe(self:IsReordering());
	self:UpdateReorderMarker();
end

function CooldownViewerSettingsMixin:UpdateReorderMarker()
	local target = self:GetReorderTarget();
	self.ReorderMarker:SetShown(target ~= nil);

	if not target then
		return;
	end

	local cursorX, cursorY;
	if self.isGamepadReorder and target.GetOrderIndex then
		cursorX, cursorY = self:GetGamepadReorderPoint(target);
	else
		cursorX, cursorY = GetCursorPosition();
		local scale = GetAppropriateTopLevelParent():GetScale();
		cursorX, cursorY = cursorX / scale, cursorY / scale;
	end

	-- TODO: This needs to handle dragging over collapsed headers where there are no item targets, but there's still enough info to know to change categories.
	-- For now just leaving the marker alone...
	local cooldownItemTarget = target:GetBestCooldownItemTarget(cursorX, cursorY);
	self:SetReorderTargetItem(cooldownItemTarget);
	if cooldownItemTarget then
		self.ReorderMarker:ClearAllPoints();
		local isMarkerAfterTarget = cooldownItemTarget:UpdateReorderMarkerPosition(self.ReorderMarker, cursorX, cursorY);
		if isMarkerAfterTarget then
			self.reorderOffset = 1;
		else
			self.reorderOffset = 0;
		end
	end

	self:UpdateReorderMarkerState();
end

-- Take the target's slot: insert after it when moving later in the order, before it otherwise.
function CooldownViewerSettingsMixin:GetGamepadReorderPoint(target)
	local targetIndex = target:GetOrderIndex();
	if targetIndex and self:GetReorderSourceItem():GetOrderIndex() < targetIndex then
		return target:GetRight(), target:GetBottom();
	end

	return target:GetLeft(), target:GetTop();
end

function CooldownViewerSettingsMixin:UpdateReorderMarkerState()
	local sourceItem = self:GetReorderSourceItem();
	local targetItem = self:GetReorderTargetItem();
	if sourceItem and targetItem then
		local isLegal = targetItem:CanBeTargetFor(sourceItem);
		self.ReorderMarker:SetIsLegalTarget(isLegal);
		CooldownViewerDraggedItem_SetIsLegalTarget(isLegal);
	else
		self.ReorderMarker:SetIsLegalTarget(true);
		CooldownViewerDraggedItem_SetIsLegalTarget(true);
	end
end

function CooldownViewerSettingsMixin:OnEvent(event, ...)
	if event == "GLOBAL_MOUSE_UP" then
		local button = ...;
		self:OnGlobalMouseUp(button);
	elseif event == "COOLDOWN_VIEWER_DATA_SAVED" then
		local autoReload = ...;
		self:OnDataSaved(autoReload);
	end
end

function CooldownViewerSettingsMixin:OnGlobalMouseUp(button)
	if self.eatNextGlobalMouseUp == button then
		self.eatNextGlobalMouseUp = nil;
	else
		if button == "LeftButton" then
			self:EndOrderChange();
		elseif button == "RightButton" then
			self:CancelOrderChange();
		end
	end
end

function CooldownViewerSettingsMixin:OnDataSaved(autoReload)
	if autoReload then
		self:LoadCooldownSettings();
	end
end

function CooldownViewerSettingsMixin:OnShow()
	PlaySound(SOUNDKIT.UI_CLASS_TALENT_OPEN_WINDOW);

	CallbackRegistrantMixin.OnShow(self);

	if self.displayMode then
		self:RefreshLayout();
	else
		self:SetDisplayMode("spells");
	end

	EventRegistry:TriggerEvent("CooldownViewerSettings.OnShow", self);

	if InputUtil.IsGamepadUIEnabled() then
		-- ShowUIPanel registers with FrameControlsManager after OnShow, so register first to make this the active SmartNavigation frame.
		GamepadMode.FrameControlsManager:FrameShown(self);
		self:ResetGamepadCursorLocation();
	end

	if not self:GetLayoutManager():HasPendingChanges() then
		self:GetLayoutManager():CreateRestorePoint();
	end

	self:UpdateSaveButtonStates();
end

function CooldownViewerSettingsMixin:OnHide()
	self:MarkTabsSeen();

	self:CheckSaveCurrentLayout();
	self:GetLayoutManager():DestroyRestorePoint();

	CooldownViewerSettingsEditAlert:Hide();
	GroupBuffFilterEditVisualAlert:Hide();

	PlaySound(SOUNDKIT.UI_CLASS_TALENT_CLOSE_WINDOW);

	CallbackRegistrantMixin.OnHide(self);
	EditModeManagerFrame:ShowIfActive();
	EventRegistry:TriggerEvent("CooldownViewerSettings.OnHide", self);
end

function CooldownViewerSettingsMixin:SetCurrentCategories(categories)
	self.currentCategories = {};

	if categories then
		for index, category in ipairs(categories) do
			table.insert(self.currentCategories, self.categoryObjects[category]);
		end
	end

	self:RefreshLayout();
end

function CooldownViewerSettingsMixin:RefreshLayout()
	self:GetDataProvider():CheckBuildDisplayData();
	self:ClearDisplayCategories();
	self:RemoveScrollFramePadding();

	if self.currentCategories then
		for index, category in ipairs(self.currentCategories) do
			self:AddCategory(category);
		end
	end

	self:SetPortraitToSpecIcon();
	self:SetupLayoutManagerDropdown();

	self:UpdateGroupBuffsTabState();
	self.GroupBuffFilter:Refresh();
end

local displayModeToCategories =
{
	["spells"] = { Enum.CooldownViewerCategory.Essential, Enum.CooldownViewerCategory.Utility, Enum.CooldownViewerCategory.EquipSlotEssential, Enum.CooldownViewerCategory.SpecAgnosticEssential, Enum.CooldownViewerCategory.HiddenActive },
	["auras"] = { Enum.CooldownViewerCategory.TrackedBuff, Enum.CooldownViewerCategory.TrackedBar, Enum.CooldownViewerCategory.EquipSlotTracked, Enum.CooldownViewerCategory.SpecAgnosticTracked, Enum.CooldownViewerCategory.HiddenPassive },
	["groupBuffs"] = {},
};

function CooldownViewerSettingsMixin:SetDisplayMode(displayMode)
	if displayMode == self.displayMode then
		return;
	end

	CooldownViewerSettingsEditAlert:Hide();
	GroupBuffFilterEditVisualAlert:Hide();

	self:CancelActiveDrag();

	self.displayMode = displayMode;

	for i, frame in ipairs(self.TabButtons) do
		frame:SetChecked(frame.displayMode == displayMode);
	end

	local isGroupBuffs = displayMode == "groupBuffs";
	self.CooldownScroll:SetShown(not isGroupBuffs);
	self.GroupBuffFilter:SetShown(isGroupBuffs);

	local categories = displayModeToCategories[displayMode];
	assertsafe(type(categories) == "table", "Add missing category data for displayMode: " .. tostring(displayMode)); -- Should never have an invalid category being used.
	self:SetCurrentCategories(categories);

	if isGroupBuffs then
		self.GroupBuffFilter:Refresh();
	end

	if InputUtil.IsGamepadUIEnabled() then
		self:ResetGamepadCursorLocation();
	end

	self:UpdateTabIndicators();
end

function CooldownViewerSettingsMixin:GetFirstGamepadItem()
	if self.displayMode == "groupBuffs" then
		return self.GroupBuffFilter:GetFirstItem();
	end

	for _, categoryDisplay in ipairs(self.displayedCategories) do
		if not categoryDisplay:IsCollapsed() then
			local item = categoryDisplay:GetFirstItem();
			if item then
				return item;
			end
		end
	end

	return nil;
end

function CooldownViewerSettingsMixin:FindItemForCooldownID(cooldownID)
	for _, categoryDisplay in ipairs(self.displayedCategories) do
		for item in categoryDisplay.itemPool:EnumerateActive() do
			if not item:IsEmptyCategory() and item:GetCooldownID() == cooldownID then
				return item;
			end
		end
	end

	return nil;
end

-- Resets the gamepad cursor to the first valid icon on the current tab.
function CooldownViewerSettingsMixin:ResetGamepadCursorLocation(item)
	SmartNavigation:RefreshButtonGroups(self);

	if SmartNavigation:GetActiveFrame() ~= self then
		return;
	end

	-- Items under a collapsed header or without a texture can't take focus.
	if not item or not item:IsVisible() or SmartNavigation_IsFrameIgnored(item) then
		item = self:GetFirstGamepadItem();
	end

	if item then
		-- Pooled items can reuse the current button; force the reselect so selection and tooltip refresh.
		local forceReselect = true;
		SmartNavigation:SelectButton(item, forceReselect);
	end
end

function CooldownViewerSettingsMixin:ClearDisplayCategories()
	self.categoryPool:ReleaseAll();
	self.previousCategory = nil;
	self.displayedCategories = {};
end

function CooldownViewerSettingsMixin:GetCategoryTemplate(category)
	if category:GetItemDisplayType() == "bar" then
		return "CooldownViewerSettingsBarCategoryTemplate";
	end

	return "CooldownViewerSettingsCategoryTemplate";
end

function CooldownViewerSettingsMixin:AddCategory(category)
	local categoryDisplay = self.categoryPool:Acquire(self:GetCategoryTemplate(category));
	categoryDisplay:Init(category);
	if self.previousCategory then
		categoryDisplay:SetPoint("TOPLEFT", self.previousCategory, "BOTTOMLEFT", 0, -18);
	else
		categoryDisplay:SetPoint("TOPLEFT", categoryDisplay:GetParent(), "TOPLEFT", 0, 0);
	end

	categoryDisplay:RefreshLayout();
	categoryDisplay:SetCollapsed(category:IsCollapsed());
	categoryDisplay:Show();

	self.previousCategory = categoryDisplay;
	table.insert(self.displayedCategories, categoryDisplay);
end

function CooldownViewerSettingsMixin:CheckAddScrollFramePadding()
	self:RemoveScrollFramePadding();

	local needsScrollPadding = self.previousCategory and self.CooldownScroll:GetVerticalScrollRange() > 0;

	if needsScrollPadding then
		if not self.scrollFramePadding then
			self.scrollFramePadding = CreateFrame("Frame", nil, self.CooldownScroll.Content);
			self.scrollFramePadding:SetHeight(18);
		end

		self.scrollFramePadding:ClearAllPoints();
		self.scrollFramePadding:SetPoint("TOPLEFT", self.previousCategory, "BOTTOMLEFT");
		self.scrollFramePadding:SetPoint("TOPRIGHT", self.previousCategory, "BOTTOMRIGHT");
	end

	if self.scrollFramePadding then
		self.scrollFramePadding:SetShown(needsScrollPadding);
	end
end

function CooldownViewerSettingsMixin:RemoveScrollFramePadding()
	if self.scrollFramePadding then
		self.scrollFramePadding:Hide();
	end
end

function CooldownViewerSettingsMixin:ApplyFilter()
	for categoryDisplay in self.categoryPool:EnumerateActive() do
		categoryDisplay:ApplyFilter();
	end

	if self.displayMode == "groupBuffs" then
		self.GroupBuffFilter:ApplyFilter(self.filterText or "");
	end
end

function CooldownViewerSettingsMixin:RefreshVisibleCategories()
	for categoryDisplay in self.categoryPool:EnumerateActive() do
		categoryDisplay:RefreshLayout();
		categoryDisplay:MarkDirty();
	end
end

function CooldownViewerSettingsMixin:GetValidAssignmentCategories(cooldownItem)
	local validAssignments = {};

	-- NOTE: The info here has the category already overridden to what it's currently assigned.
	-- To get the default/original category from the item use GetDefaultCategory.
	-- The approach here is to prevent options like "Move to Utility" from appearing if the CDItem
	-- is already in the Utility category.
	local info = self:GetDataProvider():GetCooldownInfoForID(cooldownItem:GetCooldownID());
	if self.currentCategories then
		for index, categoryObj in ipairs(self.currentCategories) do
			local category = categoryObj:GetCategory();
			if category ~= info.category and cooldownItem:CanCategoryBeTargetForSourceCategory(category, cooldownItem:GetDefaultCategory()) then
				table.insert(validAssignments, categoryObj);
			end
		end
	end

	return validAssignments;
end

function CooldownViewerSettingsMixin:SetFilterText(filterText)
	local lowerFilterText = filterText:lower();
	if self.filterText ~= lowerFilterText then
		self.filterText = lowerFilterText;
		self:ApplyFilter();
	end
end

function CooldownViewerSettingsMixin:GetFilterText()
	return self.filterText;
end

local cooldownIDToTextFilterEntries = {}; -- TODO: Might need to end up invalidating this cache at some point, especially with the addition of item slots.
local function GetCooldownTextFilterEntry(cooldownItem)
	local cooldownID = cooldownItem:GetCooldownID();
	if cooldownID then
		local entry = cooldownIDToTextFilterEntries[cooldownID];
		if not entry then
			local filterString = cooldownItem:BuildFilterString();
			if filterString then
				entry = { name = filterString:lower() };
			end

			cooldownIDToTextFilterEntries[cooldownID] = entry;
		end

		return entry;
	end

	return nil;
end

function CooldownViewerSettingsMixin:DoesCooldownMatchTextFilter(cooldownItem, textFilter)
	if textFilter and #textFilter > 1 then
		local filterEntry = GetCooldownTextFilterEntry(cooldownItem);
		if filterEntry then
			return string.find(filterEntry.name, textFilter, 1, true) ~= nil;
		end
	end

	return true;
end

function CooldownViewerSettingsMixin:ShowUIPanel(fromEditMode)
	if fromEditMode then
		EditModeManagerFrame:CheckHideAndLockEditMode();
	end

	ShowUIPanel(self);
end

function CooldownViewerSettingsMixin:TogglePanel()
	if self:IsVisible() then
		HideUIPanel(self);
	else
		self:ShowUIPanel();
	end
end

local function RunDataProviderCallbackThatRequiresSaveAndRefresh(settings, callback)
	callback();
	settings:SaveCurrentLayout();
	settings:RefreshLayout();
end

function CooldownViewerSettingsMixin:ResetCurrentToDefaults()
	RunDataProviderCallbackThatRequiresSaveAndRefresh(self, function() self:GetDataProvider():ResetCurrentToDefaults(); end);
end

function CooldownViewerSettingsMixin:UseDefaultLayout()
	RunDataProviderCallbackThatRequiresSaveAndRefresh(self, function() self:GetDataProvider():UseDefaultLayout(); end);
end

function CooldownViewerSettingsMixin:SetActiveLayoutByID(layoutID)
	RunDataProviderCallbackThatRequiresSaveAndRefresh(self, function() self:GetDataProvider():SetActiveLayoutByID(layoutID); end);
end

function CooldownViewerSettingsMixin:ResetToRestorePoint()
	RunDataProviderCallbackThatRequiresSaveAndRefresh(self, function() self:GetDataProvider():ResetToRestorePoint(); end);
end

function CooldownViewerSettingsMixin:SaveCurrentLayout()
	local layoutManager = self:GetLayoutManager();

	local savedSomething, isVerboseChange = layoutManager:SaveLayouts();

	-- If the user is actually editing layouts then we should create a restore point now, but
	-- if the settings frame is hidden, like with a rename dialog or a spec change, don't create
	-- a restore point since the user won't even expect a restore point to exist when they open
	-- the layout editing frame the next time.
	if self:IsShown() then
		layoutManager:CreateRestorePoint();
	end

	if savedSomething and isVerboseChange then
		UIErrorsFrame:AddExternalWarningMessage(COOLDOWN_VIEWER_SETTINGS_LAYOUT_SAVED_MESSAGE);
	end
end

function CooldownViewerSettingsMixin:CheckSaveCurrentLayout()
	local layoutManager = self:GetLayoutManager();
	if layoutManager:HasPendingChanges() then
		local activeLayout = layoutManager:GetActiveLayout();
		if activeLayout and CooldownManagerLayout_IsDefaultLayout(activeLayout) then
			-- This will show the rename dialog, but allow the new layout to be selected
			-- If the user doesn't complete the rename that's fine, the default layout will continue to have its default name.
			CooldownViewerLayoutDialog:ShowRenameLayoutDialog(CooldownManagerLayout_GetID(activeLayout), activeLayout);
			CooldownManagerLayout_SetIsDefault(activeLayout, false);
		end

		-- Always save layouts when selecting non-default layouts.
		self:SaveCurrentLayout();
	end
end

function CooldownViewerSettingsMixin:UpdateSaveButtonStates()
	self.UndoButton:SetEnabled(self:GetLayoutManager():CanUseRestorePoint());

	if self.gamepadFooter then
		self.gamepadFooter:Refresh();
	end
end

local statusCodeToText =
{
	[Enum.CooldownLayoutStatus.InvalidLayoutName] = COOLDOWN_VIEWER_SETTINGS_ERROR_INVALID_LAYOUT_NAME,
	[Enum.CooldownLayoutStatus.TooManyLayouts] = COOLDOWN_VIEWER_SETTINGS_ADD_ALERT_TOOLTIP_DISABLED_MAXED_LAYOUTS,
	[Enum.CooldownLayoutStatus.AttemptToModifyDefaultLayoutWouldCreateTooManyLayouts] = COOLDOWN_VIEWER_SETTINGS_ERROR_TOO_MANY_LAYOUTS_TO_AUTO_MAKE_NEW_LAYOUT,
	[Enum.CooldownLayoutStatus.TooManyAlerts] = COOLDOWN_VIEWER_SETTINGS_ADD_ALERT_TOOLTIP_DISABLED_TOO_MANY,
	[Enum.CooldownLayoutStatus.NoValidAlerts] = COOLDOWN_VIEWER_SETTINGS_ADD_ALERT_TOOLTIP_DISABLED_NO_VALID,
}

local actionCodeToText =
{
	[Enum.CooldownLayoutAction.ChangeOrder] = COOLDOWN_VIEWER_SETTINGS_ACTION_CHANGE_ORDER_INDEX,
	[Enum.CooldownLayoutAction.ChangeCategory] = COOLDOWN_VIEWER_SETTINGS_ACTION_CHANGE_CATEGORY,
	[Enum.CooldownLayoutAction.AddLayout] = COOLDOWN_VIEWER_SETTINGS_ACTION_ADD_LAYOUT,
	[Enum.CooldownLayoutAction.AddAlert] = COOLDOWN_VIEWER_SETTINGS_ACTION_ADD_ALERT,
}

function CooldownViewerSettingsMixin:GetActionStatusText(action, status, ...)
	local actionEntry = actionCodeToText[action];
	local statusEntry = statusCodeToText[status];
	if actionEntry and statusEntry then
		return actionEntry:format(statusEntry:format(...));
	end
end

function CooldownViewerSettingsMixin:CheckDisplayActionStatus(action, status, ...)
	if status ~= Enum.CooldownLayoutStatus.Success then
		ChatFrameUtil.DisplaySystemMessageInPrimary(self:GetActionStatusText(action, status, ...));
	end
end

function CooldownViewerSettingsMixin:ShowOptionsPanel(fromEditMode)
	if fromEditMode then
		EditModeManagerFrame:CheckHideAndLockEditMode();
	end

	Settings.OpenToCategory(Settings.ADVANCED_OPTIONS_CATEGORY_ID);
end

CooldownViewerSettingsSearchBoxMixin = {}

function CooldownViewerSettingsSearchBoxMixin:CooldownViewerSettingsSearch_OnTextChanged(_userChange)
	CooldownViewerSettings:SetFilterText(self:GetText());
end


CooldownViewerSettingsReorderMarkerMixin = {};

function CooldownViewerSettingsReorderMarkerMixin:SetHorizontal()
	self.Texture:SetAtlas("cdm-horizontal", true);
end

function CooldownViewerSettingsReorderMarkerMixin:SetVertical()
	self.Texture:SetAtlas("CDM-vertical", true);
end

function CooldownViewerSettingsReorderMarkerMixin:SetIsLegalTarget(isLegal)
	if isLegal then
		self.Texture:SetVertexColor(1, 1, 1);
	else
		self.Texture:SetVertexColor(ERROR_COLOR:GetRGB());
	end
end

CooldownViewerSettingsTabWithNewOptionMixin = CreateFromMixins(NewDefinitionsCheckerMixin);

function CooldownViewerSettingsTabWithNewOptionMixin:SetNewOptionAnchor()
	local newOptionFrame = self:GetNewOptionDisplay();
	if newOptionFrame then
		newOptionFrame:SetPoint("TOPRIGHT");
	end
end

CooldownViewerSettingsCategoryNewOptionMixin = CreateFromMixins(NewDefinitionsCheckerButtonMixin);

function CooldownViewerSettingsCategoryNewOptionMixin:SetNewOptionAnchor()
	local newOptionFrame = self:GetNewOptionDisplay();
	if newOptionFrame then
		newOptionFrame:ClearAllPoints();
		newOptionFrame:SetPoint("LEFT", self:GetTitleRegion(), "LEFT", self:GetTitleRegion():GetStringWidth() + 10, -2);
	end
end


CooldownViewerSettingsTabMixin = {};

function CooldownViewerSettingsTabMixin:IsForceDisabled()
	return self.isTabDisabled;
end

function CooldownViewerSettingsTabMixin:SetTooltipTextSetupFunction(fn)
	self.tooltipTextSetupFn = fn;
end

function CooldownViewerSettingsTabMixin:GetTooltipTextSetupFunction()
	return self.tooltipTextSetupFn;
end
