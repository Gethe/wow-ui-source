function CharacterSelectFrameMixin:ConfigureCharacterListSearchBoxGamepad()
	local searchBox = CharacterSelectUI.VisibilityFramesContainer.CharacterList.SearchBox;
	local point, relativeTo, relativePoint, _x, y = searchBox:GetPoint();
	searchBox:SetPoint(point, relativeTo, relativePoint, 40, y);
	searchBox:SetWidth(299);
end
