local _addonName, addonTable = ...;

local stubDebugger = {
	LogCooldown = function(...) end,
	LogCooldownItem = function(...) end,
	LogCooldownMessage = function(...) end,
	CheckDisplayCooldownState = function(...) end,
	CheckDisplayCooldownInfo = function(...) end,
};

function CDMDebugGetDebugger()
	return stubDebugger;
end

CooldownViewerConstants = {
	ITEM_USABLE_COLOR = CreateColor(1.0, 1.0, 1.0, 1.0);
	ITEM_NOT_ENOUGH_MANA_COLOR = CreateColor(0.5, 0.5, 1.0, 1.0);
	ITEM_NOT_USABLE_COLOR = CreateColor(0.4, 0.4, 0.4, 1.0);
	ITEM_NOT_IN_RANGE_COLOR = CreateColor(0.64, 0.15, 0.15, 1.0);

	ITEM_AURA_COLOR = CreateColor(1, 0.95, 0.57, 0.7);
	ITEM_COOLDOWN_COLOR = CreateColor(0, 0, 0, 0.7);
};

---------------------------------------------------------------------------------------------------
-- Some ways to generate fake data for edit mode if the character doesn't have enough spells to populate it.
local EditModeIconDataProvider = nil;

local function GetEditModeIcon(index)
	if not EditModeIconDataProvider then
		local spellIconsOnly = true;
		EditModeIconDataProvider = CreateAndInitFromMixin(IconDataProviderMixin, IconDataProviderExtraType.Spellbook, spellIconsOnly);
	end

	return EditModeIconDataProvider:GetIconByWrappedIndex(index);
end

local function GetEditModeDuration(index)
	return index * 5;
end

local function GetEditModeElapsedTime(index)
	-- Just to give the different items within a category different values.
	if index % 2 == 1 then
		return index * 4;
	end

	return index * 2;
end

---------------------------------------------------------------------------------------------------
-- Base Mixin for all Cooldown Viewer items.
CooldownViewerItemMixin = CreateFromMixins(CooldownViewerItemDataMixin, VisualAlertTargetMixin);

function CooldownViewerItemMixin:OnUpdate(_elapsed, timeNow)
	if self:ShouldTriggerAvailableAlert(timeNow) then
		self:TriggerAvailableAlert();
	end

	if self:ShouldTriggerPandemicAlert(timeNow) then
		self:TriggerPandemicAlert(timeNow);
	end

	self:CheckPandemicTimeDisplay(timeNow);

	if self:ShouldTriggerChargeGainedAlert(timeNow) then
		self:TriggerChargeGainedAlert();
	end
end

function CooldownViewerItemMixin:GetCooldownFrame()
	return self.Cooldown;
end

function CooldownViewerItemMixin:GetIconTexture()
	return self.Icon;
end

function CooldownViewerItemMixin:MarkDirty()
	self.needsFullRefresh = true;
end

function CooldownViewerItemMixin:IsDirty()
	return self.needsFullRefresh;
end

function CooldownViewerItemMixin:Clean()
	if self.needsFullRefresh then
		self.needsFullRefresh = false;
		self:RefreshData();
	end
end

function CooldownViewerItemMixin:OnLoad()
	self:RefreshActive();

	local cooldownFrame = self:GetCooldownFrame();
	if cooldownFrame and self.cooldownFont then
		cooldownFrame:SetCountdownFont(self.cooldownFont);
	end
end

function CooldownViewerItemMixin:SetViewerFrame(viewerFrame)
	self.viewerFrame = viewerFrame;
end

function CooldownViewerItemMixin:GetViewerFrame()
	return self.viewerFrame;
end

function CooldownViewerItemMixin:SetIsEditing(isEditing)
	self.isEditing = isEditing;
	self:UpdateShownState();
end

function CooldownViewerItemMixin:IsEditing()
	return self.isEditing;
end

function CooldownViewerItemMixin:SetEditModeData(index)
	self.editModeIndex = index;
	self:RefreshData();
end

function CooldownViewerItemMixin:HasEditModeData()
	return self.editModeIndex ~= nil;
end

function CooldownViewerItemMixin:ClearEditModeData()
	if not self:HasEditModeData() then
		return;
	end

	self.editModeIndex = nil;
	self:RefreshData();
end

function CooldownViewerItemMixin:OnCooldownViewerSpellOverrideUpdatedEvent(baseSpellID, overrideSpellID)
	-- Any time an override is added or removed the item needs to be synchronously updated so
	-- it correctly responds to unique events happening later in the frame. To reduce redunant work
	-- the whole RefreshData isn't done until a unique event is received.
	if baseSpellID ~= self:GetBaseSpellID() then
		return;
	end

	self:SetOverrideSpell(overrideSpellID);
	self:RefreshData();
end

function CooldownViewerItemMixin:OnSpellUpdateCooldownEvent(spellID, baseSpellID, spellCategory, startRecoveryCategory, itemID)
	if self:NeedsCooldownUpdate(spellID, baseSpellID, spellCategory, startRecoveryCategory, itemID) then
		self:RefreshData();
	elseif startRecoveryCategory == Constants.SpellCooldownConsts.GLOBAL_RECOVERY_CATEGORY then
		-- The GCD started but doesn't directly match this item's spell; only update cooldown timing.
		self:RefreshCooldownOnly();
	end
end

-- Default implementation for the lightweight GCD refresh path; derived mixins may override
-- with a more targeted subset of RefreshData to skip unnecessary work.
function CooldownViewerItemMixin:RefreshCooldownOnly()
	self:RefreshData();
end

function CooldownViewerItemMixin:OnSpellUpdateIconEvent()
	self:RefreshSpellTexture();
end

function CooldownViewerItemMixin:OnUnitAuraRemovedEvent()
	-- CDMDebugGetDebugger():LogCooldownItem(self, "OnUnitAuraRemovedEvent");

	if self:GetAuraSpellID() == self:GetLinkedSpell() then
		-- CDMDebugGetDebugger():LogCooldownItem(self, "OnUnitAuraRemovedEvent", "AuraSpell %s matches linked spell, clearing linked spell.", tostring(self:GetAuraSpellID()));
		self:SetLinkedSpell(nil);
	end

	self:ClearAuraInstanceInfo();
	self:RefreshData();
end

function CooldownViewerItemMixin:OnUnitAuraUpdatedEvent()
	-- CDMDebugGetDebugger():LogCooldownItem(self, "OnUnitAuraUpdatedEvent");
	self:RefreshData();

	-- Because active state may not have changed it's still required to check for pandemic time updates.
	self:CheckSetPandemicAlertTriggerTime();
end

function CooldownViewerItemMixin:OnUnitAuraAddedEvent(unitAuraUpdateInfo)
	-- If an aura was added and its spell matches the base, override, or a linked spell then the item needs to be refreshed.
	for _, aura in ipairs(unitAuraUpdateInfo.addedAuras) do
		if self:NeedsAddedAuraUpdate(aura) then
			-- CDMDebugGetDebugger():LogCooldownItem(self, "OnUnitAuraAddedEvent");
			self:RefreshData();
			break;
		end
	end
end

function CooldownViewerItemMixin:GetPreferredTotemSlotInfo()
	if self.preferredTotemUpdateSlot then
		local totems = self:GetCurrentPlayerTotemCache();
		local preferredTotemInfo = totems[self.preferredTotemUpdateSlot];
		if preferredTotemInfo and preferredTotemInfo.spellID == self:GetSpellID() then
			return preferredTotemInfo;
		end
	end
end

function CooldownViewerItemMixin:RefreshTotemData()
	local previousTotemSlot = self:GetTotemSlot();
	self:ClearTotemData();

	local preferredTotemInfo = self:GetPreferredTotemSlotInfo();
	if preferredTotemInfo then
		self:SetTotemData(preferredTotemInfo);
	else
		local totems = self:GetCurrentPlayerTotemCache();
		for slot, totemInfo in pairs(totems) do
			if self:NeedsTotemUpdate(previousTotemSlot, slot, totemInfo.spellID) then
				self:SetTotemData(totemInfo);
				return;
			end
		end
	end
end

function CooldownViewerItemMixin:OnPlayerTotemUpdateEvent(slot, spellID)
	if self:NeedsTotemUpdate(self:GetTotemSlot(), slot, spellID) then
		self.preferredTotemUpdateSlot = slot;
		self:RefreshData();
	end
end

function CooldownViewerItemMixin:OnBagUpdateCooldownEvent()
	if self:IsItem() then
		self:RefreshData();
	end
end

function CooldownViewerItemMixin:GetFallbackSpellTexture()
	if self:HasEditModeData() then
		return GetEditModeIcon(self.editModeIndex);
	end

	return nil;
end

function CooldownViewerItemMixin:RefreshActive()
	self:SetIsActive(self:ShouldBeActive());
end

function CooldownViewerItemMixin:RefreshSpellTexture()
	local spellTexture = self:GetSpellTexture();
	self:GetIconTexture():SetTexture(spellTexture);
end

function CooldownViewerItemMixin:OnAuraInstanceInfoSet(_auraSpellID, auraInstanceID)
	if self.viewerFrame then
		self.viewerFrame:RegisterAuraInstanceIDItemFrame(auraInstanceID, self);
	end
	self:RefreshTargetUpdateRegistration();
end

function CooldownViewerItemMixin:OnAuraInstanceInfoCleared(_auraSpellID, auraInstanceID)
	if self.viewerFrame then
		self.viewerFrame:UnregisterAuraInstanceIDItemFrame(auraInstanceID, self);
	end
	self:RefreshTargetUpdateRegistration();
end

function CooldownViewerItemMixin:RefreshIconBorder()
	if self.DebuffBorder then
		self.DebuffBorder:UpdateFromAuraData(self:GetAuraDataCached());
	end
end

function CooldownViewerItemMixin:UpdateTooltip()
	if GameTooltip:IsOwned(self) then
		self:RefreshTooltip();
	end
end

function CooldownViewerItemMixin:SetHideWhenInactive(hideWhenInactive)
	self.hideWhenInactive = hideWhenInactive;
	self:UpdateShownState();
end

function CooldownViewerItemMixin:ShouldBeShown()
	if self:GetCooldownID() then
		if not self.allowHideWhenInactive then
			return true;
		end

		if not self.hideWhenInactive then
			return true;
		end

		if self:IsActive() then
			return true;
		end

		if CooldownViewerSettings:IsVisible() then
			return true;
		end
	end

	if self:IsEditing() then
		return true;
	end

	return false;
end

function CooldownViewerItemMixin:UpdateShownState()
	local shouldBeShown = self:ShouldBeShown();
	self:SetShown(shouldBeShown);
end

function CooldownViewerItemMixin:SetTimerShown(shownSetting)
	local cooldownFrame = self:GetCooldownFrame();
	if cooldownFrame then
		cooldownFrame:SetHideCountdownNumbers(not shownSetting);
	end
end

function CooldownViewerItemMixin:SetTooltipsShown(shownSetting)
	self:SetMouseClickEnabled(false);
	self:SetMouseMotionEnabled(shownSetting);
end

function CooldownViewerItemMixin:IsTimerShown()
	local cooldownFrame = self:GetCooldownFrame();
	if cooldownFrame then
		return not cooldownFrame:GetHideCountdownNumbers();
	end
	return false;
end

function CooldownViewerItemMixin:ShouldBeActive()
	return self.cooldownID ~= nil;
end

function CooldownViewerItemMixin:OnActiveStateChanged()
	self:UpdateShownState();
end

function CooldownViewerItemMixin:SetIsActive(active)
	if active ~= self.isActive or self.isActiveSpell ~= self:GetSpellID() then

		self.isActive = active;
		self.isActiveSpell = self:GetSpellID();
		self:OnActiveStateChanged();
	end
end

function CooldownViewerItemMixin:IsActive()
	return self.isActive;
end

function CooldownViewerItemMixin:NeedsCooldownUpdate(spellID, baseSpellID, spellCategory, startRecoveryCategory, itemID)
	-- If this item refers to a category of cooldowns it's probably an item and needs to update some internal data in addition to doing its refresh
	if self:UpdateFromSpellCategory(spellID, baseSpellID, spellCategory, itemID) then
		return true;
	end

	-- A nil spellID indicates all cooldowns should be updated.
	if spellID == nil then
		return true;
	end

	local itemBaseSpellID = self:GetBaseSpellID();

	-- Depending on the order of overrides being applied and removed, the item may already have a
	-- different override spell than the spell being updated. But if the base spell is the same, the
	-- item should still respond to the event.
	if spellID == itemBaseSpellID or baseSpellID == itemBaseSpellID then
		return true;
	end

	if spellID == self:GetSpellID() then
		return true;
	end

	-- In rare cases, some spells remove their override before the Update Cooldown Event is sent.
	-- When this happens the event doesn't correctly reference the base spell, so this logic
	-- compensates for that to ensure the event causes a refresh.
	local cooldownInfo = self:GetCooldownInfo();
	if cooldownInfo and spellID == cooldownInfo.previousOverrideSpellID then
		return true;
	end

	return false;
end

function CooldownViewerItemMixin:NeedsAddedAuraUpdate(auraInfo)
	if auraInfo.sourceUnit ~= "player" then
		return false;
	end

	local spellID = auraInfo.spellId;
	if self:UpdateLinkedSpell(spellID) then
		-- CDMDebugGetDebugger():LogCooldownItem(self, "NeedsAddedAuraUpdate", "Linked spell was updated to %s, refreshing item.", tostring(self:GetLinkedSpell()));
		return true;
	end

	if spellID == self:GetSpellID() then
		return true;
	end

	return false;
end

function CooldownViewerItemMixin:NeedsTotemUpdate(previousTotemSlot, slot, spellID)
	if self:UpdateLinkedSpell(spellID) then
		-- CDMDebugGetDebugger():LogCooldownItem(self, "NeedsTotemUpdate", "Linked spell was updated to %s, refreshing item.", tostring(self:GetLinkedSpell()));
		return true;
	end

	if spellID == self:GetSpellID() then
		return true;
	end

	-- If a totem is destroyed the totem's spellID may already be set to 0, in which case
	-- it's necessary to use the slot to determine if the update is needed.
	if spellID == 0 and slot and previousTotemSlot == slot then
		return true;
	end

	return false;
end

function CooldownViewerItemMixin:OnCooldownIDSet()
	CooldownViewerItemDataMixin.OnCooldownIDSet(self);
	self:RefreshAlerts();
end

function CooldownViewerItemMixin:ResetCooldownData()
	CooldownViewerItemDataMixin.ResetCooldownData(self);

	self.alertsByEvent = {};
	self.allowAvailableAlert = nil;
	self.availableAlertTriggerTime = nil;
	self.pandemicAlertTriggerTime = nil;
	self.pandemicStartTime = nil;
	self.pandemicEndTime = nil;
	self.isActive = nil;

	self:RefreshOnUpdateRegistration();
end

function CooldownViewerItemMixin:RefreshAlerts()
	self.alertsByEvent = {};
	local layoutManager = CooldownViewerSettings:GetLayoutManager();
	if layoutManager then
		local alerts = layoutManager:GetAlerts(self:GetCooldownID());
		if alerts then
			for _, alert in ipairs(alerts) do
				local event = CooldownViewerAlert_GetEvent(alert);
				if not self.alertsByEvent[event] then
					self.alertsByEvent[event] = {};
				end
				table.insert(self.alertsByEvent[event], alert);
			end
		end
	end
	self:RefreshOnUpdateRegistration();
end

function CooldownViewerItemMixin:NeedsOnUpdateRegistration()
	return self.pandemicAlertTriggerTime or (self.alertsByEvent and next(self.alertsByEvent));
end

function CooldownViewerItemMixin:RefreshOnUpdateRegistration()
	if self.viewerFrame then
		if self:NeedsOnUpdateRegistration() then
			self.viewerFrame:RegisterItemFrameForOnUpdate(self);
		else
			self.viewerFrame:UnregisterItemFrameForOnUpdate(self);
		end
	end
end

function CooldownViewerItemMixin:NeedsTargetUpdateRegistration()
	return self:GetCooldownID() ~= nil and self.needsRangeCheck == true or self:GetAuraDataUnit() == "target";
end

function CooldownViewerItemMixin:RefreshTargetUpdateRegistration()
	if self.viewerFrame then
		if self:NeedsTargetUpdateRegistration() then
			self.viewerFrame:RegisterItemFrameForTargetUpdate(self);
		else
			self.viewerFrame:UnregisterItemFrameForTargetUpdate(self);
		end
	end
end

function CooldownViewerItemMixin:TriggerAlertEvent(event)
	if self.alertsByEvent then
		local alerts = self.alertsByEvent[event];
		if alerts then
			local name = self:GetNameText();
			local soundSubType = "Gameplay SFX";
			for _, alert in ipairs(alerts) do
				CooldownViewerAlert_PlayAlert(self, name, alert, soundSubType);
			end
		end
	end
end

function CooldownViewerItemMixin:ShouldTriggerAvailableAlert(timeNow)
	return self.allowAvailableAlert and self.availableAlertTriggerTime and timeNow >= self.availableAlertTriggerTime;
end

function CooldownViewerItemMixin:TriggerAvailableAlert()
	self:TriggerAlertEvent(Enum.CooldownViewerAlertEventType.Available);

	-- Need to refresh the entire button state after the cooldown finishes, this is what simulates the client sending
	-- a final SPELL_UPDATE_COOLDOWN event which is required to update the icon in case it was tracking buffs.
	self:RefreshData();

	-- Since we just triggered the alert, prevent this from being triggered again immediately
	self.allowAvailableAlert = nil;
	self.availableAlertTriggerTime = nil;
end

local function GetBestPandemicStartTime(timeNow, proposedStartTime)
	if ApproximatelyEqual(proposedStartTime, timeNow) then
		return timeNow;
	end

	return proposedStartTime;
end

function CooldownViewerItemMixin:CheckSetPandemicAlertTriggerTime(auraData, timeNow)
	if self:IsItem() or not self:CanUseAuraForDisplay() then
		return false;
	end

	auraData = auraData or self:GetAuraDataCached();
	timeNow = timeNow or GetTime();
	local isActive = auraData and (auraData.expirationTime > timeNow);
	if isActive and self:CanTriggerAlertType(Enum.CooldownViewerAlertEventType.PandemicTime) then
		local carriedOverDuration = C_UnitAuras.GetRefreshCarryOverDuration(self:GetAuraDataUnit(), auraData.auraInstanceID, self:GetSpellID()) or 0;
		local allowPandemicAlert = carriedOverDuration > 0;

		if allowPandemicAlert then
			self:SetPandemicAlertTriggerTime(timeNow, GetBestPandemicStartTime(timeNow, auraData.expirationTime - carriedOverDuration), auraData.expirationTime);
		end

		-- CDMDebugGetDebugger():LogCooldownItem(self, "CheckSetPandemicAlertTriggerTime", "Spell[%d], AuraSpell[%d] Duration[%.2f] AStart[%.2f]: PEnd[%.2f] - PStart[%.2f] = Carry[%.2f], NextAllowedAlert[%.2f]", self:GetSpellID(), auraData.spellId, auraData.duration, auraData.expirationTime - auraData.duration, auraData.expirationTime, auraData.expirationTime - carriedOverDuration, carriedOverDuration, (self.nextAvailableTimeToPlayPandemicAlert or 0));
		-- CDMDebugGetDebugger():LogCooldownItem(self, "CheckSetPandemicAlertTriggerTime", "Callstack:\n%s", debugstack());

		return allowPandemicAlert;
	end

	return false;
end

function CooldownViewerItemMixin:SetPandemicAlertTriggerTime(timeNow, pandemicStartTime, pandemicEndTime)
	self.pandemicAlertTriggerTime = pandemicStartTime;
	self.pandemicStartTime = pandemicStartTime;
	self.pandemicEndTime = pandemicEndTime;

	self:CheckPandemicTimeDisplay(timeNow);
	self:RefreshOnUpdateRegistration();
end

function CooldownViewerItemMixin:GetPandemicAlertTriggerTime()
	return self.pandemicAlertTriggerTime;
end

function CooldownViewerItemMixin:ShouldTriggerPandemicAlert(timeNow)
	return self.pandemicAlertTriggerTime and timeNow >= self.pandemicAlertTriggerTime and (not self.nextAvailableTimeToPlayPandemicAlert or timeNow >= self.nextAvailableTimeToPlayPandemicAlert);
end

function CooldownViewerItemMixin:TriggerPandemicAlert()
	assertsafe(self.pandemicEndTime, "PandemicTime alert should not be triggered unless the CDItem [%d] has a valid pandemic end time.", (self:GetCooldownID() or 0));
	self.pandemicAlertTriggerTime = nil; -- Just clear the alert state once it plays
	self.nextAvailableTimeToPlayPandemicAlert = self.pandemicEndTime; -- Prevent the alert from playing again for this instance in case target changes
	self:TriggerAlertEvent(Enum.CooldownViewerAlertEventType.PandemicTime);

	-- NOTE: No need to refresh anything after the alert fires because the visual state of the button should remain in pandemic until the aura is removed.
	-- CDMDebugGetDebugger():LogCooldown(self:GetSpellID(), "TriggerPandemicAlert", "Displaying pandemic state for %s", self:GetNameText());
end

function CooldownViewerItemMixin:CheckPandemicTimeDisplay(timeNow)
	if self:IsInPandemicTime(timeNow) then
		self:ShowPandemicStateFrame();
	else
		self:HidePandemicStateFrame();
	end
end

function CooldownViewerItemMixin:ShowPandemicStateFrame()
	if not self.PandemicIcon then
		self.PandemicIcon = self:GetViewerFrame():SetupPandemicStateFrameForItem(self);
	end

	self.PandemicIcon:Show();
end

function CooldownViewerItemMixin:HidePandemicStateFrame()
	if self.PandemicIcon then
		self:GetViewerFrame():HidePandemicStateFrame(self.PandemicIcon);
		self.PandemicIcon = nil;

		-- CDMDebugGetDebugger():LogCooldownItem(self, "HidePandemicStateFrame", "Hiding pandemic frame callstack:\n%s", debugstack());
	end
	self:RefreshOnUpdateRegistration();
end

function CooldownViewerItemMixin:IsInPandemicTime(timeNow)
	return self.pandemicStartTime and timeNow >= self.pandemicStartTime and timeNow <= self.pandemicEndTime;
end

function CooldownViewerItemMixin:AddChargeGainedAlertTime(predictedChargeCount, predictedChargeGainTime)
	local chargeTimes = GetOrCreateTableEntry(self, "chargeGainedAlertTimes", {});
	chargeTimes[predictedChargeCount] = predictedChargeGainTime;
end

function CooldownViewerItemMixin:ShouldTriggerChargeGainedAlert(timeNow)
	if self.chargeGainedAlertTimes then
		for predictedChargeCount, predictedChargeTime in pairs(self.chargeGainedAlertTimes) do
			if timeNow >= predictedChargeTime then
				self.chargeGainedAlertTimes[predictedChargeCount] = nil;
				return true;
			end
		end
	end
end

function CooldownViewerItemMixin:TriggerChargeGainedAlert()
	self:TriggerAlertEvent(Enum.CooldownViewerAlertEventType.ChargeGained);
end

function CooldownViewerItemMixin:TriggerAuraAppliedAlert()
	self:TriggerAlertEvent(Enum.CooldownViewerAlertEventType.OnAuraApplied);
end

function CooldownViewerItemMixin:TriggerAuraRemovedAlert()
	self:TriggerAlertEvent(Enum.CooldownViewerAlertEventType.OnAuraRemoved);
end

function CooldownViewerItemMixin:OnNewTarget()
	-- This is the first thing that should happen when handling a target switch
	-- Clear out all state data that was built while a previous target existed.
	self:SetIsActive(false); -- Force the frame back to an inactive state so that the pending update can re-run the refresh logic.
	-- CDMDebugGetDebugger():LogCooldownItem(self, "OnNewTarget", "Linked spell was %s, but clearing it for new target to force update.", tostring(self:GetLinkedSpell()));
	self:SetLinkedSpell(nil);
	self:SetPandemicAlertTriggerTime(GetTime(), nil, nil);
end

function CooldownViewerItemMixin:IsUsingVisualDataSource_Spell()
	return self.wasSetFromCharges or self.wasSetFromCooldown or self.wasSetFromAura;
end

function CooldownViewerItemMixin:IsUsingVisualDataSource_Any()
	return self:IsUsingVisualDataSource_Spell() or self.wasSetFromItem or self.wasSetFromEditMode;
end

function CooldownViewerItemMixin:ClearVisualDataSource()
	self.wasSetFromCharges = false;
	self.wasSetFromCooldown = false;
	self.wasSetFromAura = false;
	self.wasSetFromItem = false;
	self.wasSetFromEditMode = false;
end

function CooldownViewerItemMixin:AddVisualDataSource_Charges()
	self.wasSetFromCharges = true;
end

function CooldownViewerItemMixin:HasVisualDataSource_Charges()
	return self.wasSetFromCharges;
end

function CooldownViewerItemMixin:AddVisualDataSource_Cooldown()
	self.wasSetFromCooldown = true;
end

function CooldownViewerItemMixin:AddVisualDataSource_Aura()
	self.wasSetFromAura = true;
end

function CooldownViewerItemMixin:AddVisualDataSource_Item()
	self.wasSetFromItem = true;
end

function CooldownViewerItemMixin:HasVisualDataSource_Item()
	return self.wasSetFromItem;
end

function CooldownViewerItemMixin:AddVisualDataSource_EditMode()
	assertsafe(not self:IsUsingVisualDataSource_Spell(), "Cooldown %s shouldn't use edit mode when it was already set from a spell", tostring(self:GetCooldownID()));
	self.wasSetFromEditMode = true;
end

---------------------------------------------------------------------------------------------------
-- Base Mixin for Essential and Utility cooldown items.
CooldownViewerCooldownItemMixin = CreateFromMixins(CooldownViewerItemMixin);

function CooldownViewerCooldownItemMixin:IsActivelyCast()
	-- This indicates that the spell related to the cooldown item can be cast by the player and isn't a proc.
	return true;
end

function CooldownViewerCooldownItemMixin:IsOnCooldown()
	return self.isOnActualCooldown and not self:IsExpired();
end

function CooldownViewerCooldownItemMixin:GetChargeCountFrame()
	return self.ChargeCount;
end

function CooldownViewerCooldownItemMixin:GetCooldownFlashFrame()
	return self.CooldownFlash;
end

function CooldownViewerCooldownItemMixin:GetOutOfRangeTexture()
	return self.OutOfRange;
end

function CooldownViewerCooldownItemMixin:OnLoad()
	CooldownViewerItemMixin.OnLoad(self);

	self:GetCooldownFrame():SetScript("OnCooldownDone", GenerateClosure(self.OnCooldownDone, self));
end

function CooldownViewerCooldownItemMixin:OnEvent(event, ...)
	if event == "ITEM_LOCK_CHANGED" or event == "ITEM_PUSH" then
		self:ClearCachedItemLocation();
	end
end

function CooldownViewerCooldownItemMixin:OnCooldownIDSet()
	CooldownViewerItemMixin.OnCooldownIDSet(self);

	self:RefreshOverlayGlow();

	local baseSpellID = self:GetBaseSpellID();
	self.needsRangeCheck = baseSpellID and C_Spell.SpellHasRange(baseSpellID);
	if self.needsRangeCheck then
		self.rangeCheckSpellID = baseSpellID;
		C_Spell.EnableSpellRangeCheck(self.rangeCheckSpellID, true);
		self.spellOutOfRange = C_Spell.IsSpellInRange(self.rangeCheckSpellID) == false;
		self:RefreshIconColor();
	end

	if self:IsBagItem() then
		self:RegisterEvent("ITEM_LOCK_CHANGED");
		self:RegisterEvent("ITEM_PUSH");
	end

	self:RefreshTargetUpdateRegistration();
end

function CooldownViewerCooldownItemMixin:ResetCooldownData()
	CooldownViewerItemMixin.ResetCooldownData(self);

	self.previousCooldownChargesCount = nil;
	self.cooldownChargesCount = nil;
	self.cooldownChargesShown = nil;
	self.preferredTotemUpdateSlot = nil;
	self.cachedSpellChargeInfo = nil;
	self.cachedChargeSource = nil;
	self.cachedSpellCastCount = nil;

	if self.needsRangeCheck then
		C_Spell.EnableSpellRangeCheck(self.rangeCheckSpellID, false);
		self.rangeCheckSpellID = nil;
		self.spellOutOfRange = nil;
		self.needsRangeCheck = nil;
	end

	if self:IsBagItem() then
		self:UnregisterEvent("ITEM_LOCK_CHANGED");
		self:UnregisterEvent("ITEM_PUSH");
	end

	self:RefreshTargetUpdateRegistration();
end

function CooldownViewerCooldownItemMixin:OnCooldownDone()
	-- No external event is dispatched when a totem finishes, but if the totem duration was shorter
	-- than the spell's cooldown, the item should immediately start displaying the cooldown.
	local totemData = self:GetTotemData();
	if totemData and totemData.expirationTime < GetTime() then
		self:ClearTotemData();
		self:RefreshData();
	else
		self:RefreshIconDesaturation();
		self:RefreshOverlayGlow();
	end

	-- CDMDebugGetDebugger():CheckDisplayCooldownState("OnCooldownDone", self);
end

function CooldownViewerCooldownItemMixin:OnSpellActivationOverlayGlowShowEvent(spellID)
	if not self:NeedSpellActivationUpdate(spellID) then
		return;
	end

	local showStateFromEvent = true;
	self:RefreshOverlayGlow(showStateFromEvent);
end

function CooldownViewerCooldownItemMixin:OnSpellActivationOverlayGlowHideEvent(spellID)
	if not self:NeedSpellActivationUpdate(spellID) then
		return;
	end

	local hideStateFromEvent = false;
	self:RefreshOverlayGlow(hideStateFromEvent);
end

function CooldownViewerCooldownItemMixin:OnSpellUpdateChargesEvent()
	if self:RefreshSpellChargeInfo() then
		self:RefreshCooldownOnly();
	end
end

function CooldownViewerCooldownItemMixin:OnSpellUpdateUsesEvent(spellID, baseSpellID)
	-- CDMDebugGetDebugger():LogCooldownItem(self, "OnSpellUpdateUsesEvent");
	if not self:NeedSpellUseUpdate(spellID, baseSpellID) then
		return;
	end

	self:RefreshSpellChargeInfo();
end

function CooldownViewerCooldownItemMixin:OnSpellUpdateUsableEvent()
	self:RefreshIconColor();
end

function CooldownViewerCooldownItemMixin:OnSpellRangeCheckUpdateEvent(spellID, inRange, checksRange)
	if not self:NeedsSpellRangeUpdate(spellID) then
		return;
	end

	self.spellOutOfRange = checksRange == true and inRange == false;
	self:RefreshIconColor();
end

function CooldownViewerCooldownItemMixin:NeedSpellActivationUpdate(spellID)
	if spellID == self:GetSpellID() then
		return true;
	end

	return false;
end

function CooldownViewerCooldownItemMixin:NeedSpellUseUpdate(spellID, baseSpellID)
	if spellID == self:GetSpellID() then
		return true;
	end

	if baseSpellID and baseSpellID == self:GetBaseSpellID() then
		return true;
	end

	return false;
end

function CooldownViewerCooldownItemMixin:NeedsSpellRangeUpdate(spellID)
	if spellID == self.rangeCheckSpellID then
		return true;
	end

	return false;
end

function CooldownViewerCooldownItemMixin:CheckCacheCooldownValuesFromAura(timeNow)
	self:RefreshTotemData();

	-- If the spell results in a self buff, give those values precedence over the spell's cooldown until the buff is gone.
	if self:CanUseAuraForDisplay() then
		local totemData = self:GetTotemData();
		if totemData then
			self:AddVisualDataSource_Aura();
			self.cooldownEnabled = true;
			self.cooldownStartTime = totemData.expirationTime - totemData.duration;
			self.cooldownDuration = totemData.duration;
			self.cooldownModRate = totemData.modRate;
			self.cooldownSwipeColor = CooldownViewerConstants.ITEM_AURA_COLOR;
			self.cooldownDesaturated = false;
			self.cooldownShowDrawEdge = false;
			self.cooldownShowSwipe = true;
			self.cooldownUseAuraDisplayTime = true;
			self.cooldownPlayFlash = false;
			self.cooldownPaused = false;
			return; -- Early return because totems take precedence and we can avoid aura lookup
		end

		local auraData = self:GetAuraDataCached();
		if auraData then
			-- NOTE: Auras are in a priority class where we want to show their cooldown info, but keep the charge count display, but not the charge cooldown display.
			-- This is why auras don't check to see if HasVisualDataSource_Charges is true, but it means that the charge radial swipe will not display.
			self:AddVisualDataSource_Aura();
			self.cooldownEnabled = true;
			self.cooldownStartTime = auraData.expirationTime - auraData.duration;
			self.cooldownDuration = auraData.duration;
			self.cooldownModRate = auraData.timeMod;
			self.cooldownSwipeColor = CooldownViewerConstants.ITEM_AURA_COLOR;
			self.cooldownShowDrawEdge = false;
			self.cooldownShowSwipe = true;
			self.cooldownUseAuraDisplayTime = true;
			self.cooldownPlayFlash = false;
			self.cooldownPaused = false;

			-- This may have already been set by CheckCacheCooldownValuesFromSpellCooldown
			if not self:IsActivelyCast() or self:GetAuraDataUnit() == "player" then
				self.cooldownDesaturated = false;
			end

			self:CheckSetPandemicAlertTriggerTime(auraData, timeNow);
		end
	end
end

function CooldownViewerCooldownItemMixin:CheckCacheCooldownValuesFromCharges(timeNow)
	local spellChargeInfo = self.cachedSpellChargeInfo;
	local displayChargeCooldown = spellChargeInfo and (spellChargeInfo.cooldownStartTime or 0) > 0 and (spellChargeInfo.currentCharges or 0) > 0;

	-- If the spell has multiple charges, give those values precedence over the spell's cooldown until the charges are spent.
	if displayChargeCooldown then
		self:AddVisualDataSource_Charges();
		self.cooldownEnabled = true;
		self.cooldownStartTime = spellChargeInfo.cooldownStartTime;
		self.cooldownDuration = spellChargeInfo.cooldownDuration;
		self.cooldownModRate = spellChargeInfo.chargeModRate;
		self.cooldownSwipeColor = CooldownViewerConstants.ITEM_COOLDOWN_COLOR;
		self.cooldownDesaturated = false;
		self.cooldownShowDrawEdge = true;
		self.cooldownShowSwipe = false;
		self.cooldownUseAuraDisplayTime = false;
		self.cooldownPlayFlash = true;
		self.cooldownPaused = false;

		if spellChargeInfo.cooldownStartTime > 0 and spellChargeInfo.cooldownDuration > 0 and spellChargeInfo.currentCharges < spellChargeInfo.maxCharges then
			local predictedChargeGainTime = spellChargeInfo.cooldownStartTime + spellChargeInfo.cooldownDuration;
			if predictedChargeGainTime > timeNow then
				self:AddChargeGainedAlertTime(spellChargeInfo.currentCharges + 1, predictedChargeGainTime);
			end
		end
	end
end

-- Not exposed, but this is  but needed to check durations for cooldowns to see if an available alert would be allowed.
local MIN_GLOBAL_RECOVERY_TIME = 0.75;

local function CheckAllowOnCooldownGeneric(dataCache, cacheKey, cdItem, duration)
	-- NOTE: This was written specifically for spells but is shared to cache item cooldowns as well.
	-- The "was on GCD" check tries to account for spells that cooldown on specific events like Ancestral Swiftness which enter a state
	-- where they cannot be cast but are not on cooldown until the aura they apply is consumed. Once that aura is consumed they go from
	-- not on GCD -> on regular CD and need to be considered as "on GCD" in that state so that the On Cooldown alert can properly be triggered.
	-- TODO: This likely needs a special case built into the code to check for this info rather than just comparing durations.
	local wasOnGCD = dataCache[cacheKey];
	dataCache[cacheKey] = cdItem.isOnGCD or (duration and duration < MIN_GLOBAL_RECOVERY_TIME);

	local allowOnCooldownAlert = wasOnGCD and not cdItem.isOnGCD and duration > (cdItem.cooldownDuration or 0) and duration > 0;
	return allowOnCooldownAlert;
end

local wasOnGCDLookup = {};
local function CheckAllowOnCooldown(cdItem, spellID, spellCooldownInfo)
	return CheckAllowOnCooldownGeneric(wasOnGCDLookup, spellID, cdItem, spellCooldownInfo.duration);
end

local wasOnGCDItemLookup = {};
local function CheckAllowOnCooldownItem(cdItem, equipSlot, duration)
	return CheckAllowOnCooldownGeneric(wasOnGCDItemLookup, equipSlot, cdItem, duration);
end

local suppressedCooldownCategories = {
	[1141] = true, -- Item burst cooldown category
};

function CooldownViewerCooldownItemMixin:ShouldDisplaySpellCooldown(spellCooldownInfo)
	if not spellCooldownInfo then
		return false;
	end

	if spellCooldownInfo.activeCategory and suppressedCooldownCategories[spellCooldownInfo.activeCategory] then
		return false;
	end

	if spellCooldownInfo.isOnGCD and self:GetEquipSlot() then
		return false;
	end

	return true;
end

function CooldownViewerCooldownItemMixin:CheckCacheCooldownValuesFromSpellCooldown(timeNow)
	if not self:HasVisualDataSource_Charges() then
		-- NOTE: In the case of spell category cooldowns, the spellID may not be meaningful because it's a cover spell, or has no associated cooldown.
		local spellCooldownInfo, spellID = self:GetSpellCooldownInfo();

		if self:ShouldDisplaySpellCooldown(spellCooldownInfo) then
			-- CDMDebugGetDebugger():CheckDisplayCooldownInfo("CheckCacheCooldownValuesFromSpellCooldown", spellID, spellCooldownInfo);

			local endTime = spellCooldownInfo.startTime + spellCooldownInfo.duration;
			self.cooldownIsActive = endTime > timeNow;
			self.isOnGCD = spellCooldownInfo.isOnGCD;
			self.cooldownEnabled = spellCooldownInfo.isEnabled;

			if self.cooldownIsActive and self.cooldownEnabled then
				self:AddVisualDataSource_Cooldown();
			end

			self.isOnActualCooldown = not self.isOnGCD and self.cooldownIsActive;
			self.allowOnCooldownAlert = CheckAllowOnCooldown(self, spellID, spellCooldownInfo);
			self.allowAvailableAlert = self.allowAvailableAlert or (not self.isOnGCD and spellCooldownInfo.duration > MIN_GLOBAL_RECOVERY_TIME and self.cooldownEnabled);
			self.availableAlertTriggerTime = self.allowAvailableAlert and endTime or nil;
			self.cooldownStartTime = spellCooldownInfo.startTime;
			self.cooldownDuration = spellCooldownInfo.duration;
			self.cooldownModRate = spellCooldownInfo.modRate;
			self.cooldownSwipeColor = CooldownViewerConstants.ITEM_COOLDOWN_COLOR;
			self.cooldownShowDrawEdge = false;
			self.cooldownShowSwipe = true;
			self.cooldownUseAuraDisplayTime = false;
			self.cooldownPaused = false;
			self.cooldownDesaturated = self.isOnActualCooldown;
			self.cooldownPlayFlash = self.isOnActualCooldown;

			-- CDMDebugGetDebugger():LogCooldownItem(self, "CheckCacheCooldownValuesFromSpellCooldown:ItemData", "Start: %.2f, Duration: %.2f, active: %s", self.cooldownStartTime, self.cooldownDuration, tostring(self.cooldownIsActive));
		end
	end
end

function CooldownViewerCooldownItemMixin:CheckCacheCooldownValuesFromEquippedItem(timeNow)
	if not self:IsUsingVisualDataSource_Any() then
		local equipSlot = self:GetEquipSlot();
		if equipSlot then
			local startTime, duration, enable, isOnGCD = GetInventoryItemCooldown("player", equipSlot);
			local endTime = startTime + duration;
			self.cooldownIsActive = endTime > timeNow;
			self.cooldownEnabled = enable == 1;
			self.isOnGCD = isOnGCD;

			if self.cooldownIsActive and self.cooldownEnabled then
				self:AddVisualDataSource_Item();
			end

			self.isOnActualCooldown = not self.isOnGCD and self.cooldownIsActive;
			self.allowOnCooldownAlert = CheckAllowOnCooldownItem(self, equipSlot, duration);
			self.allowAvailableAlert = self.allowAvailableAlert or (not self.isOnGCD and duration > MIN_GLOBAL_RECOVERY_TIME and self.cooldownEnabled);
			self.availableAlertTriggerTime = self.allowAvailableAlert and endTime or nil;
			self.cooldownStartTime = startTime;
			self.cooldownDuration = duration;
			self.cooldownModRate = 1; -- TODO: Figure out if items use this
			self.cooldownSwipeColor = CooldownViewerConstants.ITEM_COOLDOWN_COLOR;
			self.cooldownShowDrawEdge = false;
			self.cooldownShowSwipe = true;
			self.cooldownUseAuraDisplayTime = false;
			self.cooldownPaused = false;
			self.cooldownDesaturated = self.isOnActualCooldown;
			self.cooldownPlayFlash = self.isOnActualCooldown;

			-- CDMDebugGetDebugger():LogCooldownItem(self, "CheckCacheCooldownValuesFromEquippedItem", "Start: %.2f, Duration: %.2f, active: %s, gcd: %s, availableAlertTime: %.2f", self.cooldownStartTime or 0, self.cooldownDuration or 0, tostring(self.cooldownIsActive), tostring(self.isOnGCD), self.availableAlertTriggerTime or 0);
		end
	end
end

function CooldownViewerCooldownItemMixin:CheckCacheCooldownValuesFromEditMode()
	if self:HasEditModeData() and not self:IsUsingVisualDataSource_Spell() then
		self:AddVisualDataSource_EditMode();
		self.cooldownEnabled = true;
		self.cooldownStartTime = GetTime() - GetEditModeElapsedTime(self.editModeIndex);
		self.cooldownDuration = GetEditModeDuration(self.editModeIndex);
		self.cooldownModRate = 1;
		self.cooldownSwipeColor = CooldownViewerConstants.ITEM_COOLDOWN_COLOR;
		self.cooldownDesaturated = false;
		self.cooldownShowDrawEdge = false;
		self.cooldownShowSwipe = true;
		self.cooldownUseAuraDisplayTime = false;
		self.cooldownPlayFlash = false;
		self.cooldownPaused = true;
	end
end

function CooldownViewerCooldownItemMixin:CacheCooldownValues()
	local timeNow = GetTime();

	-- Cooldowns can be influenced by multiple sources, so check them all
	-- But if any source performed an update, those functions might return early.
	-- The state updates are in "rough" priority order and the call order here actually matters.
	self:CheckCacheCooldownValuesFromCharges(timeNow);
	self:CheckCacheCooldownValuesFromSpellCooldown(timeNow);
	self:CheckCacheCooldownValuesFromAura(timeNow);
	self:CheckCacheCooldownValuesFromEquippedItem(timeNow);
	self:CheckCacheCooldownValuesFromEditMode();

	if not self:IsUsingVisualDataSource_Any() then
		self.cooldownEnabled = false;
		self.cooldownStartTime = 0;
		self.cooldownDuration = 0;
		self.cooldownModRate = 1;
		self.cooldownSwipeColor = CooldownViewerConstants.ITEM_COOLDOWN_COLOR;
		self.cooldownDesaturated = false;
		self.cooldownShowDrawEdge = false;
		self.cooldownShowSwipe = false;
		self.cooldownUseAuraDisplayTime = false;
		self.cooldownPlayFlash = false;
		self.cooldownPaused = false;
		self.isOnGCD = false;
		self.cooldownIsActive = false;
		self.allowOnCooldownAlert = false;
		self.isOnActualCooldown = false;
	end
end

function CooldownViewerCooldownItemMixin:SetCachedChargeValues(count, shown)
	local considerAddingAlert = self.previousCooldownChargesCount ~= nil and count ~= nil;
	self.previousCooldownChargesCount = (self.cooldownChargesCount or count);
	self.cooldownChargesCount = count;
	self.cooldownChargesShown = shown;

	if considerAddingAlert and self.previousCooldownChargesCount < self.cooldownChargesCount then
		self:AddChargeGainedAlertTime(self.cooldownChargesCount, GetTime());
	end
end

-- Utilities to see if charge info or cast count have changed
local CHARGE_SOURCE_NONE = 0;
local CHARGE_SOURCE_CHARGE_INFO = 1;
local CHARGE_SOURCE_CAST_COUNT = 2;

local function IsChargeInfoDirty(cooldownItem, oldChargeSource, oldChargeInfo, oldSpellCastCount)
	local chargeSource = cooldownItem.cachedChargeSource;

	if chargeSource ~= oldChargeSource then
		return true;
	end

	-- NOTE: At this point both charge sources must be the same.
	-- So either the old and new are both using ChargeInfo or they're both using CastCount.
	if chargeSource == CHARGE_SOURCE_CHARGE_INFO then
		local chargeInfo = cooldownItem.cachedSpellChargeInfo;

		-- Even though only the current charges are shown, if max charges changes then the recharge swipe would need to display
		return chargeInfo.currentCharges ~= oldChargeInfo.currentCharges or chargeInfo.maxCharges ~= oldChargeInfo.maxCharges;
	end

	return (chargeSource == CHARGE_SOURCE_CAST_COUNT) and (cooldownItem.cachedSpellCastCount ~= oldSpellCastCount);
end

function CooldownViewerCooldownItemMixin:CacheChargeValues()
	local oldChargeSource = self.cachedChargeSource;
	local oldSpellChargeInfo = self.cachedSpellChargeInfo;
	local oldSpellCastCount = self.cachedSpellCastCount;

	local spellChargeInfo = self:GetSpellChargeInfo();
	self.cachedSpellChargeInfo = spellChargeInfo;
	self.cachedSpellCastCount = 0;
	self.cachedChargeSource = CHARGE_SOURCE_NONE;

	-- Give precedence to spell charge info
	if spellChargeInfo and spellChargeInfo.maxCharges > 1 then
		self.cachedChargeSource = CHARGE_SOURCE_CHARGE_INFO;
		local showCharges = true;
		self:SetCachedChargeValues(spellChargeInfo.currentCharges, showCharges);

		-- CDMDebugGetDebugger():LogCooldownItem(self, "CacheChargeValues:SCI", "Current[%d] Max[%d]", spellChargeInfo.currentCharges or -1, spellChargeInfo.maxCharges or -1);
	end

	-- Some spells are set up to show 'cast count' (also called 'use count') which can have different meanings base on the context of the spell.
	if self.cachedChargeSource == CHARGE_SOURCE_NONE then
		local spellID = self:GetSpellID();
		if spellID then
			self.cachedChargeSource = CHARGE_SOURCE_CAST_COUNT;
			self.cachedSpellCastCount = C_Spell.GetSpellCastCount(spellID);
			self:SetCachedChargeValues(self.cachedSpellCastCount, self.cachedSpellCastCount > 0);

			-- CDMDebugGetDebugger():LogCooldownItem(self, "CacheChargeValues:SCC", "Current[%d]", self.cachedSpellCastCount);
		end
	end

	-- Passing in the current charges to preserve previous behavior since neither of the above cases applied.
	-- NOTE: This means there's no spellID to use.
	if self.cachedChargeSource == CHARGE_SOURCE_NONE then
		local hideCharges = false;
		self:SetCachedChargeValues(self.cooldownChargesCount, hideCharges);

		-- CDMDebugGetDebugger():LogCooldownItem(self, "CacheChargeValues", "No charges, there was no spell id to use");
	end

	return IsChargeInfoDirty(self, oldChargeSource, oldSpellChargeInfo, oldSpellCastCount);
end

function CooldownViewerCooldownItemMixin:IsExpired()
	if self.cooldownStartTime == 0 then
		return true;
	end

	return self.cooldownStartTime + self.cooldownDuration <= GetTime();
end

function CooldownViewerCooldownItemMixin:RefreshSpellCooldownInfo()
	self:CacheCooldownValues();

	local cooldownFrame = self:GetCooldownFrame();
	local isExpired = self:IsExpired();

	if isExpired then
		CooldownFrame_Clear(cooldownFrame);
		cooldownFrame:SetDrawEdge(false);
	else
		cooldownFrame:SetSwipeColor(self.cooldownSwipeColor.r, self.cooldownSwipeColor.g, self.cooldownSwipeColor.b, self.cooldownSwipeColor.a);
		cooldownFrame:SetDrawSwipe(self.cooldownShowSwipe);
		cooldownFrame:SetUseAuraDisplayTime(self.cooldownUseAuraDisplayTime);
		CooldownFrame_Set(cooldownFrame, self.cooldownStartTime, self.cooldownDuration, self.cooldownEnabled, self.cooldownShowDrawEdge, self.cooldownModRate);
	end

	if self.cooldownPaused then
		cooldownFrame:Pause();
	else
		cooldownFrame:Resume();
	end

	local cooldownFlashFrame = self:GetCooldownFlashFrame();
	local playFlash = self.cooldownPlayFlash and not isExpired;

	if playFlash then
		local startDelay = self.cooldownStartTime + self.cooldownDuration - GetTime() - 0.75;

		cooldownFlashFrame:Show();
		cooldownFlashFrame.FlashAnim:Stop();
		cooldownFlashFrame.FlashAnim.ShowAnim:SetStartDelay(startDelay);
		cooldownFlashFrame.FlashAnim.PlayAnim:SetStartDelay(startDelay);
		cooldownFlashFrame.FlashAnim:Play();
	else
		cooldownFlashFrame:Hide();
		cooldownFlashFrame.FlashAnim:Stop();
	end

	-- CDMDebugGetDebugger():CheckDisplayCooldownState("RefreshSpellCooldownInfo", self);

	if self.allowOnCooldownAlert then
		self:TriggerAlertEvent(Enum.CooldownViewerAlertEventType.OnCooldown);
		self.allowOnCooldownAlert = false;
	end
end

function CooldownViewerCooldownItemMixin:RefreshSpellChargeInfo()
	local needsCooldownUpdate = self:CacheChargeValues();

	local chargeCountFrame = self:GetChargeCountFrame();
	chargeCountFrame:SetShown(self.cooldownChargesShown);

	if self.cooldownChargesShown then
		chargeCountFrame.Current:SetText(self.cooldownChargesCount);
	end

	return needsCooldownUpdate;
end

function CooldownViewerCooldownItemMixin:RefreshIconDesaturation()
	-- CDMDebugGetDebugger():LogCooldown(self:GetSpellID(), "RefreshIconDesaturation", "%s, expired: %s", tostring(self.cooldownDesaturated), tostring(self:IsExpired()));

	local iconTexture = self:GetIconTexture();
	local desaturated = self.cooldownDesaturated and not self:IsExpired();

	iconTexture:SetDesaturated(desaturated);
end

function CooldownViewerCooldownItemMixin:RefreshIconColor()
	local iconTexture = self:GetIconTexture();

	-- Items without a spellID set up but having a category default to looking enabled...
	local spellID = self:GetSpellID();
	if not spellID then
		if self:GetSpellCategory() then
			iconTexture:SetVertexColor(CooldownViewerConstants.ITEM_USABLE_COLOR:GetRGBA());
		end

		-- ...but early out, because there's nothing else to determine.
		return;
	end

	local outOfRangeTexture = self:GetOutOfRangeTexture();

	local isUsable, notEnoughMana = C_Spell.IsSpellUsable(spellID);

	if self.spellOutOfRange then
		iconTexture:SetVertexColor(CooldownViewerConstants.ITEM_NOT_IN_RANGE_COLOR:GetRGBA());
	elseif isUsable then
		iconTexture:SetVertexColor(CooldownViewerConstants.ITEM_USABLE_COLOR:GetRGBA());
	elseif notEnoughMana then
		iconTexture:SetVertexColor(CooldownViewerConstants.ITEM_NOT_ENOUGH_MANA_COLOR:GetRGBA());
	else
		iconTexture:SetVertexColor(CooldownViewerConstants.ITEM_NOT_USABLE_COLOR:GetRGBA());
	end

	outOfRangeTexture:SetShown(not not self.spellOutOfRange);
end

function CooldownViewerCooldownItemMixin:RefreshOverlayGlow(desiredShowStateFromEvent)
	local wasFromEvent = desiredShowStateFromEvent ~= nil;
	local skipBirth = not wasFromEvent;
	local needShow = desiredShowStateFromEvent;
	if needShow == nil then
		local spellID = self:GetSpellID();
		needShow = spellID and C_SpellActivationOverlay.IsSpellOverlayed(spellID) or false;
	end

	if needShow and self:IsOnCooldown() then
		needShow = false;
	end

	-- CDMDebugGetDebugger():LogCooldownItem(self, "RefreshOverlayGlow", "desiredShowStateFromEvent: %s, needShow: %s", tostring(desiredShowStateFromEvent), tostring(needShow));

	if needShow then
		ActionButtonSpellAlertManager:ShowAlert(self, skipBirth);
	else
		ActionButtonSpellAlertManager:HideAlert(self);
	end
end

function CooldownViewerCooldownItemMixin:RefreshData()
	-- CDMDebugGetDebugger():LogCooldownItem(self, "RefreshData");
	self:ClearVisualDataSource();
	self:RefreshAuraInstance();
	self:RefreshSpellChargeInfo();
	self:RefreshSpellCooldownInfo();
	self:RefreshSpellTexture();
	self:RefreshIconDesaturation();
	self:RefreshIconColor();
	self:RefreshIconBorder();
	self:RefreshOverlayGlow();
	self:RefreshActive();
end

-- Lightweight update path for cooldown-only updates such as GCD.
-- The goal is to change a minimal set of properties related to cooldowns.
function CooldownViewerCooldownItemMixin:RefreshCooldownOnly()
	self:ClearVisualDataSource();
	self:RefreshSpellCooldownInfo();
	self:RefreshIconDesaturation();
	self:RefreshOverlayGlow();
	self:RefreshActive();
end

---------------------------------------------------------------------------------------------------
CooldownViewerEssentialItemMixin = CreateFromMixins(CooldownViewerCooldownItemMixin);

---------------------------------------------------------------------------------------------------
CooldownViewerUtilityItemMixin = CreateFromMixins(CooldownViewerCooldownItemMixin);

---------------------------------------------------------------------------------------------------
-- Base Mixin for BuffIcon and BuffBar cooldown items.
CooldownViewerBuffItemMixin = CreateFromMixins(CooldownViewerItemMixin);

function CooldownViewerBuffItemMixin:NeedsTargetUpdateRegistration()
	-- Buff items must respond to target changes whenever their aura might come from the current
	-- target. GetAuraData scans { "player", "target" } in order and returns on the first match,
	-- so when auraDataUnit == "player" the display is fully driven by the player aura and a
	-- target change cannot affect it. In every other case (auraDataUnit == "target", or nil
	-- meaning no active aura yet) the item must remain registered so it can pick up a target aura
	-- on the next selection.
	return self:GetCooldownID() ~= nil and self:GetAuraDataUnit() ~= "player";
end

function CooldownViewerBuffItemMixin:OnCooldownIDSet()
	CooldownViewerItemMixin.OnCooldownIDSet(self);
	self:RefreshTargetUpdateRegistration();
end

function CooldownViewerBuffItemMixin:ResetCooldownData()
	CooldownViewerItemMixin.ResetCooldownData(self);
	self:RefreshTargetUpdateRegistration();
end

function CooldownViewerBuffItemMixin:IsExpired()
	local totemData = self:GetTotemData();
	if totemData then
		return totemData.expirationTime <= GetTime();
	end

	local auraData = self:GetAuraDataCached();
	if auraData then
		-- Auras with an expirationTime of 0 are infinite and considered active until they are removed.
		if auraData.expirationTime == 0 then
			return false;
		end

		return auraData.expirationTime <= GetTime();
	end

	return true;
end

function CooldownViewerBuffItemMixin:ShouldBeActive()
	if not CooldownViewerItemMixin.ShouldBeActive(self) then
		return false;
	end

	if self:IsExpired() then
		-- An aura may have just expired so check to see if there is still a related aura present on the player or target and mark dirty for a full refresh if needed.
		if self:RefreshLinkedSpell() then
			self:MarkDirty();
		end

		return self:GetLinkedSpell() ~= nil;
	end

	return true; -- still active
end

function CooldownViewerBuffItemMixin:OnActiveStateChanged()
	CooldownViewerItemMixin.OnActiveStateChanged(self);
	self:CheckSetPandemicAlertTriggerTime();
end

function CooldownViewerBuffItemMixin:GetCooldownValues()
	local paused = false;

	local totemData = self:GetTotemData();
	if totemData then
		return totemData.expirationTime, totemData.duration, totemData.modRate, paused;
	end

	local auraData = self:GetAuraDataCached();
	if auraData then
		return auraData.expirationTime, auraData.duration, auraData.timeMod, paused;
	end

	local modRate = 1;
	local expirationTime = 0;
	local duration = 0;

	if self:HasEditModeData() then
		duration = GetEditModeDuration(self.editModeIndex);
		expirationTime = GetTime() - GetEditModeElapsedTime(self.editModeIndex) + duration;
		paused = true;
		return expirationTime, duration, modRate, paused;
	end

	return expirationTime, duration, modRate, paused;
end

function CooldownViewerBuffItemMixin:GetApplicationsText()
	local auraData = self:GetAuraDataCached();
	if auraData and auraData.applications and auraData.applications > 1 then
		return auraData.applications;
	end

	return "";
end

---------------------------------------------------------------------------------------------------
CooldownViewerBuffIconItemMixin = CreateFromMixins(CooldownViewerBuffItemMixin);

function CooldownViewerBuffIconItemMixin:GetApplicationsFrame()
	return self.Applications;
end

function CooldownViewerBuffIconItemMixin:GetApplicationsFontString()
	local applicationsFrame = self:GetApplicationsFrame();
	return applicationsFrame.Applications;
end

function CooldownViewerBuffIconItemMixin:OnLoad()
	CooldownViewerBuffItemMixin.OnLoad(self);

	local cooldownFrame = self:GetCooldownFrame();
	cooldownFrame:SetUseAuraDisplayTime(true);

	self:GetCooldownFrame():SetScript("OnCooldownDone", GenerateClosure(self.OnCooldownDone, self));
end

function CooldownViewerBuffIconItemMixin:OnCooldownDone()
	self:RefreshActive();
end

function CooldownViewerBuffIconItemMixin:GetCooldownSwipeColor()
	-- Adding API for this, but still using the standard cooldown colors even though this is an aura
	return CooldownViewerConstants.ITEM_COOLDOWN_COLOR;
end

function CooldownViewerBuffIconItemMixin:RefreshCooldownInfo()
	local cooldownFrame = self:GetCooldownFrame();

	local expirationTime, duration, timeMod, paused = self:GetCooldownValues();
	local currentTime = expirationTime - GetTime();

	if currentTime > 0 then
		local swipeColor = self:GetCooldownSwipeColor();
		cooldownFrame:SetSwipeColor(swipeColor.r, swipeColor.g, swipeColor.b, swipeColor.a);

		local startTime = expirationTime - duration;
		local isEnabled = 1;
		local forceShowDrawEdge = false;
		CooldownFrame_Set(cooldownFrame, startTime, duration, isEnabled, forceShowDrawEdge, timeMod);
	else
		CooldownFrame_Clear(cooldownFrame);
	end

	if paused then
		cooldownFrame:Pause();
	else
		cooldownFrame:Resume();
	end
end

function CooldownViewerBuffIconItemMixin:RefreshApplications()
	local applicationsText = self:GetApplicationsText();

	local applicationsFontString = self:GetApplicationsFontString();
	applicationsFontString:SetText(applicationsText);
end

function CooldownViewerBuffIconItemMixin:RefreshData()
	self:ClearVisualDataSource();
	self:RefreshTotemData();
	self:RefreshAuraInstance();
	self:RefreshCooldownInfo();
	self:RefreshSpellTexture();
	self:RefreshApplications();
	self:RefreshIconBorder();
	self:RefreshActive();
end

---------------------------------------------------------------------------------------------------
CooldownViewerBuffBarItemMixin = CreateFromMixins(CooldownViewerBuffItemMixin);

function CooldownViewerBuffBarItemMixin:GetIconFrame()
	return self.Icon;
end

function CooldownViewerBuffBarItemMixin:GetIconTexture()
	local iconFrame = self:GetIconFrame();
	return iconFrame.Icon;
end

function CooldownViewerBuffBarItemMixin:GetBarFrame()
	return self.Bar;
end

function CooldownViewerBuffBarItemMixin:GetPipTexture()
	local barFrame = self:GetBarFrame();
	return barFrame.Pip;
end

function CooldownViewerBuffBarItemMixin:GetNameFontString()
	return self.Bar.Name;
end

function CooldownViewerBuffBarItemMixin:GetDurationFontString()
	return self.Bar.Duration;
end

function CooldownViewerBuffBarItemMixin:GetApplicationsFontString()
	local iconFrame = self:GetIconFrame();
	return iconFrame.Applications;
end

function CooldownViewerBuffBarItemMixin:OnLoad()
	CooldownViewerBuffItemMixin.OnLoad(self);

	local pipTexture = self:GetPipTexture();
	local barFrame = self:GetBarFrame();
	pipTexture:ClearAllPoints();
	pipTexture:SetPoint("CENTER", barFrame:GetStatusBarTexture(), "RIGHT", 0, -1);
end

function CooldownViewerBuffBarItemMixin:NeedsOnUpdateRegistration()
	-- Active buff bar items need OnUpdate while active to drive RefreshActive and RefreshCooldownInfo for bar display.
	return self:IsActive();
end

function CooldownViewerBuffBarItemMixin:OnUpdate(elapsed, timeNow)
	CooldownViewerItemMixin.OnUpdate(self, elapsed, timeNow);
	self:RefreshActive();

	if self:IsDirty() then
		self:Clean();
	else
		self:RefreshCooldownInfo();
	end
end

function CooldownViewerBuffBarItemMixin:SetBarContent(barContent)
	local iconFrame = self:GetIconFrame();
	local nameFontString = self:GetNameFontString();

	if barContent == Enum.CooldownViewerBarContent.IconAndName then
		iconFrame:Show();
		nameFontString:Show();
		self:GetBarFrame():SetPoint("LEFT", iconFrame, "RIGHT", 2, 0);
	elseif barContent == Enum.CooldownViewerBarContent.IconOnly then
		iconFrame:Show();
		nameFontString:Hide();
		self:GetBarFrame():SetPoint("LEFT", iconFrame, "RIGHT", 2, 0);
	elseif barContent == Enum.CooldownViewerBarContent.NameOnly then
		iconFrame:Hide();
		nameFontString:Show();
		self:GetBarFrame():SetPoint("LEFT", iconFrame, "LEFT", 0, 0);
	else
		assertsafe(false, "Unknown value for bar content: %d", barContent);
	end
end

function CooldownViewerBuffBarItemMixin:SetBarWidth(barWidth)
	self:SetWidth(barWidth);
end

function CooldownViewerBuffBarItemMixin:SetTimerShown(shownSetting)
	local durationFontString = self:GetDurationFontString();
	if durationFontString then
		durationFontString:SetShown(shownSetting);
	end
end

function CooldownViewerBuffBarItemMixin:IsTimerShown()
	local durationFontString = self:GetDurationFontString();
	if durationFontString then
		return durationFontString:IsShown();
	end

	return false;
end

function CooldownViewerBuffBarItemMixin:RefreshCooldownInfo()
	local barFrame = self:GetBarFrame();
	local durationFontString = self:GetDurationFontString();
	local pipTexture = self:GetPipTexture();

	local expirationTime, duration, paused = self:GetCooldownValues();
	local currentTime = expirationTime - GetTime();

	if currentTime > 0 then
		barFrame:SetMinMaxValues(0, duration);
		barFrame:SetValue(currentTime);

		if durationFontString:IsShown() then
			local time = string.format(COOLDOWN_DURATION_SEC, currentTime);
			durationFontString:SetText(time);
		end

		pipTexture:SetShown(true);
	else
		barFrame:SetMinMaxValues(0, 0);
		barFrame:SetValue(0);

		if durationFontString:IsShown() then
			durationFontString:SetText("");
		end

		pipTexture:SetShown(false);
	end
end

function CooldownViewerBuffBarItemMixin:RefreshName()
	local nameFontString = self:GetNameFontString();
	if not nameFontString:IsShown() then
		return;
	end

	local nameText = self:GetNameText();
	nameFontString:SetText(nameText);
end

function CooldownViewerBuffBarItemMixin:RefreshApplications()
	local applicationsText = self:GetApplicationsText();

	local applicationsFontString = self:GetApplicationsFontString();
	applicationsFontString:SetText(applicationsText);
end

function CooldownViewerBuffBarItemMixin:OnActiveStateChanged()
	CooldownViewerBuffItemMixin.OnActiveStateChanged(self);

	self:RefreshOnUpdateRegistration();

	if self:IsActive() then
		self:RefreshName();
	end
end

function CooldownViewerBuffBarItemMixin:RefreshData()
	self:RefreshAuraInstance();
	self:RefreshTotemData();
	self:RefreshSpellTexture();
	self:RefreshCooldownInfo();
	self:RefreshName();
	self:RefreshApplications();
	self:RefreshIconBorder();
	self:RefreshActive();
end

function CooldownViewerBuffBarItemMixin:GetAlertTargetFrame()
	return self.Icon;
end

---------------------------------------------------------------------------------------------------
local cooldownViewerEnabledCVar = "cooldownViewerEnabled";
CVarCallbackRegistry:SetCVarCachable(cooldownViewerEnabledCVar);

CooldownViewerMixin = {};

function CooldownViewerMixin:GetItemContainerFrame()
	return self;
end

function CooldownViewerMixin:GetItemFrames()
	local itemContainerFrame = self:GetItemContainerFrame();
	return itemContainerFrame:GetLayoutChildren();
end

function CooldownViewerMixin:OnLoad()
	local itemResetCallback = function(pool, itemFrame)
		Pool_HideAndClearAnchors(pool, itemFrame);
		itemFrame:ResetCooldownData();
		itemFrame.layoutIndex = nil;
	end;
	self.itemFramePool = CreateFramePool("FRAME", self:GetItemContainerFrame(), self.itemTemplate, itemResetCallback);
	self.pandemicIconPool = CreateFramePool("FRAME", self, self:GetPandemicStateFrameTemplate());

	self.iconLimit = 1;
	self.iconDirection = Enum.CooldownViewerIconDirection.Right;
	self.iconPadding = 5;
	self.isHorizontal = true;
	self.iconScale = 1;
	self.timerShown = true;
	self.tooltipsShown = true;

	-- Used for quick lookup when handling UNIT_AURA events, requires the items to register/unregister their auraInstanceID when it changes.
	self.auraInstanceIDToItemFramesMap = addonTable.CreateSecureAuraInstanceMap();

	-- Used for selective target update calls; items register when they care about target state (range check or target aura).
	self.itemFramesNeedingTargetUpdateMap = {};

	-- Used for selective OnUpdate calls; items register when they need OnUpdate calls, and unregister when they don't.
	self.itemFramesNeedingOnUpdateMap = {};
	self:UpdateOnUpdateScript();

	self:RegisterEvent("PLAYER_IN_COMBAT_CHANGED");
	self:RegisterEvent("PLAYER_LEVEL_CHANGED");

	EventRegistry:RegisterFrameEventAndCallback("VARIABLES_LOADED", self.OnVariablesLoaded, self);
	CVarCallbackRegistry:RegisterCallback(cooldownViewerEnabledCVar, self.OnCooldownViewerEnabledCVarChanged, self);

	EventRegistry:RegisterCallback("CooldownViewerSettings.OnShow", self.OnViewerSettingsShownStateChange, self);
	EventRegistry:RegisterCallback("CooldownViewerSettings.OnHide", self.OnViewerSettingsShownStateChange, self);

	EventRegistry:RegisterCallback("EditMode.RefreshCooldownViewer", self.OnEditModeRefreshCooldownViewer, self);

	self:UpdateShownState();

	-- The edit mode selection indicator uses the bounds of the item container to more closely match the player's expectation.
	self.Selection:SetAllPoints(self:GetItemContainerFrame());
end

function CooldownViewerMixin:RegisterAuraInstanceIDItemFrame(auraInstanceID, itemFrame)
	if not auraInstanceID then
		return;
	end

	if not self.auraInstanceIDToItemFramesMap[auraInstanceID] then
		self.auraInstanceIDToItemFramesMap[auraInstanceID] = {};
	end

	-- It's rare that two itemFrames use the same auraInstanceID but the data setup allows for it.
	tInsertUnique(self.auraInstanceIDToItemFramesMap[auraInstanceID], itemFrame);
end

function CooldownViewerMixin:UnregisterAuraInstanceIDItemFrame(auraInstanceID, itemFrame)
	tDeleteItem(self.auraInstanceIDToItemFramesMap[auraInstanceID], itemFrame);
	if #self.auraInstanceIDToItemFramesMap[auraInstanceID] == 0 then
		self.auraInstanceIDToItemFramesMap[auraInstanceID] = nil;
	end
end

function CooldownViewerMixin:RegisterItemFrameForTargetUpdate(itemFrame)
	self.itemFramesNeedingTargetUpdateMap[itemFrame] = true;
end

function CooldownViewerMixin:UnregisterItemFrameForTargetUpdate(itemFrame)
	self.itemFramesNeedingTargetUpdateMap[itemFrame] = nil;
end

function CooldownViewerMixin:RegisterItemFrameForOnUpdate(itemFrame)
	self.itemFramesNeedingOnUpdateMap[itemFrame] = true;
	self:UpdateOnUpdateScript();
end

function CooldownViewerMixin:UnregisterItemFrameForOnUpdate(itemFrame)
	self.itemFramesNeedingOnUpdateMap[itemFrame] = nil;
	self:UpdateOnUpdateScript();
end

function CooldownViewerMixin:UpdateOnUpdateScript()
	if next(self.itemFramesNeedingOnUpdateMap) then
		self:SetScript("OnUpdate", self.OnUpdate);
	else
		self:SetScript("OnUpdate", nil);
	end
end

function CooldownViewerMixin:OnShow()
	-- Events passed directly to the items.
	self:RegisterEvent("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED");
	self:RegisterEvent("SPELL_UPDATE_ICON");
	self:RegisterUnitEvent("UNIT_AURA", "player", "target");
	self:RegisterEvent("PLAYER_TARGET_CHANGED");
	self:RegisterEvent("PLAYER_TOTEM_UPDATE");
	self:RegisterEvent("BAG_UPDATE_COOLDOWN");

	EventRegistry:RegisterCallback("CooldownViewerSettings.OnDataChanged", self.OnCooldownDataChanged, self);

	self:RefreshLayout();
end

function CooldownViewerMixin:OnHide()
	-- Events passed directly to the items.
	self:UnregisterEvent("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED");
	self:UnregisterEvent("SPELL_UPDATE_ICON");
	self:UnregisterEvent("UNIT_AURA");
	self:UnregisterEvent("PLAYER_TARGET_CHANGED");
	self:UnregisterEvent("PLAYER_TOTEM_UPDATE");
	self:UnregisterEvent("BAG_UPDATE_COOLDOWN");

	EventRegistry:UnregisterCallback("CooldownViewerSettings.OnDataChanged", self);
end

function CooldownViewerMixin:OnVariablesLoaded()
	self:UpdateShownState();
end

function CooldownViewerMixin:OnCooldownViewerEnabledCVarChanged()
	self:UpdateShownState();
end

function CooldownViewerMixin:OnEditModeRefreshCooldownViewer(showCooldownViewer)
	self:SetIsEditing(showCooldownViewer);
	if showCooldownViewer then
		self:HighlightSystem();
	else
		self:ClearHighlight();
	end
end

function CooldownViewerMixin:OnEvent(event, ...)
	if event == "PLAYER_IN_COMBAT_CHANGED" or event == "PLAYER_LEVEL_CHANGED" then
		self:UpdateShownState();
	elseif event == "COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED" then
		local baseSpellID, overrideSpellID = ...;
		for itemFrame in self.itemFramePool:EnumerateActive() do
			itemFrame:OnCooldownViewerSpellOverrideUpdatedEvent(baseSpellID, overrideSpellID);
		end
	elseif event == "SPELL_UPDATE_ICON" then
		for itemFrame in self.itemFramePool:EnumerateActive() do
			itemFrame:OnSpellUpdateIconEvent();
		end
	elseif event == "UNIT_AURA" then
		local unit, unitAuraUpdateInfo = ...;
		self:OnUnitAura(unit, unitAuraUpdateInfo);
	elseif event == "PLAYER_TARGET_CHANGED" then
		self:OnPlayerTargetChanged();
	elseif event == "PLAYER_TOTEM_UPDATE" then
		local slot = ...;
		local _haveTotem, _name, _startTime, _duration, _icon, _modRate, spellID = GetTotemInfo(slot);
		for itemFrame in self.itemFramePool:EnumerateActive() do
			itemFrame:OnPlayerTotemUpdateEvent(slot, spellID);
		end
	elseif event == "BAG_UPDATE_COOLDOWN" then
		for itemFrame in self.itemFramePool:EnumerateActive() do
			itemFrame:OnBagUpdateCooldownEvent();
		end
	end
end

function CooldownViewerMixin:OnUpdate(elapsed)
	local now = GetTime();
	for itemFrame, _v in pairs(self.itemFramesNeedingOnUpdateMap) do
		itemFrame:OnUpdate(elapsed, now);
	end
end

function CooldownViewerMixin:OnUnitAura(_unit, unitAuraUpdateInfo)
	CooldownViewer_MarkAuraCacheDirty();

	if not unitAuraUpdateInfo or unitAuraUpdateInfo.isFullUpdate then
		self:RefreshLayout();
		return;
	end

	-- Called first so that item frames still have the right aura instanceIDs set.
	self:CheckAuraRemovedAlertTriggers(unitAuraUpdateInfo);

	if unitAuraUpdateInfo then
		if unitAuraUpdateInfo.removedAuraInstanceIDs then
			for _, auraInstanceID in ipairs(unitAuraUpdateInfo.removedAuraInstanceIDs) do
				local itemFrames = self.auraInstanceIDToItemFramesMap[auraInstanceID];
				if itemFrames then
					for _, itemFrame in ipairs(itemFrames) do
						itemFrame:OnUnitAuraRemovedEvent();
					end
				end
			end
		end

		if unitAuraUpdateInfo.updatedAuraInstanceIDs then
			for _, auraInstanceID in ipairs(unitAuraUpdateInfo.updatedAuraInstanceIDs) do
				local itemFrames = self.auraInstanceIDToItemFramesMap[auraInstanceID];
				if itemFrames then
					for _, itemFrame in ipairs(itemFrames) do
						itemFrame:OnUnitAuraUpdatedEvent();
					end
				end
			end
		end

		if unitAuraUpdateInfo.addedAuras then
			for itemFrame in self.itemFramePool:EnumerateActive() do
				itemFrame:OnUnitAuraAddedEvent(unitAuraUpdateInfo);
			end
		end
	end

	-- Called last so that item frames have already processed the aura changes.
	self:CheckAuraAddedAlertTriggers(unitAuraUpdateInfo);
end

function CooldownViewerMixin:CheckAuraRemovedAlertTriggers(unitAuraUpdateInfo)
	if unitAuraUpdateInfo and unitAuraUpdateInfo.removedAuraInstanceIDs then
		for _, auraInstanceID in ipairs(unitAuraUpdateInfo.removedAuraInstanceIDs) do
			local itemFrames = self.auraInstanceIDToItemFramesMap[auraInstanceID];
			if itemFrames then
				for _, itemFrame in ipairs(itemFrames) do
					itemFrame:TriggerAuraRemovedAlert();
				end
			end
		end
	end
end

function CooldownViewerMixin:CheckAuraAddedAlertTriggers(unitAuraUpdateInfo)
	if unitAuraUpdateInfo and unitAuraUpdateInfo.addedAuras then
		for _, aura in ipairs(unitAuraUpdateInfo.addedAuras) do
			local itemFrames = self.auraInstanceIDToItemFramesMap[aura.auraInstanceID];
			if itemFrames then
				for _, itemFrame in ipairs(itemFrames) do
					itemFrame:TriggerAuraAppliedAlert();
				end
			end
		end
	end
end

function CooldownViewerMixin:OnPlayerTargetChanged()
	local currentTarget = UnitGUID("target");
	-- CDMDebugGetDebugger():LogCooldownMessage("CDViewer", "OnPlayerTargetChanged", "alreadyDone[%s] currentTarget[%s] cachedTarget[%s]", tostring(self.hasDoneInitialTargetUpdate), tostring(currentTarget), tostring(self.currentTarget));
	if not self.hasDoneInitialTargetUpdate or self.currentTarget ~= currentTarget then
		self.hasDoneInitialTargetUpdate = true;
		self.currentTarget = currentTarget;

		-- The aura cache only expires when GetTime() advances, so a macro that retargets several times
		-- within a single frame would otherwise keep reading the first target's auras.
		CooldownViewer_MarkAuraCacheDirty(currentTarget);

		self:RefreshActiveFramesForTargetChange();
	end
end

function CooldownViewerMixin:RefreshActiveFramesForTargetChange()
	for itemFrame in pairs(self.itemFramesNeedingTargetUpdateMap) do
		itemFrame:OnNewTarget();
		itemFrame:RefreshData();
	end
end

function CooldownViewerMixin:ShouldBeShown()
	if self:IsEditing() then
		return true;
	end

	if not CVarCallbackRegistry:GetCVarValueBool(cooldownViewerEnabledCVar) then
		return false;
	end

	local isAvailable, _failureReason = C_CooldownViewer.IsCooldownViewerAvailable();
	if not isAvailable then
		return false;
	end

	if CooldownViewerSettings:IsVisible() then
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
			assertsafe(false, "Unknown value for visible setting: " .. self.visibleSetting);
		end
	end

	return true;
end

function CooldownViewerMixin:SetIsEditing(isEditing)
	if self.isEditing == isEditing then
		return;
	end

	self.isEditing = isEditing;

	self:RefreshLayout();
	self:UpdateShownState();
end

function CooldownViewerMixin:IsEditing()
	return self.isEditing;
end

function CooldownViewerMixin:SetHideWhenInactive(hideWhenInactive)
	if self.hideWhenInactive == hideWhenInactive then
		return;
	end

	self.hideWhenInactive = hideWhenInactive;

	for itemFrame in self.itemFramePool:EnumerateActive() do
		itemFrame:SetHideWhenInactive(hideWhenInactive);
	end
end

function CooldownViewerMixin:GetHideWhenInactive()
	return self.hideWhenInactive;
end

function CooldownViewerMixin:UpdateShownState()
	local shouldBeShown = self:ShouldBeShown();
	local isShown = self:IsShown();

	if shouldBeShown == isShown then
		return;
	end

	self:SetShown(shouldBeShown);

	if shouldBeShown then
		self:RefreshData();
	end
end

function CooldownViewerMixin:OnViewerSettingsShownStateChange()
	self:UpdateShownState();

	for itemFrame in self.itemFramePool:EnumerateActive() do
		itemFrame:UpdateShownState();
	end
end

function CooldownViewerMixin:IsHorizontal()
	return self.orientationSetting == Enum.CooldownViewerOrientation.Horizontal;
end

function CooldownViewerMixin:GetItemCount(cooldownIDs)
	cooldownIDs = cooldownIDs or self:GetCooldownIDs();
	local itemCount = cooldownIDs and #cooldownIDs or 0;

	local minimumItemCount = 2;
	itemCount = math.max(itemCount, minimumItemCount);

	return itemCount;
end

function CooldownViewerMixin:GetStride(_cooldownIDs)
	return self.iconLimit;
end

function CooldownViewerMixin:OnAcquireItemFrame(itemFrame)
	itemFrame:SetViewerFrame(self);
	itemFrame:SetScale(self.iconScale);
	itemFrame:SetTimerShown(self.timerShown);
	itemFrame:SetTooltipsShown(self.tooltipsShown);
	itemFrame:SetHideWhenInactive(self.hideWhenInactive);
	itemFrame:SetIsEditing(self.isEditing);
end

function CooldownViewerMixin:GetAdditionalPaddingOffset()
	return -4;
end

function CooldownViewerMixin:OnCooldownDataChanged()
	local cooldownIDs = self:GetCooldownIDs();
	local itemCount = self:GetItemCount(cooldownIDs);

	-- If the frame count hasn't changed, update cooldown data in-place without
	-- releasing and re-acquiring frames or re-running the layout engine.
	if self.itemFramePool:GetNumActive() == itemCount then
		local forceSet = true;
		self:RefreshData(cooldownIDs, forceSet);
	else
		self:RefreshLayout(cooldownIDs);
	end
end

function CooldownViewerMixin:RefreshLayout(cooldownIDs)
	self.itemFramePool:ReleaseAll();

	cooldownIDs = cooldownIDs or self:GetCooldownIDs();
	local itemCount = self:GetItemCount(cooldownIDs);

	for i = 1, itemCount do
		local itemFrame = self.itemFramePool:Acquire();
		itemFrame.layoutIndex = i;
		self:OnAcquireItemFrame(itemFrame);
	end

	local itemContainerFrame = self:GetItemContainerFrame();

	-- Needed for changes to icon scale, which don't trigger a layout update.
	itemContainerFrame.alwaysUpdateLayout = true;

	itemContainerFrame.isHorizontal = self:IsHorizontal();

	-- Vertical layout is always left to right. Horizontal layout uses the Icon Direction.
	itemContainerFrame.layoutFramesGoingRight = not self.isHorizontal or (self.isHorizontal and self.iconDirection == Enum.CooldownViewerIconDirection.Right);

	-- Horizontal layout is always top to bottom. Vertical layout uses the Icon Direction.
	itemContainerFrame.layoutFramesGoingUp = not self.isHorizontal and self.iconDirection == Enum.CooldownViewerIconDirection.Right;

	-- To allow the icons to touch they're placed closer together by this additional offset.
	-- The max setting value has been increased to account for this to allow the user to choose the same padding as before.
	-- To avoid needing to use this the cooldownItem layout and sizing will need a substantial update.
	local padding = self.iconPadding + self:GetAdditionalPaddingOffset();
	itemContainerFrame.childXPadding = padding;
	itemContainerFrame.childYPadding = padding;

	itemContainerFrame.stride = self:GetStride(cooldownIDs);

	if self:IsShown() then
		self:RefreshData(cooldownIDs);
	end

	self:GetItemContainerFrame():Layout();
end

function CooldownViewerMixin:GetCategory()
	return self.cooldownViewerCategory;
end

function CooldownViewerMixin:GetCooldownIDs()
	assertsafe(self:GetCategory(), "Cooldown Viewer Category not set");
	return CooldownViewerSettings:GetDataProvider():GetOrderedCooldownIDsForCategory(self:GetCategory());
end

function CooldownViewerMixin:RefreshData(cooldownIDs, forceSet)
	cooldownIDs = cooldownIDs or self:GetCooldownIDs();

	for itemFrame in self.itemFramePool:EnumerateActive() do
		local cooldownID = cooldownIDs and cooldownIDs[itemFrame.layoutIndex];
		if cooldownID then
			itemFrame:SetCooldownID(cooldownID, forceSet);
		else
			itemFrame:ClearCooldownID();

			if self:IsEditing() then
				-- Generate a unique number for each item in edit mode that can be used to look up a placeholder texture or generate a fake duration.
				local editModeData = itemFrame.layoutIndex * 5 + self:GetCategory();
				itemFrame:SetEditModeData(editModeData);
			else
				itemFrame:ClearEditModeData();
			end
		end
	end
end

function CooldownViewerMixin:SetTimerShown(shownSetting)
	self.timerShown = shownSetting;

	for itemFrame in self.itemFramePool:EnumerateActive() do
		itemFrame:SetTimerShown(shownSetting);
	end
end

function CooldownViewerMixin:SetTooltipsShown(shownSetting)
	self.tooltipsShown = shownSetting;

	for itemFrame in self.itemFramePool:EnumerateActive() do
		itemFrame:SetTooltipsShown(shownSetting);
	end
end

function CooldownViewerMixin:SetBarContent(_barContent)
	-- override as needed
end

function CooldownViewerMixin:SetBarWidthScale(_barWidthScale)
	-- override as needed
end

function CooldownViewerMixin:GetPandemicStateFrameTemplate()
	-- override as needed
	return "CooldownPandemicFXTemplate";
end

function CooldownViewerMixin:SetupPandemicStateFrameForItem(cooldownItem)
	local frame = self.pandemicIconPool:Acquire();
	frame:SetParent(cooldownItem);

	self:AnchorPandemicStateFrame(frame, cooldownItem);
	return frame;
end

function CooldownViewerMixin:AnchorPandemicStateFrame(frame, cooldownItem)
	-- Override as needed
	frame:SetPoint("TOPLEFT", cooldownItem, "TOPLEFT", -6, 6);
	frame:SetPoint("BOTTOMRIGHT", cooldownItem, "BOTTOMRIGHT", 6, -6);
end

function CooldownViewerMixin:HidePandemicStateFrame(stateFrame)
	self.pandemicIconPool:Release(stateFrame);
end

---------------------------------------------------------------------------------------------------
-- Base Mixin for Essential and Utility Cooldown Viewers.
CooldownViewerCooldownMixin = CreateFromMixins(CooldownViewerMixin);

function CooldownViewerCooldownMixin:OnShow()
	CooldownViewerMixin.OnShow(self);

	-- Events passed directly to the items.
	self:RegisterEvent("SPELL_UPDATE_COOLDOWN");
	self:RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW");
	self:RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE");
	self:RegisterEvent("SPELL_UPDATE_USES");
	self:RegisterEvent("SPELL_UPDATE_CHARGES");
	self:RegisterEvent("SPELL_UPDATE_USABLE");
	self:RegisterEvent("SPELL_RANGE_CHECK_UPDATE");
end

function CooldownViewerCooldownMixin:OnHide()
	CooldownViewerMixin.OnHide(self);

	-- Events passed directly to the items.
	self:UnregisterEvent("SPELL_UPDATE_COOLDOWN");
	self:UnregisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW");
	self:UnregisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE");
	self:UnregisterEvent("SPELL_UPDATE_USES");
	self:UnregisterEvent("SPELL_UPDATE_CHARGES");
	self:UnregisterEvent("SPELL_UPDATE_USABLE");
	self:UnregisterEvent("SPELL_RANGE_CHECK_UPDATE");
end

function CooldownViewerCooldownMixin:OnEvent(event, ...)
	CooldownViewerMixin.OnEvent(self, event, ...);

	if event == "SPELL_UPDATE_COOLDOWN" then
		local spellID, baseSpellID, spellCategory, startRecoveryCategory, itemID = ...;
		for itemFrame in self.itemFramePool:EnumerateActive() do
			itemFrame:OnSpellUpdateCooldownEvent(spellID, baseSpellID, spellCategory, startRecoveryCategory, itemID);
		end
	elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
		local spellID = ...;
		for itemFrame in self.itemFramePool:EnumerateActive() do
			itemFrame:OnSpellActivationOverlayGlowShowEvent(spellID);
		end
	elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
		local spellID = ...;
		for itemFrame in self.itemFramePool:EnumerateActive() do
			itemFrame:OnSpellActivationOverlayGlowHideEvent(spellID);
		end
	elseif event == "SPELL_UPDATE_USES" then
		local spellID, baseSpellID = ...;
		for itemFrame in self.itemFramePool:EnumerateActive() do
			itemFrame:OnSpellUpdateUsesEvent(spellID, baseSpellID);
		end
	elseif event == "SPELL_UPDATE_CHARGES" then
		-- This event carries no spell, so every item has to re-read its own charge data.
		for itemFrame in self.itemFramePool:EnumerateActive() do
			itemFrame:OnSpellUpdateChargesEvent();
		end
	elseif event == "SPELL_UPDATE_USABLE" then
		for itemFrame in self.itemFramePool:EnumerateActive() do
			itemFrame:OnSpellUpdateUsableEvent();
		end
	elseif event == "SPELL_RANGE_CHECK_UPDATE" then
		local spellID, inRange, checksRange = ...;
		for itemFrame in self.itemFramePool:EnumerateActive() do
			itemFrame:OnSpellRangeCheckUpdateEvent(spellID, inRange, checksRange);
		end
	end
end

---------------------------------------------------------------------------------------------------
EssentialCooldownViewerMixin = CreateFromMixins(CooldownViewerCooldownMixin, EditModeCooldownViewerSystemMixin, ManagedFrameMixin, GridLayoutFrameMixin);

function EssentialCooldownViewerMixin:OnLoad()
	EditModeCooldownViewerSystemMixin.OnSystemLoad(self);
	CooldownViewerCooldownMixin.OnLoad(self);
end

function EssentialCooldownViewerMixin:OnShow()
	LayoutMixin.OnShow(self);
	ManagedFrameMixin.OnShow(self);
	CooldownViewerCooldownMixin.OnShow(self);
end

function EssentialCooldownViewerMixin:OnHide()
	ManagedFrameMixin.OnHide(self);
	CooldownViewerCooldownMixin.OnHide(self);
end

function EssentialCooldownViewerMixin:OnEvent(event, ...)
	CooldownViewerCooldownMixin.OnEvent(self, event, ...);
end

---------------------------------------------------------------------------------------------------
UtilityCooldownViewerMixin = CreateFromMixins(CooldownViewerCooldownMixin, EditModeCooldownViewerSystemMixin, ManagedFrameMixin, GridLayoutFrameMixin);

function UtilityCooldownViewerMixin:OnLoad()
	EditModeCooldownViewerSystemMixin.OnSystemLoad(self);
	CooldownViewerCooldownMixin.OnLoad(self);
end

function UtilityCooldownViewerMixin:OnShow()
	LayoutMixin.OnShow(self);
	ManagedFrameMixin.OnShow(self);
	CooldownViewerCooldownMixin.OnShow(self);
end

function UtilityCooldownViewerMixin:OnHide()
	ManagedFrameMixin.OnHide(self);
	CooldownViewerCooldownMixin.OnHide(self);
end

function UtilityCooldownViewerMixin:OnEvent(event, ...)
	CooldownViewerCooldownMixin.OnEvent(self, event, ...);
end

---------------------------------------------------------------------------------------------------
-- Base Mixin for BuffIcon and BuffBar Cooldown Viewers.
CooldownViewerBuffMixin = CreateFromMixins(CooldownViewerMixin);

function CooldownViewerBuffMixin:OnShow()
	CooldownViewerMixin.OnShow(self);
end

function CooldownViewerBuffMixin:OnHide()
	CooldownViewerMixin.OnHide(self);
end

function CooldownViewerBuffMixin:OnEvent(event, ...)
	CooldownViewerMixin.OnEvent(self, event, ...);
end

---------------------------------------------------------------------------------------------------
BuffIconCooldownViewerMixin = CreateFromMixins(CooldownViewerBuffMixin, EditModeCooldownViewerSystemMixin, ManagedFrameMixin, GridLayoutFrameMixin);

function BuffIconCooldownViewerMixin:OnLoad()
	EditModeCooldownViewerSystemMixin.OnSystemLoad(self);
	CooldownViewerBuffMixin.OnLoad(self);
end

function BuffIconCooldownViewerMixin:OnShow()
	LayoutMixin.OnShow(self);
	ManagedFrameMixin.OnShow(self);
	CooldownViewerBuffMixin.OnShow(self);
end

function BuffIconCooldownViewerMixin:OnHide()
	ManagedFrameMixin.OnHide(self);
	CooldownViewerBuffMixin.OnHide(self);
end

function BuffIconCooldownViewerMixin:OnEvent(event, ...)
	CooldownViewerBuffMixin.OnEvent(self, event, ...);
end

function BuffIconCooldownViewerMixin:GetStride(cooldownIDs)
	-- Ensure there is only ever one row/column (based on orientation)
	return self:GetItemCount(cooldownIDs);
end

---------------------------------------------------------------------------------------------------
BuffBarCooldownViewerMixin = CreateFromMixins(CooldownViewerBuffMixin, EditModeCooldownViewerSystemMixin, GridLayoutFrameMixin);

function BuffBarCooldownViewerMixin:OnLoad()
	EditModeCooldownViewerSystemMixin.OnSystemLoad(self);
	CooldownViewerBuffMixin.OnLoad(self);

	self.barContent = Enum.CooldownViewerBarContent.IconAndName;
	self.baseBarWidth = 220;
	self.barWidthScale = 1;
end

function BuffBarCooldownViewerMixin:OnShow()
	LayoutMixin.OnShow(self);
	CooldownViewerBuffMixin.OnShow(self);
end

function BuffBarCooldownViewerMixin:OnHide()
	CooldownViewerBuffMixin.OnHide(self);
end

function BuffBarCooldownViewerMixin:OnEvent(event, ...)
	CooldownViewerBuffMixin.OnEvent(self, event, ...);
end

function BuffBarCooldownViewerMixin:GetStride(cooldownIDs)
	-- Ensure there is only ever one row/column (based on orientation)
	return self:GetItemCount(cooldownIDs);
end

function BuffBarCooldownViewerMixin:OnAcquireItemFrame(itemFrame)
	CooldownViewerBuffMixin.OnAcquireItemFrame(self, itemFrame);

	itemFrame:SetBarContent(self.barContent);
	itemFrame:SetBarWidth(self:GetBarWidth());
end

function BuffBarCooldownViewerMixin:SetBarContent(barContent)
	self.barContent = barContent;

	for itemFrame in self.itemFramePool:EnumerateActive() do
		itemFrame:SetBarContent(barContent);
	end
end

function BuffBarCooldownViewerMixin:SetBarWidthScale(barWidthScale)
	-- using a "reasonably small value that could be a scale" as the max, because you can go over 100% scale.
	assertsafe(barWidthScale and barWidthScale > 0 and barWidthScale <= 3, "barWidthScale should be a percentage");

	self.barWidthScale = barWidthScale;
end

function BuffBarCooldownViewerMixin:GetBarWidth()
	return self.baseBarWidth * self.barWidthScale;
end

function BuffBarCooldownViewerMixin:GetPandemicStateFrameTemplate()
	-- override as needed
	return "CooldownPandemicBarFXTemplate";
end

function BuffBarCooldownViewerMixin:AnchorPandemicStateFrame(frame, cooldownItem)
	-- Override as needed
	frame:SetPoint("TOPLEFT", cooldownItem.Bar, "TOPLEFT", -9, 10);
	frame:SetPoint("BOTTOMRIGHT", cooldownItem.Bar, "BOTTOMRIGHT", 9, -10);
	frame:SetFrameLevel(cooldownItem.Bar:GetFrameLevel() + 1);
end

function BuffBarCooldownViewerMixin:GetAdditionalPaddingOffset()
	return -2;
end

CooldownViewerItemDebuffBorderMixin = {};

function CooldownViewerItemDebuffBorderMixin:UpdateFromAuraData(auraData)
	if auraData then
		self:Show();
		AuraUtil.SetAuraBorderAtlasFromAura(self.Texture, auraData);
	else
		self:Hide();
	end
end

