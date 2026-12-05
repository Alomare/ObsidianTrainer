-- Gear: ammunition, the stats of each weapon, the vehicle under the player, and giving weapons, packs and
-- perks. Driving makes a vehicle this player's a moment after getting in, and the runtime waits for that, so
-- the vehicle rows can be set before a vehicle is around.
local U = obsidian.module("pages/ui")
local tuning = obsidian.module("pages/tuning")
local api, t = U.api, U.t
local gear, catalog, vehicles = api.gear, api.catalog, api.vehicles

local upgrades = "own"

-- nil lets the runtime use what the player owns for that item.
local function upgrade_of(path)
	if upgrades == "none" then return 0 end
	if upgrades == "all" then return catalog.max_upgrade(path) end
	return nil
end

local function give(slot, list)
	return function(page)
		for _, item in ipairs(list()) do
			page:action(catalog.text(item.name), function() return U.result(gear.give_weapon(slot, item.unit_path, upgrade_of(item.unit_path))) end)
		end
	end
end

-- Perks added on top of the one worn, from Obsidian API 1.40 (gear.add_perk). Answers the toast.
local function remove_extra_perks()
	for _, name in ipairs(gear.extra_perks()) do gear.remove_extra_perk(name) end
	return t("done")
end

local function vehicle_rows(page)
	page:header(t("vehicle"))
	page:label(function()
		if not vehicles.current() then return t("vehicle_none") end
		if vehicles.driving() then return t("vehicle_driving") end
		return t("vehicle_riding")
	end)
	U.effect_number(page, "vehicle_speed", "vehicle_speed", { off = 1, min = 0.25, max = 6, step = 0.25, format = "x%.2f" })
	U.effect_number(page, "vehicle_turn", "vehicle_turn", { off = 1, min = 0.25, max = 4, step = 0.25, format = "x%.2f" })
	U.effect_number(page, "vehicle_armor", "vehicle_armor", { off = 0, min = 0, max = 5000, step = 100 })
	U.effect(page, "vehicle_god", "vehicle_god")
	U.effect(page, "vehicle_rockets", "vehicle_rockets")
	U.action(page, "repair_vehicle", gear.repair_vehicle)
	U.action(page, "refill_vehicle", gear.refill_vehicle)
end

return function(page)
	page:header(t("ammunition"))
	U.effect(page, "infinite_ammo", "infinite_ammo")
	U.effect(page, "instant_reload", "instant_reload")
	U.action(page, "refill", gear.refill)
	U.action(page, "refill_grenades", gear.refill_grenades)
	U.action(page, "refill_backpack", gear.refill_backpack)

	tuning.rows(page)

	vehicle_rows(page)

	page:header(t("give"))
	page:choice(t("give_upgrades"), {
		help = U.help("give_upgrades"), default = "own",
		choices = { { id = "own", label = t("upgrades_own") }, { id = "none", label = t("upgrades_none") }, { id = "all", label = t("upgrades_all") } },
		get = function() return upgrades end,
		set = function(v) upgrades = v end,
	})
	page:page(t("give_primary"), give("primary_weapon", catalog.primaries), { help = U.help("give_primary") })
	page:page(t("give_sidearm"), give("sidearm_weapon", catalog.sidearms), { help = U.help("give_sidearm") })
	page:page(t("give_support"), give("support_weapon", catalog.support_weapons), { help = U.help("give_support") })
	page:page(t("give_backpack"), function(sub)
		for _, item in ipairs(catalog.backpacks()) do
			sub:action(catalog.text(item.name), function() return U.result(gear.give_backpack(item.unit_path, upgrade_of(item.unit_path))) end)
		end
	end, { help = U.help("give_backpack") })
	page:page(t("grenade_type"), function(sub)
		for _, g in ipairs(U.GRENADES) do
			sub:action(t(g.key), U.act(gear.set_grenade, g.id))
		end
	end, { help = U.help("grenade_type") })

	page:header(t("perks"))
	page:page(t("give_perk"), function(sub)
		for _, perk in ipairs(catalog.perks()) do
			sub:action(catalog.text(perk.name), U.act(gear.give_perk, perk.name))
		end
	end, { help = U.help("give_perk") })
	U.action(page, "remove_perk", gear.remove_perk)
	if gear.add_perk and gear.extra_perks then
		page:page(t("extra_perk"), function(sub)
			for _, perk in ipairs(catalog.perks()) do
				sub:action(catalog.text(perk.name), U.act(gear.add_perk, perk.name))
			end
		end, { help = U.help("extra_perk") })
		page:action(t("remove_extra_perks"), remove_extra_perks, { help = U.help("remove_extra_perks") })
	end
end
