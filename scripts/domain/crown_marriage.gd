class_name CrownMarriage
extends RefCounted

# A child of one of the nation's families marries into a crown's ruling house (docs/LIVING_WORLD.md). An envoy asks for it
# as for a treaty (ForeignAffairs, MARRIAGE), and a house listens to a family by what it holds dear and by its standing.
# While that ruler lives the two are at peace. After, the family's blood is at that court, which thinks better of the
# nation for good; and should the house die out, the land on the border comes to the nation (WorldCrowns.inherit).
#
# Kept on the crown: "ruler", "house", "reign_until" (from WorldCrowns; the player isn't told when), "blood" (the name of
# the family whose child went there). In City.defense.front["kin"] ({"own:crown": the year}), which WorldWars is handed.

const KIN: String = "kin"

# From the world's own years, as each begins (ForeignAffairs.meet).
static func note_ruler(city: City, crown: Dictionary, world: WorldMapData, state: Dictionary) -> void:
	var id: int = int(crown["id"])
	var ruling: Dictionary = WorldCrowns.get_crown(state, id)
	if ruling.is_empty():
		return
	var now: String = WorldCrowns.describe_ruler(ruling)
	if crown.has("ruler") and str(crown["ruler"]) != now and bool(crown.get("borders", false)) and not is_married(crown):
		ForeignAffairs.tell(city, "%s rules %s now, and means %s." % [now, crown["name"], WorldCrowns.AIMS[ruling["aim"]]])
	crown["ruler"] = now
	crown["house"] = ruling["house"]
	crown["reign_until"] = int(ruling["until"])
	crown["rule"] = WorldCrowns.get_lines(world, state, id)
	var kingdom: WorldMapData.Kingdom = world.get_kingdom(id)
	var held: Array[int] = WorldWars.get_border(world, state["owners"], id, int(city.nation["id"]))
	crown["wants"] = WorldCrowns.get_wanted(world, state, kingdom, held).map(func(region: int) -> String: return world.get_region(region).name) if WorldCrowns.is_against(world, state, id, int(city.nation["id"])) else []

static func is_known(crown: Dictionary) -> bool:
	return crown.has("reign_until")

static func is_married(crown: Dictionary) -> bool:
	return (crown["treaties"] as Dictionary).has(ForeignAffairs.MARRIAGE)

static func can_send(household: Household) -> bool:
	return household.adult_children > 0

# How a ruling house looks on a family beyond what it believes: the homes of its name, and whether it keeps the town.
static func get_standing(city: City, household: Household) -> float:
	var homes: int = city.get_lineage_household_count(city.get_lineage_origin_id(household))
	return minf(EconomyBalance.MATCH_HOMES_MOST, float(homes - 1) * EconomyBalance.MATCH_HOME) + (EconomyBalance.MATCH_KEEPER if household.id == int(city.steward.get("id", -1)) else 0.0)

static func describe_standing(city: City, household: Household) -> String:
	var homes: int = city.get_lineage_household_count(city.get_lineage_origin_id(household))
	return "%d homes bear its name." % homes if homes > 1 else "Its name is not known beyond the town."

# The wedding, once the envoy is home with a yes.
static func wed(city: City, crown: Dictionary, household: Household) -> bool:
	if not can_send(household):
		ForeignAffairs.tell(city, "%s would have had the match, but %s no longer has a child to send." % [crown["name"], FamilyNames.get_full(city, household)])
		return false
	household.adult_children -= 1
	var family: String = FamilyNames.get_lineage(city, household)
	crown["treaties"][ForeignAffairs.MARRIAGE] = int(crown["reign_until"])
	crown["treaties"][ForeignAffairs.PEACE] = maxi(int((crown["treaties"] as Dictionary).get(ForeignAffairs.PEACE, 0)), int(crown["reign_until"]))
	crown["blood"] = family
	if not city.defense.front.has(KIN):
		city.defense.front[KIN] = {}
	var key: String = "%d:%d" % [int(city.nation["id"]), int(crown["id"])]
	if not (city.defense.front[KIN] as Dictionary).has(key):
		city.defense.front[KIN][key] = ForeignAffairs.get_year(city)
	# A great match to some; a child lost to strangers, to others.
	var origin: int = city.get_lineage_origin_id(household)
	for other: Household in city.households:
		if city.get_lineage_origin_id(other) != origin:
			continue
		var felt: int = 1
		for value: String in EconomyBalance.MATCH_FELT:
			felt += int(EconomyBalance.MATCH_FELT[value]) if HouseholdCharacter.get_strength(other, value) > 0 else 0
		other.contentment = clampi(other.contentment + signi(felt), 0, EconomyBalance.MAX_CONTENTMENT)
	city.update_worker_counts()
	city.settlement.record("crown_marriage_%d" % city.construction.day, "A child of the %s family married into the house of %s, which rules %s" % [family, crown["house"], crown["name"]])
	ForeignAffairs.tell(city, "A child of the %s family has married into the house of %s. There is peace with %s while %s rules." % [family, crown["house"], crown["name"], str(crown["ruler"]).get_slice(",", 0)])
	return true

# The ruler is dead, and the peace with them.
static func end(city: City, crown: Dictionary) -> void:
	crown["treaties"].erase(ForeignAffairs.MARRIAGE)
	crown["treaties"].erase(ForeignAffairs.PEACE)
	ForeignAffairs.tell(city, "%s of %s is dead, and the peace your marriage made with them. The %s blood is still at that court." % [str(crown["ruler"]).get_slice(",", 0), crown["name"], crown["blood"]])
