extends SceneTree

# Raids over years (TownBattle): six small towns on a road, product lines on, the militia called whenever a
# band is seen, with battles off and then on
# (with light drill and musters, a nation whose summons are answered, and camps marched on). A smoke run, not a measure: the divergence sites have no road,
# so no band ever comes to them. Prints [SMOKE] lines: the last battles of each town, then its totals.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const TradeTest = preload("res://tests/trade_validation.gd")
func _init() -> void:
	call_deferred("run")
func run() -> void:
	for on: bool in [false, true]:
		for start in range(6):
			var city: City = City.new("Road %d" % start, Vector2(20 + start, 20), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 100 + start)
			city.local_map = ConstructionTest.make_map()
			TradeTest.lay_road_north(city)
			city.influence.enabled = true
			city.social.set_enabled(true)
			ProductLines.turn_on(city)
			city.resources["food"] = 5000
			city.defense.battles = on
			if on:
				city.defense.set_training({"drill": "light", "musters": true})
			var kingdom: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
			kingdom.id = start
			kingdom.name = "Realm %d" % start
			NationCoin.join(city, 11, kingdom)
			var counts: Dictionary = {"sent": 0, "marches": 0}
			var slowest: int = 0
			for day in range(6 * 360):
				city.day_of_year = day % 360 + 1
				if city.defense.is_band_coming() and city.defense.called_household_ids.is_empty():
					city.defense.call_militia()
				if on and not (city.nation.get("summons", {}) as Dictionary).is_empty() and NationArms.answer(city, NationArms.SEND):
					counts["sent"] += 1
				if on and TownMarch.is_camp(city) and not TownMarch.is_out(city):
					# As a careful player would: look first, then go only on good odds.
					var likely: bool = not bool(city.defense.camp["scouted"]) or TownMarch.get_forecast(city, TownMarch.choose(city, "company")) >= 0.65
					counts["marches"] += 1 if likely and TownMarch.set_out(city, "company" if bool(city.defense.camp["scouted"]) else TownMarch.SCOUT) and city.defense.march["kind"] != TownMarch.SCOUT else 0
				var raids: int = city.defense.raids
				var t: int = Time.get_ticks_usec()
				city.tick()
				if day % 30 == 29:
					city.advance_household_lifecycle_month(0)
				if city.defense.raids > raids:
					slowest = maxi(slowest, Time.get_ticks_usec() - t)
			for report: Dictionary in city.defense.battle_reports:
				print("[SMOKE]    %s | %s" % [TownBattle.get_headline(report), str(report["town"].map(func(r: Dictionary) -> String: return "%d %s k%d w%d" % [r["sent"], r["name"], r["killed"], r["wounded"]]))])
			print("[SMOKE] battles=%s start=%d people=%d families=%d raids=%d driven_off=%d killed=%d wounded=%d arms=%s raid_day_ms=%d trained=%d horse_country=%d" % [on, start, city.get_total_population(), city.households.size(), city.defense.raids, city.defense.raids_driven_off, city.defense.killed, city.defense.wounded, TownArms.get_held(city), slowest / 1000, city.households.filter(func(h: Household) -> bool: return MilitarySkill.is_trained(h)).size(), HorseCountry.get_level(city)])
			if on:
				print("[SMOKE]    %s way=%s points=%s standing=%d camp=%s %s" % [counts, FightingTradition.get_id(city), city.defense.tradition.get("points", {}), NationArms.get_standing(city), city.defense.camp, city.nation.get("war_news", "")])
	quit()
