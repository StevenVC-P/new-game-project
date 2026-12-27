extends "res://tests/sim/growth_pressure_check.gd"

# Why families do or don't take up a trade. Plays the growth pressure check unchanged (same options) and
# prints, every `--every=N` days from `--since=D`, one "[WORK] D" line for the trade `--work=<occupation>`
# (a proper workplace type: collier, woodcutter): how many families work it, could take it up and have
# land for it; and for the `--top=K` families nearest to choosing it, the gap to what they would do
# instead (their best other trade, or staying at the work they have), with both sides' terms. A gap above
# 0 (CHANGE_MARGIN for a family with work) means it would choose the trade, its noise aside. Only reads
# the town, and gives back any cache a reading fills.
#
#   godot_run.ps1 tests/sim/work_choice_trace.gd -ScriptArgs "--environments=iron --starts=1 --years=8 --meta=c3_iron,c3_iron_line --work=collier --since=1440 --every=180" -Filter '^\[WORK\]'

var work: String = "collier"
var every: int = 180
var since: int = 0
var top: int = 3

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--work="):
			work = argument.trim_prefix("--work=")
		elif argument.begins_with("--every="):
			every = int(argument.trim_prefix("--every="))
		elif argument.begins_with("--since="):
			since = int(argument.trim_prefix("--since="))
		elif argument.begins_with("--top="):
			top = int(argument.trim_prefix("--top="))
	super.run()

func on_day(town: City, day: int, state: Dictionary) -> void:
	super.on_day(town, day, state)
	if bool(state["ended"]) or town.households.is_empty() or day < since or day % every != 0:
		return
	var saved: Dictionary = take_caches(town)
	print("[WORK] D " + JSON.stringify(read_work(town, day)))
	give_back_caches(town, saved)

func read_work(town: City, day: int) -> Dictionary:
	var good: String = FamilyInitiative.get_activity(work)
	var workers: int = 0
	var no_land: int = 0
	var rows: Array = []
	for household: Household in town.households:
		if household.labor_capacity <= 0:
			continue
		var holding: Building = FamilyInitiative.get_holding(town, household)
		var own: String = BuildingTiers.get_base_type(holding.type) if holding != null else ""
		if own == work:
			workers += 1
			continue
		var desire: Dictionary = FamilyInitiative.get_work_desire(town, household, work)
		if not bool(desire["available"]):
			no_land += 1
			continue
		var other: String = "stay: " + own
		var other_desire: Dictionary = {}
		if holding != null and FamilyInitiative.get_activity(holding.type) != "":
			other_desire = OccupationReview.get_stay_desire(town, household, holding)
		else:
			for occupation: String in FamilyInitiative.get_occupations(town):
				if occupation == work or FamilyInitiative.is_vetoed(town, household, occupation):
					continue
				var candidate: Dictionary = FamilyInitiative.get_work_desire(town, household, occupation)
				if bool(candidate["available"]) and (other_desire.is_empty() or float(candidate["score"]) > float(other_desire["score"])):
					other = occupation
					other_desire = candidate
		if other_desire.is_empty():
			continue
		rows.append({"family": household.id, "reviewed": household.work_review_day, "since": household.work_since, "building": FamilyInitiative.has_own_project(town, household), "gap": snappedf(float(desire["score"]) - float(other_desire["score"]), 0.01), "for": tell(desire["terms"]), "instead": other, "instead_for": tell(other_desire["terms"])})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["gap"]) > float(b["gap"]))
	return {"town": town.name, "day": day, "work": work, "families": town.households.size(), "working": workers, "no_land": no_land,
		"price": snappedf(TownMarket.get_price(town, good), 0.01), "held": int(town.resources.get(good, 0)), "reviews": town.influence._work_review_log.filter(func(r: Dictionary) -> bool: return int(r["day"]) > day - every).map(func(r: Dictionary) -> Array: return [r["day"], r["household"], r.get("to", ""), r.get("changed", false), snappedf(float(r.get("margin", 0.0)), 0.1), r.get("triggers", [])]), "nearest": rows.slice(0, top)}

static func tell(terms: Array) -> Array:
	return terms.map(func(term: Dictionary) -> String: return "%+.2f %s" % [float(term["weight"]), str(term["reason"])])
