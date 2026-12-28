extends SceneTree

# How a saved realm's families stand with each other: every tie, the bad ones by what made them, and each pair of great
# families (GreatFamilies) with how many homes know each other and how they feel. Changes nothing.
#   --from=<file or .save>   --years=N   goes on that long first, one line a year

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var path: String = ""
	var years: int = 0
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--from="):
			path = argument.get_slice("=", 1)
		elif argument.begins_with("--years="):
			years = int(argument.get_slice("=", 1))
	var state: Dictionary = SaveStore.new().read_state(path) if path.ends_with(".save") else bytes_to_var(FileAccess.get_file_as_bytes(path))
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.world_seed = int(state["world_seed"])
	main.pending_save_state = state
	root.add_child(main)
	for _frame in range(5):
		await process_frame
	report_all(main)
	for _year in range(years):
		for _day in range(360):
			main.run_simulation_day()
		report_all(main)
	quit(0)

func report(city: City) -> void:
	var by_feeling: Dictionary = {}
	var why: Dictionary = {}
	for household: Household in city.households:
		for tie: Dictionary in household.ties:
			var feeling: int = int(tie["disposition"])
			by_feeling[feeling] = int(by_feeling.get(feeling, 0)) + 1
			if feeling < 0:
				for reason: String in tie["reasons"]:
					why[reason] = int(why.get(reason, 0)) + 1
	print("[Q] %s day %d, %d homes, ties by feeling %s" % [city.name, city.construction.day, city.households.size(), JSON.stringify(by_feeling, "", true)])
	if not why.is_empty():
		print("[Q]   bad for %s" % JSON.stringify(why))
	var known: Array = GreatFamilies.get_known(city)
	known.sort()
	for i in range(known.size()):
		for j in range(i + 1, known.size()):
			var between: Dictionary = GreatFamilies.get_between(city, known[i], known[j])
			var weighed: Dictionary = GreatQuarrels.weigh(city, known[i], known[j])
			print("[Q]   %s (%d) and %s (%d): feeling %.2f, sore %d, strain %.1f, over %s%s" % [GreatFamilies.name_line(city, known[i]), GreatFamilies.get_homes(city, known[i]).size(), GreatFamilies.name_line(city, known[j]), GreatFamilies.get_homes(city, known[j]).size(), between["feeling"], between["sore"], weighed["strain"], weighed["causes"].map(func(cause: Dictionary) -> String: return cause["over"]), ", AT FEUD" if GreatFamilies.get_table(city, "feuds").has("%d,%d" % [known[i], known[j]]) else ""])

func report_all(main: Node) -> void:
	for city: City in main.cities:
		report(city)
