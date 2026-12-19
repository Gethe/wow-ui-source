VoiceChatHeadsetButtonMixin = {};

function VoiceChatHeadsetButtonMixin:OnLoad()
	self:RegisterEvent("VOICE_CHAT_CHANNEL_JOINED");
	self:RegisterEvent("VOICE_CHAT_CHANNEL_REMOVED");
	self:RegisterEvent("VOICE_CHAT_CHANNEL_ACTIVATED");
	self:RegisterEvent("VOICE_CHAT_CHANNEL_DEACTIVATED");
	self:RegisterEvent("VOICE_CHAT_LOGIN");
	self:RegisterEvent("VOICE_CHAT_LOGOUT");
	self:RegisterEvent("VOICE_CHAT_PENDING_CHANNEL_JOIN_STATE");
	self:RegisterEvent("VOICE_CHAT_ERROR");

	EventRegistry:RegisterCallback("ChannelFrame.VoiceChannelRequestCompleted", self.OnVoiceChannelRequestCompleted, self);
end

function VoiceChatHeadsetButtonMixin:OnVoiceChannelRequestCompleted()
	if self.awaitingVoiceChannelRequest then
		self.awaitingVoiceChannelRequest = nil;

		if not self:GetVoiceChannel() then
			self:ClearPendingState();
		end
	end
end

function VoiceChatHeadsetButtonMixin:OnEvent(event, ...)
	if event == "VOICE_CHAT_CHANNEL_JOINED" then
		self:OnVoiceChannelJoined(...);
	elseif event == "VOICE_CHAT_CHANNEL_REMOVED" then
		self:OnVoiceChannelRemoved(...);
	elseif event == "VOICE_CHAT_CHANNEL_ACTIVATED" then
		self:OnVoiceChannelActivated(...);
	elseif event == "VOICE_CHAT_CHANNEL_DEACTIVATED" then
		self:OnVoiceChannelDeactivated(...);
	elseif event == "VOICE_CHAT_LOGIN" then
		self:OnVoiceChatLogin(...);
	elseif event == "VOICE_CHAT_LOGOUT" then
		self:ClearPendingState();
	elseif event == "VOICE_CHAT_PENDING_CHANNEL_JOIN_STATE" then
		self:OnVoiceChatPendingChannelJoinState(...);
	elseif event == "VOICE_CHAT_ERROR" then
		self:OnVoiceChatError(...);
	end
end

function VoiceChatHeadsetButtonMixin:VoiceChannelIDMatches(voiceChannelID)
	return voiceChannelID == self:GetVoiceChannelID();
end

function VoiceChatHeadsetButtonMixin:VoiceChannelInfoMatches(channelType, clubId, streamId)
	if channelType ~= self:GetChannelType() then
		return false;
	end

	if clubId and streamId then
		return clubId == self:GetClubID() and streamId == self:GetStreamID();
	end

	return true;
end

function VoiceChatHeadsetButtonMixin:OnVoiceChannelJoined(statusCode, voiceChannelID, channelType, clubId, streamId)
	if statusCode == Enum.VoiceChatStatusCode.Success then
		if self:VoiceChannelIDMatches(voiceChannelID) or self:VoiceChannelInfoMatches(channelType, clubId, streamId) then
			local voiceChannel = C_VoiceChat.GetChannel(voiceChannelID);
			self:GetParent():SetVoiceChannel(voiceChannel);
		end
	end
end

function VoiceChatHeadsetButtonMixin:OnVoiceChannelRemoved(voiceChannelID)
	if self:VoiceChannelIDMatches(voiceChannelID) then
		self:ClearVoiceChannel();
	end
end

function VoiceChatHeadsetButtonMixin:OnVoiceChannelActivated(voiceChannelID)
	if self:VoiceChannelIDMatches(voiceChannelID) then
		self:SetVoiceActive(true);
	end
end

function VoiceChatHeadsetButtonMixin:OnVoiceChannelDeactivated(voiceChannelID)
	if self:VoiceChannelIDMatches(voiceChannelID) then
		self:SetVoiceActive(false);
	end
end

function VoiceChatHeadsetButtonMixin:ClearPendingState()
	self:GetParent():SetPendingState(false);
end

function VoiceChatHeadsetButtonMixin:OnVoiceChatLogin(statusCode)
	local loginFailed = statusCode ~= Enum.VoiceChatStatusCode.Success and statusCode ~= Enum.VoiceChatStatusCode.OperationPending;
	if loginFailed then
		self:ClearPendingState();
	end
end

function VoiceChatHeadsetButtonMixin:OnVoiceChatPendingChannelJoinState(channelType, clubId, streamId, pendingState)
	if self:VoiceChannelInfoMatches(channelType, clubId, streamId) then
 		self:GetParent():SetPendingState(pendingState);
	elseif channelType == Enum.ChatChannelType.None then
		-- A channelType of None indicates login failed, so clear all pending states in that case
		self:GetParent():SetPendingState(false);
 	end
end

function VoiceChatHeadsetButtonMixin:OnVoiceChatError(platformCode, statusCode)
	if Voice_IsConnectionError(statusCode) then
		self:ClearPendingState();
		self:ClearVoiceChannel();
	end
end

function VoiceChatHeadsetButtonMixin:OnClick()
	if not C_VoiceChat.TryUseHeadsetIcon() then
		return;
	end

	local operationRequested = true;
	local voiceChannel = self:GetVoiceChannel();

	if voiceChannel then
		local isActive = C_VoiceChat.GetActiveChannelID() == voiceChannel.channelID;
		if isActive then
			C_VoiceChat.DeactivateChannel(voiceChannel.channelID);
		else
			C_VoiceChat.ActivateChannel(voiceChannel.channelID);
		end
	elseif ChannelFrame:IsVoiceChannelRequestInProgress() then
		-- Another channel's join/login is still in flight; don't interrupt it. Show pending until it completes.
		operationRequested = false;
		self.awaitingVoiceChannelRequest = true;
	elseif self:IsCommunityChannel() then
		operationRequested = ChannelFrame:TryJoinCommunityStreamChannel(self.clubId, self.streamId);
	else
		local activate = true;
		operationRequested = ChannelFrame:TryJoinVoiceChannelByType(self:GetChannelType(), activate);
	end

	-- If a request wasn't made yet because something else needed to happen first, at least acknowledge that the user clicked
	-- something while the initial operation happens (usually it's a login)
	if not operationRequested then
		self:GetParent():SetPendingState(true);
	end

	if self.onClickFn then
		self:onClickFn();
	end
end

function VoiceChatHeadsetButtonMixin:SetOnClickCallback(fn)
	self.onClickFn = fn;
end

function VoiceChatHeadsetButtonMixin:SetVoiceChannel(voiceChannel)
	self.linkedVoiceChannel = voiceChannel;

	if self.linkedVoiceChannel then
		self:SetVoiceActive(self.linkedVoiceChannel.isActive);
	else
		self:SetVoiceActive(false);
	end
end

function VoiceChatHeadsetButtonMixin:ClearVoiceChannel()
	self:GetParent():SetVoiceChannel(nil);
end

function VoiceChatHeadsetButtonMixin:GetVoiceChannel()
	return self.linkedVoiceChannel;
end

function VoiceChatHeadsetButtonMixin:GetVoiceChannelID()
	if self.linkedVoiceChannel then
		return self.linkedVoiceChannel.channelID;
	end

	return nil;
end

function VoiceChatHeadsetButtonMixin:SetChannelType(channelType)
	self.channelType = channelType;

	if channelType ~= Enum.ChatChannelType.Communities then
		self:GetParent():SetVoiceChannel(C_VoiceChat.GetChannelForChannelType(channelType));
		self:GetParent():SetPendingState(C_VoiceChat.IsChannelJoinPending(channelType));
	end
end

function VoiceChatHeadsetButtonMixin:GetChannelType()
	return self.channelType;
end

function VoiceChatHeadsetButtonMixin:GetClubID()
	return self.clubId;
end

function VoiceChatHeadsetButtonMixin:GetStreamID()
	return self.streamId;
end

function VoiceChatHeadsetButtonMixin:SetCommunityInfo(clubId, streamInfo)
	self.clubId = clubId;
	self.streamId = streamInfo.streamId;
	self:SetChannelName(streamInfo.name);

	local channelType = Enum.ChatChannelType.Communities;
	self:SetChannelType(channelType);
	self:GetParent():SetVoiceChannel(C_VoiceChat.GetChannelForCommunityStream(clubId, streamInfo.streamId));
	self:GetParent():SetPendingState(C_VoiceChat.IsChannelJoinPending(channelType, self.clubId, self.streamId));
	self:SetEnabled(self:ShouldEnable());
end

function VoiceChatHeadsetButtonMixin:IsCommunityChannel()
	return self.channelType == Enum.ChatChannelType.Communities and self.clubId and self.streamId;
end

function VoiceChatHeadsetButtonMixin:SetVoiceActive(voiceActive)
	self.voiceActive = voiceActive;
	self:Update();
end

function VoiceChatHeadsetButtonMixin:IsVoiceActive()
	return self.voiceActive;
end

function VoiceChatHeadsetButtonMixin:GetChannelName()
	return self.name or "";
end

function VoiceChatHeadsetButtonMixin:SetChannelName(name)
	self.name = name;
end

function VoiceChatHeadsetButtonMixin:OnEnter()
	self:ShowTooltip();
end

function VoiceChatHeadsetButtonMixin:OnLeave()
	GameTooltip:Hide();
end

function VoiceChatHeadsetButtonMixin:GetClubErrorReason()
	if self.clubId then
		return C_VoiceChat.GetJoinClubVoiceChannelError(self.clubId);
	end

	return nil;
end

function VoiceChatHeadsetButtonMixin:ShowTooltip()
	local isActive = self:IsVoiceActive();
	local message = isActive and VOICE_CHAT_LEAVE or VOICE_CHAT_JOIN;

	local tooltip = GameTooltip;
	tooltip:SetOwner(self, "ANCHOR_RIGHT");

	local errorReason = self:GetClubErrorReason();
	if C_SocialRestrictions.IsAgeVerificationRestricted() then
		local errMsg = C_SocialRestrictions.IsAgeVerificationRestrictedMinor() and AGE_RESTRICTED_VOICE_CHAT_MINOR_TOOLTIP or AGE_RESTRICTED_VOICE_CHAT_UNVERIFIED_TOOLTIP;
		GameTooltip_SetTitle(tooltip, errMsg, RED_FONT_COLOR);
	elseif errorReason then
		if errorReason == Enum.VoiceChannelErrorReason.IsBattleNetChannel then
			GameTooltip_SetTitle(tooltip, ERR_GROUPS_VOICE_CHAT_DISABLED, RED_FONT_COLOR);
		else
			GameTooltip_SetTitle(tooltip, VOICECHAT_DISABLED, RED_FONT_COLOR);
		end
	elseif not self:IsEnabled() then
		-- COMMUNITY_FEATURE_UNAVAILABLE_MUTED is actually for if parental control is blocking a feature...
		local errMsg = C_VoiceChat.IsParentalDisabled() and COMMUNITY_FEATURE_UNAVAILABLE_MUTED or VOICECHAT_DISABLED;
		GameTooltip_SetTitle(tooltip, errMsg, RED_FONT_COLOR);
	else
		GameTooltip_SetTitle(tooltip, message);
	end

	if self:GetChannelType() == Enum.ChatChannelType.DiscordParty and (GetCVarBool("remoteTextToSpeech") or GetCVarBool("speechToText")) then
		GameTooltip_AddErrorLine(tooltip, DISCORD_VOICE_TTS_STT_UNSUPPORTED, true);
	end
	tooltip:Show();
end

function VoiceChatHeadsetButtonMixin:ShouldShow()
	if not C_VoiceChat.IsEnabled() then
		return false;
	end

	local channelType = self:GetChannelType();

	if C_VoiceChat.GetActiveVoiceProviderID() == Enum.VoiceProviderID.Discord and channelType == Enum.ChatChannelType.DiscordParty then
		return true;
	end

	if self:GetVoiceChannel() or self:IsCommunityChannel() then
		return true;
	end

	if channelType then
		return C_ChatInfo.IsPartyChannelType(channelType);
	end

	return false;
end

function VoiceChatHeadsetButtonMixin:ShouldEnable()
	if not C_VoiceChat.CanPlayerUseVoiceChat() then
		return false;
	end

	if C_SocialRestrictions.IsAgeVerificationRestricted() then
		return false;
	end

	if self:IsCommunityChannel() and C_VoiceChat.GetJoinClubVoiceChannelError(self.clubId) ~= nil then
		return false;
	end

	return true;
end

function VoiceChatHeadsetButtonMixin:Update()
	if self:ShouldShow() then
		self:SetShown(true);
		self:SetEnabled(self:ShouldEnable());

		local isActive = self:IsVoiceActive();
		local atlas = isActive and "voicechat-channellist-icon-headphone-on" or "voicechat-channellist-icon-headphone-off";
		self:SetNormalAtlas(atlas);
		self:SetDisabledAtlas(atlas);
		self:SetHighlightAtlas(atlas);

		if GameTooltip:GetOwner() == self then
			self:ShowTooltip();
		end
	else
		self:SetShown(false);

		if GameTooltip:GetOwner() == self then
			GameTooltip:Hide();
		end
	end
end

VoiceChatHeadsetMixin = {};

function VoiceChatHeadsetMixin:SetCommunityInfo(...)
	self.Button:SetCommunityInfo(...);
end

function VoiceChatHeadsetMixin:SetChannelType(...)
	self.Button:SetChannelType(...);
end

function VoiceChatHeadsetMixin:SetChannelName(...)
	self.Button:SetChannelName(...);
end

function VoiceChatHeadsetMixin:SetVoiceChannel(...)
	self.Button:SetVoiceChannel(...);
	self.Transcription:SetVoiceChannel(...);
end

function VoiceChatHeadsetMixin:SetOnClickCallback(fn)
	self.Button:SetOnClickCallback(fn);
end

function VoiceChatHeadsetMixin:SetPendingState(pending)
	if pending then
		self.PendingDots:PlayAnimation();
	else
		self.PendingDots:StopAnimation();
	end
end

