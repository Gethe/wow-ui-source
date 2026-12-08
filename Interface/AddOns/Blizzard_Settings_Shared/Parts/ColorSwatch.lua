SettingsColorSwatchMixin = CreateFromMixins(CallbackRegistryMixin, DefaultTooltipMixin, ColorSwatchMixin);
SettingsColorSwatchMixin:GenerateCallbackEvents(
	{
		"OnValueChanged",
	}
);

function SettingsColorSwatchMixin:OnLoad()
	CallbackRegistryMixin.OnLoad(self);
	DefaultTooltipMixin.OnLoad(self);
	self.tooltipXOffset = 0;
end

function SettingsColorSwatchMixin:Init(value, initTooltip, initialSwatchColorFn)
	self:SetValue(value);
	self:SetTooltipFunc(initTooltip);

	local cachedColor = CreateColor(0, 0, 0, 0); -- Making this here to avoid churn
	local function GetColorString(r, g, b)
		cachedColor:SetRGB(r, g, b);
		return cachedColor:GenerateHexColor();
	end

	local function OnSwatchClick(swatch, button, isDown)
		local info = {};
		info.swatch = swatch;

		local color = initialSwatchColorFn();
		info.r, info.g, info.b = color:GetRGB();

		info.swatchFunc = function()
			self:TriggerEvent(SettingsColorSwatchMixin.Event.OnValueChanged, GetColorString(ColorPickerFrame:GetColorRGB()));
		end;

		info.cancelFunc = function()
			self:TriggerEvent(SettingsColorSwatchMixin.Event.OnValueChanged, GetColorString(ColorPickerFrame:GetPreviousValues()));
		end;

		ColorPickerFrame:SetupColorPickerAndShow(info);
	end

	self:SetScript("OnClick", OnSwatchClick);
	self:SetValue(value);
end

function SettingsColorSwatchMixin:Release()
	self:SetScript("OnClick", nil);
end

function SettingsColorSwatchMixin:SetValue(value)
	self:SetColorValue(CreateColorFromHexString(value));
end

function SettingsColorSwatchMixin:SetColorValue(color)
	self:SetColor(color);
end

function SettingsColorSwatchMixin:OnEnter()
	DefaultTooltipMixin.OnEnter(self);
	ColorSwatchMixin.OnEnter(self);
end

function SettingsColorSwatchMixin:OnLeave()
	DefaultTooltipMixin.OnLeave(self);
	ColorSwatchMixin.OnLeave(self);
end
