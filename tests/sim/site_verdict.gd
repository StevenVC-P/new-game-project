extends SceneTree

# What the founding window's figures say of the harness's sites (SiteSurvey.get_assessment), to set beside which towns
# lived there (divergence_check): [SITE] environment | start | seed | {json}. --environments=a,b --starts=n.

const Check = preload("res://tests/sim/divergence_check.gd")

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var environments: PackedStringArray = ["forested", "balanced", "marginal"]
	var starts: int = 6
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--environments="):
			environments = argument.trim_prefix("--environments=").split(",")
		elif argument.begins_with("--starts="):
			starts = int(argument.trim_prefix("--starts="))
	var groups: Dictionary = Check.classify(Check.collect_pool())
	for environment: String in environments:
		for index: int in range(mini(starts, (groups[environment] as Array).size())):
			var site: Dictionary = groups[environment][index]
			var found: Dictionary = SiteSurvey.get_assessment(site["map"], site["profile"])
			found["hardship"] = SiteSurvey.get_hardship(found)
			found["ground"] = (site["map"] as Array).reduce(func(sum: int, row: Array) -> int: return sum + row.filter(func(tile: Dictionary) -> bool: return tile["type"] != "water").size(), 0)
			print("[SITE] %s | start %d | seed %d | %s" % [environment, index + 1, int(site["seed"]), JSON.stringify(found)])
	quit()
