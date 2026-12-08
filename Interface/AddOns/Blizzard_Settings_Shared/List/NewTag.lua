SettingsNewTagMixin = { };

function SettingsNewTagMixin:IsNewTagShown()
	if self.data.newTagID then
		return IsNewSettingInCurrentVersion(self.data.newTagID);
	end
end

function SettingsNewTagMixin:MarkSettingAsSeen()
	if self.data.newTagID then
		MarkNewSettingAsSeen(self.data.newTagID);
		return true;
	end
end

-- Frame side of the new tag: shows self.NewFeature and marks the setting as seen.
SettingsNewTagFrameMixin = {};

function SettingsNewTagFrameMixin:ApplyNewTag(initializer)
	local newTagShown = initializer:IsNewTagShown();
	self.NewFeature:SetShown(newTagShown);
	if newTagShown then
		initializer:MarkSettingAsSeen();
	end
end

-- For frames that are not driven by an initializer.
function SettingsNewTagFrameMixin:ApplyNewTagForVariable(variable)
	local newTagShown = IsNewSettingInCurrentVersion(variable);
	self.NewFeature:SetShown(newTagShown);
	if newTagShown then
		MarkNewSettingAsSeen(variable);
	end
end
