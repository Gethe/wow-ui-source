GuestbookEntryElementFrameMixin = {};

function GuestbookEntryElementFrameMixin:Init(elementData)
	self.SenderName:SetText(elementData.sender);
	self.Message:SetText(elementData.message);
	self.entryInfo = elementData.entryInfo;

	self.GearDropdown:SetupMenu(function(_dropdown, rootDescription)
		rootDescription:CreateButton(REPORTING_REPORT, GenerateClosure(self.OnReportClicked, self));
	end);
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

local testGuestbookData = {
	{
		elements = {
			{ templateKey = "BasicEntry", sender = "player name 1", message = "Test guestbook message cool house"},
			{ templateKey = "BasicEntry", sender = "player name 2", message = "Test guestbook message love it" },
			{ templateKey = "BasicEntry", sender = "player name 3", message = "cool house" },
			{ templateKey = "BasicEntry", sender = "player name 4", message = "SUPER long Test guestbook message so we can see how much space a message really can fill up before needing to be cut off! 1 2 3 4 5 6 7 8 9 0 This is epic!!!" },
			{ templateKey = "BasicEntry", sender = "player name 5", message = "Test guestbook message" },
			{ templateKey = "BasicEntry", sender = "player name 6", message = "this house rocks" },
			{ templateKey = "BasicEntry", sender = "player name 7", message = "nice yard" },
		},
	},
};

local GuestbookFrameEvents =
{
	"ON_GUESTBOOK_ENTRIES_RETRIEVED",
};
HousingGuestbookFrameMixin = {};

function HousingGuestbookFrameMixin:OnLoad()
	self:SetPortraitAtlasRaw("housing-dashboard-homestone-icon");
	self:SetTitle(HOUSING_GUESTBOOK_TITLE);
	self.SignButton:SetScript("OnClick", GenerateClosure(self.OnSignGuestbookClicked, self));
end

function HousingGuestbookFrameMixin:SetHouseInfo(houseInfo)
	self.houseInfo = houseInfo;
	self.Title:SetText(string.format(HOUSING_GUESTBOOK_OWNER_FORMAT, houseInfo.ownerName));
	self.MessageEntryDialog:SetHouseInfo(houseInfo);
end

function HousingGuestbookFrameMixin:OnShow()
	FrameUtil.RegisterFrameForEvents(self, GuestbookFrameEvents);
	self.PagedContent:SetElementTemplateData(GuestbookEntryTemplates);
	C_HousingGuestbook.RequestGuestbookEntries();
end

function HousingGuestbookFrameMixin:OnHide()
	FrameUtil.UnregisterFrameForEvents(self, GuestbookFrameEvents);
	self.MessageEntryDialog:Hide();
end

function HousingGuestbookFrameMixin:OnEvent(event, ...)
	if (event == "ON_GUESTBOOK_ENTRIES_RETRIEVED") then
		local entries = ...;
		self:OnMessagesUpdated(entries);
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
end

function HousingGuestbookMessageDialogMixin:OnHide()
	self.MessageEditBox.EditBox:SetText("");
	self.MessageEditBox.EditBox:ClearFocus();
end

function HousingGuestbookMessageDialogMixin:OnSignClicked()
	C_HousingGuestbook.SignGuestbook(self.MessageEditBox.EditBox:GetText());
end

function HousingGuestbookMessageDialogMixin:OnCancelClicked()
	self:Hide();
end
