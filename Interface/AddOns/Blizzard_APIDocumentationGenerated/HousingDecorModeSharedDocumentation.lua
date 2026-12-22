local HousingDecorModeShared =
{
	Name = "HousingDecorModeShared",
	Type = "System",
	Namespace = "C_HousingDecor",
	Environment = "All",

	Functions =
	{
		{
			Name = "CanCopyTargetDecor",
			Type = "Function",
			Documentation = { "Returns true if the currently hovered or selected decor is a valid target for copying; Always returns false if there is no currently hovered or selected decor" },

			Returns =
			{
				{ Name = "canCopy", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "CanSelectionBeGrouped",
			Type = "Function",
			Documentation = { "Returns true if multiple objects are currently selected and are valid targets for joining together as a persisted group; Does not reflect whether the selection is already grouped (see IsSelectionGrouped)" },

			Returns =
			{
				{ Name = "canGroup", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "CancelActiveEditing",
			Type = "Function",
			Documentation = { "Cancels all in-progress editing of the selected target, which will reset any unsaved changes and deselect the active target" },
		},
		{
			Name = "CommitDecorMovement",
			Type = "Function",
			Documentation = { "Attempt to save the changes made to the currently selected decor instance" },
		},
		{
			Name = "CopyTargetDecor",
			Type = "Function",
			Documentation = { "Attempts to make a copy of the currently hovered or selected decor and store it on a temporary 'clipboard' for pasting" },
		},
		{
			Name = "EnterPreviewState",
			Type = "Function",
		},
		{
			Name = "ExitPreviewState",
			Type = "Function",
		},
		{
			Name = "GetAllHoveredDecorGUIDs",
			Type = "Function",
			MayReturnNothing = true,
			Documentation = { "Returns the guids of all hovered decor, include all that are children or part of a group with the primary hovered decor" },

			Returns =
			{
				{ Name = "decorGUIDs", Type = "table", InnerType = "WOWGUID", Nilable = false },
			},
		},
		{
			Name = "GetAllSelectedDecorGUIDs",
			Type = "Function",
			MayReturnNothing = true,
			Documentation = { "Returns the guids of all selected decor, include all that are children or part of an active multiselect or a group with the primary selected decor" },

			Returns =
			{
				{ Name = "decorGUIDs", Type = "table", InnerType = "WOWGUID", Nilable = false },
			},
		},
		{
			Name = "GetCopiedDecorDyeItems",
			Type = "Function",
			MayReturnNothing = true,
			Documentation = { "Returns the dye items and their total counts for all dyes applied to all the currently copied decor, if any" },

			Returns =
			{
				{ Name = "dyeItemCounts", Type = "table", InnerType = "number", KeyType = "number", Nilable = false },
			},
		},
		{
			Name = "GetHoveredDecorInfo",
			Type = "Function",
			Documentation = { "Returns info for the placed decor instance currently being hovered, if there is one" },

			Returns =
			{
				{ Name = "info", Type = "HousingDecorInstanceInfo", Nilable = true },
			},
		},
		{
			Name = "GetNumPreviewDecor",
			Type = "Function",

			Returns =
			{
				{ Name = "numDecor", Type = "number", Nilable = false },
			},
		},
		{
			Name = "GetSelectedDecorInfo",
			Type = "Function",
			Documentation = { "Returns info for the placed decor instance that's currently selected, if there is one" },

			Returns =
			{
				{ Name = "info", Type = "HousingDecorInstanceInfo", Nilable = true },
			},
		},
		{
			Name = "HasCopiedDecor",
			Type = "Function",
			Documentation = { "Returns true if there is currently a copied decor on the 'clipboard'" },

			Returns =
			{
				{ Name = "hasCopy", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "IsDecorCopyPasteAvailable",
			Type = "Function",
			Documentation = { "Returns true if copying and pasting decor is currently supported" },

			Returns =
			{
				{ Name = "canCopyPaste", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "IsDecorGroupingAvailable",
			Type = "Function",
			Documentation = { "Returns true if grouping decor together is currently supported" },

			Returns =
			{
				{ Name = "canGroup", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "IsDecorMultiselectAvailable",
			Type = "Function",
			Documentation = { "Returns true if selecting multiple decor at once is currently supported" },

			Returns =
			{
				{ Name = "canMultiselect", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "IsDecorSelected",
			Type = "Function",
			Documentation = { "Returns true if a placed decor instance is currently selected" },

			Returns =
			{
				{ Name = "hasSelectedDecor", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "IsGridEnabled",
			Type = "Function",

			Returns =
			{
				{ Name = "gridEnabled", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "IsGridSnapEnabled",
			Type = "Function",

			Returns =
			{
				{ Name = "isGridSnapEnabled", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "IsHouseExteriorHovered",
			Type = "Function",
			Documentation = { "Returns true if the house's exterior is currently being hovered" },

			Returns =
			{
				{ Name = "isHouseExteriorHovered", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "IsHoveringDecor",
			Type = "Function",
			Documentation = { "Returns true if a placed decor instance is currently being hovered" },

			Returns =
			{
				{ Name = "isHoveringDecor", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "IsModeDisabledForPreviewState",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "mode", Type = "HouseEditorMode", Nilable = false },
			},

			Returns =
			{
				{ Name = "isModeDisabled", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "IsPreviewState",
			Type = "Function",

			Returns =
			{
				{ Name = "isPreviewState", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "IsSelectionGrouped",
			Type = "Function",
			Documentation = { "Returns if multiple objects are currently selected and they're currently joined together as a persisted group" },

			Returns =
			{
				{ Name = "isGrouped", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "PasteCopiedDecor",
			Type = "Function",
			Documentation = { "Attempt to paste a duplicate of the decor that was previously copied to the clipboard" },
		},
		{
			Name = "RemovePlacedDecorEntry",
			Type = "Function",
			HasRestrictions = true,
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Placed Decor List APIs currently restricted due to being potentially very expensive operations, may be reworked & opened up in the future" },

			Arguments =
			{
				{ Name = "decorGUID", Type = "WOWGUID", Nilable = false },
			},
		},
		{
			Name = "RemoveSelectedDecor",
			Type = "Function",
			Documentation = { "Attempt to return the currently selected decor instance back to the house chest" },
		},
		{
			Name = "SetGridEnabled",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "gridEnabled", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "SetGridSnapEnabled",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",

			Arguments =
			{
				{ Name = "isGridSnapEnabled", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "SetPlacedDecorEntryHovered",
			Type = "Function",
			HasRestrictions = true,
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Placed Decor List APIs currently restricted due to being potentially very expensive operations, may be reworked & opened up in the future" },

			Arguments =
			{
				{ Name = "decorGUID", Type = "WOWGUID", Nilable = false },
				{ Name = "hovered", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "SetPlacedDecorEntrySelected",
			Type = "Function",
			HasRestrictions = true,
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Placed Decor List APIs currently restricted due to being potentially very expensive operations, may be reworked & opened up in the future" },

			Arguments =
			{
				{ Name = "decorGUID", Type = "WOWGUID", Nilable = false },
				{ Name = "selected", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "SubmitDyedDecorCopyResponse",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Conveys the player's response to the popup dialog shown in reaction to ShowDyedDecorCopyConfirmation" },

			Arguments =
			{
				{ Name = "proceedWithCopy", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "ToggleGroupSelectedDecor",
			Type = "Function",
			Documentation = { "Groups together the currently selected decor, or ungroups them if they're already grouped" },
		},
		{
			Name = "UngroupDecor",
			Type = "Function",
			SecretArguments = "AllowedWhenUntainted",
			Documentation = { "Disbands the group that the specified decor belongs to" },

			Arguments =
			{
				{ Name = "decorGUID", Type = "WOWGUID", Nilable = false },
			},
		},
	},

	Events =
	{
		{
			Name = "HouseExteriorPositionFailure",
			Type = "Event",
			LiteralName = "HOUSE_EXTERIOR_POSITION_FAILURE",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "housingResult", Type = "HousingResult", Nilable = false },
			},
		},
		{
			Name = "HouseExteriorPositionSuccess",
			Type = "Event",
			LiteralName = "HOUSE_EXTERIOR_POSITION_SUCCESS",
			SynchronousEvent = true,
		},
		{
			Name = "HousingDecorCopyPasteAvailabilityChanged",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_COPY_PASTE_AVAILABILITY_CHANGED",
			SynchronousEvent = true,
			Documentation = { "Fires if the functionality for Grouping decor has been broadly enabled or disabled, typically due to some exceptional circumstances" },
			Payload =
			{
				{ Name = "copyPasteEnabled", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "HousingDecorCopyResponse",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_COPY_RESPONSE",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "result", Type = "HousingResult", Nilable = false },
			},
		},
		{
			Name = "HousingDecorGridSnapOccurred",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_GRID_SNAP_OCCURRED",
			SynchronousEvent = true,
		},
		{
			Name = "HousingDecorGridSnapStatusChanged",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_GRID_SNAP_STATUS_CHANGED",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "isGridSnapEnabled", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "HousingDecorGridStatusChanged",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_GRID_STATUS_CHANGED",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "isGridEnabled", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "HousingDecorGroupIDsUpdated",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_GROUP_IDS_UPDATED",
			UniqueEvent = true,
			Documentation = { "Fires when one or more decor's persisted group ids have been updated on the server this frame" },
		},
		{
			Name = "HousingDecorGroupToggled",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_GROUP_TOGGLED",
			SynchronousEvent = true,
			Documentation = { "Fires when the currently selected decor have been toggled as grouped or ungrouped; Note this is prior to the server response, so the decors' GroupIDs will not have been updated yet" },
			Payload =
			{
				{ Name = "isSelectionGrouped", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "HousingDecorGroupingAvailabilityChanged",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_GROUPING_AVAILABILITY_CHANGED",
			SynchronousEvent = true,
			Documentation = { "Fires if the functionality for Grouping decor has been broadly enabled or disabled, typically due to some exceptional circumstances" },
			Payload =
			{
				{ Name = "groupingEnabled", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "HousingDecorMultiselectAdded",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_MULTISELECT_ADDED",
			UniqueEvent = true,
			Documentation = { "Fires when a decor has been added to an active multiselection" },
		},
		{
			Name = "HousingDecorMultiselectAvailabilityChanged",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_MULTISELECT_AVAILABILITY_CHANGED",
			SynchronousEvent = true,
			Documentation = { "Fires if the functionality for Multiselecting decor has been broadly enabled or disabled, typically due to some exceptional circumstances" },
			Payload =
			{
				{ Name = "multiselectEnabled", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "HousingDecorMultiselectReleased",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_MULTISELECT_RELEASED",
			UniqueEvent = true,
			Documentation = { "Fires when the player has been dragging to multiselect, and then releases the drag" },
		},
		{
			Name = "HousingDecorMultiselectRemoved",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_MULTISELECT_REMOVED",
			UniqueEvent = true,
			Documentation = { "Fires when a decor has been removed from an active multiselection" },
		},
		{
			Name = "HousingDecorPasteFailure",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_PASTE_FAILURE",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "result", Type = "HousingResult", Nilable = false },
			},
		},
		{
			Name = "HousingDecorPasteSuccess",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_PASTE_SUCCESS",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "resultInfo", Type = "HousingDecorPasteResultInfo", Nilable = false },
			},
		},
		{
			Name = "HousingDecorPlaceFailure",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_PLACE_FAILURE",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "housingResult", Type = "HousingResult", Nilable = false },
			},
		},
		{
			Name = "HousingDecorPlaceSuccess",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_PLACE_SUCCESS",
			SynchronousEvent = true,
			Documentation = { "Fires on succesfully attempting to place or move a decor; Note that this fires prior to the server processing the attempt" },
			Payload =
			{
				{ Name = "placementInfo", Type = "HousingDecorPlacementInfo", Nilable = false },
			},
		},
		{
			Name = "HousingDecorPreviewStateChanged",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_PREVIEW_STATE_CHANGED",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "isPreviewState", Type = "bool", Nilable = false },
			},
		},
		{
			Name = "HousingDecorRemoved",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_REMOVED",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "decorGUID", Type = "WOWGUID", Nilable = false },
			},
		},
		{
			Name = "HousingDecorRoomChanged",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_ROOM_CHANGED",
			UniqueEvent = true,
			Payload =
			{
				{ Name = "decorGUID", Type = "WOWGUID", Nilable = false },
				{ Name = "roomGUID", Type = "WOWGUID", Nilable = false },
			},
		},
		{
			Name = "HousingDecorSelectResponse",
			Type = "Event",
			LiteralName = "HOUSING_DECOR_SELECT_RESPONSE",
			SynchronousEvent = true,
			Payload =
			{
				{ Name = "result", Type = "HousingResult", Nilable = false },
			},
		},
		{
			Name = "HousingNewDecorPlaceComplete",
			Type = "Event",
			LiteralName = "HOUSING_NEW_DECOR_PLACE_COMPLETE",
			SynchronousEvent = true,
			Documentation = { "Fires after placement of a new decor has finished processing on the server" },
			Payload =
			{
				{ Name = "decorGUID", Type = "WOWGUID", Nilable = false },
			},
		},
		{
			Name = "HousingNewMultiselectedDecorPlaceComplete",
			Type = "Event",
			LiteralName = "HOUSING_NEW_MULTISELECTED_DECOR_PLACE_COMPLETE",
			UniqueEvent = true,
			Documentation = { "Fires after creation of multiple decor has finished processing on the server, ie due to pasting multiple decor at once" },
		},
		{
			Name = "ShowDyedDecorCopyConfirmation",
			Type = "Event",
			LiteralName = "SHOW_DYED_DECOR_COPY_CONFIRMATION",
			SynchronousEvent = true,
		},
	},

	Tables =
	{
		{
			Name = "LightRadiusIndicatorType",
			Type = "Enumeration",
			NumValues = 3,
			MinValue = 0,
			MaxValue = 2,
			Fields =
			{
				{ Name = "Always", Type = "LightRadiusIndicatorType", EnumValue = 0 },
				{ Name = "Overlap", Type = "LightRadiusIndicatorType", EnumValue = 1 },
				{ Name = "Never", Type = "LightRadiusIndicatorType", EnumValue = 2 },
			},
		},
		{
			Name = "HousingDecorPasteResultInfo",
			Type = "Structure",
			Fields =
			{
				{ Name = "numPlacedDecor", Type = "number", Nilable = false },
				{ Name = "numMissingDecor", Type = "number", Nilable = false },
				{ Name = "consumedDyeItemCounts", Type = "table", InnerType = "number", KeyType = "number", Nilable = false },
				{ Name = "numMissingDyes", Type = "number", Nilable = false },
			},
		},
		{
			Name = "HousingDecorPlacementInfo",
			Type = "Structure",
			Fields =
			{
				{ Name = "decorGUID", Type = "WOWGUID", Nilable = false },
				{ Name = "size", Type = "HousingCatalogEntrySize", Nilable = false },
				{ Name = "isNew", Type = "bool", Nilable = false, Documentation = { "Will be true if the decor is newly placed from storage, false if it was already placed and just moved" } },
				{ Name = "isPreview", Type = "bool", Nilable = false },
				{ Name = "isMultiple", Type = "bool", Nilable = false, Documentation = { "True if multiple decor have just been placed, ie as part of a multiselection or group, false if only one" } },
			},
		},
	},

	Predicates =
	{
	},
};

APIDocumentation:AddDocumentationTable(HousingDecorModeShared);