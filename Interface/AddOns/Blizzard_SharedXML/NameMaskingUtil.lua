NameMaskingUtil = {};

-- Replaces the name with a number of 4 to 9 digits. The same name always yields the same number and the name can't be recovered from it.
-- The name may be a kstring (such as a protected Battle.net name); the raw string is hashed.
function NameMaskingUtil.MaskName(name)
	if name == "" then
		return "";
	end

	return tostring(C_NameUtil.GetMaskedNameNumber(name));
end

function NameMaskingUtil.IsMaskingEnabled(cvar)
	-- The player's own BattleTag masking is independent of streamerMode and streamerNameMasking.
	if cvar == "playerBattleTagNameMasking" then
		return CVarCallbackRegistry:GetCVarValueBool(cvar);
	end

	if not (CVarCallbackRegistry:GetCVarValueBool("streamerMode") and CVarCallbackRegistry:GetCVarValueBool("streamerNameMasking") and CVarCallbackRegistry:GetCVarValueBool(cvar)) then
		return false;
	end

	return true;
end

function NameMaskingUtil.GetNameMaskingCVar(friendLevel, isSelf)
	-- The player's own BattleTag is controlled separately from other players' names.
	if isSelf then
		return "playerBattleTagNameMasking";
	end

	if friendLevel == Enum.BattleNetFriendLevel.RealID then
		return "realIDNameMasking";
	elseif friendLevel == Enum.BattleNetFriendLevel.Title then
		return nil;
	end

	-- A missing friend level (non-friends, or no account info) is treated as BattleTag, since the displayed name falls back to it.
	return "battleTagNameMasking";
end
