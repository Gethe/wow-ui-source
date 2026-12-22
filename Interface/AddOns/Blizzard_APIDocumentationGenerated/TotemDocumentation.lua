local Totem =
{
	Name = "Totem",
	Type = "System",
	Environment = "All",

	Functions =
	{
		{
			Name = "DestroyTotem",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "slot", Type = "luaIndex", Nilable = false },
			},
		},
		{
			Name = "GetNumTotemSlots",
			Type = "Function",

			Returns =
			{
				{ Name = "numSlots", Type = "number", Nilable = false },
			},
		},
		{
			Name = "GetTotemCannotDismiss",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "slot", Type = "luaIndex", Nilable = false },
			},

			Returns =
			{
				{ Name = "cannotDismiss", Type = "bool", Nilable = true },
			},
		},
		{
			Name = "GetTotemDuration",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "slot", Type = "luaIndex", Nilable = false },
			},

			Returns =
			{
				{ Name = "duration", Type = "LuaDurationObject", Nilable = false },
			},
		},
		{
			Name = "GetTotemInfo",
			Type = "Function",
			MayReturnNothing = true,
			SecretWhenTotemSlotSecret = true,
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "slot", Type = "luaIndex", Nilable = false },
			},

			Returns =
			{
				{ Name = "haveTotem", Type = "bool", Nilable = false, SecretCaps = { "Toggle" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
				{ Name = "totemName", Type = "cstring", Nilable = false },
				{ Name = "startTime", Type = "number", Nilable = false },
				{ Name = "duration", Type = "number", Nilable = false },
				{ Name = "icon", Type = "fileID", Nilable = false, SecretCaps = { "Asset" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
				{ Name = "modRate", Type = "number", Nilable = false },
				{ Name = "spellID", Type = "number", Nilable = false },
			},
		},
		{
			Name = "GetTotemTimeLeft",
			Type = "Function",
			SecretWhenTotemSlotSecret = true,
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "slot", Type = "luaIndex", Nilable = false },
			},

			Returns =
			{
				{ Name = "timeLeft", Type = "number", Nilable = true },
			},
		},
		{
			Name = "TargetTotem",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "slot", Type = "luaIndex", Nilable = false },
			},
		},
	},

	Events =
	{
	},

	Tables =
	{
		{
			Name = "TotemInfoScript",
			Type = "Structure",
			Fields =
			{
				{ Name = "haveTotem", Type = "bool", Nilable = false, SecretCaps = { "Toggle" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
				{ Name = "totemName", Type = "cstring", Nilable = false },
				{ Name = "startTime", Type = "number", Nilable = false },
				{ Name = "duration", Type = "number", Nilable = false },
				{ Name = "icon", Type = "fileID", Nilable = false, SecretCaps = { "Asset" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
				{ Name = "modRate", Type = "number", Nilable = false },
				{ Name = "spellID", Type = "number", Nilable = false },
			},
		},
	},

	Predicates =
	{
	},
};

APIDocumentation:AddDocumentationTable(Totem);