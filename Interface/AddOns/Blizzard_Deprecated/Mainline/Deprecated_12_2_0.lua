-- These are functions that were deprecated and will be removed in the future.
-- Please upgrade to the updated APIs as soon as possible.

if not GetCVarBool("loadDeprecationFallbacks") then
	return;
end

C_HousingBasicMode.IsGridSnapEnabled = C_HousingDecor.IsGridSnapEnabled;
C_HousingBasicMode.SetGridSnapEnabled = C_HousingDecor.SetGridSnapEnabled;

C_HousingBasicMode.IsGridVisible = C_HousingDecor.IsGridEnabled;
C_HousingBasicMode.SetGridVisible = C_HousingDecor.SetGridEnabled;

C_HousingExpertMode.IsGridVisible = C_HousingDecor.IsGridEnabled;
C_HousingExpertMode.SetGridVisible = C_HousingDecor.SetGridEnabled;

PetDefensiveMode = PetDefensiveAssistMode;
