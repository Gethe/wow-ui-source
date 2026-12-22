-- The tools that show the log, such as the Developer Console and Developer Log, register with C_Log as servicers. Code that
-- needs to put a command in front of the user or clear the log calls C_Log and does not depend on any of the tools.
-- Writing a message to the log is done with the functions of C_Log that are implemented natively, such as
-- C_Log.LogMessage, which reach every tool through the log.
--
-- A servicer is a table with any of the methods listed below. The first parameter of each is the servicer.
--
-- Requests that go to every servicer:
--   Clear()
--
-- Requests that go to the servicers in order of priority until one handles it, by returning anything other than nil.
-- Return true when there is no other value, and false when it handled the request but there is no value to return, such
-- as a last command when nothing was executed yet. A servicer that is not in use returns nil, so that the next one
-- handles it.
--   Open(), Close(), OpenCommandLine()
--   EnterCommand(command, execute)  Places the command in the command line, or executes it if execute is true.
--   ExecuteCommand(command)         Executes the command without opening the servicer.
--   GetCommandText()                The text of the command line.
--   GetLastCommand()                The command that was executed last.
local servicers = {};

-- A servicer with a higher priority is asked first. Servicers with the same priority are asked in the order that they
-- registered.
function C_Log.RegisterServicer(servicer, priority)
	table.insert(servicers, {servicer = servicer, priority = priority or 0, order = #servicers});

	table.sort(servicers, function(lhs, rhs)
		if lhs.priority ~= rhs.priority then
			return lhs.priority > rhs.priority;
		end

		return lhs.order < rhs.order;
	end);
end

local function Broadcast(methodName, ...)
	for index, entry in ipairs(servicers) do
		local servicer = entry.servicer;
		local method = servicer[methodName];
		if method then
			method(servicer, ...);
		end
	end
end

-- Returns what the first servicer that handles the request returned.
local function RouteToFirst(methodName, ...)
	for index, entry in ipairs(servicers) do
		local servicer = entry.servicer;
		local method = servicer[methodName];
		if method then
			local result = method(servicer, ...);
			if result ~= nil then
				return result;
			end
		end
	end

	return nil;
end

function C_Log.Clear()
	Broadcast("Clear");
end

function C_Log.Open()
	return RouteToFirst("Open") == true;
end

function C_Log.Close()
	return RouteToFirst("Close") == true;
end

function C_Log.OpenCommandLine()
	return RouteToFirst("OpenCommandLine") == true;
end

function C_Log.EnterCommand(command, execute)
	if RouteToFirst("EnterCommand", command, execute) then
		return;
	end

	-- Nothing can show the command, so only executing it is possible.
	if execute then
		ConsoleExec(command, true);
	end
end

function C_Log.ExecuteCommand(command)
	if not RouteToFirst("ExecuteCommand", command) then
		ConsoleExec(command, true);
	end
end

function C_Log.GetCommandText()
	return RouteToFirst("GetCommandText") or "";
end

function C_Log.GetLastCommand()
	local lastCommand = RouteToFirst("GetLastCommand");

	-- A servicer returns false when it handled the request and has no command.
	return lastCommand or nil;
end

function C_Log.RepeatLastCommand()
	local lastCommand = C_Log.GetLastCommand();
	if type(lastCommand) == "string" then
		ConsoleExec(lastCommand);
	end
end
