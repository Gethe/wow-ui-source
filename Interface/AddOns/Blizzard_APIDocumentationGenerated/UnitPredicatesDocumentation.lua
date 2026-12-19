local UnitPredicates =
{
	Tables =
	{
	},

	Predicates =
	{
		{
			Name = "RequiresPlayerPositionAccess",
			Type = "Precondition",
			FailureMode = "ReturnNothing",
			Documentation = { "Guarded APIs return no values if access to the player's position on the current map is restricted." },
		},
	},
};

APIDocumentation:AddDocumentationTable(UnitPredicates);