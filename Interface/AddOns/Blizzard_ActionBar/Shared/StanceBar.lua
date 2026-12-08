-------------------------------------------------------
------- StanceBar (Shapsfit,Auras,Aspects) Code -------
-------------------------------------------------------
StanceBarMixin = {};

function StanceBarMixin:OnLoad()
	self:RegisterEvent("UPDATE_SHAPESHIFT_COOLDOWN");
	self:SetShowGrid(true, ACTION_BUTTON_SHOW_GRID_REASON_CVAR);

	self.numForms = 0;
end

function StanceBarMixin:OnEvent(event)
	if(event == "UPDATE_SHAPESHIFT_COOLDOWN") then
		self:UpdateState();
	end
end

function StanceBarMixin:OnShow()
	self:Update();
end

function StanceBarMixin:ShouldShow()
	return self.numForms > 0
		and not C_ActionBar.IsPossessBarVisible()
		and ActionBarController_GetCurrentActionBarState() ~= LE_ACTIONBAR_STATE_OVERRIDE
		and InputUtil.IsMKBUIEnabled();
end

function StanceBarMixin:Update()
	self.numForms = GetNumShapeshiftForms();
	if (self.editModeForceShow and self.numForms == 0) then
		self.numForms = 10;
	end

	self.numButtonsShowable = self.numForms or self.numButtons;
	if ( self.numForms > 0) then
		self:UpdateBackgroundArt();
		local forceShownButtonsUpdate = true;
		self:UpdateState(forceShownButtonsUpdate);
	end

	-- Don't update shown if action bars are busy
	-- This is often related to vehicle bars or pet battles
	if not ActionBarBusy() then
		-- SetShown is a Lua edit mode override that re-anchors every bottom bar even if the state is unchanged.
		local shouldShow = self:ShouldShow();
		local isShown = self:IsShown();
		if shouldShow ~= isShown then
			self:SetShown(shouldShow);
		end
	end
end

function StanceBarMixin:ShouldShowBackgroundArt()
	return false; -- Override me!
end

function StanceBarMixin:SetBackgroundArtShown(shown)
	-- Override me!
end

function StanceBarMixin:UpdateBackgroundArt()
	-- Override me!
end

function StanceBarMixin:UpdateState(forceShownButtonsUpdate)
	local numForms = GetNumShapeshiftForms();
	local texture, isActive, isCastable;
	local start, duration, enable;
	local shownButtonsChanged = forceShownButtonsUpdate or numForms ~= self.updatedNumForms;
	self.updatedNumForms = numForms;

	for i, button in pairs(self.actionButtons) do
		if ( i <= numForms ) then
			texture, isActive, isCastable, button.spellID = GetShapeshiftFormInfo(i);
			start, duration, enable = GetShapeshiftFormCooldown(i);
			local hasActionChanged = button:UpdateForm(texture, isCastable, start, duration, enable);
			shownButtonsChanged = shownButtonsChanged or hasActionChanged;

			if ( isActive ) then
				self.lastSelected = button:GetID();
				button:SetChecked(true);
			else
				button:SetChecked(false);
			end
		end
	end

	if not shownButtonsChanged then
		return;
	end

	self:UpdateShownButtons();
	-- Must update grid layout here since stance bar doesn't keep button containers active as spacers,
	-- meaning newly active buttons aren't yet part of the grid layout (and therefore won't be visible until they are)
	-- If the number of active buttons hasn't changed, ActionBarMixin's ShouldUpdateGrid will detect that and avoid the update.
	self:UpdateGridLayout();
end

function StanceBarMixin:Select(id)
	self.lastSelected = id;
	CastShapeshiftForm(id);
end

StanceButtonMixin = {}

function StanceButtonMixin:StanceButtonMixin_OnLoad()
	SmallActionButtonMixin.SmallActionButtonMixin_OnLoad(self);

	self.cooldown:SetSwipeColor(0, 0, 0);
	self:RegisterForClicks("AnyUp");
end

function StanceButtonMixin:StanceButtonMixin_OnShow()
	FlyoutButtonMixin.OnShow(self);
	QuickKeybindButtonTemplateMixin.QuickKeybindButtonOnShow(self);
end

-- Returns whether the button's action presence (has a texture) changed.
function StanceButtonMixin:UpdateForm(texture, isCastable, start, duration, enable)
	local hasTexture = texture and true or false;
	local hasActionChanged = hasTexture ~= self.hasFormTexture;
	if hasActionChanged then
		self.hasFormTexture = hasTexture;
		self.cooldown:SetShown(hasTexture);
	end

	if self.formTexture ~= texture then
		self.formTexture = texture;
		self.icon:SetTexture(texture);
	end

	local castable = isCastable and true or false;
	if self.isFormCastable ~= castable then
		self.isFormCastable = castable;
		local color = castable and WHITE_FONT_COLOR or DARKGRAY_COLOR;
		local red, green, blue = color:GetRGB();
		self.icon:SetVertexColor(red, green, blue);
	end

	if hasActionChanged or self.formCooldownStart ~= start or self.formCooldownDuration ~= duration or self.formCooldownEnable ~= enable then
		self.formCooldownStart = start;
		self.formCooldownDuration = duration;
		self.formCooldownEnable = enable;
		CooldownFrame_Set(self.cooldown, start, duration, enable);
	end

	return hasActionChanged;
end

function StanceButtonMixin:StanceButtonMixin_OnClick(button, down)
	QuickKeybindButtonTemplateMixin.QuickKeybindButtonOnClick(self, button, down);

	if ( not KeybindFrames_InQuickKeybindMode() ) then
		self:SetChecked(not self:GetChecked());
		StanceBar:Select(self:GetID());
	end
end

function StanceButtonMixin:StanceButtonMixin_OnEnter()
	BaseActionButtonMixin.BaseActionButtonMixin_OnEnter(self);
	QuickKeybindButtonTemplateMixin.QuickKeybindButtonOnEnter(self);

	if ( GetCVarBool("UberTooltips") or KeybindFrames_InQuickKeybindMode() ) then
		GameTooltip_SetDefaultAnchor(GameTooltip, self);
	else
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	end
	GameTooltip:SetShapeshift(self:GetID());
	self.UpdateTooltip = self.StanceButtonMixin_OnEnter;
end

function StanceButtonMixin:StanceButtonMixin_OnLeave()
	BaseActionButtonMixin.BaseActionButtonMixin_OnLeave(self);
	QuickKeybindButtonTemplateMixin.QuickKeybindButtonOnLeave(self);

	GameTooltip_Hide();
end

-- Override for BaseActionButtonInfoMixin. 
function StanceButtonMixin:HasAction()
    return GetShapeshiftFormInfo(self.index);
end

-- Override for BaseActionButtonInfoMixin.
function StanceButtonMixin:GetActionButtonInfo()
	local texture, isActive, isCastable, spellID = GetShapeshiftFormInfo(self.index);
	local info = {
		id = spellID,
		texture = texture,
		isActive = isActive,
		isCastable = isCastable
	};

	return info;
end
