
local PersonalTabardItemID = 210469;

TabardFrameMixin = {};

function TabardFrameMixin:OnLoad()
	self:RegisterEvent("TABARD_CANSAVE_CHANGED");
	self:RegisterEvent("TABARD_SAVE_PENDING");
	self:RegisterEvent("UNIT_MODEL_CHANGED");
	self:RegisterEvent("DISPLAY_SIZE_CHANGED");
	self:RegisterEvent("UI_SCALE_CHANGED");

	local backgroundAlpha = 0.40;
	self.EmblemTopRight:SetAlpha(backgroundAlpha);
	self.EmblemTopLeft:SetAlpha(backgroundAlpha);
	self.EmblemBottomRight:SetAlpha(backgroundAlpha);
	self.EmblemBottomLeft:SetAlpha(backgroundAlpha);
	
	MoneyFrame_SetMaxDisplayWidth(self.MoneyFrame, 160);
	self:RegisterForTransitions();
end

function TabardFrameMixin:OnShow()
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN);
end

function TabardFrameMixin:OnHide()
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE);
	CloseTabardCreation();
end

function TabardFrame_Open()
	TabardFrame:Open();
end

function TabardFrameMixin:Open()
	SetPortraitTexture(TabardFramePortrait,"npc");
	self.NameText:SetText(UnitName("npc"));
	TabardModel:InitializeTabardColors();
	self:UpdateTextures();
	self:UpdateButtons();
	ShowUIPanel(TabardFrame);

	if ( TabardModel:IsGuildTabard() ) then
		MoneyFrame_Update("TabardFrameCostMoneyFrame", GetTabardCreationCost());
		self.CostFrame:Show();

		self.MoneyInset:Show();
		self.MoneyBg:Show();
		self.MoneyFrame:Show();
	else
		self.CostFrame:Hide();

		self.MoneyInset:Hide();
		self.MoneyBg:Hide();
		self.MoneyFrame:Hide();
	end

	if ( not TabardFrame:IsShown() ) then
		CloseTabardCreation();
	end
end

local function RegisterWithPlayerInteractionManager()
	local frameInfo =
	{
		frame = "TabardFrame",
		showFunc = function() TabardFrame:Open(); end,
	};

	RegisterPlayerInteraction(Enum.PlayerInteractionType.GuildTabardVendor, frameInfo);
	RegisterPlayerInteraction(Enum.PlayerInteractionType.PersonalTabardVendor, frameInfo);
end

RegisterWithPlayerInteractionManager();

function TabardFrameMixin:OnEvent(event, ...)
	if ( event == "TABARD_CANSAVE_CHANGED" or event == "TABARD_SAVE_PENDING" ) then
		self:UpdateButtons();
	elseif ( event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED" or event == "UNIT_MODEL_CHANGED" ) then
		-- This will happen even on initial open.
		TabardModel:SetUnit("player");
	end
end

function TabardFrameMixin:UpdateTextures()
	TabardModel:GetUpperEmblemTexture(self.EmblemTopLeft);
	TabardModel:GetUpperEmblemTexture(self.EmblemTopRight);
	TabardModel:GetLowerEmblemTexture(self.EmblemBottomLeft);
	TabardModel:GetLowerEmblemTexture(self.EmblemBottomRight);
end

function TabardFrameMixin:UpdateButtons()
	local guildName, rankName, rank = GetGuildInfo("player");
	if ( TabardModel:IsGuildTabard() and (guildName == nil or rankName == nil or ( rank > 0 )) ) then
		self.GreetingText:SetText(TABARDVENDORNOGUILDGREETING);
		self.AcceptButton:Disable();
	else
		if (TabardModel:IsGuildTabard()) then
			self.GreetingText:SetText(TABARDVENDORGREETING);
		else
			local includeBank = true;
			local ownedItemCount = C_Item.GetItemCount(PersonalTabardItemID, includeBank);
			if ownedItemCount == 0 then
				self.GreetingText:SetText(PERSONALTABARDVENDORUNOWNEDGREETING);
			else
				self.GreetingText:SetText(PERSONALTABARDVENDORGREETING);
			end
		end

		if( TabardModel:CanSaveTabardNow() ) then
			self.AcceptButton:Enable();
		else
			self.AcceptButton:Disable();
		end
	end
end

function TabardFrameMixin:FocusGamepad()
	self.gamepadFooter:ShowAndActivateBindings();
	GamepadMode.ActivateBindingGroup(self.bindings);
end

function TabardFrameMixin:UnfocusGamepad()
	self.gamepadFooter:HideAndDeactivateBindings();
	GamepadMode.DeactivateBindingGroup(self.bindings);
end

function TabardFrameMixin:RotateModel(inX, inY)
	if inX > 0 then
		TabardModel.RotateRightButton:SetButtonState("PUSHED");
	else
		TabardModel.RotateRightButton:SetButtonState("NORMAL");
	end
	if inX < 0 then
		TabardModel.RotateLeftButton:SetButtonState("PUSHED");
	else
		TabardModel.RotateLeftButton:SetButtonState("NORMAL");
	end
end

function TabardFrameMixin:SetUpGamepad()
	local acceptAction = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_LEFT, function() self.AcceptButton:Click(); end, DONE_EDITING);
	acceptAction:AddCondition(function() return self.AcceptButton:IsEnabled(); end);
	
	local paperDollRotate = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_STICK_RIGHT_HORIZONTAL, nil, ACTION_LABEL_ROTATE);

	self.gamepadFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self, "TabardFooter");
	self.gamepadFooter:AddPromptedBinding(acceptAction);
	self.gamepadFooter:AddPromptedBinding(paperDollRotate);
	self.gamepadFooter:AddStandardBackPrompt();
	self.gamepadFooter:Finalize();

	self.bindings = GamepadMode.CreateBindingGroup("TabardBindings");
	self.bindings:AddAxisBinding(GAMEPAD_STICK_RIGHT, GenerateClosure(self.RotateModel, self));
end

function TabardFrameMixin:InitializeGamepad()
	self.CloseButton:Hide();
	self.AcceptButton:Hide();
	self.CancelButton:Hide();
	TabardModel.RotateLeftButton:Hide();
	TabardModel.RotateRightButton:Hide();

	self.MoneyBg:ClearAllPoints();
	self.MoneyBg:SetPoint("TOPRIGHT", self, "BOTTOMLEFT", 326, 24);
	self.MoneyBg:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 7, 6);

	self.MoneyInset:ClearAllPoints();
	self.MoneyInset:SetPoint("TOPRIGHT", self, "BOTTOMLEFT", 330, 25);
	self.MoneyInset:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 4, 4);

	self.MoneyFrame:ClearAllPoints();
	self.MoneyFrame:SetPoint("BOTTOMRIGHT", self, "BOTTOMLEFT", 335, 8);
end

function TabardFrameMixin:UninitializeGamepad()
	self.CloseButton:Show();
	self.AcceptButton:Show();
	self.CancelButton:Show();
	TabardModel.RotateLeftButton:Show();
	TabardModel.RotateRightButton:Show();

	self.MoneyBg:ClearAllPoints();
	self.MoneyBg:SetPoint("TOPRIGHT", self, "BOTTOMLEFT", 166, 24);
	self.MoneyBg:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 7, 6);

	self.MoneyInset:ClearAllPoints();
	self.MoneyInset:SetPoint("TOPRIGHT", self, "BOTTOMLEFT", 170, 25);
	self.MoneyInset:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 4, 4);

	self.MoneyFrame:ClearAllPoints();
	self.MoneyFrame:SetPoint("BOTTOMRIGHT", self, "BOTTOMLEFT", 175, 8);
end

function TabardFrameMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetUpGamepad, self));
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitializeGamepad, self));
	InputUtil.RegisterGamepadUninit(self, GenerateClosure(self.UninitializeGamepad, self));
end

TabardCustomizationLeftMixin = {}

function TabardCustomizationLeftMixin:OnClick()
	local id = self:GetParent():GetID();
	PlaySound(SOUNDKIT.GS_CHARACTER_CREATION_LOOK);
	TabardModel:CycleVariation(id,-1);
	TabardFrame:UpdateTextures();
end

TabardCustomizationRightMixin = {};

function TabardCustomizationRightMixin:OnClick()
	local id = self:GetParent():GetID();
	PlaySound(SOUNDKIT.GS_CHARACTER_CREATION_LOOK);
	TabardModel:CycleVariation(id,1);
	TabardFrame:UpdateTextures();
end
