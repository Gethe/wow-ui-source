local KeyBindings =
{
	Name = "KeyBindings",
	Type = "System",
	Namespace = "C_KeyBindings",
	Environment = "All",

	Functions =
	{
		{
			Name = "ActivateBindingContext",
			Type = "Function",
			HasRestrictions = true,
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "newContext", Type = "BindingContext", Nilable = false },
			},
		},
		{
			Name = "DeactivateBindingContext",
			Type = "Function",
			HasRestrictions = true,
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "context", Type = "BindingContext", Nilable = false },
			},
		},
		{
			Name = "GetBindingByKey",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "action", Type = "cstring", Nilable = false },
				{ Name = "context", Type = "BindingContext", Nilable = true },
			},

			Returns =
			{
				{ Name = "binding", Type = "cstring", Nilable = false },
			},
		},
		{
			Name = "GetBindingContextForAction",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "action", Type = "cstring", Nilable = false },
			},

			Returns =
			{
				{ Name = "context", Type = "BindingContext", Nilable = true },
			},
		},
		{
			Name = "GetBindingIndex",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "action", Type = "cstring", Nilable = false },
			},

			Returns =
			{
				{ Name = "bindingIndex", Type = "luaIndex", Nilable = true },
			},
		},
		{
			Name = "GetCustomBindingType",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "bindingIndex", Type = "luaIndex", Nilable = false },
			},

			Returns =
			{
				{ Name = "customBindingType", Type = "CustomBindingType", Nilable = true },
			},
		},
		{
			Name = "GetSearchTagsForAction",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "action", Type = "cstring", Nilable = false },
			},

			Returns =
			{
				{ Name = "searchTags", Type = "table", InnerType = "string", Nilable = true },
			},
		},
		{
			Name = "GetTurnStrafeStyle",
			Type = "Function",

			Returns =
			{
				{ Name = "style", Type = "TurnStrafeStyle", Nilable = false },
			},
		},
		{
			Name = "IsBindingContextActive",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "context", Type = "BindingContext", Nilable = false },
			},

			Returns =
			{
				{ Name = "isActive", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "SetBindingNameMarkup",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Sets the markup that binding names (|KB<ACTION>|k) show for gamepad components such as PAD1, PADLTRIGGER or PADLSTICKUP. Names that are not listed are left unchanged. An empty markup clears it. An empty binding name, or markup that contains a |K string, is rejected with a script error for that entry; a rejected name keeps its existing markup." },

			Arguments =
			{
				{ Name = "markupByBindingName", Type = "table", InnerType = "cstring", KeyType = "string", Nilable = false },
			},
		},
		{
			Name = "SetOverrideBindingSignal",
			Type = "Function",
			HasRestrictions = true,
			SecretArguments = "NotAllowed",

			Arguments =
			{
				{ Name = "owner", Type = "ScriptRegion", Nilable = false },
				{ Name = "isPriority", Type = "bool", Nilable = false },
				{ Name = "key", Type = "cstring", Nilable = false },
				{ Name = "frameName", Type = "cstring", Nilable = false },
				{ Name = "argument", Type = "cstring", Nilable = true },
			},
		},
		{
			Name = "SetTurnStrafeStyle",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Can only set to Modern or Legacy." },

			Arguments =
			{
				{ Name = "style", Type = "TurnStrafeStyle", Nilable = false },
			},
		},
		{
			Name = "UpdateTurnStrafeBindingsForCharacter",
			Type = "Function",
		},
	},

	Events =
	{
		{
			Name = "BindingsLoaded",
			Type = "Event",
			LiteralName = "BINDINGS_LOADED",
			SynchronousEvent = true,
		},
		{
			Name = "ModifierStateChanged",
			Type = "Event",
			LiteralName = "MODIFIER_STATE_CHANGED",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "key", Type = "cstring", Nilable = false },
				{ Name = "down", Type = "number", Nilable = false },
			},
		},
		{
			Name = "NotifyTurnStrafeChange",
			Type = "Event",
			LiteralName = "NOTIFY_TURN_STRAFE_CHANGE",
			SynchronousEvent = true,
		},
		{
			Name = "UpdateBindings",
			Type = "Event",
			LiteralName = "UPDATE_BINDINGS",
			SynchronousEvent = true,
		},
	},

	Tables =
	{
		{
			Name = "BindingContext",
			Type = "Enumeration",
			NumValues = 10,
			MinValue = 0,
			MaxValue = 9,
			Fields =
			{
				{ Name = "None", Type = "BindingContext", EnumValue = 0 },
				{ Name = "HousingEditor", Type = "BindingContext", EnumValue = 1 },
				{ Name = "HousingEditorBasicDecorMode", Type = "BindingContext", EnumValue = 2 },
				{ Name = "HousingEditorExpertDecorMode", Type = "BindingContext", EnumValue = 3 },
				{ Name = "HousingEditorCustomizeMode", Type = "BindingContext", EnumValue = 4 },
				{ Name = "HousingEditorCleanupMode", Type = "BindingContext", EnumValue = 5 },
				{ Name = "HousingEditorLayoutMode", Type = "BindingContext", EnumValue = 6 },
				{ Name = "HousingEditorBasicAndExpertDecorMode", Type = "BindingContext", EnumValue = 7 },
				{ Name = "HousingEditorExteriorCustomizationMode", Type = "BindingContext", EnumValue = 8 },
				{ Name = "GamepadModeInGameCore", Type = "BindingContext", EnumValue = 9 },
			},
		},
		{
			Name = "BindingSet",
			Type = "Enumeration",
			NumValues = 4,
			MinValue = 0,
			MaxValue = 3,
			Fields =
			{
				{ Name = "Default", Type = "BindingSet", EnumValue = 0 },
				{ Name = "Account", Type = "BindingSet", EnumValue = 1 },
				{ Name = "Character", Type = "BindingSet", EnumValue = 2 },
				{ Name = "Current", Type = "BindingSet", EnumValue = 3 },
			},
		},
		{
			Name = "CustomBindingType",
			Type = "Enumeration",
			NumValues = 1,
			MinValue = 0,
			MaxValue = 0,
			Fields =
			{
				{ Name = "VoicePushToTalk", Type = "CustomBindingType", EnumValue = 0 },
			},
		},
		{
			Name = "TurnStrafeStyle",
			Type = "Enumeration",
			NumValues = 3,
			MinValue = 0,
			MaxValue = 2,
			Fields =
			{
				{ Name = "Modern", Type = "TurnStrafeStyle", EnumValue = 0 },
				{ Name = "Legacy", Type = "TurnStrafeStyle", EnumValue = 1 },
				{ Name = "Custom", Type = "TurnStrafeStyle", EnumValue = 2 },
			},
		},
		{
			Name = "InputCommandCallback",
			Type = "CallbackType",

			Arguments =
			{
				{ Name = "keystate", Type = "cstring", Nilable = false },
			},
		},
	},

	Predicates =
	{
	},
};

APIDocumentation:AddDocumentationTable(KeyBindings);