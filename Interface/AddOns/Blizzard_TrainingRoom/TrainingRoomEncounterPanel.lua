TrainingRoomEncounterPanelMixin = {};

local TRAINING_ROOM_ENCOUNTER_PANEL_EVENTS = {
	"ENTERED_TRAINING_ROOM",
	"EXITED_TRAINING_ROOM",
	"ENCOUNTER_START",
	"ENCOUNTER_END",
	"GROUP_ROSTER_UPDATE",
	"PARTY_LEADER_CHANGED",
	"INSTANCE_BOOT_START",
	"INSTANCE_BOOT_STOP",
};

local function GetConfiguredDurationSeconds()
	return C_TrainingRoom.GetTrainingRoomSettings().duration * SECONDS_PER_MIN;
end

function TrainingRoomEncounterPanelMixin:OnLoad()
	FrameUtil.RegisterFrameForEvents(self, TRAINING_ROOM_ENCOUNTER_PANEL_EVENTS);

	self.isInTrainingRoom = C_TrainingRoom.IsInTrainingRoom();
	self:UpdateShown();

	self:SetTitle(TRAINING_ROOM_ENCOUNTER_PANEL_TITLE);

	self.ControlButton:SetScript("OnClick", GenerateClosure(self.OnControlButtonClicked, self));

	local timeRemainingSeconds = C_TrainingRoom.GetTrainingRoomEncounterTimeRemaining();
	if timeRemainingSeconds > 0 then
		self:StartEncounter(timeRemainingSeconds);
	else
		self:UpdateEncounterActive();
	end
end

function TrainingRoomEncounterPanelMixin:UpdateShown()
	self:SetShown(self.isInTrainingRoom);
end

function TrainingRoomEncounterPanelMixin:OnEvent(event, ...)
	if event == "ENTERED_TRAINING_ROOM" then
		self.isInTrainingRoom = true;
		self:UpdateShown();
	elseif event == "EXITED_TRAINING_ROOM" then
		self:EndEncounter();
		self.isInTrainingRoom = false;
		self:UpdateShown();
	elseif event == "ENCOUNTER_START" then
		if C_TrainingRoom.IsInTrainingRoom() then
			local durationSeconds = GetConfiguredDurationSeconds();
			self:StartEncounter(durationSeconds);
		end
	elseif event == "ENCOUNTER_END" then
		self:EndEncounter();
	elseif event == "GROUP_ROSTER_UPDATE" or event == "PARTY_LEADER_CHANGED" or event == "INSTANCE_BOOT_START" or event == "INSTANCE_BOOT_STOP" then
		self:UpdateControlButtonEnabled();
	end
end

function TrainingRoomEncounterPanelMixin:OnControlButtonClicked()
	if self:IsEncounterActive() then
		C_TrainingRoom.EndTrainingRoomEncounter();
	else
		C_TrainingRoom.ResetTrainingRoomCooldowns();
	end
end

function TrainingRoomEncounterPanelMixin:IsEncounterActive()
	return self.encounterEndTime ~= nil;
end

function TrainingRoomEncounterPanelMixin:StartEncounter(durationSeconds)
	self.encounterEndTime = GetTime() + durationSeconds;
	self:UpdateEncounterActive();
end

function TrainingRoomEncounterPanelMixin:EndEncounter()
	self.encounterEndTime = nil;
	self:UpdateEncounterActive();
end

function TrainingRoomEncounterPanelMixin:UpdateTimeRemaining()
	local secondsRemaining = 0;
	if self.encounterEndTime then
		local ceilSeconds = math.ceil(self.encounterEndTime - GetTime());
		secondsRemaining = math.max(ceilSeconds, secondsRemaining);
	end

	if secondsRemaining ~= self.displayedSecondsRemaining then
		self.displayedSecondsRemaining = secondsRemaining;
		local displayZeroHours = true;
		local clockText = SecondsToClock(secondsRemaining, displayZeroHours);
		self.TimerText:SetText(clockText);
	end
end

function TrainingRoomEncounterPanelMixin:UpdateControlButtonEnabled()
	-- Resetting cooldowns stays available to everyone, only ending the encounter needs the leader.
	local enabled = not self:IsEncounterActive() or C_TrainingRoom.CanControlTrainingRoomEncounter();
	self.ControlButton:SetEnabled(enabled);
end

function TrainingRoomEncounterPanelMixin:UpdateEncounterActive()
	local isActive = self:IsEncounterActive();
	self.StatusText:SetText(isActive and TRAINING_ROOM_TIME_LEFT or TRAINING_ROOM_ENCOUNTER_NOT_STARTED);
	local timerColor = isActive and HIGHLIGHT_FONT_COLOR or DISABLED_FONT_COLOR;
	local r, g, b = timerColor:GetRGB();
	self.TimerText:SetTextColor(r, g, b);
	self.ControlButton:SetText(isActive and TRAINING_ROOM_END_ENCOUNTER or TRAINING_ROOM_RESET_COOLDOWNS);
	self:UpdateControlButtonEnabled();

	self:UpdateTimeRemaining();
	self:SetScript("OnUpdate", isActive and self.UpdateTimeRemaining or nil);
end
