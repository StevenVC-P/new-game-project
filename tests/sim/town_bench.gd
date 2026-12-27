extends SceneTree

# What a grown town costs a day (docs/REALM.md, Faster towns), and whether a change to make it faster changed how it
# plays: the same town, restored from a file, lives the same days, and its whole state is hashed at the end.
# A file comes from divergence_check with --meta=keep_town (user://bench/<policy>_<environment>_<start>_y<year>.town).
#   .\scripts\dev\godot_run.ps1 tests/sim/town_bench.gd -ScriptArgs "--town=<file name> --days=120" -Filter BENCH
# --parts times each part of the day (City.get_day_steps).
# With the copy's functions timed (scripts/domain/prof.gd, from an instrumented working copy), it prints those too.

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var file: String = ""
	var days: int = 120
	var by_part: bool = false
	var parts: Dictionary = {}
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--town="):
			file = argument.trim_prefix("--town=")
		elif argument.begins_with("--days="):
			days = int(argument.trim_prefix("--days="))
		elif argument == "--parts":
			by_part = true
		elif argument == "--check":
			FamilyInitiative.check_memo = true
	var state: Variant = FileAccess.open("user://bench/" + file, FileAccess.READ).get_var()
	var city: City = GameState.restore_city(state)
	for meta: String in state.get("bench_metas", []):
		city.set_meta(meta, true)
	var day_ms: Array[float] = []
	var month_ms: Array[float] = []
	for day: int in range(1, days + 1):
		var from: int = Time.get_ticks_usec()
		if by_part:
			time_parts(city.get_day_parts() + city.get_last_parts(), "day", parts)
		else:
			city.tick()
		day_ms.append(float(Time.get_ticks_usec() - from) / 1000.0)
		if day % Calendar.DAYS_PER_MONTH == 0:
			from = Time.get_ticks_usec()
			if by_part:
				time_parts(city.get_month_parts(), "month", parts)
			else:
				city.advance_household_lifecycle_month()
			month_ms.append(float(Time.get_ticks_usec() - from) / 1000.0)
	print("[BENCH] %s: %d families, %d people; a day %.2f ms (worst %.1f), a month's turn %.1f ms; in all %.2f ms a day, %.3f a family; state %d" % [
		file, city.households.size(), city.get_total_population(), average(day_ms), day_ms.max(), average(month_ms),
		average(day_ms) + average(month_ms) / Calendar.DAYS_PER_MONTH, (average(day_ms) + average(month_ms) / Calendar.DAYS_PER_MONTH) / maxf(1.0, city.households.size()), var_to_str(GameState.capture_city(city)).hash()])
	for part: String in parts:
		print("[BENCH] %-34s %.2f ms a day, worst %.1f" % [part, parts[part][0] / days, parts[part][1]])
	if FamilyInitiative.check_memo:
		print("[BENCH] answers kept that had changed: %s" % FamilyInitiative.memo_misses)
	if ResourceLoader.exists("res://scripts/domain/prof.gd"):
		var prof: GDScript = load("res://scripts/domain/prof.gd")
		var ms: Dictionary = prof.get("ms")
		var keys: Array = ms.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return ms[a] > ms[b])
		for key: String in keys.slice(0, 60):
			print("[BENCH] %8.2f ms a day, %7.1f calls  %s" % [float(ms[key]) / days, float(prof.get("calls")[key]) / days, key])
	quit()

func time_parts(list: Array, of: String, parts: Dictionary, within: String = "") -> void:
	for step: Callable in list:
		var started: int = Time.get_ticks_usec()
		var more: Variant = step.call()
		var spent: float = float(Time.get_ticks_usec() - started) / 1000.0
		# A part made on the spot has no name of its own, so it goes by the part that made it.
		var named: String = str(step.get_method())
		if named.begins_with("<"):
			named = "%s, one" % within
		else:
			named = DayRunner.get_part_name(step)
		var part: Array = parts.get_or_add("%s %s" % [of, named], [0.0, 0.0])
		part[0] += spent
		part[1] = maxf(part[1], spent)
		if more is Array:
			time_parts(more, of, parts, named)

func average(values: Array[float]) -> float:
	return 0.0 if values.is_empty() else values.reduce(func(sum: float, v: float) -> float: return sum + v, 0.0) / float(values.size())
