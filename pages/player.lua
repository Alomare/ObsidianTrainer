-- Player: staying alive, lives and respawns, moving, getting around, looks.
local U = obsidian.module("pages/ui")
local api, t = U.api, U.t
local player, catalog = api.player, api.catalog

local function cosmetics(slot)
	return function(page)
		for _, item in ipairs(catalog.cosmetics(slot)) do
			page:action(catalog.text(item.name or tostring(item.index)), U.act(player.set_cosmetic, slot, item.index))
		end
	end
end

local OUTLINES = {
	{ id = false, key = "outline_own" },
	{ id = { 240, 180, 41 }, key = "color_gold" },
	{ id = { 92, 180, 196 }, key = "color_cyan" },
	{ id = { 183, 60, 60 }, key = "color_red" },
	{ id = { 96, 162, 93 }, key = "color_green" },
	{ id = { 165, 60, 211 }, key = "color_purple" },
}

-- The kinds the game's statuses come in (the element of each template in StatusTemplateSettings): water,
-- snow, barbed wire and a carried load are the terrain kind, bullet staggers the physical one, the switched
-- and inverted controls of the Illuminate the psychic one.
local ELEMENTS = {
	{ id = "fire", key = "element_fire" },
	{ id = "poison", key = "element_poison" },
	{ id = "lightning", key = "element_lightning" },
	{ id = "generic_stun", key = "element_stun" },
	{ id = "psychic", key = "element_psychic" },
	{ id = "knockdown", key = "element_knockdown" },
	{ id = "environment", key = "element_environment" },
	{ id = "physical", key = "element_physical" },
}

-- A row per kind of status: kept off the player, through respawns, while on.
local function immunities(page)
	for _, e in ipairs(ELEMENTS) do
		page:toggle(t(e.key), {
			default = false, help = U.help(e.key),
			get = function() return api.effects.is_on("immune_" .. e.id) end,
			set = function(on) player.immune(e.id, on) end,
		})
	end
end

-- Every status the player has now, ended. A kind this game build lacks is refused and skipped.
local function clear_statuses()
	local any, why = false, nil
	for _, e in ipairs(ELEMENTS) do
		local ok, reason = player.clear_status(e.id)
		any = any or ok
		why = why or reason
	end
	return U.result(any, why)
end

local function outlines()
	local out = {}
	for i, c in ipairs(OUTLINES) do out[i] = { id = c.id, label = t(c.key) } end
	return out
end

return function(page)
	-- Whether this launch counts, from the player's Guardrails in Obsidian (1.0.4 and newer).
	local guardrails = obsidian.guardrails and obsidian.guardrails()
	if guardrails then
		page:label(t(guardrails.freeze_progress and "account_frozen" or "account_counts"), { help = t("account_help") })
	end
	page:header(t("survival"))
	U.effect(page, "god", "god")
	U.effect(page, "no_status", "no_status")
	if player.immune and player.clear_status then
		page:page(t("immunities"), immunities, { help = U.help("immunities") })
		page:action(t("clear_status"), clear_statuses, { help = U.help("clear_status") })
	end
	U.effect_number(page, "regen", "regen", { off = 0, min = 0, max = 100, step = 5 })
	U.effect_number(page, "shield", "shield", { off = 0, min = 0, max = 30000, step = 500 })
	U.effect_number(page, "damage_to_players", "damage_to_players", { off = 1, min = 0, max = 10, step = 0.25, format = "x%.2f" })
	U.effect_number(page, "armor_value", "armor", { off = 0, min = 0, max = 500, step = 5 })
	U.effect(page, "hidden", "hidden")
	U.action(page, "heal", player.heal)
	U.action(page, "revive", player.revive)
	U.action(page, "respawn", player.respawn)
	U.action(page, "heal_everyone", player.heal_everyone)
	U.action(page, "revive_everyone", player.revive_everyone)

	page:header(t("reinforcements"))
	page:number(t("lives"), {
		min = 0, max = 20, step = 1, help = U.help("lives"),
		get = function() return player.lives() or 0 end,
		set = function(v) player.set_lives(v) end,
		enabled = U.in_mission,
	})
	U.effect(page, "infinite_respawns", "infinite_respawns")
	-- From Obsidian API 1.18.0.
	if (api.effects.defs or {}).auto_respawn then U.effect(page, "auto_respawn", "auto_respawn") end
	U.effect(page, "no_game_over", "no_game_over")

	page:header(t("movement"))
	U.effect_number(page, "speed", "speed", { off = 1, min = 0.25, max = 6, step = 0.25, format = "x%.2f" })
	if (api.effects.defs or {}).sprint_speed then
		U.effect_number(page, "sprint_speed", "sprint_speed", { off = 7, min = 3, max = 30, step = 1 })
	end
	U.effect(page, "infinite_stamina", "infinite_stamina")
	U.effect(page, "noclip", "noclip")
	U.effect_number(page, "aim_move_speed", "aim_move_speed", { off = 0, min = 0, max = 3, step = 0.25, format = "x%.2f" })
	U.effect_number(page, "reload_move_speed", "reload_move_speed", { off = 0, min = 0, max = 3, step = 0.25, format = "x%.2f" })
	U.effect(page, "ignore_slow", "ignore_slow")
	U.effect(page, "no_screen_leash", "no_screen_leash")
	U.effect_number(page, "throw_range", "throw_range", { off = 1, min = 0.5, max = 5, step = 0.25, format = "x%.2f" })
	U.action(page, "drop_carried", player.drop_carried)

	page:header(t("teleport"))
	U.action(page, "tp_cursor", player.teleport_cursor)
	U.action(page, "tp_ahead", player.teleport_ahead, 10)
	U.action(page, "tp_objective", player.teleport_objective)
	U.action(page, "tp_extraction", player.teleport_extraction)
	U.action(page, "tp_spawn", player.teleport_spawn)
	U.action(page, "unstick", player.unstick)

	page:header(t("looks"))
	page:page(t("helmet"), cosmetics("helmet"), { help = U.help("helmet") })
	page:page(t("armor"), cosmetics("body"), { help = U.help("armor") })
	page:page(t("cape"), cosmetics("cape"), { help = U.help("cape") })
	page:page(t("gender"), cosmetics("gender"), { help = U.help("gender") })
	U.effect(page, "heavy_armor_look", "heavy_armor_look")
	U.effect(page, "hide_model", "hide_model")
	U.effect_choice(page, "outline_color", "outline_color", outlines())
	U.action(page, "taunt", player.taunt)
end
