function CreateSettingsListSectionHeaderInitializer(name, tooltip, newTagID)
	local data = {name = name, tooltip = tooltip, newTagID = newTagID};
	return Settings.CreateElementInitializer("SettingsListSectionHeaderTemplate", data);
end

SettingsListSectionHeaderMixin = CreateFromMixins(DefaultTooltipMixin, SettingsRowMixin);

function SettingsListSectionHeaderMixin:OnLoad()
	DefaultTooltipMixin.OnLoad(self);
	SettingsRowMixin.OnLoad(self);
end

function SettingsListSectionHeaderMixin:UpdateTitle()
	local initializer = self:GetElementData();
	local customNameUpdateFunc = initializer.customNameUpdateFunc;
	self.Title:SetTextToFit(customNameUpdateFunc and customNameUpdateFunc() or initializer:GetName());
end

function SettingsListSectionHeaderMixin:NarrationGetName()
	return self.Title:GetText();
end

function SettingsListSectionHeaderMixin:Init(initializer)
	SettingsRowMixin.Init(self, initializer);

	self:UpdateTitle();

	NarrationUtil.SetStaticDescription(self, initializer:GetTooltip());

	self:SetCustomTooltipAnchoring(self.Title, "ANCHOR_RIGHT");

	self:SetTooltipFunc(GenerateClosure(initializer.InitTooltip, initializer));

	self:ApplyNewTag(initializer);
end
