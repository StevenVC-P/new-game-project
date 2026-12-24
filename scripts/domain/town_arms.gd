class_name TownArms
extends RefCounted

# Arms, armour and engines of war (owner, 2026-12-24; docs/PRODUCTION_LINES_AS_BUILT.md, Military craft).
# Made by the product lines' own trades: smiths, bowyers, joiners, weavers and tanners. What they are for:
# - the watch and the militia carry the best the town holds, families' own among it, one of each kind
#   (weapon, bow, body armour, shield, helmet, horse), and guard the town the better for it (TownDefense);
#   a kept watch post can also man a ballista;
# - some is lost or spent in every fight;
# - a nation at war buys them up (NationPolicy "sought"), engines for sieges among them.
# Towns make what their defenders lack, and stock for sale while their nation is at war; a town no band
# can reach, in a nation at peace, makes none. Catapults and rams besiege, which no town does yet: they are
# only for sale. Off without the product lines.

const ENGINE: String = "engine"
const ARROWS: String = "arrows"
const MOUNT: String = "mount"
const HARNESS: String = "harness"
const KIT: Array[String] = ["weapon", "bow", "body", "shield", "helmet", MOUNT]

static func is_arms(good: String) -> bool:
	return EconomyBalance.LINE_ARMS.has(good)

# The goods of a kind, best first.
static func get_kind(kind: String) -> Array[String]:
	var goods: Array[String] = []
	for good: String in EconomyBalance.LINE_ARMS:
		if EconomyBalance.LINE_ARMS[good]["kind"] == kind:
			goods.append(good)
	goods.sort_custom(func(a: String, b: String) -> bool: return float(EconomyBalance.LINE_ARMS[a]["guard"]) > float(EconomyBalance.LINE_ARMS[b]["guard"]))
	return goods

# --- Who carries what ------------------------------------------------------------------------------------

# What so many defenders and posts take up: {good: number}, the best of each kind first.
static func get_carried(city: City, defenders: int, posts: int) -> Dictionary:
	var carried: Dictionary = {}
	for kind: String in KIT + ([ENGINE] as Array[String]):
		var left: int = posts if kind == ENGINE else defenders
		for good: String in get_kind(kind):
			var taken: int = mini(left, ProductLines.get_stock(city, good)) if float(EconomyBalance.LINE_ARMS[good]["guard"]) > 0.0 else 0
			if taken > 0:
				carried[good] = taken
				left -= taken
	return carried

static func get_carried_now(city: City) -> Dictionary:
	var posts: int = city.defense.get_watch_posts_kept()
	return get_carried(city, posts + city.defense.called_household_ids.size(), posts)

# What it adds to the town's guard. Bows without arrows are worth nothing.
static func get_guard(city: City) -> int:
	if not ProductLines.is_on(city):
		return 0
	var guard: float = 0.0
	var carried: Dictionary = get_carried_now(city)
	var archers: int = count_archers(carried)
	var shooting: float = minf(1.0, float(ProductLines.get_stock(city, ARROWS)) / maxf(1.0, float(archers * EconomyBalance.ARMS_ARROWS_A_FIGHT)))
	for good: String in carried:
		var arm: Dictionary = EconomyBalance.LINE_ARMS[good]
		guard += float(carried[good]) * float(arm["guard"]) * (shooting if arm["kind"] == "bow" else 1.0)
	return int(floor(guard + 0.0001))

static func count_archers(carried: Dictionary) -> int:
	return get_kind("bow").reduce(func(total: int, good: String) -> int: return total + int(carried.get(good, 0)), 0)

# After a fight: arrows are spent, and part of all that was carried is broken or lost.
static func spend(city: City) -> void:
	if not ProductLines.is_on(city):
		return
	var carried: Dictionary = get_carried_now(city)
	lose_in_fight(city, carried, count_archers(carried) * EconomyBalance.ARMS_ARROWS_A_FIGHT)

# Takes the arrows shot and the arms broken out of the store; returns the broken, {good: number}. Drill uses
# them up too, less (MilitarySkill).
static func lose_in_fight(city: City, carried: Dictionary, arrows: int, share: float = EconomyBalance.ARMS_LOST_A_FIGHT, cause: String = "fought") -> Dictionary:
	var broken: Dictionary = {}
	TownLedger.lose(city, ARROWS, mini(ProductLines.get_stock(city, ARROWS), arrows), cause)
	for good: String in carried:
		var lost: int = mini(ProductLines.get_stock(city, good), ProductLines.take_whole(city, "fought:" + good, float(carried[good]) * share))
		TownLedger.lose(city, good, lost, cause)
		if lost > 0:
			broken[good] = lost
	return broken

# --- What the town wants made ------------------------------------------------------------------------------

static func is_at_war(city: City) -> bool:
	return NationCoin.is_on(city) and str(city.nation.get("event", "")) == NationPolicy.WAR

# Whom the town would arm: its watch and a full militia, where bands can reach it.
static func get_defenders(city: City) -> int:
	if not city.defense.has_map() or city.trade.get_link() == TownTrade.LINK_NONE:
		return 0
	return mini(city.households.size(), EconomyBalance.MILITIA_FAMILIES + city.defense.get_watch_posts_kept())

# How many of a good the town wants in store: for each defender who has nothing better of its kind, and
# some to sell while its nation is at war.
static func get_wanted(city: City, good: String) -> int:
	var arm: Dictionary = EconomyBalance.LINE_ARMS[good]
	var wanted: int = (int(arm["war_stock"]) if is_at_war(city) else 0) + FightingTradition.get_spares(city, good)
	var defenders: int = get_defenders(city)
	if good == ARROWS:
		return wanted + (defenders * EconomyBalance.ARMS_ARROWS_A_FIGHT * 2 if get_kind("bow").any(func(bow: String) -> bool: return ProductLines.get_stock(city, bow) > 0) else 0)
	if float(arm["guard"]) <= 0.0:
		return wanted
	var need: int = city.defense.get_watch_posts_kept() if arm["kind"] == ENGINE and defenders > 0 else defenders
	if arm["kind"] == MOUNT:
		need = ceili(float(defenders) * EconomyBalance.HORSE_DEFENDERS)
	for better: String in get_kind(str(arm["kind"])):
		if better == good:
			break
		need -= ProductLines.get_stock(city, better)
	return wanted + maxi(0, need)

# Horses held that defenders could ride: each wants harness.
static func get_riders(city: City) -> int:
	return mini(get_defenders(city), ProductLines.get_stock(city, "horses"))

# --- For the player ----------------------------------------------------------------------------------------

# "2 swords, 3 shields": what is held for war, or carried by those on guard now.
static func list(goods: Dictionary) -> String:
	var parts: Array[String] = []
	for good: String in goods:
		parts.append("%d %s" % [int(goods[good]), ProductLines.name_good(good)])
	return ", ".join(parts)

static func get_held(city: City) -> Dictionary:
	var held: Dictionary = {}
	for good: String in EconomyBalance.LINE_ARMS:
		if ProductLines.get_stock(city, good) > 0:
			held[good] = ProductLines.get_stock(city, good)
	return held
