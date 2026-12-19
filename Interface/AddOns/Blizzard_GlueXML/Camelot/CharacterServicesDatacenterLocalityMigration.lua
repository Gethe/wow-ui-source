local function CanCharacterMigrateToPreferredLocality(guid)
	local basicInfo = GetBasicCharacterInfo(guid);
	return basicInfo ~= nil and basicInfo.canMigrateToPreferredLocality;
end

function DoesClientThinkTheCharacterIsEligibleForLocalityMigration(characterID)
	local errors = {};
	local characterInfo = CharacterSelectUtil.GetCharacterInfoTable(characterID);

	if not characterInfo then
		CheckAddVASErrorString(errors, BLIZZARD_STORE_VAS_ERROR_CHARACTER_INELIGIBLE_FOR_THIS_SERVICE, false);
		return false, errors, nil, false;
	end

	CheckAddVASErrorString(errors, BLIZZARD_STORE_VAS_ERROR_CHARACTER_INELIGIBLE_FOR_THIS_SERVICE, CanCharacterMigrateToPreferredLocality(characterInfo.guid));

	if characterInfo.mailSenders then
		CheckAddVASErrorCode(errors, Enum.VasTransactionPurchaseResult.DbHasMail, #characterInfo.mailSenders == 0);
	end

	local isLocked = characterInfo.hasVasRevoked or characterInfo.vasServiceInProgress or IsCharacterVASLocked(characterInfo.guid);
	CheckAddVASErrorCode(errors, Enum.VasTransactionPurchaseResult.DbCharLocked, not isLocked);
	CheckAddVASErrorCode(errors, Enum.VasTransactionPurchaseResult.DbHasNewPlayerExperienceRestriction, not IsCharacterNPERestricted(characterInfo.guid));

	local canTransfer = #errors == 0;
	return canTransfer, errors, characterInfo.guid, characterInfo.characterServiceRequiresLogin;
end

local function RequestLocalityMigrationForResults(results, isValidationOnly)
	local basicInfo = GetBasicCharacterInfo(results.selectedCharacterGUID);
	if not basicInfo then
		local hadArgumentError = true;
		return hadArgumentError;
	end

	return C_CharacterServices.AssignDatacenterLocalityMigration(basicInfo.realmAddress, results.selectedCharacterGUID, isValidationOnly);
end

local LocalityMigrationCharacterSelectBlock = CreateFromMixins(VASCharacterSelectBlockBase);
do
	LocalityMigrationCharacterSelectBlock.FrameName = "LocalityMigrationCharacterSelect";
	LocalityMigrationCharacterSelectBlock.ActiveLabel = SELECT_CHARACTER_ACTIVE_LABEL;
	LocalityMigrationCharacterSelectBlock.ResultsLabel = SELECT_CHARACTER_RESULTS_LABEL;
end

-- Eligibility comes from the character list, so unlike store-backed services there's no VAS character list to wait for.
function LocalityMigrationCharacterSelectBlock:CheckEnable(_fromInitialize)
	local fromInitialize = false;
	self:ShowCharacterSelector(fromInitialize);
end

function LocalityMigrationCharacterSelectBlock:GetServiceInfoByCharacterID(characterID)
	local serviceInfo = { checkErrors = true };
	local canTransferCharacter, errors, playerguid, characterServiceRequiresLogin = DoesClientThinkTheCharacterIsEligibleForLocalityMigration(characterID);
	serviceInfo.isEligible = canTransferCharacter;
	serviceInfo.errors = errors;
	serviceInfo.playerguid = playerguid;
	serviceInfo.requiresLogin = characterServiceRequiresLogin;
	return serviceInfo;
end

local LocalityMigrationChoiceVerificationBlock = CreateFromMixins(VASChoiceVerificationBlockBase);

function LocalityMigrationChoiceVerificationBlock:RequestAssignVASForResults(results, isValidationOnly)
	return RequestLocalityMigrationForResults(results, isValidationOnly);
end

local LocalityMigrationAssignConfirmationBlock = CreateFromMixins(VASAssignConfirmationBlockBase);
do
	LocalityMigrationAssignConfirmationBlock.dialogText = LOC_TRANSFER_FLOW_FINISH_BODY_TEXT;
	LocalityMigrationAssignConfirmationBlock.dialogAcceptLabel = LOC_TRANSFER_FLOW_FINISH_LABEL;
	LocalityMigrationAssignConfirmationBlock.dialogCancelLabel = LOC_TRANSFER_FLOW_CANCEL_LABEL;
end

function LocalityMigrationAssignConfirmationBlock:RequestForResults(results, isValidationOnly)
	RequestLocalityMigrationForResults(self.results, isValidationOnly);
end

LocalityMigrationEndStep =
{
	AutoAdvance = true,
	Back = true,
	Next = false,
	Finish = false,
	HiddenStep = true,
	SkipOnRewind = true,
};

function LocalityMigrationEndStep:Initialize(results, wasFromRewind)
	self.results = results;
	self.purchaseComplete = nil;
	self.timedOut = nil;

	self:CancelTimer(); -- Just in case an older timer was running.

	if not wasFromRewind then
		self:BeginTimer();

		EventRegistry:RegisterFrameEvent("STORE_VAS_PURCHASE_ERROR");
		EventRegistry:RegisterCallback("STORE_VAS_PURCHASE_ERROR", self.OnStoreVASPurchaseError, self);

		EventRegistry:RegisterFrameEvent("ASSIGN_VAS_RESPONSE");
		EventRegistry:RegisterCallback("ASSIGN_VAS_RESPONSE", self.OnAssignVASResponse, self);
	end

	CharacterServicesMaster_Update();
end

function LocalityMigrationEndStep:BeginTimer()
	self.timer = C_Timer.NewTimer(10, function()
		self.timedOut = true;
		CharacterServicesMaster_Update();
	end);
end

function LocalityMigrationEndStep:CancelTimer()
	if self.timer then
		self.timer:Cancel();
		self.timer = nil;
	end
end

function LocalityMigrationEndStep:OnStoreVASPurchaseError()
	self:CancelTimer();
	EventRegistry:UnregisterFrameEvent("STORE_VAS_PURCHASE_ERROR");
	EventRegistry:UnregisterCallback("STORE_VAS_PURCHASE_ERROR", self);

	local displayMsg = VASErrorData_GetCombinedMessage(self.results.selectedCharacterGUID);

	CharSelectServicesFlowFrame:SetErrorMessage(displayMsg);
	CharSelectServicesFlowFrame:SetCloseButtonShown(true);
	CharacterServicesMaster_Update();
end

function LocalityMigrationEndStep:OnAssignVASResponse(token, storeError, vasPurchaseResult)
	self:CancelTimer();
	EventRegistry:UnregisterFrameEvent("ASSIGN_VAS_RESPONSE");
	EventRegistry:UnregisterCallback("ASSIGN_VAS_RESPONSE", self);

	local errorMsg;
	self.purchaseComplete, errorMsg = IsVASAssignmentValid(storeError, vasPurchaseResult, self.results.selectedCharacterGUID);

	if not self.purchaseComplete then
		CharSelectServicesFlowFrame:SetErrorMessage(errorMsg);
	end

	CharacterServicesMaster_Update();
end

function LocalityMigrationEndStep:UnregisterHandlers()
	EventRegistry:UnregisterFrameEvent("STORE_VAS_PURCHASE_ERROR");
	EventRegistry:UnregisterCallback("STORE_VAS_PURCHASE_ERROR", self);

	EventRegistry:UnregisterFrameEvent("ASSIGN_VAS_RESPONSE");
	EventRegistry:UnregisterCallback("ASSIGN_VAS_RESPONSE", self);
end

function LocalityMigrationEndStep:OnAdvance()
	self:UnregisterHandlers();
end

function LocalityMigrationEndStep:OnHide()
	self:UnregisterHandlers();
end

function LocalityMigrationEndStep:OnRewind()
	self:UnregisterHandlers();
end

function LocalityMigrationEndStep:IsFinished()
	return self.purchaseComplete or self.timedOut;
end

function LocalityMigrationEndStep:GetResult()
	return { purchaseComplete = self.purchaseComplete, timedOut = self.timedOut };
end

DatacenterLocalityMigrationFlow = Mixin(
	{
		FinishLabel = LOC_TRANSFER_FLOW_FINISH_LABEL,
		AutoCloseAfterFinish = true,

		Steps = {
			LocalityMigrationCharacterSelectBlock,
			LocalityMigrationChoiceVerificationBlock,
			CreateFromMixins(VASReviewChoicesBlockBase),
			LocalityMigrationAssignConfirmationBlock,
			LocalityMigrationEndStep,
		},
	},
	CharacterServicesFlowMixin
);

function DatacenterLocalityMigrationFlow:ShouldFinishBehaveLikeNext()
	return true;
end

function DatacenterLocalityMigrationFlow:Finish(controller)
	local isFinished = self:GetStep(#self.Steps):IsFinished();
	if isFinished then
		-- NOTE: This cannot be called while a flow is active, the handler for the retrieving character
		-- list event conflicts with the character button state updates.
		-- Just wait a small amount of time, and call it later.
		C_Timer.NewTimer(1, CharacterSelectListUtil.GetCharacterListUpdate);
	end

	return isFinished;
end
