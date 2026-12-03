local function Localize_zh()
	ConquestTooltip:SetHeight(242);
end

local function Localize_ru()
	if PVPQueueFrame_GetSeasonJourneyRewardDisplays then
		-- "Maximum Renown" only just fits on one line in Russian, so we narrow the label to wrap it onto two lines
		local seasonJourneyRewardDisplays = PVPQueueFrame_GetSeasonJourneyRewardDisplays();
		local overrideLabelWidth = 130;
		for _index, seasonJourneyRewardDisplay in ipairs(seasonJourneyRewardDisplays) do
			seasonJourneyRewardDisplay:SetLabelWidth(overrideLabelWidth);
		end
	end
end

local l10nTable = {
	deDE = {},
	enGB = {},
	enUS = {},
	esES = {},
	esMX = {},
	frFR = {},
	itIT = {},
	koKR = {},
	ptBR = {},
	ptPT = {},
	ruRU = {
		localize = Localize_ru,
	},
	zhCN = {
		localize = Localize_zh,
	},
	zhTW = {
		localize = Localize_zh,
	},
};

SetupLocalization(l10nTable);