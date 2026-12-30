extends SceneTree

# Every step of every trade can be told apart on the town map: hand work has a drawing of its own, not the workshop's, and no
# two buildings of one trade look the same (TownHandWorkPainter, TownTradePainter). Everything is drawn once at each level of
# detail, working and idle, so a drawing that names goods nobody can draw fails here too.

var failures: Array[String] = []
var drawn: int = 0

class Page extends Node2D:
	var test: SceneTree
	func _draw() -> void:
		test.draw_all(self)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for hand: String in BuildingTiers.TIER0_TO_TIER1:
		var workshop: String = BuildingTiers.TIER0_TO_TIER1[hand]
		check(BuildingVisuals.get_profile(hand)["drawing"] != BuildingVisuals.get_profile(workshop)["drawing"], "%s looks different from a %s" % [hand, workshop])
	for trade: String in LineSpecialties.BY_TRADE:
		var seen: Dictionary = {get_look(BuildingVisuals.get_profile(trade)): trade}
		for specialty: String in LineSpecialties.get_all(trade):
			var profile: Dictionary = get_specialised(trade, specialty)
			if profile["drawing"] == "shop":
				check(TownTradePainter.SHOPS.has(specialty) or TownTradePainter.DUG.has(specialty) or specialty in TownTradePainter.GROUNDS, "%s has a drawing" % specialty)
			var look: Array = get_look(profile)
			check(not seen.has(look), "%s looks different from a %s" % [specialty, seen.get(look, "")])
			seen[look] = specialty
	var page: Page = Page.new()
	page.test = self
	root.add_child(page)
	await process_frame
	await process_frame
	check(drawn > 0, "the drawings were drawn (%d)" % drawn)
	for failure: String in failures:
		printerr("FAIL: ", failure)
	print("trade looks: %d drawings, %s" % [drawn, "PASS" if failures.is_empty() else "FAIL"])
	quit(0 if failures.is_empty() else 1)

func get_specialised(trade: String, specialty: String) -> Dictionary:
	var profile: Dictionary = BuildingVisuals.get_profile(trade)
	profile.merge(LineSpecialties.get_entry(trade, specialty)["look"], true)
	profile["specialty"] = specialty
	return profile

# What is drawn, colours apart: a different roof alone doesn't tell two trades apart. Mines differ by what comes up.
func get_look(profile: Dictionary) -> Array:
	var specialty: String = str(profile.get("specialty", ""))
	if profile["drawing"] != "shop":
		return [profile["drawing"]]
	return ["shop", TownTradePainter.SHOPS.get(specialty, TownTradePainter.DUG.get(specialty, specialty))]

func draw_all(canvas: CanvasItem) -> void:
	var profiles: Array = []
	for hand: String in BuildingTiers.TIER0_TO_TIER1:
		profiles.append(BuildingVisuals.get_profile(hand))
	for trade: String in LineSpecialties.BY_TRADE:
		profiles.append(BuildingVisuals.get_profile(trade))
		for specialty: String in LineSpecialties.get_all(trade):
			profiles.append(get_specialised(trade, specialty))
	for profile: Dictionary in profiles:
		for lod: int in 3:
			for idle: bool in [false, true]:
				TownBuildingPainter.draw(canvas, Rect2(24.0, 24.0, 24.0, 24.0), profile, {"variant": 0.3, "lod": lod, "idle": idle, "season": (lod + int(idle)) % 4, "weathered": 0.0})
				drawn += 1
	check(TownTradePainter.missing.is_empty(), "these goods have no drawing: %s" % [TownTradePainter.missing.keys()])

func check(passed: bool, what: String) -> void:
	if not passed:
		failures.append(what)
