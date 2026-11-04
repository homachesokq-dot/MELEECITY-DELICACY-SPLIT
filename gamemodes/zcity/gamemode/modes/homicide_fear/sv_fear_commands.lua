local MODE = MODE

local function Notify(ply, text)
	if IsValid(ply) then
		ply:ChatPrint(text)
	else
		print(text)
	end
end

local function FindTargets(ply, query)
	if not query or query == "" then
		if IsValid(ply) then return {ply} end

		return zb:CheckAlive()
	end

	local lower = string.lower(query)

	if lower == "all" then
		return zb:CheckAlive()
	end

	if lower == "random" then
		local target = table.Random(zb:CheckAlive())

		return IsValid(target) and {target} or {}
	end

	local target = player.GetBySteamID(query) or player.GetByID(tonumber(query) or 0)

	if not IsValid(target) or not target:IsPlayer() then
		target = nil
	end

	if not IsValid(target) then
		for _, v in player.Iterator() do
			if string.find(string.lower(v:Nick()), lower, 1, true) then
				target = v
				break
			end
		end
	end

	return IsValid(target) and {target} or {}
end

concommand.Add("hg_fear_events", function(ply)
	if IsValid(ply) and not ply:IsAdmin() then return end

	local names = {}

	for name in pairs(MODE.Events) do
		names[#names + 1] = name
	end

	table.sort(names)

	Notify(ply, "Fear events: " .. table.concat(names, ", "))
end)

concommand.Add("hg_fear_event", function(ply, cmd, args)
	if IsValid(ply) and not ply:IsAdmin() then return end

	local name = args[1]

	if not name or not MODE.Events[name] then
		Notify(ply, "Usage: hg_fear_event <event> [player|all|random]")

		return
	end

	local targets = FindTargets(ply, args[2])

	if table.IsEmpty(targets) then
		Notify(ply, "No valid target.")

		return
	end

	local count = 0

	for _, target in ipairs(targets) do
		if not IsValid(target) or not target:Alive() then continue end

		MODE:StartEvent(name, target)
		count = count + 1
	end

	Notify(ply, "Summoned " .. name .. " for " .. count .. " player(s).")
end)
