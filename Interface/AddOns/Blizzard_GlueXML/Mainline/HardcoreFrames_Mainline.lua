HardcorePopUpAcceptButtonMixin = {};

function HardcorePopUpAcceptButtonMixin:OnClick()
	-- Shared with the character creation warning, which must continue creating the character.
	-- The realm warning has nothing to continue, so accepting it only closes the popup.
	if self:GetParent().screen ~= HARDCORE_POPUP_SCREEN.REALM_SELECT then
		CharacterCreateFrame:NavForward();
	end
	self:GetParent():Hide();
end

function HardcorePopUpDeclineButtonMixin:OnClick()
	local screen = self:GetParent().screen;
	self:GetParent():Hide();
	if screen == HARDCORE_POPUP_SCREEN.REALM_SELECT then
		CharacterSelectUtil.ChangeSuperDistrict(nil);
	end
end
