local AbbreviateConfigAPI =
{
	Name = "AbbreviateConfigAPI",
	Type = "ScriptObject",
	ObjectType = "Userdata",
	Environment = "All",

	Functions =
	{
		{
			Name = "GetAbbreviateNumberData",
			Type = "Function",

			Arguments =
			{
			},

			Returns =
			{
				{ Name = "data", Type = "table", InnerType = "NumberAbbreviationBreakpoint", Nilable = false },
			},
		},
		{
			Name = "SetAbbreviateNumberData",
			Type = "Function",
			RequiresRestrictedAbbreviationBreakpoints = true,
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "data", Type = "table", InnerType = "NumberAbbreviationBreakpoint", Nilable = false },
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

APIDocumentation:AddDocumentationTable(AbbreviateConfigAPI);