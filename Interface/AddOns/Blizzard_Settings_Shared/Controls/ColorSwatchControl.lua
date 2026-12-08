SettingsColorSwatchControlMixin = CreateFromMixins(SettingsControlMixin, SettingsColorSwatchPartMixin, SettingsEvaluateOnValueChangedMixin);

function SettingsColorSwatchControlMixin:OnLoad()
	SettingsControlMixin.OnLoad(self);

	self:CreateColorSwatch();
	self.ColorSwatch:SetPoint("LEFT", self, "CENTER", -73, 0);
	self:EnableSwatchTooltipClick();
end

function SettingsColorSwatchControlMixin:Init(initializer)
	SettingsControlMixin.Init(self, initializer);

	local setting = self:GetSetting();
	local swatchInitTooltip = GenerateClosure(initializer.InitTooltip, initializer);

	local function GetSwatchColor()
		local colorString = setting:GetValue();
		return CreateColorFromHexString(colorString);
	end

	self.ColorSwatch:Init(setting:GetValue(), swatchInitTooltip, GetSwatchColor);
	self.cbrHandles:RegisterCallback(self.ColorSwatch, SettingsColorSwatchMixin.Event.OnValueChanged, self.OnSwatchValueChanged, self);

	self:EvaluateState();
	self:SetSmartNavPart(self.ColorSwatch);
end

function SettingsColorSwatchControlMixin:OnSwatchValueChanged(value)
	self:GetSetting():SetValue(value);
end

function SettingsColorSwatchControlMixin:Release()
	self:ReleaseColorSwatch();
	SettingsControlMixin.Release(self);
end

function SettingsColorSwatchControlMixin:SetValue(value)
	self.ColorSwatch:SetValue(value);
end

function SettingsColorSwatchControlMixin:ApplyEnabledState(_enabled)
	-- TODO: Is there a visual state on color swatches for enabled/disabled?
	-- Not yet...
	-- self.ColorSwatch:SetEnabled(enabled);
end
