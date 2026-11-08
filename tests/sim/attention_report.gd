extends SceneTree

# Player activity report (Player Agency A): reads attention_observer.gd's monthly lines and reports,
# at the owner's pace of one game month per real minute, how much the player is offered and does in
# the first 30, 60 and 120 minutes, by land, by policy and by settlement stage. Lines start "[ATT]".
#   <godot> --headless --path . --script res://tests/sim/attention_report.gd -- --logs=DIR[,DIR...] > att.log
# Each DIR holds one policy's logs (its folder name labels it).

const WINDOWS: Array = [[0, 30], [30, 60], [60, 120]]
const STAGE_NAMES: Array[String] = ["camp", "hamlet", "village"]

func _init() -> void:
	call_deferred("run")

func say(line: String) -> void:
	print("[ATT] " + line)

func run() -> void:
	var dirs: Array[String] = []
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--logs="):
			dirs.assign(argument.trim_prefix("--logs=").split(","))
	for dir: String in dirs:
		var towns: Array = load_dir(dir)
		say("=== %s: %d towns ===" % [dir.get_file(), towns.size()])
		by_minute(towns, "all lands")
		by_window(towns, "all lands")
		var lands: Dictionary = {}
		for months: Array in towns:
			var land: String = str((months[0] as Dictionary)["label"]).get_slice("_ordinary", 0)
			if not lands.has(land):
				lands[land] = []
			(lands[land] as Array).append(months)
		for land: String in lands:
			by_minute(lands[land], land)
		by_stage(towns)
		top_cards(towns)
	quit()

func load_dir(dir: String) -> Array:
	var towns: Array = []
	var access: DirAccess = DirAccess.open(dir)
	if access == null:
		return towns
	var names: Array = Array(access.get_files())
	names.sort()
	for file_name: String in names:
		if file_name.ends_with(".jsonl"):
			var months: Array = []
			for line: String in FileAccess.get_file_as_string(dir.path_join(file_name)).split("\n", false):
				months.append(JSON.parse_string(line))
			towns.append(months)
	return towns

# A card's title without its numbers ("3 families are thinking of leaving" is one card at any count).
static func card_key(title: String) -> String:
	var regex: RegEx = RegEx.create_from_string("\\d+")
	return regex.sub(title, "N", true)

# The month's new openings, minute by minute: cards shown this month that were not shown at all the
# month before (one real minute), so a card flickering day to day counts once. Returns
# {"decisions": [keys], "notifications": [keys], "standing": [decision keys shown all month]}.
static func month_openings(months: Array, m: int) -> Dictionary:
	var before: Dictionary = {}
	if m > 0:
		for title: String in (months[m - 1] as Dictionary)["cards"]:
			before[card_key(title)] = true
	var result: Dictionary = {"decisions": [], "notifications": [], "standing": []}
	var cards: Dictionary = (months[m] as Dictionary)["cards"]
	for title: String in cards:
		var key: String = card_key(title)
		var card: Dictionary = cards[title]
		if bool(card["decision"]) and int(card["days"]) >= 30:
			(result["standing"] as Array).append(key)
		if before.has(key):
			continue
		(result["decisions" if bool(card["decision"]) else "notifications"] as Array).append(key)
	return result

# By minute (month): new decisions and notifications, minutes with a new decision, minutes between
# them, standing decisions (open the whole minute), and what the stand-in did, per town.
func by_minute(towns: Array, label: String) -> void:
	for window: Array in WINDOWS:
		var decisions: Array[float] = []
		var notifications: Array[float] = []
		var active: Array[float] = []
		var gaps: Array[float] = []
		var standing: Array[float] = []
		var acts: Array[float] = []
		var counted: int = 0
		for months: Array in towns:
			if months.size() < int(window[1]):
				continue
			counted += 1
			var d: int = 0
			var n: int = 0
			var minutes_with: int = 0
			var s: int = 0
			var a: int = 0
			var last: int = -1
			for m in range(int(window[0]), int(window[1])):
				var openings: Dictionary = month_openings(months, m)
				d += (openings["decisions"] as Array).size()
				n += (openings["notifications"] as Array).size()
				s += (openings["standing"] as Array).size()
				a += int((months[m] as Dictionary)["player_acts"])
				if not (openings["decisions"] as Array).is_empty():
					minutes_with += 1
					if last >= 0:
						gaps.append(float(m - last))
					last = m
			var minutes: float = float(int(window[1]) - int(window[0]))
			decisions.append(d / minutes * 10.0)
			notifications.append(n / minutes * 10.0)
			active.append(minutes_with / minutes)
			standing.append(s / minutes)
			acts.append(a / minutes * 10.0)
		if counted > 0:
			say("BY MINUTE %s, minutes %d-%d (%d towns): new decisions per 10 min %s | new notifications per 10 min %s | share of minutes with a new decision %s | minutes between new decisions %s | standing decisions open all minute %s | stand-in acts per 10 min %s" % [label, int(window[0]), int(window[1]), counted, q(decisions), q(notifications), q(active), q(gaps), q(standing), q(acts)])

# Per window of real minutes (months): decisions newly offered, notifications, minutes with a decision
# open, the wait between new decisions, other openings, and what the stand-in did, per town.
func by_window(towns: Array, label: String) -> void:
	for window: Array in WINDOWS:
		var decisions: Array[float] = []
		var notifications: Array[float] = []
		var open_share: Array[float] = []
		var gaps: Array[float] = []
		var quiet: Array[float] = []
		var acts: Array[float] = []
		var wishes: Array[float] = []
		var people: Array[float] = []
		var counted: int = 0
		for months: Array in towns:
			if months.size() < int(window[1]):
				continue
			counted += 1
			var d: int = 0
			var n: int = 0
			var open_days: int = 0
			var a: int = 0
			var w: int = 0
			var quiet_months: int = 0
			var onset_days: Array[int] = []
			for m in range(int(window[0]), int(window[1])):
				var month: Dictionary = months[m]
				d += int(month["decision_onsets"])
				n += int(month["notification_onsets"])
				open_days += int(month["decision_days"])
				a += int(month["player_acts"])
				w += int(month["waiting_wishes"])
				quiet_months += 1 if int(month["decision_onsets"]) == 0 else 0
				for day: Variant in month["onset_days"]:
					onset_days.append(m * 30 + int(day))
			var minutes: float = float(int(window[1]) - int(window[0]))
			decisions.append(d / minutes * 10.0)
			notifications.append(n / minutes * 10.0)
			open_share.append(open_days / (minutes * 30.0))
			acts.append(a / minutes * 10.0)
			wishes.append(float(w) / minutes)
			quiet.append(float(quiet_months) / minutes)
			people.append(float((months[int(window[1]) - 1] as Dictionary)["people"]))
			for i in range(1, onset_days.size()):
				gaps.append((onset_days[i] - onset_days[i - 1]) / 30.0)
		if counted == 0:
			continue
		say("%s, minutes %d-%d (%d towns): new decisions per 10 min %s | notifications per 10 min %s | share of time a decision is open %s | minutes between new decisions %s | minutes with no new decision %s | stand-in acts per 10 min %s | families with a long-waiting wish %s | people at the end %s" % [label, int(window[0]), int(window[1]), counted, q(decisions), q(notifications), q(open_share), q(gaps), q(quiet), q(acts), q(wishes), q(people)])

func by_stage(towns: Array) -> void:
	var rows: Dictionary = {}
	for months: Array in towns:
		for month: Dictionary in months:
			var stage: int = int(month["stage"])
			if not rows.has(stage):
				rows[stage] = {"months": 0, "decisions": 0, "notifications": 0, "acts": 0, "speaker_open": 0, "wisdoms": 0}
			var row: Dictionary = rows[stage]
			row["months"] = int(row["months"]) + 1
			row["decisions"] = int(row["decisions"]) + int(month["decision_onsets"])
			row["notifications"] = int(row["notifications"]) + int(month["notification_onsets"])
			row["acts"] = int(row["acts"]) + int(month["player_acts"])
			row["speaker_open"] = int(row["speaker_open"]) + (1 if bool(month["speaker_open"]) else 0)
			row["wisdoms"] = int(row["wisdoms"]) + int(month["wisdoms_choosable"])
	var stages: Array = rows.keys()
	stages.sort()
	for stage: int in stages:
		var row: Dictionary = rows[stage]
		var months: float = float(row["months"])
		say("stage %s (%d town-months): new decisions per 10 min %.2f | notifications per 10 min %.2f | stand-in acts per 10 min %.2f | Speaker to appoint %.0f%% of months | wisdoms choosable %.1f" % [STAGE_NAMES[stage] if stage < STAGE_NAMES.size() else str(stage), int(months), float(row["decisions"]) / months * 10.0, float(row["notifications"]) / months * 10.0, float(row["acts"]) / months * 10.0, 100.0 * float(row["speaker_open"]) / months, float(row["wisdoms"]) / months])

func top_cards(towns: Array) -> void:
	var cards: Dictionary = {}
	var total_months: int = 0
	for months: Array in towns:
		for month: Dictionary in months:
			total_months += 1
			for title: String in month["cards"]:
				var card: Dictionary = month["cards"][title]
				if not cards.has(title):
					cards[title] = {"onsets": 0, "days": 0, "decision": bool(card["decision"])}
				cards[title]["onsets"] = int(cards[title]["onsets"]) + int(card["onsets"])
				cards[title]["days"] = int(cards[title]["days"]) + int(card["days"])
	var titles: Array = cards.keys()
	titles.sort_custom(func(a: String, b: String) -> bool: return int(cards[a]["days"]) > int(cards[b]["days"]))
	for title: String in titles:
		var card: Dictionary = cards[title]
		say("card %-40s %-12s onsets %4d | shown %5.1f%% of days" % ["\"" + title + "\"", "decision" if bool(card["decision"]) else "notification", int(card["onsets"]), 100.0 * float(card["days"]) / (total_months * 30.0)])

static func q(values: Array[float]) -> String:
	if values.is_empty():
		return "n/a"
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	return "%.2f [%.2f-%.2f]" % [sorted[sorted.size() / 2], sorted[0], sorted[sorted.size() - 1]]
