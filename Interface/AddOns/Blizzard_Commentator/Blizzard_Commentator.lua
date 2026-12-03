CommentatorMixin = {};

function CommentatorMixin:CheckScoreboard()
	local winningTeam = GetBattlefieldWinner();
	if winningTeam then
		self:SetObserverState(TOURNAMENTARENA_ZONESTATE_SCOREBOARD);

		local winningTeamIndex;
		local winningTeamName;
		if not CommentatorUtil.IsWinnerTied(winningTeam) then
			winningTeamIndex = winningTeam + 1;

			if C_Commentator.AreTeamsSwapped() then
				winningTeamIndex = CommentatorUtil.GetOppositeTeamIndex(winningTeamIndex);
			end

			winningTeamName = self.Scoreboard:GetTeamName(winningTeamIndex);
		end

		self:PlayVictoryFanfare(winningTeamName);
	end
end

function CommentatorMixin:PlayVictoryFanfare(winningTeamName)
	CommentatorFadeToBlackFrame:Start(0.1);
	C_Timer.After(0.3, function()
		CommentatorVictoryFanfareFrame:Show();

		if winningTeamName then
			CommentatorVictoryFanfareFrame:PlayVictoryFanfare(COMMENTATOR_VICTORY_FANFARE_TEXT, winningTeamName);
		else
			CommentatorVictoryFanfareFrame:PlayVictoryFanfare(COMMENTATOR_VICTORY_FANFARE_DRAW);
		end
	end);
end
