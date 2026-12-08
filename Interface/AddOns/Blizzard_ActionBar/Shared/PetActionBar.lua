NUM_PET_ACTION_SLOTS = 10;

PET_DEFENSIVE_TEXTURE = "Interface\\Icons\\Ability_Defend";
PET_AGGRESSIVE_TEXTURE = "Interface\\Icons\\Ability_Racial_BloodRage";
PET_DEFENSIVEASSIST_TEXTURE = "Interface\\Icons\\Ability_Defend";
PET_PASSIVE_TEXTURE = "Interface\\Icons\\Ability_Seal";
PET_ASSIST_TEXTURE = "Interface\\Icons\\Ability_Hunter_Pet_Assist";
PET_ATTACK_TEXTURE = "Interface\\Icons\\Ability_GhoulFrenzy";
PET_FOLLOW_TEXTURE = "Interface\\Icons\\Ability_Tracking";
PET_WAIT_TEXTURE = "Interface\\Icons\\Spell_Nature_TimeStop";
PET_DISMISS_TEXTURE = "Interface\\Icons\\Spell_Shadow_Teleport";
PET_MOVE_TO_TEXTURE = "Interface\\Icons\\Ability_Hunter_Pet_Goto";

PET_ACTION_HIGHLIGHT_MARKS = {};

PetActionBarMixin = {};

local function HasPetActionHighlightMark(index)
	return PET_ACTION_HIGHLIGHT_MARKS[index];
end

function PetActionBarMixin:ClearPetActionHighlightMarks()
	PET_ACTION_HIGHLIGHT_MARKS = {};
end

function PetActionBarMixin:UpdatePetActionHighlightMarks(petAction)
	local petBarIndices = C_ActionBar.GetPetActionPetBarIndices(petAction);
	if petBarIndices then
		PET_ACTION_HIGHLIGHT_MARKS = tInvert(petBarIndices);
	else
		self:ClearPetActionHighlightMarks();
	end
end

function PetActionBarMixin:OnHide()
	self.mode = "none";
end

function PetActionBarMixin:OnLoad()
	self:RegisterEvent("PLAYER_CONTROL_LOST");
	self:RegisterEvent("PLAYER_CONTROL_GAINED");
	self:RegisterEvent("PLAYER_FARSIGHT_FOCUS_CHANGED");
	self:RegisterUnitEvent("UNIT_PET", "player");
	self:RegisterUnitEvent("UNIT_FLAGS", "pet");
	self:RegisterEvent("PET_BAR_UPDATE");
	self:RegisterEvent("PET_BAR_UPDATE_COOLDOWN");
	self:RegisterEvent("PET_BAR_UPDATE_USABLE");
	self:RegisterEvent("PET_UI_UPDATE");
	self:RegisterEvent("PLAYER_TARGET_CHANGED");
	self:RegisterEvent("UPDATE_VEHICLE_ACTIONBAR");
	self:RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED");
	self:RegisterUnitEvent("UNIT_AURA", "pet");
	self:Update();
	if ( PetHasActionBar() ) then
		self:Show();
		self:LockPetActionBar();
	end
end

function PetActionBarMixin:OnEvent(event, ...)
	if ( event == "PET_BAR_UPDATE" or event == "UNIT_PET" or event == "PET_UI_UPDATE" or event == "UPDATE_VEHICLE_ACTIONBAR") then
		if ( PetHasActionBar() and UnitIsVisible("pet") ) then
			self:Update();
			-- Show/Hide rerun the edit mode visibility and layout update, so skip them when the external shown state already matches.
			if not self.isShownExternal then
				self:Show();
			end
			self:LockPetActionBar();
			self:UpdateShownButtons();
		else
			self:UnlockPetActionBar();
			if self.isShownExternal then
				self:Hide();
			end
		end
	elseif ( event == "PLAYER_CONTROL_LOST" or event == "PLAYER_CONTROL_GAINED" or event == "PLAYER_FARSIGHT_FOCUS_CHANGED" or event == "PET_BAR_UPDATE_USABLE" or event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_MOUNT_DISPLAY_CHANGED" ) then
		self:Update(self);
	elseif ( (event == "UNIT_FLAGS") or (event == "UNIT_AURA") ) then
		self:Update();
	elseif ( event =="PET_BAR_UPDATE_COOLDOWN" ) then
		self:UpdateCooldowns();
	end
end

function PetActionBarMixin:OnUpdate(elapsed)
	if ( self.slideTimer and (self.slideTimer < self.timeToSlide) ) then
		self.completed = nil;
		self.slideTimer = self.slideTimer + elapsed;
	else
		self.completed = 1;
		if ( self.mode == "hide" ) then
			self:Hide();
		end
		self.mode = "none";
	end

	local rangeTimer = self.rangeTimer;
	if ( rangeTimer ) then
		rangeTimer = rangeTimer - elapsed;
		if ( rangeTimer <= 0 ) then
			for i=1, NUM_PET_ACTION_SLOTS, 1 do
				local name, texture, isToken, isActive, autoCastAllowed, autoCastEnabled, spellID, checksRange, inRange = GetPetActionInfo(i);
				ActionButton_UpdateRangeIndicator(self.actionButtons[i], checksRange, inRange);
			end
			rangeTimer = TOOLTIP_UPDATE_TIME;
		end
		self.rangeTimer = rangeTimer;
	end
end

function PetActionBarMixin:Update()
	local petActionButton;
	for i=1, NUM_PET_ACTION_SLOTS, 1 do
		petActionButton = self.actionButtons[i];
		petActionButton:UpdateButtonState();
		SharedActionButton_RefreshSpellHighlight(petActionButton, HasPetActionHighlightMark(i));
	end
	self:UpdateCooldowns();
	if ( not PetHasActionBar() and self.isShownExternal ) then
		--ControlReleased();
		self:Hide();
	end
	self.rangeTimer = -1;
end

function PetActionBarMixin:UpdateCooldowns()
	local tooltipOwner = GameTooltip:GetOwner();
	for i=1, NUM_PET_ACTION_SLOTS, 1 do
		local cooldown = self.actionButtons[i].cooldown;
		local start, duration, enable = GetPetActionCooldown(i);
		CooldownFrame_Set(cooldown, start, duration, enable);

		-- Update tooltip
		local actionButton = self.actionButtons[i];
		if ( tooltipOwner == actionButton ) then
			actionButton:OnEnter(actionButton);
		end
	end
end

function PetActionBarMixin:PetActionButtonDown(id)
	local button = self.actionButtons[id];
	if ( button:GetButtonState() == "NORMAL" ) then
		button:SetButtonState("PUSHED");
	end
	if (GetCVarBool("ActionButtonUseKeyDown")) then
		CastPetAction(id);
	end
end

function PetActionBarMixin:PetActionButtonUp(id)
	local button = self.actionButtons[id];
	if ( button:GetButtonState() == "PUSHED" ) then
		button:SetButtonState("NORMAL");
		if(not GetCVarBool("ActionButtonUseKeyDown")) then
			CastPetAction(id);
		end
	end
end

function PetActionBarMixin:LockPetActionBar()
	self.locked = 1;
end

function PetActionBarMixin:UnlockPetActionBar()
	self.locked = nil;
end

function PetActionBarMixin:ShouldShowBackgroundArt()
	return MainMenuBar:IsShown()
		and self:IsInDefaultPosition()
		and self:IsSystemSettingDefault(Enum.EditModeActionBarSetting.Orientation)
		and self:IsSystemSettingDefault(Enum.EditModeActionBarSetting.NumRows)
		and self:IsSystemSettingDefault(Enum.EditModeActionBarSetting.IconSize)
		and self:IsSystemSettingDefault(Enum.EditModeActionBarSetting.IconPadding);
end

function PetActionBarMixin:SetBackgroundArtShown(shown)
	if (self.BackgroundArtTextures)	then
		for index, texture in ipairs(self.BackgroundArtTextures) do
			texture:SetShown(shown);
		end
	end
end

function PetActionBarMixin:GamepadModeVisibilityHandler(externalVisibility)
	self:HideBase();
	EventRegistry:TriggerEvent("PetActionBar.GamepadVisibilityHandler", externalVisibility);
end

PetActionButtonMixin = {}

function PetActionButtonMixin:PetActionButtonMixin_OnLoad()
	SmallActionButtonMixin.SmallActionButtonMixin_OnLoad(self);

	self:RegisterForDrag("LeftButton", "RightButton");
	self:RegisterForClicks("AnyUp");
	self:RegisterEvent("UPDATE_BINDINGS");
	self:RegisterEvent("GAME_PAD_ACTIVE_CHANGED");
	self:SetHotkeys();
	self.cooldown:SetSwipeColor(0, 0, 0);
end

function PetActionButtonMixin:PetActionButtonMixin_OnShow()
	FlyoutButtonMixin.OnShow(self);
	QuickKeybindButtonTemplateMixin.QuickKeybindButtonOnShow(self);
end

function PetActionButtonMixin:PetActionButtonMixin_OnEvent(event, ...)
	if ( event == "UPDATE_BINDINGS" or event == "GAME_PAD_ACTIVE_CHANGED" ) then
		self:SetHotkeys();
		return;
	end
end

function PetActionButtonMixin:PetActionButtonMixin_PreClick()
	self:SetChecked(false);
end

function PetActionButtonMixin:PetActionButtonMixin_OnClick(button, down)
	QuickKeybindButtonTemplateMixin.QuickKeybindButtonOnClick(self, button, down);

	if ( not KeybindFrames_InQuickKeybindMode() ) then
		if ( IsModifiedClick() and IsModifiedClick("PICKUPACTION") ) then
			PickupPetAction(self:GetID());
			return;
		else
			if ( button == "LeftButton" ) then
				CastPetAction(self:GetID());
			else
				TogglePetAutocast(self:GetID());
			end
		end
	end
end

function PetActionButtonMixin:PetActionButtonMixin_OnDragStart()
	BaseActionButtonMixin.BaseActionButtonMixin_OnDragStart(self);

	if ( not Settings.GetValue("lockActionBars") or IsModifiedClick("PICKUPACTION")) then
		self:SetChecked(false);
		PickupPetAction(self:GetID());
		PetActionBar:Update();
	end
end

function PetActionButtonMixin:PetActionButtonMixin_OnReceiveDrag()
	local cursorType = GetCursorInfo();
	if (cursorType == "petaction") then
		self:SetChecked(false);
		PickupPetAction(self:GetID());
		PetActionBar:Update();
	end
end

function PetActionButtonMixin:PetActionButtonMixin_OnEnter()
	BaseActionButtonMixin.BaseActionButtonMixin_OnEnter(self);
	QuickKeybindButtonTemplateMixin.QuickKeybindButtonOnEnter(self);

	if ( not self.tooltipName ) then
		return;
	end

	local uber = GetCVar("UberTooltips");
	if ( uber == "0" and not KeybindFrames_InQuickKeybindMode() ) then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
		local bindingText = GetBindingText(GetBindingKey("BONUSACTIONBUTTON"..self:GetID()));
		if (bindingText and bindingText ~= "") then
			GameTooltip:SetText(self.tooltipName..NORMAL_FONT_COLOR_CODE.." ("..bindingText..")"..FONT_COLOR_CODE_CLOSE, 1.0, 1.0, 1.0);
		else
			GameTooltip:SetText(self.tooltipName, 1.0, 1.0, 1.0);
		end
		if ( self.tooltipSubtext ) then
			GameTooltip:AddLine(self.tooltipSubtext, 0.5, 0.5, 0.5, true);
		end
		GameTooltip:Show();
		self.UpdateTooltip = nil;
	else
		GameTooltip_SetDefaultAnchor(GameTooltip, self);
		if (GameTooltip:SetPetAction(self:GetID())) then
			self.UpdateTooltip = self.OnEnter;
		else
			self.UpdateTooltip = nil;
		end
	end
end

function PetActionButtonMixin:PetActionButtonMixin_OnLeave()
	QuickKeybindButtonTemplateMixin.QuickKeybindButtonOnLeave(self);
	BaseActionButtonMixin.BaseActionButtonMixin_OnLeave(self);

	GameTooltip:Hide();
end

function PetActionButtonMixin:PetActionButtonMixin_OnUpdate(elapsed)
	if ( self:IsFlashing() ) then
		local flashtime = self.flashtime;
		flashtime = flashtime - elapsed;

		if ( flashtime <= 0 ) then
			local overtime = -flashtime;
			if ( overtime >= ATTACK_BUTTON_FLASH_TIME ) then
				overtime = 0;
			end
			flashtime = ATTACK_BUTTON_FLASH_TIME - overtime;

			local flashTexture = self.Flash;
			if ( flashTexture:IsShown() ) then
				flashTexture:Hide();
			else
				flashTexture:Show();
			end
		end

		self.flashtime = flashtime;
	end
end

function PetActionButtonMixin:SetHotkeys()
	local binding = GetBindingText(GetBindingKey("BONUSACTIONBUTTON"..self:GetID()), true);
	local hotkey = self.HotKey;
	if ( binding == "" ) then
		hotkey:SetText(RANGE_INDICATOR);
		hotkey:Hide();
	else
		hotkey:SetText(binding);
		hotkey:Show();
	end
end

function PetActionButtonMixin:StartFlash()
	local wasFlashing = self.flashing;
	self.flashing = true;
	self.flashtime = 0;
	if not wasFlashing then
		self:UpdateFlashScript();
	end
end

function PetActionButtonMixin:StopFlash()
	local wasFlashing = self.flashing;
	self.flashing = false;
	self.Flash:Hide();
	if wasFlashing then
		self:UpdateFlashScript();
	end
end

-- Only a flashing button needs OnUpdate; running it on every button every frame is wasted work.
function PetActionButtonMixin:UpdateFlashScript()
	local flashScript = nil;
	if self.flashing then
		flashScript = self.PetActionButtonMixin_OnUpdate;
	end

	self:SetScript("OnUpdate", flashScript);
end

function PetActionButtonMixin:IsFlashing()
	return self.flashing;
end

-- Override for BaseActionButtonInfoMixin. 
function PetActionButtonMixin:HasAction()
    return GetPetActionInfo(self.index);
end

-- Override for BaseActionButtonInfoMixin.
function PetActionButtonMixin:GetActionButtonInfo()
	local name, texture, isToken, isActive, autoCastAllowed, autoCastEnabled, spellID = GetPetActionInfo(self.index);
	local info = {
		id = spellID,
		texture = texture,
		isActive = isActive,
		name = name,
		isToken = isToken,
		autoCastAllowed = autoCastAllowed,
		autoCastEnabled = autoCastEnabled
	};

	return info;
end

function PetActionButtonMixin:UpdateButtonState()
	local petActionButtonID = self:GetID();
	local name, texture, isToken, isActive, autoCastAllowed, autoCastEnabled, spellID = GetPetActionInfo(petActionButtonID);
	if ( not isToken ) then
		self.icon:SetTexture(texture);
		self.tooltipName = name;
	else
		self.icon:SetTexture(_G[texture]);
		self.tooltipName = _G[name];
	end
	self.isToken = isToken;
	if spellID then
		self.tooltipSubtext = C_Spell.GetSpellSubtext(spellID);
	end
	if ( isActive ) then
		if ( IsPetAttackAction(petActionButtonID) ) then
			self:StartFlash();
			-- the checked texture looks a little confusing at full alpha (looks like you have an extra ability selected)
			self:GetCheckedTexture():SetAlpha(0.5);
		else
			self:StopFlash();
			self:GetCheckedTexture():SetAlpha(1.0);
		end
		self:SetChecked(true);
	else
		self:StopFlash();
		self:SetChecked(false);
	end
	self.AutoCastOverlay:SetShown(autoCastAllowed);
	self.AutoCastOverlay:ShowAutoCastEnabled(autoCastEnabled);
	if ( texture ) then
		if ( GetPetActionSlotUsable(petActionButtonID) ) then
			self.icon:SetVertexColor(1, 1, 1);
		else
			self.icon:SetVertexColor(0.4, 0.4, 0.4);
		end
		self.icon:Show();
	else
		self.icon:Hide();
	end
end

