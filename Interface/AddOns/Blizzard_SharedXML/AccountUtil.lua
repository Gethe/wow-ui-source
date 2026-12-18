BNET_CLIENT_WOW = "WoW";
BNET_CLIENT_APP = "App";
BNET_CLIENT_HEROES = "Hero";
BNET_CLIENT_CLNT = "CLNT";

function GameLimitedMode_IsActive()
	return IsTrialAccount() or IsVeteranTrialAccount();
end

function GameLimitedMode_IsBankedXPActive()
	return GameLimitedMode_IsActive() or GetExpansionTrialInfo();
end

function GameLimitedMode_GetLevelLimit()
	if GetExpansionTrialInfo() then
		local level = GetMaxLevelForExpansionLevel(math.max(GetClampedCurrentExpansionLevel() - 1, 0) );
		return level;
	elseif GameLimitedMode_IsActive() then
		local level = GetRestrictedAccountData();
		return level;
	end

	local level = GetMaxLevelForPlayerExpansion();
	return level;
end

function GetClampedCurrentExpansionLevel()
	return math.min(GetClientDisplayExpansionLevel(), math.max(GetAccountExpansionLevel(), GetExpansionLevel()));
end

function IsValidEmailAddress(address)
	if address then
		local matchStart, matchEnd = string.find(address, ".+@.+%...+");
		return matchStart and matchEnd;
	end

	return false;
end

--Name can be a realID or plain battletag with no 4 digit number (e.g. Murky McGrill or LichKing).
function BNet_GetBNetIDAccount(name)
	return C_AutoComplete.GetAutoCompletePresenceID(name);
end

function BNet_GetBattleTagForDisplay(battleTag, isPlayer)
	if not battleTag or battleTag == "" then
		return battleTag;
	end

	local cvar = isPlayer and "playerBattleTagNameMasking" or "battleTagNameMasking";
	if NameMaskingUtil.IsMaskingEnabled(cvar) then
		return NameMaskingUtil.MaskName(battleTag);
	end

	return battleTag;
end

-- The player's own full BattleTag for display, masked when playerBattleTagNameMasking is enabled. Use the unmasked
-- BNet_GetBattleTagSelf for anything functional, like sharing or copying the BattleTag.
function BNet_GetBattleTagSelfForDisplay()
	return BNet_GetBattleTagForDisplay(BNet_GetBattleTagSelf(), true);
end

-- bnetIDAccount is optional and identifies whether the name is the player's own.
function BNet_GetNameForDisplayByFriendLevel(accountName, friendLevel, chatFrame, bnetIDAccount)
	if not accountName or accountName == "" then
		return accountName;
	end

	local isPlayer = bnetIDAccount and C_BattleNet.IsSelf(bnetIDAccount);
	local cvar = NameMaskingUtil.GetNameMaskingCVar(friendLevel, isPlayer);
	if cvar and ChatFrameUtil.IsMaskingEnabled(cvar, chatFrame) then
		return NameMaskingUtil.MaskName(accountName);
	end

	return accountName;
end

function BNet_GetAccountNameForDisplay(accountName, bnetIDAccount, chatFrame)
	-- The player's own account needs no friend level lookup.
	if bnetIDAccount and C_BattleNet.IsSelf(bnetIDAccount) then
		return BNet_GetNameForDisplayByFriendLevel(accountName, nil, chatFrame, bnetIDAccount);
	end

	-- Skip the account lookup when no other player's name would be masked.
	if not ChatFrameUtil.IsMaskingEnabled("battleTagNameMasking", chatFrame)
		and not ChatFrameUtil.IsMaskingEnabled("realIDNameMasking", chatFrame) then
		return accountName;
	end

	local accountInfo = bnetIDAccount and C_BattleNet.GetAccountInfoByID(bnetIDAccount);
	return BNet_GetNameForDisplayByFriendLevel(accountName, accountInfo and accountInfo.friendLevel, chatFrame, bnetIDAccount);
end

function BNet_GetBNetAccountName(accountInfo)
	if not accountInfo then
		return;
	end

	local name = accountInfo.accountName;
	if name == "" then
		name = BNet_GetTruncatedBattleTag(accountInfo.battleTag, C_BattleNet.IsSelf(accountInfo.bnetAccountID));
	else
		name = BNet_GetNameForDisplayByFriendLevel(name, accountInfo.friendLevel, nil, accountInfo.bnetAccountID);
	end

	return name;
end

--Name must be a character name from your friends list.
function BNet_GetBNetIDAccountFromCharacterName(name)
	local _, numBNetOnline = BNGetNumFriends();
	for i = 1, numBNetOnline do
		local accountInfo = C_BattleNet.GetFriendAccountInfo(i);
		if accountInfo and accountInfo.gameAccountInfo.characterName and (strcmputf8i(name, accountInfo.gameAccountInfo.characterName) == 0) then
			return accountInfo.bnetAccountID;
		end
	end
end

function BNet_GetTruncatedBattleTag(battleTag, isPlayer)
	if battleTag then
		local symbol = string.find(battleTag, "#");
		if ( symbol ) then
			return BNet_GetBattleTagForDisplay(string.sub(battleTag, 1, symbol - 1), isPlayer);
		else
			return BNet_GetBattleTagForDisplay(battleTag, isPlayer);
		end
	else
		return "";
	end
end

function BNet_GetBattleTagSelf()
	local _deprecatedPresenceID, battleTag, _opaqueID, _broadcastText, _isAFK, _isBusy, _isRealIDEnabled = BNGetInfo();
	return battleTag or "";
end

function BNet_GetBroadcastTextSelf()
	local _deprecatedPresenceID, _battleTag, _opaqueID, broadcastText, _isAFK, _isBusy, _isRealIDEnabled = BNGetInfo();
	return broadcastText or "";
end

function BNet_GetBattleTagComponents(battleTag)
	if not battleTag then
		return;
	end

	local tagSplitSymbol = "#";
	local prefix, suffix = string.split(tagSplitSymbol, battleTag);
	return { prefix = prefix, tagSplitSymbol = tagSplitSymbol, suffix = suffix };
end

-- if we don't have a character name or it's for a game that doesn't have toons like Heroes, use the battletag
function BNet_GetValidatedCharacterName(characterName, battleTag, client, clientTextureSize)
	if (not characterName) or (characterName == "") or (client == BNET_CLIENT_HEROES) then
		return BNet_GetTruncatedBattleTag(battleTag);
	end
	return characterName;
end

function BNet_GetValidatedCharacterNameWithClientEmbeddedAtlas(characterName, battleTag, client, texWidth, texHeight, texXOffset, texYOffset)
	return BNet_GetClientEmbeddedAtlas(client, texWidth, texHeight, texXOffset, texYOffset)..BNet_GetValidatedCharacterName(characterName, battleTag, client);
end

function BNet_GetValidatedCharacterNameWithClientEmbeddedTexture(characterName, battleTag, texture, fileWidth, fileHeight, texWidth, texHeight, texXOffset, texYOffset)
	local width = texWidth or 0;
	local height = texHeight or width;
	local xOffset = texXOffset or 0;
	local yOffset = texYOffset or 0;
	
	return CreateTextureMarkup(texture, fileWidth, fileHeight, width, height, 0, 1, 0, 1, xOffset, yOffset).." "..BNet_GetValidatedCharacterName(characterName, battleTag, client);
end

local BATTLE_NET_FRIEND_LEVEL_RANK =
{
	[Enum.BattleNetFriendLevel.Title] = 1,
	[Enum.BattleNetFriendLevel.BattleTag] = 2,
	[Enum.BattleNetFriendLevel.RealID] = 3,
};
assertsafe(Enum.BattleNetFriendLevelMeta.NumValues == table.count(BATTLE_NET_FRIEND_LEVEL_RANK), "Not all BattleNetFriendLevels have a label defined in BATTLE_NET_FRIEND_LEVEL_RANK!");

function BNet_GetFriendLevelRank(friendLevel)
	return BATTLE_NET_FRIEND_LEVEL_RANK[friendLevel];
end

function BNet_IsFriendLevelEqualOrHigher(friendLevel, comparisonLevel)
	local friendRank = BATTLE_NET_FRIEND_LEVEL_RANK[friendLevel];
	local comparisonRank = BATTLE_NET_FRIEND_LEVEL_RANK[comparisonLevel];
	if not friendRank or not comparisonRank then
		return false;
	end

	return friendRank >= comparisonRank;
end
