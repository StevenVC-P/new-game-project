extends SceneTree

# PERF1: what one print() costs when Godot's output goes to a file (as every sim run's does), set
# against building the same line without printing it. City.log_household_lifecycle_event prints
# a line per family for every monthly and seasonal event.
#   <godot> --headless --path . --script res://tests/sim/perf1_print_cost.gd > print.log

const LINES_DEFAULT: int = 200

func _init() -> void:
	var lines: int = LINES_DEFAULT
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--lines="):
			lines = int(argument.trim_prefix("--lines="))
	var line: String = "[HouseholdLifecycle] City=0 Household=12 Event=MonthAged age_in_stage=3 child_age_months=1"
	var started: int = Time.get_ticks_usec()
	var built: int = 0
	for i in range(lines):
		built += (line + str(i)).length()
	var build_usec: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	for i in range(lines):
		print(line + str(i))
	var print_usec: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	for i in range(lines):
		print_verbose(line + str(i))
	var verbose_usec: int = Time.get_ticks_usec() - started
	printerr("[PERF] PRINT " + JSON.stringify({"lines": lines, "build_ms": build_usec / 1000.0, "print_ms": print_usec / 1000.0,
		"per_print_ms": print_usec / 1000.0 / lines, "print_verbose_off_ms": verbose_usec / 1000.0, "chars": built}))
	quit(0)
