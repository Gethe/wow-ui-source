-- InputBindingGroup differs from InputBindingSet in that the InputBindingGroup is user-facing, and
-- usable in all environments. InputBindingSet refers to a secure copy of the group as it's
-- actually bound.
--
-- Which is to say: This (the group) is the API that is used outside of this AddOn, in both the
-- secure and global environments.

--- A binding group is a set of named entries that map one or more inputs to actions. An action can
--- be a button click or a lua function. Binding groups are pushed onto the input stack using
--- GamepadInputStack.ActivateBindingGroup(), and popped using GamepadInputStack.DeactivateBindingGroup().
--- @class GamepadInputStack.BindingGroupMixin
--- @field name string
--- @field axes GamepadInputStack.AxisProperties[]
--- @field buttons GamepadInputStack.ButtonProperties[]
--- @field functions GamepadInputStack.FunctionProperties[]
--- @field signals GamepadInputStack.SignalProperties[]
--- @field treatBindsAsCore boolean
local BindingGroupMixin = {};

local tostring = tostring;

local nextBindingGroupIdCounter = CreateCounter();

--- @param optionalDebugName? string
--- @return string
local function MakeDebugName(optionalDebugName)
	local id = tostring(nextBindingGroupIdCounter());
	return optionalDebugName and (optionalDebugName .. "_" .. id) or id;
end

--- @param bindingGroupName string Debug name of the binding group.
function BindingGroupMixin:Init(bindingGroupName)
	self.name = bindingGroupName;
	self.axes = {};
	self.buttons = {};
	self.functions = {};
	self.signals = {};
	self.treatBindsAsCore = false;
end

--- Button bindings attempt to find the named button frame and virtually click them.
--- @param keyNameOrNames string|string[] Names of the keys that should trigger the button click.
--- @param buttonFrameName string Name of the frame that should be clicked.
--- @param optionalMouseButtonName? string Optional mouse button to emulate.
function BindingGroupMixin:AddButtonBinding(keyNameOrNames, buttonFrameName, optionalMouseButtonName)
	if not optionalMouseButtonName then
		optionalMouseButtonName = "LeftButton";
	end

	---@param keyName string
	local function AddBinding(keyName)
		table.insert(self.buttons, {
			key = keyName,
			button = buttonFrameName,
			mouseButton = optionalMouseButtonName,
		});
	end

	self:RemoveKeys(keyNameOrNames);

	if type(keyNameOrNames) == "string" then
		AddBinding(keyNameOrNames);
	else
		for _, keyName in ipairs(keyNameOrNames) do
			AddBinding(keyName);
		end
	end
end

--- Function bindings call the function argument directly. To handle both button up and down
--- events, pass `GAMEPAD_BUTTON_ANY_DOWN_OR_UP` as the register type.
--- @param keyNameOrNames string|string[] Names of the keys that should trigger the function call.
--- @param functionToBind fun(down: boolean) The function that should be called.
--- @param optionalRegisterTypes? GamepadInputStack.RegisterType[] Optional event types to trigger the function for. Defaults to {"AnyDown"}.
--- @param optionalOverboundCallback? fun() Optional callback to call when the binding gets overbound.
function BindingGroupMixin:AddFunctionBinding(keyNameOrNames, functionToBind, optionalRegisterTypes, optionalOverboundCallback)
	if not optionalRegisterTypes then
		optionalRegisterTypes = GAMEPAD_BUTTON_ANY_DOWN;
	end

	---@param keyName string
	local function AddBinding(keyName)
		table.insert(self.functions, {
			key = keyName,
			func = functionToBind,
			registerTypes = optionalRegisterTypes,
			overboundCallback = optionalOverboundCallback,
		});
	end

	self:RemoveKeys(keyNameOrNames);

	if type(keyNameOrNames) == "string" then
		AddBinding(keyNameOrNames);
	else
		for _, keyName in ipairs(keyNameOrNames) do
			AddBinding(keyName);
		end
	end
end

--- Convenience wrapper for :AddFunctionBinding to handle methods. The owner is passed as the first
--- argument to the function. Note that lookup is performed immediately, not upon input press.
--- @generic T
--- @param keyNameOrNames string|string[] Names of the keys that should trigger the function call.
--- @param owner T Owner to pass to the bound method.
--- @param methodToBind fun(owner: T, down: boolean) The method that should be called.
--- @param optionalRegisterTypes? GamepadInputStack.RegisterType[] Optional event types to trigger the method for. Defaults to {"AnyDown"}.
--- @param optionalOverboundCallback? fun() Optional callback to call when the binding gets overbound.
function BindingGroupMixin:AddMethodBinding(keyNameOrNames, owner, methodToBind, optionalRegisterTypes, optionalOverboundCallback)
	self:AddFunctionBinding(keyNameOrNames, GenerateClosure(methodToBind, owner), optionalRegisterTypes, optionalOverboundCallback);
end

--- An axis binding binds GAMEPAD_STICK_LEFT or GAMEPAD_STICK_RIGHT to a function that takes
--- (x , y) as arguments.
--- @param keyName string Which stick to bind. Only GAMEPAD_STICK_LEFT or GAMEPAD_STICK_RIGHT allowed.
--- @param axisFunctionToBind GamepadInputStack.AxisHandler Function to call when an axis value changes.
function BindingGroupMixin:AddAxisBinding(keyName, axisFunctionToBind)
	self:RemoveKeys(keyName);

	table.insert(self.axes, {
		key = keyName,
		handler = axisFunctionToBind,
	});
end

--- Signal bindings send a signal—with an optional argument—to the frame with a given name, which is
--- to be received in that frame's OnSignal script.
--- @param keyNameOrNames string|string[] Names of the keys that should trigger the signal.
--- @param buttonFrameName string Name of the frame to send the signal to.
--- @param optionalSignalArgument string? Optional value to send with the signal.
function BindingGroupMixin:AddSignalBinding(keyNameOrNames, buttonFrameName, optionalSignalArgument)
	local function AddBinding(keyName)
		table.insert(self.signals, {
			key = keyName,
			button = buttonFrameName,
			signal = optionalSignalArgument,
		});
	end

	self:RemoveKeys(keyNameOrNames);

	if type(keyNameOrNames) == "string" then
		AddBinding(keyNameOrNames);
	else
		for _, keyName in ipairs(keyNameOrNames) do
			AddBinding(keyName);
		end
	end
end

--- By default, unhandled inputs will fall through to lower Binding Groups on the input stack. We
--- can create empty binds to block that.
--- @param keyNameOrNames string|string[] Names of keys to block.
function BindingGroupMixin:BlockKeys(keyNameOrNames)
	self:AddButtonBinding(keyNameOrNames, "");
end

--- Block all the directional pad buttons.
function BindingGroupMixin:BlockDpad()
	self:BlockKeys({
		GAMEPAD_DPAD_RIGHT,
		GAMEPAD_DPAD_TOP,
		GAMEPAD_DPAD_LEFT,
		GAMEPAD_DPAD_BOTTOM
	});
end

--- Block all the directional pad buttons and face buttons.
function BindingGroupMixin:BlockDpadAndFaceButtons()
	self:BlockKeys({
		GAMEPAD_DPAD_RIGHT,
		GAMEPAD_DPAD_TOP,
		GAMEPAD_DPAD_LEFT,
		GAMEPAD_DPAD_BOTTOM,
		GAMEPAD_FACE_RIGHT,
		GAMEPAD_FACE_TOP,
		GAMEPAD_FACE_LEFT,
		GAMEPAD_FACE_BOTTOM
	});
end

--- Block all buttons.
function BindingGroupMixin:BlockEverything()
	self:BlockDpadAndFaceButtons();
	self:BlockKeys({
		GAMEPAD_SHOULDER_LEFT,
		GAMEPAD_SHOULDER_RIGHT,
		GAMEPAD_MENU_LEFT,
		GAMEPAD_MENU_RIGHT,
		GAMEPAD_MENU_CENTER,
		GAMEPAD_STICK_LEFT_PRESS,
		GAMEPAD_STICK_RIGHT_PRESS,
	});
end

--- Remove bindings for all the provided keys.
--- @param keyNameOrNames string|string[] Names of keys to remove.
function BindingGroupMixin:RemoveKeys(keyNameOrNames)
	---@param keyName string
	local function RemoveKey(keyName)
		for i=#self.axes, 1, -1 do
			local axis = self.axes[i];
			if axis.key == keyName then
				table.removeunordered(self.axes, i);
			end
		end

		for i=#self.buttons, 1, -1 do
			local button = self.buttons[i];
			if button.key == keyName then
				table.removeunordered(self.buttons, i);
			end
		end

		for i=#self.functions, 1, -1 do
			local button = self.functions[i];
			if button.key == keyName then
				table.removeunordered(self.functions, i);
			end
		end
	end

	if type(keyNameOrNames) == "string" then
		RemoveKey(keyNameOrNames);
	else
		for _, keyName in ipairs(keyNameOrNames) do
			RemoveKey(keyName);
		end
	end
end

function BindingGroupMixin:TreatAsCore()
	self.treatBindsAsCore = true;
end

--- Creates a new binding group.
--- @param optionalDebugName? string Optional name of the binding group. Only used for debugging.
function BindingGroupMixin.Create(optionalDebugName)
	local newBindingGroupName = MakeDebugName(optionalDebugName);
	local newBindingGroup = CreateAndInitFromMixin(BindingGroupMixin, newBindingGroupName);
	return newBindingGroup;
end

return BindingGroupMixin;
