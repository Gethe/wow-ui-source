SettingsElementHierarchyMixin = {};

-- When adding a parent setting that is informed by children settings, set commit orders so that the parent setting is committed last. See CLASS-35305.
function SettingsElementHierarchyMixin:SetParentInitializer(parentInitializer, modifyPredicate)
	assert(parentInitializer);
	if parentInitializer == self then
		error("SettingsListElementInitializer:SetParentInitializer initializer cannot be self.");
	end

	self.parentInitializer = parentInitializer;

	if modifyPredicate then
		self:AddModifyPredicate(modifyPredicate);
	end
end

function SettingsElementHierarchyMixin:GetParentInitializer()
	return self.parentInitializer;
end

function SettingsElementHierarchyMixin:AddModifyPredicate(func)
	if not self.modifyPredicates then
		self.modifyPredicates = {};
	end
	table.insert(self.modifyPredicates, func);
end

function SettingsElementHierarchyMixin:GetModifyPredicates()
	return self.modifyPredicates;
end

function SettingsElementHierarchyMixin:EvaluateModifyPredicates()
	local prereqs = self:GetModifyPredicates();
	if prereqs then
		for index, prereq in ipairs(prereqs) do
			if not prereq() then
				return false;
			end
		end
	end
	return true;
end

function SettingsElementHierarchyMixin:GetEvaluateStateFrameEvents()
	return self.evaluateStateFrameEvents;
end

function SettingsElementHierarchyMixin:AddEvaluateStateFrameEvent(event)
	if not self.evaluateStateFrameEvents then
		self.evaluateStateFrameEvents = {};
	end
	table.insert(self.evaluateStateFrameEvents, event);
end

function SettingsElementHierarchyMixin:GetGameEventCallbacks()
	return self.gameEventCallbacks;
end

-- The callback is invoked as callback(control, ...) only while a control is acquired for this initializer.
function SettingsElementHierarchyMixin:OnGameEvent(event, callback)
	if not self.gameEventCallbacks then
		self.gameEventCallbacks = {};
	end
	table.insert(self.gameEventCallbacks, {event = event, callback = callback});
end

-- Registers the OnGameEvent callbacks when the control is acquired (Init). They are unregistered through control.cbrHandles when the control is released.
-- Callbacks receive the control followed by the event arguments.
function SettingsElementHierarchyMixin:RegisterGameEventCallbacks(control)
	local gameEventCallbacks = self:GetGameEventCallbacks();
	if not gameEventCallbacks then
		return;
	end

	for index, gameEventCallback in ipairs(gameEventCallbacks) do
		local function OnGameEvent(owner, ...)
			gameEventCallback.callback(control, ...);
		end
		-- No owner is passed so the registry generates a unique one; a shared owner would replace other callbacks for the same event.
		control.cbrHandles:AddHandle(EventRegistry:RegisterFrameEventAndCallbackWithHandle(gameEventCallback.event, OnGameEvent));
	end
end

function SettingsElementHierarchyMixin:GetEvaluateStateCVars()
	return self.evaluateStateCVars;
end

function SettingsElementHierarchyMixin:AddEvaluateStateCVar(cvar)
	if not self.evaluateStateCVars then
		self.evaluateStateCVars = {};
	end
	table.insert(self.evaluateStateCVars, cvar);
end
