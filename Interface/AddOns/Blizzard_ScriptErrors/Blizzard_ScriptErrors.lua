local function RemoveKStrings(str)
	return (string.gsub(str, "|([kK])", "%1"));
end

local RemoveKStringsDelegate = CreateSecureDelegate(RemoveKStrings);

local function GetErrorData()
	-- Example of how debug stack level is calculated
	-- Current stack: [1, 2, 3, 4, 5] (current function is at 1, total current height is 5)
	-- Stack at time of error: [1, 2] (these are currently now index 4 and 5, but at the time of error the stack height is 2)
	-- To calcuate the level to debug (4): curentStackHeight - (errorStackHeight - 1) = 5 - (2 - 1) = 4
	local currentStackHeight = GetCallstackHeight();
	local errorCallStackHeight = GetErrorCallstackHeight();
	local errorStackOffset = errorCallStackHeight and (errorCallStackHeight - 1);
	local debugStackLevel = currentStackHeight - (errorStackOffset or 0);
	local skipFunctionsAndUserdata = true;

	local stack = debugstack(debugStackLevel);
	local locals = debuglocals(debugStackLevel, skipFunctionsAndUserdata);
	locals = RemoveKStringsDelegate(locals);

	return stack, locals;
end

local function HandleLuaError(errorMessage)
	local stack, locals = GetErrorData();
	local formattedMessage = string.format("Lua Error: %s\n%s", errorMessage, stack);

	-- If execution is tainted then we can't pass secret messages into the crash report frame text.
	if canaccessvalue(formattedMessage) then
		addframetext(formattedMessage);
	end

	-- Report the error through the deferred script error queue: it is logged and delivered to
	-- consumers through the SCRIPT_ERROR event. The Add API accepts conditional secrets.
	C_ScriptErrors.Add(Enum.ScriptErrorType.Lua, errorMessage, stack, locals);

	if ProcessExceptionClient then
		-- Skip HandleLuaError and the C++ error handler
		local framesToSkip = 2;
		ProcessExceptionClient(string.format("%s\nLocals: %s", errorMessage or "", locals or ""), errorMessage, framesToSkip);
	end
end

seterrorhandler(HandleLuaError);
