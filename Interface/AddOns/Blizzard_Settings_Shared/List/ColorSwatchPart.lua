-- Color swatch part of a row. The row creates the swatch in OnLoad with CreateColorSwatch and anchors it.
SettingsColorSwatchPartMixin = {};

function SettingsColorSwatchPartMixin:CreateColorSwatch(template)
	self.ColorSwatch = CreateFrame("Button", nil, self, template or "SettingsColorSwatchTemplate");
end

function SettingsColorSwatchPartMixin:ReleaseColorSwatch()
	self.ColorSwatch:SetScript("OnClick", nil);
end

-- Clicking the row's tooltip region opens the swatch.
function SettingsColorSwatchPartMixin:EnableSwatchTooltipClick()
	self.Tooltip:SetScript("OnMouseUp", function(_tooltip, button, upInside)
		if button ~= "LeftButton" or not upInside then
			return;
		end

		self.ColorSwatch:Click();
	end);
end

function SettingsColorSwatchPartMixin:InitSwatchTooltip(title, text)
	self.ColorSwatch:SetScript("OnEnter", function()
		local tooltip = GetAppropriateTooltip();
		tooltip:SetOwner(self.ColorSwatch, "ANCHOR_RIGHT");
		GameTooltip_SetTitle(tooltip, title);
		GameTooltip_AddNormalLine(tooltip, text);
		tooltip:Show();
	end);

	self.ColorSwatch:SetScript("OnLeave", function()
		GetAppropriateTooltip():Hide();
	end);
end
