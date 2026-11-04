local MODE = MODE

local EVENT = {}
EVENT.Name = "corner_watcher"

local function IsObserved(pos, ent)
	for _, ply in player.Iterator() do
		if not ply:Alive() or ply:Team() == TEAM_SPECTATOR then continue end

		if IsLookingAt(ply, pos, 0.8) and hg.isVisible(ply:EyePos(), pos, {ply, ent}, MASK_VISIBLE) then
			return ply
		end
	end
end

local function FindWatchSpot(ply)
	local origin = ply:GetPos()
	local target = ply:EyePos()

	for i = 1, 32 do
		local ang = math.Rand(0, math.pi * 2)
		local dist = math.Rand(220, 650)
		local pos = origin + Vector(math.cos(ang) * dist, math.sin(ang) * dist, 0)

		local tr = util.TraceHull({
			start = pos + vector_up * 72,
			endpos = pos - vector_up * 72,
			mins = Vector(-16, -16, 0),
			maxs = Vector(16, 16, 72),
			mask = MASK_SOLID_BRUSHONLY,
			filter = ply
		})

		if not tr.Hit or tr.StartSolid then continue end

		local feet = tr.HitPos

		if IsObserved(feet, nil) then continue end
		if not hg.isVisible(feet + vector_up * 64, target, {ply}, MASK_VISIBLE) then continue end

		return feet
	end
end

function EVENT:StartScare(ply)
	if not IsValid(ply) or not ply:Alive() then return false, "failed" end

	local pos = FindWatchSpot(ply)

	if not pos then return false, "failed" end

	local ent = ents.Create("ent_zc_anim")

	if not IsValid(ent) then return false, "failed" end

	ent:SetPos(pos)
	ent:SetModel("models/Humans/Group01/male_06.mdl")
	ent:SetMaterial("models/debug/debugwhite")
	ent:SetColor(color_black)
	ent:SetAngles(Angle(0, (ply:EyePos() - pos):Angle().y, 0))
	ent:Spawn()
	ent:SetSolid(SOLID_NONE)
	ent:SetWhiteListToSee(false)
	ent:ResetSequence(126)

	self.Ent = ent
	self.Started = CurTime()

	timer.Simple(3, function()
		if IsValid(self.Ent) then
			self.Ent:Remove()
		end

		self.Ent = nil
	end)

	return true
end

function EVENT:Think(ply)
	if self.Noticed then return end
	if not IsValid(ply) or not ply:Alive() then self:StopScare(ply) return end
	if not IsValid(self.Ent) then self:StopScare(ply) return end

	if self.Started + 3 < CurTime() then
		self:StopScare(ply)
		return
	end

	local watcher = IsObserved(self.Ent:GetPos() + vector_up * 64, self.Ent)

	if watcher then
		self:Notice(watcher)
		return
	end

	self.Ent:SetAngles(Angle(0, (ply:EyePos() - self.Ent:GetPos()):Angle().y, 0))
end

function EVENT:Notice(ply)
	self.Noticed = true

	ply:ScreenFade(SCREENFADE.IN, Color(0, 0, 0, 255), 0.15, 0.1)

	timer.Simple(0.3, function()
		self:StopScare(ply)
	end)

	timer.Simple(0.55, function()
		if IsValid(ply) then
			ply:ScreenFade(SCREENFADE.OUT, Color(0, 0, 0, 255), 0.5, 0)
		end
	end)
end

function EVENT:IsActive(ply)
	return IsValid(self.Ent) and IsValid(ply) and ply:Alive()
end

function EVENT:StopScare(ply)
	if IsValid(self.Ent) then
		self.Ent:Remove()
	end

	self.Ent = nil

	if IsValid(ply) then
		MODE:StopEvent(ply:UserID())
	end
end

MODE:AddEvent(EVENT)
