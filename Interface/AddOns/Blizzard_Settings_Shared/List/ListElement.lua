local securecallmethod = securecallmethod;
local indentSize = 15;

SettingsListElementInitializer = CreateFromMixins(ScrollBoxFactoryInitializerMixin, SettingsElementHierarchyMixin, SettingsSearchableElementMixin);

function SettingsListElementInitializer:Init(frameTemplate, data)
	ScrollBoxFactoryInitializerMixin.Init(self, frameTemplate);

	self.data = data or {};
end

function SettingsListElementInitializer:Indent()
	self.data.indent = indentSize;
end

function SettingsListElementInitializer:SetKioskProtected()
	self.data.kioskProtected = true;
end

function SettingsListElementInitializer:IsKioskProtected()
	return self.data.kioskProtected;
end

function SettingsListElementInitializer:IsParentInitializerInLayout()
	local parentInitializer = self:GetParentInitializer();
	if not parentInitializer then
		return false;
	end

	local currentLayout = SettingsPanel:GetCurrentLayout();
	if not currentLayout then
		return false;
	end

	for _, initializer in currentLayout:EnumerateInitializers() do
		if initializer == parentInitializer then
			return true;
		end
	end

	return false;
end

function SettingsListElementInitializer:GetIndent()
	if self.data.indent or self:IsParentInitializerInLayout() then
		return indentSize;
	end

	return 0;
end

function SettingsListElementInitializer:GetData()
	return self.data;
end

function SettingsListElementInitializer:GetName()
	if self.data.setting then
		return self.data.setting:GetName();
	else
		return self.data.name;
	end
end

function SettingsListElementInitializer:GetTooltip()
	return self.data.tooltip;
end

function SettingsListElementInitializer:InitTooltip()
	Settings.InitTooltip(self:GetName(), self:GetTooltip());
end

function SettingsListElementInitializer:GetOptions()
	return self.data.options;
end

function SettingsListElementInitializer:SetSetting(setting)
	self.data.setting = setting;
end

function SettingsListElementInitializer:GetSetting()
	return self.data.setting;
end

function SettingsListElementInitializer:IsNewTagShown()
	local returnVal = SettingsNewTagMixin.IsNewTagShown(self);
	if returnVal == nil then
		local setting = self:GetSetting();
		returnVal = setting and IsNewSettingInCurrentVersion(setting:GetVariable());
	end
	return returnVal;
end

function SettingsListElementInitializer:MarkSettingAsSeen()
	if not SettingsNewTagMixin.MarkSettingAsSeen(self) then
		local setting = self:GetSetting();
		MarkNewSettingAsSeen(setting:GetVariable());
	end
end

-- Called with the checkbox's new value before it is applied to the setting. Return true to veto the change, which reverts the checkbox.
-- Only checkbox toggles are intercepted, including the checkbox of composite rows. Sliders and dropdowns write straight to their setting.
function SettingsListElementInitializer:SetSettingIntercept(interceptFunction)
	self.settingIntercept = interceptFunction;
end

function SettingsListElementInitializer:GetSettingIntercept()
	return self.settingIntercept;
end

function SettingsListElementInitializer:SetParentInitializer(parentInitializer, modifyPredicate)
	SettingsElementHierarchyMixin.SetParentInitializer(self, parentInitializer, modifyPredicate);
end

SettingsListElementMixin = CreateFromMixins(NarrationSkipTooltipsMixin, SettingsRowMixin, SettingsSmartNavMixin);

function SettingsListElementMixin:OnLoad()
	SettingsRowMixin.OnLoad(self);
end

function SettingsListElementMixin:DisplayEnabled(enabled)
	local color = enabled and NORMAL_FONT_COLOR or GRAY_FONT_COLOR;
	self.Text:SetTextColor(color:GetRGB());
	self:DesaturateHierarchy(enabled and 0 or 1);

	if enabled then
		SmartNavigation_ClearIgnoreStatus(self);
	else
		SmartNavigation_MarkFrameIgnored(self);
	end
end

function SettingsListElementMixin:GetIndent()
	local initializer = self:GetElementData();
	return initializer:GetIndent();
end

function SettingsListElementMixin:SetTooltipFunc(tooltipFunc)
	DefaultTooltipMixin.SetTooltipFunc(self.Tooltip, tooltipFunc);
end

function SettingsListElementMixin:Init(initializer)
	SettingsRowMixin.Init(self, initializer);
	self.data = initializer.data;

	local parentInitializer = initializer:GetParentInitializer();
	if parentInitializer then
		local setting = parentInitializer:GetSetting();
		if setting then
			self.cbrHandles:SetOnValueChangedCallback(setting:GetVariable(), self.OnParentSettingValueChanged, self);
		end
	end

	local evaluateStateFrameEvents = initializer:GetEvaluateStateFrameEvents();
	if evaluateStateFrameEvents then
		for index, event in ipairs(evaluateStateFrameEvents) do
			self.cbrHandles:AddHandle(EventRegistry:RegisterFrameEventAndCallbackWithHandle(event, self.EvaluateState, self));
		end
	end

	local evaluateStateCVars = initializer:GetEvaluateStateCVars();
	if evaluateStateCVars then
		for index, cvar in ipairs(evaluateStateCVars) do
			self.cbrHandles:SetOnValueChangedCallback(cvar, self.EvaluateState, self);
		end
	end

	local font = initializer:IsParentInitializerInLayout() and "GameFontNormalSmall" or "GameFontNormal";
	self.Text:SetFontObject(font);
	self.Text:SetText(initializer:GetName());
	self.Text:SetPoint("LEFT", (self:GetIndent() + 37), 0);
	self.Text:SetPoint("RIGHT", self, "CENTER", -85, 0);

	self.Text:SetShown(not initializer.hideText);

	self:SetTooltipFunc(GenerateClosure(initializer.InitTooltip, initializer));

	self:ApplyNewTag(initializer);

	-- Despite marking Tooltip as ignored, we still set a button frame for it as there are some
	-- cases (e.g clicks) that we still want SmartNav to consider.
	SmartNavigation_SetButtonFrame(self.Tooltip, self);
	SmartNavigation_MarkFrameIgnored(self.Tooltip);
end

function SettingsListElementMixin:Release()
	SmartNavigation_ResetData(self, true);
	SettingsRowMixin.Release(self);
	self.data = nil;
end

function SettingsListElementMixin:OnSettingValueChanged(setting, value)
end

function SettingsListElementMixin:OnParentSettingValueChanged(setting, value)
	self:EvaluateState();
end

function SettingsListElementMixin:GetSettings()
	return nil;
end

-- Whether the row's settings may be edited at all (kiosk restrictions). Rows that stay readable while their input is disabled use this for display.
function SettingsListElementMixin:IsAllowed()
	if Kiosk.IsEnabled() then
		local initializer = self:GetElementData();
		if initializer:IsKioskProtected() then
			return false;
		end

		local settings = self:GetSettings();
		if settings then
			for index, setting in pairs(settings) do
				if setting:HasCommitFlag(Settings.CommitFlag.KioskProtected) then
					return false;
				end
			end
		end
	end
	return true;
end

function SettingsListElementMixin:IsEnabled()
	if not self:IsAllowed() then
		return false;
	end

	local initializer = self:GetElementData();
	return initializer:EvaluateModifyPredicates();
end

-- Returns whether the change was intercepted, in which case the caller must revert the part that changed.
function SettingsListElementMixin:ShouldInterceptSetting(value)
	local initializer = self:GetElementData();
	local intercept = initializer:GetSettingIntercept();
	if not intercept then
		return false;
	end

	return not not intercept(value);
end

-- Rows re-evaluate whenever something they depend on changes: shown predicates, then whether the row is enabled.
-- Derived rows hook ApplyEnabledState to enable or disable their parts instead of overriding EvaluateState.
function SettingsListElementMixin:EvaluateState()
	self:EvaluateShown();
	return self:EvaluateEnabled();
end

function SettingsListElementMixin:EvaluateShown()
	local initializer = self:GetElementData();
	self:SetShown(securecallmethod(initializer, "ShouldShow"));
end

function SettingsListElementMixin:EvaluateEnabled()
	local enabled = self:IsEnabled();
	self:ApplyEnabledState(enabled);
	self:DisplayEnabled(enabled);
	return enabled;
end

function SettingsListElementMixin:ApplyEnabledState(enabled)
end

function SettingsListElementMixin:NarrationGetName()
	local initializer = self:GetElementData();
	if initializer and initializer.GetName then
		return initializer:GetName();
	end

	return nil;
end

function SettingsListElementMixin:NarrationGetDescription()
	local initializer = self:GetElementData();
	if initializer and initializer.GetTooltip then
		return initializer:GetTooltip();
	end

	return nil;
end

function SettingsListElementMixin:GetNarrationIndexString()
	local settingsList = SettingsPanel:GetSettingsList();
	local dataProvider = settingsList.ScrollBox:GetDataProvider();
	if not dataProvider then
		return nil;
	end

	local currentElementData = self:GetElementData();
	local settingsIndex = 0;
	local settingsTotal = 0;
	for _, elementData in dataProvider:Enumerate() do
		if elementData.isSettingElement then
			settingsTotal = settingsTotal + 1;
			if elementData == currentElementData then
				settingsIndex = settingsTotal;
			end
		end
	end

	if settingsIndex == 0 then
		return nil;
	end

	return NarrationUtil.MakeNarrationStringFromIndexInfo(NarrationUtil.MakeIndexInfo(settingsIndex, settingsTotal));
end
