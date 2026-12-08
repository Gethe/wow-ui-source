SettingsButtonNarrationContextMixin = {};

function SettingsButtonNarrationContextMixin:NarrationGetContext()
	local indexString = self:GetParent():GetNarrationIndexString();
	return NarrationUtil.MakeNarrationString(NARRATION_OBJECT_BUTTON, indexString);
end

-- Button part of a row. The row creates the button in OnLoad with CreateButton and anchors it.
SettingsButtonPartMixin = {};

function SettingsButtonPartMixin:CreateButton()
	self.Button = CreateFrame("Button", nil, self, "UIPanelButtonTemplate");
	self.Button:SetWidth(200, 26);
end

function SettingsButtonPartMixin:ReleaseButton()
	self.Button:SetScript("OnClick", nil);
end

function SettingsButtonPartMixin:EvaluateName()
	if type(self.data.buttonText) == "function" then
		return self.data.buttonText();
	end

	return self.data.buttonText;
end
