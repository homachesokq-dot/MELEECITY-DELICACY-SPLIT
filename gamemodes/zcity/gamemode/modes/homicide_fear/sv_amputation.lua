local MODE = MODE

local EVENT = {}
EVENT.Name = "arm_amputation"

local arms = {"larm", "rarm"}

function EVENT:StartScare(ply)
	if not IsValid(ply) or not ply:Alive() or not ply.organism then return false, "failed" end

	local limb

	for _, arm in RandomPairs(arms) do
		if not ply.organism[arm.."amputated"] then
			limb = arm
			break
		end
	end

	if not limb then return false, "failed" end

	ply.organism.arterialwounds = ply.organism.arterialwounds or {}

	hg.organism.AmputateLimb(ply.organism, limb)

	return true
end

function EVENT:Think(ply)
	self:StopScare(ply)
end

function EVENT:StopScare(ply)
	if IsValid(ply) then
		MODE:StopEvent(ply:UserID())
	end
end

MODE:AddEvent(EVENT)
