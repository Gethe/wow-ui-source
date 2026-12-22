
local MULTISELL_ALPHA_STEP = 0.05;

MultisellProgressFrameMixin = {};

local function MultisellProgressFrame_OnUpdate(self)
	local alpha = self:GetAlpha() - MULTISELL_ALPHA_STEP;
	if alpha > 0 then
		self:SetAlpha(alpha);
	else
		self:SetScript("OnUpdate", nil);
	end
end

function MultisellProgressFrameMixin:Start(itemTexture, total)
	self:SetAlpha(1);
	self:SetScript("OnUpdate", nil);
	self.ProgressBar:SetMinMaxValues(0, total);
	self.ProgressBar:SetValue(0.01);
	self.ProgressBar.Text:SetFormattedText(AUCTION_CREATING, 0, total);
	self.ProgressBar.Icon:SetTexture(itemTexture);
end

function MultisellProgressFrameMixin:Refresh(currentCount, totalCount)
	self.ProgressBar:SetValue(currentCount);
	self.ProgressBar.Text:SetFormattedText(AUCTION_CREATING, currentCount, totalCount);
	if currentCount == totalCount then
		self:SetScript("OnUpdate", MultisellProgressFrame_OnUpdate);
	end
end

function MultisellProgressFrameMixin:OnLoad()
	self:RegisterForTransitions();
end

function MultisellProgressFrameMixin:OnShow()
	ManagedFrameMixin.OnShow(self);

	if InputUtil.IsGamepadUIEnabled() then
		GamepadMode.FrameControlsManager:FrameShown(self);
	end
end

function MultisellProgressFrameMixin:OnHide()
	ManagedFrameMixin.OnHide(self);

	if InputUtil.IsGamepadUIEnabled() then
		GamepadMode.FrameControlsManager:FrameHidden(self);
	end
end

function MultisellProgressFrameMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetUpGamepad, self));
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.InitGamepad, self));
end

function MultisellProgressFrameMixin:SetUpGamepad()
	local function Cancel()
		self.CancelButton:Click();
	end

	local cancel = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_RIGHT, Cancel, CANCEL);

	self.footer = GamepadSharedUtility.CreatePromptedBindingFooter(self);
	self.footer:AddPromptedBinding(cancel);
	self.footer:Finalize();
	self.useCustomNavigation = true;
end

function MultisellProgressFrameMixin:InitGamepad()
	self:SetFrameStrata("MEDIUM");
	self:SetFixedFrameStrata(true);
end

function MultisellProgressFrameMixin:FocusGamepad()
	self.footer:ShowAndActivateBindings();
end

function MultisellProgressFrameMixin:UnfocusGamepad()
	self.footer:HideAndDeactivateBindings();
end
