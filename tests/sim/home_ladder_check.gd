extends SceneTree

# Home ladder check (docs/archive/BUILDER_DIRECTION.md, milestone B1): does a builder who answers what the
# town's homes lack do clearly better than one who builds only homes, food, wood and tools? Founds
# towns at valid sites across the frontier (town_building_check's sites) and plays them under the
# builder's rules with the stand-in player:
#
# - basic: homes, food, wood and tools, never a herder's fold or a carver;
# - answers needs: the same, and it builds what the homes lack (HomeLadder.get_needs);
# - no ladder: answers needs with the ladder switched off, to see what the ladder itself adds.
#
# Reports towns off the ground, people, families, and homes on each rung.
# Run: <godot> --headless --path . --script res://tests/sim/home_ladder_check.gd -- [--days=1080] [--regions=10] [--only=basic,answers needs] > log;
# then filter for [LADDER] (write it to a file: piping stalls Godot on Windows).

const TownBuildingCheck = preload("res://tests/sim/town_building_check.gd")
const StandInPlayerScript = preload("res://tests/sim/stand_in_player.gd")

const POLICIES: Array = [
	{"name": "basic", "never": ["herder", "carver"]},
	{"name": "answers needs", "answer_needs": true},
	{"name": "no ladder", "answer_needs": true, "no_ladder": true},
]

var days: int = 1080
var regions: int = 10
# "--only=answers needs,basic": run only the named policies.
var only: Array = []

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--days="):
			days = int(argument.trim_prefix("--days="))
		elif argument.begins_with("--regions="):
			regions = int(argument.trim_prefix("--regions="))
		elif argument.begins_with("--only="):
			only = Array(argument.trim_prefix("--only=").split(","))
	var sites: Array = TownBuildingCheck.collect_sites(regions, 2)
	_report("%d towns, %d days, the builder's rules" % [sites.size(), days])
	for policy: Dictionary in POLICIES:
		if not only.is_empty() and not only.has(policy["name"]):
			continue
		var results: Array[Dictionary] = []
		for site: Dictionary in sites:
			var result: Dictionary = play(site, policy)
			results.append(result)
			_report("  %-14s %-24s %s people %2d families %2d  rungs %s" % [policy["name"], str(site["label"]).left(24), "ok " if result["off_the_ground"] else "-- ", int(result["population"]), int(result["households"]), str(result["rungs"])])
		summarize(policy["name"], results)
	quit()

func play(site: Dictionary, policy: Dictionary) -> Dictionary:
	var city: City = City.new("Player Town", Vector2(site["site"]), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, int(site["seed"]))
	city.site_profile = site["profile"]
	city.local_map = (site["map"] as Array).duplicate(true)
	if policy.get("no_ladder", false):
		city.set_meta("no_home_ladder", true)
	var result: Dictionary = StandInPlayerScript.new().play(city, policy, days)
	# All settlers where the ladder is off.
	result["rungs"] = HomeLadder.count_rungs(city)
	return result

func summarize(policy_name: String, results: Array[Dictionary]) -> void:
	var ok: int = 0
	var people: Array[int] = []
	var families: int = 0
	var rungs: Array[int] = [0, 0, 0]
	for result: Dictionary in results:
		ok += 1 if result["off_the_ground"] else 0
		people.append(int(result["population"]))
		families += int(result["households"])
		for rung in range(3):
			rungs[rung] += int((result["rungs"] as Array)[rung])
	people.sort()
	var total: int = 0
	for count: int in people:
		total += count
	var n: float = maxf(1.0, results.size())
	_report("%-14s %2d/%d ok | people avg %.0f median %d | families avg %.1f | homes settlers %d, established %d, prosperous %d" % [policy_name, ok, results.size(), total / n, people[people.size() / 2] if not people.is_empty() else 0, families / n, rungs[0], rungs[1], rungs[2]])

func _report(line: String) -> void:
	print("[LADDER] " + line)
