function CreateSettingsExpandableSectionInitializer(name)
	local initializer = CreateFromMixins(SettingsExpandableSectionInitializer);
	initializer:Init("SettingsExpandableSectionTemplate");
	initializer.data = {name = name};
	return initializer;
end

SettingsExpandableSectionInitializer = CreateFromMixins(ScrollBoxFactoryInitializerMixin, SettingsElementHierarchyMixin, SettingsSearchableElementMixin);

function SettingsExpandableSectionInitializer:GetExtent()
	error("Implement GetExtent");
end

function SettingsExpandableSectionInitializer:GetName()
	return self.data and self.data.name or "";
end

SettingsExpandableSectionMixin = CreateFromMixins(SettingsRowMixin);

function SettingsExpandableSectionMixin:OnLoad()
	SettingsRowMixin.OnLoad(self);

	self.Button:SetScript("OnClick", function(button, buttonName, down)
		local initializer = self:GetElementData();
		local data = initializer.data;
		data.expanded = not data.expanded;

		self:SetHeight(self:CalculateHeight());

		self:OnExpandedChanged(data.expanded);
	end);
end

function SettingsExpandableSectionMixin:OnExpandedChanged(expanded)
	error("Implement OnExpandedChanged");
end

function SettingsExpandableSectionMixin:Init(initializer)
	SettingsRowMixin.Init(self, initializer);

	local name = initializer:GetName();
	self.Button.Text:SetText(name);

	local cursorAnchor = CreateAnchor("RIGHT", self.Button, "LEFT");
	SmartNavigation_SetCustomCursorAnchorPointForFrame(self.Button, cursorAnchor);
	SmartNavigation_AddIgnoreInputNavigationOverride(self.Button, SMART_NAV_INPUT_DIRECTION.RIGHT);
end
