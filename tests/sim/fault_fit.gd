extends SceneTree

# Do the faults lie under the ranges their plates raised (RestlessGround.gather)? For each kind of edge, the relief and height of the
# land near it against all the land's, by world; `turned` slides the faults round the world by that share, for comparison.
#   .\scripts\dev\godot_run.ps1 tests/sim/fault_fit.gd -ScriptArgs "61 62 63"

func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if not arg.is_valid_int():
			continue
		var world: WorldMapData = WorldMaker.build(int(arg))
		for turned: float in [0.0, 0.2, 0.4, 0.6, 0.8]:
			print("world %s turned %.1f: %s" % [arg, turned, get_fit(world, turned)])
	quit()

# {kind: relief of the land within 60 of such an edge, as a multiple of all the land's}
static func get_fit(world: WorldMapData, turned: float = 0.0) -> Dictionary:
	var all: float = 0.0
	var many: int = 0
	for y: int in range(0, world.terrain_size.y, 6):
		for x: int in range(0, world.terrain_size.x, 6):
			var ground: Color = world.terrain_at(Vector2(x + 0.5, y + 0.5) / Vector2(world.terrain_size) * world.world_size)
			if ground.r > 0.0:
				all += ground.a
				many += 1
	var near: Dictionary = {}
	for fault: Dictionary in world.faults:
		for turn: int in range(17):
			var away: float = 0.0 if turn == 0 else 30.0 if turn <= 8 else 60.0
			var ground: Color = world.terrain_at(world.wrap_position(Vector2(fault["at"]) + Vector2(turned * world.world_size.x, 0.0) + Vector2.from_angle(TAU * turn / 8.0) * away))
			if ground.r > 0.0:
				var sums: Array = near.get_or_add(fault["kind"], [0.0, 0])
				sums[0] += ground.a
				sums[1] += 1
	var fit: Dictionary = {}
	for kind: String in near:
		fit[kind] = snappedf(near[kind][0] / near[kind][1] / (all / many), 0.01)
	return fit
