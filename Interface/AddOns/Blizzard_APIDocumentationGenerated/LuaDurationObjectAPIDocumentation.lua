local LuaDurationObjectAPI =
{
	Name = "LuaDurationObjectAPI",
	Type = "ScriptObject",
	ObjectType = "Userdata",
	Environment = "All",

	Functions =
	{
		{
			Name = "Assign",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Copies another duration object and assigns it to this one." },

			Arguments =
			{
				{ Name = "other", Type = "LuaDurationObject", Nilable = false },
			},
		},
		{
			Name = "Copy",
			Type = "Function",
			ReturnsNeverSecret = true,
			Documentation = { "Returns a copy of this duration object." },

			Arguments =
			{
			},

			Returns =
			{
				{ Name = "copy", Type = "LuaDurationObject", Nilable = false },
			},
		},
		{
			Name = "EvaluateElapsedDuration",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Calculates the elapsed duration in seconds and evaluates it against a supplied curve." },

			Arguments =
			{
				{ Name = "curve", Type = "LuaCurveObjectBase", Nilable = false },
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "result", Type = "LuaCurveEvaluatedResult", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "EvaluateElapsedPercent",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Calculates the elapsed duration as a percentage value and evaluates it against a supplied curve." },

			Arguments =
			{
				{ Name = "curve", Type = "LuaCurveObjectBase", Nilable = false },
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "result", Type = "LuaCurveEvaluatedResult", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "EvaluateRemainingDuration",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Calculates the remaining duration in seconds and evaluates it against a supplied curve." },

			Arguments =
			{
				{ Name = "curve", Type = "LuaCurveObjectBase", Nilable = false },
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "result", Type = "LuaCurveEvaluatedResult", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "EvaluateRemainingPercent",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Calculates the remaining duration as a percentage value and evaluates it against a supplied curve." },

			Arguments =
			{
				{ Name = "curve", Type = "LuaCurveObjectBase", Nilable = false },
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "result", Type = "LuaCurveEvaluatedResult", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "EvaluateTotalDuration",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Calculates the total duration in seconds and evaluates it against a supplied curve." },

			Arguments =
			{
				{ Name = "curve", Type = "LuaCurveObjectBase", Nilable = false },
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "result", Type = "LuaCurveEvaluatedResult", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "FormatElapsedDuration",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Formats the elapsed duration of this object to a string." },

			Arguments =
			{
				{ Name = "formatter", Type = "NumericFormatter", Nilable = false },
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "formatted", Type = "string", Nilable = false },
			},
		},
		{
			Name = "FormatRemainingDuration",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Formats the remaining duration of this object to a string." },

			Arguments =
			{
				{ Name = "formatter", Type = "NumericFormatter", Nilable = false },
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "formatted", Type = "string", Nilable = false },
			},
		},
		{
			Name = "FormatTotalDuration",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Formats the total duration of this object to a string." },

			Arguments =
			{
				{ Name = "formatter", Type = "NumericFormatter", Nilable = false },
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "formatted", Type = "string", Nilable = false },
			},
		},
		{
			Name = "GetClock",
			Type = "Function",
			Documentation = { "Returns the clock source used by this object." },

			Arguments =
			{
			},

			Returns =
			{
				{ Name = "clock", Type = "LuaDurationClock", Nilable = true, Documentation = { "If nil, the duration object is using an internal default clock source equivalent to GetTime()." } },
			},
		},
		{
			Name = "GetClockTime",
			Type = "Function",
			Documentation = { "Returns the current time of the clock source used by this object." },

			Arguments =
			{
			},

			Returns =
			{
				{ Name = "clockTime", Type = "FrameTime", Nilable = false },
			},
		},
		{
			Name = "GetElapsedDuration",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Calculates the elapsed duration of the stored time span." },

			Arguments =
			{
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "elapsedDuration", Type = "Seconds", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "GetElapsedPercent",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Calculates the elapsed duration as a percentage value." },

			Arguments =
			{
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "elapsedPercent", Type = "number", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "GetEndTime",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Calculates the end time of the stored time span." },

			Arguments =
			{
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "endTime", Type = "FrameTime", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "GetModRate",
			Type = "Function",
			Documentation = { "Returns the divisor used to convert a duration from real time to base time." },

			Arguments =
			{
			},

			Returns =
			{
				{ Name = "modRate", Type = "number", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "GetRemainingDuration",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Calculates the remaining duration of the stored time span." },

			Arguments =
			{
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "remainingDuration", Type = "Seconds", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "GetRemainingPercent",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Calculates the remaining duration as a percentage value." },

			Arguments =
			{
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "remainingPercent", Type = "number", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "GetStartTime",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Calculates the start time of the stored time span." },

			Arguments =
			{
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "startTime", Type = "FrameTime", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "GetTotalDuration",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Calculates the total duration of the stored time span." },

			Arguments =
			{
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "totalDuration", Type = "Seconds", Nilable = false, SecretCaps = { "Scalar", "Format" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "HasExpired",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Returns true once the duration has reached its end time." },

			Arguments =
			{
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "hasExpired", Type = "bool", Nilable = false, SecretCaps = { "Toggle" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "HasSecretValues",
			Type = "Function",
			ReturnsNeverSecret = true,
			Documentation = { "Returns true if the duration has been configured with any secret values." },

			Arguments =
			{
			},

			Returns =
			{
				{ Name = "hasSecretValues", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "HasStarted",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Returns true once the duration has reached its start time." },

			Arguments =
			{
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "hasStarted", Type = "bool", Nilable = false, SecretCaps = { "Toggle" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "IsActive",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Returns true while the duration is at or after its start time and before its end time." },

			Arguments =
			{
				{ Name = "modifier", Type = "DurationTimeModifier", Nilable = false, Default = "RealTime" },
			},

			Returns =
			{
				{ Name = "isActive", Type = "bool", Nilable = false, SecretCaps = { "Toggle" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "IsZero",
			Type = "Function",
			Documentation = { "Returns true if the duration object is measuring a zero duration time span." },

			Arguments =
			{
			},

			Returns =
			{
				{ Name = "isZero", Type = "bool", Nilable = false, SecretCaps = { "Toggle" }, SecretCapsPolicy = "RequiresNoSecretArgs" },
			},
		},
		{
			Name = "Reset",
			Type = "Function",
			Documentation = { "Resets the duration object to represent a zero duration time span." },

			Arguments =
			{
			},
		},
		{
			Name = "SetClock",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Configures the clock source used by this object." },

			Arguments =
			{
				{ Name = "clock", Type = "LuaDurationClock", Nilable = true, Documentation = { "If nil, the duration object will use an internal default clock source equivalent to GetTime()." } },
			},
		},
		{
			Name = "SetTimeFromEnd",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Configures the duration object to represent an end time and a duration." },

			Arguments =
			{
				{ Name = "endTime", Type = "FrameTime", Nilable = false },
				{ Name = "duration", Type = "Seconds", Nilable = false },
				{ Name = "modRate", Type = "number", Nilable = false, Default = 1, Documentation = { "Optional divisor for converting this time span to a base time." } },
			},
		},
		{
			Name = "SetTimeFromStart",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Configures the duration object to represent a start time and a duration." },

			Arguments =
			{
				{ Name = "startTime", Type = "FrameTime", Nilable = false },
				{ Name = "duration", Type = "Seconds", Nilable = false },
				{ Name = "modRate", Type = "number", Nilable = false, Default = 1, Documentation = { "Optional divisor for converting this time span to a base time." } },
			},
		},
		{
			Name = "SetTimeSpan",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Configures the duration object to represent a fixed start and end time span. If the end time is earlier than the start time, the duration will clamp to zero." },

			Arguments =
			{
				{ Name = "startTime", Type = "FrameTime", Nilable = false },
				{ Name = "endTime", Type = "FrameTime", Nilable = false },
			},
		},
		{
			Name = "SetToDefaults",
			Type = "Function",
			Documentation = { "Resets all state on the duration, and clears the secret values flag." },

			Arguments =
			{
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

APIDocumentation:AddDocumentationTable(LuaDurationObjectAPI);