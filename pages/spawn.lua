-- Spawn: what can be brought in on the spot: supplies and pickups, enemies, explosions and missiles. The
-- supply lists come from the stratagems this player can use, so paid content not bought stays out.
-- Real call-ins at the cursor are on the Stratagems page.
local U = obsidian.module("pages/ui")
local api, t = U.api, U.t
local enemies, catalog, world = api.enemies, api.catalog, api.world

local AMMO_BOX = "gameobjects/pickup_ammunitionbox_01"
local FACTIONS = { { id = "bugs", key = "faction_bugs" }, { id = "cyborgs", key = "faction_cyborgs" }, { id = "illuminates", key = "faction_illuminates" } }
local BLAST_POWER, BLAST_RADIUS = 500, 8
-- A missile starts this many metres over the cursor and flies straight down.
local MISSILE_HEIGHT = 25
local MISSILES = {
	{ id = "air_support_missile", stratagem = "stratagem_close_air_support" },
	{ id = "launcher_missile", stratagem = "stratagem_missile_launcher" },
}

local where, amount = "ahead", 1
local blast = { power = BLAST_POWER, radius = BLAST_RADIUS }
local missile = "air_support_missile"

local function position()
	if where == "cursor" then return world.cursor() end
	return world.ahead(3)
end

local function spawn(path)
	return function() return U.result(enemies.spawn_entity(path, position())) end
end

local function rows(list)
	return function(page)
		for _, item in ipairs(list()) do page:action(catalog.text(item.name), spawn(item.unit_path)) end
	end
end

-- A map packed far past what the game ever puts on it can take the mission down, so spawning stops
-- short of that.
local function if_room(run)
	return function()
		if enemies.room() < 1 then return U.why("map_full") end
		return run()
	end
end

local function spawn_list(faction)
	return function(page)
		page:number(t("spawn_amount"), { min = 1, max = 30, step = 1, default = 1, help = U.help("spawn_amount"), get = function() return amount end, set = function(v) amount = v end })
		for _, enemy in ipairs(catalog.enemies(faction)) do
			if not enemy.boss and enemies.available(enemy) then
				page:action(enemy.name, if_room(function()
					local room = enemies.room()
					local ok, why = enemies.spawn(enemy.key, math.min(amount, room), where ~= "ahead" and where or nil)
					if not ok then return U.why(why) end
					if amount > room then return t("spawned_some", room) end
					return t("done")
				end))
			end
		end
	end
end

local function group_list(page)
	for _, key in ipairs(catalog.enemy_groups()) do
		page:action(catalog.text(key), if_room(U.act(enemies.spawn_group, key)), { enabled = U.host_only })
	end
end

local function wave_list(page)
	local names = enemies.waves()
	if #names == 0 then page:label(t("no_waves")) end
	for _, name in ipairs(names) do
		page:action(catalog.text(name), if_room(U.act(enemies.force_wave, name)), { enabled = U.host_only })
	end
end

local function fire_missile()
	local pos = world.cursor()
	if not pos then return U.why("no_position") end
	return U.result(world.projectile(missile, { x = pos.x, y = pos.y, z = pos.z + MISSILE_HEIGHT }))
end

return function(page)
	page:choice(t("spawn_where"), {
		choices = { { id = "ahead", label = t("where_ahead") }, { id = "cursor", label = t("where_cursor") } },
		default = "ahead", help = U.help("spawn_where"),
		get = function() return where end,
		set = function(v) where = v end,
	})

	page:header(t("section_supplies"))
	page:action(t("spawn_ammo"), spawn(AMMO_BOX), { enabled = U.in_mission, help = U.help("spawn_ammo") })
	page:page(t("spawn_crates"), rows(catalog.crates), { help = U.help("spawn_crates") })
	page:page(t("spawn_pickups"), rows(catalog.pickups), { help = U.help("spawn_pickups") })

	page:header(t("bring"))
	for _, f in ipairs(FACTIONS) do
		page:page(t("spawn_faction", t(f.key)), spawn_list(f.id), { help = U.help("spawn_faction") })
	end
	page:page(t("spawn_group"), group_list, { help = U.help("spawn_group") })
	page:page(t("spawn_wave"), wave_list, { help = U.help("spawn_wave") })
	U.action(page, "call_encounter", enemies.call_encounter)
	U.action(page, "add_patrol", enemies.add_patrol)

	page:header(t("blast"))
	page:number(t("blast_power"), { min = 10, max = 20000, step = 50, default = BLAST_POWER, help = U.help("blast_power"), get = function() return blast.power end, set = function(v) blast.power = v end })
	page:number(t("blast_radius"), { min = 1, max = 30, step = 1, default = BLAST_RADIUS, help = U.help("blast_radius"), get = function() return blast.radius end, set = function(v) blast.radius = v end })
	page:action(t("blast_cursor"), function()
		local ok, why = world.explode(world.cursor(), blast.power, blast.radius)
		if ok then return t("done") end
		return U.why(why)
	end, { enabled = U.in_mission, help = U.help("blast_cursor") })
	if world.projectile and world.PROJECTILES then
		local choices = {}
		for _, m in ipairs(MISSILES) do
			if world.PROJECTILES[m.id] then choices[#choices + 1] = { id = m.id, label = catalog.text(m.stratagem) } end
		end
		page:choice(t("missile_kind"), {
			choices = choices, default = "air_support_missile", help = U.help("missile_kind"),
			get = function() return missile end,
			set = function(v) missile = v end,
		})
		page:action(t("missile_cursor"), fire_missile, { enabled = U.in_mission, help = U.help("missile_cursor") })
	end
end
