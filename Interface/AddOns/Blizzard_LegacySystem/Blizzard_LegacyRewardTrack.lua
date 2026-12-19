LegacyRewardTrackPageMixin = {}

-- Lines up the cards from the LegacyRewardProgressFrame with progress bar fill based on 0-100 scale
local CARD_POSITION_TO_PROGRESS = {3, 27, 50, 73, 97};
-- Same mapping for the left justified layout, where every card is on screen and none of them are centered.
local STATIC_CARD_POSITION_TO_PROGRESS = {12, 38, 63, 88};
local VISIBLE_CARDS = #CARD_POSITION_TO_PROGRESS;
-- Any more than this and the cards can't all fit at once, so the track scrolls instead.
local MAX_STATIC_ITEMS = #STATIC_CARD_POSITION_TO_PROGRESS;

function LegacyRewardTrackPageMixin:OnLoad()
	local progressBar = self.LegacyRewardProgressBar;
	self.progressBarMaskTextures = { self.ProgressBarBackground, progressBar:GetStatusBarTexture(), progressBar.ProgressBarFrame };

	LegacySystem.RegisterCurrencyInfoCallback(self, self.RefreshPoints);
end

function LegacyRewardTrackPageMixin:OnShow()
	self.centerIndex = 1;
	if self:Refresh() then
		self.LegacyRewardProgressFrame:SetSelection(1, true);
	end

	local title = C_GameRules.IsHardcoreActive() and HARDCORE_LEGACY_TRACK_FRAME_TITLE or LEGACY_TRACK_FRAME_TITLE;
	self:GetParent():SetTitle(title);
end

function LegacyRewardTrackPageMixin:RefreshPoints(currencyInfo)
	self.Points:SetText(currencyInfo.renownCurrency);

	-- Earning points can unlock rewards and move the progress bar while the page is already open;
	-- force the track to re-render instead of waiting for the next OnShow.
	if self:IsShown() and self:Refresh() then
		local progressFrame = self.LegacyRewardProgressFrame;
		progressFrame:SetSelection(progressFrame.selectedIndex, true);
	end
end

function LegacyRewardTrackPageMixin:IsScrollingTrack()
	return #self.rewardTrackLevelsInfo > MAX_STATIC_ITEMS;
end

function LegacyRewardTrackPageMixin:SetupRewardTrack()
	self.rewardTrackLevelsInfo = C_LegacySystem.GetLegacyRewardTrackLevels();
	self.maxLevel = self.legacySystemData.maxLevel;

	for level, levelInfo in ipairs(self.rewardTrackLevelsInfo) do
		levelInfo.rewardInfo = C_LegacySystem.GetLegacyRewardTrackRewardsForLevel(levelInfo.level);
	end

	self:GamepadSetupRewardTrack_Pre();

	local isScrollingTrack = self:IsScrollingTrack() and InputUtil.IsMKBUIEnabled();
	local progressFrame = self.LegacyRewardProgressFrame;
	progressFrame:SetCenteringEnabled(isScrollingTrack);
	progressFrame:Init(self.rewardTrackLevelsInfo);
	progressFrame.LeftButton:SetShown(isScrollingTrack);
	progressFrame.RightButton:SetShown(isScrollingTrack);
	progressFrame.JumpLeftButton:SetShown(isScrollingTrack);
	progressFrame.JumpRightButton:SetShown(isScrollingTrack);
	progressFrame:Show();

	self:GamepadSetupRewardTrack_Post();

	-- Clicks only select a card to scroll it to the center, which a static track has no use for.
	for _, element in ipairs(progressFrame:GetElements()) do
		element:SetMouseClickEnabled(isScrollingTrack);
	end

	self:UpdateProgressBarMask(isScrollingTrack);
end

function LegacyRewardTrackPageMixin:UpdateProgressBarMask(shouldMask)
	local maskTexture = self.LegacyRewardProgressFrame.ClipFrame.Mask;
	if not maskTexture or self.progressBarMasked == shouldMask then
		return;
	end

	self.progressBarMasked = shouldMask;
	for _, texture in ipairs(self.progressBarMaskTextures) do
		if shouldMask then
			texture:AddMaskTexture(maskTexture);
		else
			texture:RemoveMaskTexture(maskTexture);
		end
	end
end

function LegacyRewardTrackPageMixin:GamepadSetupRewardTrack_Pre()
	if not InputUtil.IsGamepadUIEnabled() then
		return;
	end

	local elements = self.LegacyRewardProgressFrame:GetElements();
	if not elements then
		return;
	end

	for i, frame in ipairs(elements) do
		SmartNavigation_ClearJumpNavigationOverrides(frame);
	end
end

function LegacyRewardTrackPageMixin:GamepadSetupRewardTrack_Post()
	if not InputUtil.IsGamepadUIEnabled() then
		return;
	end

	local function TrackJumpOverride(dir, i)
		local elements = self.LegacyRewardProgressFrame:GetElements();
		local button = self.LegacyRewardProgressFrame.RightButton;
		if dir < 0 then
			button = self.LegacyRewardProgressFrame.LeftButton;
		end
		-- All the buttons are parented to each other and thus a `SetPoint()` on the head track
		-- button in `MouseDown` causes all of them to be put on the resize pending list at end of
		-- frame. The return button is checked for if `IsRectValid()` which isn't true if a resize
		-- is pending. We don't need to check that since `SetPoint` is still a valid call for the
		-- SmartNav cursor and it will get updated when the resize list is executed later on its parent.
		-- For now just do the `SelectButton` ourselves until I have time to look at SmartNav.
		local nextIndex = i + dir;
		if (nextIndex >= 1) and (nextIndex <= #elements) then
			SmartNavigation:SelectButton(elements[i + dir]);
			button:MouseDown();
			button:MouseUp();
		end
		return true;
	end

	for i, frame in ipairs(self.LegacyRewardProgressFrame:GetElements()) do
		SmartNavigation_AddJumpNavigationOverride(frame, SMART_NAV_INPUT_DIRECTION.RIGHT, GenerateFlatClosure(TrackJumpOverride, 1, i));
		SmartNavigation_AddJumpNavigationOverride(frame, SMART_NAV_INPUT_DIRECTION.LEFT, GenerateFlatClosure(TrackJumpOverride, -1, i));
	end
end

function LegacyRewardTrackPageMixin:OnTrackUpdate(leftIndex, centerIndex, rightIndex, isMoving)
	local elements = self.LegacyRewardProgressFrame:GetElements();
	local selectionEnabled = self:IsScrollingTrack();
	local maskTexture = self.LegacyRewardProgressFrame.ClipFrame.Mask;
	for i = leftIndex, rightIndex do
		local selected = selectionEnabled and not isMoving and centerIndex == i;
		local frame = elements[i];
		frame:Refresh(self.actualLevel, self.displayLevel, selected);
		if maskTexture and frame.Textures then
			for _, texture in ipairs(frame.Textures) do
				texture:RemoveMaskTexture(maskTexture);
			end
		end
		local alpha = self.LegacyRewardProgressFrame:GetDesiredAlphaForIndex(i);
		frame:ApplyAlpha(alpha);
	end

	self.centerIndex = centerIndex;
	self:SetupProgressDetails();
end

function LegacyRewardTrackPageMixin:SelectLevel(level, forceRefresh)
	local selectionIndex;
	local elements = self.LegacyRewardProgressFrame:GetElements();
	for i, frame in ipairs(elements) do
		if frame:GetLevel() == level then
			selectionIndex = i;
			break;
		end
	end
	self.LegacyRewardProgressFrame:SetSelection(selectionIndex, forceRefresh);
end

function LegacyRewardTrackPageMixin:GetLevels()
	local legacyPoints = C_LegacySystem.GetCurrentLegacyPoints();
	self.actualLevel = legacyPoints;
	self.displayLevel = self.actualLevel;
end

function LegacyRewardTrackPageMixin:Refresh()
	self.legacySystemData = C_LegacySystem.GetLegacyRewardTrackData();

	self:GetLevels();

	self:SetupRewardTrack();
	self:SetupProgressDetails();
	return true;
end

function LegacyRewardTrackPageMixin:SetupProgressDetails()
	local level = self.legacySystemData.renownLevel;

	local thresholdLevel = 0;
	local progressToNextLevel = level;
	local nextLevelThresholdDifference = 100;
	local lastThreshold = 0;
	for i, levelInfo in ipairs(self.rewardTrackLevelsInfo) do
		if level >= levelInfo.level then
			thresholdLevel = i;
			progressToNextLevel = progressToNextLevel - (levelInfo.level - lastThreshold);
		else
			nextLevelThresholdDifference = levelInfo.level - lastThreshold;
			break;
		end
		lastThreshold = levelInfo.level;
	end

	local cardPositions = STATIC_CARD_POSITION_TO_PROGRESS;
	local minIndex = 1;
	if self:IsScrollingTrack() then
		cardPositions = CARD_POSITION_TO_PROGRESS;
		minIndex = self.centerIndex - (VISIBLE_CARDS - 1) / 2;
	end
	local maxIndex = minIndex + #cardPositions - 1;

	local maxValue = 100;
	local displayValue = 0;
	if thresholdLevel < 1 and minIndex <= 1 then
		-- Before the first tier the bar fills from the left edge to the first card.
		displayValue = cardPositions[2 - minIndex] * progressToNextLevel / nextLevelThresholdDifference;
	elseif thresholdLevel < 1 or thresholdLevel < minIndex then
		displayValue = progressToNextLevel;
	elseif thresholdLevel > maxIndex then
		displayValue = maxValue;
	else
		local cardIdx = thresholdLevel - minIndex + 1;
		displayValue = cardPositions[cardIdx];

		local valueToNextLevel = 0;
		if cardIdx < #cardPositions then
			valueToNextLevel = cardPositions[cardIdx+1] - displayValue;
		end

		local progressPctToNextLevel = progressToNextLevel / nextLevelThresholdDifference;
		local partialProgress = valueToNextLevel * progressPctToNextLevel;
		displayValue = displayValue + partialProgress;
	end

	self.LegacyRewardProgressBar:SetMinMaxValues(0, maxValue);
	self.LegacyRewardProgressBar:SetValue(displayValue);

	self.LegacyRewardProgressBar:Show();
end

function LegacyRewardTrackPageMixin:CancelLevelEffect()
	-- required interface for RewardTrackFrameMixin, but no-op for the Legacy System
end
