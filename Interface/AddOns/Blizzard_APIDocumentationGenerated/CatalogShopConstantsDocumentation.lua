local CatalogShopConstants =
{
	Tables =
	{
		{
			Name = "ProductHiddenReason",
			Type = "Enumeration",
			NumValues = 5,
			MinValue = 0,
			MaxValue = 4,
			Fields =
			{
				{ Name = "NotHidden", Type = "ProductHiddenReason", EnumValue = 0 },
				{ Name = "HidePartiallyOwned", Type = "ProductHiddenReason", EnumValue = 1 },
				{ Name = "HideFullyOwned", Type = "ProductHiddenReason", EnumValue = 2 },
				{ Name = "HideAlways", Type = "ProductHiddenReason", EnumValue = 3 },
				{ Name = "RequiresRelatedProduct", Type = "ProductHiddenReason", EnumValue = 4 },
			},
		},
		{
			Name = "ProductPriceFilterReason",
			Type = "Enumeration",
			NumValues = 3,
			MinValue = 0,
			MaxValue = 2,
			Fields =
			{
				{ Name = "Unfiltered", Type = "ProductPriceFilterReason", EnumValue = 0 },
				{ Name = "UnsupportedCurrency", Type = "ProductPriceFilterReason", EnumValue = 1 },
				{ Name = "NoPrice", Type = "ProductPriceFilterReason", EnumValue = 2 },
			},
		},
		{
			Name = "CatalogShopVirtualCurrencyConstants",
			Type = "Constants",
			Values =
			{
				{ Name = "HEARTHSTEEL_VC_CURRENCY_CODE", Type = "cstring", Value = "XVV" },
				{ Name = "TRADERS_TENDER_VC_CURRENCY_CODE", Type = "cstring", Value = "XWP" },
			},
		},
	},

	Predicates =
	{
	},
};

APIDocumentation:AddDocumentationTable(CatalogShopConstants);