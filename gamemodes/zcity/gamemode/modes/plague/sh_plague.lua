local MODE = MODE

zb = zb or {}
zb.Points = zb.Points or {}

zb.Points.PLAGUE_INFECTION = zb.Points.PLAGUE_INFECTION or {}
zb.Points.PLAGUE_INFECTION.Color = Color(130, 205, 90)
zb.Points.PLAGUE_INFECTION.Name = "Plague Infection"

zb.Points.PLAGUE_BODIES = zb.Points.PLAGUE_BODIES or {}
zb.Points.PLAGUE_BODIES.Color = Color(150, 150, 150)
zb.Points.PLAGUE_BODIES.Name = "Bodies"

MODE.name = "plague"
MODE.PrintName = "Plague"

MODE.start_time = 8
MODE.end_time = 8

MODE.ROUND_TIME = 900

MODE.randomSpawns = true
MODE.ForBigMaps = true
MODE.LootSpawn = true
MODE.GuiltDisabled = true
MODE.AllowRandom = false
MODE.Chance = 0

MODE.SeedMass = 90
MODE.SeedTries = 30
MODE.SeedRetry = 4
MODE.SeedGiveUp = 120

MODE.Fungus = {
	attack_players = 1,
	attack_npcs = 1,
	npcs_fight = 1,
	sleep_time = 6,
	grip = 0.8,
	consume_time = 240,
	rescue_time = 75,
	break_free = 0.25,
	give_up = 1,
	hosts = 0.35,
	host_time = 75,
	killable = 1,
	burn_speed = 1,
	eat_props = 1,
	aggression = 1.5,
	smell = 1200,
	vibration = 900,
	scavenge = 1500,
	learning = 1,
	grow_cost = 1,
	sprawl = 1,
	split = 4,
	spores = 1.5,
	shrink = 1,
	pulse_speed = 1,
	time_scale = 1,
	max_nodes = 2500,
	start_mass = 90,
	grow_speed = 1,
	flow_speed = 1,
}
