local HousingShowcaseUI =
{
	Name = "HousingShowcaseUI",
	Type = "System",
	Namespace = "C_HousingShowcase",
	Environment = "All",

	Functions =
	{
		{
			Name = "ClaimShowcaseRewards",
			Type = "Function",
		},
		{
			Name = "ConfirmPendingVote",
			Type = "Function",
		},
		{
			Name = "DeletePlayerShowcaseSubmission",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "showcaseEntryID", Type = "BigUInteger", Nilable = false },
			},
		},
		{
			Name = "GetAllShowcaseNeighborhoods",
			Type = "Function",

			Returns =
			{
				{ Name = "neighborhoods", Type = "table", InnerType = "HousingNeighborhoodMap", Nilable = false },
			},
		},
		{
			Name = "GetAllShowcaseStyleTags",
			Type = "Function",

			Returns =
			{
				{ Name = "showcaseStyleTags", Type = "table", InnerType = "HousingShowcaseStyleTagInfo", Nilable = false },
			},
		},
		{
			Name = "GetShowcaseEventTimeLeftSeconds",
			Type = "Function",
			MayReturnNothing = true,
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "showcaseEventID", Type = "number", Nilable = false },
			},

			Returns =
			{
				{ Name = "secondsLeft", Type = "number", Nilable = false },
			},
		},
		{
			Name = "GetShowcaseInfo",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "showcaseEventID", Type = "number", Nilable = false },
			},

			Returns =
			{
				{ Name = "showcaseInfo", Type = "HousingShowcaseInfo", Nilable = true },
			},
		},
		{
			Name = "LeaveShowcase",
			Type = "Function",
		},
		{
			Name = "RequestActiveShowcaseEvents",
			Type = "Function",
		},
		{
			Name = "RequestAdditionalShowcaseEntries",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "currentlyShown", Type = "number", Nilable = false },
			},
		},
		{
			Name = "RequestCheckShowcaseRewards",
			Type = "Function",
		},
		{
			Name = "RequestInitialShowcaseEntries",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "showcaseEventID", Type = "number", Nilable = false },
			},
		},
		{
			Name = "RequestPlayerShowcaseSubmission",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "showcaseEventID", Type = "number", Nilable = false },
			},
		},
		{
			Name = "RequestTestShowcaseEntries",
			Type = "Function",
		},
		{
			Name = "ResetShowcaseData",
			Type = "Function",
		},
		{
			Name = "SetShowcaseFilters",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "skipUpdate", Type = "bool", Nilable = false },
				{ Name = "showcaseEventID", Type = "number", Nilable = false },
				{ Name = "sortType", Type = "number", Nilable = false },
				{ Name = "neighborhoodMapIDs", Type = "table", InnerType = "number", Nilable = false },
				{ Name = "styleTagIDs", Type = "table", InnerType = "number", Nilable = false },
				{ Name = "searchText", Type = "cstring", Nilable = false },
			},
		},
		{
			Name = "SubmitToShowcase",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "showcaseEventID", Type = "number", Nilable = false },
				{ Name = "styleTagIDs", Type = "table", InnerType = "number", Nilable = false },
			},
		},
		{
			Name = "VisitRandomShowcaseEntry",
			Type = "Function",
		},
		{
			Name = "VisitShowcaseEntry",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "showcaseEntryID", Type = "BigUInteger", Nilable = false },
			},
		},
	},

	Events =
	{
		{
			Name = "OnPlayerShowcaseSubmissionRecieved",
			Type = "Event",
			LiteralName = "ON_PLAYER_SHOWCASE_SUBMISSION_RECIEVED",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "playerEntry", Type = "HousingShowcaseEntry", Nilable = true },
			},
		},
		{
			Name = "OnShowcaseEntriesRecieved",
			Type = "Event",
			LiteralName = "ON_SHOWCASE_ENTRIES_RECIEVED",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "entries", Type = "table", InnerType = "HousingShowcaseEntry", Nilable = false },
			},
		},
		{
			Name = "OnShowcaseEventsRecieved",
			Type = "Event",
			LiteralName = "ON_SHOWCASE_EVENTS_RECIEVED",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "activeEvents", Type = "table", InnerType = "number", Nilable = false },
			},
		},
		{
			Name = "OnShowcaseRewardsUpdated",
			Type = "Event",
			LiteralName = "ON_SHOWCASE_REWARDS_UPDATED",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "hasRewards", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "ShowcaseAppendEntries",
			Type = "Event",
			LiteralName = "SHOWCASE_APPEND_ENTRIES",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "entries", Type = "table", InnerType = "HousingShowcaseEntry", Nilable = false },
			},
		},
		{
			Name = "ShowcaseDeleteResponse",
			Type = "Event",
			LiteralName = "SHOWCASE_DELETE_RESPONSE",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "response", Type = "HousingShowcaseResponse", Nilable = false },
			},
		},
		{
			Name = "ShowcaseShowPendingVoteDialog",
			Type = "Event",
			LiteralName = "SHOWCASE_SHOW_PENDING_VOTE_DIALOG",
			SynchronousEvent = true,
		},
		{
			Name = "ShowcaseSubmitResponse",
			Type = "Event",
			LiteralName = "SHOWCASE_SUBMIT_RESPONSE",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "response", Type = "HousingShowcaseResponse", Nilable = false },
			},
		},
	},

	Tables =
	{
		{
			Name = "HousingShowcaseResponse",
			Type = "Enumeration",
			NumValues = 2,
			MinValue = 0,
			MaxValue = 1,
			Fields =
			{
				{ Name = "Success", Type = "HousingShowcaseResponse", EnumValue = 0 },
				{ Name = "GenericError", Type = "HousingShowcaseResponse", EnumValue = 1 },
			},
		},
		{
			Name = "HousingNeighborhoodMap",
			Type = "Structure",
			Fields =
			{
				{ Name = "neighborhoodMapID", Type = "number", Nilable = false },
				{ Name = "neighborhoodName", Type = "cstring", Nilable = false },
			},
		},
		{
			Name = "HousingShowcaseEntry",
			Type = "Structure",
			Fields =
			{
				{ Name = "neighborhoodSuffix", Type = "string", Nilable = false },
				{ Name = "ownerName", Type = "string", Nilable = false },
				{ Name = "plotNumber", Type = "number", Nilable = false },
				{ Name = "neighborhoodName", Type = "string", Nilable = false },
				{ Name = "likesCount", Type = "number", Nilable = false },
				{ Name = "showcaseEntryID", Type = "BigUInteger", Nilable = false },
				{ Name = "isLiked", Type = "bool", Nilable = false },
				{ Name = "isVisited", Type = "bool", Nilable = false },
				{ Name = "styleTagIDs", Type = "table", InnerType = "string", Nilable = false },
				{ Name = "visitCode", Type = "string", Nilable = false },
				{ Name = "isPendingApproval", Type = "bool", Nilable = false },
				{ Name = "ownerGUID", Type = "WOWGUID", Nilable = false },
			},
		},
		{
			Name = "HousingShowcaseInfo",
			Type = "Structure",
			Fields =
			{
				{ Name = "title", Type = "string", Nilable = false },
				{ Name = "description", Type = "string", Nilable = false },
				{ Name = "hasPlayerSubmission", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "HousingShowcaseStyleTagInfo",
			Type = "Structure",
			Fields =
			{
				{ Name = "tagID", Type = "number", Nilable = false },
				{ Name = "tagName", Type = "string", Nilable = false },
			},
		},
	},

	Predicates =
	{
	},
};

APIDocumentation:AddDocumentationTable(HousingShowcaseUI);