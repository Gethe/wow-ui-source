Spell = {};
SpellMixin = {};

--[[static]] function Spell:CreateFromSpellID(spellID)
	local spell = CreateFromMixins(SpellMixin);
	spell:SetSpellID(spellID);
	return spell;
end

function SpellMixin:SetSpellID(spellID)
	self:Clear();
	self.spellID = spellID;
end

function SpellMixin:GetSpellID()
	return self.spellID;
end

function SpellMixin:Clear()
	self.spellID = nil;
end

function SpellMixin:IsSpellEmpty()
	local spellID = self:GetSpellID();
	return not spellID or not C_Spell.DoesSpellExist(spellID);
end

-- Spell API
-- SpellSparseRemoval - Spell data is always loaded; kept for addon compatibility.
function SpellMixin:IsSpellDataCached()
	if not self:IsSpellEmpty() then
		return C_Spell.IsSpellDataCached(self:GetSpellID());
	end
	return true;
end

-- SpellSparseRemoval - Spell data is never evicted; kept for ContinuableContainer and addon compatibility.
function SpellMixin:IsDataEvictable()
	return false;
end

function SpellMixin:GetSpellName()
	return (C_Spell.GetSpellName(self:GetSpellID()));
end

function SpellMixin:GetSpellTexture()
	return (C_Spell.GetSpellTexture(self:GetSpellID()));
end

function SpellMixin:GetSpellSubtext()
	return C_Spell.GetSpellSubtext(self:GetSpellID());
end

function SpellMixin:GetSpellDescription()
	return C_Spell.GetSpellDescription(self:GetSpellID());
end

function SpellMixin:GetSpellDescriptionForItemLocation(itemLocation)
	return C_Spell.GetSpellDescriptionForItemLocation(self:GetSpellID(), itemLocation);
end

-- SpellSparseRemoval - Spell data is always loaded, so the callback runs before this returns; kept for addon compatibility.
-- Add a callback to be executed when spell data is loaded, if the spell data is already loaded then execute it immediately
function SpellMixin:ContinueOnSpellLoad(callbackFunction)
	if type(callbackFunction) ~= "function" or self:IsSpellEmpty() then
		error("Usage: NonEmptySpell:ContinueOnLoad(callbackFunction)", 2);
	end

	SpellEventListener:AddCallback(self:GetSpellID(), callbackFunction);
end

-- SpellSparseRemoval - Spell data is always loaded, so the callback runs before this returns; kept for addon compatibility.
-- Same as ContinueOnSpellLoad, except it returns a function that when called will cancel the continue
function SpellMixin:ContinueWithCancelOnSpellLoad(callbackFunction)
	if type(callbackFunction) ~= "function" or self:IsSpellEmpty() then
		error("Usage: NonEmptySpell:ContinueWithCancelOnSpellLoad(callbackFunction)", 2);
	end

	return SpellEventListener:AddCancelableCallback(self:GetSpellID(), callbackFunction);
end

-- Generic aliases for use with ContinuableContainer
-- SpellSparseRemoval - Resolves immediately; kept for ContinuableContainer and addon compatibility.
function SpellMixin:ContinueWithCancelOnRecordLoad(callbackFunction)
	return self:ContinueWithCancelOnSpellLoad(callbackFunction);
end

-- SpellSparseRemoval - Spell data is always loaded; kept for ContinuableContainer and addon compatibility.
function SpellMixin:IsRecordDataCached()
	return self:IsSpellDataCached();
end
