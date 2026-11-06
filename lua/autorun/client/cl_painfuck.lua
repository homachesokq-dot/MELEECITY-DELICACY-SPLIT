surface.CreateFont("HG_PainFuck", {
	font = "Times New Roman",
	size = ScreenScale(76),
	weight = 900,
	antialias = true
})

local vignetteShader = Material("effects/shaders/zb_vignette")
local grainShader = Material("effects/shaders/zb_grain")

local active = false
local startTime = 0
local lastK = 0
local kCount = 0
local maxK = 0
local endTime = 0

local START_DELAY = 0.5
local K_INTERVAL = 0.15
local FIRE_FLASH_AT = 0.35
local FIRE_FLASH = 0.18
local END_AFTER = 0.6

local function Stop()
	active = false
	startTime = 0
	lastK = 0
	kCount = 0
	maxK = 0
	endTime = 0
end

net.Receive("HG_PainFuckStart", function()
	local serverMaxK = net.ReadUInt(8)
	local duration = net.ReadFloat()

	active = true
	startTime = CurTime()
	lastK = startTime + START_DELAY
	kCount = 0
	maxK = serverMaxK
	endTime = startTime + duration
end)

net.Receive("HG_LobotomyAbort", function()
	Stop()
end)

hook.Add("Think", "HG_PainFuckThink", function()
	if not active then return end

	local now = CurTime()

	if kCount < maxK and now >= lastK + K_INTERVAL then
		while kCount < maxK and now >= lastK + K_INTERVAL do
			kCount = kCount + 1
			lastK = lastK + K_INTERVAL
		end
	end

	if now >= endTime + END_AFTER then
		Stop()
	end
end)

hook.Add("DrawOverlay", "HG_PainFuckDraw", function()
	if not active then return end

	local now = CurTime()
	local word = "FUCK" .. string.rep("K", kCount)
	local count = #word
	local panic = maxK > 0 and (kCount / maxK) or 0
	local fadeOut = math.Clamp((endTime + END_AFTER - now) / 0.2, 0, 1)
	local alpha = 255 * fadeOut

	local k = math.Clamp(panic, 0, 1)

	render.UpdateScreenEffectTexture()

	vignetteShader:SetFloat("$c2_x", now + 10000)
	vignetteShader:SetFloat("$c0_z", 0.35 + 0.35 * k)
	vignetteShader:SetFloat("$c1_y", 1.2 + 1.3 * k)

	render.SetMaterial(vignetteShader)
	render.DrawScreenQuad()

	grainShader:SetFloat("$c2_x", now + 10000)
	grainShader:SetFloat("$c0_y", 0.8)
	grainShader:SetFloat("$c0_z", 1.5)
	grainShader:SetFloat("$c1_x", 0.12 + 0.22 * k)
	grainShader:SetFloat("$c1_y", 0.2 + 0.3 * k)

	render.SetMaterial(grainShader)
	render.DrawScreenQuad()

	if now >= endTime + FIRE_FLASH_AT and now <= endTime + FIRE_FLASH_AT + FIRE_FLASH then
		local f = 1 - (now - endTime - FIRE_FLASH_AT) / FIRE_FLASH
		surface.SetDrawColor(190, 0, 0, 200 * f)
		surface.DrawRect(0, 0, ScrW(), ScrH())
	end

	surface.SetFont("HG_PainFuck")

	local spacing = ScreenScale(2)
	local widths = {}
	local fuckWidth = 0

	for i = 1, count do
		local w = surface.GetTextSize(string.sub(word, i, i))
		widths[i] = w

		if i <= 4 then
			fuckWidth = fuckWidth + w

			if i < 4 then
				fuckWidth = fuckWidth + spacing
			end
		end
	end

	local x = ScrW() * 0.36 - fuckWidth * 0.5
	local y = ScrH() * 0.45

	local shake = ScreenScale(2.4) * k

	for i = 1, count do
		local char = string.sub(word, i, i)

		local floatY = math.sin(now * 1.3 + i * 0.9) * ScreenScale(0.8)
		local ox = (math.random() - 0.5) * shake
		local oy = (math.random() - 0.5) * shake + floatY

		if i > 4 then
			local age = now - (startTime + START_DELAY + (i - 4) * K_INTERVAL)

			if age >= 0 and age < 0.2 then
				local pop = 1 - age / 0.2
				oy = oy - pop * ScreenScale(22)
			end
		end

		local pulse = math.sin(now * 2.2 + i * 0.6) * 0.5 + 0.5
		local radius = ScreenScale(1.4) * (0.6 + pulse)
		local glowAlpha = (45 + pulse * 60) * fadeOut * (0.55 + k * 0.45)

		for j = 0, 7 do
			local ang = math.pi * 2 * j / 8

			draw.SimpleText(char, "HG_PainFuck", x + ox + math.cos(ang) * radius, y + oy + math.sin(ang) * radius, Color(255, 40, 40, glowAlpha))
		end

		draw.SimpleText(char, "HG_PainFuck", x + ox, y + oy, Color(215, 10, 10, alpha))

		x = x + widths[i] + spacing
	end
end)

hook.Add("PlayerSpawn", "HG_PainFuckReset", function(ply)
	if ply == LocalPlayer() then Stop() end
end)

hook.Add("PlayerDeath", "HG_PainFuckReset", function(ply)
	if ply == LocalPlayer() then Stop() end
end)
