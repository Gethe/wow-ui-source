
local BOSS_FRAME_OPTION_TABLE = Mixin({}, DefaultCompactUnitFrameOptions, {
	useClassColors = false,
});

local BOSS_FRAME_CONFIG = CompactUnitFrameUtil.GenerateNewConfig({
	frameWidth = 210,
	frameHeight = 40,
	optionTable = BOSS_FRAME_OPTION_TABLE,
});

local EDIT_MODE_PREVIEW_BOSS_COUNT = 3;

local function UpdateUnitFrameCastBar(memberUnitFrame, unitToken)
	local castBar = memberUnitFrame.castBar;
	if not castBar then
		return;
	end

	local showCastbar = unitToken ~= nil;
	castBar:SetAndUpdateShowCastbar(showCastbar);

	if unitToken then
		local showTradeSkills, showShield = false, true;
		castBar:SetUnit(unitToken, showTradeSkills, showShield);
	else
		castBar:SetUnit(nil, nil, nil);
	end
end

BossFrameContainerMixin = {};

function BossFrameContainerMixin:OnLoad()
	CompactUnitFrameContainerMixin.OnLoad(self);
	EditModeSystemMixin.OnSystemLoad(self);

	self:SetLayoutOrientation(self.isHorizontal);

	self:RegisterEvent("INSTANCE_ENCOUNTER_ENGAGE_UNIT");
	self:RegisterEvent("PLAYER_ENTERING_WORLD");
end

function BossFrameContainerMixin:IsBossFrameSystemEnabled()
	return not BossFrameUtil.UseLegacyBossFrames();
end

function BossFrameContainerMixin:RefreshSystem()
	-- Overrides EditModeBossFrameSystemMixin.

	-- Refreshing rebuilds the edit mode preview frames and updates visibility.
	self:RefreshMembers();
end

-- The CVar gate and the edit mode visibility setting each disable the system outright.
function BossFrameContainerMixin:IsSystemActive()
	return self:IsBossFrameSystemEnabled() and self:IsVisibilitySettingShown();
end

function BossFrameContainerMixin:ShouldShow()
	-- Overrides CompactUnitFrameContainerMixin.

	if not self:IsSystemActive() then
		return false;
	end

	return self.isInEditMode or CompactUnitFrameContainerMixin.ShouldShow(self);
end

function BossFrameContainerMixin:ShouldMemberShow(index)
	-- Overrides CompactUnitFrameContainerMixin.

	if not self:IsSystemActive() then
		return false;
	end

	local unitToken = self:GetUnitToken(index);
	return unitToken and (UnitExists(unitToken) or UnitIsVisible(unitToken));
end

function BossFrameContainerMixin:OnUnitFrameCreated(memberUnitFrame)
	-- Overrides CompactUnitFrameContainerMixin.

	if not memberUnitFrame.castBar then
		local castBar = CreateFrame("StatusBar", nil, memberUnitFrame, "BossUnitFrameCastingBarTemplate");
		memberUnitFrame.castBar = castBar;

		-- TODO:: Configurable castBar positioning.
		castBar:SetPoint("TOP", memberUnitFrame, "BOTTOM", 0, -4);
	end
end

function BossFrameContainerMixin:OnUnitFrameSetUnit(memberUnitFrame, unitToken)
	-- Overrides CompactUnitFrameContainerMixin.

	UpdateUnitFrameCastBar(memberUnitFrame, unitToken);
end

function BossFrameContainerMixin:OnUnitFrameReleased(memberUnitFrame)
	-- Overrides CompactUnitFrameContainerMixin.

	local noUnitToken = nil;
	UpdateUnitFrameCastBar(memberUnitFrame, noUnitToken);
end

function BossFrameContainerMixin:GetMaxMembers()
	-- Overrides CompactUnitFrameContainerMixin.

	-- Edit mode replaces the encounter entirely, so only the preview slots are laid out.
	if self.isInEditMode then
		return self:GetEditModePreviewCount();
	end

	return GetNumBossTokens();
end

function BossFrameContainerMixin:GetEditModePreviewCount()
	return EDIT_MODE_PREVIEW_BOSS_COUNT;
end

function BossFrameContainerMixin:GetUnitToken(index)
	-- Overrides CompactUnitFrameContainerMixin.

	-- Edit mode has no real boss units, so preview frames borrow the player's data.
	if self.isInEditMode then
		return "player";
	end

	return "boss" .. index;
end

function BossFrameContainerMixin:GetUnitFrameForUnit(unitToken)
	-- Overrides CompactUnitFrameContainerMixin.

	-- Every preview frame shares the player's unit token, so there is no unambiguous frame to return.
	if self.isInEditMode then
		return nil;
	end

	return CompactUnitFrameContainerMixin.GetUnitFrameForUnit(self, unitToken);
end

function BossFrameContainerMixin:SetLayoutOrientation(isHorizontal)
	self.isHorizontal = isHorizontal;
	self.childXPadding = isHorizontal and self.horizontalSpacing or 0;
	self.childYPadding = isHorizontal and 0 or self.verticalSpacing;

	self:MarkDirty();
end

function BossFrameContainerMixin:ApplyOrientation()
	-- Overrides EditModeBossFrameSystemMixin.

	self:SetLayoutOrientation(self:IsOrientationHorizontal());
	self:ApplyGrowDirection();
end

function BossFrameContainerMixin:ApplyGrowDirection()
	-- Overrides EditModeBossFrameSystemMixin.

	local growDirection = self:GetGrowDirection();
	local isHorizontal = self:IsOrientationHorizontal();
	local growsUp = (growDirection == Enum.BossFrameGrowDirection.Up);

	self.layoutFramesGoingRight = not isHorizontal or (growDirection ~= Enum.BossFrameGrowDirection.Left);
	self.layoutFramesGoingUp = growsUp;
	self.alwaysUseTopLeftAnchor = isHorizontal and growDirection == Enum.BossFrameGrowDirection.Left;
	self.alwaysUseTopRightAnchor = isHorizontal and growDirection == Enum.BossFrameGrowDirection.Right;
	self.alwaysUseTopCenterAnchor = not self.alwaysUseTopLeftAnchor and not self.alwaysUseTopRightAnchor;

	self:MarkDirty();
end

function BossFrameContainerMixin:GetConfig()
	-- Overrides CompactUnitFrameContainerMixin.

	return BOSS_FRAME_CONFIG;
end
