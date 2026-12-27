class_name DayRunner
extends RefCounted

# Lives a day in parts, so that a long one never holds up a frame (docs/ARCHITECTURE.md, The day). A part is a Callable.
# One that returns an Array has more parts to do, and those come next, before anything already waiting: a pass over every
# family gives one part a family. All at once or a few a frame, the parts and their order are the same, so a town ends
# in the same state either way. Nothing of a day under way is saved: whoever saves or acts finishes it first.

var waiting: Array = []

func add(parts: Array) -> void:
	waiting.append_array(parts)

func is_idle() -> bool:
	return waiting.is_empty()

# Until nothing waits, or `until_usec` (Time.get_ticks_usec) has passed.
func run(until_usec: int = -1) -> void:
	while not waiting.is_empty():
		var part: Callable = waiting.pop_front()
		var began: int = Time.get_ticks_usec()
		var more: Variant = part.call()
		if noting:
			note(part, Time.get_ticks_usec() - began)
		if more is Array:
			waiting = more + waiting
		if until_usec >= 0 and Time.get_ticks_usec() >= until_usec:
			return

# For tests/benchmarks/smooth_bench.gd: the parts that took longest, {name: worst ms}.
static var noting: bool = false
static var worst: Dictionary = {}

static func note(part: Callable, usec: int) -> void:
	var named: String = get_part_name(part)
	worst[named] = maxf(float(worst.get(named, 0.0)), float(usec) / 1000.0)

static func get_part_name(part: Callable) -> String:
	var of: Object = part.get_object()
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
