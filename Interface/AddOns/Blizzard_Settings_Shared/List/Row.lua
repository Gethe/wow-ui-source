-- Base of every row built from a settings initializer, whether or not it is an element with Text/Tooltip children
-- (section headers and expandable sections are rows, list elements are rows). It owns the callback handles that
-- are registered while the row is acquired, the initializer's OnGameEvent callbacks, and the new tag.
SettingsRowMixin = CreateFromMixins(SettingsNewTagFrameMixin);

function SettingsRowMixin:OnLoad()
	self.cbrHandles = Settings.CreateCallbackHandleContainer();
end

function SettingsRowMixin:Init(initializer)
	assertsafe(self.cbrHandles:IsEmpty(), "Settings row was initialized without being released.");
	initializer:RegisterGameEventCallbacks(self);
end

function SettingsRowMixin:Release()
	self.cbrHandles:Unregister();
end

function SettingsRowMixin:NarrationGetIndexInfo()
	-- ScrollBox assigns a NarrationGetIndexInfo closure in AssignAccessors if there isn't
	-- a custom override already. Settings rows use custom index logic embedded in context
	-- (or opt out entirely) to get the ordering the way we want, so no index info should be returned here.
	return nil;
end
