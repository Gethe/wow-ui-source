local format = format;
local max = max;

local PI = PI;
local TWOPI = PI * 2.0;
local cos = math.cos;
local INVITE_PULSE_SEC	= 1.0 / (2.0*1.0);	-- mul by 2 so the pulse constant counts for half a flash

GameTimeFrameMixin = CreateFromMixins(ButtonStateBehaviorMixin);

local function GameTimeFrame_Refresh(self)
	local pendingCalendarInvites = C_Calendar.GetNumPendingInvites();
	if ( pendingCalendarInvites > self.pendingCalendarInvites ) then
		if ( not CalendarFrame or (CalendarFrame and not CalendarFrame:IsShown()) ) then
			GameTimeCalendarInvitesTexture:Show();
			GameTimeCalendarInvitesGlow:Show();
			GameTimeFrame.flashInvite = true;
			self.pendingCalendarInvites = pendingCalendarInvites;
		end
	elseif ( pendingCalendarInvites == 0 ) then
		GameTimeCalendarInvitesTexture:Hide();
		GameTimeCalendarInvitesGlow:Hide();
		GameTimeFrame.flashInvite = false;
		self.pendingCalendarInvites = 0;
	end
	self:SetDate();
end

function GameTimeFrameMixin:OnShow()
	ButtonStateBehaviorMixin.OnShow(self);

	if Kiosk.IsEnabled() then
		self:Disable();
	end
end

function GameTimeFrameMixin:GetStateSuffix()
	if self:IsDownOver() or self:IsDown() then
		return "down";
	elseif self:IsOver() then
		return "mouseover";
	end

	return "up";
end

function GameTimeFrameMixin:OnButtonStateChanged()
	local suffix = self:GetStateSuffix();
	local atlas = format(self.atlasFormat, self.calendarDay, suffix);
	self.StateTexture:SetAtlas(atlas, TextureKitConstants.UseAtlasSize);
end

-- GameTimeFrame functions

function GameTimeFrameMixin:OnLoad()
	self.atlasFormat = "ui-hud-calendar-%d-%s";
	self.calendarDay = 1;

	self:RegisterEvent("PLAYER_ENTERING_WORLD");
	local inGameCalendarDisabled = C_GameRules.IsGameRuleActive(Enum.GameRule.IngameCalendarDisabled);
	if not inGameCalendarDisabled then
		self:RegisterEvent("CALENDAR_UPDATE_PENDING_INVITES");
		self:RegisterEvent("CALENDAR_EVENT_ALARM");
	else
		self:Disable();
	end
	self:RegisterForClicks("AnyUp");
	CVarCallbackRegistry:RegisterCallback("restrictCalendarInvites", GameTimeFrame_Refresh, self);

	self.timeOfDay = 0;
	self:SetFrameLevel(self:GetFrameLevel() + 2);
	self.pendingCalendarInvites = 0;
	self.hour = 0;
	self.flashTimer = 0.0;
	self:OnUpdate();
end

function GameTimeFrameMixin:OnEnter()
	ButtonStateBehaviorMixin.OnEnter(self);

	GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT");
end

function GameTimeFrameMixin:OnLeave()
	ButtonStateBehaviorMixin.OnLeave(self);
	GameTooltip_Hide();
end

function GameTimeFrameMixin:OnEvent(event, ...)
	if ( event == "CALENDAR_UPDATE_PENDING_INVITES" or event == "PLAYER_ENTERING_WORLD" ) then
		GameTimeFrame_Refresh(self);
	elseif ( event == "CALENDAR_EVENT_ALARM" ) then
		local title, hour, minute = ...;
		local info = ChatTypeInfo["SYSTEM"];
		DEFAULT_CHAT_FRAME:AddMessage(format(CALENDAR_EVENT_ALARM_MESSAGE, title), info.r, info.g, info.b, info.id);
		--UIFrameFlash(GameTimeCalendarEventAlarmTexture, 1.0, 1.0, 6);
	end
end

function GameTimeFrameMixin:OnUpdate(elapsed)
	if ( GameTooltip:IsOwned(self) ) then
		GameTooltip:ClearLines();
		if ( GameTimeCalendarInvitesTexture:IsShown() ) then
			GameTooltip:AddLine(GAMETIME_TOOLTIP_CALENDAR_INVITES);
			if ( CalendarFrame and not CalendarFrame:IsShown() ) then
				GameTooltip:AddLine(" ");
				GameTooltip:AddLine(GAMETIME_TOOLTIP_TOGGLE_CALENDAR);
			end
		else
			if ( not TimeManagerClockButton or not TimeManagerClockButton:IsVisible() or TimeManager_IsAlarmFiring() ) then
				GameTooltip:AddLine(GameTime_GetGameTime(true), HIGHLIGHT_FONT_COLOR.r, HIGHLIGHT_FONT_COLOR.g, HIGHLIGHT_FONT_COLOR.b);
				GameTooltip:AddLine(" ");
			end
			GameTooltip:AddLine(GAMETIME_TOOLTIP_TOGGLE_CALENDAR);
		end
		GameTooltip:Show();
	end
	-- Flashing stuff
	if ( elapsed and GameTimeFrame.flashInvite ) then
		local flashIndex = TWOPI * self.flashTimer * INVITE_PULSE_SEC;
		local flashValue = max(0.0, 0.5 + 0.5*cos(flashIndex));
		if ( flashIndex >= TWOPI ) then
			self.flashTimer = 0.0;
		else
			self.flashTimer = self.flashTimer + elapsed;
		end

		GameTimeCalendarInvitesTexture:SetAlpha(flashValue);
		GameTimeCalendarInvitesGlow:SetAlpha(flashValue);
	end
end

function GameTimeFrameMixin:OnClick()
	if (InputUtil.IsGamepadUIEnabled() and GamepadHudMode:IsShown()) then
		GamepadHudMode:Hide();
	end
	if ( GameTimeCalendarInvitesTexture:IsShown() ) then
		Calendar_LoadUI();
		if ( Calendar_Show ) then
			Calendar_Show();
		end
		GameTimeCalendarInvitesTexture:Hide();
		GameTimeCalendarInvitesGlow:Hide();
		self.pendingCalendarInvites = 0;
		GameTimeFrame.flashInvite = false;
	else
		if DISALLOW_FRAME_TOGGLING then
			return;
		end

		ToggleCalendar();
	end
end

function GameTimeFrameMixin:SetDate()
	local currentCalendarTime = C_DateAndTime.GetCurrentCalendarTime();
	self.calendarDay = currentCalendarTime.monthDay;
	self:OnButtonStateChanged();
end

function GameTimeFrame_SetDate()
	GameTimeFrame:SetDate();
end

