function CreateSettingsDropdownWithButtonInitializer(setting, options, tooltip, buttonText, buttonClick, buttonEnabled, buttonTooltip)
	local data = Settings.CreateSettingInitializerData(setting, options, tooltip);
	data.buttonText = buttonText;
	data.OnButtonClick = buttonClick;
	data.buttonEnabled = buttonEnabled;
	data.buttonTooltip = buttonTooltip;

	return Settings.CreateSettingInitializer("SettingsDropdownWithButtonControlTemplate", data);
end

SettingsDropdownWithButtonControlMixin = CreateFromMixins(SettingsControlMixin, SettingsDropdownPartMixin, SettingsButtonPartMixin, SettingsBindingGroupMixin);

SettingsDropdownWithButtonControlMixin.bindingGroup = SettingsBindingGroupUtil.Create("SettingsDropdownWithButtonControl",
{
	{GAMEPAD_DPAD_RIGHT, "IncrementDropdown"},
	{GAMEPAD_DPAD_LEFT, "DecrementDropdown"},
	{GAMEPAD_FACE_BOTTOM, "OpenDropdown"},
});

local LINE_HEIGHT = 26;
local HALF_LINE_HEIGHT = LINE_HEIGHT / 2;

function SettingsDropdownWithButtonControlMixin:OnLoad()
	SettingsControlMixin.OnLoad(self);

	self.Tooltip:ClearAllPoints();
	self.Tooltip:SetPoint("TOPLEFT");
	self.Tooltip:SetPoint("BOTTOMRIGHT", self, "TOP", -80, -LINE_HEIGHT);

	self:CreateDropdown();
	self.Control:SetPoint("LEFT", self, "TOP", -48, 3 - HALF_LINE_HEIGHT);

	self:CreateButton();
	self.Button:SetPoint("CENTER", self, "BOTTOM", 0, HALF_LINE_HEIGHT);

	self.ButtonLine = CreateFrame("Frame", nil, self);
	self.ButtonLine:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -LINE_HEIGHT);
	self.ButtonLine:SetPoint("BOTTOMRIGHT");
	self.ButtonLine:SetScript("OnSizeChanged", function()
		self:UpdateButtonCursorAnchor();
	end);

	Mixin(self.Button, DefaultTooltipMixin, SettingsButtonNarrationContextMixin, NarrationSkipTooltipsMixin);
	DefaultTooltipMixin.OnLoad(self.Button);

	self.Button:SetMotionScriptsWhileDisabled(true);
end

function SettingsDropdownWithButtonControlMixin:Init(initializer)
	SettingsControlMixin.Init(self, initializer);

	self.Text:SetPoint("LEFT", self, "TOPLEFT", (self:GetIndent() + 37), -HALF_LINE_HEIGHT);
	self.Text:SetPoint("RIGHT", self, "TOP", -85, -HALF_LINE_HEIGHT);

	self:InitDropdown();

	self.Button:SetText(self:EvaluateName());
	self.Button:SetScript("OnClick", self.data.OnButtonClick);
	self.Button:SetTooltipFunc(function()
		GameTooltip_AddNormalLine(SettingsTooltip, self:GetButtonTooltip());
	end);

	self:EvaluateState();
	self:SetSmartNavFocusable(self.Control);

	self:UpdateButtonCursorAnchor();
	SmartNavigation_AddJumpNavigationOverride(self, SMART_NAV_INPUT_DIRECTION.DOWN, self.Button);
	SmartNavigation_AddJumpNavigationOverride(self.Button, SMART_NAV_INPUT_DIRECTION.UP, self);
end

function SettingsDropdownWithButtonControlMixin:UpdateButtonCursorAnchor()
	-- Navigation measures from the left of the button's line, while the offset draws the cursor beside the button.
	local offsetX = (self.ButtonLine:GetWidth() - self.Button:GetWidth()) / 2;
	local cursorAnchor = CreateAnchor("RIGHT", self.ButtonLine, "LEFT", offsetX);
	SmartNavigation_SetCustomCursorAnchorPointForFrame(self.Button, cursorAnchor);
end

function SettingsDropdownWithButtonControlMixin:GetButtonTooltip()
	local buttonTooltip = self.data.buttonTooltip;
	if type(buttonTooltip) == "function" then
		return buttonTooltip();
	end
	return buttonTooltip;
end

function SettingsDropdownWithButtonControlMixin:Release()
	self:ReleaseButton();
	SettingsControlMixin.Release(self);
end

function SettingsDropdownWithButtonControlMixin:NarrationGetContext()
	return self.Control:NarrationGetContext();
end

function SettingsDropdownWithButtonControlMixin:SetValue(value)
	self:InitDropdown();
	self:EvaluateState();
end

function SettingsDropdownWithButtonControlMixin:ApplyEnabledState(enabled)
	self.Control:SetEnabled(enabled);

	local buttonEnabled = enabled and (not self.data.buttonEnabled or self.data.buttonEnabled());
	self.Button:SetEnabled(buttonEnabled);
end
