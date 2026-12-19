local _addonName, addonTbl = ...;

local PartyMemberIconUpdateFrequencySeconds = 1.0;

------------------------------------------------------------------------------
-- Shared API
-- Mixed into both the inbound (public) and private (forbidden) mixins so
-- external callers and internal logic share accessors for visual regions,
-- elliptical clamping radii, and per-state target alphas.

local SuperTrackedFrameSharedMixin = {};

function SuperTrackedFrameSharedMixin:GetIcon()
	return self.Icon;
end

function SuperTrackedFrameSharedMixin:GetArrow()
	return self.Arrow;
end

function SuperTrackedFrameSharedMixin:GetDistanceText()
	return self.DistanceText;
end

function SuperTrackedFrameSharedMixin:GetIconBorder()
	return self.IconBorder;
end

function SuperTrackedFrameSharedMixin:GetEllipticalRadii()
	return self.majorAxis, self.minorAxis;
end

local function AssertValidNumber(value, argName)
	if type(value) ~= "number" or issecretvalue(value) then
		error(("Expected non-secret number for %s"):format(argName), 3);
	end
end

function SuperTrackedFrameSharedMixin:SetEllipticalRadii(major, minor)
	AssertValidNumber(major, "major");
	AssertValidNumber(minor, "minor");
	self.majorAxis = major;
	self.minorAxis = minor;
	self.majorAxisSquared = self.majorAxis * self.majorAxis;
	self.minorAxisSquared = self.minorAxis * self.minorAxis;
	self.axesMultiplied = self.majorAxis * self.minorAxis;
end

function SuperTrackedFrameSharedMixin:GetTargetAlphaForState(state)
	local navStateToTargetAlpha = self.navStateToTargetAlpha;

	if navStateToTargetAlpha then
		return navStateToTargetAlpha[state];
	end
end

function SuperTrackedFrameSharedMixin:SetTargetAlphaForState(state, alpha)
	AssertValidNumber(state, "state");
	if alpha ~= nil then
		AssertValidNumber(alpha, "alpha");
	end
	local navStateToTargetAlpha = GetOrCreateTableEntry(self, "navStateToTargetAlpha");
	navStateToTargetAlpha[state] = alpha;
end

------------------------------------------------------------------------------
-- Inbound API
-- Exposed on the public SuperTrackedFrame reference (targetPartition="public").
-- Secure delegates switch `self` to the frame's private (forbidden) partition
-- on call, letting addons and global UI subscribe to callbacks without
-- exposing internal frame state or C_Navigation.

local SuperTrackedFrameInboundMixin = CreateFromMixins(SuperTrackedFrameSharedMixin);
addonTbl.SuperTrackedFrameInboundMixin = SuperTrackedFrameInboundMixin;

function SuperTrackedFrameInboundMixin:AddClampedStateChangedCallback(callback, owner)
	return self:RegisterCallbackWithHandle("OnClampedStateChanged", callback, owner);
end

function SuperTrackedFrameInboundMixin:AddDestinationReachedCallback(callback, owner)
	return self:RegisterCallbackWithHandle("OnDestinationReached", callback, owner);
end

function SuperTrackedFrameInboundMixin:AddDistanceUpdatedCallback(callback, owner)
	return self:RegisterCallbackWithHandle("OnDistanceUpdated", callback, owner);
end

function SuperTrackedFrameInboundMixin:AddIconUpdatedCallback(callback, owner)
	return self:RegisterCallbackWithHandle("OnIconUpdated", callback, owner);
end

------------------------------------------------------------------------------
-- Private API
-- Bound only to the frame's private (forbidden) partition. Runs C_Navigation
-- queries, positioning, and callback dispatch in the secure environment,
-- keeping internal state inaccessible to addons and global UI.

local SuperTrackedFramePrivateMixin = CreateFromMixins(SuperTrackedFrameSharedMixin, CallbackRegistryMixin);
addonTbl.SuperTrackedFramePrivateMixin = SuperTrackedFramePrivateMixin;

SuperTrackedFramePrivateMixin:GenerateCallbackEvents({
	-- Fires when the clamped state of the navigation frame changes.
	"OnClampedStateChanged",
	-- Fires when the navigation destination is reached.
	"OnDestinationReached",
	-- Fires when distance to the tracked target changes.
	"OnDistanceUpdated",
	-- Fires when the tracked icon/border updates.
	"OnIconUpdated",
});

function SuperTrackedFramePrivateMixin:OnLoad()
	CallbackRegistryMixin.OnLoad(self);

	self.mouseToNavVec = CreateVector2D(0, 0);
	self.indicatorVec = CreateVector2D(0, 0);
	self.circularVec = CreateVector2D(0, 0);

	self:SetEllipticalRadii(500, 200);
	self:SetTargetAlphaForState(Enum.NavigationState.Invalid, 0.0);
	self:SetTargetAlphaForState(Enum.NavigationState.Occluded, 0.6);
	self:SetTargetAlphaForState(Enum.NavigationState.InRange, 1.0);
	self:SetTargetAlphaForState(Enum.NavigationState.Disabled, 0.0);

	self:RegisterEvent("NAVIGATION_FRAME_CREATED");
	self:RegisterEvent("NAVIGATION_DESTINATION_REACHED");
	self:RegisterEvent("SUPER_TRACKING_CHANGED");
end

function SuperTrackedFramePrivateMixin:OnEvent(event, ...)
	if event == "NAVIGATION_FRAME_CREATED" then
		self:InitializeNavigationFrame();
	elseif event == "SUPER_TRACKING_CHANGED" then
		self:UpdateIcon();
		self:ForceTransparentUntil(GetTime() + 0.2);
	elseif event == "NAVIGATION_DESTINATION_REACHED" then
		local isWaypoint = ...;
		self:OnDestinationReached(isWaypoint);
	end
end

function SuperTrackedFramePrivateMixin:OnUpdate(dt)
	self:CheckInitializeNavigationFrame();

	if self.navFrame then
		self:UpdateClampedState();
		self:UpdatePosition();
		self:UpdateArrow();
		self:UpdateDistanceText();
		self:UpdateAlpha();
	end

	-- If we're tracking a party member we need to update frequently to make sure we're displaying
	-- the portrait of the closest party member.
	self.timeSinceLastPartyMemberUpdate = (self.timeSinceLastPartyMemberUpdate or 0) + dt;
	if self.timeSinceLastPartyMemberUpdate > PartyMemberIconUpdateFrequencySeconds then
		self.timeSinceLastPartyMemberUpdate = 0;

		local superTrackingType = C_SuperTrack.GetHighestPrioritySuperTrackingType();
		if superTrackingType == Enum.SuperTrackingType.PartyMember then
			self:UpdateIcon();
		end
	end
end

function SuperTrackedFramePrivateMixin:UpdateClampedState()
	local clamped = C_Navigation.WasClampedToScreen();
	self.clampedChanged = clamped ~= self.isClamped;
	self.isClamped = clamped;

	if self.clampedChanged then
		self:PingNavFrame();
		self:SignalClampedStateChanged(clamped);
	end
end

function SuperTrackedFramePrivateMixin:SignalClampedStateChanged(isClamped)
	self:TriggerEvent("OnClampedStateChanged", isClamped);
end

function SuperTrackedFramePrivateMixin:PingNavFrame()
	-- Disabled for now
	-- UIFrameFlash(self, 	fadeInTime,	fadeOutTime,	flashDuration, 	showWhenDone, 	flashInHoldTime, 	flashOutHoldTime, 	syncId)
	-- UIFrameFlash(self.Icon, 		.5,	.5,				2, 				true, 			0, 					0, 					nil);
end

function SuperTrackedFramePrivateMixin:GetTargetAlphaBaseValue()
	local state = C_Navigation.GetTargetState();
	local alpha = self:GetTargetAlphaForState(state);
	if alpha and alpha > 0 then
		if self.isClamped then
			return 1; -- Just to make the indicator easier to see
		end
	end

	return alpha;
end

function SuperTrackedFramePrivateMixin:GetTargetAlpha()
	if not C_Navigation.HasValidScreenPosition() then
		return 0;
	end

	if self.transparentUntil and self.transparentUntil > GetTime() then
		return 0;
	end

	self.transparentUntil = nil;

	local additionalFade = 1.0;

	if self:IsMouseOver() then
		local mouseX, mouseY = GetCursorPosition();
		local scale = UIParent:GetEffectiveScale();
		mouseX = mouseX / scale
		mouseY = mouseY / scale;
		local centerX, centerY = self:GetCenter();
		self.mouseToNavVec:SetXY(mouseX - centerX, mouseY - centerY);
		local mouseToNavDistanceSq = self.mouseToNavVec:GetLengthSquared();
		additionalFade = ClampedPercentageBetween(mouseToNavDistanceSq, 0, self.navFrameRadiusSq * 2);
	end

	return FrameDeltaLerp(self:GetAlpha(), self:GetTargetAlphaBaseValue() * additionalFade, 0.1);
end

function SuperTrackedFramePrivateMixin:UpdateAlpha()
	self:SetAlpha(secretwrap(self:GetTargetAlpha()));
end

function SuperTrackedFramePrivateMixin:ForceTransparentUntil(time)
	self:SetAlpha(secretwrap(0));
	self.transparentUntil = time;
end

do
	local UP_VECTOR = CreateVector2D(0, 1);
	local RIGHT_VECTOR = CreateVector2D(1, 0);

	local function GetCenterScreenPoint()
		local centerX, centerY = addonTbl.GetWorldFrame():GetCenter();
		local scale = UIParent:GetEffectiveScale() or 1;
		return centerX / scale, centerY / scale;
	end

	function SuperTrackedFramePrivateMixin:UpdateArrow()
		if self.isClamped then
			local centerScreenX, centerScreenY = GetCenterScreenPoint();
			local indicatorX, indicatorY = self:GetCenter();

			local indicatorVec = self.indicatorVec;
			indicatorVec:SetXY(indicatorX - centerScreenX, indicatorY - centerScreenY);

			local angle = Vector2D_CalculateAngleBetween(indicatorVec.x, indicatorVec.y, UP_VECTOR.x, UP_VECTOR.y);
			self.Arrow:SetRotation(secretwrap(-angle));

			local toArrowX, toArrowY = Vector2D_Normalize(indicatorVec.x, indicatorVec.y);
			self.Arrow:SetPoint("CENTER", self, "CENTER", toArrowX * self.navFrameRadius, toArrowY * self.navFrameRadius);
		end

		self.Arrow:SetShown(self.isClamped);
	end

	function SuperTrackedFramePrivateMixin:ClampElliptical()
		local centerX, centerY = GetCenterScreenPoint();
		local navX, navY = self.navFrame:GetCenter();

		-- This is the point we want to find the intersection, translated to origin
		local pX = navX - centerX;
		local pY = navY - centerY;
		local denominator = math.sqrt(self.majorAxisSquared * pY * pY + self.minorAxisSquared * pX * pX);

		if denominator ~= 0 then
			local ratio = self.axesMultiplied / denominator;
			local intersectionX = pX * ratio;
			local intersectionY = pY * ratio;

			self:SetPoint("CENTER", addonTbl.GetWorldFrame(), "CENTER", intersectionX, intersectionY);
		end
	end

	function SuperTrackedFramePrivateMixin:UpdatePosition()
		if self.isClamped or self.clampedChanged then
			self:ClearAllPoints();

			if self.isClamped then
				self:ClampElliptical();
			else
				self:SetPoint("CENTER", self.navFrame, "CENTER");
			end
		end
	end
end

local function GetDistanceString(distance)
	if distance < 1000 then
		return tostring(distance);
	else
		return AbbreviateNumbers(distance);
	end
end

function SuperTrackedFramePrivateMixin:UpdateDistanceText()
	local distance;
	if not self.isClamped then
		distance = C_Navigation.GetDistance();
		if distance then
			distance = Round(distance);
		end
	end

	if self.distance == distance then
		if not distance then
			self.DistanceText:Hide();
		end
		return;
	end

	self.distance = distance;

	if distance then
		self.DistanceText:SetText(IN_GAME_NAVIGATION_RANGE:format(GetDistanceString(distance)));
		self.DistanceText:SetShown(not self.isClamped);
	else
		self.DistanceText:Hide();
	end

	self:SignalDistanceUpdated(distance);
end

function SuperTrackedFramePrivateMixin:SignalDistanceUpdated(distance)
	self:TriggerEvent("OnDistanceUpdated", distance);
end

function SuperTrackedFramePrivateMixin:UpdateIconSize()
	self.navFrameRadius = math.max(self.Icon:GetSize());
	self.navFrameRadiusSq = self.navFrameRadius * self.navFrameRadius;
end

local iconLookup = {
	[Enum.SuperTrackingType.Quest] = "Navigation-Tracked-Icon",
	[Enum.SuperTrackingType.UserWaypoint] = "Waypoint-MapPin-Tracked",
	[Enum.SuperTrackingType.Content] = "Waypoint-MapPin-Tracked",
	[Enum.SuperTrackingType.Corpse] = "Navigation-Tombstone-Icon",
};

local iconBorderLookup = {
	[Enum.SuperTrackingType.PartyMember] = "plunderstorm-waypoint-ring",
};

function SuperTrackedFramePrivateMixin:UpdateIcon()
	local superTrackingType = C_SuperTrack.GetHighestPrioritySuperTrackingType() or Enum.SuperTrackingType.Quest;
	local isTrackingPartyMember = (superTrackingType == Enum.SuperTrackingType.PartyMember);
	local nearestPartyMemberToken = isTrackingPartyMember and C_Navigation.GetNearestPartyMemberToken() or nil;
	if nearestPartyMemberToken then
		SetPortraitTexture(self.Icon, nearestPartyMemberToken);
		self.Icon:SetSize(40, 40);
	else
		local atlas = iconLookup[superTrackingType] or "Navigation-Tracked-Icon";
		self.Icon:SetAtlas(atlas, true);
	end

	local iconBorderAtlas = iconBorderLookup[superTrackingType];
	local hasIconBorder = iconBorderAtlas ~= nil;
	self.IconBorder:SetShown(hasIconBorder);
	if hasIconBorder then
		self.IconBorder:SetAtlas(iconBorderAtlas, TextureKitConstants.IgnoreAtlasSize);
	end

	self:UpdateIconSize();
	self:SignalIconUpdated(superTrackingType);
end

function SuperTrackedFramePrivateMixin:SignalIconUpdated(superTrackingType)
	self:TriggerEvent("OnIconUpdated", superTrackingType);
end

local superTrackMapPinTypesThatClearWhenDestinationReached =
{
	[Enum.SuperTrackingMapPinType.AreaPOI] = true,
	[Enum.SuperTrackingMapPinType.TaxiNode] = true,
	[Enum.SuperTrackingMapPinType.DigSite] = true,
};

local superTrackTypesThatClearWhenDestinationReached =
{
	[Enum.SuperTrackingType.UserWaypoint] = true,
	[Enum.SuperTrackingType.PartyMember] = false,
	[Enum.SuperTrackingType.Vignette] = true,
	[Enum.SuperTrackingType.MapPin] = function()
		local pinType, typeID = C_SuperTrack.GetSuperTrackedMapPin();
		if pinType then
			return superTrackMapPinTypesThatClearWhenDestinationReached[pinType];
		end

		return false;
	end,
};

function SuperTrackedFramePrivateMixin:ShouldClearSuperTrackWhenDestinationReached(isWaypoint)
	if isWaypoint then
		return false;
	end

	local superTrackType = C_SuperTrack.GetHighestPrioritySuperTrackingType();
	return GetValueOrCallFunction(superTrackTypesThatClearWhenDestinationReached, superTrackType);
end

function SuperTrackedFramePrivateMixin:OnDestinationReached(isWaypoint)
	local shouldClearSuperTrack = self:ShouldClearSuperTrackWhenDestinationReached(isWaypoint);
	self:SignalDestinationReached(isWaypoint, shouldClearSuperTrack);
end

function SuperTrackedFramePrivateMixin:SignalDestinationReached(isWaypoint, shouldClearSuperTrack)
	self:TriggerEvent("OnDestinationReached", isWaypoint, shouldClearSuperTrack);
end

function SuperTrackedFramePrivateMixin:InitializeNavigationFrame()
	assert(self.navFrame == nil);
	self.navFrame = C_Navigation.GetFrame();
	self:SetShown(self.navFrame ~= nil);

	if self.navFrame then
		self:SetPoint("CENTER", self.navFrame);
		self:UpdateIcon();
	end
end

function SuperTrackedFramePrivateMixin:CheckInitializeNavigationFrame()
	if not self.navFrame then
		self:InitializeNavigationFrame();
	end
end
