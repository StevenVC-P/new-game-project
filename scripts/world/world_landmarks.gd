class_name WorldLandmarks
extends RefCounted

# Remarkable places in the land itself, found by reading it, never drawn from a list: the natural harbours, the straits
# between seas, the passes through ranges, the highest peaks. The generator puts towns by them and names them; the atlas
# shows them; what they are worth to trade and war is for later systems to read (docs/WORLD_MAP.md, Geography As Data).
#
# All of it works on the political grid; x wraps.

const HARBOUR: String = "harbour"
const STRAIT: String = "strait"
const PASS: String = "pass"
const PEAK: String = "peak"
const DELTA: String = "delta"
const CONFLUENCE: String = "confluence"
const FIRE: String = "fire_mountain"

const AXES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]

var width: int
var height: int
var land: PackedByteArray
var is_ocean: PackedByteArray
var relief: PackedFloat32Array
var elevation: PackedFloat32Array
# Steps to the nearest land, for water cells.
var offshore: PackedInt32Array

func at(cell: int, by: Vector2i, times: int) -> int:
	var y: int = cell / width + by.y * times
	if y < 0 or y >= height:
		return -1
	return y * width + posmod(cell % width + by.x * times, width)

# How sheltered the water by a coastal cell of land is, 0 to 1: of the eight ways out from it, how many land soon closes.
# A bay with its mouth open counts most; water closed all round isn't a harbour but a pond.
func get_shelter(cell: int) -> float:
	var best: float = 0.0
	for by: Vector2i in WorldGeography.NEIGHBORS_8:
		var water: int = at(cell, by, 1)
		if water < 0 or is_ocean[water] == 0:
			continue
		var closed: int = 0
		for ray: Vector2i in WorldGeography.NEIGHBORS_8:
			for step: int in range(1, 7):
				var n: int = at(water, ray, step)
				if n < 0:
					break
				if land[n] == 1:
					closed += 1
					break
		if closed < 8:
			best = maxf(best, clampf((closed - 3) / 4.0, 0.0, 1.0))
	return best

# Narrow water with open sea at either end: [[width, cell]], the narrowest first, well apart.
func find_straits(most: int) -> PackedInt32Array:
	var found: Array = []
	for cell: int in range(width * height):
		if is_ocean[cell] == 0 or offshore[cell] > 3:
			continue
		for index: int in range(4):
			var axis: Vector2i = AXES[index]
			var there: int = steps_to_land(cell, axis, 5)
			var back: int = steps_to_land(cell, -axis, 5)
			if there < 0 or back < 0 or there + back > 6 or absi(there - back) > 1:
				continue
			var along: Vector2i = AXES[[1, 0, 3, 2][index]]
			if leads_to_open_sea(cell, along) and leads_to_open_sea(cell, -along):
				found.append([there + back, cell])
				break
	return spread_out(found, 26.0, most)

func steps_to_land(cell: int, by: Vector2i, most: int) -> int:
	for step: int in range(1, most + 1):
		var n: int = at(cell, by, step)
		if n < 0:
			return -1
		if land[n] == 1:
			return step
	return -1

func leads_to_open_sea(cell: int, by: Vector2i) -> bool:
	for step: int in range(1, 16):
		var n: int = at(cell, by, step)
		if n < 0 or is_ocean[n] == 0:
			return false
		if offshore[n] >= 5:
			return true
	return false

# The low places in a range's crest: high ground on both hands, open country before and behind.
func find_passes(most: int) -> PackedInt32Array:
	var found: Array = []
	for cell: int in range(width * height):
		if land[cell] == 0 or relief[cell] < 0.08 or relief[cell] > 0.55:
			continue
		for index: int in range(4):
			var crest: Vector2i = AXES[index]
			var shoulders: float = minf(highest(cell, crest, 6), highest(cell, -crest, 6))
			if shoulders < 0.5 or shoulders - relief[cell] < 0.2:
				continue
			var through: Vector2i = AXES[[1, 0, 3, 2][index]]
			if opens_out(cell, through) and opens_out(cell, -through):
				found.append([relief[cell] - shoulders, cell])
				break
	return spread_out(found, 18.0, most)

func highest(cell: int, by: Vector2i, most: int) -> float:
	var top: float = 0.0
	for step: int in range(1, most + 1):
		var n: int = at(cell, by, step)
		if n < 0 or land[n] == 0:
			break
		top = maxf(top, relief[n])
	return top

func opens_out(cell: int, by: Vector2i) -> bool:
	for step: int in range(1, 11):
		var n: int = at(cell, by, step)
		if n < 0 or land[n] == 0 or relief[n] > relief[cell] + 0.25:
			return false
		if relief[n] < 0.12:
			return true
	return false

func find_peaks(most: int) -> PackedInt32Array:
	var found: Array = []
	for cell: int in range(width * height):
		if land[cell] == 1 and elevation[cell] > 0.5:
			found.append([-elevation[cell], cell])
	return spread_out(found, 40.0, most)

# The best of [[rank, cell]], lowest rank first, none within `apart` cells of another.
func spread_out(found: Array, apart: float, most: int) -> PackedInt32Array:
	found.sort()
	var kept: PackedInt32Array = PackedInt32Array()
	for entry: Array in found:
		if kept.size() >= most:
			break
		var cell: int = entry[1]
		var clear: bool = true
		for other: int in kept:
			var dx: int = absi(cell % width - other % width)
			if Vector2(mini(dx, width - dx), cell / width - other / width).length() < apart:
				clear = false
				break
		if clear:
			kept.append(cell)
	return kept
