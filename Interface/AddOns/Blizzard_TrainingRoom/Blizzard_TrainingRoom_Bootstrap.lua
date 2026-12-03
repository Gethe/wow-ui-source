local AddonName = ...;

function TrainingRoom_LoadUI()
	return LoadAddOnWithErrorHandling(AddonName);
end

EventRegistry:RegisterFrameEventAndCallback("ENTERED_TRAINING_ROOM", function()
	TrainingRoom_LoadUI();
end);

local function RegisterWithPlayerInteractionManager()
	RegisterPlayerInteraction(Enum.PlayerInteractionType.TrainingRoomConsole,
		{
			frame = "TrainingRoomSettingsPanel",
			loadFunc = TrainingRoom_LoadUI,
		});
end

RegisterWithPlayerInteractionManager();
