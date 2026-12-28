extends SceneTree

# Twenty years of a nation among its neighbours (ForeignAffairs), played four ways, month by month without the town's
# own days: "friend" sets its laws to its neighbours' taste, sends envoys wherever they will likely be heard and gives what is
# asked; "alone" does nothing and refuses; "false" makes treaties as a friend does, then breaks each to go to war on whom
# it can beat; "conqueror" makes none and goes to war every year it can. Prints, for each founding region
# and way: marches on the nation, armies at the gates, treaties, asks, coin and food given, lands, and what the crowns
# think at the end. Whether the word given matters, not whether a town lives.
#   --regions=a,b --years=20

const Setup = preload("res://tests/town_construction_validation.gd")
const TradeTest = preload("res://tests/trade_validation.gd")
const WAYS: Array[String] = ["friend", "alone", "false", "conqueror"]

var years: int = 20

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var named: PackedStringArray = []
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--regions="):
			named = argument.trim_prefix("--regions=").split(",")
		elif argument.begins_with("--years="):
			years = int(argument.trim_prefix("--years="))
	var world: WorldMapData = FixedWorldDefinition.build()
	if named.is_empty():
		for region: WorldMapData.Region in world.regions:
			if region.owner_kingdom_id >= 0 and region.id % 7 == 0 and not world.is_frozen_region(region):
				named.append(region.name)
	var totals: Dictionary = {}
	for region_name: String in named:
		for way: String in WAYS:
			var tally: Dictionary = play(region_name, way)
			if tally.is_empty():
				continue
			print("[PLAY] %s | %s | %s" % [region_name, way, JSON.stringify(tally)])
			if not totals.has(way):
				totals[way] = {}
			for key: String in tally:
				if tally[key] is float or tally[key] is int:
					totals[way][key] = float(totals[way].get(key, 0.0)) + float(tally[key])
			totals[way]["nations"] = int(totals[way].get("nations", 0)) + 1
	for way: String in totals:
		print("[PLAY] TOTAL | %s | %s" % [way, JSON.stringify(totals[way])])
	quit()

func play(region_name: String, way: String) -> Dictionary:
	var world: WorldMapData = FixedWorldDefinition.build()
	WorldWars.draw(world, WorldWars.get_founding_owners(world))
	var region: WorldMapData.Region = world.find_region_by_name(region_name)
	if region == null or region.owner_kingdom_id < 0:
		return {}
	var city: City = Setup.make_city()
	TradeTest.lay_road_north(city)
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	ForeignAffairs.turn_on(city)
	TradeLands.turn_on(city)
	city.defense.battles = true
	while city.households.size() < 20:
		var household: Household = Setup.make_city().households[city.households.size() % 6]
		household.id = 900 + city.households.size()
		city.households.append(household)
	for household: Household in city.households:
		household.working_adults = maxi(2, household.working_adults)
	NationCoin.join(city, world.world_seed, world.get_kingdom(region.owner_kingdom_id))
	NationTrade.meet_towns(city, world, region.centroid)
	var places: Array[Dictionary] = [{"city": city, "position": region.centroid, "region": region.id}]
	TownFront.advance_month(world, places, 0, 2)
	city.realm["people"] = EconomyBalance.OWN_NATION_PEOPLE
	OwnNation.declare(city, "iron")
	TownFront.end_siege(city, true, true)
	city.defense.end_raid()
	TownFront.advance_month(world, places, 1, 6)
	if not OwnNation.is_ruled(city):
		return {}
	var tally: Dictionary = {"armies": 0, "marched_on": 0, "treaties": 0, "refused": 0, "asked": 0, "envoys": 0, "coin": 0, "food": 0, "broken": 0}
	for month in range(24, 24 + years * 12):
		city.construction.day = month * 30
		city.resources["migration_month_index"] = month
		city.resources[NationCoin.COIN] = 3000
		city.resources["food"] = 3000
		for household: Household in city.households:
			WarWounds.call_home(household)
		city.nation["serving"] = []
		TownFront.advance_month(world, places, month / 12, month % 12 + 1)
		if TownFront.is_besieged(city):
			tally["armies"] += 1
			TownFront.end_siege(city, true, true)
			city.defense.end_raid()
		NationPolicy.advance_day(city)
		ForeignAffairs.advance_day(city)
		var news: String = str(city.defense.front.get("foreign_news", []))
		tally["treaties"] += 1 if news.contains("brought home a treaty") else 0
		tally["refused"] += 1 if news.contains("without a treaty") else 0
		city.defense.front["foreign_news"] = []
		decide(city, way, tally, month)
		tally["coin"] += 3000 - int(city.resources[NationCoin.COIN])
		tally["food"] += 3000 - int(city.resources["food"])
	var own: int = int(city.nation["id"])
	for entry: Dictionary in WorldWars.replay(world, 0, 2 + years, TownFront.gather(places))["log"]:
		if entry["kind"] != "settled" and int(entry["attacker"]) != own and (int(entry["by"]) == own or int(entry["from"]) == own):
			tally["marched_on"] += 1
	tally["lands"] = int(city.defense.front.get("lands", 0))
	tally["crowns"] = ForeignAffairs.get_crowns(city).size()
	tally["regard"] = snappedf(ForeignAffairs.get_crowns(city).values().reduce(func(sum: float, crown: Dictionary) -> float: return sum + ForeignAffairs.get_regard(crown), 0.0) / maxf(1.0, float(tally["crowns"])), 0.1)
	return tally

func decide(city: City, way: String, tally: Dictionary, month: int) -> void:
	for key: String in ForeignAffairs.get_crowns(city):
		var crown: Dictionary = ForeignAffairs.get_crown(city, int(key))
		if not (crown["ask"] as Dictionary).is_empty():
			tally["asked"] += 1
			ForeignAffairs.answer_ask(city, int(key), way in ["friend", "false"] and ForeignAffairs.can_grant(city, crown))
	if way == "alone":
		return
	if way == "conqueror":
		go_to_war(city, tally, month)
		return
	if month % 12 == 0:
		please(city)
	for what: String in [ForeignAffairs.PEACE, ForeignAffairs.TRADE, ForeignAffairs.ALLIANCE]:
		for key: String in ForeignAffairs.get_crowns(city):
			var crown: Dictionary = ForeignAffairs.get_crown(city, int(key))
			var able: Array[Household] = ForeignAffairs.get_candidates(city, crown)
			if able.is_empty() or ForeignAffairs.get_bar(city, int(key), what) != "" or ForeignAffairs.has_treaty(city, int(key), what):
				continue
			for gift in range(EconomyBalance.ENVOY_GIFTS.size()):
				if ForeignAffairs.get_margin(city, crown, what, able[0], gift) >= 0.0 and ForeignAffairs.send(city, int(key), what, able[0].id, gift):
					tally["envoys"] += 1
					return
	if way == "false":
		go_to_war(city, tally, month)

func go_to_war(city: City, tally: Dictionary, month: int) -> void:
	if month % 12 != 1:
		return
	for one: Dictionary in city.defense.front.get("neighbours", []):
		if OwnNation.describe_odds(one, OwnNation.get_fighters(city)) in ["looks well", "could go either way"]:
			tally["broken"] += 1 if ForeignAffairs.break_word(city, int(one["id"])) else 0
			if OwnNation.plan(city, "war:%d" % int(one["id"])):
				OwnNation.plan(city, "fighters")
				return

# The laws its neighbours between them like best, each set by the player's own button.
func please(city: City) -> void:
	for part: String in ["duty", "traders", "foreign", "conduct", "weight", "mint", "doctrine"]:
		var best: Variant = null
		var most: float = -INF
		for value: Variant in OwnNation.LAWS[part]:
			var liked: float = 0.0
			for crown: Dictionary in ForeignAffairs.get_crowns(city).values():
				liked += float(ForeignAffairs.TASTES[crown["character"]].get(ForeignAffairs.get_duty_word(float(value)) if part == "duty" else "%s:%s" % [part, value], 0.0))
			if liked > most:
				most = liked
				best = value
		for _step in range(OwnNation.LAWS[part].size()):
			var coming: Dictionary = city.nation.get("coming", {})
			if (NationPolicy.get_policy(city) if coming.is_empty() else coming["policy"]).get(part) == best:
				break
			OwnNation.change_law(city, part)
