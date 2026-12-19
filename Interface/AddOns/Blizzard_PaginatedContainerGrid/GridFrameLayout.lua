local GridLayoutStyle = import('.GridLayoutStyle');

--[[
	Custom Grid layout for use with Blizzard_PagedContent.

	Its most important attribute is supporting "HeadersBelow". Header frames
	must be displayed below the current page. Because this layout is so coupled
	to this addon, it's best to just leave it here, since it's got a few hacks.

	This layout must support changing its layout in response
	to PaginatedGridMixin:SetLayoutStyle(), so it cannot have separate xml
	templates.
]]
local GridFrameLayout = CreateFromMixins(PagedCellSizeGridContentFrameMixin);

function GridFrameLayout:WantsSpacerBetweenGroups()
	if self.shouldUseSpacerBetweenGroups ~= nil then
		return self.shouldUseSpacerBetweenGroups;
	end

	return PagedCellSizeGridContentFrameMixin.WantsSpacerBetweenGroups(self);
end

function GridFrameLayout:InitializeElementSplit(splitData, viewFrame)
	PagedCellSizeGridContentFrameMixin.InitializeElementSplit(self, splitData, viewFrame);
	self.dockedHeaderData = {};
	self.dockedHeaderLayout = AnchorUtil.CreateGridLayout(
		GridLayoutMixin.Direction.LeftToRight, self.viewLayout.stride, self.xPadding, self.yPadding);
end

function GridFrameLayout:ProcessElement(splitData, elementData, elementIndex, isHeader, isFiller, dataGroup)
	elementData.isHeader = isHeader
	elementData.isFiller = isFiller;
	if self:GetLayoutStyle() == GridLayoutStyle.HeadersBelow and isHeader then
		table.insert(self.dockedHeaderData, elementData);
		return;
	end
	PagedCellSizeGridContentFrameMixin.ProcessElement(
		self, splitData, elementData, elementIndex, isHeader, isFiller, dataGroup);
end

function GridFrameLayout:PostCurrentPageDisplay()
	PagedCellSizeGridContentFrameMixin.PostCurrentPageDisplay(self);

	if self:GetLayoutStyle() == GridLayoutStyle.HeadersBelow then
		local headerFrames = {};
		for _, headerElementData in ipairs(self.dockedHeaderData) do
			local elementTemplateInfo = self:InternalGetTemplateInfo(headerElementData.templateKey);
			local elementPool = self.framePoolCollection:GetOrCreatePool(elementTemplateInfo.type, nil, 
				elementTemplateInfo.template, elementTemplateInfo.resetFunc, nil, headerElementData.templateKey);
			local elementFrame, isNew = elementPool:Acquire();
			table.insert(self:GetFrames(), elementFrame);
			self:ProcessElementFrame(elementFrame, headerElementData, -1);
			elementFrame:SetParent(self);
			elementFrame.isNew = isNew;
			table.insert(headerFrames, elementFrame);
			elementFrame.GetElementData = function()
				return headerElementData;
			end;
		end

		if #headerFrames == 0 then
			return;
		end

		local gridWidth = (#headerFrames * headerFrames[1]:GetWidth()) + ((#headerFrames - 1) * self.xPadding);

		-- AnchorUtil doesn't support centering a grid agnostic of that grid's size. It places the first item,
		-- and subsequent items are placed relative to that initial anchor. So the grid must calculate the initial
		-- anchor's location based on configuration. There are many ways to orient this, but they're all cludgy.
		local firstHeaderOffsetY = -self._headersBelowOffset;
		local firstHeaderOffsetX = -math.ceil(gridWidth * 0.5)
		local dockedHeadersAnchor = AnchorUtil.CreateAnchor("TOPLEFT", self, "BOTTOM", firstHeaderOffsetX, firstHeaderOffsetY);
		self.dockedHeaderLayout.stride = #headerFrames;
		AnchorUtil.GridLayout(headerFrames, dockedHeadersAnchor, self.dockedHeaderLayout);
		-- Just as in base class, initialize entries after they are laid out.
		for _, elementFrame in ipairs(headerFrames) do
			if elementFrame.GetElementData then
				local elementData = elementFrame.GetElementData();
				local elementTemplateInfo = self:InternalGetTemplateInfo(elementData.templateKey);
				if elementTemplateInfo.initFunc then
					elementTemplateInfo.initFunc(elementFrame, elementData);
				end
			end
			elementFrame:Show();
		end
	end
end

function GridFrameLayout:GoToElementByPredicate(predicateFunc)
	if self:GetLayoutStyle() == GridLayoutStyle.HeadersBelow and self.dockedHeaderData then
		for _, headerElementData in ipairs(self.dockedHeaderData) do
			if predicateFunc(headerElementData) then
				-- Standard "GoTo" sets the page to the view where this element is located. In HeadersBelow,
				-- this element is on every page. Instead, set the page to that of the first element of this 
				-- header's section content. If no element is found, then there's nothing to jump to anyway,
				-- so this will safely no-op.
				PagedContentFrameBaseMixin.GoToElementByPredicate(self, function(elementData)
					return not elementData.isHeader and elementData.containerId == headerElementData.id and elementData.containerSlotId == 1;
				end);
				-- After setting the paged view, proceed to the header element itself.
				local templateInfo = self:InternalGetTemplateInfo(headerElementData.templateKey);
				return self:GetElementFrameByPredicateAndTemplate(predicateFunc, templateInfo.template, headerElementData.templateKey);
			end
		end
	end

	return PagedContentFrameBaseMixin.GoToElementByPredicate(self, predicateFunc);
end

return GridFrameLayout;
