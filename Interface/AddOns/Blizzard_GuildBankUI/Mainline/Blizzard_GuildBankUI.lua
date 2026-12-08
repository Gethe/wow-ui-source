local MAX_GUILDBANK_SLOTS_PER_TAB = 98;
local NUM_SLOTS_PER_GUILDBANK_GROUP = 14;
local NUM_GUILDBANK_ICONS_SHOWN = 0; -- luacheck: ignore 231 (variable is never accessed)
local NUM_GUILDBANK_ICONS_PER_ROW = 10;
local NUM_GUILDBANK_ICON_ROWS = 9;
local NUM_GUILDBANK_COLUMNS = 7;
local MAX_TRANSACTIONS_SHOWN = 21;
GUILDBANK_ICON_ROW_HEIGHT = 36;
GUILDBANK_TRANSACTION_HEIGHT = 13;

UIPanelWindows["GuildBankFrame"] = { area = "doublewide", pushable = 0, width = 793 };


GuildBankFrameMixin = {};

function GuildBankFrameMixin:OnLoad()
	NUM_GUILDBANK_ICONS_SHOWN = NUM_GUILDBANK_ICONS_PER_ROW * NUM_GUILDBANK_ICON_ROWS;
	self:RegisterEvent("GUILDBANKBAGSLOTS_CHANGED");
	self:RegisterEvent("GUILDBANK_ITEM_LOCK_CHANGED");
	self:RegisterEvent("GUILDBANK_UPDATE_TABS");
	self:RegisterEvent("GUILDBANK_UPDATE_MONEY");
	self:RegisterEvent("GUILDBANK_UPDATE_WITHDRAWMONEY");
	self:RegisterEvent("GUILD_ROSTER_UPDATE");
	self:RegisterEvent("GUILDBANKLOG_UPDATE");
	self:RegisterEvent("GUILDTABARD_UPDATE");
	self:RegisterEvent("GUILDBANK_UPDATE_TEXT");
	self:RegisterEvent("GUILDBANK_TEXT_CHANGED");
	self:RegisterEvent("INVENTORY_SEARCH_UPDATE");
	-- Set the button id's
	local index, column, button;
	for i=1, MAX_GUILDBANK_SLOTS_PER_TAB do
		index = mod(i, NUM_SLOTS_PER_GUILDBANK_GROUP);
		if ( index == 0 ) then
			index = NUM_SLOTS_PER_GUILDBANK_GROUP;
		end
		column = ceil((i-0.5)/NUM_SLOTS_PER_GUILDBANK_GROUP);
		button = self.Columns[column].Buttons[index];
		button:SetID(i);
	end
	self.mode = "bank";
	self.maxTabWidth = 128;
	self:UpdateTabs();
	self:UpdateTabard();
	self.TopTileStreaks:Hide();
	self.Bg:Hide();
	self.TabIndicators:SetUpTabs(self.BankTabs);

	ScrollUtil.InitScrollingMessageFrameWithScrollBar(self.Log.MessageFrame, self.Log.ScrollBar);
	self:RegisterForTransitions();
end

function GuildBankFrameMixin:OnEvent(event, ...)
	if ( not self:IsVisible() ) then
		return;
	end
	if ( event == "GUILDBANKBAGSLOTS_CHANGED" or event =="GUILDBANK_ITEM_LOCK_CHANGED" ) then
		self:UpdateTabs();
		self:Update();
	elseif ( event == "GUILDBANK_UPDATE_TABS" or event == "GUILD_ROSTER_UPDATE" ) then
		local tab = GetCurrentGuildBankTab();
		if ( event == "GUILD_ROSTER_UPDATE" and not select(1, ...) and self.noViewableTabs and self.mode == "bank" ) then
			-- if rank changed while at the bank tab and not having any viewable tabs, query for new item data 
			QueryGuildBankTab(tab);
		end
		
		self:SelectAvailableTab();
		
		if ( self.BuyInfo:IsShown() ) then
			self:UpdateTabBuyingInfo();
		end
		local _, _, canView, canDeposit, numWithdrawals = GetGuildBankTabInfo(tab);
		if ( canView and CanEditGuildTabInfo(GetCurrentGuildBankTab(tab)) ) then
			self.Info.SaveButton:Show();
		else
			self.Info.SaveButton:Hide();
		end
	elseif ( event == "GUILDBANKLOG_UPDATE" ) then
		if ( self.mode == "log" ) then
			GuildBankFrame_UpdateLog();
		elseif ( self.mode == "moneylog") then
			GuildBankFrame_UpdateMoneyLog();
		end
	elseif ( event == "GUILDTABARD_UPDATE" ) then
		self:UpdateTabard();
	elseif ( event == "GUILDBANK_UPDATE_MONEY" or event == "GUILDBANK_UPDATE_WITHDRAWMONEY" ) then
		self:UpdateWithdrawMoney();

		if ( self.BuyInfo:IsShown() ) then
			self:UpdateTabBuyingInfo();
		end
	elseif ( event == "GUILDBANK_UPDATE_TEXT" ) then
		self:UpdateTabInfo(...);
	elseif ( event == "GUILDBANK_TEXT_CHANGED" ) then
		local arg1 = ...;
		if ( GetCurrentGuildBankTab() == tonumber(arg1) ) then
			QueryGuildBankText(arg1);
		end
	elseif ( event == "INVENTORY_SEARCH_UPDATE" ) then	
		self:UpdateFiltered();
	end
end

function GuildBankFrameMixin:SelectAvailableTab()
	-- If the selected tab is notViewable then select the next available one
	if ( self:IsTabViewable(GetCurrentGuildBankTab()) ) then
		self:UpdateTabs();
		self:Update();
	else
		if ( self.nextAvailableTab ) then
			self.BankTabs[self.nextAvailableTab]:OnClick("LeftButton");
		else
			self:UpdateTabs();
			self:Update();
		end
	end
end

function GuildBankFrameMixin:OnShow()
	--always start on bank screen
	self.mode = "bank";
	QueryGuildBankTab(GetCurrentGuildBankTab());

	self:UpdateTabard();
	self:SelectAvailableTab();
	PlaySound(SOUNDKIT.GUILD_VAULT_OPEN);
	ItemButtonUtil.TriggerEvent(ItemButtonUtil.Event.ItemContextChanged);

	local tabNames =
	{
		GUILD_BANK,
		GUILD_BANK_LOG,
		GUILD_BANK_MONEY_LOG,
		GUILD_BANK_TAB_INFO,
	};
	local function IsSelected(id)
		if id == 1 then
			return self.mode == "bank";
		elseif id == 2 then
			return self.mode == "log";
		elseif id == 3 then
			return self.mode == "moneylog";
		else
			return self.mode == "tabinfo";
		end
	end
	local function Select(id)
		local messageFrame = self.Log.MessageFrame;
		if ( id == 1 ) then
			--Bank
			self.mode = "bank";
			QueryGuildBankTab(GetCurrentGuildBankTab());
		elseif ( id == 2 ) then
			--Log
			messageFrame:Clear();
			self.mode = "log";
			QueryGuildBankLog(GetCurrentGuildBankTab());
		elseif ( id == 3 ) then
			--Money log
			messageFrame:Clear();
			self.mode = "moneylog";
			QueryGuildBankLog(MAX_GUILDBANK_TABS + 1);
		else
			--Tab Info
			self.mode = "tabinfo";
			QueryGuildBankText(GetCurrentGuildBankTab());
		end
		--Call this to gray out tabs or activate them
		self:UpdateTabs();
		self:Update();
		PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB);
	end

	self.tabDropdown:SetupMenu(function(dropdown, rootDescription)
		for k,v in ipairs(tabNames) do
			rootDescription:CreateRadio(v, IsSelected, Select, k);
		end
	end);

	self.packWasOpen = IsAnyBagOpen();
	if not self.packWasOpen then
		OpenBackpack();
	end
end

function GuildBankFrameMixin:OnHide()
	GuildBankPopupFrame:Hide();
	StaticPopup_Hide("GUILDBANK_WITHDRAW");
	StaticPopup_Hide("GUILDBANK_DEPOSIT");
	StaticPopup_Hide("CONFIRM_BUY_GUILDBANK_TAB");
	CloseGuildBankFrame();
	PlaySound(SOUNDKIT.GUILD_VAULT_CLOSE);
	ItemButtonUtil.TriggerEvent(ItemButtonUtil.Event.ItemContextChanged);

	if self.iconDataProvider ~= nil then
		self.iconDataProvider:Release();
		self.iconDataProvider = nil;
	end

	if not self.packWasOpen then
		CloseBackpack();
	end
end

function GuildBankFrameMixin:RefreshIconList()
	if self.iconDataProvider == nil then
		self.iconDataProvider = CreateAndInitFromMixin(IconDataProviderMixin, IconDataProviderExtraType.None);
	end

	return self.iconDataProvider;
end

function GuildBankFrameMixin:Update()
	-- Figure out which mode you're in and which tab is selected
	if ( self.mode == "bank" ) then
		-- Determine whether its the buy tab or not
		self.Log:Hide();
		self.Info:Hide();
		local tab = GetCurrentGuildBankTab();
		if ( self.noViewableTabs ) then
			self:HideColumns();
			self.BuyInfo:Hide();
			self.ErrorMessage:SetText(NO_VIEWABLE_GUILDBANK_TABS);
			self.ErrorMessage:Show();
		elseif ( tab > GetNumGuildBankTabs() ) then
			if ( IsGuildLeader() ) then
				--Show buy screen
				self:HideColumns();
				self.BuyInfo:Show();
				self.ErrorMessage:Hide();
			else
				self:HideColumns();
				self.BuyInfo:Hide();
				self.ErrorMessage:SetText(NO_GUILDBANK_TABS);
				self.ErrorMessage:Show();
			end
		else
			local _, _, _, canDeposit, numWithdrawals = GetGuildBankTabInfo(tab);
			if ( not canDeposit and numWithdrawals == 0 ) then
				self:DesaturateColumns(true);
			else
				self:DesaturateColumns(false);
			end
			self:ShowColumns()
			self.BuyInfo:Hide();
			self.ErrorMessage:Hide();
		end

		-- Update the tab items		
		local button, index, column;
		local texture, itemCount, locked, isFiltered, quality;
		for i=1, MAX_GUILDBANK_SLOTS_PER_TAB do
			index = mod(i, NUM_SLOTS_PER_GUILDBANK_GROUP);
			if ( index == 0 ) then
				index = NUM_SLOTS_PER_GUILDBANK_GROUP;
			end
			column = ceil((i-0.5)/NUM_SLOTS_PER_GUILDBANK_GROUP);
			button = self.Columns[column].Buttons[index];
			button:SetID(i);
			texture, itemCount, locked, isFiltered, quality = GetGuildBankItemInfo(tab, i);
			SetItemButtonTexture(button, texture);
			SetItemButtonCount(button, itemCount);
			SetItemButtonDesaturated(button, locked);
			
			button:SetMatchesSearch(not isFiltered);

			SetItemButtonQuality(button, quality, GetGuildBankItemLink(tab, i));
		end
		MoneyFrame_Update("GuildBankMoneyFrame", GetGuildBankMoney());
		if ( CanWithdrawGuildBankMoney() ) then
			self.WithdrawButton:Enable();
		else
			self.WithdrawButton:Disable();
		end
	elseif ( self.mode == "log" or self.mode == "moneylog" ) then
		self:HideColumns();
		self.BuyInfo:Hide();
		self.Info:Hide();
		if ( self.noViewableTabs and self.mode == "log" ) then
			self.ErrorMessage:SetText(NO_VIEWABLE_GUILDBANK_LOGS);
			self.ErrorMessage:Show();
			self.Log:Hide();
		else
			self.ErrorMessage:Hide();
			self.Log:Show();
		end
	elseif ( self.mode == "tabinfo" ) then
		self:HideColumns();
		self.ErrorMessage:Hide();
		self.BuyInfo:Hide();
		self.Log:Hide();
		self.Info:Show();
	end
	--Update remaining money
	self:UpdateWithdrawMoney();
end

function GuildBankFrameMixin:UpdateFiltered()
	-- Figure out which mode you're in and which tab is selected
	if ( self.mode == "bank" ) then
		-- Update the tab items
		local tab = GetCurrentGuildBankTab();
		local index, button, column, isFiltered;
		for i=1, MAX_GUILDBANK_SLOTS_PER_TAB do
			index = mod(i, NUM_SLOTS_PER_GUILDBANK_GROUP);
			if ( index == 0 ) then
				index = NUM_SLOTS_PER_GUILDBANK_GROUP;
			end
			column = ceil((i-0.5)/NUM_SLOTS_PER_GUILDBANK_GROUP);
			button = self.Columns[column].Buttons[index];
			isFiltered = ( select(4, GetGuildBankItemInfo(tab, i)) );
			
			button:SetMatchesSearch(not isFiltered);
		end
	end
end

function GuildBankFrameMixin:UpdateTabBuyingInfo()
	local tabCost = GetGuildBankTabCost();
	local numTabs = GetNumGuildBankTabs();
	self.BuyInfo.PurchasedText:SetText(format(NUM_GUILDBANK_TABS_PURCHASED, numTabs, MAX_BUY_GUILDBANK_TABS));
	if ( not tabCost ) then
		-- You've bought all the tabs
		self.BankTabs[1]:OnClick("LeftButton");
	else
		if GetGuildBankMoney() >= tabCost then
			SetMoneyFrameColor("GuildBankFrameTabCostMoneyFrame", "white");
			self.BuyInfo.PurchaseButton:Enable();
		else
			SetMoneyFrameColor("GuildBankFrameTabCostMoneyFrame", "red");
			self.BuyInfo.PurchaseButton:Disable();
		end
		self.BankTabs[numTabs+1]:OnClick("LeftButton");
		MoneyFrame_Update("GuildBankFrameTabCostMoneyFrame", tabCost);
	end
end

function GuildBankFrameMixin:UpdateTabs()
	local tab, iconTexture, tabButton;
	local name, icon, isViewable, canDeposit, numWithdrawals, remainingWithdrawals;
	local numTabs = GetNumGuildBankTabs();
	local currentTab = GetCurrentGuildBankTab();
	local unviewableCount = 0;
	local disableAll = nil;
	local updateAgain = nil;
	local isLocked, titleText;
	local withdrawalText, withdrawalStackCount;
	-- Set buyable tab
	local tabToBuyIndex;
	if ( numTabs < MAX_BUY_GUILDBANK_TABS ) then
		tabToBuyIndex = numTabs + 1;
	end
	-- Disable and gray out all tabs if in the moneyLog since the tab is irrelevant
	if ( self.mode == "moneylog" ) then
		disableAll = 1;
	end
	for i=1, MAX_GUILDBANK_TABS do
		tab = self.BankTabs[i];
		tabButton = tab.Button;
		name, icon, isViewable, canDeposit, numWithdrawals, remainingWithdrawals = GetGuildBankTabInfo(i);
		iconTexture = tabButton.IconTexture;
		if ( not name or name == "" ) then
			name = format(GUILDBANK_TAB_NUMBER, i);
		end
		if ( i == tabToBuyIndex and IsGuildLeader() ) then
			iconTexture:SetTexture("Interface\\GuildBankFrame\\UI-GuildBankFrame-NewTab");
			tabButton.tooltip = BUY_GUILDBANK_TAB;
			tab:Show();
			
			if ( disableAll or self.mode == "log" or self.mode == "tabinfo" ) then
				tabButton:SetChecked(false);
				iconTexture:SetDesaturation(1);
				tabButton:SetButtonState("NORMAL");
				tabButton:Disable();
				if ( self.mode == "log" and i == currentTab and numTabs > 0 ) then
					SetCurrentGuildBankTab(1);
					updateAgain = 1;
				end
			else
				if ( i == currentTab ) then
					tabButton:SetChecked(true);
					tabButton:Disable();
					iconTexture:SetDesaturation(0);
					titleText = BUY_GUILDBANK_TAB;
				else
					tabButton:SetChecked(false);
					tabButton:Enable();
					iconTexture:SetDesaturation(0);
				end
			end
		elseif ( i > numTabs ) then
			tab:Hide();
		else
			iconTexture:SetTexture(icon);
			tab:Show();
			if ( isViewable ) then
				tabButton.tooltip = name;
				if ( i == currentTab ) then
					if ( disableAll ) then
						tabButton:SetChecked(false);
					else
						tabButton:SetChecked(true);
						tabButton:Enable();
					end
					withdrawalText = name;
					titleText =  name;
				else
					tabButton:SetChecked(false);
					tabButton:Enable();
				end
				if ( disableAll ) then
					tabButton:Disable();
					iconTexture:SetDesaturation(1);
				else
					iconTexture:SetDesaturation(0);
				end
			else
				unviewableCount = unviewableCount+1;
				tabButton:Disable();
				iconTexture:SetDesaturation(1);
				tabButton:SetChecked(false);
			end
			
		end
		if ( unviewableCount == numTabs and not IsGuildLeader() ) then
			-- Can't view any tabs so hide everything
			self.noViewableTabs = 1;
		else
			self.noViewableTabs = nil;
		end
		if ( updateAgain ) then
			self:UpdateTabs();
		end
	end
	local finalWidth = 25;
	for i=1, #self.BankTabs do
		if self.BankTabs[i]:IsShown() then
			finalWidth = finalWidth + self.BankTabs[i]:GetWidth();
		end
	end
	self.BankTabs[1]:ClearAllPoints();
	self.BankTabs[1]:SetPoint("BOTTOMLEFT", self.TabTitleBG, "TOPRIGHT", -finalWidth, -6);

	-- Set Title
	if ( self.mode == "moneylog" ) then
		titleText = GUILD_BANK_MONEY_LOG;
		withdrawalText = nil;
	elseif ( self.mode == "log" ) then
		if ( titleText ) then
			titleText = format(GUILDBANK_LOG_TITLE_FORMAT, titleText);
		end
	elseif ( self.mode == "tabinfo" ) then
		withdrawalText = nil;
		if ( titleText ) then
			titleText = format(GUILDBANK_INFO_TITLE_FORMAT, titleText);
		end
	end
	-- Get selected tab info
	name, icon, isViewable, canDeposit, numWithdrawals, remainingWithdrawals = GetGuildBankTabInfo(currentTab);
	if ( titleText and (self.mode ~= "moneylog" and titleText ~= BUY_GUILDBANK_TAB) ) then
		local access;
		if ( not canDeposit and numWithdrawals == 0 ) then
			access = GUILDBANK_TAB_LOCKED;
		elseif ( not canDeposit ) then
			access = GUILDBANK_TAB_WITHDRAW_ONLY;
		elseif ( numWithdrawals == 0 ) then
			access = GUILDBANK_TAB_DEPOSIT_ONLY;
		else
			access = GUILDBANK_TAB_FULL_ACCESS;
		end
		titleText = titleText.."  "..access;
	end
	if ( titleText ) then
		self.TabTitle:SetText(titleText);
		self.TabTitleBG:SetWidth(self.TabTitle:GetWidth()+20);

		self.TabTitle:Show();
		self.TabTitleBG:Show();
		self.TabTitleBGLeft:Show();
		self.TabTitleBGRight:Show();
	else
		self.TabTitle:Hide();
		self.TabTitleBG:Hide();
		self.TabTitleBGLeft:Hide();
		self.TabTitleBGRight:Hide();
	end
	if ( withdrawalText ) then
		local stackString;
		if ( remainingWithdrawals > 0 ) then
			stackString = format(STACKS, remainingWithdrawals);
		elseif ( remainingWithdrawals == 0 ) then
			stackString = NONE;
		else
			stackString = UNLIMITED;
		end
		self.LimitLabel:SetText(format(GUILDBANK_REMAINING_MONEY, withdrawalText, stackString));
		self.TabLimitBG:SetWidth(self.LimitLabel:GetWidth()+20);

		self.LimitLabel:Show();
		self.TabLimitBG:Show();
		self.TabLimitBGLeft:Show();
		self.TabLimitBGRight:Show();
	else
		self.LimitLabel:Hide();
		self.TabLimitBG:Hide();
		self.TabLimitBGLeft:Hide();
		self.TabLimitBGRight:Hide();
	end
end

function GuildBankFrameMixin:HideColumns()
	if ( not self.Columns[1]:IsShown() ) then
		return;
	end
	for i=1, NUM_GUILDBANK_COLUMNS do
		self.Columns[i]:Hide();
	end
end

function GuildBankFrameMixin:ShowColumns()
	if ( self.Columns[1]:IsShown() ) then
		return;
	end
	for i=1, NUM_GUILDBANK_COLUMNS do
		self.Columns[i]:Show();
	end
end

function GuildBankFrameMixin:DesaturateColumns(isDesaturated)
	for i=1, NUM_GUILDBANK_COLUMNS do
		self.Columns[i].Background:SetDesaturation(isDesaturated and 1 or 0);
	end
end

function GuildBankFrameMixin:UpdateWithdrawMoney()
	local withdrawLimit = GetGuildBankWithdrawMoney();
	if ( withdrawLimit >= 0 ) then
		local amount;
		if ( (not CanGuildBankRepair() and not CanWithdrawGuildBankMoney()) or (CanGuildBankRepair() and not CanWithdrawGuildBankMoney()) ) then
			amount = 0;
		else
			amount = GetGuildBankMoney();
		end
		withdrawLimit = min(withdrawLimit, amount);
		if ( withdrawLimit == 0 ) then
			self.WithdrawButton:Disable();
		else
			self.WithdrawButton:Enable();
		end
		MoneyFrame_Update("GuildBankWithdrawMoneyFrame", withdrawLimit);
		self.MoneyFrameBG.UnlimitedLabel:Hide();
		self.WithdrawMoneyFrame:Show();
	else
		self.MoneyFrameBG.UnlimitedLabel:Show();
		self.WithdrawMoneyFrame:Hide();
	end
end

function GuildBankFrameMixin:UpdateTabard()
	--Set the tabard images
	local tabardBackgroundUpper, tabardBackgroundLower, tabardEmblemUpper, tabardEmblemLower, tabardBorderUpper, tabardBorderLower = GetGuildTabardFiles();
	if ( not tabardEmblemUpper ) then
		tabardBackgroundUpper = 180159; --"Textures\\GuildEmblems\\Background_49_TU_U";
		tabardBackgroundLower = 180158; --"Textures\\GuildEmblems\\Background_49_TL_U";
	end
	self.Emblem.BackgroundUL:SetTexture(tabardBackgroundUpper);
	self.Emblem.BackgroundUR:SetTexture(tabardBackgroundUpper);
	self.Emblem.BackgroundBL:SetTexture(tabardBackgroundLower);
	self.Emblem.BackgroundBR:SetTexture(tabardBackgroundLower);

	self.Emblem.UL:SetTexture(tabardEmblemUpper);
	self.Emblem.UR:SetTexture(tabardEmblemUpper);
	self.Emblem.BL:SetTexture(tabardEmblemLower);
	self.Emblem.BR:SetTexture(tabardEmblemLower);

	self.Emblem.BorderUL:SetTexture(tabardBorderUpper);
	self.Emblem.BorderUR:SetTexture(tabardBorderUpper);
	self.Emblem.BorderBL:SetTexture(tabardBorderLower);
	self.Emblem.BorderBR:SetTexture(tabardBorderLower);
end

function GuildBankFrameMixin:UpdateTabInfo(tab)
	local text = GetGuildBankText(tab);
	local editBox = self.Info.ScrollFrame.EditBox;
	if ( text ) then
		editBox.text = text;
		editBox:SetText(text);
	else
		editBox:SetText("");
	end
end

function GuildBankFrameMixin:IsTabViewable(tab)
	self.nextAvailableTab = nil;
	local view = false;
	for i=1, MAX_GUILDBANK_TABS do
		local _, _, isViewable = GetGuildBankTabInfo(i);
		if ( isViewable ) then
			if ( not self.nextAvailableTab ) then
				self.nextAvailableTab = i;
			end
			if ( i == tab ) then
				view = true;
			end
		end
	end
	return view;
end

local function IsItemInSlot()
	local button = SmartNavigation:GetCurrentButton();
	if button == nil then
		return false;
	end

	local texture, count, locked = GetGuildBankItemInfo(GetCurrentGuildBankTab(), button:GetID());
	if ( not locked and count and count > 0) then
		return true;
	end
	return false;
end

local function IsBankVisible()
	local numTabs = GetNumGuildBankTabs();
	local currentTab = GetCurrentGuildBankTab();
	local tabToBuyIndex;
	if ( numTabs < MAX_BUY_GUILDBANK_TABS ) then
		tabToBuyIndex = numTabs + 1;
	end

	return GuildBankFrame.mode == "bank" and currentTab ~= tabToBuyIndex;
end

local function GamepadIsSplittable(button)
	if button == nil then
		return false;
	end

	local _, count, locked = GetGuildBankItemInfo(GetCurrentGuildBankTab(), button:GetID());
	if (not locked and count and count > 1) then
		return true;
	end
	return false;
end

local function GamepadSplitStack()
	GamepadMode.FrameControlsManager:UnsuspendAllFrames();
	local button = SmartNavigation:GetCurrentButton();
	if button == nil then
		return;
	end

	if ( not CursorHasItem() ) then
		local texture, count, locked = GetGuildBankItemInfo(GetCurrentGuildBankTab(), button:GetID());
		if ( not locked and count and count > 1) then
			button.SplitStack = function(button, split)
				SplitGuildBankItem(GetCurrentGuildBankTab(), button:GetID(), split);
			end
			StackSplitFrame:OpenStackSplitFrame(count, button, "BOTTOMLEFT", "TOPLEFT");
		end
	end
end

local function GamepadTransfer()
	GamepadMode.FrameControlsManager:UnsuspendAllFrames();
	local button = SmartNavigation:GetCurrentButton();
	if button == nil then
		return;
	end
	AutoStoreGuildBankItem(GetCurrentGuildBankTab(), button:GetID());
end

function GuildBankFrameMixin:FocusGamepad()
	self.TabIndicators:Show();
	self.gamepadFooter:ShowAndActivateBindings();

	if self.currentTabIndex then
		self.TabIndicators:SetCurrentIndex(self.currentTabIndex);
		self.TabIndicators:UpdateTabIndicators();
		self.currentTabIndex = nil;
	end
end

function GuildBankFrameMixin:UnfocusGamepad()
	self.currentTabIndex = self.TabIndicators.currentIndex;
	self.TabIndicators:Hide();
	self.gamepadFooter:HideAndDeactivateBindings();
end

function GuildBankFrameMixin:SetUpGamepad()
	self.bankBindings = {};

	self.bankBindings.dropdownIcon = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_MENU_RIGHT, function() SmartNavigation:TrySelectButton(self.tabDropdown); end, nil);
	self.bankBindings.dropdownIcon:SetCustomPromptFrame(self.dropdownIcon);

	self.bankBindings.searchIcon = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_MENU_LEFT, function() SmartNavigation:TrySelectButton(GuildItemSearchBox); end, nil);
	self.bankBindings.searchIcon:SetCustomPromptFrame(self.searchIcon);

	self.bankBindings.pickUp = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_BOTTOM, GenerateFlatClosure(SmartNavigation.Click, SmartNavigation), ACTION_LABEL_SELECT);
	self.bankBindings.pickUp:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);

	self.bankBindings.retrieve = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_LEFT, GamepadTransfer, TRANSFER);
	self.bankBindings.retrieve:AddCondition(IsItemInSlot);
	self.bankBindings.retrieve:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);

	self.bankBindings.more = GamepadSharedUtility.CreateMoreActionsPromptedBinding(GAMEPAD_FACE_TOP);
	self.bankBindings.more:AddCondition(IsItemInSlot);
	self.bankBindings.more:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	self.bankBindings.more:AddMoreActionsEntry(CONTEXT_ACTION_LABEL_SPLIT_ITEM_STACK, GamepadSplitStack, GamepadIsSplittable);

	self.gamepadFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self, "GuildBankFooter");
	for k,v in pairs(self.bankBindings) do
		self.gamepadFooter:AddPromptedBinding(v);
	end

	self.gamepadFooter:AddPromptedBinding(backpack);
	self.gamepadFooter:AddStandardBackPrompt();
	self.gamepadFooter:Finalize();
end

function GuildBankFrameMixin:InitializeGamepad()
	-- hide close button
	self.CloseButton:Hide();
	self.TopRightCorner:SetAtlas("UI-Frame-TopLeftCornerNoPortrait");
	self.TopRightCorner:SetTexCoord(1, 0, 0, 1);
	self.TitleBg:ClearAllPoints();
	self.TitleBg:SetPoint("TOPLEFT", self, 2, -1);
	self.TitleBg:SetPoint("TOPRIGHT", self, -2, -1);
	-- finished hiding close button (consequence of close button framing being built into UI frame)
end

function GuildBankFrameMixin:UninitializeGamepad()
	self.CloseButton:Show();
	self.TopRightCorner:SetAtlas("UI-Frame-TopCornerRight");
	self.TopRightCorner:SetTexCoord(0, 1, 0, 1);
	self.TitleBg:ClearAllPoints();
	self.TitleBg:SetPoint("TOPLEFT", self, 2, -1);
	self.TitleBg:SetPoint("TOPRIGHT", self, -25, -1);
end

function GuildBankFrameMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetUpGamepad, self));
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitializeGamepad, self));
	InputUtil.RegisterGamepadUninit(self, GenerateClosure(self.UninitializeGamepad, self));
end

GuildBankTabButtonMixin = {};

function GuildBankTabButtonMixin:OnLoad()
	self:RegisterEvent("INVENTORY_SEARCH_UPDATE");
end

function GuildBankTabButtonMixin:OnEvent(event, ...)
	if ( event == "INVENTORY_SEARCH_UPDATE" ) then
		self:UpdateFiltered();
	end
end

function GuildBankTabButtonMixin:OnClick(button, down)
	local currentTab = self:GetParent():GetID();
	if ( GetCurrentGuildBankTab() ~= currentTab or button == "RightButton" ) then
		PlaySound(SOUNDKIT.GUILD_BANK_OPEN_BAG);
	end
	self:GetParent():OnClick(button);
end

function GuildBankTabButtonMixin:OnEnter()
	GameTooltip:SetOwner(self, "ANCHOR_LEFT");
	GameTooltip:SetText(self.tooltip, nil, nil, nil, nil, true);
end

function GuildBankTabButtonMixin:OnLeave()
	GameTooltip:Hide();
end

function GuildBankTabButtonMixin:UpdateFiltered()
	if ( self:IsVisible() ) then
		local filtered = ( select(7, GetGuildBankTabInfo(self:GetParent():GetID())) );
		if ( filtered ) then
			self.SearchOverlay:Show();
	else
			self.SearchOverlay:Hide();
		end
	end
end


GuildBankFrameTabMixin = {};

function GuildBankFrameTabMixin:OnClick(button, down)
	local id = self:GetID();
	local guildBankFrame = self:GetParent();
	local messageFrame = guildBankFrame.Log.MessageFrame;
	PanelTemplates_SetTab(guildBankFrame, id);
	if ( id == 1 ) then
		--Bank
		guildBankFrame.mode = "bank";
		QueryGuildBankTab(GetCurrentGuildBankTab());
	elseif ( id == 2 ) then
		--Log
		messageFrame:Clear();
		guildBankFrame.mode = "log";
		QueryGuildBankLog(GetCurrentGuildBankTab());
	elseif ( id == 3 ) then
		--Money log
		messageFrame:Clear();
		guildBankFrame.mode = "moneylog";
		QueryGuildBankLog(MAX_GUILDBANK_TABS + 1);
	else
		--Tab Info
		guildBankFrame.mode = "tabinfo";
		QueryGuildBankText(GetCurrentGuildBankTab());
	end
	--Call this to gray out tabs or activate them
	guildBankFrame:UpdateTabs();
	guildBankFrame:Update();
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB);
end


GuildBankTabMixin = {};

function GuildBankTabMixin:Click()
	self:OnClick("Left Button");
end

function GuildBankTabMixin:OnClick(button, down)
	local oldTab = GetCurrentGuildBankTab();
	local guildBankFrame = self:GetParent();
	local currentTab = self:GetID();
	if ( guildBankFrame.Info:IsShown() ) then
		guildBankFrame.Info.SaveButton:Click();
	end
	SetCurrentGuildBankTab(currentTab);
	guildBankFrame:UpdateTabs();
	if ( CanEditGuildBankTabInfo() and button == "RightButton" and currentTab ~= (GetNumGuildBankTabs() + 1) ) then
		GuildBankPopupFrame.mode = IconSelectorPopupFrameModes.Edit;
		GuildBankPopupFrame:Show();
	end
	guildBankFrame:Update();
	if ( guildBankFrame.Log:IsShown() ) then
		if ( guildBankFrame.mode == "log" ) then
			QueryGuildBankTab(currentTab);	--Need this to get the number of withdrawals left for this tab
			QueryGuildBankLog(currentTab);
			GuildBankFrame_UpdateLog();
		else
			QueryGuildBankLog(MAX_GUILDBANK_TABS + 1);
			GuildBankFrame_UpdateMoneyLog();
		end
	elseif ( guildBankFrame.Info:IsShown() ) then
		QueryGuildBankText(currentTab);
	else
		QueryGuildBankTab(currentTab);
	end
	if currentTab ~= oldTab then
		RunNextFrame(function()
			if guildBankFrame:IsShown() then
				SmartNavigation:SelectFirstButton();
			end
		end);
	end
end


GuildBankFrameDepositButtonMixin = {};

function GuildBankFrameDepositButtonMixin:OnClick(button, down)
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION);
	StaticPopup_Hide("GUILDBANK_WITHDRAW");
	if ( StaticPopup_Visible("GUILDBANK_DEPOSIT") ) then
		StaticPopup_Hide("GUILDBANK_DEPOSIT");
	else
		StaticPopup_Show("GUILDBANK_DEPOSIT");
	end
end


GuildBankFrameWithdrawButtonMixin = {};

function GuildBankFrameWithdrawButtonMixin:OnClick(button, down)
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION);
	StaticPopup_Hide("GUILDBANK_DEPOSIT");
	if ( StaticPopup_Visible("GUILDBANK_WITHDRAW") ) then
		StaticPopup_Hide("GUILDBANK_WITHDRAW");
	else
		StaticPopup_Show("GUILDBANK_WITHDRAW");
	end
end


GuildBankItemButtonMixin = {};

function GuildBankItemButtonMixin:OnLoad()
	self:RegisterForClicks("LeftButtonUp", "RightButtonUp");
	self:RegisterForDrag("LeftButton");
	self.SplitStack = function(button, split)
		SplitGuildBankItem(GetCurrentGuildBankTab(), button:GetID(), split);
	end
	self.UpdateTooltip = self.OnEnter;
end

function GuildBankItemButtonMixin:OnClick(button)
	if ( HandleModifiedItemClick(GetGuildBankItemLink(GetCurrentGuildBankTab(), self:GetID())) ) then
		return;
	end
	if ( IsModifiedClick("SPLITSTACK") ) then
		if ( not CursorHasItem() ) then
			local texture, count, locked = GetGuildBankItemInfo(GetCurrentGuildBankTab(), self:GetID());
			if ( not locked and count and count > 1) then
				StackSplitFrame:OpenStackSplitFrame(count, self, "BOTTOMLEFT", "TOPLEFT");
			end
		end
		return;
	end
	local type, money = GetCursorInfo();
	if ( type == "money" ) then
		DepositGuildBankMoney(money);
		ClearCursor();
	elseif ( type == "guildbankmoney" ) then
		DropCursorMoney();
		ClearCursor();
	else
		if ( button == "RightButton" ) then
			AutoStoreGuildBankItem(GetCurrentGuildBankTab(), self:GetID());
			self:OnLeave();
		else
			PickupGuildBankItem(GetCurrentGuildBankTab(), self:GetID());
		end
	end
end

function GuildBankItemButtonMixin:OnEnter()
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	GameTooltip:SetGuildBankItem(GetCurrentGuildBankTab(), self:GetID());
end

function GuildBankItemButtonMixin:OnLeave()
	self.updateTooltipTimer = nil;
	GameTooltip_Hide();
	ResetCursor();
end

function GuildBankItemButtonMixin:OnHide()
	if ( self.hasStackSplit and (self.hasStackSplit == 1) ) then
		StackSplitFrame:Hide();
	end
end

function GuildBankItemButtonMixin:OnDragStart()
	PickupGuildBankItem(GetCurrentGuildBankTab(), self:GetID());
end

function GuildBankItemButtonMixin:OnReceiveDrag()
	PickupGuildBankItem(GetCurrentGuildBankTab(), self:GetID());
end

function GuildBankItemButtonMixin:OnEvent()
	if ( GameTooltip:IsOwned(self) ) then
		self:OnEnter();
	end
end

function GuildBankFrame_UpdateLog()
	local tab = GetCurrentGuildBankTab();
	local numTransactions = GetNumGuildBankTransactions(tab);
	local type, name, itemLink, count, tab1, tab2, year, month, day, hour;

	local msg;
	GuildBankMessageFrame:Clear();
	for i=1, numTransactions, 1 do
		type, name, itemLink, count, tab1, tab2, year, month, day, hour = GetGuildBankTransaction(tab, i);
		if ( not name ) then
			name = UNKNOWN;
		end
		name = NORMAL_FONT_COLOR_CODE..name..FONT_COLOR_CODE_CLOSE;
		if ( type == "deposit" ) then
			msg = format(GUILDBANK_DEPOSIT_FORMAT, name, itemLink);
			if ( count > 1 ) then
				msg = msg..format(GUILDBANK_LOG_QUANTITY, count);
			end
		elseif ( type == "withdraw" ) then
			msg = format(GUILDBANK_WITHDRAW_FORMAT, name, itemLink);
			if ( count > 1 ) then
				msg = msg..format(GUILDBANK_LOG_QUANTITY, count);
			end
		elseif ( type == "move" ) then
			msg = format(GUILDBANK_MOVE_FORMAT, name, itemLink, count, GetGuildBankTabInfo(tab1), GetGuildBankTabInfo(tab2));
		end
		if ( msg ) then
			GuildBankMessageFrame:AddMessage( msg..GUILD_BANK_LOG_TIME:format(TimeUtil.GetRecentTimeDate(year, month, day, hour)) );
		end
	end
end

function GuildBankFrame_UpdateMoneyLog()
	GuildBankMessageFrame:Clear();

	for i = 1, GetNumGuildBankMoneyTransactions() do
		local type, name, amount, year, month, day, hour = GetGuildBankMoneyTransaction(i);

		amount = amount or 0;
		name = name or UNKNOWN;

		name = NORMAL_FONT_COLOR_CODE..name..FONT_COLOR_CODE_CLOSE;
		local money = GetDenominationsFromCopper(amount);

		local msg;
		if ( type == "deposit" ) then
			msg = GUILDBANK_DEPOSIT_MONEY_FORMAT:format(name, money);
		elseif ( type == "withdraw" ) then
			msg = GUILDBANK_WITHDRAW_MONEY_FORMAT:format(name, money);
		elseif ( type == "repair" ) then
			msg = GUILDBANK_REPAIR_MONEY_FORMAT:format(name, money);
		elseif ( type == "withdrawForTab" ) then
			msg = GUILDBANK_WITHDRAWFORTAB_MONEY_FORMAT:format(name, money);
		elseif ( type == "buyTab" ) then
			if ( amount > 0 ) then
				msg = GUILDBANK_BUYTAB_MONEY_FORMAT:format(name, money);
			else
				msg = GUILDBANK_UNLOCKTAB_FORMAT:format(name);
			end
		elseif ( type == "depositSummary" ) then
			msg = GUILDBANK_AWARD_MONEY_SUMMARY_FORMAT:format(money);
		elseif ( type == "buyRename" ) then
			msg = GUILDBANK_GUILD_RENAME_PURCHASE:format(name, money);
		elseif ( type == "refundRename" ) then
			msg = GUILDBANK_GUILD_RENAME_REFUND:format(name, money);
		end

		if msg then
			GuildBankMessageFrame:AddMessage(msg..GUILD_BANK_LOG_TIME:format(TimeUtil.GetRecentTimeDate(year, month, day, hour)) );
		end
	end
end

GuildBankPopupFrameMixin = {};

local GUILD_BANK_POPUP_FRAME_MINIMUM_PADDING = 40;
function GuildBankPopupFrameMixin:OnShow()
	IconSelectorPopupFrameTemplateMixin.OnShow(self);

	local rightPos = GuildBankFrame:GetRight();
	local space = GetScreenWidth() - rightPos;
	self:ClearAllPoints();
	if ( space < self:GetWidth() + GUILD_BANK_POPUP_FRAME_MINIMUM_PADDING ) then
		self:SetPoint("TOPRIGHT", GuildBankFrame, "TOPRIGHT", -10, -30);
	else
		self:SetPoint("TOPLEFT", GuildBankFrame, "TOPRIGHT", 38, 9);
	end

	self.BorderBox.IconSelectorEditBox:SetFocus();

	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN);
	self.iconDataProvider = GuildBankFrame:RefreshIconList();
	self:SetIconFilter(IconSelectorPopupFrameIconFilterTypes.All);
	self:Update();
	self.BorderBox.IconSelectorEditBox:OnTextChanged();

	local function OnIconSelected(selectionIndex, icon)
		self.BorderBox.SelectedIconArea.SelectedIconButton:SetIconTexture(icon);

		-- Index is not yet set, but we know if an icon in IconSelector was selected it was in the list, so set directly.
		self.BorderBox.SelectedIconArea.SelectedIconText.SelectedIconDescription:SetText(ICON_SELECTION_CLICK);
		self.BorderBox.SelectedIconArea.SelectedIconText.SelectedIconDescription:SetFontObject(GameFontHighlightSmall);
	end
    self.IconSelector:SetSelectedCallback(OnIconSelected);
end

function GuildBankPopupFrameMixin:OnHide()
	IconSelectorPopupFrameTemplateMixin.OnHide(self);
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB);
end

function GuildBankPopupFrameMixin:Update()
	-- Guild bank tabs are unique from other icon selections because an initial name and texture are created for them, and all flows are 'edit' cases.
	local name, texture = GetGuildBankTabInfo(GetCurrentGuildBankTab());
	self.BorderBox.IconSelectorEditBox:SetText(name);
	self.BorderBox.IconSelectorEditBox:HighlightText();

	-- Initial state of guild bank tab
	if ( texture == "Interface\\Icons\\INV_Misc_QuestionMark" ) then
		local initialIndex = 1;
		self.IconSelector:SetSelectedIndex(initialIndex);
		self.BorderBox.SelectedIconArea.SelectedIconButton:SetIconTexture(self:GetIconByIndex(initialIndex));
	else
		self.IconSelector:SetSelectedIndex(self:GetIndexOfIcon(texture));
		self.BorderBox.SelectedIconArea.SelectedIconButton:SetIconTexture(texture);
	end

	local getSelection = GenerateClosure(self.iconDataProvider.GetIconByIndex, self.iconDataProvider);
	local getNumSelections = GenerateClosure(self.iconDataProvider.GetNumIcons, self.iconDataProvider);
	self.IconSelector:SetSelectionsDataProvider(getSelection, getNumSelections);
	self.IconSelector:ScrollToSelectedIndex();

	self:SetSelectedIconText();
end

function GuildBankPopupFrameMixin:CancelButton_OnClick()
	IconSelectorPopupFrameTemplateMixin.CancelButton_OnClick(self);
	PlaySound(SOUNDKIT.GS_TITLE_OPTION_OK);
end

function GuildBankPopupFrameMixin:OkayButton_OnClick()
	IconSelectorPopupFrameTemplateMixin.OkayButton_OnClick(self);

	PlaySound(SOUNDKIT.GS_TITLE_OPTION_OK);
	local iconTexture = self.BorderBox.SelectedIconArea.SelectedIconButton:GetIconTexture();
	local text = self.BorderBox.IconSelectorEditBox:GetText();
	local tab = GetCurrentGuildBankTab();

	text = string.gsub(text, "\"", "");
	if ( not text or text == "" ) then
		text = format(GUILDBANK_TAB_NUMBER, tab);
	end

	SetGuildBankTabInfo(tab, text, iconTexture);
end
