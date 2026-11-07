if not CLIENT then return end

local FONT_SIZES = {16, 19, 22, 25, 28, 31}
local FONT_NAMES = {}
local MAX_LINES = 4
local GAP = ScreenScaleH(2)
local FADE_IN = 0.55
local FADE_OUT = 0.5
local CHARS = "abcdefghijklmnopqrstuvwxyz "
local ATLAS_PAD = 3

for i = 1, #FONT_SIZES do
	local name = "HG_OtrubDiagnosis_" .. FONT_SIZES[i]

	surface.CreateFont(name, {
		font = "Veteran Typewriter",
		size = ScreenScaleH(FONT_SIZES[i]),
		weight = 500,
		antialias = true
	})

	FONT_NAMES[i] = name
end

local DIAGNOSES = {
	{priority = 100, text = "cardiac arrest", test = function(org)
		return (org.pulse or 70) <= 0 or (org.heartbeat or 70) <= 0
	end},
	{priority = 96, text = "respiratory failure", test = function(org)
		return org.lungsfunction == false
	end},
	{priority = 94, text = "traumatic amputation", test = function(org)
		return org.llegamputated or org.rlegamputated or org.larmamputated or org.rarmamputated or org.headamputated
	end},
	{priority = 92, text = "incurable brain damage", test = function(org)
		return (org.brain or 0) >= 0.5
	end},
	{priority = 74, text = "traumatic brain injury", test = function(org)
		local brain = org.brain or 0
		return brain >= 0.2 and brain < 0.5
	end},
	{priority = 90, text = "terminal blood loss", test = function(org)
		return (org.blood or 5000) < 1600
	end},
	{priority = 86, text = "severe hypovolemia", test = function(org)
		local blood = org.blood or 5000
		return blood >= 1600 and blood < 2400
	end},
	{priority = 54, text = "hypovolemia", test = function(org)
		local blood = org.blood or 5000
		return blood >= 2400 and blood < 2900
	end},
	{priority = 82, text = "cerebral hypoxia", test = function(org)
		return org.o2 and (org.o2[1] or 30) < 10
	end},
	{priority = 80, text = "carbon monoxide poisoning", test = function(org)
		return (org.CO or 0) > 10
	end},
	{priority = 78, text = "severe concussion", test = function(org)
		return (org.concussion or 0) > 2.5
	end},
	{priority = 76, text = "traumatic shock", test = function(org)
		return (org.shock or 0) >= 60
	end},
	{priority = 72, text = "profound hypothermia", test = function(org)
		return (org.temperature or 36.7) < 33
	end},
	{priority = 56, text = "hypothermia", test = function(org)
		local temperature = org.temperature or 36.7
		return temperature >= 33 and temperature < 35
	end},
	{priority = 70, text = "uncontrolled hemorrhage", test = function(org)
		return (org.bleed or 0) > 10
	end},
	{priority = 58, text = "severe hemorrhage", test = function(org)
		local bleed = org.bleed or 0
		return bleed > 4 and bleed <= 10
	end},
	{priority = 50, text = "critical condition", test = function(org)
		return org.critical == true
	end}
}

local BASE_FONTS = {4, 3, 2, 1}
local REBUILD_COOLDOWN = 0.4
local MAX_ENTRIES = 700

local atlasCache = {}
local entries = {}
local lastKey = nil
local lastWidth = 0
local lastHeight = 0
local lastBuild = -1000
local wasOtrub = false

local function Noise(seed, index)
	local value = math.sin(seed * 0.0131 + index * 12.9898) * 43758.5453
	return value - math.floor(value)
end

local function Hash(text)
	local value = 5381

	for i = 1, #text do
		value = (value * 33 + string.byte(text, i)) % 2147483647
	end

	return value
end

local function GetAtlas(fontIndex)
	local cached = atlasCache[fontIndex]

	if cached then return cached end

	local font = FONT_NAMES[fontIndex]
	local glyphs = {}
	local cursor = ATLAS_PAD
	local maxHeight = 0

	surface.SetFont(font)

	for i = 1, #CHARS do
		local char = string.sub(CHARS, i, i)
		local charWidth, charHeight = surface.GetTextSize(char)

		glyphs[char] = {
			x = cursor,
			width = charWidth
		}

		cursor = cursor + charWidth + ATLAS_PAD

		if charHeight > maxHeight then
			maxHeight = charHeight
		end
	end

	local width = math.ceil(cursor + ATLAS_PAD)
	local height = math.ceil(maxHeight + ATLAS_PAD * 2)
	local name = "hg_otrub_diagnosis_atlas_" .. fontIndex .. "_" .. width .. "x" .. height
	local rt = GetRenderTarget(name, width, height)
	local material = CreateMaterial(name, "UnlitGeneric", {
		["$basetexture"] = rt:GetName(),
		["$translucent"] = "1",
		["$vertexcolor"] = "1",
		["$vertexalpha"] = "1",
		["$ignorez"] = "1"
	})

	render.PushRenderTarget(rt)
	render.Clear(0, 0, 0, 0, true, true)

	cam.Start2D()

	surface.SetFont(font)
	surface.SetTextColor(255, 255, 255, 255)

	for i = 1, #CHARS do
		local char = string.sub(CHARS, i, i)
		local glyph = glyphs[char]

		surface.SetTextPos(glyph.x, ATLAS_PAD)
		surface.DrawText(char)
	end

	cam.End2D()

	render.PopRenderTarget()

	for i = 1, #CHARS do
		local char = string.sub(CHARS, i, i)
		local glyph = glyphs[char]

		glyph.u0 = math.max((glyph.x - 1) / width, 0)
		glyph.u1 = math.min((glyph.x + glyph.width + 1) / width, 1)
		glyph.drawWidth = glyph.width + 2
	end

	local atlas = {
		material = material,
		glyphs = glyphs,
		height = height
	}

	atlasCache[fontIndex] = atlas

	return atlas
end

local function Collect(org)
	local found = {}

	for i = 1, #DIAGNOSES do
		local diagnosis = DIAGNOSES[i]

		if diagnosis.test(org) then
			found[#found + 1] = diagnosis
		end
	end

	table.sort(found, function(a, b)
		return a.priority > b.priority
	end)

	while #found > MAX_LINES do
		found[#found] = nil
	end

	return found
end

local function SetKey(found)
	local key = ""

	for i = 1, #found do
		key = key .. "|" .. found[i].text
	end

	return key
end

local function FadeAll(now)
	for i = 1, #entries do
		local entry = entries[i]

		if not entry.death then
			entry.death = now + (i - 1) * 0.004
		end
	end
end

local function BuildEntries(found, now)
	FadeAll(now)

	local layouts = {}
	local stackHeight = 0

	for lineIndex = 1, #found do
		local text = found[lineIndex].text
		local baseIndex = BASE_FONTS[lineIndex]
		local maxIndex = math.min(#FONT_NAMES, baseIndex + 1)
		local minIndex = math.max(1, baseIndex - 1)
		local seed = Hash(text) + lineIndex * 7919
		local squeeze = 0.5 + Noise(seed, 77) * 0.2
		local spacing = ScreenScaleH(0.7) * squeeze
		local letters = {}
		local cursor = 0
		local lineHeight = 0

		for i = 1, #text do
			local char = string.sub(text, i, i)
			local index = baseIndex
			local noise = Noise(seed, i)

			if noise > 0.7 then
				index = maxIndex
			elseif noise < 0.3 then
				index = minIndex
			end

			local atlas = GetAtlas(index)
			local glyph = atlas.glyphs[char] or atlas.glyphs[" "]
			local scale = squeeze * (0.9 + Noise(seed, i + 2000) * 0.2)
			local drawWidth = glyph.drawWidth * scale

			if char ~= " " then
				letters[#letters + 1] = {
					material = atlas.material,
					u0 = glyph.u0,
					u1 = glyph.u1,
					drawWidth = drawWidth,
					drawHeight = atlas.height,
					baseX = cursor + drawWidth * 0.5,
					offsetY = (Noise(seed, i + 3300) - 0.5) * ScreenScaleH(2.2),
					shade = 0.8 + Noise(seed, i + 500) * 0.2,
					phase = Noise(seed, i + 1700) * 6.283,
					speed = 0.65 + Noise(seed, i + 2100) * 0.7,
					bobX = ScreenScaleH(0.6 + Noise(seed, i + 2500) * 1.4),
					bobY = ScreenScaleH(1.1 + Noise(seed, i + 2900) * 2),
					birth = now + (lineIndex - 1) * 0.12 + (i - 1) * 0.012
				}
			end

			cursor = cursor + drawWidth + spacing

			if atlas.height > lineHeight then
				lineHeight = atlas.height
			end
		end

		local lineWidth = math.max(cursor - spacing, 0)
		local centerX = ScrW() * 0.5 + (Noise(seed, 91) - 0.5) * ScrW() * 0.06
		local left = centerX - lineWidth * 0.5

		for i = 1, #letters do
			local letter = letters[i]
			letter.baseX = left + letter.baseX
			letter.relativeY = lineHeight - letter.drawHeight * 0.5 + letter.offsetY
		end

		layouts[lineIndex] = {
			letters = letters,
			height = lineHeight
		}

		stackHeight = stackHeight + lineHeight

		if lineIndex < #found then
			stackHeight = stackHeight + GAP
		end
	end

	local top = ScrH() * 0.5 - stackHeight * 0.5

	for lineIndex = 1, #layouts do
		local layout = layouts[lineIndex]

		for i = 1, #layout.letters do
			local letter = layout.letters[i]

			letter.baseY = top + letter.relativeY
			entries[#entries + 1] = letter
		end

		top = top + layout.height + GAP
	end
end

local function UpdateEntries(org, now)
	local found = Collect(org)
	local key = SetKey(found)

	if key == lastKey and lastWidth == ScrW() and lastHeight == ScrH() then return end
	if now - lastBuild < REBUILD_COOLDOWN then return end

	lastKey = key
	lastWidth = ScrW()
	lastHeight = ScrH()
	lastBuild = now

	BuildEntries(found, now)
end

local function TrimEntries(now)
	for i = #entries, 1, -1 do
		local entry = entries[i]

		if entry.death and now > entry.death + FADE_OUT then
			table.remove(entries, i)
		end
	end

	while #entries > MAX_ENTRIES do
		table.remove(entries, 1)
	end
end

hook.Add("Think", "HG_OtrubDiagnosisThink", function()
	local ply = LocalPlayer()
	local org = IsValid(ply) and (ply.organism or ply.new_organism)
	local otrub = IsValid(ply) and ply:Alive() and org and org.otrub
	local now = CurTime()

	if otrub then
		if not wasOtrub then
			lastKey = nil
			lastWidth = 0
			lastHeight = 0
			lastBuild = -1000
		end

		UpdateEntries(org, now)
	elseif wasOtrub then
		FadeAll(now)
	end

	wasOtrub = otrub
	TrimEntries(now)
end)

hook.Add("DrawOverlay", "HG_OtrubDiagnosisDraw", function()
	if #entries == 0 then return end

	local now = CurTime()

	for i = 1, #entries do
		local entry = entries[i]
		local fadeIn = math.Clamp((now - entry.birth) / FADE_IN, 0, 1)
		local fadeOut = entry.death and math.Clamp((entry.death + FADE_OUT - now) / FADE_OUT, 0, 1) or 1
		local alpha = fadeIn * fadeOut

		if alpha > 0.004 then
			local floatX = math.cos(now * entry.speed * 0.7 + entry.phase * 1.7) * entry.bobX
			local floatY = math.sin(now * entry.speed + entry.phase) * entry.bobY
			local x = entry.baseX + floatX
			local y = entry.baseY + floatY
			local width = entry.drawWidth
			local height = entry.drawHeight
			local shade = entry.shade

			surface.SetMaterial(entry.material)
			surface.SetDrawColor(255, 255, 255, math.floor(14 * alpha))
			surface.DrawTexturedRectUV(x - width * 0.515, y - height * 0.515, width * 1.03, height * 1.03, entry.u0, 0, entry.u1, 1)
			surface.SetDrawColor(math.floor(228 * shade), math.floor(226 * shade), math.floor(220 * shade), math.floor(244 * alpha))
			surface.DrawTexturedRectUV(x - width * 0.5, y - height * 0.5, width, height, entry.u0, 0, entry.u1, 1)
		end
	end
end)
