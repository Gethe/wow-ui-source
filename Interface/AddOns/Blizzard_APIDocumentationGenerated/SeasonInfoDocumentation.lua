local SeasonInfo =
{
	Name = "SeasonInfo",
	Type = "System",
	Namespace = "C_SeasonInfo",
	Environment = "All",

	Functions =
	{
		{
			Name = "GetCurrentDisplaySeasonExpansion",
			Type = "Function",

			Returns =
			{
				{ Name = "expansionID", Type = "number", Nilable = true },
			},
		},
		{
			Name = "GetCurrentDisplaySeasonID",
			Type = "Function",

			Returns =
			{
				{ Name = "seasonID", Type = "number", Nilable = false },
			},
		},
		{
			Name = "GetTimeUntilCurrentPVPSeasonEnd",
			Type = "Function",

			Returns =
			{
				{ Name = "timeInSeconds", Type = "number", Nilable = false },
			},
		},
		{
			Name = "SeasonUsesPrimaryAffixScoring",
			Type = "Function",

			Returns =
			{
				{ Name = "usesPrimaryAffixScoring", Type = "bool", Nilable = false },
			},
		},
	},

	Events =
	{
	},

	Tables =
	{
	},

	Predicates =
	{
	},
};

APIDocumentation:AddDocumentationTable(SeasonInfo);