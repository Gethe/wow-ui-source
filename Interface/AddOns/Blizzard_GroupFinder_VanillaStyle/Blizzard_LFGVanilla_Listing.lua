-------------------------------------------------------
----------Constants
-------------------------------------------------------
local LFGLISTING_VIEWSTATE_CATEGORIES = 1;
local LFGLISTING_VIEWSTATE_ACTIVITIES = 2;
local LFGLISTING_VIEWSTATE_LOCKED = 3;

local LFGLISTING_BUTTONTYPE_ACTIVITYGROUP = 1;
local LFGLISTING_BUTTONTYPE_ACTIVITY = 2;

local VOICE_CHAT_ROW_HEIGHT = 36;

local IN_SET_CATEGORY_SELECTION = false; -- Baby hack. This bool will be true when we're in code triggered by LFGListingMixin:SetCategorySelection. Useful for downstream effects.
local PENDING_LISTING_UPDATE = false; -- Will be true after the player fires off an update to their listing from the UI. Used to determine what feedback we should give.
local LFGVoiceChat = import(".Blizzard_LFGVanilla_VoiceChat");

local VOICE_CHAT_MODE_ORDER = {
	Enum.LFGEntryVoiceMode.None,
	Enum.LFGEntryVoiceMode.Discord,
	Enum.LFGEntryVoiceMode.Legacy,
	Enum.LFGEntryVoiceMode.Custom,
};

-------------------------------------------------------
----------LFGListingMixin
-------------------------------------------------------
LFGListingMixin = {};

function LFGListingMixin:OnLoad()
	self:RegisterEvent("CVAR_UPDATE");
	self:RegisterEvent("GROUP_LEFT");
	self:RegisterEvent("GROUP_ROSTER_UPDATE");
	self:RegisterEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE");
	self:RegisterEvent("LFG_LIST_AVAILABILITY_UPDATE");
	self:RegisterEvent("LFG_LIST_ENTRY_EXPIRED_TOO_MANY_PLAYERS");
	self:RegisterEvent("LFG_LIST_ENTRY_EXPIRED_TIMEOUT");
	self:RegisterEvent("LFG_LIST_ROLE_UPDATE");
	self:RegisterEvent("PARTY_LEADER_CHANGED");
	self:RegisterEvent("PLAYER_ROLES_ASSIGNED");
	self:RegisterEvent("UPDATE_INSTANCE_INFO");

	self.activities = {};
	self.selectedActivities = 0;
	self.categorySelection = nil;
	self.dirty = false;
	self.viewState = LFGLISTING_VIEWSTATE_ACTIVITIES;
	self.savedInstances = {};
	if self.ActivityView.VoiceChatDropdown then
		self.voiceMode = Enum.LFGEntryVoiceMode.None;
		self.ActivityView.VoiceChatDropdown:SetWidth(220);
		self.ActivityView.VoiceChatLabel:SetPoint("RIGHT", self.ActivityView.VoiceChatDropdown, "LEFT", -8, 0);
		self.ActivityView.VoiceChatDropdown:SetDefaultText(LFGVoiceChat.VoiceModeLabels[self.voiceMode]);
		self.ActivityView.VoiceChatDropdown:SetupMenu(function(dropdown, rootDescription)
			rootDescription:SetTag("MENU_LFG_LISTING_VOICE_CHAT");

			local function IsSelected(voiceMode)
				return self.voiceMode == voiceMode;
			end

			local function SetSelected(voiceMode)
				self.voiceMode = voiceMode;
				self:SetDirty(true);
			end

			local isDiscordVoiceEnabled = C_Discord.IsVoiceEnabled();
			for _, voiceMode in ipairs(VOICE_CHAT_MODE_ORDER) do
				if voiceMode ~= Enum.LFGEntryVoiceMode.Discord or isDiscordVoiceEnabled then
					rootDescription:CreateRadio(LFGVoiceChat.VoiceModeLabels[voiceMode], IsSelected, SetSelected, voiceMode);
				end
			end
		end);
	end

	self:ClearUI();
	self:LoadSoloRolesOnStartup();
	self:UpdateFrameView();

	-- Update UI elements for modern
	if LFGVANILLA_SETTING_MODERN_STYLE then
		self.TitleContainer.TitleText:SetText(LFG_TITLE);
		if self.Inset.Bg then
			self.Inset.Bg:Hide();
		end
	end

	self:RegisterForTransitions();
end

function LFGListingMixin:OnEvent(event, ...)
	if ( event == "CVAR_UPDATE" ) then
		local name = ...;
		if name == "disableSuggestedLevelActivityFilter" then
			self:ActivityFiltersChanged();
		end
	elseif ( event == "GROUP_LEFT" ) then
		local partyCategory, partyGUID = ...;
		if ( partyCategory == LE_PARTY_CATEGORY_HOME and not C_LFGList.HasActiveEntryInfo() ) then
			-- If we just left a party and we don't have an activeEntry, assume that
			-- any activeEntry information we have was inherited from the group and should probably be thrown out.
			self:ClearCategorySelection();
		end
	elseif ( event == "GROUP_ROSTER_UPDATE" or event == "PARTY_LEADER_CHANGED" ) then
		self:UpdateFrameView();
	elseif ( event == "LFG_LIST_ACTIVE_ENTRY_UPDATE" ) then
		local createdNew = ...;
		self:LoadActiveEntry();
		if (C_LFGList.HasActiveEntryInfo()) then
			if ( createdNew or PENDING_LISTING_UPDATE ) then
				-- If this is either a brand new entry, or it was a manual update that we ourselves made, play a sound and swap to the browser.
				-- Notable case: if this is an update to an existing listing from our party leader, but we ourselves didn't do anything, don't deliver feedback.
				PlaySound(SOUNDKIT.PVP_ENTER_QUEUE);
				LFGParentFrame_SearchActiveEntry();
			end
		else
			if ( PENDING_LISTING_UPDATE ) then
				-- Play sound, only if the update was manual.
				PlaySound(SOUNDKIT.LFG_DENIED);
			end
			self:SetDirty(self:IsAnyActivitySelected());
		end
		PENDING_LISTING_UPDATE = false;
	elseif ( event == "LFG_LIST_AVAILABILITY_UPDATE" ) then
		-- If available activities change, attempt a "soft reset" back to category selection. Then reload the active entry, if there is one.
		self:ClearCategorySelection();
		self:LoadActiveEntry();
	elseif ( event == "LFG_LIST_ENTRY_EXPIRED_TOO_MANY_PLAYERS" ) then
		if ( UnitIsGroupLeader("player", LE_PARTY_CATEGORY_HOME) ) then
			StaticPopup_Show("LFG_LIST_ENTRY_EXPIRED_TOO_MANY_PLAYERS");
		end
	elseif ( event == "LFG_LIST_ENTRY_EXPIRED_TIMEOUT" ) then
		if ( UnitIsGroupLeader("player", LE_PARTY_CATEGORY_HOME) ) then
			StaticPopup_Show("LFG_LIST_ENTRY_EXPIRED_TIMEOUT");
		end
	elseif ( event == "LFG_LIST_ROLE_UPDATE" ) then
		self:LoadSoloRoles();
	elseif ( event == "PLAYER_ROLES_ASSIGNED" ) then
		LFGListingRoleDropdown_SetupDropdown(self.GroupRoleButtons.RoleDropdown);
		LFGListingRoleIcon_UpdateRoleTexture(self.GroupRoleButtons.RoleIcon);
	elseif ( event == "UPDATE_INSTANCE_INFO" ) then
		self:FetchSavedInstances()
	end
end

function LFGListingMixin:OnShow()
	-- Baby hack... the selected tab texture doesn't blend well with the LFG texture, so move it down a hair when it's selected.
	LFGParentFrameTab1:SetPoint("BOTTOMLEFT", 16, 43);
	LFGParentFrameTab2:SetPoint("LEFT", LFGParentFrameTab1, "RIGHT", -14, 2);

	if (C_LFGList.HasActiveEntryInfo()) then
		self:LoadActiveEntry();
		self:LoadSoloRoles();
	else
		if self.ActivityView.VoiceChatDropdown and not self.dirty then
			self.voiceMode = C_VoiceChat.GetActiveChannelID() and (C_VoiceChat.GetActiveVoiceProviderID() == Enum.VoiceProviderID.Discord and Enum.LFGEntryVoiceMode.Discord or Enum.LFGEntryVoiceMode.Legacy) or Enum.LFGEntryVoiceMode.None;
			self.ActivityView.VoiceChatDropdown:GenerateMenu();
		end
		self:SetDirty(self:IsAnyActivitySelected());
	end

	RequestRaidInfo();

	self:UpdatePostButtonEnableState();
	self:UpdateBackButtonEnableState();

	LFGListingRoleDropdown_SetupDropdown(self.GroupRoleButtons.RoleDropdown);
	LFGListingRoleIcon_UpdateRoleTexture(self.GroupRoleButtons.RoleIcon);
end

function LFGListingMixin:UpdateFrameView()
	-- Content view.
	self.CategoryView:Hide();
	self.ActivityView:Hide();
	self.LockedView:Hide();
	if (not LFGListingUtil_CanEditListing()) then
		self.viewState = LFGLISTING_VIEWSTATE_LOCKED;
		self.LockedView:Show();
	elseif (not self.categorySelection) then
		self.viewState = LFGLISTING_VIEWSTATE_CATEGORIES;
		self.CategoryView:Show();
	else
		self.viewState = LFGLISTING_VIEWSTATE_ACTIVITIES;
		self.ActivityView:Show();
	end

	-- Role view.
	if (IsInGroup(LE_PARTY_CATEGORY_HOME)) then
		self.SoloRoleButtons:Hide();
		self.GroupRoleButtons:Show();
	else
		self.SoloRoleButtons:Show();
		self.GroupRoleButtons:Hide();
	end

	-- Buttons.
	self:UpdatePostButtonEnableState();
	self:UpdateBackButtonEnableState();
	self:UpdateNewPlayerFriendlyButtonEnableState();
	
	if InputUtil.IsGamepadUIEnabled() then
		if self.SoloRoleButtons:IsShown() then
			if self.CategoryView:IsShown() then
				local target = self.CategoryView.CategoryButtons[1];
				SmartNavigation_AddBidirectionalJumpNavigationOverride(self.SoloRoleButtons.Tank, SMART_NAV_INPUT_DIRECTION.DOWN, target);
				SmartNavigation_AddJumpNavigationOverride(self.SoloRoleButtons.Healer, SMART_NAV_INPUT_DIRECTION.DOWN, target);
				SmartNavigation_AddJumpNavigationOverride(self.SoloRoleButtons.DPS, SMART_NAV_INPUT_DIRECTION.DOWN, target);
				SmartNavigation_AddJumpNavigationOverride(self.NewPlayerFriendlyButton, SMART_NAV_INPUT_DIRECTION.DOWN, target);
			elseif self.ActivityView:IsShown() then
				local target = self.ActivityView.PlayStyleDropdown;
				SmartNavigation_AddBidirectionalJumpNavigationOverride(self.SoloRoleButtons.Tank, SMART_NAV_INPUT_DIRECTION.DOWN, target);
				SmartNavigation_AddJumpNavigationOverride(self.SoloRoleButtons.Healer, SMART_NAV_INPUT_DIRECTION.DOWN, target);
				SmartNavigation_AddJumpNavigationOverride(self.SoloRoleButtons.DPS, SMART_NAV_INPUT_DIRECTION.DOWN, target);
				SmartNavigation_AddJumpNavigationOverride(self.NewPlayerFriendlyButton, SMART_NAV_INPUT_DIRECTION.DOWN, target);
			end
		end
	end
end

function LFGListingMixin:ClearUI()
	self:ClearCategorySelection();
	C_LFGList.ClearCreationTextFields();
	self.ActivityView.Comment.EditBox:ClearFocus();
	if self.ActivityView.VoiceChatDropdown then
		self.voiceMode = Enum.LFGEntryVoiceMode.None;
		self.ActivityView.VoiceChatDropdown:GenerateMenu();
	end
	self:SetDirty(false);
end

function LFGListingMixin:SetDirty(state)
	self.dirty = state;
	self:UpdatePostButtonEnableState();
end

function LFGListingMixin:FetchSavedInstances()
	self.savedInstances = {};
	local numSavedInstances = GetNumSavedInstances();
	if ( numSavedInstances > 0 ) then
		for i=1, numSavedInstances do
			local instanceName, instanceID, _, difficultyID, _, _, _, _, _, _, encountersTotal, encountersCompleted, _, mapID = GetSavedInstanceInfo(i);
			self.savedInstances[i] = {};
			self.savedInstances[i].mapID = mapID;
			self.savedInstances[i].difficultyID = difficultyID;
			self.savedInstances[i].redirectedDifficultyID = C_RaidLocks.GetRedirectedDifficultyID(mapID, difficultyID);
			self.savedInstances[i].encountersCompleted = encountersCompleted;
			self.savedInstances[i].encountersTotal = encountersTotal;
		end
	end
end

function LFGListingMixin:GetSavedInstances()
	return self.savedInstances;
end

function LFGListingMixin:ActivityFiltersChanged()
	self:UpdateActivities();
	if (self.viewState == LFGLISTING_VIEWSTATE_CATEGORIES) then
		LFGListingCategorySelection_ActivityFiltersChanged(self.CategoryView);
	elseif (self.viewState == LFGLISTING_VIEWSTATE_ACTIVITIES) then
		LFGListingActivityView_ActivityFiltersChanged(self.ActivityView);
	end
end

-------------------------------------------------------
----------Active Entry
-------------------------------------------------------
function LFGListingMixin:LoadActiveEntry()
	local activeEntryInfo = C_LFGList.GetActiveEntryInfo();

	if (activeEntryInfo) then
		-- Set LFG settings
		local activityInfo = C_LFGList.GetActivityInfoTable(activeEntryInfo.activityIDs[1]);
		self:SetCategorySelection(activityInfo.categoryID); -- This will call UpdateActivities.
		C_LFGList.CopyActiveEntryInfoToCreationFields();
		self.NewPlayerFriendlyButton.CheckButton:SetChecked(activeEntryInfo.newPlayerFriendly);
		if self.ActivityView.VoiceChatDropdown then
			self.voiceMode = activeEntryInfo.voiceMode or Enum.LFGEntryVoiceMode.None;
			self.ActivityView.VoiceChatDropdown:GenerateMenu();
		end

		self:SetDirty(false);
	end
end

function LFGListingMixin:CreateOrUpdateListing()
	if (not self.dirty) then
		return;
	end

	local selectedActivityIDs = {};
	local hasSelectedActivity = false;
	local i = 1;
	for activityID, selected in pairs(self.activities) do
		if (selected) then
			hasSelectedActivity = true;
			selectedActivityIDs[i] = activityID;
			i = i+1;
		end
	end
	local newPlayerFriendlyEnabled = self.NewPlayerFriendlyButton.CheckButton:GetChecked();
	local selectedPlaystyle = self.ActivityView.generalPlaystyle;

	-- If group leader's voice provider preference is mismatched, switches group leader's preference to this selection.
	if hasSelectedActivity and self.ActivityView.VoiceChatDropdown and (not IsInGroup() or UnitIsGroupLeader("player")) then
		local voiceProvider;
		if self.voiceMode == Enum.LFGEntryVoiceMode.Discord then
			voiceProvider = Enum.VoiceProviderID.Discord;
		elseif self.voiceMode == Enum.LFGEntryVoiceMode.Legacy then
			voiceProvider = Enum.VoiceProviderID.Legacy;
		end
		if voiceProvider and tonumber(GetCVar("voiceProvider")) ~= voiceProvider then
			SetCVar("voiceProvider", voiceProvider);
		end
	end

	local saveSoloRoles = false;
	if (C_LFGList.HasActiveEntryInfo()) then
		if (hasSelectedActivity) then
			-- Update.
			PENDING_LISTING_UPDATE = true;
			C_LFGList.UpdateListing({
				activityIDs = selectedActivityIDs,
				newPlayerFriendly = newPlayerFriendlyEnabled,
				voiceMode = self.voiceMode,
			});
			saveSoloRoles = true;
		else
			-- Delete.
			PENDING_LISTING_UPDATE = true;
			C_LFGList.RemoveListing();
		end
	else
		if (hasSelectedActivity) then
			-- Create.
			PENDING_LISTING_UPDATE = true;
			C_LFGList.CreateListing({
				activityIDs = selectedActivityIDs,
				newPlayerFriendly = newPlayerFriendlyEnabled,
				generalPlaystyle = selectedPlaystyle,
				voiceMode = self.voiceMode,
			});
			saveSoloRoles = true;
		end
	end

	if (saveSoloRoles) then
		self:SaveSoloRoles();
	end
end

function LFGListingMixin:RemoveListing()
	PENDING_LISTING_UPDATE = true;
	C_LFGList.RemoveListing();
end

-------------------------------------------------------
----------Category Selection
-------------------------------------------------------
function LFGListingMixin:GetCategorySelection()
	return self.categorySelection;
end

function LFGListingMixin:SetCategorySelection(categoryID)
	IN_SET_CATEGORY_SELECTION = true;
	self.categorySelection = categoryID;
	self:UpdateActivities();
	self:UpdateFrameView();
	IN_SET_CATEGORY_SELECTION = false;
end

function LFGListingMixin:ClearCategorySelection()
	self.categorySelection = nil;
	self:UpdateActivities();
	self:UpdateFrameView();
end

-------------------------------------------------------
----------Activity Selection
-------------------------------------------------------
function LFGListingMixin:UpdateActivities()
	self:ClearActivities();
	if (self.categorySelection) then
		local categoryInfo = C_LFGList.GetLfgCategoryInfo(self.categorySelection);
		local activities = LFGUtil_GetFilteredActivities(self.categorySelection);
		for i=1, #activities do
			self:SetActivity(activities[i], false, true); -- Initialize to false, then overwrite later.
		end

		if (C_LFGList.HasActiveEntryInfo()) then
			local activeEntryInfo = C_LFGList.GetActiveEntryInfo();
			for i=1, #activeEntryInfo.activityIDs do
				self:SetActivity(activeEntryInfo.activityIDs[i], true);
			end
		elseif (categoryInfo.autoChooseActivity) then
			self:SetAllActivities(true);
		end
	end
end

function LFGListingMixin:ClearActivities()
	self.activities = {};
end

function LFGListingMixin:IsActivitySelected(activityID)
	return self.activities[activityID];
end

function LFGListingMixin:IsAnyActivitySelected()
	for activityID, selected in pairs(self.activities) do
		if selected then
			return true;
		end
	end
	return false;
end

function LFGListingMixin:IsAnyActivityForActivityGroupSelected(activityGroupID)
	for activityID, selected in pairs(self.activities) do
		if (LFGUtil_GetActivityGroupForActivity(activityID) == activityGroupID) then
			if selected then
				return true;
			end
		end
	end
	return false;
end


function LFGListingMixin:AreAllActivitiesSelected()
	for activityID, selected in pairs(self.activities) do
		if not selected then
			return false;
		end
	end
	return true;
end

function LFGListingMixin:AreAllActivitiesForActivityGroupSelected(activityGroupID)
	for activityID, selected in pairs(self.activities) do
		if (LFGUtil_GetActivityGroupForActivity(activityID) == activityGroupID) then
			if not selected then
				return false;
			end
		end
	end
	return true;
end

function LFGListingMixin:SetActivity(activityID, selected, allowCreate, userInput)
	if (not allowCreate and self.activities[activityID] == nil) then
		return;
	end

	if (selected ~= self.activities[activityID]) then
		if (selected) then
			self.selectedActivities = self.selectedActivities + 1;
		elseif (self.selectedActivities > 0) then
			self.selectedActivities = self.selectedActivities - 1;
		end
	end

	self.activities[activityID] = selected;

	self:UpdatePostButtonEnableState();
	if (userInput) then
		if (C_LFGList.HasActiveEntryInfo()) then
			self:SetDirty(true);
		else
			self:SetDirty(self:IsAnyActivitySelected());
		end
	end
end

function LFGListingMixin:SetAllActivities(selected, userInput)
	for activityID, _ in pairs(self.activities) do
		self:SetActivity(activityID, selected, false, userInput);
	end
end

function LFGListingMixin:SetAllActivitiesForActivityGroup(activityGroupID, selected, userInput)
	for activityID, _ in pairs(self.activities) do
		if (LFGUtil_GetActivityGroupForActivity(activityID) == activityGroupID) then
			self:SetActivity(activityID, selected, false, userInput);
		end
	end
end

function LFGListingMixin:ToggleActivity(activityID, allowCreate, userInput)
	self:SetActivity(activityID, not self:IsActivitySelected(activityID), allowCreate, userInput);
end

-------------------------------------------------------
----------Button Control
-------------------------------------------------------
function LFGListingMixin:UpdatePostButtonEnableState()
	if (not LFGListingUtil_CanEditListing()) then
		if (C_LFGList.HasActiveEntryInfo()) then
			self.PostButton.errorText = LFG_LIST_ONLY_LEADER_UPDATE;
		else
			self.PostButton.errorText = LFG_LIST_ONLY_LEADER_CREATE;
		end
		self.PostButton:SetEnabled(false);
		if self.myFooter then self.myFooter:Refresh(); end
		return;
	elseif (self.selectedActivities > Constants.LFGConstsExposed.GROUP_FINDER_MAX_ACTIVITY_CAPACITY) then
		self.PostButton.errorText = LFG_LIST_TOO_MANY_ACTIVITIES_SELECTED;
		self.PostButton:SetEnabled(false);
		if self.myFooter then self.myFooter:Refresh(); end
		return;
	elseif self.ActivityView.PlayStyleDropdown and not self.ActivityView.generalPlaystyle then
		self.PostButton.errorText = GROUP_FINDER_PLAYSTYLE_REQUIRED;
		self.PostButton:SetEnabled(false);
		if self.myFooter then self.myFooter:Refresh(); end
		return;
	end

	-- If our dirty flag is not set, disable the Post button.
	-- Alternatively, if we do not have an activeEntry, and also do not have any activities set, disable the Post button. (An initial listing needs at least one activity.)
	if (not self.dirty or (not C_LFGList.HasActiveEntryInfo() and not self:IsAnyActivitySelected())) then
		self.PostButton.errorText = nil;
		self.PostButton:SetEnabled(false);
		if self.myFooter then self.myFooter:Refresh(); end
		return;
	end

	if (not LFGListingActivityView_CanPostWithCurrentComment(self.ActivityView)) then
		self.PostButton.errorText = nil;
		self.PostButton:SetEnabled(false);
		if self.myFooter then self.myFooter:Refresh(); end
		return;
	end

	-- Check party size state.
	local allActivitiesHaveSpace = true;
	local minPlayerCountForActivities = 0;
	if (IsInGroup(LE_PARTY_CATEGORY_HOME)) then
		local groupCount = GetNumGroupMembers(LE_PARTY_CATEGORY_HOME);
		for activityID, selected in pairs(self.activities) do
			if (selected) then
				local activityInfo = C_LFGList.GetActivityInfoTable(activityID);
				local maxPlayers = activityInfo.maxNumPlayers;
				if (maxPlayers ~= 0) then
					if (maxPlayers <= groupCount) then
						allActivitiesHaveSpace = false;
					end
					if (maxPlayers < minPlayerCountForActivities or minPlayerCountForActivities == 0) then
						-- Note: Using 0 as the "uninitialized" default value.
						-- If minPlayerCountForActivities is 0, we haven't set it yet, so always overwrite it.
						minPlayerCountForActivities = maxPlayers;
					end
				end
			end
		end

		if (not allActivitiesHaveSpace) then
			self.PostButton.errorText = string.format(LFG_LIST_TOO_MANY_FOR_ACTIVITY, minPlayerCountForActivities);
			self.PostButton:SetEnabled(false);
			if self.myFooter then self.myFooter:Refresh(); end
			return;
		end
	end

	-- Success! Enable the button.
	self.PostButton.errorText = nil;
	self.PostButton:SetEnabled(true);
	if self.myFooter then self.myFooter:Refresh(); end
end

function LFGListingMixin:UpdateBackButtonEnableState()
	self.BackButton:SetEnabled(self.viewState == LFGLISTING_VIEWSTATE_ACTIVITIES);
end

function LFGListingMixin:UpdateNewPlayerFriendlyButtonEnableState()
	self.NewPlayerFriendlyButton.CheckButton:SetEnabled(LFGListingUtil_CanEditListing());
end

-------------------------------------------------------
----------Solo Role UI
-------------------------------------------------------
function LFGListingMixin:LoadSoloRolesOnStartup()
	local roles = C_LFGListRoles.GetSavedRoles();
	self.SoloRoleButtons.Tank.CheckButton:SetChecked(roles.tank);
	self.SoloRoleButtons.Healer.CheckButton:SetChecked(roles.healer);
	self.SoloRoleButtons.DPS.CheckButton:SetChecked(roles.dps);

	self:SaveSoloRoles();
end

function LFGListingMixin:LoadSoloRoles()
	local roles = C_LFGListRoles.GetRoles();
	self.SoloRoleButtons.Tank.CheckButton:SetChecked(roles.tank);
	self.SoloRoleButtons.Healer.CheckButton:SetChecked(roles.healer);
	self.SoloRoleButtons.DPS.CheckButton:SetChecked(roles.dps);
end

function LFGListingMixin:SaveSoloRoles()
	return C_LFGListRoles.SetRoles({
		tank   = self.SoloRoleButtons.Tank.CheckButton:GetChecked(),
		healer = self.SoloRoleButtons.Healer.CheckButton:GetChecked(),
		dps    = self.SoloRoleButtons.DPS.CheckButton:GetChecked(),
	});
end

-------------------------------------------------------
----------Group Role UI
-------------------------------------------------------
function LFGListingRoleDropdown_SetupDropdown(self)
	self:SetWidth(120);
	self:SetupMenu(function(dropdown, rootDescription)
		rootDescription:SetTag("MENU_LFG_LISTING_ROLE");

		local function IsSelected(value)
			return UnitGroupRolesAssigned("player") == value;
		end
		local function SetSelected(value)
			UnitSetRole("player", value);
		end

		rootDescription:CreateRadio(TANK, IsSelected, SetSelected, "TANK");
		rootDescription:CreateRadio(HEALER, IsSelected, SetSelected, "HEALER");
		rootDescription:CreateRadio(DAMAGER, IsSelected, SetSelected, "DAMAGER");
	end);
end

function LFGListingRoleIcon_UpdateRoleTexture(self)
	local currentRole = UnitGroupRolesAssigned("player");
	if (currentRole == "NONE") then
		self:Hide();
	else
		self:Show();
		self:GetNormalTexture():SetTexCoord(GetTexCoordsForRole(currentRole));
		self.Background:SetTexCoord(GetBackgroundTexCoordsForRole(currentRole));
		self.roleID = currentRole;
	end
end

-------------------------------------------------------
----------Role Check Button
-------------------------------------------------------
function LFGListingRolePollButton_OnLoad(self)
	self:RegisterEvent("PARTY_LEADER_CHANGED");
	self:RegisterEvent("PLAYER_ROLES_ASSIGNED");
	LFGListingRolePollButton_UpdateEnableState(self);
end

function LFGListingRolePollButton_OnEvent(self, event)
	if (event == "PARTY_LEADER_CHANGED") then
		LFGListingRolePollButton_UpdateEnableState(self);
	elseif (event == "PLAYER_ROLES_ASSIGNED") then
		LFGListingRolePollButton_UpdateEnableState(self);
	end
end

function LFGListingRolePollButton_OnClick(self, button)
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
	InitiateRolePoll();
end

function LFGListingRolePollButton_UpdateEnableState(self)
	if (IsInGroup() and (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player"))) then
		self:Enable();
	else
		self:Disable();
	end
end

-------------------------------------------------------
----------New Player Friendly Button
-------------------------------------------------------
function LFGListingNewPlayerFriendlyButtonCheckButton_OnShow(self)
	if (not C_LFGList.HasActiveEntryInfo()) then
		self:SetChecked(GetCVarBool("lfgNewPlayerFriendly"));
	end
end

function LFGListingNewPlayerFriendlyButtonCheckButton_OnClick(self, button)
	if ( self:GetChecked() ) then
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
		SetCVar("lfgNewPlayerFriendly", "1");
	else
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF);
		SetCVar("lfgNewPlayerFriendly", "0");
	end
	LFGListingFrame:SetDirty(true);
end

-------------------------------------------------------
----------Post Button
-------------------------------------------------------
function LFGListingPostButton_OnLoad(self)
	self:RegisterEvent("GROUP_ROSTER_UPDATE");
	self:RegisterEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE");
	LFGListingPostButton_UpdateText(self);
end

function LFGListingPostButton_OnEvent(self, event)
	if ( event == "GROUP_ROSTER_UPDATE" or event == "LFG_LIST_ACTIVE_ENTRY_UPDATE" ) then
		LFGListingPostButton_UpdateText(self);
	end
end

function LFGListingPostButton_OnClick(self, button)
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
	LFGListingFrame:CreateOrUpdateListing();
end

function LFGListingPostButton_UpdateText(self)
	if (C_LFGList.HasActiveEntryInfo()) then
		self:SetText(LFG_POST_GROUP_UPDATE);
	elseif (IsInGroup(LE_PARTY_CATEGORY_HOME)) then
		self:SetText(LFG_POST_GROUP_PARTY);
	else
		self:SetText(LFG_POST_GROUP_SOLO);
	end
end

-------------------------------------------------------
----------Back Button
-------------------------------------------------------
function LFGListingBackButton_OnLoad(self)
	self:RegisterEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE");
	LFGListingBackButton_UpdateText(self);
end

function LFGListingBackButton_OnEvent(self, event)
	if ( event == "LFG_LIST_ACTIVE_ENTRY_UPDATE" ) then
		LFGListingBackButton_UpdateText(self);
	end
end

function LFGListingBackButton_OnClick(self, button)
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
	if (C_LFGList.HasActiveEntryInfo()) then
		LFGListingFrame:RemoveListing();
	else
		LFGListingFrame:ClearUI();
	end
end

function LFGListingBackButton_UpdateText(self)
	if (C_LFGList.HasActiveEntryInfo()) then
		self:SetText(LFG_LIST_UNLIST);
	else
		self:SetText(BACK);
	end
end

-------------------------------------------------------
----------Options Button
-------------------------------------------------------
LFGListingOptionsButton = { };

function LFGListingOptionsButton:OnLoad()
	self:SetupOptionsMenu();
end

function LFGListingOptionsButton:SetupOptionsMenu()
	self:SetupMenu(function(dropdown, rootDescription)
		rootDescription:SetTag("MENU_LFG_LISTING_SETTINGS");

		local function getIgnoreSelectedLevel()
			return GetCVarBool("disableSuggestedLevelActivityFilter");
		end;
		local function setIgnoreSelectedLevel()
			SetCVar("disableSuggestedLevelActivityFilter", not getIgnoreSelectedLevel());
		end;
		rootDescription:CreateCheckbox(LFG_LIST_IGNORE_SUGGESTED_LEVEL, getIgnoreSelectedLevel, setIgnoreSelectedLevel);
	end);
end

-------------------------------------------------------
----------Level Ranges Checkbox
-------------------------------------------------------
LFGListingLevelRangesCheckboxMixin = { };

function LFGListingLevelRangesCheckboxMixin:OnClick()
	SetCVar("disableSuggestedLevelActivityFilter", self:GetChecked());
end

-------------------------------------------------------
----------Category Selection
-------------------------------------------------------
function LFGListingCategorySelection_OnShow(self)
	LFGListingCategorySelection_UpdateCategoryButtons(self);
	SmartNavigation:SelectButton(self.CategoryButtons[1]);
end

function LFGListingCategorySelection_ActivityFiltersChanged(self)
	LFGListingCategorySelection_UpdateCategoryButtons(self);
end

function LFGListingCategorySelection_UpdateCategoryButtons(self)
	local categories = C_LFGList.GetAvailableCategories();
	local nextBtn = 1;

	--Update category buttons
	for i=1, #categories do
		local categoryID = categories[i];
		nextBtn = LFGListingCategorySelection_AddButton(self, nextBtn, categoryID);
	end

	--Hide any extra buttons
	for i=nextBtn, #self.CategoryButtons do
		self.CategoryButtons[i]:Hide();
	end
end

function LFGListingCategorySelection_AddButton(self, btnIndex, categoryID)
	local availableActivities = LFGUtil_GetFilteredActivities(categoryID);
	if ( #availableActivities == 0) then
		return btnIndex;
	end

	local categoryInfo = C_LFGList.GetLfgCategoryInfo(categoryID);

	local button = self.CategoryButtons[btnIndex];
	if ( not button ) then
		self.CategoryButtons[btnIndex] = CreateFrame("BUTTON", nil, self, "LFGListingCategoryTemplate");
		self.CategoryButtons[btnIndex]:SetPoint("TOP", self.CategoryButtons[btnIndex - 1], "BOTTOM", 0, -4);
		button = self.CategoryButtons[btnIndex];
	end

	button:SetText(categoryInfo.name);
	button.categoryID = categoryID;

	local atlasName = (LFGLISTING_CATEGORY_TEXTURES[categoryID] or LFGLISTING_CATEGORY_TEXTURE_DEFAULT);
	button.Icon:SetAtlas(atlasName);

	button:Show();

	return btnIndex + 1;
end

function LFGListingCategorySelectionButton_OnClick(self)
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
	LFGListingFrame:SetCategorySelection(self.categoryID);
end

-------------------------------------------------------
----------Activity Selection
-------------------------------------------------------
function LFGListingActivityView_OnLoad(self)
	self.commentRequired = false;

	local view = CreateScrollBoxListTreeListView(0);

	view:SetElementFactory(function(factory, node)
		local elementData = node:GetData();

		if (elementData.buttonType == LFGLISTING_BUTTONTYPE_ACTIVITYGROUP) then
			factory("LFGListingActivityRowTemplate", function(frame, unused)
				LFGListingActivityView_InitActivityGroupButton(frame, elementData, node:IsCollapsed());

				frame.CheckButton:SetScript("OnClick", function(button, buttonName, down)
					local node = button:GetParent():GetElementData();
					local parentFrame = view:FindFrame(node);
					local parentData = node:GetData();
					local activityGroupID = parentData.activityGroupID;
					local allSelected = LFGListingFrame:IsAnyActivityForActivityGroupSelected(activityGroupID);
					LFGListingFrame:SetAllActivitiesForActivityGroup(activityGroupID, not allSelected, true);

					LFGListingActivityView_InitActivityGroupButton(parentFrame, parentData, node:IsCollapsed());
					for index, child in ipairs(node.nodes) do
						local childFrame = view:FindFrame(child);
						if (childFrame) then
							LFGListingActivityView_InitActivityButton(childFrame, child:GetData());
						end
					end
				end)

				frame.ExpandOrCollapseButton:SetScript("OnClick", function(button, buttonName, down)
					local node = button:GetParent():GetElementData();
					node:ToggleCollapsed(true);
					LFGListingActivityView_InitActivityGroupButton(view:FindFrame(node), node:GetData(), node:IsCollapsed());
				end)
			end)
		elseif (elementData.buttonType == LFGLISTING_BUTTONTYPE_ACTIVITY) then
			factory("LFGListingActivityRowTemplate", function(frame, unused)
				LFGListingActivityView_InitActivityButton(frame, elementData);

				frame.CheckButton:SetScript("OnClick", function(button, buttonName, down)
					local node = button:GetParent():GetElementData();
					local activityID = node:GetData().activityID;
					LFGListingFrame:ToggleActivity(activityID, false, true);

					if (node.parent) then
						local parentFrame = view:FindFrame(node.parent);
						if (parentFrame) then
							LFGListingActivityView_InitActivityGroupButton(parentFrame, node.parent:GetData(), node.parent:IsCollapsed());
						end
					end
				end)
			end)
		end
	end);

	view:SetPadding(4,4,4,4,0);
	view:SetElementExtent(self.ListingSpacingY);
	ScrollUtil.InitScrollBoxListWithScrollBar(self.ScrollBox, self.ScrollBar, view);

	local scrollBoxBottom = 88 + (self.VoiceChatDropdown and VOICE_CHAT_ROW_HEIGHT or 0);
	local scrollBoxAnchorsWithBar = {
		CreateAnchor("TOPLEFT", 0, self.ScrollBox.TopAnchorY),
		CreateAnchor("BOTTOMRIGHT", -28, scrollBoxBottom);
	};
	local scrollBoxAnchorsWithoutBar = {
		scrollBoxAnchorsWithBar[1],
		CreateAnchor("BOTTOMRIGHT", 0, scrollBoxBottom);
	};
	ScrollUtil.AddManagedScrollBarVisibilityBehavior(self.ScrollBox, self.ScrollBar, scrollBoxAnchorsWithBar, scrollBoxAnchorsWithoutBar);
end

function LFGListingActivityView_OnShow(self)
	local categoryID = LFGListingFrame:GetCategorySelection();
	local categoryInfo = C_LFGList.GetLfgCategoryInfo(categoryID);
	local isAccountSecured = C_LFGList.IsPlayerAuthenticatedForLFG(categoryID);
	self.Comment.EditBox:ClearFocus();
	if (categoryInfo.autoChooseActivity) then
		-- For auto-choose activity categories, we're going to check everything, so only show the comment.
		if self.BarComponents then
			for i, component in ipairs(self.BarComponents) do
				component:Hide();
			end
		end
		self.ScrollBox:Hide();
		self.commentRequired = true;
		self.Comment:ClearAllPoints();
		self.Comment:SetPoint("CENTER", 0, 20);
		self.Comment:SetHeight(110);
		self.Comment.EditBox.Instructions:SetText(isAccountSecured and DESCRIPTION_OF_YOUR_GROUP_MANDATORY or LFG_AUTHENTICATOR_DESCRIPTION_BOX);
		self.Comment.EditBox:SetEnabled(isAccountSecured);
		if (IN_SET_CATEGORY_SELECTION) then -- If this is being invoked because the user is choosing a category, auto-select the comment box.
			self.Comment.EditBox:SetFocus();
		end
	else
		if self.BarComponents then
			for i, component in ipairs(self.BarComponents) do
				component:Show();
			end
		end
		self.ScrollBox:Show();
		self.commentRequired = false;
		self.Comment:ClearAllPoints();
		self.Comment:SetPoint("BOTTOM", 0, 19 + (self.VoiceChatDropdown and VOICE_CHAT_ROW_HEIGHT or 0));
		self.Comment:SetHeight(47);
		self.Comment.EditBox.Instructions:SetText(isAccountSecured and DESCRIPTION_OF_YOUR_GROUP or LFG_AUTHENTICATOR_DESCRIPTION_BOX);
		self.Comment.EditBox:SetEnabled(isAccountSecured);
	end

	if self.PlayStyleDropdown then
		self.PlayStyleDropdown:SetDefaultText(DISABLED_FONT_COLOR:WrapTextInColorCode(GROUP_FINDER_PLAYSTYLE_REQUIRED));
	end
	LFGListingActivityView_SetupPlayStyleDropdown(self);

	LFGListingActivityView_UpdateActivities(self);
	RunNextFrame(function()
		if self:IsShown() then
			local node = self.ScrollBox:GetDataProvider():Find(1, false);
			local target = self.ScrollBox:FindFrame(node).CheckButton;
			SmartNavigation:SelectButton(target);
		end
	end);
end

function LFGListingActivityView_SetupPlayStyleDropdown(self)
	if not self.PlayStyleDropdown then
		return;
	end

	local function IsSelected(generalPlaystyle)
		return self.generalPlaystyle == generalPlaystyle;
	end
	
	local function SetSelected(generalPlaystyle)
		LFGListingActivityView_OnPlayStyleSelectedInternal(self, generalPlaystyle);
	end

	self.PlayStyleDropdown:SetupMenu(function(dropdown, rootDescription)
		rootDescription:SetTag("MENU_LFG_FRAME_GROUP_PLAYSTYLE");

		rootDescription:CreateRadio(GetGeneralPlaystyleString(Enum.LFGEntryGeneralPlaystyle.Learning), IsSelected, SetSelected, Enum.LFGEntryGeneralPlaystyle.Learning);
		rootDescription:CreateRadio(GetGeneralPlaystyleString(Enum.LFGEntryGeneralPlaystyle.FunRelaxed), IsSelected, SetSelected, Enum.LFGEntryGeneralPlaystyle.FunRelaxed);
		rootDescription:CreateRadio(GetGeneralPlaystyleString(Enum.LFGEntryGeneralPlaystyle.FunSerious), IsSelected, SetSelected, Enum.LFGEntryGeneralPlaystyle.FunSerious);
		rootDescription:CreateRadio(GetGeneralPlaystyleString(Enum.LFGEntryGeneralPlaystyle.Expert), IsSelected, SetSelected, Enum.LFGEntryGeneralPlaystyle.Expert);
	end);
end

function LFGListingActivityView_OnPlayStyleSelectedInternal(self, generalPlaystyle)
	local previousPlaystyle = self.generalPlaystyle;
	self.generalPlaystyle = generalPlaystyle;
	local legacyLFGEntryPlaystyle = Enum.LFGEntryPlaystyle.None;

	self:GetParent():UpdatePostButtonEnableState();
end

function LFGListingActivityView_ActivityFiltersChanged(self)
	LFGListingActivityView_UpdateActivities(self);
end

function LFGListingActivityView_UpdateActivities(self)
	local function ActivitySortComparator(lhsNode, rhsNode)
		local lhs = lhsNode:GetData();
		local rhs = rhsNode:GetData();

		if (lhs.orderIndex ~= rhs.orderIndex) then
			return lhs.orderIndex > rhs.orderIndex;
		elseif (lhs.maxLevel ~= rhs.maxLevel) then
			if (lhs.maxLevel == 0 or rhs.maxLevel == 0) then
				return lhs.maxLevel == 0;
			end
			return lhs.maxLevel > rhs.maxLevel;
		elseif (lhs.minLevel ~= rhs.minLevel) then
			return lhs.minLevel > rhs.minLevel;
		else
			return strcmputf8i(lhs.name, rhs.name) < 0;
		end
	end
	local function ActivityGroupSortComparator(lhsNode, rhsNode)
		local lhs = lhsNode:GetData();
		local rhs = rhsNode:GetData();

		if (lhs.buttonType ~= rhs.buttonType) then return lhs.buttonType > rhs.buttonType; -- If we have any free-floating activities, put them above any activity groups.
		elseif (lhs.orderIndex ~= rhs.orderIndex) then return lhs.orderIndex < rhs.orderIndex;
		elseif (lhs.buttonType == LFGLISTING_BUTTONTYPE_ACTIVITY) then return ActivitySortComparator(lhsNode, rhsNode);
		else return strcmputf8i(lhs.name, rhs.name) < 0;
		end
	end

	if self.LevelRangesCheckbox then
		self.LevelRangesCheckbox.Checkbox:SetChecked(GetCVarBool("disableSuggestedLevelActivityFilter"));
	end

	local categoryID = LFGListingFrame:GetCategorySelection();
	local dataProvider = CreateTreeDataProvider();

	-- Handle any activities without a group first.
	do
		local activities = LFGUtil_GetFilteredActivities(categoryID, 0);

		for _, activityID in ipairs(activities) do
			local activityInfo = C_LFGList.GetActivityInfoTable(activityID);
			local name = LFGUtil_GetActivityInfoName(activityInfo);
			dataProvider:Insert({
				buttonType = LFGLISTING_BUTTONTYPE_ACTIVITY,
				activityID = activityID,
				name = name,
				minLevel = activityInfo.minLevelSuggestion,
				maxLevel = activityInfo.maxLevelSuggestion,
				orderIndex = activityInfo.orderIndex,
			});
		end
	end

	local playerLevel = UnitLevel("player");
	-- Now loop over groups and handle each of them.
	local activityGroups = C_LFGList.GetAvailableActivityGroups(categoryID);
	local isMultiActivityGroup = #activityGroups > 1;
	for _, activityGroupID in ipairs(activityGroups) do
		local activities = LFGUtil_GetFilteredActivities(categoryID, activityGroupID);
		if (#activities > 0) then
			local groupName, groupOrderIndex = C_LFGList.GetActivityGroupInfo(activityGroupID);
			local groupTree = dataProvider:Insert({
				buttonType = LFGLISTING_BUTTONTYPE_ACTIVITYGROUP,
				activityGroupID = activityGroupID,
				name = groupName,
				orderIndex = groupOrderIndex,
				showExpandCollapseButton = isMultiActivityGroup,
			});

			local hasSuggestedActivity = false;
			for _, activityID in ipairs(activities) do
				local activityInfo = C_LFGList.GetActivityInfoTable(activityID);
				local name = LFGUtil_GetActivityInfoName(activityInfo);

				groupTree:Insert({
					buttonType = LFGLISTING_BUTTONTYPE_ACTIVITY,
					activityID = activityID,
					name = name,
					minLevel = activityInfo.minLevelSuggestion,
					maxLevel = activityInfo.maxLevelSuggestion,
					orderIndex = activityInfo.orderIndex
				});

				if (playerLevel and not hasSuggestedActivity) then
					hasSuggestedActivity = activityInfo.minLevelSuggestion <= playerLevel and playerLevel <= activityInfo.maxLevelSuggestion;
				end
			end
			if (playerLevel and not hasSuggestedActivity and isMultiActivityGroup) then
				groupTree:SetCollapsed(true);
			end
			groupTree:SetSortComparator(ActivitySortComparator);
		end
	end

	dataProvider:SetSortComparator(ActivityGroupSortComparator);

	self.ScrollBox:SetDataProvider(dataProvider);
end

function LFGListingActivityView_InitActivityGroupButton(button, elementData, isCollapsed)
	-- Controls
	button.ExpandOrCollapseButton:SetShown(elementData.showExpandCollapseButton);
	if (elementData.showExpandCollapseButton) then
		button.CheckButton:SetPoint("LEFT", button.ExpandOrCollapseButton, "RIGHT", 4, 0);
	else
		button.CheckButton:SetPoint("LEFT", button.ExpandOrCollapseButton, "LEFT", 4, 0);
	end

	if (isCollapsed) then
		button.ExpandOrCollapseButton:SetNormalTexture("Interface\\Buttons\\UI-PlusButton-Up");
	else
		button.ExpandOrCollapseButton:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-Up");
	end

	local allActivitiesSelected = LFGListingFrame:AreAllActivitiesForActivityGroupSelected(elementData.activityGroupID);
	local anyActivitySelected = LFGListingFrame:IsAnyActivityForActivityGroupSelected(elementData.activityGroupID);
	if (allActivitiesSelected) then
		button.CheckButton:SetChecked(true);
		button.CheckButton:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check");
		button.CheckButton:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled");
	elseif (anyActivitySelected) then
		button.CheckButton:SetChecked(true);
		button.CheckButton:SetCheckedTexture("Interface\\Buttons\\UI-MultiCheck-Up");
		button.CheckButton:SetDisabledCheckedTexture("Interface\\Buttons\\UI-MultiCheck-Disabled");
	else
		button.CheckButton:SetChecked(false);
		button.CheckButton:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check");
		button.CheckButton:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled");
	end

	-- Name
	button.NameButton.Name:SetWidth(0);
	button.NameButton.Name:SetText(elementData.name);
	button.NameButton.Name:SetFontObject(LFGActivityHeader);
	button.NameButton:SetWidth(button.NameButton.Name:GetWidth());

	-- Instance Lock Warning
	button.InstanceLockWarningIcon:Hide();

	-- Level
	button.Level:Hide();
end

function LFGListingActivityView_InitActivityButton(button, elementData)
	-- Controls
	button.ExpandOrCollapseButton:Hide();
	button.CheckButton:SetPoint("LEFT", button.ExpandOrCollapseButton, "RIGHT", 4, 0);

	button.CheckButton:SetChecked(LFGListingFrame:IsActivitySelected(elementData.activityID));
	button.CheckButton:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check");
	button.CheckButton:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled");

	-- Name
	button.NameButton.Name:SetWidth(0);
	button.NameButton.Name:SetText(elementData.name);
	local playerLevel = UnitLevel("player");
	local fontObject = LFGActivityEntry;
	if (elementData.maxLevel ~= 0 and elementData.maxLevel < playerLevel) then
		fontObject = LFGActivityEntryTrivial;
	elseif (elementData.minLevel ~= 0 and elementData.minLevel > playerLevel) then
		fontObject = LFGActivityEntryDifficult;
	end
	button.NameButton.Name:SetFontObject(fontObject);
	button.Level:SetFontObject(fontObject);
	button.NameButton:SetWidth(button.NameButton.Name:GetWidth());

	-- Instance Lock Warning
	button.InstanceLockWarningIcon:Hide();
	local activityInfo = C_LFGList.GetActivityInfoTable(elementData.activityID);
	local savedInstances = LFGListingFrame:GetSavedInstances();
	if (activityInfo and savedInstances) then
		for i, instance in pairs(savedInstances) do
			if (activityInfo.mapID and activityInfo.difficultyID and (activityInfo.mapID == instance.mapID)) then
				local isSameInstanceDifficulty = activityInfo.difficultyID == instance.difficultyID;
				local isInstanceLockShared = instance.redirectedDifficultyID == activityInfo.redirectedDifficultyID;
				local isInstanceInProgressOrCompleted = (instance.encountersCompleted > 0) and (instance.encountersTotal > 0);

				if (isInstanceInProgressOrCompleted and (isSameInstanceDifficulty or isInstanceLockShared)) then
					button.InstanceLockWarningIcon.encountersCompleted = instance.encountersCompleted;
					button.InstanceLockWarningIcon.encountersTotal = instance.encountersTotal;
					button.InstanceLockWarningIcon:Show();
				end
			end
		end
	end

	-- Level
	button.Level:Show();
	if ( elementData.minLevel == elementData.maxLevel or elementData.maxLevel == 0 ) then
		if (elementData.minLevel == 0) then
			button.Level:SetText("");
		else
			button.Level:SetText(format(LFD_LEVEL_FORMAT_SINGLE, elementData.minLevel));
		end
	else
		button.Level:SetText(format(LFD_LEVEL_FORMAT_RANGE, elementData.minLevel, elementData.maxLevel));
	end
end

function LFGListingActivityView_CanPostWithCurrentComment(self)
	if (self.commentRequired) then
		local commentText = LFGListingComment_GetComment(self.Comment);
		return commentText and commentText ~= "";
	end

	return true;
end

-------------------------------------------------------
----------Comment
-------------------------------------------------------
function LFGListingComment_OnTextChanged(self, userInput)
	if (userInput) then
		LFGListingFrame:SetDirty(true);
	end
end

function LFGListingComment_OnMouseDown(self, button)
	if (not self.EditBox:IsEnabled() and not C_LFGList.IsPlayerAuthenticatedForLFG(LFGListingFrame:GetCategorySelection())) then
		StaticPopup_Show("GROUP_FINDER_AUTHENTICATOR_POPUP");
	end
end

function LFGListingComment_GetComment(self)
	return self.EditBox:GetText();
end

-------------------------------------------------------
----------Locked View
-------------------------------------------------------
function LFGListingLockedView_OnLoad(self)
	self:RegisterEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE");
	self.framePool = CreateFramePool("Button", self, "LFGListingLockedViewActivityTemplate")
	self.maxActivityLines = 13; -- Max number of activity lines to show.
	LFGListingLockedView_RefreshContent(self);
end

function LFGListingLockedView_OnEvent(self, event)
	if (event == "LFG_LIST_ACTIVE_ENTRY_UPDATE") then
		LFGListingLockedView_RefreshContent(self);
	end
end

function LFGListingLockedView_RefreshContent(self)
	self.framePool:ReleaseAll();

	if (not C_LFGList.HasActiveEntryInfo()) then
		self.ErrorText:SetText(LFG_LIST_ONLY_LEADER_CREATE);
		self.ActivityText:Hide();
	else
		self.ErrorText:SetText(LFG_LIST_ONLY_LEADER_UPDATE);
		self.ActivityText:Show();

		local activeEntryInfo = C_LFGList.GetActiveEntryInfo();
		local organizedActivities = LFGUtil_OrganizeActivitiesByActivityGroup(activeEntryInfo.activityIDs);
		local activityGroupIDs = GetKeysArray(organizedActivities);
		LFGUtil_SortActivityGroupIDs(activityGroupIDs);
		local numVerboseLines = 0; -- Predicted number of lines if we use verbose mode...
		for _, activityGroupID in ipairs(activityGroupIDs) do
			if (activityGroupID ~= 0) then
				numVerboseLines = numVerboseLines + 1;
			end
			numVerboseLines = numVerboseLines + #organizedActivities[activityGroupID];
		end
		local verboseMode = numVerboseLines <= self.maxActivityLines;

		local lastFrame = nil;
		for _, activityGroupID in ipairs(activityGroupIDs) do
			local activityIDs = organizedActivities[activityGroupID];
			if (activityGroupID == 0) then -- Free-floating activities (no group)
				for _, activityID in ipairs(activityIDs) do
					local activityInfo = C_LFGList.GetActivityInfoTable(activityID);
					local frame = LFGListingLockedView_SafeAcquireFrame(self);
					if (not frame) then
						return;
					end

					LFGListingLockedView_SetLineContent(self, frame, LFGUtil_GetActivityInfoName(activityInfo), nil);

					if (lastFrame) then
						frame:SetPoint("TOPLEFT", lastFrame, "BOTTOMLEFT", 0, -2);
					else
						frame:SetPoint("TOPLEFT", self.ActivityText, "BOTTOMLEFT", 12, -6)
					end
					lastFrame = frame;
				end
			else -- Grouped activities
				if (verboseMode) then
					do
						local activityGroupName = C_LFGList.GetActivityGroupInfo(activityGroupID);
						local frame = LFGListingLockedView_SafeAcquireFrame(self);
						if (not frame) then
							return;
						end

						local lineText = activityGroupName.." "..HIGHLIGHT_FONT_COLOR:WrapTextInColorCode("("..string.format(LFGBROWSE_ACTIVITY_COUNT, #activityIDs)..")");
						LFGListingLockedView_SetLineContent(self, frame, lineText, nil);

						if (lastFrame) then
							frame:SetPoint("TOPLEFT", lastFrame, "BOTTOMLEFT", 0, -2);
						else
							frame:SetPoint("TOPLEFT", self.ActivityText, "BOTTOMLEFT", 12, -6)
						end
						lastFrame = frame;
					end
					for _, activityID in ipairs(activityIDs) do
						local activityInfo = C_LFGList.GetActivityInfoTable(activityID);
						local frame = LFGListingLockedView_SafeAcquireFrame(self);
						if (not frame) then
							return;
						end

						local lineText = string.format(LFG_LIST_INDENT, LFGUtil_GetActivityInfoName(activityInfo));
						LFGListingLockedView_SetLineContent(self, frame, lineText, nil);

						if (lastFrame) then
							frame:SetPoint("TOPLEFT", lastFrame, "BOTTOMLEFT", 0, -2);
						else
							frame:SetPoint("TOPLEFT", self.ActivityText, "BOTTOMLEFT", 12, -6)
						end
						lastFrame = frame;
					end
				else
					local activityGroupName = C_LFGList.GetActivityGroupInfo(activityGroupID);
					local frame = LFGListingLockedView_SafeAcquireFrame(self);
					if (not frame) then
						return;
					end

					local lineText = activityGroupName.." "..HIGHLIGHT_FONT_COLOR:WrapTextInColorCode("("..string.format(LFGBROWSE_ACTIVITY_COUNT, #activityIDs)..")");
					local tooltip = activityGroupName;
					for _, activityID in ipairs(activityIDs) do
						local activityInfo = C_LFGList.GetActivityInfoTable(activityID);
						tooltip = tooltip.."\n"..string.format(LFG_LIST_INDENT, LFGUtil_GetActivityInfoName(activityInfo));
					end
					LFGListingLockedView_SetLineContent(self, frame, lineText, tooltip);

					if (lastFrame) then
						frame:SetPoint("TOPLEFT", lastFrame, "BOTTOMLEFT", 0, -2);
					else
						frame:SetPoint("TOPLEFT", self.ActivityText, "BOTTOMLEFT", 12, -6)
					end
					lastFrame = frame;
				end
			end
		end
	end
end

function LFGListingLockedView_SafeAcquireFrame(self)
	if (self.framePool:GetNumActive() >= self.maxActivityLines) then
		return nil;
	else
		return self.framePool:Acquire();
	end
end

function LFGListingLockedView_SetLineContent(self, frame, text, tooltip)
	frame.Text:SetSize(0, 0);
	frame.Text:SetText(text);
	frame.tooltip = tooltip;
	frame:SetSize(frame.Text:GetWidth(), frame.Text:GetHeight());
	frame:Show();
end

-------------------------------------------------------
----------Util
-------------------------------------------------------
function LFGListingUtil_CanEditListing()
	return not IsInGroup(LE_PARTY_CATEGORY_HOME) or UnitIsGroupLeader("player", LE_PARTY_CATEGORY_HOME);
end

-------------------------------------------------------
----------Gamepad UI
-------------------------------------------------------
function LFGListingMixin:IsRoleSelected()
	for _, role in ipairs(self.SoloRoleButtons.RoleButtons) do
		if role.CheckButton:GetChecked() then
			return true;
		end
	end
	return false;
end

function LFGListingMixin:FocusGamepad()
	if self.lastFocus then
		SmartNavigation:SelectButton(self.lastFocus);
		self.lastFocus = nil;
		return;
	end
	if not self:IsRoleSelected() then
		SmartNavigation:SelectButton(self.SoloRoleButtons.RoleButtons[1]);
	else
		if self.CategoryView:IsShown() then
			SmartNavigation:SelectButton(self.CategoryView.CategoryButtons[1]);
		elseif self.ActivityView:IsShown() then
			RunNextFrame(function()
				if self:IsShown() then
					local firstData = self.ActivityView.ScrollBox:GetDataProvider():Find(1, false);
					SmartNavigation:SelectButton(self.ActivityView.ScrollBox:FindFrame(firstData).CheckButton);
				end
			end);
		end
	end
end

function LFGListingMixin:UnfocusGamepad()
	self.lastFocus = SmartNavigation:GetCurrentButton();
end

function LFGListingMixin:HandleBack()
	if LFGListingComment.EditBox:HasFocus() then
		LFGListingComment.EditBox:ClearFocus();
		if LFGListingComment.prevFocus then
			SmartNavigation:SelectButton(LFGListingComment.prevFocus);
			LFGListingComment.prevFocus = nil;
		end
		return true;
	end
	if LFGListingFrameBackButton:IsEnabled() then
		LFGListingFrameBackButton:Click();
		return true;
	end
	return false;
end

function LFGListingMixin:ConfigureBindings(footer)
	self.myFooter = footer;
	local listAction = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_LEFT, function() self.PostButton:Click(); end);
	listAction:SetLabelFunction(function()
		if (C_LFGList.HasActiveEntryInfo()) then
			return LFG_POST_GROUP_UPDATE;
		elseif (IsInGroup(LE_PARTY_CATEGORY_HOME)) then
			return LFG_POST_GROUP_PARTY;
		else
			return LFG_POST_GROUP_SOLO;
		end
	end);
	listAction:AddCondition(function() return self.PostButton:IsEnabled(); end);
	listAction:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ALWAYS);

	local noteAction = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_MENU_LEFT, function()
		if LFGListingComment.EditBox:HasFocus() then
			LFGListingComment.EditBox:ClearFocus();
			if LFGListingComment.prevFocus then
				SmartNavigation:SelectButton(LFGListingComment.prevFocus);
				LFGListingComment.prevFocus = nil;
			end
		else
			LFGListingComment.prevFocus = SmartNavigation:GetCurrentButton();
			SmartNavigation:SelectButton(LFGListingComment);
			LFGListingComment.EditBox:SetFocus();
		end
	end, LABEL_NOTE);
	noteAction:AddCondition(function() return LFGListingComment:IsShown(); end);
	noteAction:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ALWAYS);
	
	local enterSearchBox = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_MENU_RIGHT, function() SmartNavigation:SelectButton(self.ActivityView.PlayStyleDropdown); end, nil);
	enterSearchBox:SetCustomPromptFrame(self.ActivityView.DropdownIcon);
	local levelRangeBox = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_RIGHT_PRESS, function() self.ActivityView.LevelRangesCheckbox.Checkbox:Click(); end, nil);
	levelRangeBox:SetCustomPromptFrame(self.ActivityView.RangesIcon);

	footer:AddStandardSelectPrompt();
	footer:AddPromptedBinding(listAction);
	footer:AddPromptedBinding(noteAction);
	footer:AddPromptedBinding(enterSearchBox);
	footer:AddPromptedBinding(levelRangeBox);
	footer:AddStandardBackPrompt();
end

function LFGListingMixin:InitializeGamepad()
	LFGListingFrameBackButton:Hide();
	LFGListingFramePostButton:ClearAllPoints();
	LFGListingFramePostButton:SetPoint("BOTTOM", 0, 16);

	self.ActivityView.VoiceChatLabel:Hide();
	self.ActivityView.VoiceChatDropdown:Hide();
end

function LFGListingMixin:UninitializeGamepad()
	LFGListingFrameBackButton:Show();
	LFGListingFramePostButton:ClearAllPoints();
	LFGListingFramePostButton:SetPoint("BOTTOMRIGHT", -21, 16);

	self.ActivityView.VoiceChatLabel:Show();
	self.ActivityView.VoiceChatDropdown:Show();
end

function LFGListingMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitializeGamepad, self));
	InputUtil.RegisterGamepadUninit(self, GenerateClosure(self.UninitializeGamepad, self));
end
