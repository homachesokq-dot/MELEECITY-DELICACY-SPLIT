if not SERVER then return end

local NO_VOICE = {
	mute = true,
	somniloquy = true,
	toothless = true,
}

local TRAITS = {
	{"mute", 8},
	{"somniloquy", 11},
	{"toothless", 11},
	{"normal", 70},
}

local UPPER = {
	["а"] = "А", ["б"] = "Б", ["в"] = "В", ["г"] = "Г", ["д"] = "Д",
	["е"] = "Е", ["ё"] = "Ё", ["ж"] = "Ж", ["з"] = "З", ["и"] = "И",
	["й"] = "Й", ["к"] = "К", ["л"] = "Л", ["м"] = "М", ["н"] = "Н",
	["о"] = "О", ["п"] = "П", ["р"] = "Р", ["с"] = "С", ["т"] = "Т",
	["у"] = "У", ["ф"] = "Ф", ["х"] = "Х", ["ц"] = "Ц", ["ч"] = "Ч",
	["ш"] = "Ш", ["щ"] = "Щ", ["ъ"] = "Ъ", ["ы"] = "Ы", ["ь"] = "Ь",
	["э"] = "Э", ["ю"] = "Ю", ["я"] = "Я",
}

local LISP = {
	["с"] = {"ш", "ф"},
	["С"] = {"Ш", "Ф"},
	["з"] = {"ж", "в"},
	["З"] = {"Ж", "В"},
	["ц"] = {"с", "ш"},
	["Ц"] = {"С", "Ш"},
	["ш"] = {"ш", "шш"},
	["Ш"] = {"Ш", "ШШ"},
	["ж"] = {"ж", "жж"},
	["Ж"] = {"Ж", "ЖЖ"},
	["т"] = {"ть", "д"},
	["Т"] = {"Ть", "Д"},
	["д"] = {"дь", "д"},
	["Д"] = {"Дь", "Д"},
}

local function RandomCaps(text)
	text = utf8.force(text)
	local chars = {}

	for _, code in utf8.codes(text) do
		local char = utf8.char(code)

		if math.random(3) == 1 then
			char = UPPER[char] or char
		end

		chars[#chars + 1] = char
	end

	return table.concat(chars)
end

local function Lisp(text)
	text = utf8.force(text)
	local chars = {}

	for _, code in utf8.codes(text) do
		local char = utf8.char(code)
		local variants = LISP[char]

		chars[#chars + 1] = variants and variants[math.random(#variants)] or char
	end

	return table.concat(chars)
end

local function PickTrait()
	local total = 0

	for _, trait in ipairs(TRAITS) do
		total = total + trait[2]
	end

	local roll = math.random(total)

	for _, trait in ipairs(TRAITS) do
		roll = roll - trait[2]

		if roll <= 0 then return trait[1] end
	end

	return "normal"
end

local function IsHomicide()
	local round = zb.CROUND
	local mode = (CurrentRound and CurrentRound()) or zb.modes[zb.CROUND_MAIN or ""]

	if not mode then return false end
	if mode.name == "hmcd" or mode.name == "fear" then return true end
	if not round then return false end

	for _, name in ipairs({"hmcd", "fear"}) do
		local base = zb.modes[name]

		if base and base.Types and base.Types[round] then return true end
	end

	return false
end

local function ClearTraits()
	for _, ply in player.Iterator() do
		ply.HomicideTrait = nil
		ply.ChatBlocked = nil
		ply.VoiceMuted = nil
	end
end

local function AssignTrait(ply)
	local trait = PickTrait()

	ply.HomicideTrait = trait
	ply.ChatBlocked = trait == "mute"
	ply.VoiceMuted = NO_VOICE[trait]
end

hook.Add("ZB_StartRound", "HomicideTraitsAssign", function()
	ClearTraits()

	if not IsHomicide() then return end

	for _, ply in player.Iterator() do
		if ply:Team() == TEAM_SPECTATOR then continue end

		AssignTrait(ply)
	end
end)

hook.Add("PlayerSpawn", "HomicideTraitsSpawn", function(ply)
	if ply.HomicideTrait then return end
	if not IsHomicide() then return end

	AssignTrait(ply)
end)

hook.Add("ZB_EndRound", "HomicideTraitsClear", ClearTraits)

concommand.Add("hg_traits", function(ply)
	if IsValid(ply) and not ply:IsAdmin() then return end

	for _, target in player.Iterator() do
		local text = target:Nick() .. ": " .. (target.HomicideTrait or "none")

		if IsValid(ply) then
			ply:PrintMessage(HUD_PRINTCONSOLE, text)
		else
			print(text)
		end
	end
end)

hook.Add("HG_PlayerSay", "HomicideTraitsSpeech", function(ply, txtTbl, text)
	if not IsValid(ply) or not isstring(txtTbl[1]) then return end

	local trait = ply.HomicideTrait

	if trait == "somniloquy" then
		txtTbl[1] = RandomCaps(txtTbl[1])
	elseif trait == "toothless" then
		txtTbl[1] = Lisp(txtTbl[1])
	end
end)
