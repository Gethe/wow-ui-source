-- Gives the client the icon markup it shows for gamepad components of binding names (|KB<ACTION>|k).

local bindingNameMarkupOwner = {};

-- Binding names show the connected device's label style in every interface mode, like the label text does.
local function GetConnectedGamepadLabelStyle()
	local mappedState = C_GamePad.GetDeviceMappedState(C_GamePad.GetActiveDeviceID());
	return mappedState and mappedState.labelStyle or "Generic";
end

local function PushBindingNameMarkup()
	local labelStyle = GetConnectedGamepadLabelStyle();
	local markupByBindingName = {};
	for _, bindingKey in ipairs(GetGamePadButtonBindingNames()) do
		local iconName = InputIconTextureSetUtility.GetInputIconNameFromBindingKey(bindingKey)[1];
		local atlas = iconName and InputIconTextureSetUtility.GetNormalInputIconButtonTextureForIconSet(labelStyle, iconName);
		-- Keys without an icon in the set clear their markup and show as text.
		local atlasMarkup = atlas and CreateAtlasMarkup(atlas);
		markupByBindingName[bindingKey] = atlasMarkup or "";
	end
	C_KeyBindings.SetBindingNameMarkup(markupByBindingName);
end

InputUtil.RegisterGamepadDeviceConnectedCallback(PushBindingNameMarkup);
CVarCallbackRegistry:RegisterCallback("GamePadSingleActiveID", PushBindingNameMarkup, bindingNameMarkupOwner);
EventRegistry:RegisterFrameEventAndCallback("GAME_PAD_CONFIGS_CHANGED", PushBindingNameMarkup, bindingNameMarkupOwner);

PushBindingNameMarkup();
