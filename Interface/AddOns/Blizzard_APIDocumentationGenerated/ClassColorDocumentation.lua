local ClassColor =
{
	Name = "ClassColor",
	Type = "System",
	Namespace = "C_ClassColor",
	Environment = "All",

	Functions =
	{
		{
			Name = "GetClassColor",
			Type = "Function",
			MayReturnNothing = true,
			SecretArguments = "AllowedWhenTainted",

			Arguments =
			{
				{ Name = "className", Type = "string", Nilable = false },
				{ Name = "tintColor", Type = "colorRGB", Mixin = "ColorMixin", Nilable = true, SecretRequiredCaps = { "Color" } },
			},

			Returns =
			{
				{ Name = "classColor", Type = "colorRGB", Mixin = "ColorMixin", Nilable = false, SecretCaps = { "Color" }, SecretCapsPolicy = "Unconditional" },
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

APIDocumentation:AddDocumentationTable(ClassColor);