BankFrameMixin = CreateFromMixins(BankFrameBaseMixin);

function BankFrameMixin:OnLoad()
	TabSystemOwnerMixin.OnLoad(self);
	BankFrameBaseMixin.OnLoad(self);
end

function BankFrameMixin:OnShow()
	self:RefreshTabVisibility();
	BankFrameBaseMixin.OnShow(self);
end

function BankFrameMixin:InitializeTabSystem()
	BankFrameBaseMixin.InitializeTabSystem(self);
	self:SetTabSystem(self.TabSystem);
end

function BankFrameMixin:GenerateBankTypeTabs()
	BankFrameBaseMixin.GenerateBankTypeTabs(self);
	self:SetTabIDToBankType(self:AddNamedTab(BANK, self.BankPanel), Enum.BankType.Character);
	self:SetTabIDToBankType(self:AddNamedTab(ACCOUNT_BANK_PANEL_TITLE, self.BankPanel), Enum.BankType.Account);
end

function BankFrameMixin:SetTab(tabID)
	BankFrameBaseMixin.SetTab(self, tabID);
	TabSystemOwnerMixin.SetTab(self, tabID);
	self:UpdateWidthForSelectedTab();
end

function BankFrameMixin:UpdateWidthForSelectedTab()
	local tabPage = self:GetElementsForTab(self:GetTab())[1];
	self:SetWidth(tabPage:GetWidth());
	UpdateUIPanelPositions(self);
end

function BankFrameMixin:RefreshTabVisibility()
	for _index, tabID in ipairs(self:GetTabSet()) do
		self.TabSystem:SetTabShown(tabID, C_Bank.CanViewBank(self.TabIDToBankType[tabID]));
	end
end

function BankFrameMixin:SelectDefaultTab()
	BankFrameBaseMixin.SelectDefaultTab(self);
	self:SelectFirstAvailableTab();
end

function BankFrameMixin:SelectFirstAvailableTab()
	for _index, tabID in ipairs(self:GetTabSet()) do
		if self:GetTabButton(tabID):IsShown() then
			self:SetTab(tabID);
			return;
		end
	end
end
