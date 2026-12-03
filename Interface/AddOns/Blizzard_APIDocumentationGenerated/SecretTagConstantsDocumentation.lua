local SecretTagConstants =
{
	Tables =
	{
		{
			Name = "SecretTag",
			Type = "Enumeration",
			NumValues = 1,
			MinValue = 0,
			MaxValue = 0,
			Fields =
			{
				{ Name = "Quantity", Type = "SecretTag", EnumValue = 0 },
			},
		},
	},

	Predicates =
	{
	},
};

APIDocumentation:AddDocumentationTable(SecretTagConstants);