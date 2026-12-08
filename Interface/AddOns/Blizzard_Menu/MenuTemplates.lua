local SetPropagateMouseMotion = function(frame, propagate)
	frame:SetPropagateMouseMotion(propagate);
end;

local SetPropagateMouseMotionDelegate = CreateSecureDelegate(SetPropagateMouseMotion);

MenuTemplates = {};

--[[
Secure print for debugging purposes only. Remember to comment out the call to DebugPrintSecure
before committing.
]]
local function DebugShouldPrint()
	return MenuConstants.PrintSecure;
end

local function DebugPrintSecure()
	if IsPublicBuild() or (not securecallfunction(DebugShouldPrint)) then
		return;
	end

	UIErrorsFrame:AddMessage("Secure: "..tostring(issecure()));
end

local function CreateMenuElementDescription(template, initializer, data)
	local elementDescription = Menu.CreateMenuElementDescription();
	elementDescription:SetData(data);
	elementDescription:SetElementFactory(function(factory)
		factory(template, initializer);
	end);

	return elementDescription;
end

local function CallFunctionWithVarArgAsParam(func, ...)
	for index = 1, select("#", ...) do
		func(select(index, ...));
	end
end

local function GetCheckboxSoundKit(description)
	if description:IsSelected() then
		return MenuVariants.GetCheckboxCheckSoundKit();
	else
		return MenuVariants.GetCheckboxUncheckSoundKit();
	end
end

local function GetButtonSoundKit(description)
	return MenuVariants.GetButtonSoundKit();
end

local function MenuButtonNarrationGetName(self)
	local description = self:GetElementDescription();
	if description then
		return MenuUtil.GetElementText(description);
	end

	return nil;
end

local function MenuButtonNarrationGetContext(self)
	local description = self:GetElementDescription();
	if not description then
		return nil;
	end

	local objectName = NARRATION_OBJECT_BUTTON;
	if description:CanOpenSubmenu() then
		objectName = NARRATION_OBJECT_SUBMENU;
	elseif description:IsCheckbox() then
		objectName = NARRATION_OBJECT_CHECK_BUTTON;
	elseif description:IsRadio() then
		objectName = NARRATION_OBJECT_RADIO_BUTTON;
	end

	if description:IsSelected() then
		return NARRATION_STATUS_SELECTED_FORMAT:format(objectName);
	end

	return objectName;
end

local function MenuButtonNarrationGetIndexInfo(self)
	local menu = self.owningMenu;
	if not menu then
		return nil;
	end

	local selfDescription = self:GetElementDescription();
	local index = 0;
	local total = 0;
	menu:EnumerateElementDescriptions(function(_, elementDescription)
		if elementDescription:HasResponder() or elementDescription:CanOpenSubmenu() then
			total = total + 1;
			if elementDescription == selfDescription then
				index = total;
			end
		end
	end);

	return NarrationUtil.MakeIndexInfo(index, total);
end

--[[
Final initializer is called after all other initializers are called so that
the recursion functions here can find any of the regions that were attached.
]]--
local function ButtonFinalInitializer(button, description, menu)
	MenuTemplates.RecurseSetupFontString(button);

	local enabled = description:IsEnabled();
	button:SetEnabled(enabled);

	MenuTemplates.SetHierarchyEnabled(button, enabled);

	button.owningMenu = menu;
	button.NarrationGetName = MenuButtonNarrationGetName;
	button.NarrationGetContext = MenuButtonNarrationGetContext;
	button.NarrationGetIndexInfo = MenuButtonNarrationGetIndexInfo;
end

local function OnButtonEnable(button)
	MenuTemplates.SetHierarchyEnabled(button, true);
end

local function OnButtonDisable(button)
	MenuTemplates.SetHierarchyEnabled(button, false);
end

local function OnButtonClick(button, buttonName)
	local description = button:GetElementDescription();
	if not description:CanOpenSubmenu() or description:ShouldPlaySoundOnSubmenuClick() then
		PlaySound(description:GetSoundKit());
	end

	description:Pick(MenuInputContext.MouseButton, buttonName);

	--securecallfunction(DebugPrintSecure);
end

local function ShowHighlight(button, description)
	button.highlight:Show();
	button.highlight:SetAlpha(description:IsEnabled() and 1 or MenuVariants.DisabledHighlightOpacity);
end

local function OnButtonEnter(button, description)
	ShowHighlight(button, description);
end

local function OnButtonLeave(button, description)
	button.highlight:Hide();
end

local function ButtonInitializer(button, description, menu)
	if description:CanOpenSubmenu() then
		MenuVariants.CreateSubmenuArrow(button);
	end

	MenuVariants.CreateHighlight(button);

	--[[
	Visibility cannot be automatically toggled on the HIGHLIGHT layer
	because the highlight needs to be the bottom render layer.
	]]--
	button.OnEnter = OnButtonEnter;
	button.OnLeave = OnButtonLeave;

	--[[
	Setup the button for gamepad interactions.
	]]--
	if (InputUtil.IsGamepadUIEnabled()) then
		--The button will not re-highlight if it is reinitialized while the cursor is already over the button.
		local smartNavButton = SmartNavigation:GetCurrentButton();
		if (smartNavButton and smartNavButton.highlight) then
			ShowHighlight(smartNavButton, description);
		end

		-- Set custom cursor offsets for menu buttons
		button.customSmartNavOffsetX = 0;
	else
		if button:IsMouseMotionFocus() then
			ShowHighlight(button, description);
		end
	end

	if description:ShouldPollEnabled() then
		button:NewTicker(MenuConstants.ElementPollFrequencySeconds, function()
			button:SetEnabled(description:IsEnabled());
		end);
	end

	button:SetMotionScriptsWhileDisabled(true);
	button:SetScript("OnEnable", OnButtonEnable);
	button:SetScript("OnDisable", OnButtonDisable);
	button:SetScript("OnClick", OnButtonClick);
end

local function CreateButtonDescription(data)
	local elementDescription = CreateMenuElementDescription("Button", ButtonInitializer, data);
	elementDescription:SetFinalInitializer(ButtonFinalInitializer);
	return elementDescription;
end

function MenuTemplates.RecurseSetupFontString(frame)
	--[[
	Applying the enabled state is deferred until all initializers are called so that any
	construction or initialization of any regions is finished before we attempt to traverse
	the hierarchy and apply new states.
	]]--

	--[[
	Cache our current and disabled color so we can switch between them as the button
	enabled state is changed. When a use case for changing the disabled color appears,
	add an API to return the desired color(s).
	]]--

	local function TrySetupFontString(region)
		if region:IsObjectType("FontString") then
			local fontString = region;
			local autoEnableTextColors =
			{
				[true] = CreateColor(fontString:GetTextColor()),
				[false] = DISABLED_FONT_COLOR,
			};

			-- Compositor replaces __index with a function. Also note that
			-- you cannot acquire the original function again once SetTextColor
			-- is assigned because the mt will return the assigned function instead.
			local originalSetTextColor;
			local mt = getmetatable(fontString);
			if type(mt.__index) == "function" then
				originalSetTextColor = mt.__index(fontString, "SetTextColor");
			elseif not fontString.autoEnableTextColors then
				originalSetTextColor = fontString.SetTextColor;
			end

			if originalSetTextColor then
				fontString.SetTextColor = function(self, r, g, b, a)
					-- The intention here is to update the cached color for 'enabled/true' so that it can be
					-- restored as the frame changes enabled state. This treats any color other than
					-- DISABLED_FONT_COLOR as an enabled color.
					if not IsRGBAEqualToColor(r, g, b, a, autoEnableTextColors[false]) then
						autoEnableTextColors[true] = CreateColor(r, g, b, a);
					end
					originalSetTextColor(self, r, g, b, a);
				end;
				fontString.autoEnableTextColors = autoEnableTextColors;
			end
		end
	end
	CallFunctionWithVarArgAsParam(TrySetupFontString, frame:GetRegions());
	CallFunctionWithVarArgAsParam(MenuTemplates.RecurseSetupFontString, frame:GetChildren());
end

function MenuTemplates.SetHierarchyEnabled(frame, enabled)
	local function Recurse(frame)
		if frame.noRecurseHierarchy then
			return;
		end

		local function SetAutoEnabled(region)
			if region.noRecurseHierarchy then
				return;
			end

			if frame.lockedEnabledState ~= nil then
				enabled = frame.lockedEnabledState;
			end

			if region:IsObjectType("FontString") and region.autoEnableTextColors then
				local fontString = region;
				local textColor = fontString.autoEnableTextColors[enabled];
				fontString:SetTextColor(textColor:GetRGBA());
			elseif region:IsObjectType("Texture") then
				region:SetDesaturation(enabled and 0 or 1);
			end
		end
		CallFunctionWithVarArgAsParam(SetAutoEnabled, frame:GetRegions());
		CallFunctionWithVarArgAsParam(Recurse, frame:GetChildren());
	end

	Recurse(frame);
end

function MenuTemplates.CreateFrame(initializer, data)
	return CreateMenuElementDescription("Frame", initializer, data);
end

function MenuTemplates.CreateTemplate(template, initializer, data)
	return CreateMenuElementDescription(template, initializer, data);
end

function MenuTemplates.CreateTitle(text)
	local function Initializer(frame, description, menu)
		local fontString = MenuVariants.CreateFontString(frame);
		frame.fontString = fontString;
		fontString:SetTextToFit(text);
		SmartNavigation_MarkFrameIgnored(frame);
	end

	return MenuTemplates.CreateFrame(Initializer);
end

function MenuTemplates.CreateButton(text, callback, data)
	local function Initializer(button, description, menu)
		local fontString = MenuVariants.CreateFontString(button);
		button.fontString = fontString;
		fontString:SetTextToFit(text);
	end

	local elementDescription = CreateButtonDescription(data);
	elementDescription:SetSoundKit(GetButtonSoundKit);
	elementDescription:AddInitializer(Initializer);
	elementDescription:SetResponder(callback);
	return elementDescription;
end

function MenuTemplates.CreateRedHighlightButton(text, callback, data)
	local function Initializer(button, description, menu)
		local fontString = MenuVariants.CreateFontString(button);
		button.fontString = fontString;
		fontString:SetTextColor(RED_FONT_COLOR:GetRGB());
		fontString:SetTextToFit(text);

		button.highlight:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight");
		button.highlight:SetVertexColor(RED_FONT_COLOR:GetRGB());
	end

	local function OnEnter(button)
		button.fontString:SetTextColor(WHITE_FONT_COLOR:GetRGB());
	end

	local function OnLeave(button)
		button.fontString:SetTextColor(RED_FONT_COLOR:GetRGB());
	end

	local elementDescription = CreateButtonDescription(data);
	elementDescription:SetSoundKit(GetButtonSoundKit);
	elementDescription:AddInitializer(Initializer);
	elementDescription:SetOnEnter(OnEnter);
	elementDescription:SetOnLeave(OnLeave);
	elementDescription:SetResponder(callback);
	return elementDescription;
end

--[[
Radio and checkbox textures both share a 2 texture setup where a second texture is created
only if the data is selected.
]]
function MenuTemplates.CreateSelectionTextures(frame, isSelected, data, unselectedAtlas, selectedAtlas)
	local leftTexture1 = frame:AttachTexture();
	frame.leftTexture1 = leftTexture1;
	leftTexture1:SetAtlas(unselectedAtlas, TextureKitConstants.UseAtlasSize);

	-- Avoiding creating the second texture unnecessarily.
	local leftTexture2 = nil;
	if isSelected(data) then
		leftTexture2 = frame:AttachTexture();
		local layer, drawLevel = leftTexture1:GetDrawLayer();
		leftTexture2:SetDrawLayer(layer, drawLevel + 1);
		leftTexture2:SetAtlas(selectedAtlas, TextureKitConstants.UseAtlasSize);
	end

	frame.leftTexture2 = leftTexture2;
	return leftTexture1, leftTexture2;
end

function MenuTemplates.CreateCheckbox(text, isSelected, onSelect, data)
	local function Initializer(button, description, menu)
		MenuVariants.CreateCheckbox(text, button, isSelected, data);
	end

	local elementDescription = CreateButtonDescription(data);
	elementDescription:SetSoundKit(GetCheckboxSoundKit);
	elementDescription:AddInitializer(Initializer);
	elementDescription:SetCheckbox(true);
	elementDescription:SetIsSelected(isSelected);
	elementDescription:SetResponder(onSelect);
	elementDescription:SetResponse(MenuResponse.Refresh);
	return elementDescription;
end

function MenuTemplates.CreateRadio(text, isSelected, onSelect, data)
	local function Initializer(button, description, menu)
		MenuVariants.CreateRadio(text, button, isSelected, data);
	end

	local elementDescription = CreateButtonDescription(data);
	elementDescription:SetSoundKit(GetButtonSoundKit);
	elementDescription:AddInitializer(Initializer);
	elementDescription:SetRadio(true);
	elementDescription:SetIsSelected(isSelected);
	elementDescription:SetResponder(onSelect);
	return elementDescription;
end

-- Attach text here instead of the template for content sizing calculations fixes if other pieces get attached elsewhere.
local function CreateHighlightButtonText(button)
	local fontString = button:AttachFontString();
	fontString:SetPoint("TOPLEFT", 14, 0);
	fontString:SetSize(200, 20);
	fontString:SetFontObject("GameFontNormal");
	fontString:SetJustifyH("LEFT");
	fontString:SetMaxLines(1);
	button.Text = fontString;
end

local function SetHighlightButtonFinalInitializer(button, _description, menu)
	button.owningMenu = menu;
	button.NarrationGetName = MenuButtonNarrationGetName;
	button.NarrationGetContext = MenuButtonNarrationGetContext;
	button.NarrationGetIndexInfo = MenuButtonNarrationGetIndexInfo;
end

function MenuTemplates.CreateHighlightButton(text, onSelect, data, onEnter)
	local optionDescription = CreateMenuElementDescription("WowMenuDropdownHighlightButtonTemplate");

	local truncated = false;

	local function OnEnter(button)
		button.HighlightBGTex:SetAlpha(0.15);

		if truncated then
			local description = button:GetElementDescription();
			MenuUtil.ShowTooltipEx(button, description:GetTooltipFrame(), function(tooltip)
				GameTooltip_SetTitle(tooltip, text);
			end);
		end

		if onEnter then
			onEnter(data);
		end
	end

	local function OnLeave(button)
		button.HighlightBGTex:SetAlpha(0);

		local description = button:GetElementDescription();
		MenuUtil.HideTooltipEx(button, description:GetTooltipFrame());
	end

	optionDescription:AddInitializer(function(button, description, _menu)
		button:SetScript("OnClick", function(_button, buttonName)
			description:Pick(MenuInputContext.MouseButton, buttonName);
		end);

		if optionDescription:CanOpenSubmenu() then
			MenuVariants.CreateSubmenuArrow(button);
		end

		CreateHighlightButtonText(button);

		-- This button template is modified in Languages.lua to hide the text and display
		-- a texture for each locale, so we need to redisplay the text. We don't have to worry
		-- about that texture here because it is managed by the compositor.
		button.Text:Show();
		button.Text:SetTextToFit(text);
		button.Text:SetWidth(button.Text:GetWidth() + 15);

		button.HighlightBGTex:SetAlpha(0);

		if description:IsEnabled() then
			button.Text:SetTextColor(VERY_LIGHT_GRAY_COLOR:GetRGB());
		else
			button.Text:SetTextColor(DISABLED_FONT_COLOR:GetRGB());
		end

		truncated = button.Text:IsTruncated();

		button:Layout();
	end);

	optionDescription:SetFinalInitializer(SetHighlightButtonFinalInitializer);
	optionDescription:SetResponder(onSelect);
	optionDescription:SetOnEnter(OnEnter);
	optionDescription:SetOnLeave(OnLeave);
	optionDescription:SetData(data);

	return optionDescription;
end

function MenuTemplates.CreateHighlightRadio(text, isSelected, onSelect, data, onEnter)
	local optionDescription = CreateMenuElementDescription("WowMenuDropdownHighlightButtonTemplate");

	local truncated = false;

	local function OnEnter(button)
		button.HighlightBGTex:SetAlpha(0.15);

		local description = button:GetElementDescription();
		if description:IsEnabled() and not description:IsSelected() then
			button.Text:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB());
		end

		if truncated then
			MenuUtil.ShowTooltipEx(button, description:GetTooltipFrame(), function(tooltip)
				GameTooltip_SetTitle(tooltip, text);
			end);
		end

		if onEnter then
			onEnter(data);
		end
	end

	local function OnLeave(button)
		button.HighlightBGTex:SetAlpha(0);

		local description = button:GetElementDescription();
		if description:IsEnabled() and not description:IsSelected() then
			button.Text:SetTextColor(VERY_LIGHT_GRAY_COLOR:GetRGB());
		end

		MenuUtil.HideTooltipEx(button, description:GetTooltipFrame());
	end

	optionDescription:AddInitializer(function(button, description, menu)
		button:SetScript("OnClick", function(button, buttonName)
			description:Pick(MenuInputContext.MouseButton, buttonName);
		end);

		CreateHighlightButtonText(button);

		-- This button template is modified in Languages.lua to hide the text and display
		-- a texture for each locale, so we need to redisplay the text. We don't have to worry
		-- about that texture here because it is managed by the compositor.
		button.Text:Show();
		button.Text:SetTextToFit(text);
		-- Give enough room should any icon be added to the far right the spacing is fine between them.
		button.Text:SetWidth(button.Text:GetWidth() + 45);

		button.HighlightBGTex:SetAlpha(0);

		if description:IsSelected() then
			button.Text:SetTextColor(NORMAL_FONT_COLOR:GetRGBA());
		elseif description:IsEnabled() then
			button.Text:SetTextColor(VERY_LIGHT_GRAY_COLOR:GetRGB());
		else
			button.Text:SetTextColor(DISABLED_FONT_COLOR:GetRGB());
		end

		truncated = button.Text:IsTruncated();

		button:Layout();
	end);

	optionDescription:SetFinalInitializer(SetHighlightButtonFinalInitializer);
	optionDescription:SetIsSelected(isSelected);
	optionDescription:SetResponder(onSelect);
	optionDescription:SetOnEnter(OnEnter);
	optionDescription:SetOnLeave(OnLeave);
	optionDescription:SetRadio(true);
	optionDescription:SetData(data);

	return optionDescription;
end

function MenuTemplates.CreateSpacer(extent)
	local function Initializer(frame, description, menu)
		frame:SetHeight(extent or 10);
		SmartNavigation_MarkFrameIgnored(frame);
	end

	return MenuTemplates.CreateFrame(Initializer);
end

function MenuTemplates.CreateDivider()
	local function Initializer(frame, description, menu)
		frame.divider = MenuVariants.CreateDivider(frame);
		SmartNavigation_MarkFrameIgnored(frame);
	end

	return MenuTemplates.CreateFrame(Initializer);
end

function MenuTemplates.CreateColorSwatch(text, callback, colorInfo)
	local function Initializer(frame, description, menu)
		local fontString = MenuVariants.CreateFontString(frame);
		frame.fontString = fontString;
		frame.fontString:SetTextToFit(text);

		local colorSwatch = frame:AttachTemplate("ColorSwatchTemplate");
		frame.colorSwatch = colorSwatch;
		colorSwatch:SetPoint("RIGHT");
		colorSwatch:SetSize(16, 16);
		colorSwatch:SetColorRGB(colorInfo.r, colorInfo.g, colorInfo.b);
	end

	local elementDescription = CreateButtonDescription(colorInfo);
	elementDescription:SetSoundKit(GetButtonSoundKit);
	elementDescription:AddInitializer(Initializer);
	elementDescription:SetResponder(callback);
	return elementDescription;
end

function MenuTemplates.CreateSearchEntry(text, callback, data)
	local function Initializer(button, description, menu)
		MenuVariants.CreateSearchEntry(text, button, data);
	end

	local elementDescription = CreateButtonDescription(data);
	elementDescription:SetSoundKit(GetButtonSoundKit);
	elementDescription:AddInitializer(Initializer);
	elementDescription:SetResponder(callback);
	return elementDescription;
end

do
	local function OnAutoHideButtonLeave(button)
		MenuUtil.HideTooltipEx(button, GetAppropriateTooltip());
	end

	local function HideIfAutoHideButton(child)
		if child.isAutoHideButton then
			child:Hide();
		end
	end

	local function IsRowButton(row, button)
		return button and (button == row or button:GetParent() == row);
	end

	-- Gamepad focus moving from the row onto one of its buttons exits the row first; decide after the new focus is set.
	local function GamepadAutoHideButton(parent)
		if parent.autoHidePending then
			return;
		end

		parent.autoHidePending = true;
		RunNextFrame(function()
			parent.autoHidePending = nil;

			-- A submenu opened from a row button suspends the menu on that button, and focus returns there on close.
			local focused = SmartNavigation:GetCurrentButton();
			local suspended = GamepadMode.FrameControlsManager:GetSuspendedButton();
			if not IsRowButton(parent, focused) and not IsRowButton(parent, suspended) then
				CallFunctionWithVarArgAsParam(HideIfAutoHideButton, parent:GetChildren());
			end
		end);
	end

	function MenuTemplates.AttachAutoHideButton(parent, textureName)
		local button = parent:AttachTemplate("WowMenuAutoHideButtonTemplate");
		button:SetFrameStrata(parent:GetFrameStrata()); -- Machinery is broken.
		button:Hide();
		button.isAutoHideButton = true;

		-- SetToDefaults wipes propagateMouseInput on pooled frames even though it was set by the template, so it needs to be set here every time.
		SetPropagateMouseMotionDelegate(button, true);

		if InputUtil.IsGamepadUIEnabled() then
			button:SetScript("OnLeave", function(...)
				OnAutoHideButtonLeave(...);
				GamepadAutoHideButton(parent);
			end);
		else
			button:SetScript("OnLeave", OnAutoHideButtonLeave);
		end

		local texture = button.Texture;
		texture:SetTexture(textureName);

		local onEnter = parent.OnEnter or nop;
		parent.OnEnter = function(...)
			onEnter(parent, ...);
			button:Show();
			button.Texture:Show();
		end

		local onLeave = parent.OnLeave or nop;
		parent.OnLeave = function(...)
			onLeave(parent, ...);
			if InputUtil.IsGamepadUIEnabled() then
				GamepadAutoHideButton(parent);
			else
				button:Hide();
			end
		end
		return button;
	end
end

function MenuTemplates.AttachBasicButton(parent, width, height)
	local button = parent:AttachFrame("Button");
	button:SetFrameStrata(parent:GetFrameStrata()); -- Machinery is broken.

	-- SetToDefaults wipes button state, desired states must be explicitly set now.
	button:Show();

	SetPropagateMouseMotionDelegate(button, true);

	button:SetMouseClickEnabled(true);
	button:SetMouseMotionEnabled(true);
	button:SetSize(width or 16, height or 16);

	return button;
end

function MenuTemplates.AttachUtilityButton(parent, textureAsset, width, height)
	local button = MenuTemplates.AttachAutoHideButton(parent, textureAsset);
	button:SetSize(width or 16, height or 16);
	return button;
end

function MenuTemplates.SetUtilityButtonClickHandler(button, handler)
	button:SetScript("OnClick", function(_b, mouseButton, _isDown)
		if mouseButton == "LeftButton" then
			handler();
		end
	end);
end

function MenuTemplates.SetUtilityButtonTooltipText(button, tooltipText)
	MenuUtil.HookTooltipScripts(button, function(tooltip)
		GameTooltip_SetTitle(tooltip, tooltipText);
	end);
end

function MenuTemplates.SetUtilityButtonLockedEnabledState(button, value)
	button.lockedEnabledState = value;
end

function MenuTemplates.SetUtilityButtonAnchor(button, anchor, relativeTo, offsetX, offsetY)
	local point, _, relativePoint, x, y = anchor:Get();
	offsetX = offsetX or 0;
	offsetY = offsetY or 0;
	button:SetPoint(point, relativeTo, relativePoint, x + offsetX, y + offsetY);
end

function MenuTemplates.AttachAutoHideGearButton(parent)
	return MenuTemplates.AttachUtilityButton(parent, MenuVariants.GearButtonTexture);
end

function MenuTemplates.AttachAutoHideCancelButton(parent)
	return MenuTemplates.AttachUtilityButton(parent, MenuVariants.CancelButtonTexture);
end

function MenuTemplates.AttachNewFeatureFrame(parent)
	local newFeatureFrame = parent:AttachTemplate("NewFeatureLabelTemplate");

	newFeatureFrame.noRecurseHierarchy = true;
	return newFeatureFrame;
end

function MenuTemplates.AttachTexture(parent, textureOrAtlas, point, pointX, pointY)
	local iconTexture = parent:AttachTexture();
	iconTexture:SetPoint(point or "RIGHT", pointX or 0, pointY or 0);

	if C_Texture.GetAtlasInfo(textureOrAtlas) then
		local useAtlasSize = false;
		iconTexture:SetAtlas(textureOrAtlas, useAtlasSize);
	else
		iconTexture:SetTexture(textureOrAtlas);
	end

	return iconTexture;
end

DropdownTextMixin = {};

function DropdownTextMixin:OnLoad()
	if self.text then
		self:SetText(self.text);
	end
end

function DropdownTextMixin:GetText()
	return self.text;
end

function DropdownTextMixin:SetText(text)
	self.text = text;
	self:UpdateText();
end

function DropdownTextMixin:GetUpdateText()
	return self.text;
end

function DropdownTextMixin:UpdateText()
	self.Text:SetText(self:GetUpdateText());

	if self.resizeToText then
		local newWidth = self.Text:GetUnboundedStringWidth();

		if self.resizeToTextPadding then
			newWidth = newWidth + self.resizeToTextPadding;
		end

		if self.resizeToTextMaxWidth then
			newWidth = math.min(self.resizeToTextMaxWidth, newWidth);
		end

		if self.resizeToTextMinWidth then
			newWidth = math.max(self.resizeToTextMinWidth, newWidth);
		end

		self:SetWidth(newWidth);
	end
end

function DropdownTextMixin:UpdateToMenuSelections(menuDescription, currentSelections)
	self:UpdateText();
end

--[[
An initializer wrapping DropdownButtonMixin.SetupMenu is not provided because in the vast majority of cases
the displayed text will reflect at least 1 selected option. SetDefaultText() should be used to provide text
in the cases where no selection is possible.
]]--
DropdownSelectionTextMixin = CreateFromMixins(DropdownTextMixin);

local function DefaultSelectionTranslator(selection)
	return MenuUtil.GetElementText(selection);
end

function DropdownSelectionTextMixin:OnLoad()
	DropdownTextMixin.OnLoad(self);

	self:SetSelectionTranslator(DefaultSelectionTranslator);
end

function DropdownSelectionTextMixin:GetUpdateText()
	return self.text or self.defaultText;
end

function DropdownSelectionTextMixin:GetDefaultText()
	return self.defaultText;
end

function DropdownSelectionTextMixin:SetDefaultText(text)
	self.defaultText = text;
	self:UpdateText();
end

function DropdownSelectionTextMixin:SetSelectionTranslator(translator)
	self.selectionTranslator = translator;
end

function DropdownSelectionTextMixin:SetSelectionText(selectionFunc)
	self.selectionFunc = selectionFunc;
end

function DropdownSelectionTextMixin:OverrideText(text)
	if not text then
		return;
	end

	self.disableSelectionText = true;
	self:SetText(text);
end

function DropdownSelectionTextMixin:UpdateToMenuSelections(menuDescription, currentSelections)
	if self.disableSelectionText then
		return;
	end

	if not currentSelections and menuDescription then
		currentSelections = MenuUtil.GetSelections(menuDescription);
	end

	local text = nil;

	if self.selectionFunc then
		text = self.selectionFunc(currentSelections);
	end

	if text == nil and currentSelections then
		local texts = {};

		for index, selection in ipairs(currentSelections) do
			if not selection:IsSelectionIgnored() then
				local translatedText = self.selectionTranslator(selection);
				table.insert(texts, translatedText);
			end
		end

		if #texts > 0 then
			if self.dontConcatenateText then
				text = texts[1];
			else
				text = table.concat(texts, LIST_DELIMITER);
			end
		end
	end

	self:SetText(text or self.defaultText);
end

function DropdownSelectionTextMixin:NarrationGetName()
	local text = self:GetText();
	if text and text ~= "" then
		return text;
	end

	-- Set narrationLabel as a key-value if you want the dropdown button to report
	-- custom text with no option selected.
	return self.narrationLabel;
end

function DropdownSelectionTextMixin:NarrationGetContext()
	if self:IsEnabled() then
		return NARRATION_OBJECT_DROPDOWN;
	end

	return NARRATION_STATUS_DISABLED_FORMAT:format(NARRATION_OBJECT_DROPDOWN);
end

function DropdownSelectionTextMixin:OnShow()
	ButtonStateBehaviorMixin.OnShow(self);

	-- Will only cause a menu description to be generated if the generator was
	-- assigned prior to the OnShow() being called.
	self:GenerateMenu();
end

function DropdownSelectionTextMixin:OnEnter()
	ButtonStateBehaviorMixin.OnEnter(self);

	if self:ShouldShowTooltip() then
		self:ShowTooltip();
	end
end

function DropdownSelectionTextMixin:ShouldShowTooltip()
	return self.Text:IsTruncated() or self.tooltipFunc;
end

function DropdownSelectionTextMixin:SetTooltip(tooltipFunc)
	self.tooltipFunc = tooltipFunc;
end

function DropdownSelectionTextMixin:ShowTooltip()
	local tooltip = GetAppropriateTooltip();
	if self.tooltipFunc then
		MenuUtil.ShowTooltipEx(self, tooltip, self.tooltipFunc);
	else
		MenuUtil.ShowTooltipEx(self, tooltip, function(tooltip)
			GameTooltip_SetTitle(tooltip, self.Text:GetText());
		end);
	end
end

function DropdownSelectionTextMixin:OnLeave()
	ButtonStateBehaviorMixin.OnLeave(self);

	MenuUtil.HideTooltipEx(self, GetAppropriateTooltip());
end

-- Inherited by dropdown buttons that require the reset button behavior. The reset button
-- needs to be defined/created prior to the OnLoad call.
WowDropdownFilterBehaviorMixin = {};

function WowDropdownFilterBehaviorMixin:OnLoad()
	self.ResetButton:SetScript("OnClick", function(button, buttonName, down)
		if self.defaultCallback then
			 self.defaultCallback();
		end

		self.ResetButton:Hide();

		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
	end);
end

function WowDropdownFilterBehaviorMixin:OnShow()
	self:ValidateResetState();
end

-- Callback to set all filters to default state.
function WowDropdownFilterBehaviorMixin:SetDefaultCallback(callback)
	self.defaultCallback = callback;
end

-- Callback to return if the filters are in their default state.
function WowDropdownFilterBehaviorMixin:SetIsDefaultCallback(callback)
	self.isDefaultCallback = callback;
end

-- Called in response to any menu option change.
function WowDropdownFilterBehaviorMixin:SetUpdateCallback(callback)
	self.notifyUpdateCallback = callback;
end

function WowDropdownFilterBehaviorMixin:NotifyUpdate(description)
	if self.notifyUpdateCallback then
		self.notifyUpdateCallback(description);
	end
end

function WowDropdownFilterBehaviorMixin:Reset()
	self.ResetButton:Hide();
end

function WowDropdownFilterBehaviorMixin:ValidateResetState()
	if self.isDefaultCallback then
		self.ResetButton:SetShown(not self.isDefaultCallback());
	end
end

-- Call in derived
function WowDropdownFilterBehaviorMixin:OnMenuResponse(menu, description)
	self:ValidateResetState();
	self:NotifyUpdate(description);
end

-- Call in derived
function WowDropdownFilterBehaviorMixin:OnMenuAssigned()
	self:ValidateResetState();
end

WowFilterButtonMixin = CreateFromMixins(WowDropdownFilterBehaviorMixin);

function WowFilterButtonMixin:OnMenuResponse(menu, description)
	DropdownButtonMixin.OnMenuResponse(self, menu, description);
	WowDropdownFilterBehaviorMixin.OnMenuResponse(self, menu, description);
end

function WowFilterButtonMixin:OnMenuAssigned()
	DropdownButtonMixin.OnMenuAssigned(self);
	WowDropdownFilterBehaviorMixin.OnMenuAssigned(self);
end

WowStyle1DropdownMixin = CreateFromMixins(ButtonStateBehaviorMixin, DropdownSelectionTextMixin);

function WowStyle1DropdownMixin:OnLoad()
	ValidateIsDropdownButtonIntrinsic(self);
	DropdownSelectionTextMixin.OnLoad(self);
end

function WowStyle1DropdownMixin:OnButtonStateChanged()
	local enabled = self:IsEnabled();
	if enabled then
		self.Text:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB());
	else
		self.Text:SetTextColor(DISABLED_FONT_COLOR:GetRGB());
	end

	self.Arrow:SetAtlas(self:GetArrowAtlas(), TextureKitConstants.UseAtlasSize);
end

--[[
The standard "filter" dropdown style. Its text does not reflect the selected option(s) and
instead is generally initialized to fixed text.
]]--
WowStyle1FilterDropdownMixin = CreateFromMixins(ButtonStateBehaviorMixin, DropdownTextMixin, WowFilterButtonMixin);

function WowStyle1FilterDropdownMixin:OnLoad()
	ValidateIsDropdownButtonIntrinsic(self);
	DropdownTextMixin.OnLoad(self);
	WowFilterButtonMixin.OnLoad(self);

	if self.baseFontObject then
		self.Text:SetFontObject(self.baseFontObject);
	else
		self.baseFontObject = self.Text:GetFontObject();
	end

	local x, y = 2, -1;
	self:SetDisplacedRegions(x, y, self.Text);
end

function WowStyle1FilterDropdownMixin:OnShow()
	ButtonStateBehaviorMixin.OnShow(self);
	WowFilterButtonMixin.OnShow(self);
end

function WowStyle1FilterDropdownMixin:GetBackgroundAtlas()
	if self:IsEnabled() then
		if self:IsDownOver() then
			return WowStyle1FilterDropdownStateDownOver;
		elseif self:IsOver() then
			return WowStyle1FilterDropdownStateOver;
		elseif self:IsDown() then
			return WowStyle1FilterDropdownStateDown;
		elseif self:IsMenuOpen() then
			return WowStyle1FilterDropdownStateOpen;
		else
			return WowStyle1FilterDropdownStateEnabled;
		end
	end
	return WowStyle1FilterDropdownStateDisabled;
end

function WowStyle1FilterDropdownMixin:OnButtonStateChanged()
	self.Background:SetAtlas(self:GetBackgroundAtlas(), TextureKitConstants.UseAtlasSize);
end

function WowStyle1FilterDropdownMixin:OnEnable()
	ButtonStateBehaviorMixin.OnEnable(self);

	self.Text:SetFontObject(self.baseFontObject);
end

function WowStyle1FilterDropdownMixin:OnDisable()
	ButtonStateBehaviorMixin.OnDisable(self);

	self.Text:SetFontObject(self.disableFontObject);
end

--[[
A special style used in Settings and Character Creation/Customization. Note that complex
contents (color swatches, icons, etc.) are not defined here but are instead added as a child
within this template. See "WowStyle2DropdownTemplate" in Blizzard_CharacterCustomize.xml.
]]--
WowStyle2DropdownMixin = CreateFromMixins(ButtonStateBehaviorMixin, DropdownSelectionTextMixin, WowFilterButtonMixin);

function WowStyle2DropdownMixin:OnLoad()
	DropdownSelectionTextMixin.OnLoad(self);
	WowFilterButtonMixin.OnLoad(self);

	local x, y = 2, -1;
	self:SetDisplacedRegions(x, y, self.Text);
end

function WowStyle2DropdownMixin:OnShow()
	DropdownSelectionTextMixin.OnShow(self);
	WowFilterButtonMixin.OnShow(self);
end

function WowStyle2DropdownMixin:GetBackgroundAtlas()
	if self:IsEnabled() then
		if self:IsDownOver() then
			return "common-dropdown-c-button-pressedhover-1";
		elseif self:IsOver() then
			return "common-dropdown-c-button-hover-1";
		elseif self:IsDown() then
			return "common-dropdown-c-button-pressed-1";
		elseif self:IsMenuOpen() then
			return "common-dropdown-c-button-open";
		else
			return "common-dropdown-c-button";
		end
	end

	return "common-dropdown-c-button-disabled";
end

function WowStyle2DropdownMixin:OnButtonStateChanged()
	local enabled = self:IsEnabled();
	if enabled then
		self.Text:SetTextColor(NORMAL_FONT_COLOR:GetRGB());
	else
		self.Text:SetTextColor(DISABLED_FONT_COLOR:GetRGB());
	end

	self.Arrow:SetShown(self:IsOver());
	self.Arrow:SetDesaturated(not enabled);

	self.Background:SetAtlas(self:GetBackgroundAtlas(), TextureKitConstants.UseAtlasSize);
end

function WowStyle2DropdownMixin:OnMenuOpened(menu)
	DropdownButtonMixin.OnMenuOpened(self, menu);

	self:OnButtonStateChanged();
end

function WowStyle2DropdownMixin:OnMenuClosed(menu, closeReason)
	DropdownButtonMixin.OnMenuClosed(self, menu, closeReason);

	self:OnButtonStateChanged();
end

WowStyle1ArrowDropdownMixin = CreateFromMixins(ButtonStateBehaviorMixin);

function WowStyle1ArrowDropdownMixin:OnLoad()
	ValidateIsDropdownButtonIntrinsic(self);
	DropdownButtonMixin.OnLoad(self);
end

MenuStyleMixin = {};

function MenuStyleMixin:Generate()
	local texture = self:AttachTexture();
	texture:SetAllPoints();

	local r, g, b = GREEN_FONT_COLOR:GetRGB();
	texture:SetColorTexture(r, g, b, .5);
end

do
	local inset =
	{
		left = 0,
		top = 0,
		right = 0,
		bottom = 0,
	};

	function MenuStyleMixin:GetInset()
		return inset;
	end
end

do
	local padding =
	{
		width = 0,
		height = 0,
	};

	function MenuStyleMixin:GetChildExtentPadding()
		return padding;
	end
end

-- Test purposes only.
RandomColorStyleMenuMixin = CreateFromMixins(MenuStyleMixin);

function RandomColorStyleMenuMixin:Generate()
	local texture = self:AttachTexture();
	texture:SetAllPoints();

	local c = .5;
	local r, g, b = math.random() * c, math.random() * c, math.random() * c;
	texture:SetColorTexture(r, g, b, 1);
end

BlackColorStyleMenuMixin = CreateFromMixins(MenuStyleMixin);

function BlackColorStyleMenuMixin:Generate()
	local texture = self:AttachTexture();
	texture:SetAllPoints();

	texture:SetColorTexture(0, 0, 0, 1);
end

MenuStyle2Mixin = CreateFromMixins(MenuStyleMixin);

function MenuStyle2Mixin:Generate()
	local background = self:AttachTexture();
	background:SetAtlas("common-dropdown-c-bg");
	background:SetPoint("TOPLEFT", -17, 12);
	background:SetPoint("BOTTOMRIGHT", 17, -22);
end

do
	local inset =
	{
		left = 3,
		top = 6,
		right = 3,
		bottom = 7,
	};

	function MenuStyle2Mixin:GetInset()
		return inset;
	end
end

-- Accompanies the style of WowStyle2Dropdown
WowStyle2IconButtonMixin = CreateFromMixins(ButtonStateBehaviorMixin);

function WowStyle2IconButtonMixin:OnLoad()
	self:OnButtonStateChanged();

	local x, y = 2, -1;
	self:SetDisplacedRegions(x, y, self.Icon);
end

function WowStyle2IconButtonMixin:GetBackgroundAtlas()
	if self:IsEnabled() then
		if self:IsDownOver() then
			return "common-dropdown-c-button-pressedhover-2";
		elseif self:IsOver() then
			return "common-dropdown-c-button-hover-2";
		elseif self:IsDown() then
			return "common-dropdown-c-button-pressed-2";
		else
			return "common-dropdown-c-button";
		end
	end

	return "common-dropdown-c-button-disabled";
end

function WowStyle2IconButtonMixin:OnButtonStateChanged()
	self.Background:SetAtlas(self:GetBackgroundAtlas(), TextureKitConstants.UseAtlasSize);

	local icon = self:IsEnabled() and self.normalAtlas or self.disabledAtlas;
	self.Icon:SetAtlas(icon, TextureKitConstants.UseAtlasSize);
end
