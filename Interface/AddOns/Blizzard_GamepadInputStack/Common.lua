local Common = {};

Common.VALID_GAMEPAD_KEYS = {
	[GAMEPAD_FACE_RIGHT] = true,
	[GAMEPAD_FACE_BOTTOM] = true,
	[GAMEPAD_FACE_LEFT] = true,
	[GAMEPAD_FACE_TOP] = true,
	[GAMEPAD_DPAD_RIGHT] = true,
	[GAMEPAD_DPAD_BOTTOM] = true,
	[GAMEPAD_DPAD_LEFT] = true,
	[GAMEPAD_DPAD_TOP] = true,
	[GAMEPAD_SHOULDER_LEFT] = true,
	[GAMEPAD_SHOULDER_RIGHT] = true,
	[GAMEPAD_TRIGGER_LEFT] = true,
	[GAMEPAD_TRIGGER_RIGHT] = true,
	[GAMEPAD_STICK_LEFT_PRESS] = true,
	[GAMEPAD_STICK_RIGHT_PRESS] = true,
	[GAMEPAD_MENU_LEFT] = true,
	[GAMEPAD_MENU_RIGHT] = true,
	[GAMEPAD_MENU_CENTER] = true,
};

Common.VALID_GAMEPAD_STICKS = {
	[GAMEPAD_STICK_LEFT] = true,
	[GAMEPAD_STICK_RIGHT] = true,
};

--- @param key any
--- @return boolean
function Common.IsValidGamepadKey(key)
	return key ~= nil and Common.VALID_GAMEPAD_KEYS[key] ~= nil;
end

--- @param stick any
--- @return boolean
function Common.IsValidGamepadStick(stick)
	return stick ~= nil and Common.VALID_GAMEPAD_STICKS[stick] ~= nil;
end

--- @param registerTypes any
--- @return boolean
function Common.IsValidRegisterTypesTable(registerTypes)
	if type(registerTypes) ~= "table" then
		return false;
	end
	for _, registerType in ipairs(registerTypes) do
		if registerType ~= "AnyDown" and registerType ~= "AnyUp" then
			return false;
		end
	end
	return true;
end

--- @return table
function Common.GetUIParent()
	-- Note that this doesn't use `GetAppropriateTopLevelParent` since we don't want our override
	-- bindings to get spread out across multiple frames, and the top-level frame may change at
	-- runtime. E.g. for barbershop.
	return UIParent or GlueParent;
end

return Common;
