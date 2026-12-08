SettingsDropdownNarrationContextMixin = {};

function SettingsDropdownNarrationContextMixin:NarrationGetContext()
	local dropdownContext = NARRATION_OBJECT_DROPDOWN;
	if not self.Dropdown:IsEnabled() then
		dropdownContext = NARRATION_STATUS_DISABLED_FORMAT:format(NARRATION_OBJECT_DROPDOWN);
	end

	local valueText = self.Dropdown:GetText();
	local indexString = self:GetParent():GetNarrationIndexString();
	return NarrationUtil.MakeNarrationString(dropdownContext, valueText, indexString);
end

-- Dropdown part of a row. The row must have a Tooltip child, creates the dropdown in OnLoad with CreateDropdown and anchors it.
SettingsDropdownPartMixin = {};

function SettingsDropdownPartMixin:GetDropdownSetting()
	return self:GetSetting();
end

function SettingsDropdownPartMixin:GetDropdownOptions()
	local initializer = self:GetElementData();
	return initializer:GetOptions();
end

function SettingsDropdownPartMixin:CreateDropdown(dropdownType)
	self.Control = CreateFrame("Frame", nil, self, dropdownType or "SettingsDropdownWithButtonsTemplate");

	Mixin(self.Control,
		NarrationForwardNameToParentMixin,
		NarrationForwardDescriptionToParentMixin,
		SettingsDropdownNarrationContextMixin,
		NarrationSkipTooltipsMixin
	);

	Mixin(self.Tooltip, NarrationForwardToParentMixin);

	self.Control.Dropdown:SetWidth(220);

	local function OnMenuOpen(dropdown)
		local initializer = self:GetElementData();
		if initializer.OnShow then
			initializer.OnShow();
		end
	end

	local function OnMenuClose(dropdown, menu, closeReason)
		local initializer = self:GetElementData();
		if initializer.OnHide then
			initializer.OnHide();
		end
	end

	self.Control.Dropdown:RegisterCallback(DropdownButtonMixin.Event.OnMenuOpen, OnMenuOpen);
	self.Control.Dropdown:RegisterCallback(DropdownButtonMixin.Event.OnMenuClose, OnMenuClose);

	Mixin(self.Control.Dropdown, NarrationForwardToParentMixin, DefaultTooltipMixin);

	NarrationUtil.SetStaticName(self.Control.DecrementButton, NARRATION_DROPDOWN_PREVIOUS_OPTION);
	NarrationUtil.SetStaticName(self.Control.IncrementButton, NARRATION_DROPDOWN_NEXT_OPTION);
end

function SettingsDropdownPartMixin:ShouldHideSteppers()
	if self.forceSteppersHidden then
		return true;
	end

	local data = self:GetElementData().data;
	return data and data.forceSteppersHidden;
end

function SettingsDropdownPartMixin:UpdateSelectionText()
	local initializer = self:GetElementData();
	self.Control.Dropdown:SetSelectionText(initializer.getSelectionTextFunc);
	self.Control.Dropdown:UpdateToMenuSelections(self.Control.Dropdown:GetMenuDescription());
end

function SettingsDropdownPartMixin:InitDropdown()
	local setting = self:GetDropdownSetting();
	local initializer = self:GetElementData();
	local options = self:GetDropdownOptions();
	local initTooltip = Settings.CreateOptionsInitTooltip(setting, initializer:GetName(), initializer:GetTooltip(), options, initializer);
	self:SetupDropdownMenu(self.Control.Dropdown, setting, options, initTooltip, initializer);

	if self:ShouldHideSteppers() then
		self.Control:HideSteppers();
	else
		self.Control:SetSteppersShown(self.Control.Dropdown:HasOnlyRadioDescriptions());
	end

	self:UpdateSelectionText();
end

function SettingsDropdownPartMixin:SetupDropdownMenu(button, setting, options, initTooltip, initializer)
	local inserter = Settings.CreateDropdownOptionInserter(setting, options, initializer);
	Settings.InitDropdown(self.Control.Dropdown, setting, inserter, initTooltip, initializer);
end

-- For rows where the dropdown setting is not the row's single setting, so the generic OnSettingValueChanged does not apply.
function SettingsDropdownPartMixin:OnDropdownSettingValueChanged(setting, value)
	local initializer = self:GetElementData();
	if initializer.reinitializeOnValueChanged then
		self:InitDropdown();
	end

	self:EvaluateState();
end
