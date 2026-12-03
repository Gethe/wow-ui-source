GamepadSharedUtility = {};
GamepadMode = {};

GamepadSharedUtility.BindingStack = {};

-- For backwards compatibility
local GamepadInputStack = import("Blizzard_GamepadInputStack");
GamepadMode.ActivateBindingGroup = GamepadInputStack.ActivateBindingGroup;
GamepadMode.CreateBindingGroup = GamepadInputStack.CreateBindingGroup;
GamepadMode.DeactivateBindingGroup = GamepadInputStack.DeactivateBindingGroup;
GamepadMode.IsBindingGroupActive = GamepadInputStack.IsBindingGroupActive;
