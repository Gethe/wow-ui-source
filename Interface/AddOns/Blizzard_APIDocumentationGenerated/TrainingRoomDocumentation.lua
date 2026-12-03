local TrainingRoom =
{
	Name = "TrainingRoom",
	Type = "System",
	Namespace = "C_TrainingRoom",
	Environment = "All",

	Functions =
	{
		{
			Name = "CanControlTrainingRoomEncounter",
			Type = "Function",
			Documentation = { "Returns whether the player can start and end Training Room encounters. Players in a party must be the party leader." },

			Returns =
			{
				{ Name = "canControl", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "EndTrainingRoomEncounter",
			Type = "Function",
			HasRestrictions = true,
			Documentation = { "Ends the current Training Room encounter." },
		},
		{
			Name = "GetTrainingRoomEncounterTimeRemaining",
			Type = "Function",
			Documentation = { "Returns the seconds remaining in the current Training Room encounter, or 0 if no encounter is active." },

			Returns =
			{
				{ Name = "timeRemainingSeconds", Type = "number", Nilable = false },
			},
		},
		{
			Name = "GetTrainingRoomItemLevel",
			Type = "Function",
			Documentation = { "Returns the item level players are scaled to in the Training Room, or 0 if there is no override." },

			Returns =
			{
				{ Name = "itemLevel", Type = "number", Nilable = false },
			},
		},
		{
			Name = "GetTrainingRoomItemLevelRange",
			Type = "Function",
			Documentation = { "Returns the minimum and maximum item levels that can be set in the Training Room." },

			Returns =
			{
				{ Name = "range", Type = "TrainingRoomItemLevelRange", Nilable = false },
			},
		},
		{
			Name = "GetTrainingRoomSettings",
			Type = "Function",
			Documentation = { "Returns the current Training Room settings." },

			Returns =
			{
				{ Name = "settings", Type = "TrainingRoomSettings", Nilable = false },
			},
		},
		{
			Name = "GrantTrainingRoomClassBuffs",
			Type = "Function",
			HasRestrictions = true,
			Documentation = { "Grants the player class buffs in the Training Room." },
		},
		{
			Name = "IsInTrainingRoom",
			Type = "Function",
			Documentation = { "Returns whether the player is currently in the Training Room." },

			Returns =
			{
				{ Name = "isInTrainingRoom", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "ResetTrainingRoomCooldowns",
			Type = "Function",
			HasRestrictions = true,
			Documentation = { "Resets the player's cooldowns in the Training Room." },
		},
		{
			Name = "SetTrainingRoomItemLevel",
			Type = "Function",
			HasRestrictions = true,
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Sets the item level players are scaled to in the Training Room. A value of 0 removes the override." },

			Arguments =
			{
				{ Name = "itemLevel", Type = "number", Nilable = false },
			},
		},
		{
			Name = "SetTrainingRoomSettings",
			Type = "Function",
			HasRestrictions = true,
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Sets the Training Room settings." },

			Arguments =
			{
				{ Name = "settings", Type = "TrainingRoomSettings", Nilable = false },
			},
		},
		{
			Name = "StartTrainingRoomEncounter",
			Type = "Function",
			HasRestrictions = true,
			Documentation = { "Starts a Training Room encounter." },
		},
	},

	Events =
	{
		{
			Name = "EnteredTrainingRoom",
			Type = "Event",
			LiteralName = "ENTERED_TRAINING_ROOM",
			SynchronousEvent = true,
			Documentation = { "Signaled when the player enters the Training Room." },
		},
		{
			Name = "ExitedTrainingRoom",
			Type = "Event",
			LiteralName = "EXITED_TRAINING_ROOM",
			SynchronousEvent = true,
			Documentation = { "Signaled when the player exits the Training Room." },
		},
	},

	Tables =
	{
		{
			Name = "TrainingRoomItemLevelRange",
			Type = "Structure",
			Documentation = { "The item level range that can be set in the Training Room." },
			Fields =
			{
				{ Name = "minItemLevel", Type = "number", Nilable = false, Default = 0, Documentation = { "The lowest item level that can be set." } },
				{ Name = "maxItemLevel", Type = "number", Nilable = false, Default = 0, Documentation = { "The highest item level that can be set." } },
			},
		},
		{
			Name = "TrainingRoomSettings",
			Type = "Structure",
			Documentation = { "Settings used to configure a Training Room encounter." },
			Fields =
			{
				{ Name = "numDummies", Type = "number", Nilable = false, Default = 3, Documentation = { "The number of training dummies." } },
				{ Name = "fightStyle", Type = "number", Nilable = false, Default = 0, Documentation = { "How the dummies behave: 0 = Stacked, 1 = Spread." } },
				{ Name = "attackHighestThreat", Type = "bool", Nilable = false, Default = false, Documentation = { "Whether the dummies attack the highest threat target while in melee range." } },
				{ Name = "enableBossDummy", Type = "bool", Nilable = false, Default = false, Documentation = { "Whether a boss dummy is enabled." } },
				{ Name = "periodicHighDamageStrike", Type = "bool", Nilable = false, Default = false, Documentation = { "Whether the dummies periodically deal a high damage strike." } },
				{ Name = "duration", Type = "number", Nilable = false, Default = 3, Documentation = { "The length of the encounter in minutes." } },
				{ Name = "bloodLustStyle", Type = "number", Nilable = false, Default = 1, Documentation = { "When bloodlust is applied: 0 = Off, 1 = Start of Encounter, 2 = Execute Phase." } },
				{ Name = "periodicRaidDamage", Type = "bool", Nilable = false, Default = true, Documentation = { "Whether the raid periodically takes damage." } },
				{ Name = "raidDebuffs", Type = "bool", Nilable = false, Default = true, Documentation = { "Whether to debuff the targets with raid debuffs." } },
			},
		},
	},

	Predicates =
	{
	},
};

APIDocumentation:AddDocumentationTable(TrainingRoom);