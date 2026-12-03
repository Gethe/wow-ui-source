local BindingGroupMixin = import(".InputBindingGroup");
local InputBindingManager = import(".InputBindingManager");

-- IMPORTANT: Don't assume that these functions are all called untainted, or even from a function in
-- the secure environment. We don't support loading the same file in both environments, so this
-- module instead gets deep copied into the global environment equivalent.. The exposed functions
-- may thus be called from a function in either environment.

--- @class GamepadInputStack
local GamepadInputStack = {};

--- Creates a new binding group, for adding gamepad input bindings to.
--- @param optionalDebugName? string Group name. Only used for debugging.
--- @return GamepadInputStack.BindingGroupMixin
function GamepadInputStack.CreateBindingGroup(optionalDebugName)
	return BindingGroupMixin.Create(optionalDebugName);
end

--- Activate a binding group created by `CreateBindingGroup`. May not be called while combat
--- restrictions are in place.
--- @param bindingGroup GamepadInputStack.BindingGroupMixin
--- @param stayOnTop? boolean
function GamepadInputStack.ActivateBindingGroup(bindingGroup, stayOnTop)
	InputBindingManager:ActivateBindingGroup(bindingGroup, stayOnTop);
end

--- Deactivates a binding group previously activated by `ActivateBindingGroup`. May not be called
--- while combat restrictions are in place.
--- @param bindingGroup GamepadInputStack.BindingGroupMixin
function GamepadInputStack.DeactivateBindingGroup(bindingGroup)
	InputBindingManager:DeactivateBindingGroup(bindingGroup);
end

--- Returns whether a binding group is currently active or not.
--- @param bindingGroup GamepadInputStack.BindingGroupMixin
--- @return boolean
function GamepadInputStack.IsBindingGroupActive(bindingGroup)
	return InputBindingManager:IsBindingGroupActive(bindingGroup);
end

--- Returns whether all binding groups that are currently active are part of the core set.
--- @return boolean
function GamepadInputStack.IsOnlyCoreBindingSetActive()
	return InputBindingManager:IsOnlyCoreBindingSetActive();
end

--- Register a callback to get called whenever the status of `IsOnlyCoreBindingSetActive` changes.
--- @generic T
--- @param callback fun(owner: T, isActive: boolean)
--- @param owner? T
--- @return T|number
function GamepadInputStack.RegisterCoreBindingsActiveCallback(callback, owner)
	--- @diagnostic disable-next-line:undefined-field
	return InputBindingManager:RegisterCallback(InputBindingManager.Event.CoreBindingsActiveChanged, callback, owner);
end

--- Unregisters callbacks registered through `RegisterCoreBindingsActiveCallback`.
--- @param owner any
function GamepadInputStack.UnregisterCoreBindingsActiveCallback(owner)
	--- @diagnostic disable-next-line:undefined-field
	InputBindingManager:UnregisterCallback(InputBindingManager.Event.CoreBindingsActiveChanged, owner);
end

--- Dump the state of the input stack.
--- @return string
function GamepadInputStack.DumpStack()
	return InputBindingManager:DumpStack();
end

-- Make a deep copy for the global environment.
select(2, ...).GamepadInputStack = securecopy(GamepadInputStack);

return GamepadInputStack;
