local HousingGuestbookUI =
{
	Name = "HousingGuestbookUI",
	Type = "System",
	Namespace = "C_HousingGuestbook",
	Environment = "All",

	Functions =
	{
		{
			Name = "DeleteFromGuestbook",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "messageID", Type = "number", Nilable = false },
			},
		},
		{
			Name = "GetGuestbookAvailability",
			Type = "Function",

			Returns =
			{
				{ Name = "result", Type = "HousingResult", Nilable = false },
			},
		},
		{
			Name = "RequestGuestbookEntries",
			Type = "Function",
		},
		{
			Name = "SignGuestbook",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "message", Type = "cstring", Nilable = false },
			},
		},
	},

	Events =
	{
		{
			Name = "OnGuestbookEntriesChanged",
			Type = "Event",
			LiteralName = "ON_GUESTBOOK_ENTRIES_CHANGED",
			SynchronousEvent = true,
		},
		{
			Name = "OnGuestbookEntriesRetrieved",
			Type = "Event",
			LiteralName = "ON_GUESTBOOK_ENTRIES_RETRIEVED",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "entries", Type = "table", InnerType = "HousingGuestbookEntry", Nilable = false },
			},
		},
		{
			Name = "OnGuestbookEntryReported",
			Type = "Event",
			LiteralName = "ON_GUESTBOOK_ENTRY_REPORTED",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "messageID", Type = "number", Nilable = false },
			},
		},
	},

	Tables =
	{
		{
			Name = "HousingGuestbookEntry",
			Type = "Structure",
			Fields =
			{
				{ Name = "id", Type = "number", Nilable = false },
				{ Name = "source", Type = "HousingGuestbookSource", Nilable = false },
				{ Name = "houseGUID", Type = "WOWGUID", Nilable = false },
				{ Name = "guestGUID", Type = "WOWGUID", Nilable = false },
				{ Name = "messageBody", Type = "string", Nilable = false },
				{ Name = "signedName", Type = "string", Nilable = false },
				{ Name = "hasName", Type = "bool", Nilable = false },
			},
		},
	},

	Predicates =
	{
	},
};

APIDocumentation:AddDocumentationTable(HousingGuestbookUI);