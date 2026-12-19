SuperTrackedFrame:AddDestinationReachedCallback(function(_owner, _isWaypoint, shouldClearSuperTrack)
	-- NOTE: Anything that clears also displays a message.
	if shouldClearSuperTrack then
		UIErrorsFrame:AddExternalWarningMessage(NAVIGATION_DESTINATION_REACHED_MESSAGE);
		C_SuperTrack.ClearAllSuperTracked();
	end
end);
