MAIN_MENU_BAR_MARGIN = 75;		-- number of art pixels on one side, used by ManageFramePositions. It's not the art's full size, don't care about the gryphon's tail.

MainActionBarMixin = {};

function MainActionBarMixin:OnLoad()
	self:RegisterEvent("ACTIONBAR_PAGE_CHANGED");
	self:RegisterEvent("NEUTRAL_FACTION_SELECT_RESULT");
	self:RegisterEvent("PLAYER_ENTERING_WORLD");
	
	self.state = "player";
	MainActionBar.ActionBarPageNumber.Text:SetText(C_ActionBar.GetActionBarPage());
end

function MainActionBarMixin:OnShow()
	self:UpdateEndCaps(self.hideBarArt);
	MicroMenu:ResetMicroMenuPosition();
end

function MainActionBarMixin:OnHide()
	self:UpdateEndCaps(true);
end

function MainActionBarMixin:SetYOffset(yOffset)
	self.yOffset = yOffset;
end

function MainActionBarMixin:GetYOffset()
	return self.yOffset;
end

local function SetBarsShown(shown, ...)
	for i = 1, select("#", ...) do
		local bar = select(i, ...);
		if (bar) then
			bar:SetShown(shown);
		end
	end
end

function MainActionBar_InitializeGamepad()
	SetBarsShown(false, MainActionBar, StanceBar, MicroMenu, BagsBar);
end

function MainActionBar_InitializeMKB()
	SetBarsShown(true, MainActionBar, MicroMenu, BagsBar);
end

function MainActionBar_UnInitializeMKB()
	SetBarsShown(false, MainActionBar, StanceBar, MicroMenu, BagsBar);
end

function MainActionBarMixin:OnEvent(event, ...)
	if ( event == "ACTIONBAR_PAGE_CHANGED" ) then
		MainActionBar.ActionBarPageNumber.Text:SetText(C_ActionBar.GetActionBarPage());
	elseif ( event == "NEUTRAL_FACTION_SELECT_RESULT" ) then
		self:UpdateEndCaps(self.hideBarArt);
	elseif ( event == "PLAYER_ENTERING_WORLD" ) then
		InputUtil.RegisterForInterfaceTransitions(MainActionBar);
		InputUtil.RegisterGamepadInit(MainActionBar, MainActionBar_InitializeGamepad);
		InputUtil.RegisterMKBInit(MainActionBar, MainActionBar_InitializeMKB);
		InputUtil.RegisterMKBUninit(MainActionBar, MainActionBar_UnInitializeMKB);
	end
end

function MainActionBarMixin:AttachToFrame(frame)
	self.attachedFrame = frame;
	if not self.preAttachPoints then
		self.preAttachPoints = RegionUtil.GetPointsArray(self);
		self:ClearAllPoints();
	end

	self:SetParent(frame);
end

function MainActionBarMixin:DetachFromFrame(frame)
	if self.attachedFrame == frame then
		self.attachedFrame = nil;

		self:SetParent(UIParent);
		if self.preAttachPoints then
			RegionUtil.ApplyRegionPoints(self, self.preAttachPoints);
			self.preAttachPoints = nil;
		end
	end
end

function MainActionBarMixin:IsInDefaultPosition()
	return not self.attachedFrame and EditModeSystemMixin.IsInDefaultPosition(self);
end

function MainActionBarMixin:SetQuickKeybindModeEffectsShown(showEffects)
	self.QuickKeybindBottomShadow:SetShown(showEffects);
	self.QuickKeybindGlowSmall:SetShown(showEffects);
	self.QuickKeybindGlowLarge:SetShown(showEffects);
	local useRightShadow = MultiBarRight:IsShown();
	self.QuickKeybindRightShadow:SetShown(useRightShadow and showEffects);
end

function MainActionBarMixin:UpdateEndCaps(forceHide)
	local show = (not forceHide) and (not InputUtil.IsGamepadUIEnabled());
	self.EndCaps:SetShown(show);
end

function MainActionBarMixin:EditModeSetScale(newScale)
	if (self.BorderArt) then
		self.BorderArt:SetScale(newScale);
	end

	-- For end caps and page number, only scale down, not up
	self.EndCaps:SetScale(newScale < 1 and newScale or 1);
	self.ActionBarPageNumber:SetScale(newScale < 1 and newScale or 1);
end

function MainActionBarMixin:UpdateDividers()
	if (not self.enableDividers) then
		return;
	end

	if not self.HorizontalDividersPool then
		self.HorizontalDividersPool = CreateFramePool("FRAME", self, "HorizontalDividerTemplate");
		self.VerticalDividersPool = CreateFramePool("FRAME", self, "VerticalDividerTemplate");
	end
	self.HorizontalDividersPool:ReleaseAll();
	self.VerticalDividersPool:ReleaseAll();

	if self.hideBarArt or self.numRows > 1 or self.buttonPadding > self.minButtonPadding then
		return;
	end

	local dividersPool = self.isHorizontal and self.HorizontalDividersPool or self.VerticalDividersPool;
	local wasLastButtonShown = false;
	for i, actionButton in pairs(self.actionButtons) do
		if actionButton:IsShown() then
			if wasLastButtonShown then
				local divider = dividersPool:Acquire();
				divider:ClearAllPoints();
				if self.isHorizontal then
					divider:SetPoint("TOP", actionButton, "TOP", 0, 0);
					divider:SetPoint("BOTTOM", actionButton, "BOTTOM", 0, 0);
					divider:SetPoint("RIGHT", actionButton, "LEFT", 5, 0);
				else
					divider:SetPoint("LEFT", actionButton, "LEFT", 0, 0);
					divider:SetPoint("RIGHT", actionButton, "RIGHT", 0, 0);
					divider:SetPoint("BOTTOM", actionButton, "TOP", 0, -5);
				end
				divider:Show();
			end
			wasLastButtonShown = true;
		else
			wasLastButtonShown = false;
		end
	end
end

function MainActionBarMixin:GetEndCapsFrameLevel()
	return self.EndCaps:GetFrameLevel();
end

MainActionBarUpButtonMixin = {};

function MainActionBarUpButtonMixin:OnClick()
	if ( not KeybindFrames_InQuickKeybindMode() and not EditModeManagerFrame:IsEditModeActive()) then
		ActionBar_PageUp();
		PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON);
	end
end

function MainActionBarUpButtonMixin:OnLeave()
	GameTooltip:Hide();
end

MainActionBarDownButtonMixin = {};

function MainActionBarDownButtonMixin:OnClick()
	if ( not KeybindFrames_InQuickKeybindMode() and not EditModeManagerFrame:IsEditModeActive()) then
		ActionBar_PageDown();
		PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON);
	end
end

function MainActionBarDownButtonMixin:OnLeave()
	GameTooltip:Hide();
end
-- For arrow buttons that need to swap their textures between two styles.
-- Currently used by Classic.
MainActionBarSwappableButtonMixin = {};

function MainActionBarSwappableButtonMixin:SwapToDefaultAtlas()
	self:SetNormalAtlas(self:GetNormalTexture().defaultAtlas);
	self:SetPushedAtlas(self:GetPushedTexture().defaultAtlas);
	self:SetDisabledAtlas(self:GetDisabledTexture().defaultAtlas);
	self:SetHighlightAtlas(self:GetHighlightTexture().defaultAtlas);
end

function MainActionBarSwappableButtonMixin:SwapToAlternateAtlas()
	self:SetNormalAtlas(self:GetNormalTexture().alternateAtlas);
	self:SetPushedAtlas(self:GetPushedTexture().alternateAtlas);
	self:SetDisabledAtlas(self:GetDisabledTexture().alternateAtlas);
	self:SetHighlightAtlas(self:GetHighlightTexture().alternateAtlas);
end
