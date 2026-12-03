local _, addonTable = ...;
local GamepadInputStack = addonTable.GamepadInputStack; --- @type GamepadInputStack

-- Globals for ease of debugging in the console

--- Print the state of the gamepad input stack using `print`.
function DumpGamepadInputStackToPrint()
	print(GamepadInputStack.DumpStack());
end

--- Copy the state of the gamepad input stack into the clipboard as text.
function DumpGamepadInputStackToClipboard()
	CopyToClipboard(GamepadInputStack.DumpStack());
end

return GamepadInputStack;
