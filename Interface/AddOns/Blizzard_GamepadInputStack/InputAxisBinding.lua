local Common = import(".Common");

local GAMEPAD_STICK_LEFT = GAMEPAD_STICK_LEFT;
local GAMEPAD_STICK_RIGHT = GAMEPAD_STICK_RIGHT;
local assert = assert;
local issecure = issecure; --- @type fun(): boolean
local securecallfunction = securecallfunction;
local type = type;

--- @type { Camera: GamepadInputStack.StickHandler, Movement: GamepadInputStack.StickHandler }
local sticks = {};

do
	--- @param stick string
	--- @return boolean
	local function IsStickCentered(stick)
		local state = C_GamePad.GetDeviceMappedState();
		if not state then
			return true;
		end
		for i = 1, state.stickCount do
			local configName = C_GamePad.StickIndexToConfigName(i - 1); -- This function is 0 based...
			if configName == stick then
				return state.sticks[i].len == 0;
			end
		end
		return true; -- Assume it is
	end

	sticks.Camera = { isCentered = IsStickCentered("Camera") };
	sticks.Movement = { isCentered = IsStickCentered("Movement") };
end

--- @param stick string
--- @param x number
--- @param y number
--- @return boolean
local function HandleStickInput(_, stick, x, y)
	---@param side GamepadInputStack.StickHandler
	---@return boolean
	local function HandleStick(side)
		side.isCentered = x == 0 and y == 0;

		if side.waitForCentering then
			if not side.isCentered then
				return false;
			end
			side.waitForCentering = nil;
		end

		if side.func then
			return not not securecallfunction(side.func, x, y);
		end

		return true;
	end

	local unhandled = true;
	local side = sticks[stick];
	if side then
		unhandled = HandleStick(side);
	end
	return unhandled;
end

--- @param key string
--- @param boundFunction? GamepadInputStack.AxisHandler
local function ReplaceAxisFunction(key, boundFunction)
	assert(boundFunction == nil or type(boundFunction) == "function");

	-- Restrictions should have been accounted for before we got here, and we should never be
	-- tainted at this point.
	assert(issecure());

	if key == GAMEPAD_STICK_LEFT then
		sticks.Movement.func = boundFunction;
		sticks.Movement.waitForCentering = not sticks.Movement.isCentered;
	elseif key == GAMEPAD_STICK_RIGHT then
		sticks.Camera.func = boundFunction;
		sticks.Camera.waitForCentering = not sticks.Camera.isCentered;
	else
		error("Invalid stick: " .. tostring(key));
	end
end

local inputAxisListener = CreateFrame("FRAME", "GamepadInputAxisListener");
inputAxisListener:EnableGamePadStick(true);
inputAxisListener:SetScript("OnGamePadStick", HandleStickInput);
inputAxisListener:SetForbidden();

--- @class GamepadInputStack.InputAxisBinding
--- @field key string
--- @field boundFunction GamepadInputStack.AxisHandler
--- @field type "InputAxisBinding"
--- @field isActive boolean
local InputAxisBinding = {};

--- @param key string
--- @param boundFunction GamepadInputStack.AxisHandler
function InputAxisBinding:Init(key, boundFunction)
	assert(Common.IsValidGamepadStick(key),"InputAxisBinding requires GAMEPAD_STICK_LEFT or GAMEPAD_STICK_RIGHT, got " .. tostring(key));
	assert(type(boundFunction) == "function");

	self.key = key;
	self.boundFunction = boundFunction;
	self.type = "InputAxisBinding";
	self.isActive = false;
end

function InputAxisBinding:Bind()
	ReplaceAxisFunction(self.key, self.boundFunction);
	self.isActive = true;
end

function InputAxisBinding:Unbind()
	ReplaceAxisFunction(self.key, nil);
	self.isActive = false;
end

function InputAxisBinding:OnReplaced()
	self.isActive = false;
end

function InputAxisBinding:OnOverbound()
	self.isActive = false;
end

--- @return string
function InputAxisBinding:ToString()
	local activeStr = self.isActive and "" or " (inactive)";
	return ("Axis: %s = (%s)%s"):format(self.key, tostring(self.boundFunction), activeStr);
end

return InputAxisBinding;
