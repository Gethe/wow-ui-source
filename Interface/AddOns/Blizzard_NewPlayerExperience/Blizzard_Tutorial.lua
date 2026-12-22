NewPlayerExperience = {};
-- ------------------------------------------------------------------------------------------------------------
function NewPlayerExperience:Initialize()
	self:Begin();
end

function NewPlayerExperience:Begin()
	EventRegistry:RegisterCallback("TutorialManager.TutorialsEnabled", self.OnTutorialsEnabled, self);
	EventRegistry:RegisterCallback("TutorialManager.TutorialsDisabled", self.OnTutorialsDisabled, self);
	EventRegistry:RegisterCallback("TutorialManager.SkipTutorial", self.OnSkipTutorial, self);

	-- TutorialManager may have already broadcast TutorialsEnabled before this addon finished loading, so sync state now.
	if TutorialManager:GetIsActive() then
		self:OnTutorialsEnabled();
	end
end

function NewPlayerExperience:OnTutorialsEnabled()
	if self.IsActive then
		-- Guard against a duplicate TutorialsEnabled broadcast re-running TutorialLogic:Begin().
		return;
	end

	-- The early-outs below don't Shutdown: TutorialLogic never began, and its Shutdown would remove same-named GameTutorials tutorials.
	local _, _, _, completed = GetAchievementInfo(TutorialManager.NPE_AchievementID);
	if ( completed == true ) then
		-- we have completed the NPE at least once, check to see if Tutorials are on
		local showTutorials = GetCVarBool("showTutorials");
		if ( not showTutorials ) then
			return;
		end
	else
		-- this player does not have the achievement, but they also aren't elligible
		if not C_PlayerInfo.IsPlayerEligibleForNPEv2() then
			return;
		end
	end

	if not TutorialLogic:IsNPEAllowed() then
		return;
	end
	self.IsActive = true;

	Dispatcher:RegisterEvent("PLAYER_LEVEL_UP", self);
	HelpTip:SetHelpTipsEnabled("NPEv2", false);
	HelpTip:ForceHideAll();

	-- Tutorial only
	SetCVar("nameplateShowEnemies", 1); -- 0
	MainMenuMicroButton_SetAlertsEnabled(false, "NPEv2"); --Turns off microtips
	TutorialLogic:Begin();
end

function NewPlayerExperience:OnTutorialsDisabled()
	-- the TutorialManager will only send this even out if its possible to shut the NPE down
	self:Shutdown();
end

function NewPlayerExperience:PLAYER_LEVEL_UP(newLevel)
	if self:ShouldNPEShutdownOnLevelUp(newLevel) then
		-- the player has leveled up beyond the NPE
		self:Shutdown();
	end
end

function NewPlayerExperience:ShouldNPEShutdownOnLevelUp(newLevel)
	return not C_PlayerInfo.IsPlayerNPERestricted();
end

function NewPlayerExperience:Shutdown()
	HelpTip:SetHelpTipsEnabled("NPEv2", true);
	MainMenuMicroButton_SetAlertsEnabled(true, "NPEv2"); --Turns microtips back on

	TutorialLogic:Shutdown();
	self.IsActive = false;
end

function NewPlayerExperience:GetIsActive()
	return self.IsActive;
end

function NewPlayerExperience:OnSkipTutorial()
	self:Shutdown();
end

NewPlayerExperience:Initialize();
