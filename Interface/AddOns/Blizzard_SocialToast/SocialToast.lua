DefaultAnimOutMixin = {};

function DefaultAnimOutMixin:OnFinished()
	self:GetParent():Hide();
end

SocialToastCloseButtonMixin = {};

function SocialToastCloseButtonMixin:OnEnter()
	self:GetParent():OnEnter();
end

function SocialToastCloseButtonMixin:OnLeave()
	self:GetParent():OnLeave();
end

function SocialToastCloseButtonMixin:OnClick()
	-- Currently all work is done in OnHide...possibly better to have a dedicated close method?
	self:GetParent():Hide();
end

SocialToastMixin = {};

function SocialToastMixin:OnEnter()
	AlertFrame_PauseOutAnimation(self);
end

function SocialToastMixin:OnLeave()
	AlertFrame_ResumeOutAnimation(self);
end

--This is used to track the time remaining until a player gets forcibly sharded
ShardTransferImminentMixin = {};

function ShardTransferImminentMixin:OnLoad()
	if C_Glue.IsOnGlueScreen() then
		return;
	end

	self:ClearAllPoints();
	self:SetPoint("BOTTOMLEFT", ChatAlertFrame, "TOPLEFT", 30, 55);

	-- We can minimize this alert with the ShardTransferImminentMinimizeButton; so we don't want to have a close button.
	if self.CloseButton then
		self.CloseButton:Hide();
		self.CloseButton:SetParent(nil);
	end

	-- If a shard transfer is already scheduled to occur, show the display immediately
	local evictionTimeRemaining = GetEvictionTimeRemaining();
	if evictionTimeRemaining and evictionTimeRemaining > 0 then
		self:Start()
	end

	InputUtil.RegisterForInterfaceTransitions(self);
	InputUtil.RegisterMKBInit(self, GenerateClosure(self.InitMKB, self));
	InputUtil.RegisterMKBUninit(self, GenerateClosure(self.UninitMKB, self));
end

function ShardTransferImminentMixin:InitMKB()
	self:RegisterEvent("PLAYER_LEAVING_WORLD");
	self:RegisterEvent("SHARD_TRANSFER_IMMINENT");
	self:RegisterEvent("SHARD_TRANSFER_CANCELLED");
	self:RegisterEvent("SHARD_TRANSFER");
end

function ShardTransferImminentMixin:UninitMKB()
	self:UnregisterEvent("PLAYER_LEAVING_WORLD");
	self:UnregisterEvent("SHARD_TRANSFER_IMMINENT");
	self:UnregisterEvent("SHARD_TRANSFER_CANCELLED");
	self:UnregisterEvent("SHARD_TRANSFER");
end

function ShardTransferImminentMixin:OnEvent(event, ...)
	if (event == "SHARD_TRANSFER_IMMINENT") then
		self:Start(...);
	elseif (event == "PLAYER_LEAVING_WORLD" or event == "SHARD_TRANSFER_CANCELLED" or event == "SHARD_TRANSFER") then
		self.timer = nil;
		self.startingTimer = nil;
		self:Hide();
	end
end

function ShardTransferImminentMixin:Start()
	self:SetExternallyManagedOutroAnimation(true);
	AlertFrame_ShowNewAlert(self);
	self.timer = GetEvictionTimeRemaining();
	self.startingTimer = self.timer;
end

function ShardTransferImminentMixin:OnUpdate(elapsed)
	if self.timer then
		self.timer = self.timer - elapsed;
	end

	local isInCombat = UnitAffectingCombat("player");

	local secondsUntilMinimize = 15;
	-- As long as this frame is shown, continue to update
	if not self.timer or self.timer < 0 then
		self.Text:SetFormattedText(SHARD_TRANSFER_ANYTIME);
	elseif self.timer < self.startingTimer - secondsUntilMinimize then
		if self.timer < 60 then
			self.Text:SetFormattedText(SHARD_TRANSFER_REFRESH_MESSAGE, ceil(self.timer), SECONDS);
		else
			self.Text:SetFormattedText(SHARD_TRANSFER_REFRESH_MESSAGE, ceil(self.timer / 60), MINUTES);
		end
	elseif self.timer < 60 then
		self.Text:SetFormattedText(SHARD_TRANSFER_COUNTDOWN_MESSAGE, ceil(self.timer), SECONDS);
	else
		self.Text:SetFormattedText(SHARD_TRANSFER_COUNTDOWN_MESSAGE, ceil(self.timer / 60), MINUTES);
	end

	self:SetHeight(self.Text:GetStringHeight() + 20);
end

function ShardTransferImminentMixin:OnClick()
	if self.timer and self.timer > 0 then
		StaticPopup_Show("SHARD_TRANSFER_IMMINENT_EVENT");
	else
		StaticPopup_Show("SHARD_TRANSFER_IMMEDIATE");
	end
end

--This is used to minimize the ShardTransferImminentMixin element
ShardTransferImminentMinimizeMixin = {};

function ShardTransferImminentMinimizeMixin:OnLoad()
	if C_Glue.IsOnGlueScreen() then
		return;
	end

	self:ClearAllPoints();
	self:SetPoint("TOPRIGHT", ShardTransferImminentFrame, "TOPLEFT", -5, 0);

	-- We don't want this element to have a close button
	if self.CloseButton then
		self.CloseButton:Hide();
		self.CloseButton:SetParent(nil);
	end

	-- If a shard transfer is already scheduled to occur, show the display immediately
	local evictionTimeRemaining = GetEvictionTimeRemaining();
	if evictionTimeRemaining and evictionTimeRemaining > 0 then
		self:Start()
	end

	InputUtil.RegisterForInterfaceTransitions(self);
	InputUtil.RegisterMKBInit(self, GenerateClosure(self.InitMKB, self));
	InputUtil.RegisterMKBUninit(self, GenerateClosure(self.UninitMKB, self));
end

function ShardTransferImminentMinimizeMixin:InitMKB()
	self:RegisterEvent("PLAYER_LEAVING_WORLD");
	self:RegisterEvent("SHARD_TRANSFER_IMMINENT");
	self:RegisterEvent("SHARD_TRANSFER_CANCELLED");
	self:RegisterEvent("SHARD_TRANSFER");
end

function ShardTransferImminentMinimizeMixin:UninitMKB()
	self:UnregisterEvent("PLAYER_LEAVING_WORLD");
	self:UnregisterEvent("SHARD_TRANSFER_IMMINENT");
	self:UnregisterEvent("SHARD_TRANSFER_CANCELLED");
	self:UnregisterEvent("SHARD_TRANSFER");
end

function ShardTransferImminentMinimizeMixin:OnEvent(event, ...)
	if (event == "SHARD_TRANSFER_IMMINENT") then
		self:Start(...);
	elseif (event == "PLAYER_LEAVING_WORLD" or event == "SHARD_TRANSFER_CANCELLED" or event == "SHARD_TRANSFER") then
		self.timer = nil;
		self.waitAndAnimOut:Stop();
		self:Hide();
	end
end

function ShardTransferImminentMinimizeMixin:Start()
	self:SetExternallyManagedOutroAnimation(true);
	self:GetNormalTexture():SetAtlas("RedButton-Condense");
	AlertFrame_ShowNewAlert(self);
	self.timer = GetEvictionTimeRemaining();
end

function ShardTransferImminentMinimizeMixin:OnUpdate(elapsed)
	if self.timer then
		self.timer = self.timer - elapsed;
		if self.timer < 0 then
			self:SetExternallyManagedOutroAnimation(false);
			AlertFrame_PlayOutroAnimation(self);
		end
	end
end

function ShardTransferImminentMinimizeMixin:OnClick()
	if ShardTransferImminentFrame:IsShown() then
		ShardTransferImminentFrame:Hide();
		self:GetNormalTexture():SetAtlas("RedButton-Expand");
	else
		ShardTransferImminentFrame:Show();
		self:GetNormalTexture():SetAtlas("RedButton-Condense");
	end
end
