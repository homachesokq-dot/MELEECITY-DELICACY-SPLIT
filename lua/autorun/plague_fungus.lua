if SERVER then AddCSLuaFile() end

if EvilFungus and (EvilFungus.LOADED or EvilFungus.Settings) then return end

if not file.Exists("evil_api/init.lua", "LUA") then
	MsgC(Color(255, 90, 90), "Plague: evil_api/init.lua is missing\n")
	return
end

include("evil_api/init.lua")

AddCSLuaFile("effects/evil_fungus_spore.lua")
AddCSLuaFile("entities/evil_hitbox.lua")
AddCSLuaFile("entities/evil_fungus/shared.lua")
AddCSLuaFile("entities/evil_fungus/cl_init.lua")
AddCSLuaFile("evil_fungus/sh_settings.lua")
AddCSLuaFile("evil_fungus/sh_drag.lua")
AddCSLuaFile("evil_fungus/cl_mat.lua")
AddCSLuaFile("evil_fungus/cl_render.lua")
AddCSLuaFile("evil_fungus/cl_dream.lua")
AddCSLuaFile("evil_fungus/cl_sleepers.lua")
AddCSLuaFile("evil_fungus/cl_carriers.lua")
AddCSLuaFile("evil_fungus/cl_fire.lua")

include("evil_fungus/sh_settings.lua")
include("evil_fungus/sh_drag.lua")

if CLIENT then
	include("evil_fungus/cl_mat.lua")
	include("evil_fungus/cl_render.lua")
	include("evil_fungus/cl_dream.lua")
	include("evil_fungus/cl_sleepers.lua")
	include("evil_fungus/cl_carriers.lua")
	include("evil_fungus/cl_fire.lua")
else
	resource.AddFile("materials/evil_fungus/flesh.vtf")
	resource.AddFile("materials/evil_fungus/fiber.vtf")
	resource.AddFile("materials/evil_fungus/web.vtf")
	resource.AddFile("materials/killicons/evil_fungus.png")
	resource.AddFile("materials/entities/evil_fungus.png")

	include("evil_fungus/sv_creatures.lua")
	include("evil_fungus/sv_mind.lua")
	include("evil_fungus/sv_scent.lua")
	include("evil_fungus/sv_net.lua")
	include("evil_fungus/sv_sleep.lua")
	include("evil_fungus/sv_hosts.lua")
	include("evil_fungus/sv_carriers.lua")
	include("evil_fungus/sv_harm.lua")
	include("evil_fungus/sv_enemy.lua")
end

EvilFungus.LOADED = true
