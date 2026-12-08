-- Creates a prompted gamepad binding footer shown while a row is selected in SmartNavigation. Each binding is {key, actionName}.
-- Actions operate on the selected row's parts. When requireChecked is set, the slider and dropdown actions of a row that
-- also has a Checkbox only run while that checkbox is checked.
SettingsBindingGroupUtil = {};

local function CreateSliderButtonAction(buttonKey)
	return function(control)
		control.SliderWithSteppers[buttonKey]:Click();
	end
end

local ACTIONS =
{
	DecreaseSlider = { guarded = true, func = function(control) control.SliderWithSteppers:OnStepperClicked(false); end },
	IncreaseSlider = { guarded = true, func = function(control) control.SliderWithSteppers:OnStepperClicked(true); end },
	ClickSliderBack = { guarded = true, func = CreateSliderButtonAction("Back") },
	ClickSliderForward = { guarded = true, func = CreateSliderButtonAction("Forward") },
	IncrementDropdown = { guarded = true, func = function(control) control.Control.IncrementButton:Click(); end },
	DecrementDropdown = { guarded = true, func = function(control) control.Control.DecrementButton:Click(); end },
	OpenDropdown = {
		guarded = true,
		func = function(control)
			control.Control.Dropdown:MouseDown();
			control.Control.Dropdown:MouseUp();
		end,
	},
	ToggleCheckbox = { func = function(control) control.Checkbox:Click(); end },
	OpenSwatch = { func = function(control) control.ColorSwatch:Click(); end },
};

function SettingsBindingGroupUtil.Create(name, bindings, requireChecked)
	local group = GamepadSharedUtility.CreatePromptedBindingFooter(UIParent and UIParent or GlueParent, name);

	for _, binding in ipairs(bindings) do
		local key, actionName = binding[1], binding[2];
		local action = ACTIONS[actionName];
		if action then
			local requiresChecked = requireChecked and action.guarded;
			group:AddFunctionBinding(key, function()
				local control = SmartNavigation:GetCurrentButton();
				-- Nil check for caution in case the binding was still active but the button was not focused.
				if (control == nil) or (requiresChecked and not control.Checkbox:GetChecked()) then
					return;
				end

				action.func(control);
			end);
		else
			assertsafe(false, "Unknown settings binding action %s.", tostring(actionName));
		end
	end

	group:Finalize();
	return group;
end

-- For rows that set bindingGroup to a footer from SettingsBindingGroupUtil.Create.
SettingsBindingGroupMixin = {};

function SettingsBindingGroupMixin:OnSmartNavSelect()
	self.bindingGroup:ShowAndActivateBindings();
end

function SettingsBindingGroupMixin:OnSmartNavDeselect()
	self.bindingGroup:HideAndDeactivateBindings();
end
