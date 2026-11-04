local MODE = MODE

local BODY_MODELS = {
	"models/Humans/Group01/male_06.mdl",
	"models/Humans/Group01/male_02.mdl",
	"models/Humans/Group01/male_03.mdl",
	"models/Humans/Group01/Female_07.mdl",
	"models/Humans/Group01/Male_01.mdl",
	"models/Humans/Group01/Female_04.mdl",
	"models/Humans/Group01/Female_01.mdl",
	"models/Humans/Group01/male_08.mdl",
	"models/Humans/Group01/male_09.mdl"
}

local SURVIVOR = Color(230, 74, 74)
local INFECTED = Color(130, 205, 90)

MODE.LootTable = {
	{65, {
		{4, "weapon_hg_crowbar"},
		{4, "weapon_pocketknife"},
		{3, "weapon_hg_axe"},
		{3, "weapon_hg_spear"},
		{3, "weapon_hatchet"},
		{1, "weapon_hg_chainsaw"}
	}},
	{25, {
		{6, "weapon_px4beretta"},
		{6, "weapon_ar_pistol"},
		{6, "weapon_fn45"},
		{5, "weapon_m590a1"},
		{5, "weapon_toz106"},
		{4, "weapon_flintlock"},
		{2, "weapon_akmwreked"},
		{1, "weapon_ptrd"}
	}},
	{10, {
		{1, "weapon_hg_molotov_tpik"},
		{1, "weapon_hg_pipebomb_tpik"}
	}}
}

local function Loaded()
	return EvilFungus and EvilFungus.Plant and EvilFungus.NewMind and EvilFungus.Settings
end

local function Ground(pos)
	local tr = util.TraceHull({
		start = pos + Vector(0, 0, 96),
		endpos = pos - Vector(0, 0, 384),
		mins = Vector(-8, -8, 0),
		maxs = Vector(8, 8, 8),
		mask = MASK_SOLID_BRUSHONLY
	})

	if tr.StartSolid or not tr.Hit or tr.HitSky then return end
	if not tr.HitWorld or tr.HitNormal.z < 0.7 then return end

	return tr.HitPos, tr.HitNormal
end

function MODE:CanLaunch()
	return Loaded() ~= nil
end

function MODE:Intermission()
	game.CleanUpMap()

	for _, ply in player.Iterator() do
		ply.PlagueInfected = nil
		ply.PlagueCrawlerSpawned = nil
		ply.EvilFungusAlly = nil

		if ply:Team() == TEAM_SPECTATOR then continue end

		ApplyAppearance(ply)
		ply:SetupTeam(0)
	end

	self.Infected = nil
	self.InfectedDown = nil
	self.Seeded = false
	self.SeedAttempt = nil
	self.SeedDeadline = nil
end

function MODE:GiveEquipment()
	for _, ply in player.Iterator() do
		if not ply:Alive() then continue end

		local hands = ply:Give("weapon_hands_sh")
		if IsValid(hands) then ply:SelectWeapon("weapon_hands_sh") end
	end
end

function MODE:AssignRoles()
	self.Infected = nil
	self.InfectedDown = nil

	local players = {}

	for _, ply in player.Iterator() do
		ply.PlagueInfected = nil
		ply.PlagueCrawlerSpawned = nil
		ply.EvilFungusAlly = nil

		if ply:Team() == TEAM_SPECTATOR or not ply:Alive() then continue end

		players[#players + 1] = ply
	end

	local infected = table.Random(players)

	if IsValid(infected) then
		infected.PlagueInfected = true
		infected.EvilFungusAlly = true

		self.Infected = infected
	end

	for _, ply in ipairs(players) do
		if ply == infected then
			zb.GiveRole(ply, "Infected", INFECTED)
			ply:Notify("You are the Infected", 8, "plague_role", 0, nil, INFECTED)
		else
			zb.GiveRole(ply, "Survivor", SURVIVOR)
			ply:Notify("You are a Survivor", 8, "plague_role", 0, nil, SURVIVOR)
		end
	end
end

function MODE:AliveSurvivors()
	local list = {}

	for _, ply in player.Iterator() do
		if not ply:Alive() then continue end
		if ply == self.Infected then continue end

		list[#list + 1] = ply
	end

	return list
end

function MODE:SeedCount()
	local points = #self:PointSpots()
	if points > 0 then
		return math.Clamp(points, 1, 8)
	end

	return math.Clamp(math.ceil(#zb:CheckAlive(true) / 2), 1, 5)
end

local function Spots(group)
	local points = zb.GetMapPoints(group)
	local spots = {}

	if not points then return spots end

	for _, point in ipairs(points) do
		if point.pos then spots[#spots + 1] = point.pos end
	end

	return spots
end

function MODE:PointSpots()
	return Spots("PLAGUE_INFECTION")
end

function MODE:BodySpots()
	return Spots("PLAGUE_BODIES")
end

function MODE:SpawnBodies()
	for _, spot in ipairs(self:BodySpots()) do
		local ragdoll = ents.Create("prop_ragdoll")
		if not IsValid(ragdoll) then continue end

		ragdoll:SetModel(table.Random(BODY_MODELS))
		ragdoll:SetPos(spot + Vector(0, 0, 2))
		ragdoll:SetAngles(Angle(0, math.random(0, 359), 0))
		ragdoll:Spawn()
		ragdoll:Activate()
		ragdoll:SetSkin(math.random(0, 3))
	end
end

function MODE:PlantSeeds()
	if not Loaded() then return 0 end

	local spots = self:PointSpots()
	table.Shuffle(spots)

	local want = self:SeedCount()
	local placed = 0

	for _ = 1, self.SeedTries do
		if placed >= want then break end

		local spot = table.remove(spots) or zb:GetRandomSpawn()
		if not spot then break end

		local pos, normal = Ground(spot)
		if not pos or EvilFungus.Taken(pos) then continue end

		local colony = EvilFungus.Plant(pos, normal, self.SeedMass, self.Mind)
		if IsValid(colony) then
			placed = placed + 1
		end
	end

	return placed
end

function MODE:RoundStart()
	self:AssignRoles()

	if not Loaded() then return end

	self.SavedFungus = self.SavedFungus or {}

	for name, value in pairs(self.Fungus) do
		local convar = GetConVar("evil_fungus_" .. name)
		if not convar then continue end

		if self.SavedFungus[name] == nil then
			self.SavedFungus[name] = convar:GetFloat()
		end

		convar:SetFloat(value)
	end

	self.Mind = EvilFungus.NewMind()
	self.Seeded = false
	self.SeedAttempt = nil
	self.SeedDeadline = CurTime() + (self.SeedGiveUp or 0)

	local placed = self:PlantSeeds()

	if placed > 0 then
		self.Seeded = true
	end

	self:SpawnBodies()
end

function MODE:RoundThink()
	if self.Seeded or not Loaded() then return end
	if self.SeedDeadline and CurTime() > self.SeedDeadline then return end
	if (self.SeedAttempt or 0) > CurTime() then return end

	self.SeedAttempt = CurTime() + self.SeedRetry

	if self:PlantSeeds() > 0 then
		self.Seeded = true
	end
end

function MODE:ShouldRoundEnd()
	if (zb.ROUND_START or 0) + (self.ROUND_TIME or 0) < CurTime() then return true end
	if not self.Seeded then return self.SeedDeadline and CurTime() > self.SeedDeadline end
	if (zb.ROUND_START or 0) + 15 > CurTime() then return false end
	if #self:AliveSurvivors() <= 0 then return true end

	if IsValid(self.Infected) and self.Infected:Alive() then return false end

	self.InfectedDown = self.InfectedDown or CurTime() + 3
	if CurTime() < self.InfectedDown then return false end

	if #ents.FindByClass("evil_fungus") > 0 then return false end

	for _, crawler in ipairs(ents.FindByClass("evil_crawler")) do
		if not EvilCrawler or crawler:GetAct() ~= EvilCrawler.ACT_DEAD then return false end
	end

	return true
end

function MODE:PostPlayerDeath(ply)
	if not IsValid(ply) or not ply.PlagueInfected then return end

	self.InfectedDown = CurTime() + 3

	if ply.PlagueCrawlerSpawned then return end
	ply.PlagueCrawlerSpawned = true

	if not scripted_ents.Get("evil_crawler") then return end

	local ragdoll = ply.RagdollDeath or ply:GetNWEntity("RagdollDeath", NULL)
	if not IsValid(ragdoll) then ragdoll = ply.FakeRagdoll end

	local pos = IsValid(ragdoll) and ragdoll:WorldSpaceCenter() or ply:GetPos()

	local crawler = ents.Create("evil_crawler")
	if not IsValid(crawler) then return end

	crawler:SetPos(pos)
	crawler:SetAngles(Angle(0, math.Rand(0, 360), 0))
	crawler.Master = ply
	crawler.SpawnUp = Vector(0, 0, 1)
	crawler:Spawn()
	crawler:Activate()
end

function MODE:EndRound()
	for name, value in pairs(self.SavedFungus or {}) do
		local convar = GetConVar("evil_fungus_" .. name)
		if convar then convar:SetFloat(value) end
	end

	self.SavedFungus = nil
	self.Infected = nil
	self.InfectedDown = nil

	for _, ply in player.Iterator() do
		ply.PlagueInfected = nil
		ply.PlagueCrawlerSpawned = nil
	end

	if not Loaded() then return end

	for colony in pairs(EvilFungus.Colonies or {}) do
		if IsValid(colony) then colony:Remove() end
	end

	if EvilFungus.Hosts and EvilFungus.Hosts.Clear then
		EvilFungus.Hosts.Clear()
	end
end

function MODE:CanSpawn()
end

local function Allowed(ply)
	return not IsValid(ply) or ply:IsAdmin()
end

local function Notify(ply, text)
	if IsValid(ply) then
		ply:ChatPrint(text)
	else
		print(text)
	end
end

local function Clear()
	local list = {}

	for colony in pairs(EvilFungus.Colonies or {}) do
		if IsValid(colony) then list[#list + 1] = colony end
	end

	for _, colony in ipairs(list) do
		colony:Remove()
	end

	if EvilFungus.Hosts and EvilFungus.Hosts.Clear then
		EvilFungus.Hosts.Clear()
	end

	return #list
end

concommand.Add("plague_spawn", function(ply, _, args)
	if not Allowed(ply) then return end
	if not Loaded() then return end

	local pos, normal
	local mass = tonumber(args and args[1]) or MODE.SeedMass

	if IsValid(ply) then
		local tr = ply:GetEyeTrace()
		if not tr.Hit or tr.HitSky then return end

		pos, normal = tr.HitPos, tr.HitNormal
	else
		pos, normal = Ground(zb:GetRandomSpawn() or Vector(0, 0, 0))
	end

	if not pos then return end

	local colony = EvilFungus.Plant(pos, normal, mass, MODE.Mind or EvilFungus.NewMind())
	if IsValid(colony) then
		Notify(ply, "Plague: colony planted")
	end
end, nil, "Plant a plague colony where you are looking")

concommand.Add("plague_clear", function(ply)
	if not Allowed(ply) then return end
	if not Loaded() then return end

	Notify(ply, "Plague: removed " .. Clear() .. " colonies")
end, nil, "Remove every plague colony")

concommand.Add("plague_point", function(ply)
	if not IsValid(ply) or not ply:IsAdmin() then return end

	local ang = ply:EyeAngles()
	ang.x = 0

	zb.CreateMapPoint("PLAGUE_INFECTION", { pos = ply:GetPos(), ang = ang })

	ply:ConCommand("zb_pointsupdate")
	Notify(ply, "Plague: infection point added (" .. #(MODE:PointSpots()) .. " total)")
end, nil, "Add a plague infection point where you stand")

concommand.Add("plague_point_clear", function(ply)
	if IsValid(ply) and not ply:IsAdmin() then return end

	zb.RemoveMapPoint("PLAGUE_INFECTION", 1, true, true)

	if IsValid(ply) then ply:ConCommand("zb_pointsupdate") end

	Notify(ply, "Plague: infection points cleared")
end, nil, "Remove every plague infection point on this map")

concommand.Add("plague_status", function(ply)
	if not Allowed(ply) then return end
	if not Loaded() then return end

	local colonies = table.Count(EvilFungus.Colonies or {})
	local strands = EvilFungus.Strands and EvilFungus.Strands() or 0
	local sleepers = table.Count(EvilFungus.Sleepers or {})
	local points = #(MODE:PointSpots())

	Notify(ply, "Plague: " .. colonies .. " colonies, " .. strands .. " strands, " .. sleepers .. " bodies taken, " .. points .. " infection points")
end, nil, "Print plague colony, strand and infection point counts")
