local MultiSelectUI =
{
	Name = "MultiSelectUI",
	Type = "System",
	Namespace = "C_MultiSelect",
	Environment = "All",

	Functions =
	{
		{
			Name = "OnMouseDown",
			Type = "Function",
		},
		{
			Name = "OnMouseUp",
			Type = "Function",
		},
	},

	Events =
	{
		{
			Name = "MultiSelectDragStatusChanged",
			Type = "Event",
			LiteralName = "MULTI_SELECT_DRAG_STATUS_CHANGED",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "isDragActive", Type = "bool", Nilable = false },
			},
		},
	},

	Tables =
	{
	},

	Predicates =
	{
	},
};

APIDocumentation:AddDocumentationTable(MultiSelectUI);