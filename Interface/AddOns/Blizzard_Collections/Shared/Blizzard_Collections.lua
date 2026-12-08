COLLECTIONS_FANFARE_ICON = "Interface/Icons/Item_Shop_GiftBox01";

function CollectionsJournal_ClickTab(self)
	CollectionsJournal_SetTab(CollectionsJournal, self:GetID());
	PlaySound(SOUNDKIT.UI_TOYBOX_TABS);
end

function CollectionsJournal_SetTab(self, tab)
	CollectionsJournal_SetTab_Internal(self.TabContainer, tab);
	SetCVar("petJournalTab", tab);
	CollectionsJournal_UpdateSelectedTab(self);
end

function CollectionsJournal_GetTab(self)
	return CollectionsJournal_GetTab_Internal(self.TabContainer);
end

function CollectionsJournal_ValidateTab(tabIndex)
	if C_GameRules.IsGameRuleActive(Enum.GameRule.UsableCollectionsDisabled) and (tabIndex == COLLECTIONS_JOURNAL_TAB_INDEX_TOYS or tabIndex == COLLECTIONS_JOURNAL_TAB_INDEX_HEIRLOOMS) then
		return false;
	end

	-- if individual Collections are disabled, don't bother showing their tab
	if tabIndex == COLLECTIONS_JOURNAL_TAB_INDEX_HEIRLOOMS then
		return C_HeirloomInfo.HeirloomsAvailable() and not PlayerIsTimerunning();
	end

	if tabIndex == COLLECTIONS_JOURNAL_TAB_INDEX_WARBAND_SCENES then
		return WarbandSceneCollection_WarbandScenesAvailable();
	end
	
	if C_CVar.GetCVarBool("onlyShowCollectedItemsInJournal") then
		if tabIndex == COLLECTIONS_JOURNAL_TAB_INDEX_MOUNTS then
			return C_MountJournal.HasDisplayableMount();
		end

		if tabIndex == COLLECTIONS_JOURNAL_TAB_INDEX_PETS then
			return select(2, C_PetJournal.GetNumPets()) > 0;
		end

		if tabIndex == COLLECTIONS_JOURNAL_TAB_INDEX_TOYS then
			return C_ToyBoxInfo.HasAnyToy();
		end

		if tabIndex == COLLECTIONS_JOURNAL_TAB_INDEX_APPEARANCES then
			return C_TransmogCollection.HasAnyAppearance();
		end
	end

	return true;
end

-- Start tab (PanelTabButtonTemplate) wrappers --

function CollectionsJournal_SetTab_Internal(tabContainer, tab)
	PanelTemplates_SetTab(tabContainer, tab);
end

function CollectionsJournal_GetTab_Internal(tabContainer)
	return PanelTemplates_GetSelectedTab(tabContainer);
end

function CollectionsJournal_ShowTab_Internal(tabContainer, tabID)
	PanelTemplates_ShowTab(tabContainer, tabID);
end

function CollectionsJournal_HideTab_Internal(tabContainer, tabID)
	PanelTemplates_HideTab(tabContainer, tabID);
end

function CollectionsJournal_SetNumTabs_Internal(tabContainer, numTabs)
	PanelTemplates_SetNumTabs(tabContainer, numTabs);
end

-- End tab (PanelTabButtonTemplate) wrappers --

CollectionsJournalMixin =
{
	TABS_DATA = {
		[1] = { title = MOUNTS, icon = "Interface/ICONS/INV_Horse3Saddle008_Chestnut.blp"},
		[2] = { title = PET_JOURNAL, icon = "Interface/ICONS/INV_ArfusPet_Classic.blp"},
		[3] = { title = TOY_BOX, icon = "Interface/ICONS/INV_SideTab_ToyBox_c60.blp"},
		[4] = { title = HEIRLOOMS, icon = "Interface/ICONS/INV_Misc_Bag_EnchantedRunecloth.blp"},
		[5] = { title = WARDROBE, icon = "Interface/ICONS/UI_Transmog_ShowEquippedGear.BLP"},
		[6] = { title = WARBAND_SCENES, icon = "Interface/ICONS/UI_CampCollection.blp"},
	}
};

function CollectionsJournalMixin:GetPageTitleText(tabID)
	return self.TABS_DATA[tabID].title or "";
end

function CollectionsJournal_UpdateSelectedTab(self)
	local selectedID = CollectionsJournal_GetTab(self);

	if (not CollectionsJournal_ValidateTab(selectedID)) then
		-- find first valid tab to display
		for i, tab in ipairs(CollectionsJournal.TabContainer.Tabs) do
			if CollectionsJournal_ValidateTab(tab:GetID()) then
				CollectionsJournal_SetTab_Internal(self.TabContainer, i);
				selectedID = i;
				break;
			end
		end
	else
		-- update tab positions
		local previousShownTab = nil;
		for i, tab in ipairs(CollectionsJournal.TabContainer.Tabs) do
			if CollectionsJournal_ValidateTab(tab:GetID()) then
				CollectionsJournal_UpdateTabPosition(tab, previousShownTab, selectedID)
				previousShownTab = tab;
			end
		end
	end

	MountJournal:SetShown(selectedID == COLLECTIONS_JOURNAL_TAB_INDEX_MOUNTS);
	PetJournal:SetShown(selectedID == COLLECTIONS_JOURNAL_TAB_INDEX_PETS);
	ToyBox:SetShown(selectedID == COLLECTIONS_JOURNAL_TAB_INDEX_TOYS);
	HeirloomsJournal:SetShown(selectedID == COLLECTIONS_JOURNAL_TAB_INDEX_HEIRLOOMS);
	WardrobeCollectionFrame:SetShown(selectedID == COLLECTIONS_JOURNAL_TAB_INDEX_APPEARANCES);
	if WarbandSceneJournal then
		WarbandSceneJournal:SetShown(selectedID == COLLECTIONS_JOURNAL_TAB_INDEX_WARBAND_SCENES and WarbandSceneCollection_WarbandScenesAvailable());
	end

	self:SetTitle(self:GetPageTitleText(selectedID));

	EventRegistry:TriggerEvent("CollectionsJournal.TabSet", CollectionsJournal.TabContainer, selectedID);
end

function CollectionsJournal_HideTabHelpTips()
	HelpTip:HideAll(CollectionsJournal.TabContainer);
end

function CollectionsJournal_CheckAndDisplayTabs()
	for i, tab in ipairs(CollectionsJournal.TabContainer.Tabs) do
		if CollectionsJournal_ValidateTab(tab:GetID()) then
			CollectionsJournal_ShowTab_Internal(CollectionsJournal.TabContainer, tab:GetID());
		else
			CollectionsJournal_HideTab_Internal(CollectionsJournal.TabContainer, tab:GetID());
		end
	end
end

function CollectionsJournal_UpdateTabPosition(tab, previousShownTab, selectedID)

	local yOffset = 0;
	if tab:GetID() == selectedID then
		if previousShownTab then
			yOffset = BLIZZARD_COLLECTIONS_TAB_SELECTED_OFFSET_Y;
		end
	elseif not previousShownTab or previousShownTab:GetID() == selectedID then
		yOffset = -BLIZZARD_COLLECTIONS_TAB_SELECTED_OFFSET_Y;
	end

	tab:ClearAllPoints();
	if previousShownTab then
		if(BLIZZARD_COLLECTIONS_TAB_STYLE == BLIZZARD_COLLECTIONS_TAB_STYLE_SIDE) then
			tab:SetPoint("TOPLEFT", previousShownTab, "BOTTOMLEFT", 0, -2);
		else
			tab:SetPoint("LEFT", previousShownTab, "RIGHT", BLIZZARD_COLLECTIONS_TAB_PADDING_X, yOffset);
		end
	else
		if(BLIZZARD_COLLECTIONS_TAB_STYLE == BLIZZARD_COLLECTIONS_TAB_STYLE_SIDE) then
			tab:SetPoint("TOPLEFT", CollectionsJournal.TabContainer, "TOPLEFT", 0, -60);
		else
			tab:SetPoint("TOPLEFT", CollectionsJournal.TabContainer, "TOPLEFT", 11, 2 + yOffset);
		end
	end
end

-- overridden
function CollectionsJournalMixin:SetupTabs()
end

function CollectionsJournalMixin:RegisterForTransitions()
	InputUtil.RegisterForInterfaceTransitions(self, nil);
	InputUtil.RegisterGamepadSetup(self, GenerateClosure(self.SetupGamepad, self));
	InputUtil.RegisterGamepadInit(self, GenerateClosure(self.InitializeGamepad, self));
end

function CollectionsJournalMixin:SetupGamepad()
	self.TabIndicators:SetUpTabs(self.TabContainer.Tabs);
end

function CollectionsJournalMixin:InitializeGamepad()
	CollectionsJournalCloseButton:Hide();
end

local function UpdateFooterVis(frame, show)
	local footer = frame.footer;
	if show then
		footer:ShowAndActivateBindings();
	else
		footer:HideAndDeactivateBindings();
	end

	if frame.SmartNavUpdateTabFocus then
		frame:SmartNavUpdateTabFocus(show);
	end
end

function CollectionsJournalMixin:UpdateTabFocus(selectedID)
	SmartNavigation:ClearLastTarget(self);
	SmartNavigation:SetScrollFrameForFrame(self, nil);

	UpdateFooterVis(MountJournal, selectedID == 1);
	UpdateFooterVis(PetJournal, selectedID == 2);
	UpdateFooterVis(ToyBox, selectedID == 3);
	UpdateFooterVis(WardrobeCollectionFrame, selectedID == 5);
end

function CollectionsJournalMixin:FocusGamepad()
	EventRegistry:RegisterCallback("CollectionsJournal.TabSet", function(_, tabContainer, selectedID)
		self:UpdateTabFocus(selectedID);
	end, self);

	self.TabIndicators:Show();

	self.TabIndicators:SetCurrentIndex(CollectionsJournal_GetTab(self));
	self.TabIndicators:UpdateTabIndicators();

	self:UpdateTabFocus(CollectionsJournal_GetTab(self));
end

function CollectionsJournalMixin:UnfocusGamepad()
	UpdateFooterVis(MountJournal, false);
	UpdateFooterVis(PetJournal, false);
	UpdateFooterVis(ToyBox, false);
	UpdateFooterVis(WardrobeCollectionFrame, false);

	self.TabIndicators:Hide();

	EventRegistry:UnregisterCallback("CollectionsJournal.TabSet", self);
end

function CollectionsJournal_OnLoad(self)
	self:SetTitle(COLLECTIONS);
	self:SetupTabs();
	CollectionsJournal_SetNumTabs_Internal(self.TabContainer, #self.TabContainer.Tabs);
	CollectionsJournal_SetTab_Internal(self.TabContainer, tonumber(GetCVar("petJournalTab")) or 1);

	self:RegisterForTransitions();
end

function CollectionsJournal_OnShow(self)
	MainMenuMicroButton_HideAlert(CollectionsMicroButton);
	MicroButtonPulseStop(CollectionsMicroButton);

	CollectionsJournal_CheckAndDisplayTabs();

	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN);
	CollectionsJournal_UpdateSelectedTab(self);
	UpdateMicroButtons();

	-- trigger with selected tab
	EventRegistry:TriggerEvent("CollectionsJournal.OnShow", CollectionsJournal_GetTab(self));
end

function CollectionsJournal_OnHide(self)
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE);
	UpdateMicroButtons();

	CollectionsMicroButton:EvaluateAlertVisibility();

	EventRegistry:TriggerEvent("CollectionsJournal.OnHide", CollectionsJournal_GetTab(self));
end
