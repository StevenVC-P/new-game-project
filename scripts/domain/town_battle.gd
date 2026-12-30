class_name TownBattle
extends RefCounted

# Battles by cohort (docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, M1; numbers in EconomyBalance, Battles by
# cohort). Off unless the town's switch is on (TownDefense.battles, set by WholeWorld; the meta
# "town_battles" for harness runs); off, TownDefense compares guard and strength as before.
#
# Both sides are summed into cohorts: so many fighters of one role, kit band and practice, with one stat
# sheet. The fight never looks at a family. Five phases: the volley, the post stormed, the charge, rounds of
# melee until a side breaks, then the pursuit. What tips it is soft: roles, kit, ground and luck shift each
# blow a little, and numbers still matter most. Everything random comes from one seed made of the town, the
# day and the raid, so a loaded game fights the battle the original would have.
#
# A town's fighters are one from each family on guard: the watch posts' keepers and the called-up militia.
# They take up the best arms the town holds (assign), each what it is best with (MilitarySkill). The fallen are given back to their
# families by WarWounds.
#
# Each of the town's fighters brings its family's ways (WarCulture), averaged over its cohort as a "temper".
# Bands come in kinds (EconomyBalance.BATTLE_BANDS).

const META: String = "town_battles"
const STATS: Array[String] = ["attack", "volley", "def_melee", "def_ranged", "def_charge", "armour_pierce", "siege", "speed", "carry", "ammo_use", "charge"]
const KIT_NAMES: Array[String] = ["light", "medium", "heavy"]
const SHIELDED: String = "shielded"

static func is_on(city: City) -> bool:
	return city.defense.battles or city.has_meta(META)

# --- Fighters and cohorts ----------------------------------------------------------------------------------

# One fighter: its role from the arm in its hand, its stats from the role, the rest of its kit and its practice.
static func make_fighter(role: String, kit: Array[String], household_id: int = -1, skill: float = 1.0, band: String = "") -> Dictionary:
	var fighter: Dictionary = {"role": role, "household_id": household_id, "armour": 0.0, "shield": kit.has("shields"), "skill": band if band != "" else MilitarySkill.BANDS[1 if skill > 1.0 else 0], "gear": kit, "bareback": false, "temper": {}}
	for stat: String in STATS:
		fighter[stat] = float(EconomyBalance.BATTLE_ROLES[role][stat])
	for good: String in kit:
		var adds: Dictionary = EconomyBalance.BATTLE_KIT.get(good, {})
		for stat: String in adds:
			fighter[stat] = float(fighter[stat]) + float(adds[stat])
	for stat: String in ["attack", "volley", "def_melee", "def_ranged", "def_charge"]:
		fighter[stat] = float(fighter[stat]) * skill
	fighter["kit"] = KIT_NAMES[EconomyBalance.BATTLE_KIT_BANDS.filter(func(from: float) -> bool: return float(fighter["armour"]) >= from).size()]
	return fighter

# Fighters of one role, kit band and practice are one cohort, with their average stats.
static func make_cohorts(fighters: Array[Dictionary]) -> Array[Dictionary]:
	var by_key: Dictionary = {}
	for fighter: Dictionary in fighters:
		var key: String = "%s|%s|%s" % [fighter["role"], fighter["kit"], fighter["skill"]]
		if not by_key.has(key):
			var cohort: Dictionary = {"role": fighter["role"], "kit": fighter["kit"], "skill": fighter["skill"], "count": 0, "shields": 0, "household_ids": [], "armour": 0.0, "temper": WarCulture.make_temper()}
			for stat: String in STATS:
				cohort[stat] = 0.0
			by_key[key] = cohort
		var into: Dictionary = by_key[key]
		into["count"] = int(into["count"]) + 1
		into["shields"] = int(into["shields"]) + (1 if bool(fighter["shield"]) else 0)
		(into["household_ids"] as Array).append(fighter["household_id"])
		for stat: String in STATS + (["armour"] as Array[String]):
			into[stat] = float(into[stat]) + float(fighter[stat])
		# A factor's average, one fighter at a time: exactly 1.0 where no one has a temper.
		for part: String in WarCulture.PARTS:
			into["temper"][part] = float(into["temper"][part]) + (float((fighter["temper"] as Dictionary).get(part, 1.0)) - float(into["temper"][part])) / float(into["count"])
	var cohorts: Array[Dictionary] = []
	for cohort: Dictionary in by_key.values():
		for stat: String in STATS + (["armour"] as Array[String]):
			cohort[stat] = float(cohort[stat]) / float(cohort["count"])
		cohort["standing"] = float(cohort["count"])
		var tags: Array = (EconomyBalance.BATTLE_ROLES[cohort["role"]]["tags"] as Array).duplicate()
		if int(cohort["shields"]) * 2 >= int(cohort["count"]):
			tags.append(SHIELDED)
		cohort["tags"] = tags
		cohorts.append(cohort)
	return cohorts

static func make_side(fighters: Array[Dictionary], defence: float, breaks_at: float, arrows: int) -> Dictionary:
	return {"cohorts": make_cohorts(fighters), "defence": defence, "breaks_at": breaks_at, "arrows": arrows, "arrows_spent": 0, "broke": false, "fortune": 1.0}

# A gang of so many, in the shares of its kind's roles (the largest remainders first).
static func make_band(strength: int, kind: String = "outlaws") -> Dictionary:
	var gang: Dictionary = EconomyBalance.BATTLE_BANDS[kind]
	var shares: Dictionary = gang["roles"]
	var kit: Array[String] = []
	kit.assign(gang["kit"])
	var roles: Array = shares.keys()
	var counts: Dictionary = {}
	var left: int = strength
	for role: String in roles:
		counts[role] = int(floor(float(shares[role]) * strength))
		left -= int(counts[role])
	while left > 0:
		var most: String = roles[0]
		for role: String in roles:
			if float(shares[role]) * strength - float(counts[role]) > float(shares[most]) * strength - float(counts[most]) + 0.0001:
				most = role
		counts[most] = int(counts[most]) + 1
		left -= 1
	var fighters: Array[Dictionary] = []
	for role: String in roles:
		for _one in range(int(counts[role])):
			fighters.append(make_fighter(role, kit, -1, float(gang["skill"])))
	return make_side(fighters, 1.0, float(gang["breaks"]), strength * EconomyBalance.ARMS_ARROWS_A_FIGHT)

# The town's own: a fighter for each kept post and each family called up.
static func make_defenders(city: City, paid: bool = false) -> Dictionary:
	return make_guard(city, city.defense.called_household_ids, paid)

# The watch and these families, or with `away` these families alone, on a march (TownMarch).
static func make_guard(city: City, called: Array[int], paid: bool, away: bool = false, friends: Array[Dictionary] = []) -> Dictionary:
	var keepers: Array[int] = []
	if not away:
		keepers = city.defense.get_keepers()
	var militia: Array[int] = []
	for household_id: int in called:
		var household: Household = city.get_household_by_id(household_id)
		if household != null and not household.is_laid_up():
			militia.append(household_id)
	var arrows: int = ProductLines.get_stock(city, TownArms.ARROWS) if ProductLines.is_on(city) else 0
	var fighters: Array[Dictionary] = assign(city, keepers, militia)
	if not away:
		fighters.append_array(TownFront.get_relief(city))
		fighters.append_array(RealmGuard.get_fighters(city))
	fighters.append_array(friends)
	var culture: Dictionary = WarCulture.prepare(city, fighters, paid, away)
	var steady: float = 0.0
	for fighter: Dictionary in fighters:
		steady += MilitarySkill.get_level(city, city.get_household_by_id(fighter["household_id"]), MilitarySkill.FORMATION) / float(fighters.size())
	var side: Dictionary = make_side(fighters, EconomyBalance.BATTLE_HOME_DEFENCE, (EconomyBalance.MARCH_BREAKS if away else EconomyBalance.BATTLE_HOME_BREAKS) + EconomyBalance.MILITARY_STEADY * steady + EconomyBalance.HOUSE_STEADIES * HouseInfluence.get_front(city, keepers + militia) + TownAges.get_steadiness(city) + float(culture["steady"]), arrows)
	side["told"] = culture["told"]
	side["shown"] = FightingTradition.find(city, fighters)
	side["carried"] = get_gear(fighters)
	side["idle_bows"] = arrows <= 0 and ProductLines.is_on(city) and TownArms.get_kind("bow").any(func(bow: String) -> bool: return ProductLines.get_stock(city, bow) > 0)
	return side

# Who takes up what, of the best the town holds. Posts man the engines. Up to half shoot, two in three in a
# town known for its shooting, more where there are not hand weapons for the rest: the best shots. The others make the line and have first pick of arms and
# armour, and those of them who can ride take the horses. A keeper always has at least the post's own spear.
static func assign(city: City, keepers: Array[int], militia: Array[int]) -> Array[Dictionary]:
	var number: int = keepers.size() + militia.size()
	var hands: Dictionary = {}
	var carried: Dictionary = TownArms.get_carried(city, number, keepers.size()) if ProductLines.is_on(city) else {}
	for kind: String in TownArms.KIT + ([TownArms.ENGINE] as Array[String]):
		var items: Array[String] = []
		for good: String in TownArms.get_kind(kind):
			for _one in range(int(carried.get(good, 0))):
				items.append(good)
		hands[kind] = items
	if not ProductLines.is_on(city) or ProductLines.get_stock(city, TownArms.ARROWS) <= 0:
		(hands["bow"] as Array).clear()
	var crew: Array[Dictionary] = []
	var others: Array[Dictionary] = []
	for household_id: int in keepers + militia:
		var index: int = crew.size() + others.size()
		var person: Dictionary = {"id": household_id, "index": index, "keeper": index < keepers.size(), "household": city.get_household_by_id(household_id), "gear": [] as Array[String], "arm": "", "tool": ""}
		if index < (hands[TownArms.ENGINE] as Array).size():
			person["tool"] = hands[TownArms.ENGINE][index]
			crew.append(person)
		else:
			others.append(person)
	var shooters: Array[Dictionary] = pick_best(city, others, [MilitarySkill.ARCHERY, MilitarySkill.CROSSBOW], mini((hands["bow"] as Array).size(), maxi(number * 2 / 3 if ["bowmen", "crossbows"].has(FightingTradition.get_id(city)) else number / 2, number - (hands["weapon"] as Array).size())), false)
	for index in range(shooters.size()):
		shooters[index]["tool"] = hands["bow"][index]
	var line: Array[Dictionary] = others.filter(func(person: Dictionary) -> bool: return not shooters.has(person))
	line = pick_best(city, line, [MilitarySkill.BLADE, MilitarySkill.SPEAR], line.size(), true)
	for person: Dictionary in line + crew + shooters:
		person["arm"] = take(hands["weapon"], person["gear"])
		for kind: String in ["body", "helmet"] + ([] if shooters.has(person) else ["shield"]):
			take(hands[kind], person["gear"])
	var riders: Array[Dictionary] = line.filter(func(person: Dictionary) -> bool: return not bool(person["keeper"]) and person["arm"] != "" and MilitarySkill.get_level(city, person["household"], MilitarySkill.RIDING) >= EconomyBalance.HORSE_RIDE_FROM)
	riders = pick_best(city, riders, [MilitarySkill.RIDING], (hands[TownArms.MOUNT] as Array).size(), false)
	var harness: int = ProductLines.get_stock(city, TownArms.HARNESS) if not riders.is_empty() else 0
	var fighters: Array[Dictionary] = []
	for person: Dictionary in line + crew + shooters:
		var gear: Array[String] = person["gear"]
		var arm: String = person["arm"]
		var kit: Array[String] = gear.duplicate()
		var role: String = str(EconomyBalance.BATTLE_ARM_ROLES.get(arm, "spear_levy" if bool(person["keeper"]) else "hearth_levy"))
		var bareback: bool = false
		if person["tool"] != "":
			# Shooters and crews keep the hand weapon for when the band closes.
			role = str(EconomyBalance.BATTLE_ARM_ROLES[person["tool"]])
			gear.append(person["tool"])
		else:
			kit.erase(arm)
		if riders.has(person):
			gear.append(take(hands[TownArms.MOUNT], []))
			role = "heavy_horse" if gear.any(func(good: String) -> bool: return float((EconomyBalance.BATTLE_KIT.get(good, {}) as Dictionary).get("armour", 0.0)) >= EconomyBalance.BATTLE_KIT_BANDS[1]) else "light_horse"
			bareback = harness <= 0
			if not bareback:
				harness -= 1
				gear.append(TownArms.HARNESS)
				kit.append(TownArms.HARNESS)
		var skill: float = MilitarySkill.get_factor(city, person["household"], role)
		var band: String = MilitarySkill.get_band(MilitarySkill.get_level(city, person["household"], str(MilitarySkill.ROLE_SKILLS.get(role, MilitarySkill.FORMATION))))
		if bool(person["keeper"]):
			# The watch's own practice, until the family's is better.
			skill = maxf(skill, EconomyBalance.BATTLE_KEEPER_SKILL)
			band = MilitarySkill.BANDS[maxi(1, MilitarySkill.BANDS.find(band))]
		var fighter: Dictionary = make_fighter(role, kit, person["id"], skill * (EconomyBalance.HORSE_BAREBACK if bareback else 1.0), band)
		fighter["gear"] = gear
		fighter["bareback"] = bareback
		fighters.append(fighter)
	return fighters

# Takes the best of a kind that is left into someone's gear; "" when there is none.
static func take(items: Array, gear: Array) -> String:
	if items.is_empty():
		return ""
	gear.append(items[0])
	return items.pop_front()

# The `number` best at any of these skills, best first. Keepers come first, or last, before skill; those equal
# in all keep a fixed order, the militia's last called shooting first.
static func pick_best(city: City, people: Array[Dictionary], skills: Array[String], number: int, keepers_first: bool) -> Array[Dictionary]:
	var ranks: Dictionary = {}
	for person: Dictionary in people:
		var best: float = 0.0
		for skill: String in skills:
			best = maxf(best, MilitarySkill.get_level(city, person["household"], skill))
		ranks[person["index"]] = [0 if bool(person["keeper"]) == keepers_first else 1, -best, int(person["index"]) * (1 if keepers_first else -1)]
	var sorted: Array[Dictionary] = people.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return ranks[a["index"]] < ranks[b["index"]])
	return sorted.slice(0, number)

# All that these fighters carry, {good: number}. A horse ridden without harness counts for more, as it is
# likelier lost.
static func get_gear(fighters: Array[Dictionary]) -> Dictionary:
	var gear: Dictionary = {}
	for fighter: Dictionary in fighters:
		for good: String in fighter["gear"]:
			gear[good] = float(gear.get(good, 0.0)) + (EconomyBalance.HORSE_BAREBACK_LOST if bool(fighter["bareback"]) and TownArms.get_kind(TownArms.MOUNT).has(good) else 1.0)
	return gear

static func count(side: Dictionary) -> int:
	return (side["cohorts"] as Array).reduce(func(total: int, cohort: Dictionary) -> int: return total + int(cohort["count"]), 0)

static func get_standing(side: Dictionary) -> float:
	return (side["cohorts"] as Array).reduce(func(total: float, cohort: Dictionary) -> float: return total + float(cohort["standing"]), 0.0)

static func get_lost_share(side: Dictionary) -> float:
	return 1.0 - get_standing(side) / maxf(1.0, float(count(side)))

# --- The fight ---------------------------------------------------------------------------------------------

# Resolves a fight between two sides (make_side), changing their cohorts' "standing". `posts` are the
# defenders' watch posts, `ground` a key of BATTLE_GROUND. Returns {"won": the defenders held, "why": what
# turned it, "cover_held"}. Pure: it reads and changes nothing but the two sides and the generator.
static func fight(attackers: Dictionary, defenders: Dictionary, posts: int, ground: String, rng: RandomNumberGenerator) -> Dictionary:
	var why: Array[String] = []
	var cover: float = EconomyBalance.BATTLE_POST_COVER * mini(posts, EconomyBalance.BATTLE_POSTS_COUNTED)
	var ground_defence: float = float(EconomyBalance.BATTLE_GROUND[ground]["defence"])
	var home: float = float(defenders["defence"]) * ground_defence
	var had_cover: bool = cover > 0.0
	# Each side has its day, good or bad: blow by blow, luck would even out and the odds decide every fight.
	for side: Dictionary in [attackers, defenders]:
		side["fortune"] = 1.0 + rng.randf_range(-EconomyBalance.BATTLE_FORTUNE, EconomyBalance.BATTLE_FORTUNE) * get_temper(side, "luck")

	# 1. The volley.
	defenders["defence"] = home * (1.0 + cover)
	var on_band: Array[float] = strike(defenders, attackers, "volley", "volley", "def_ranged", EconomyBalance.BATTLE_VOLLEY_PACE * loose(defenders), ground, rng)
	var on_town: Array[float] = strike(attackers, defenders, "volley", "volley", "def_ranged", EconomyBalance.BATTLE_VOLLEY_PACE * loose(attackers), ground, rng)
	fall(attackers, on_band)
	fall(defenders, on_town)
	if get_lost_share(attackers) >= 0.1:
		why.append("The defenders' volley thinned the band before it closed.")
	if get_lost_share(defenders) >= 0.1:
		why.append("The band's arrows hurt the defenders first.")
	if bool(defenders.get("idle_bows", false)):
		why.append("The town's bows were silent for want of arrows.")

	# 2. The post stormed: engines and rams wear its cover away. Nothing to do without a post.
	if had_cover:
		var siege: float = 0.0
		for cohort: Dictionary in attackers["cohorts"]:
			siege += float(cohort["standing"]) * float(cohort["siege"])
		cover = maxf(0.0, cover - siege * EconomyBalance.BATTLE_POST_COVER)
		defenders["defence"] = home * (1.0 + cover)
		why.append("The watch post gave the defenders cover." if cover > 0.0 else "The watch post was broken open.")

	# 3. The charge: the attackers' rush, and the answer to it.
	on_town = strike(attackers, defenders, "charge", "attack", "def_charge", EconomyBalance.BATTLE_CHARGE_PACE, ground, rng)
	on_band = strike(defenders, attackers, "charge", "attack", "def_melee", EconomyBalance.BATTLE_CHARGE_PACE, ground, rng)
	fall(attackers, on_band)
	fall(defenders, on_town)
	if (defenders["cohorts"] as Array).any(func(cohort: Dictionary) -> bool: return (cohort["tags"] as Array).has("reach") and float(cohort["count"]) * 2.0 >= float(count(defenders))):
		why.append("Spears blunted the band's rush.")

	# 4. Melee, round by round, until a side breaks. A band that has not broken the town by the last round
	# gives up if it has lost the larger share.
	var rounds: int = 0
	while rounds < EconomyBalance.BATTLE_ROUNDS and not check_break(attackers) and not check_break(defenders):
		var blow: String = "clash" if rounds == 0 else "grind"
		on_town = strike(attackers, defenders, "melee", "attack", "def_melee", EconomyBalance.BATTLE_MELEE_PACE, ground, rng, blow)
		on_band = strike(defenders, attackers, "melee", "attack", "def_melee", EconomyBalance.BATTLE_MELEE_PACE, ground, rng, blow)
		fall(attackers, on_band)
		fall(defenders, on_town)
		rounds += 1
	var won: bool = bool(attackers["broke"]) or (not bool(defenders["broke"]) and get_lost_share(attackers) >= get_lost_share(defenders))
	(defenders if not won else attackers)["broke"] = true
	if (defenders["cohorts"] as Array).any(func(cohort: Dictionary) -> bool: return (cohort["tags"] as Array).has("mounted")) and won:
		why.append("The town's riders broke into the band.")
	if count(attackers) >= count(defenders) * 2 and not won:
		why.append("The defenders were badly outnumbered.")
	elif count(defenders) > count(attackers) and won:
		why.append("The defenders had the numbers.")
	var lost: int = roundi(get_lost_share(defenders if not won else attackers) * 100.0)
	why.append(("The band broke after losing about %d%% of its number." if won else "The defenders broke after losing about %d%% of their number.") % lost)

	# 5. The pursuit: the broken side loses a few more to whoever is faster.
	var broken: Dictionary = attackers if won else defenders
	var speed: float = get_mean(defenders if won else attackers, "speed") / maxf(0.1, get_mean(broken, "speed"))
	speed *= get_temper(defenders if won else attackers, "pursuit") / get_temper(broken, "escape")
	for cohort: Dictionary in broken["cohorts"]:
		cohort["standing"] = float(cohort["standing"]) * (1.0 - EconomyBalance.BATTLE_PURSUIT * clampf(speed, 0.0, 2.0))
	defenders["defence"] = home
	return {"won": won, "why": why, "cover_held": had_cover and cover > 0.0}

static func get_mean(side: Dictionary, stat: String) -> float:
	var total: float = 0.0
	for cohort: Dictionary in side["cohorts"]:
		total += float(cohort["standing"]) * float(cohort[stat])
	return total / maxf(0.001, get_standing(side))

# The mean over those standing of one part of their temper.
static func get_temper(side: Dictionary, part: String) -> float:
	var shift: float = 0.0
	for cohort: Dictionary in side["cohorts"]:
		shift += float(cohort["standing"]) * (float(cohort["temper"][part]) - 1.0)
	return 1.0 + shift / maxf(0.001, get_standing(side))

static func check_break(side: Dictionary) -> bool:
	if get_lost_share(side) >= float(side["breaks_at"]):
		side["broke"] = true
	return bool(side["broke"])

# Shoots the side's arrows for one volley: how much of a full one it had.
static func loose(side: Dictionary) -> float:
	var wanted: int = 0
	for cohort: Dictionary in side["cohorts"]:
		wanted += int(cohort["count"]) * roundi(float(cohort["ammo_use"]))
	if wanted <= 0:
		return 1.0
	var spent: int = mini(wanted, int(side["arrows"]))
	side["arrows_spent"] = spent
	return float(spent) / float(wanted)

# What each of the other side's cohorts loses to this one's blows, spread over them by how many stand. `blow` is
# the part of the strikers' temper it calls on, the phase itself when "".
static func strike(by: Dictionary, on: Dictionary, phase: String, attack: String, defence: String, pace: float, ground: String, rng: RandomNumberGenerator, blow: String = "") -> Array[float]:
	var luck: float = float(by["fortune"]) * (1.0 + rng.randf_range(-EconomyBalance.BATTLE_LUCK, EconomyBalance.BATTLE_LUCK))
	var losses: Array[float] = []
	var standing: float = maxf(0.001, get_standing(on))
	for target: Dictionary in on["cohorts"]:
		var loss: float = 0.0
		for cohort: Dictionary in by["cohorts"]:
			var power: float = float(cohort["standing"]) * float(cohort[attack]) * (float(cohort["charge"]) if phase == "charge" and attack == "attack" else 1.0)
			var turned: float = float(target["armour"]) * (1.0 - float(cohort["armour_pierce"]))
			loss += power * get_factor(phase, cohort, target, ground) * float(cohort["temper"][blow if blow != "" else phase]) * (1.0 - turned)
		losses.append(loss * float(target["standing"]) / standing / (float(target[defence]) * float(on["defence"]) * float(target["temper"]["guard"])) * pace * luck)
	return losses

static func get_factor(phase: String, by: Dictionary, on: Dictionary, ground: String) -> float:
	var factor: float = 1.0
	for counter: Dictionary in EconomyBalance.BATTLE_COUNTERS:
		if counter["phase"] == phase and (counter["by"] == "" or (by["tags"] as Array).has(counter["by"])) and (counter["on"] == "" or (on["tags"] as Array).has(counter["on"])):
			factor *= float(counter["factor"])
	var suits: Dictionary = EconomyBalance.BATTLE_GROUND[ground]["by"]
	for tag: String in suits:
		if (by["tags"] as Array).has(tag):
			factor *= float(suits[tag])
	return clampf(factor, EconomyBalance.BATTLE_COUNTER_CAP[0], EconomyBalance.BATTLE_COUNTER_CAP[1])

static func fall(side: Dictionary, losses: Array[float]) -> void:
	for index in range(losses.size()):
		var cohort: Dictionary = side["cohorts"][index]
		cohort["standing"] = maxf(0.0, float(cohort["standing"]) - losses[index])

# Whole fighters out of what a cohort lost: the odd part falls or stands by the seed.
static func count_fallen(cohort: Dictionary, rng: RandomNumberGenerator) -> int:
	var lost: float = float(cohort["count"]) - float(cohort["standing"])
	var whole: int = int(floor(lost))
	return mini(int(cohort["count"]), whole + (1 if rng.randf() < lost - float(whole) else 0))

# --- A raid on the town ------------------------------------------------------------------------------------

static func get_ground(city: City) -> String:
	if city.site_profile == null:
		return "open"
	if city.site_profile.roughness >= EconomyBalance.BATTLE_HILLS_FROM:
		return "hills"
	return "woods" if city.site_profile.forest_density >= EconomyBalance.BATTLE_WOODS_FROM else "open"

static func make_rng(city: City) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), city.construction.day, city.defense.raids, "battle"])
	return rng

# The band against whoever stands guard. Spends the town's arms, wounds and kills its fighters, takes the loot
# if the town is beaten, and returns the report, which is plain data and is saved (TownDefense.battle_reports).
static func resolve_raid(city: City, strength: int, kind: String = "outlaws") -> Dictionary:
	var rng: RandomNumberGenerator = make_rng(city)
	var ground: String = get_ground(city)
	var posts: int = city.defense.get_keepers().size()
	var paid: bool = WarCulture.pay(city, FightingTradition.get_fighting_ids(city) if not city.defense.called_household_ids.is_empty() else city.defense.get_keepers(), EconomyBalance.WAR_PAY_FIGHT)
	var town: Dictionary = make_defenders(city, paid)
	var band: Dictionary = make_band(strength, kind)
	var report: Dictionary = {"day": city.construction.day, "strength": strength, "sent": count(town), "ground": ground, "posts": posts, "cover_held": false, "won": false, "why": [], "town": [], "band": [], "arrows": 0, "broken": {}, "loot": {}, "hurt": [], "kind": kind, "paid": paid, "culture": town["told"] if count(town) > 0 else [], "from": TownFront.get_siege(city).get("name", "")}
	var why: Array[String] = ["No one stood guard."]
	if count(town) > 0:
		var outcome: Dictionary = fight(band, town, posts, ground, rng)
		report["won"] = outcome["won"]
		report["cover_held"] = outcome["cover_held"]
		why = outcome["why"]
	report["why"] = why.slice(maxi(0, why.size() - 4))
	var raiders: int = 0
	for cohort: Dictionary in band["cohorts"]:
		var fallen: int = count_fallen(cohort, rng)
		raiders += int(cohort["count"]) - fallen
		(report["band"] as Array).append({"name": name_cohort(cohort), "sent": int(cohort["count"]), "fallen": fallen})
	if count(town) > 0:
		report["arrows"] = int(town["arrows_spent"])
		report["broken"] = TownArms.lose_in_fight(city, town["carried"], int(town["arrows_spent"]), EconomyBalance.ARMS_LOST_A_FIGHT * get_temper(town, "gear"))
		FightingTradition.review(city, town["shown"], false)
		HouseInfluence.after_fight(city, city.defense.get_keepers() + city.defense.called_household_ids, bool(report["won"]))
	if not bool(report["won"]):
		# No more than the raiders still on their feet can bear, or want for their number.
		report["loot"] = city.defense.take_loot((TownFront.get_plunder(city) if kind == TownFront.ARMY else EconomyBalance.RAID_TAKE_SHARE) * float(raiders) / float(maxi(1, strength)), int(float(raiders) * get_mean(band, "carry")))
	WarWounds.bring_home(city, town["cohorts"], report, bool(town["broke"]), rng)
	return report

static func name_cohort(cohort: Dictionary) -> String:
	var kit: String = "" if cohort["kit"] == KIT_NAMES[0] else " in %s armour" % cohort["kit"]
	var role: Dictionary = EconomyBalance.BATTLE_ROLES[cohort["role"]]
	return "%s%s%s" % ["" if cohort["skill"] == MilitarySkill.BANDS[0] else str(cohort["skill"]) + " ", role.get("one", role["name"]) if int(cohort["count"]) == 1 else role["name"], kit]

# --- The forecast -------------------------------------------------------------------------------------------

# How often the town would hold against the band on the road, 0-1, with this militia: the same fight, fought many
# times over from seeds of its own, so that it tells nothing of the luck to come. Kept until something changes,
# as the pages ask again and again.
const FORECAST: String = "battle_forecast"

static func get_forecast(city: City, called: Array[int]) -> float:
	var paid: bool = city.defense.pays and NationCoin.is_on(city)
	var key: Array = [city.get_instance_id(), city.construction.day, city.defense.raid_strength, city.defense.get_kind(), called.duplicate(), city.defense.get_keepers(), RealmGuard.get_guests(city).size(), paid, TownArms.get_held(city) if ProductLines.is_on(city) else {}]
	var known: Dictionary = city._notes.get(FORECAST, {})
	if known.get("key", []) == key:
		return float(known["odds"])
	known = {"key": key, "odds": count_wins(city, make_guard(city, called, paid), city.defense.raid_strength, city.defense.get_kind())}
	city._notes[FORECAST] = known
	return float(known["odds"])

# The part of so many fights in the head that this guard wins against such a band.
static func count_wins(city: City, guard: Dictionary, strength: int, kind: String) -> float:
	var held: int = 0
	if count(guard) > 0:
		for index in range(EconomyBalance.BATTLE_FORECAST):
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = hash([index, "forecast"])
			held += 1 if bool(fight(make_band(strength, kind), guard.duplicate(true), city.defense.get_keepers().size(), get_ground(city), rng)["won"]) else 0
	return float(held) / float(EconomyBalance.BATTLE_FORECAST)

static func describe_forecast(odds: float) -> String:
	if odds >= 0.9:
		return "would almost surely hold"
	if odds >= 0.65:
		return "would likely hold"
	if odds >= 0.35:
		return "might hold or be beaten"
	return "would likely be beaten" if odds >= 0.1 else "would almost surely be beaten"

# --- For the player ----------------------------------------------------------------------------------------

static func get_headline(report: Dictionary) -> String:
	if bool(report.get("march", false)):
		return "The company burned the raiders' camp on day %d" % report["day"] if bool(report["won"]) else "The company was beaten back from the raiders' camp on day %d" % report["day"]
	if bool(report["won"]):
		return "%s driven off on day %d (band %d, %d on guard)" % [name_band(report), report["day"], report["strength"], report["sent"]]
	return "%s raided on day %d: took %s" % [name_band(report), report["day"], TownDefense.list_loot(report["loot"])]

# A card's title for it.
static func get_title(report: Dictionary) -> String:
	if bool(report.get("march", false)):
		return "The raiders' camp is burned" if bool(report["won"]) else "The company was beaten back"
	return name_band(report) + (" driven off" if bool(report["won"]) else (" took the town" if report.get("kind", "") == TownFront.ARMY else " raided the town"))

# "Bandits", or whoever they were.
static func name_band(report: Dictionary) -> String:
	var kind: String = str(report.get("kind", "outlaws"))
	if kind == TownFront.ARMY:
		return "The army of %s" % report["from"]
	var words: String = str(EconomyBalance.BATTLE_BANDS[kind]["name"])
	return "Bandits" if kind == "outlaws" else words.left(1).to_upper() + words.substr(1)

# The report in a few plain lines: who fought, why it turned, what it cost, and whom.
static func get_lines(report: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var ground: String = str(EconomyBalance.BATTLE_GROUND[report["ground"]]["name"])
	var band: Array = (report["band"] as Array).map(func(row: Dictionary) -> String: return "%d %s" % [row["sent"], row["name"]])
	var fallen: int = (report["band"] as Array).reduce(func(total: int, row: Dictionary) -> int: return total + int(row["fallen"]), 0)
	lines.append("On %s the band had %s%s." % [ground, ", ".join(band), "" if fallen == 0 else "; %d of them fell" % fallen])
	for row: Dictionary in report["town"]:
		var fates: Array[String] = []
		for fate: String in ["killed", "wounded", "battered", "routed"]:
			if int(row[fate]) > 0:
				fates.append("%d %s" % [int(row[fate]), fate])
		lines.append("The town sent %d %s: %s." % [row["sent"], row["name"], ", ".join(fates) if not fates.is_empty() else "all unhurt"])
	for reason: String in report["why"]:
		lines.append(reason)
	lines.append_array(report.get("culture", []))
	if bool(report.get("paid", false)):
		lines.append("Those who fought were paid from the community's chest.")
	var spent: Array[String] = []
	if int(report["arrows"]) > 0:
		spent.append("%d arrows shot" % int(report["arrows"]))
	if not (report["broken"] as Dictionary).is_empty():
		spent.append("%s broken or lost" % TownArms.list(report["broken"]))
	if not spent.is_empty():
		lines.append("%s." % "; ".join(spent))
	if bool(report.get("march", false)):
		if bool(report["won"]):
			lines.append("Brought home for the community: %s." % TownDefense.list_loot(report["loot"]))
	elif not bool(report["won"]):
		lines.append("The band took %s." % TownDefense.list_loot(report["loot"]))
	for line: String in report["hurt"]:
		lines.append(line)
	return lines
