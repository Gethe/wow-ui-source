local SecretTagConstants =
{
	Tables =
	{
		{
			Name = "SecretCapability",
			Type = "Enumeration",
			NumValues = 6,
			MinValue = 2,
			MaxValue = 64,
			Fields =
			{
				{ Name = "Scalar", Type = "SecretCapability", EnumValue = 2, Documentation = { "A secret number that may be passed to scalar geometry, progress, and curve sinks." } },
				{ Name = "Index", Type = "SecretCapability", EnumValue = 4, Documentation = { "A secret number that may be passed to discrete index sinks such as SetSpriteSheetCell." } },
				{ Name = "Format", Type = "SecretCapability", EnumValue = 8, Documentation = { "A secret number or string that may be passed to programmable numeric formatters." } },
				{ Name = "Toggle", Type = "SecretCapability", EnumValue = 16, Documentation = { "A secret boolean that may be passed to conditional selection and draw-toggle sinks." } },
				{ Name = "Color", Type = "SecretCapability", EnumValue = 32, Documentation = { "A secret number that may be passed to color and alpha sinks." } },
				{ Name = "Asset", Type = "SecretCapability", EnumValue = 64, Documentation = { "A secret number or string that may be passed to asset sinks such as textures, atlases, and SVGs." } },
			},
		},
	},

	Predicates =
	{
	},
};

APIDocumentation:AddDocumentationTable(SecretTagConstants);