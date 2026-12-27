extends "res://tests/foreign_affairs_validation.gd"

# The player's families and the ruling houses (CrownMarriage, docs/LIVING_WORLD.md): a match is judged by who the family
# is, costs it a child, holds the peace while the ruler lives and no longer, leaves blood at that court, and can bring
# the nation land when the house dies out. A saved game plays on the same.

func run_all() -> void:
	for test: String in ["test_the_match", "test_the_ruler_dies", "test_an_inheritance", "test_rulers_are_shown", "test_saves"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Crown marriage validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Crown marriage validation passed.")
	quit()

# The test nation, in a world whose crowns have rulers.
func lived_in() -> City:
	var city: City = nation()
	WorldTowns.turn_on(city)
	WorldWars._told = {}
	turn_year(3)
	return city

func marry_into(city: City, crown: Dictionary, household: Household) -> void:
	household.adult_children = 1
	_check(CrownMarriage.wed(city, crown, household), "they marry")

func test_the_match() -> bool:
	var city: City = lived_in()
	var crown: Dictionary = first(city)
	var id: int = int(crown["id"])
	for household: Household in city.households:
		household.adult_children = 0
	_check(ForeignAffairs.get_bar(city, id, "marriage") != "", "nobody to send, nothing to offer")
	var grown: Household = city.households[2]
	grown.adult_children = 1
	_check(ForeignAffairs.get_bar(city, id, "marriage") == "" and ForeignAffairs.get_candidates(city, crown, "marriage") == ([grown] as Array[Household]), "a family with a grown child may")
	crown["regard"] = 55.0
	var alone: float = ForeignAffairs.get_margin(city, crown, "marriage", grown, 0)
	for index: int in [5, 6, 7]:
		city.households[index].origin_household_id = grown.id
	_check(ForeignAffairs.get_margin(city, crown, "marriage", grown, 0) > alone + 5.0, "a house listens to a family with many homes: %.1f, then %.1f" % [alone, ForeignAffairs.get_margin(city, crown, "marriage", grown, 0)])
	crown["regard"] = 95.0
	ForeignAffairs.act(city, {"do": "draft", "to": id, "what": "marriage"})
	var card: String = str(ForeignAffairs.get_draft_card(city))
	_check(card.contains("4 homes bear its name") and card.contains("stays there") and card.contains("They will agree."), "the card says what it takes: " + card)
	ForeignAffairs.act(city, {"do": "send"})
	city.construction.day = int(city.defense.front["abroad"]["back"])
	ForeignAffairs.advance_day(city)
	_check(grown.adult_children == 0 and CrownMarriage.is_married(crown) and ForeignAffairs.has_treaty(city, id, "peace"), "the child stays there, and there is peace: " + str(city.defense.front["foreign_news"]))
	_check(not OwnNation.plan(city, "war:%d" % id), "nor may the player march on their own blood")
	_check(str(ForeignAffairs.weigh(city, crown)).contains("blood is at its court"), "it thinks the better of the nation")
	_check(str(ForeignAffairs.get_crown_card(city, crown)).contains("while this ruler lives"), "its card says so")
	return true

func test_the_ruler_dies() -> bool:
	var city: City = lived_in()
	var crown: Dictionary = first(city)
	marry_into(city, crown, city.households[1])
	var until: int = int(crown["reign_until"])
	var ruler: String = crown["ruler"]
	for year: int in range(4, until):
		turn_year(year)
		_check(CrownMarriage.is_married(crown) and (city.defense.front["pacts"] as Dictionary).has("%d:%d:%d" % [year, int(city.nation["id"]), int(crown["id"])]), "year %d: peace while the ruler lives" % year)
		_check(crown["ruler"] == ruler, "year %d: the same ruler" % year)
	turn_year(until)
	_check(not CrownMarriage.is_married(crown) and not ForeignAffairs.has_treaty(city, int(crown["id"]), "peace") and str(city.defense.front["foreign_news"]).contains("is dead"), "and ends with them: " + str(city.defense.front["foreign_news"]))
	turn_year(until + 1)
	_check(crown["ruler"] != ruler and crown.has("blood"), "another rules, and the blood is still there: %s, then %s" % [ruler, crown["ruler"]])
	return true

# The nation's land on that house's border, in a year its line ends.
func test_an_inheritance() -> bool:
	var city: City = lived_in()
	var crown: Dictionary = first(city)
	var own: int = int(city.nation["id"])
	var kingdom: WorldMapData.Kingdom = world.get_kingdom(int(crown["id"]))
	for since: int in [1, 38]:
		var facts: Dictionary = TownFront.gather(places)
		facts["kin"] = {"%d:%d" % [own, kingdom.id]: since}
		var state: Dictionary = WorldWars.replay(world, 0, 40, facts)
		for region: int in WorldWars.get_neighbours(world)[int(places[0]["region"])]:
			if region != WorldWars.get_capital_region(world, kingdom):
				state["owners"][region] = kingdom.id
		for key: int in state["crowns"]:
			state["crowns"][key]["claims"] = []
		var held: int = (state["owners"] as PackedInt32Array).count(own)
		var heir: int = WorldCrowns.inherit(world, state, kingdom, 40, WorldCrowns.make_rng(world, kingdom, 40, "test"))
		_check((heir == own) == (since == 1) and (state["owners"] as PackedInt32Array).count(own) == held + (1 if since == 1 else 0), "married in year %d, its line ends in 40: %s" % [since, "the land comes to the nation" if since == 1 else "too soon for an heir"])
		if heir == own:
			print("  " + WorldWars.describe(world, state["log"][-1]))
	return true

func test_rulers_are_shown() -> bool:
	var city: City = lived_in()
	var crown: Dictionary = first(city)
	_check(str(ForeignAffairs.get_crown_card(city, crown)["lines"]).contains("of the house of"), "its card names the ruler: " + str(crown["rule"]))
	_check(not WorldCrowns.get_lines(world, world.get_meta(WorldTowns.SHOWN), int(crown["id"])).is_empty(), "so does the map")
	crown["wants"] = ["Tarrow Plain"]
	_check(str(ForeignAffairs.weigh(city, crown)).contains("you hold Tarrow Plain, which it wants"), "and why it is against you")
	# Where the world isn't lived there is no one to marry.
	var still: City = nation()
	still.households[0].adult_children = 1
	_check(ForeignAffairs.get_bar(still, int(first(still)["id"]), "marriage") != "" and not first(still).has("ruler"), "a game begun before rulers has none")
	return true

func test_saves() -> bool:
	var city: City = lived_in()
	marry_into(city, first(city), city.households[1])
	var played: Array[String] = []
	var kept: PackedByteArray = var_to_bytes(GameState.capture_city(city))
	for again: bool in [false, true]:
		var one: City = GameState.restore_city(bytes_to_var(kept))
		places[0]["city"] = one
		if again:
			WorldWars._told = {}
			WorldTowns.draw(world, {})
		for year: int in range(4, 16):
			turn_year(year)
		played.append(var_to_str(one.defense.front))
	_check(played[0] == played[1], "loaded, twelve years come out the same")
	return true
