BossFrameUtil = {};

CVarCallbackRegistry:SetCVarCachable("useLegacyBossFrames");

-- Selects between the legacy BossTargetFrames and the CompactUnitFrame based BossFrameContainer.
function BossFrameUtil.UseLegacyBossFrames()
	return CVarCallbackRegistry:GetCVarValueBool("useLegacyBossFrames");
end
