if SERVER then AddCSLuaFile() end

if EvilCrawler and EvilCrawler.Setting then return end

if not file.Exists("evil_api/init.lua", "LUA") then
	MsgC(Color(255, 90, 90), "Plague: evil_api/init.lua is missing\n")
	return
end

include("evil_api/init.lua")

AddCSLuaFile("evil_crawler/sh_settings.lua")
AddCSLuaFile("evil_crawler/cl_scent.lua")

include("evil_crawler/sh_settings.lua")

if CLIENT then
	include("evil_crawler/cl_scent.lua")
else
	resource.AddFile("materials/entities/evil_crawler.png")
	resource.AddFile("materials/entities/evil_crawler_loose.png")
	resource.AddFile("materials/evil_crawler/flesh.png")
	resource.AddFile("materials/killicons/evil_crawler.png")

	include("evil_crawler/sv_scent.lua")
	include("evil_crawler/sv_victim.lua")
	include("evil_crawler/sv_hearing.lua")
end
