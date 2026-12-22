local _addonName, addonTbl = ...;

SwapToGlobalEnvironment();

local WorldFrame = WorldFrame;

function addonTbl.GetWorldFrame()
	return WorldFrame;
end
