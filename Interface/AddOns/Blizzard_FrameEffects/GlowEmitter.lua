GlowEmitterMixin = {}

GlowEmitterMixin.Anims =
{
	FadeAnim = 1,
	FaintFadeAnim = 2,
	NPE_RedButton_GreenGlow = 3,
	GreenGlow = 4,
	CalloutGlow = 5,
};

-- Callout glow outlines the whole target, so it is sized around the target instead of centered on it like the other anims.
local CALLOUT_GLOW_DEFAULT_OUTSET = 8;

function GlowEmitterMixin:OnLoad()
	self.anims = {
		[GlowEmitterMixin.Anims.FadeAnim] = self.FadeAnim,
		[GlowEmitterMixin.Anims.FaintFadeAnim] = self.FaintFadeAnim,
		[GlowEmitterMixin.Anims.NPE_RedButton_GreenGlow] = self.NPE_RedButton_GreenGlow,
		[GlowEmitterMixin.Anims.GreenGlow] = self.GreenGlow,
		[GlowEmitterMixin.Anims.CalloutGlow] = self.CalloutGlow,
	};

	self.NineSlice:SetBorderBlendMode("ADD");
end

function GlowEmitterMixin:Play(animType)
	local anim = self.anims[animType];
	assert(anim, string.format("Missing an animation for animType %d", animType));
	anim:Play();
end

GlowEmitterFactory = CreateFromMixins(EffectFactoryMixin);

function GlowEmitterFactory:Attach(frame, target, offsetX, offsetY, width, height)
	EffectFactoryMixin.Attach(self, frame, target, offsetX, offsetY, width, height);

	if offsetX == nil then
		offsetX = 12;
	end

	if offsetY == nil then
		offsetY = 0;
	end

	if width then
		frame:SetPoint("CENTER");
	else
		frame:SetPoint("LEFT", target, -offsetX, offsetY);
		frame:SetPoint("RIGHT", target, offsetX, offsetY);
	end
end

-- Outsets the glow from the target by outsetX/outsetY (default 8), then moves it by shiftX/shiftY without resizing it.
function GlowEmitterFactory:ShowCalloutGlow(target, outsetX, outsetY, shiftX, shiftY)
	if self:HasExisting(target) then
		return;
	end

	outsetX = outsetX or CALLOUT_GLOW_DEFAULT_OUTSET;
	outsetY = outsetY or CALLOUT_GLOW_DEFAULT_OUTSET;
	shiftX = shiftX or 0;
	shiftY = shiftY or 0;

	local frame = self.pool:Acquire();
	frame.target = target;

	EffectFactoryMixin.Attach(self, frame, target);
	frame:SetPoint("TOPLEFT", target, "TOPLEFT", -outsetX + shiftX, outsetY + shiftY);
	frame:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", outsetX + shiftX, -outsetY + shiftY);

	frame.CalloutNineSlice:Show();
	frame:Show();
	frame:Play(GlowEmitterMixin.Anims.CalloutGlow);
end

-- The callout piece is hidden by default, so hide it again before the frame is reused by another anim.
function GlowEmitterFactory:Hide(target)
	local frame = self:GetExisting(target);
	if frame then
		frame.CalloutNineSlice:Hide();
	end
	EffectFactoryMixin.Hide(self, target);
end

GlowEmitterFactory:Init("Frame", "GlowEmitterTemplate");
