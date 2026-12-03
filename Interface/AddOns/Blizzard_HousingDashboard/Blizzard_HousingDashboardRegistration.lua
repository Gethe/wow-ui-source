do
	local attributes = 
	{ 
		area = "left",
		pushable = 0,
		extraWidthFunc = HousingDashboardFrameMixin.GetPanelExtraWidth,
	};
	RegisterUIPanel(HousingDashboardFrame, attributes);

	local visitCodeAttributes = 
	{ 
		area = "centerOrLeft",
		pushable = 1,
	};
	RegisterUIPanel(HousingVisitCodeFrame, visitCodeAttributes);

	local showcaseSubmitAttributes = 
	{ 
		area = "centerOrLeft",
		pushable = 1,
	};
	RegisterUIPanel(HousingSubmitShowcaseFrame, showcaseSubmitAttributes);

	local showcaseViewSubmissionAttributes =
	{
		area = "centerOrLeft",
		pushable = 1,
	};
	RegisterUIPanel(HousingViewShowcaseSubmissionFrame, showcaseViewSubmissionAttributes);
end