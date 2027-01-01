class_name DayRunner
extends RefCounted

# Lives a day in parts, so that a long one never holds up a frame (docs/ARCHITECTURE.md, The day). A part is a Callable.
# One that returns an Array has more parts to do, and those come next, before anything already waiting: a pass over every
# family gives one part a family. All at once or a few a frame, the parts and their order are the same, so a town ends
# in the same state either way. Nothing of a day under way is saved: whoever saves or acts finishes it first.
#
# Parts that touch nothing outside their own town can be lived abreast (add_abreast): each town on a thread of its own, with
# what comes after waiting for them all. Whoever runs the day waits too, so nothing is ever read half done, and a slice of
# a frame does as many towns' work as there are cores to share it.

# Towns lived at once: half the machine's threads, which leaves room for drawing, sound and whatever else it is doing, and
# never more than six. Twelve were slower than one after another on a busy machine (2026-12-28).
static var most_abreast: int = clampi(OS.get_processor_count() / 2, 2, 6)

# Parts, and between them lists of runners to be lived abreast.
var waiting: Array = []

func add(parts: Array) -> void:
	waiting.append_array(parts)

# One list of parts a town.
func add_abreast(lists: Array) -> void:
	var runners: Array = lists.map(func(parts: Array) -> DayRunner:
		var runner: DayRunner = DayRunner.new()
		runner.add(parts)
		return runner)
	if not runners.is_empty():
		waiting.append(runners)

func is_idle() -> bool:
	return waiting.is_empty()

# Until nothing waits, or `until_usec` (Time.get_ticks_usec) has passed.
func run(until_usec: int = -1) -> void:
	while not waiting.is_empty():
		if waiting[0] is Array:
			run_abreast(waiting[0], until_usec)
			if (waiting[0] as Array).all(func(runner: DayRunner) -> bool: return runner.is_idle()):
				waiting.pop_front()
			if until_usec >= 0 and Time.get_ticks_usec() >= until_usec:
				return
			continue
		var part: Callable = waiting.pop_front()
		var began: int = Time.get_ticks_usec()
		var more: Variant = part.call()
		if noting:
			note(part, Time.get_ticks_usec() - began)
		if watching:
			watch(get_part_name(part), Time.get_ticks_usec() - began)
		if more is Array:
			waiting = more + waiting
		if until_usec >= 0 and Time.get_ticks_usec() >= until_usec:
			return

# One after another instead, for a comparison (tests/towns_abreast_validation.gd).
static var in_turn: bool = false
# And on the main thread, where Godot's profiler sees them (tests/benchmarks/realm_profile.gd --main). Never in play: see below.
static var on_main: bool = false

static func run_abreast(runners: Array, until_usec: int) -> void:
	var busy: Array = runners.filter(func(runner: DayRunner) -> bool: return not runner.is_idle())
	if busy.is_empty():
		return
	fill_tables()
	if on_main:
		for runner: DayRunner in busy:
			runner.run(until_usec)
		return
	# On a worker even when it's one town, or one after another: on Windows, Godot's pow() and exp() round the last digit
	# differently on the main thread (2026-12-28), and a town mustn't depend on which of them happened to live its day.
	# The first town always gets on; the others don't begin a step once the time is up, or forty towns would each add one.
	var live: Callable = func(index: int) -> void:
		if index == 0 or until_usec < 0 or Time.get_ticks_usec() < until_usec:
			(busy[index] as DayRunner).run(until_usec)
	var task: int = WorkerThreadPool.add_group_task(live, busy.size(), 1 if in_turn or noting else mini(busy.size(), most_abreast), true, "towns live their day")
	WorkerThreadPool.wait_for_group_task_completion(task)

# What every town looks up and no town changes, worked out before the first of them asks on a thread.
static var _filled: bool = false

static func fill_tables() -> void:
	if _filled:
		return
	_filled = true
	Building.sort_types()
	BuildingTiers.get_hand_work_type("")
	TownMarket.is_workshop_input("wood")
	FamilyInitiative.get_rings(Vector2i.ZERO, null)
	HorseCountry.is_horse_district(Vector2i.ZERO)
	ProductLines.get_workers_of("wood")
	TradeWake.get_trade("wood")
	for kind: String in EconomyBalance.LINE_DEPOSITS:
		MineralDeposits.is_rich_district(kind, Vector2i.ZERO)
	for trade: String in LineSpecialties.BY_TRADE:
		for specialty: String in LineSpecialties.BY_TRADE[trade]:
			LineSpecialties.get_goods(trade, specialty)

# For tests/benchmarks/smooth_bench.gd and tests/sim/campaign.gd --parts: what each part took, {name: ms}, at its worst
# and in all.
static var noting: bool = false
static var worst: Dictionary = {}
static var total: Dictionary = {}

static func note(part: Callable, usec: int) -> void:
	var named: String = get_part_name(part)
	worst[named] = maxf(float(worst.get(named, 0.0)), float(usec) / 1000.0)
	total[named] = float(total.get(named, 0.0)) + float(usec) / 1000.0

# Parts too long for a frame, {name: [how often, the worst in ms]}, with the towns still abreast (SelfCheck's speed check).
const LONG_USEC: int = 25000
static var watching: bool = false
static var long: Dictionary = {}
static var _watch_lock: Mutex = Mutex.new()

static func watch(named: String, usec: int) -> void:
	if usec < LONG_USEC:
		return
	_watch_lock.lock()
	var known: Array = long.get(named, [0, 0.0])
	long[named] = [int(known[0]) + 1, maxf(float(known[1]), snappedf(usec / 1000.0, 0.1))]
	_watch_lock.unlock()

static func get_part_name(part: Callable) -> String:
	var of: Object = part.get_object()
	# A node may not be asked anything off the main thread. The only one with parts of its own is the game.
	if of is Node:
		return "main.%s" % part.get_method()
	var script: Script = of as Script if of is Script else (of.get_script() if of != null else null)
	return "%s.%s" % [script.resource_path.get_file().get_basename() if script != null else "", part.get_method()]

static func run_all(parts: Array) -> void:
	for part: Callable in parts:
		var more: Variant = part.call()
		if more is Array:
			run_all(more)

# One part for each of a list, done in turn.
static func each(list: Array, what: Callable) -> Array:
	return list.map(func(one: Variant) -> Callable: return what.bind(one))
