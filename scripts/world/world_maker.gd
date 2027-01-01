class_name WorldMaker
extends RefCounted

# The one way in to making a planet from its seed. A saved game keeps only the seed and the generation, so a generator that
# has made worlds people play must go on making the same ones: a change to its output is a new generation here, not an edit.

const FIRST: int = 1
const ATLAS: int = 2
# The atlas's land with its plates' work finished: fire mountains raised in it, ores where the plates leave them, valleys along the edges
# that slide (owner, 2026-12-31).
const LIVING: int = 3
const CURRENT: int = LIVING

static func build(world_seed: int, generation: int = CURRENT) -> WorldMapData:
	if generation >= ATLAS:
		return AtlasWorldGenerator.new().generate(world_seed, generation)
	var world: WorldMapData = WorldGenerator.build(world_seed)
	world.generation = FIRST
	return world

# The generation a save or replay began with. Those from before there was a second don't say.
static func generation_of(state: Dictionary) -> int:
	return int(state.get("world_generation", FIRST))
