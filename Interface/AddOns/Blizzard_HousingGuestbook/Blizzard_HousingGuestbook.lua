GuestbookEntryElementFrameMixin = {};

function GuestbookEntryElementFrameMixin:OnLoad()
	self.GearDropdown:RegisterCallback(DropdownButtonMixin.Event.OnMenuClose, function()
		self:UpdateGearDropdown();
	end);
end

function GuestbookEntryElementFrameMixin:UpdateGearDropdown()
	self.GearDropdown:SetShown(self:IsMouseOver() or self.GearDropdown:IsMenuOpen());
end

function GuestbookEntryElementFrameMixin:OnEnter()
	self:UpdateGearDropdown();
end

function GuestbookEntryElementFrameMixin:OnLeave()
	self:UpdateGearDropdown();
end

function GuestbookEntryElementFrameMixin:Init(elementData)
	self.SenderName:SetText(elementData.sender);
	self.Message:SetText(elementData.message);
	self.entryInfo = elementData.entryInfo;
	self.isHouseOwner = elementData.isHouseOwner;
	self:UpdateGearDropdown();

	self.GearDropdown:SetupMenu(function(_dropdown, rootDescription)
		rootDescription:CreateButton(REPORTING_REPORT, GenerateClosure(self.OnReportClicked, self));
		if self.isHouseOwner then
			rootDescription:CreateButton(DELETE, GenerateClosure(self.OnDeleteClicked, self));
		end
	end);
end

function GuestbookEntryElementFrameMixin:OnDeleteClicked()
	if self.isHouseOwner and self.entryInfo then
		C_HousingGuestbook.DeleteFromGuestbook(self.entryInfo.id);
	end
end

function GuestbookEntryElementFrameMixin:OnReportClicked()
	if self.entryInfo then
		local reportInfo = ReportInfo:CreateReportInfoFromType(Enum.ReportType.HousingGuestbook);
		reportInfo:SetGuestbookMessageID(self.entryInfo.id);
		ReportFrame:InitiateReport(reportInfo, nil --[[player name]], nil, --[[isBnetReport]] false, --[[sendReportWithoutDialog]] false);
	end
end

local GuestbookEntryTemplates = {
	["BasicEntry"] = { template = "GuestbookEntryTemplate", initFunc = GuestbookEntryElementFrameMixin.Init },
};

local GuestbookFrameEvents =
{
	"ON_GUESTBOOK_ENTRIES_RETRIEVED",
	"ON_GUESTBOOK_ENTRY_REPORTED",
	"ON_GUESTBOOK_ENTRIES_CHANGED",
};
HousingGuestbookFrameMixin = {};

function HousingGuestbookFrameMixin:OnLoad()
	self:SetPortraitAtlasRaw("housing-dashboard-homestone-icon");
	self:SetTitle(HOUSING_GUESTBOOK_TITLE);
	self.SignButton:SetScript("OnClick", GenerateClosure(self.OnSignGuestbookClicked, self));
	self.PagedContent:SetElementTemplateData(GuestbookEntryTemplates);
end

function HousingGuestbookFrameMixin:SetHouseInfo(houseInfo, isHouseOwner)
	self.houseInfo = houseInfo;
	self.isHouseOwner = isHouseOwner;
	self.guestbookMessages = {};
	self:OnMessagesUpdated(self.guestbookMessages);
	self.Title:SetText(string.format(HOUSING_GUESTBOOK_OWNER_FORMAT, houseInfo.ownerName));
	self.MessageEntryDialog:SetHouseInfo(houseInfo);
end

function HousingGuestbookFrameMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, GuestbookFrameEvents);
	C_HousingGuestbook.RequestGuestbookEntries();
end

function HousingGuestbookFrameMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, GuestbookFrameEvents);
	self.MessageEntryDialog:Hide();
	self.guestbookMessages = {};
	self:OnMessagesUpdated(self.guestbookMessages);
end

function HousingGuestbookFrameMixin:OnEvent(event, ...)
	if (event == "ON_GUESTBOOK_ENTRIES_RETRIEVED") then
		local entries = ...;
		self:OnMessagesUpdated(entries);
	elseif (event == "ON_GUESTBOOK_ENTRY_REPORTED") then
		local messageID = ...;
		if self.isHouseOwner then
			C_HousingGuestbook.DeleteFromGuestbook(messageID);
		end
	elseif (event == "ON_GUESTBOOK_ENTRIES_CHANGED") then
		self.guestbookMessages = {};
		self:OnMessagesUpdated(self.guestbookMessages);
		C_HousingGuestbook.RequestGuestbookEntries();
	end
end

function HousingGuestbookFrameMixin:OnMessagesUpdated(messages)
	self.guestbookMessages = messages;
	self.formattedMessages = {
		{
			elements = {},
		},
	};
	
	for _, guestbookEntry in pairs(messages) do
		if(guestbookEntry.hasName) then
			table.insert(self.formattedMessages[1].elements, {
				templateKey = "BasicEntry",
				sender = guestbookEntry.signedName,
				message = guestbookEntry.messageBody,
				entryInfo = guestbookEntry,
				isHouseOwner = self.isHouseOwner,
			});
		end
	end
	local dataProvider = CreateDataProvider(self.formattedMessages);
	self.PagedContent:SetDataProvider(dataProvider);
end

function HousingGuestbookFrameMixin:OnSignGuestbookClicked()
	self.MessageEntryDialog:Show();
end

HousingGuestbookMessageDialogMixin = {};

function HousingGuestbookMessageDialogMixin:SetHouseInfo(houseInfo)
	self.houseInfo = houseInfo;
	self.Title:SetText(string.format(HOUSING_GUESTBOOK_OWNER_FORMAT, houseInfo.ownerName));
	self.HouseName:SetText(houseInfo.houseName);
end

function HousingGuestbookMessageDialogMixin:OnLoad()
	self.SignButton:SetScript("OnClick", GenerateClosure(self.OnSignClicked, self));
	self.CancelButton:SetScript("OnClick", GenerateClosure(self.OnCancelClicked, self));
	self.MessageEditBox.EditBox:HookScript("OnTextChanged", GenerateClosure(self.OnTextChanged, self));
	self.SignButton:Disable();
end

function HousingGuestbookMessageDialogMixin:OnTextChanged()
	local text = self.MessageEditBox.EditBox:GetText();
	if text and strtrim(text) ~= "" then
		self.SignButton:Enable();
	else
		self.SignButton:Disable();
	end
end

function HousingGuestbookMessageDialogMixin:OnHide()
	self.MessageEditBox.EditBox:SetText("");
	self.MessageEditBox.EditBox:ClearFocus();
	self.SignButton:Disable();
end

function HousingGuestbookMessageDialogMixin:OnSignClicked()
	C_HousingGuestbook.SignGuestbook(strtrim(self.MessageEditBox.EditBox:GetText()));
	self:Hide();
end

function HousingGuestbookMessageDialogMixin:OnCancelClicked()
	self:Hide();
end
