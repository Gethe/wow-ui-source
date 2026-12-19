local ACTIVE_EVENTS = {
	"PLAYER_LEAVING_WORLD",
	"PVP_MATCH_COMPLETE",
	"UPDATE_BATTLEFIELD_SCORE",
};

PVPMatchScoreboardMixin = {};

function PVPMatchScoreboardMixin:OnLoad()
	self:RegisterEvent("PLAYER_ENTERING_WORLD");
	self:RegisterEvent("PLAYER_JOINED_PVP_MATCH");

	self.ScrollBox = self.Content.ScrollBox;
	self.ScrollBar = self.Content.ScrollBar;
	self.ScrollCategories = self.Content.ScrollCategories;
	self.TabContainer = self.Content.TabContainer;
	self.TabGroup = self.TabContainer.TabGroup;
	self.Tab1 = self.TabGroup.Tab1;
	self.Tab2 = self.TabGroup.Tab2;
	self.Tab3 = self.TabGroup.Tab3;

	self.ScrollBox:SetEdgeFadeLength(45);

	self.Tab1:SetText(ALL);
	self.Tabs = {self.Tab1, self.Tab2, self.Tab3};
	PanelTemplates_SetNumTabs(self, #self.Tabs);
	for k, tab in pairs(self.Tabs) do
		tab:SetScript("OnClick", function() self:OnTabGroupClicked(tab) end);
	end
	PanelTemplates_SetTab(self, 1);

	self.tableBuilder = CreateTableBuilder();
	self.tableBuilder:SetHeaderContainer(self.ScrollCategories);

	PVPMatchUtil.InitScrollBox(self.ScrollBox, self.ScrollBar, self.tableBuilder);
	self:RegisterForTransitions();
end

function PVPMatchScoreboardMixin:Init()
	if self.isInitialized then
		return;
	end
	self.isInitialized = true;

	FrameUtil.RegisterFrameForEvents(self, ACTIVE_EVENTS);

	self:UpdateMapName();
	self:UpdateTabs();
	
	local isFactionalMatch = C_PvP.IsMatchFactional();
	ConstructPVPMatchTable(self.tableBuilder, not isFactionalMatch);
end

function PVPMatchScoreboardMixin:UpdateMapName()
	local mapName = GetRealZoneText();
	if not mapName or mapName == "" then
		mapName = GetZoneText();
	end
	self.HeaderContainer.Text:SetText(mapName or "");
end

function PVPMatchScoreboardMixin:UpdateTabs()
	if self.TabGroup:IsShown() then
		local teamInfos = { 
			C_PvP.GetTeamInfo(0),
			C_PvP.GetTeamInfo(1),
		};
		self.Tab2:SetText(PVP_TAB_FILTER_COUNTED:format(FACTION_ALLIANCE, teamInfos[2].size));
		self.Tab3:SetText(PVP_TAB_FILTER_COUNTED:format(FACTION_HORDE, teamInfos[1].size));
	end
end

function PVPMatchScoreboardMixin:ShutdownPrivate()
	FrameUtil.UnregisterFrameForEvents(self, ACTIVE_EVENTS);
	self.isInitialized = false;
	HideUIPanel(self);
end

function PVPMatchScoreboardMixin:OnEvent(event, ...)
	if event == "PLAYER_JOINED_PVP_MATCH" or (event == "PLAYER_ENTERING_WORLD" and (C_PvP.GetActiveMatchState() >= Enum.PvPMatchState.Engaged)) then
		self:Init();
	elseif event == "PLAYER_LEAVING_WORLD" or event == "PVP_MATCH_COMPLETE" then
		self:ShutdownPrivate();
	elseif event == "UPDATE_BATTLEFIELD_SCORE" then
		self:UpdateTable();
	end
end

function PVPMatchScoreboardMixin:OnUpdate()
	RequestBattlefieldScoreData();
end

function PVPMatchScoreboardMixin:UpdateTable()
	PVPMatchUtil.UpdateDataProvider(self.ScrollBox);

	self:UpdateTabs();
end

function PVPMatchScoreboardMixin:OnShow()
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB);
	self:UpdateMapName();
end

function PVPMatchScoreboardMixin:OnHide()
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE);
end

function PVPMatchScoreboardMixin:OnTabGroupClicked(tab)
	PanelTemplates_SetTab(self, tab:GetID());
	SetBattlefieldScoreFaction(tab.factionEnum);
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB);

	PVPMatchUtil.UpdateDataProvider(self.ScrollBox);

	self.ScrollBox:ScrollToBegin();
end

function PVPMatchScoreboardMixin:BeginShow()
	self:Init();
	ShowUIPanel(PVPMatchScoreboard);
end

function PVPMatchScoreboardMixin:SmartNavigationCloseHandler()
	self.ClosePanelButton:Click();
	return true;
end

function PVPMatchScoreboardMixin:FocusGamepad()
	self.frameFooter:ShowAndActivateBindings();
	self.Content.TabContainer.TabGroup.TabIndicators:Show();

	SmartNavigation:SetScrollFrameForFrame(self, self.ScrollBox);
	GamepadScrollBarHint:SetOwner(self.ScrollBar.Track.Thumb, "CENTER");
	GamepadScrollBarHint:Show();
end

function PVPMatchScoreboardMixin:UnfocusGamepad()
	self.frameFooter:HideAndDeactivateBindings();
	self.Content.TabContainer.TabGroup.TabIndicators:Hide();
end

function PVPMatchScoreboardMixin:SetupGamepad()
	self.Content.TabContainer.TabGroup.TabIndicators:SetUpTabs(self.Content.TabContainer.TabGroup.Tabs);

	self.frameFooter = GamepadSharedUtility.CreatePromptedBindingFooter(self, "PVPMatchScoreboardFooter");
	self.frameFooter:AddStandardBackPrompt();
	self.frameFooter:Finalize();
end

function PVPMatchScoreboardMixin:InitializeGamepad()
	self.ClosePanelButton:Hide();
	self.Content:ClearAllPoints();
	self.Content:SetPoint("TOPLEFT", self, "TOPLEFT", 8, -23);
	self.Content:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 5);
end

function PVPMatchScoreboardMixin:UninitializeGamepad()
	self.ClosePanelButton:Show();
	self.Content:ClearAllPoints();
	self.Content:SetPoint("TOPLEFT", self, "TOPLEFT", 8, -23);
	self.Content:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 55);
end

function PVPMatchScoreboardMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetupGamepad, self));
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitializeGamepad, self));
	InputUtil.RegisterGamepadUninit(self, GenerateClosure(self.UninitializeGamepad, self));
end
