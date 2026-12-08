-- These are functions are deprecated, and will be removed in a future patch.
-- Please upgrade to the updated APIs as soon as possible.

if not GetCVarBool("loadDeprecationFallbacks") then
	return;
end

BNIsSelf = C_BattleNet.IsSelf;
