function CreateSettingsButtonInitializer(name, buttonText, buttonClick, tooltip, addSearchTags, newTagID, gameDataFunc, gameDataEvent)
	local data = {name = name, buttonText = buttonText, buttonClick = buttonClick, tooltip = tooltip, newTagID = newTagID, gameDataFunc = gameDataFunc, gameDataEvent = gameDataEvent};
	local initializer = Settings.CreateElementInitializer("SettingButtonControlTemplate", data);

	-- Buttons are searchable unless addSearchTags is false. Some, like ones that open to a setting category, should not show up in search.
	if addSearchTags ~= false then
		initializer:AddSearchTags(name);
		initializer:AddSearchTags(buttonText);
	end

	return initializer;
end

SettingsButtonControlMixin = CreateFromMixins(SettingsListElementMixin, SettingsButtonPartMixin);

function SettingsButtonControlMixin:OnLoad()
	SettingsListElementMixin.OnLoad(self);

	self:CreateButton();

	Mixin(self.Button, DefaultTooltipMixin, SettingsButtonNarrationContextMixin, NarrationForwardDescriptionToParentMixin);
	DefaultTooltipMixin.OnLoad(self.Button);

	self.Button.New = CreateFrame("Frame", nil, self, "NewFeatureLabelTemplate");
	self.Button.New:SetPoint("CENTER", self.Button, "TOPRIGHT", 0, -2);
	self.Button.New:SetScale(.8);
end

function SettingsButtonControlMixin:AnchorButton(name)
	-- The tooltip region is only needed when the row has a name beside a left-aligned button.
	local showTooltip = false;

	local alignment = self.data.buttonAlignment;
	if alignment == "CENTER" then
		self.Button:SetPoint("CENTER", self, "CENTER", 0, 0);
	elseif alignment == "RIGHT" then
		self.Button:SetPoint("RIGHT", self, "RIGHT", -10, 0);
	elseif name == "" then
		self.Button:SetPoint("LEFT", self.Text, "LEFT", 0, 0);
	else
		self.Button:SetPoint("LEFT", self, "CENTER", -40, 0);
		showTooltip = true;
	end

	self.Tooltip:SetShown(showTooltip);
end

function SettingsButtonControlMixin:Init(initializer)
	SettingsListElementMixin.Init(self, initializer);

	if self.data.gameDataFunc then
		local function OnGameEvent()
			self.data.gameDataFunc(self.Button);
		end
		self.cbrHandles:AddHandle(EventRegistry:RegisterFrameEventAndCallbackWithHandle(self.data.gameDataEvent, OnGameEvent, self));
	end

	self.Button:SetText(self:EvaluateName());
	self.Button:SetScript("OnClick", self.data.buttonClick);
	self.Button:SetTooltipFunc(GenerateClosure(initializer.InitTooltip, initializer));
	self.Button.New:SetShown(initializer.showNew);

	self:AnchorButton(initializer:GetName());
	self:EvaluateState();
	self:SetSmartNavPart(self.Button);
end

function SettingsButtonControlMixin:Release()
	self:ReleaseButton();
	SettingsListElementMixin.Release(self);
end

function SettingsButtonControlMixin:SetButtonState(enabled)
	self.Button:SetEnabled(enabled);
end

-- The row stays readable when only its modify predicates disable the button, so it displays by IsAllowed rather than IsEnabled.
function SettingsButtonControlMixin:EvaluateEnabled()
	local enabled = self:IsEnabled();
	self:SetButtonState(enabled);
	self:DisplayEnabled(self:IsAllowed());
	return enabled;
end
