ScriptErrorsDisplayQueue = {};

local displayHandlers = {};
local deferredErrors = {};
local deferredErrorsSeen = {};
local maxDeferredErrors = 200;
local playerInCombat = false;

local function ShouldDeferDisplayUntilCombatEnds()
	return playerInCombat and GetCVarBool("scriptErrorsDeferredInCombat");
end

local function DispatchError(errorType, message, stack, locals, count, time)
	for _, handler in ipairs(displayHandlers) do
		-- securecallfunction isolates handlers: a failing handler is reported
		-- through the error handler without stopping the remaining handlers.
		securecallfunction(handler, errorType, message, stack, locals, count, time);
	end
end

-- Duplicates are collapsed into a count so an error storm during combat
-- cannot grow the queue unbounded.
local function DeferError(errorType, message, stack, locals)
	local messageKey = string.format("%s\n%s", message, stack or "");

	-- Secret message keys cannot be used for duplicate matching; see
	-- ScriptErrorsFrameMixin:DisplayMessageInternal.
	local isMessageKeyMatchingAllowed = not issecretvalue(messageKey);

	if isMessageKeyMatchingAllowed then
		local deferredError = deferredErrorsSeen[messageKey];
		if deferredError then
			deferredError.count = deferredError.count + 1;
			return;
		end
	end

	if #deferredErrors >= maxDeferredErrors then
		return;
	end

	local deferredError = {
		errorType = errorType,
		message = message,
		stack = stack,
		locals = locals,
		count = 1,
		time = date(),
	};

	table.insert(deferredErrors, deferredError);

	if isMessageKeyMatchingAllowed then
		deferredErrorsSeen[messageKey] = deferredError;
	end
end

local function DispatchDeferredErrors()
	if #deferredErrors == 0 then
		return;
	end

	local errors = deferredErrors;
	deferredErrors = {};
	deferredErrorsSeen = {};

	for _, deferredError in ipairs(errors) do
		DispatchError(deferredError.errorType, deferredError.message, deferredError.stack, deferredError.locals, deferredError.count, deferredError.time);
	end
end

ScriptErrorsEventFrame = CreateFrame("Frame");

ScriptErrorsEventFrame:SetScript("OnEvent", function(self, event, ...)
	if event == "SCRIPT_ERROR" then
		local errorType, message, stack, locals = ...;
		if ShouldDeferDisplayUntilCombatEnds() then
			DeferError(errorType, message, stack, locals);
		else
			-- Dispatch anything still deferred first so errors display in the
			-- order they occurred.
			DispatchDeferredErrors();
			DispatchError(errorType, message, stack, locals);
		end
	elseif event == "PLAYER_REGEN_DISABLED" then
		playerInCombat = true;
	elseif event == "PLAYER_REGEN_ENABLED" then
		playerInCombat = false;
		DispatchDeferredErrors();
	end
end);

ScriptErrorsEventFrame:RegisterEvent("SCRIPT_ERROR");

-- Combat is impossible at glues, so don't register for combat events there in
-- case registering events that cannot possibly fire ever becomes an error.
-- While unregistered the queue stays out of combat and dispatches freely.
if not C_Glue.IsOnGlueScreen() then
	-- Seed from the lockdown state so a UI reload during combat still defers.
	playerInCombat = InCombatLockdown();
	ScriptErrorsEventFrame:RegisterEvent("PLAYER_REGEN_DISABLED");
	ScriptErrorsEventFrame:RegisterEvent("PLAYER_REGEN_ENABLED");
end

-- Handlers are called as handler(errorType, message, stack, locals, count, time)
-- whenever a script error should be shown. Count is how many times the error
-- occurred and time is when it first occurred; both are nil when an error is
-- dispatched immediately rather than replayed from the queue.
function ScriptErrorsDisplayQueue.RegisterDisplayHandler(handler)
	table.insert(displayHandlers, handler);
end
