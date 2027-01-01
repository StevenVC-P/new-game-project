class_name TownDefense
extends RefCounted

# Village defense (docs/FIRST_STAGE_LOOP.md, milestone 5; docs/WARFARE_AND_CONFLICT_MODEL.md,
# defense first at village scale). Light by design: bandit raids on the stores, a watch, and a
# militia; no army.
#
# Bandits follow the roads: from the second year, in spring, summer, and autumn, a town traders
# can reach may draw a band, more often at a crossroads, and the richer its stores the likelier
# and bolder the band. Towns far from roads see none. A band is seen on the road some days before
# it comes, so the player can answer it:
# - a watch post, kept by a family (soldier families suit the shield calling), guards the town
#   all year;
# - the militia: the player calls families up when a band is seen; they leave their work until the
#   band is dealt with, so a call-up costs the town that work.
# A band that meets enough guard is driven off. Otherwise it takes a share of the food, tools, and
# wood, less the more guard it met, and never so much food that the town cannot eat for a month;
# no raid alone ends a town. A town that failed to defend its families loses some of their
# contentment. Both guard the better for the arms the town holds (TownArms). Numbers in EconomyBalance
# (Defense).
#
# With `battles` on (set by WholeWorld, off in a bare City), the raid is fought by TownBattle instead of
# compared as two numbers, and the families who fight can be wounded or killed (WarWounds).

const WATCH_POST: String = "watch_post"
const SEASON_WINTER: int = 3
const RAIDED_GOODS: Array[String] = ["food", "tools", "wood"]

var _city_ref: WeakRef = null
var city: City:
	get:
		return _city_ref.get_ref() as City
# A band seen on the road: the day it comes and how strong it is; -1 when none.
var raid_day: int = -1
var raid_strength: int = 0
# Families called up to the militia until the band is dealt with.
var called_household_ids: Array[int] = []
var raids: int = 0
var raids_driven_off: int = 0
var last_raid_text: String = ""
# The battles trial: the town's switch, the last few reports (TownBattle.resolve_raid; plain data), and how
# many of its fighters have been wounded and killed.
var battles: bool = false
var battle_reports: Array = []
var wounded: int = 0
var killed: int = 0
# The town's training (MilitarySkill; only with battles on): how often the watch drills, whether the militia
# musters each season, who is mustered now, and who drills instead of working today.
var drill: String = MilitarySkill.NO_DRILL
var musters: bool = false
var mustered_household_ids: Array[int] = []
var drilling_household_ids: Array[int] = []
# Whether the community pays those who fight and muster, in the nation's coin (WarCulture.pay); who the band on
# the road is ("" plain bandits; EconomyBalance.BATTLE_BANDS); the day the town last paid one off, -1 never; and
# what the town is known for in a fight (FightingTradition).
var pays: bool = false
var raid_kind: String = ""
var tribute_day: int = -1
var tradition: Dictionary = {}
# The raiders' camp, whoever has marched out, and until when a burned camp keeps bands away (TownMarch).
var camp: Dictionary = {}
var march: Dictionary = {}
var quiet_until: int = 0
# The world's wars where they touch this town (TownFront).
var front: Dictionary = {}

func _init(owner: City) -> void:
	_city_ref = weakref(owner)

func has_map() -> bool:
	return not city.local_map.is_empty()

func is_band_coming() -> bool:
	return raid_day >= 0

func advance_day() -> void:
	if not has_map():
		return
	if not battles and city.has_meta(TownBattle.META):
		battles = true
	WarWounds.advance_day(city)
	if TownBattle.is_on(city):
		MilitarySkill.advance_day(city)
		WarCulture.advance_day(city)
		FightingTradition.advance_day(city)
		NationArms.advance_day(city)
		TownMarch.advance_day(city)
	var today: int = city.construction.day
	if is_band_coming():
		if today >= raid_day:
			resolve_raid()
		return
	# Where robbers weigh the town against its neighbours (Perils), they send the bands.
	if Perils.is_felt(city):
		return
	if today < EconomyBalance.BANDITS_FROM_DAY or today % EconomyBalance.BANDIT_ROLL_INTERVAL_DAYS != 0 or city.get_season_index() == SEASON_WINTER:
		return
	var rng: RandomNumberGenerator = make_rng(today)
	if rng.randf() < get_monthly_chance():
		raid_day = today + EconomyBalance.BANDIT_WARNING_DAYS
		raid_strength = clampi(roundi(EconomyBalance.BANDIT_BASE_STRENGTH * get_temptation()) + rng.randi_range(0, 1), 1, EconomyBalance.BANDIT_MAX_STRENGTH)
		if TownBattle.is_on(city):
			raid_kind = choose_kind(today)
			raid_strength = mini(raid_strength, get_most_raiders())

# A band of Perils sets out for the town: false when it must wait, for one already on the road or nobody to come to.
func send_band(men: int, kind: String) -> bool:
	if not has_map() or is_band_coming() or city.households.is_empty():
		return false
	raid_day = city.construction.day + EconomyBalance.BANDIT_WARNING_DAYS
	raid_strength = clampi(men, 1, EconomyBalance.BANDIT_MAX_STRENGTH)
	if TownBattle.is_on(city):
		raid_strength = mini(men, get_most_raiders())
		raid_kind = kind
	return true

func make_rng(today: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), today, "bandits"])
	return rng

# The most raiders a town this size draws, where they are fought.
func get_most_raiders() -> int:
	return maxi(1, ceili(float(city.households.size()) / EconomyBalance.BATTLE_BAND_FAMILIES))

# Who the band is, from its own seed: hunger and war in the nation send their own kinds, and riders come only
# through horse country.
func choose_kind(today: int) -> String:
	var odds: Dictionary = {}
	var total: int = 0
	for kind: String in EconomyBalance.BATTLE_BANDS:
		var gang: Dictionary = EconomyBalance.BATTLE_BANDS[kind]
		if bool(gang.get("herds", false)) and (HorseCountry.get_level(city) != HorseCountry.HERDS or TownBattle.get_ground(city) != "open"):
			continue
		if bool(gang.get("abroad", false)) and NationArms.get_enemy(city).is_empty():
			continue
		odds[kind] = int(gang["odds"]) + (EconomyBalance.BATTLE_BAND_EVENT_ODDS if gang["event"] != "" and str(city.nation.get("event", "")) == gang["event"] else 0)
		total += int(odds[kind])
	var pick: int = posmod(hash([city.founding_seed, int(city.tile.x), int(city.tile.y), today, "band"]), total)
	for kind: String in odds:
		pick -= int(odds[kind])
		if pick < 0:
			return kind
	return ""

# A band's monthly chance: by how the town is reached, times how tempting its stores are, and more for a while
# after it has paid one off.
func get_monthly_chance() -> float:
	return float(EconomyBalance.BANDIT_MONTHLY_CHANCE.get(city.trade.get_link(), 0.0)) * get_temptation() * (EconomyBalance.TRIBUTE_TEMPTS if tribute_day >= 0 and city.construction.day - tribute_day < EconomyBalance.TRIBUTE_DAYS else 1.0) * TownMarch.get_pull(city)

# The stores' worth in grain against TEMPTING_STORE_GRAIN, within limits.
func get_temptation() -> float:
	var worth: float = 0.0
	for good: String in EconomyBalance.VALUE_IN_GRAIN.keys():
		worth += float(city.resources.get(good, 0)) * TownTrade.get_value(good)
	return clampf(worth / EconomyBalance.TEMPTING_STORE_GRAIN, EconomyBalance.TEMPTATION_MIN, EconomyBalance.TEMPTATION_MAX)

func get_watch_posts_kept() -> int:
	return get_keepers().size()

# The family keeping each kept post (-1: a hired hand). A family whose adults are all laid up keeps none.
func get_keepers() -> Array[int]:
	var keepers: Array[int] = []
	for building: Building in city.buildings:
		if BuildingTiers.get_base_type(building.type) == WATCH_POST and building.assigned_workers > 0:
			var household: Household = city.get_household_by_id(building.assigned_household_id)
			if household == null or not household.is_laid_up():
				keepers.append(building.assigned_household_id)
	return keepers

func get_guard() -> int:
	return get_watch_posts_kept() * EconomyBalance.WATCH_POST_GUARD + called_household_ids.size() * EconomyBalance.MILITIA_GUARD + TownArms.get_guard(city) + GreatWorks.get_guard(city)

# Away from its work, with the militia or at drill.
func is_called_up(household_id: int) -> bool:
	return household_id >= 0 and (called_household_ids.has(household_id) or drilling_household_ids.has(household_id) or WagonTrain.is_away(city, household_id))

# The player's military choices, from the Community page and the band's card: {"drill": stance}, {"musters": bool},
# {"pays": bool}, {"buy_off": true} {"summons": answer}
# (NationArms), {"march": who} (TownMarch) {"front": answer} (TownFront) or a nation's own
# "declare", "law" and "plan" (OwnNation).
func set_training(change: Dictionary) -> void:
	if MilitarySkill.STANCES.has(change.get("drill", "")):
		drill = change["drill"]
	if change.has("musters"):
		musters = bool(change["musters"])
	if change.has("pays"):
		pays = bool(change["pays"])
	if change.has("buy_off"):
		buy_off()
	if change.has("march"):
		TownMarch.set_out(city, str(change["march"]))
	OwnNation.answer(city, change)
	TownCredit.answer(city, change)
	SisterTowns.answer(city, change)
	TownHalls.answer(city, change)
	GreatFamilies.answer(city, change)
	if change.has("honour"):
		WayOfLife.honour(city, str(change["honour"]))
	if change.has("front"):
		TownFront.answer(city, str(change["front"]))
	if change.has("summons"):
		NationArms.answer(city, str(change["summons"]))

# What would send the band off, from the community's own goods: food if it has enough, else coin. {} when it
# has neither.
func get_tribute() -> Dictionary:
	var worth: int = raid_strength * int(EconomyBalance.BATTLE_BANDS[get_kind()]["tribute"])
	if TownLedger.get_community(city, "food") >= worth:
		return {"good": "food", "amount": worth}
	if NationCoin.is_on(city):
		var coins: int = NationCoin.to_coins(city, float(worth))
		if TownLedger.get_community(city, NationCoin.COIN) >= coins:
			return {"good": NationCoin.COIN, "amount": coins}
	return {}

func get_kind() -> String:
	return raid_kind if raid_kind != "" else "outlaws"

# Pays the band to go. No one is hurt; the word gets round, and families take it by their values.
func buy_off() -> bool:
	var tribute: Dictionary = get_tribute() if is_band_coming() and TownBattle.is_on(city) else {}
	if tribute.is_empty():
		return false
	city.remove_resource(tribute["good"], int(tribute["amount"]), "tribute")
	for household: Household in city.households:
		var felt: int = 0
		for value: String in EconomyBalance.TRIBUTE_SHAMES:
			felt -= 1 if HouseholdCharacter.get_strength(household, value) > 0 else 0
		for value: String in EconomyBalance.TRIBUTE_SUITS:
			felt += 1 if HouseholdCharacter.get_strength(household, value) > 0 else 0
		household.contentment = clampi(household.contentment + signi(felt) * EconomyBalance.TRIBUTE_FELT, 0, EconomyBalance.MAX_CONTENTMENT)
	tribute_day = city.construction.day
	last_raid_text = "Paid %s to go on day %d: %d %s" % [EconomyBalance.BATTLE_BANDS[get_kind()]["name"], tribute_day, int(tribute["amount"]), tribute["good"]]
	if TownFront.is_besieged(city):
		TownFront.end_siege(city, true, false)
	end_raid()
	return true

# The player calls up the militia while a band is coming: up to MILITIA_FAMILIES families, those of
# the shield first, then those with time to spare, then the rest; never the watch post's keepers.
func call_militia() -> bool:
	if not is_band_coming() or not called_household_ids.is_empty():
		return false
	called_household_ids = choose_militia()
	return not called_household_ids.is_empty()

func choose_militia(most: int = -1) -> Array[int]:
	var keepers: Array[int] = []
	for building: Building in city.buildings:
		if BuildingTiers.get_base_type(building.type) == WATCH_POST and building.assigned_household_id >= 0:
			keepers.append(building.assigned_household_id)
	var candidates: Array[Household] = []
	for household: Household in city.households:
		if not keepers.has(household.id) and not household.is_laid_up() and not WarWounds.is_away(household) and not WagonTrain.is_away(city, household.id):
			candidates.append(household)
	candidates.sort_custom(func(a: Household, b: Household) -> bool: return militia_rank(a) > militia_rank(b))
	var chosen: Array[int] = []
	for household: Household in candidates.slice(0, most if most >= 0 else get_militia_size()):
		chosen.append(household.id)
	return chosen

# An army is met by twice as many as a band.
func get_militia_size() -> int:
	return EconomyBalance.MILITIA_FAMILIES * (2 if TownFront.is_besieged(city) else 1)

func militia_rank(household: Household) -> int:
	var rank: int = 0
	if household.get_match_quality(WATCH_POST) == CultureEffects.MATCH_GOOD:
		rank += 2
	if household.is_available():
		rank += 1
	# Where fighters can die, a lone parent of children is called last.
	if TownBattle.is_on(city):
		if WarWounds.risks_orphans(household):
			rank -= 4
		if MilitarySkill.is_trained(household):
			rank += 1
	return rank

# The band comes: driven off by enough guard, or it takes its share of the stores.
func resolve_raid() -> void:
	if TownBattle.is_on(city):
		fight_raid()
		return
	var guard: int = get_guard()
	raids += 1
	TownArms.spend(city)
	if guard >= raid_strength:
		raids_driven_off += 1
		last_raid_text = "Bandits driven off on day %d (band %d, guard %d)" % [city.construction.day, raid_strength, guard]
	else:
		var share: float = EconomyBalance.RAID_TAKE_SHARE * (1.0 - float(guard) / float(raid_strength))
		var taken: Dictionary = take_loot(share)
		lose_contentment()
		last_raid_text = "Bandits raided on day %d: took %s" % [city.construction.day, list_loot(taken)]
	end_raid()

# The raid as a battle (TownBattle).
func fight_raid() -> void:
	raids += 1
	var report: Dictionary = TownBattle.resolve_raid(city, raid_strength, get_kind())
	if bool(report["won"]):
		raids_driven_off += 1
	else:
		lose_contentment()
	add_report(report)
	TownMarch.settle_band(city, report)
	if TownFront.is_besieged(city):
		TownFront.end_siege(city, bool(report["won"]), true)
	end_raid()

func add_report(report: Dictionary) -> void:
	last_raid_text = TownBattle.get_headline(report)
	battle_reports.append(report)
	while battle_reports.size() > EconomyBalance.BATTLE_REPORTS_KEPT:
		battle_reports.pop_front()

# Takes this share of the raided goods, leaving RAID_FOOD_KEPT_DAYS of food, and no more in all than `carry`
# (-1: no limit). Returns {good: amount}.
func take_loot(share: float, carry: int = -1, cause: String = "raided") -> Dictionary:
	var taken: Dictionary = {}
	var total: int = 0
	for good: String in RAIDED_GOODS:
		var keep: int = 0
		if good == "food":
			keep = int(float(city.resources["food_consumption_rate"]) * EconomyBalance.RAID_FOOD_KEPT_DAYS)
		var amount: int = mini(int(float(city.resources.get(good, 0)) * share), maxi(0, int(city.resources.get(good, 0)) - keep))
		if amount > 0:
			taken[good] = amount
			total += amount
	for good: String in taken.keys():
		if carry >= 0 and total > carry:
			taken[good] = int(float(taken[good]) * float(carry) / float(total))
		if int(taken[good]) <= 0:
			taken.erase(good)
			continue
		TownLedger.lose(city, good, int(taken[good]), cause)
	return taken

static func list_loot(taken: Dictionary) -> String:
	var parts: Array[String] = []
	for good: String in taken:
		parts.append("%d %s" % [int(taken[good]), good])
	return ", ".join(parts) if not parts.is_empty() else "little"

func lose_contentment() -> void:
	for household: Household in city.households:
		household.contentment = maxi(0, household.contentment - EconomyBalance.RAID_CONTENTMENT_LOSS)

func end_raid() -> void:
	raid_day = -1
	raid_strength = 0
	raid_kind = ""
	called_household_ids.clear()

# Sidebar lines: the guard and the last raid. A band on the road is an alert in the top bar
# (TownStatusBar), with the militia button in the sidebar.
func get_notices() -> Array[String]:
	var lines: Array[String] = []
	if not has_map():
		return lines
	if is_band_coming() and not called_household_ids.is_empty():
		lines.append("Militia called: %d families (guard %d)" % [called_household_ids.size(), get_guard()])
	elif city.trade.get_link() == TownTrade.LINK_NONE:
		pass
	elif get_watch_posts_kept() > 0:
		lines.append("Watch kept: %d post%s" % [get_watch_posts_kept(), "" if get_watch_posts_kept() == 1 else "s"])
	if Perils.is_felt(city) and city.construction.day >= Calendar.DAYS_PER_YEAR / 2:
		lines.append_array(Perils.describe_risk(city).slice(0, 2))
	if FightingTradition.get_id(city) != "":
		lines.append("Home of %s" % EconomyBalance.WAR_TRADITIONS[FightingTradition.get_id(city)]["name"])
	if last_raid_text != "":
		lines.append(last_raid_text)
	return lines
