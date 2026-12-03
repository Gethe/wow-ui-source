local ScriptErrors =
{
	Name = "ScriptErrors",
	Type = "System",
	Namespace = "C_ScriptErrors",
	Environment = "All",

	Functions =
	{
		{
			Name = "Add",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Reports a Lua error through the deferred script error queue. The error is logged and delivered through the SCRIPT_ERROR event in the order it occurred relative to other script errors." },

			Arguments =
			{
				{ Name = "errorType", Type = "ScriptErrorType", Nilable = false },
				{ Name = "errorMessage", Type = "string", Nilable = false, ConditionalSecret = true },
				{ Name = "stack", Type = "string", Nilable = true, ConditionalSecret = true },
				{ Name = "locals", Type = "string", Nilable = true, ConditionalSecret = true },
			},
		},
	},

	Events =
	{
		{
			Name = "ScriptError",
			Type = "Event",
			LiteralName = "SCRIPT_ERROR",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "errorType", Type = "ScriptErrorType", Nilable = false },
				{ Name = "errorText", Type = "string", Nilable = false, ConditionalSecret = true },
				{ Name = "stack", Type = "string", Nilable = true, ConditionalSecret = true },
				{ Name = "locals", Type = "string", Nilable = true, ConditionalSecret = true },
			},
		},
	},

	Tables =
	{
		{
			Name = "ScriptErrorType",
			Type = "Enumeration",
			NumValues = 4,
			MinValue = 0,
			MaxValue = 3,
			Fields =
			{
				{ Name = "Xml", Type = "ScriptErrorType", EnumValue = 0 },
				{ Name = "Lua", Type = "ScriptErrorType", EnumValue = 1 },
				{ Name = "Toc", Type = "ScriptErrorType", EnumValue = 2 },
				{ Name = "Runtime", Type = "ScriptErrorType", EnumValue = 3 },
			},
		},
	},

	Predicates =
	{
	},
};

APIDocumentation:AddDocumentationTable(ScriptErrors);