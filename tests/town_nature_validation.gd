extends SceneTree

# The land on the town map (TownFeatureLayer, TownNaturePainter): felling a tree redraws the strip it stood in and leaves the
# others, the seasons turn only where the climate has them, and falls of rock are the same each time.

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	if not passed:
		failures += 1
		push_error("[LAND] " + what)

func run() -> void:
	var town: City = City.new("Woods", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	town.site_profile = SettlementSiteProfile.new()
	town.site_profile.climate = LocalCityMapGenerator.DEFAULT_CLIMATE.duplicate()
	town.site_profile.climate["temperature"] = 0.4
	town.local_map = []
	for y: int in 40:
		var row: Array = []
		for x: int in 40:
			row.append({"type": "land", "resource": "none", "has_trees": x > 20, "is_fertile": false, "occupied": false})
		town.local_map.append(row)
	var view: TownMapView = TownMapView.new()
	root.add_child(view)
	view.set_screen_rect(Rect2(0, 0, 800, 600))
	town.day_of_year = 100
	view.set_city(town)
	await process_frame
	var woods: TownFeatureLayer = view.feature_layer
	check(woods.strips.size() == 5, "forty rows are five strips, not %d" % woods.strips.size())
	view.redraws.clear()
	woods.refresh_woods()
	check(view.redraws.is_empty(), "nothing changed, yet strips are drawn again")
	town.local_map[12][30]["has_trees"] = false
	woods.refresh_woods()
	check(view.redraws.size() == 1 and view.redraws[0] == woods.strips[1].queue_redraw, "a tree felled in the second strip should redraw that one alone, not %d" % view.redraws.size())
	view.redraws.clear()
	town.day_of_year = 300
	check(view.get_land_season() == TownNaturePainter.WINTER, "day 300 is winter in a cool country")
	woods.refresh_woods()
	check(view.redraws.size() == 5 and woods.season == TownNaturePainter.WINTER, "winter comes to every strip")
	for warm: Dictionary in [{"temperature": 0.8, "family": RegionalTerrain.CLIMATE_TEMPERATE}, {"temperature": 0.5, "family": RegionalTerrain.CLIMATE_ARID}]:
		check(TownNaturePainter.season_of(TownNaturePainter.WINTER, warm) == TownNaturePainter.SUMMER, "no snow in %s" % warm)
	var blocks: int = 0
	for index: int in 900:
		var at: Vector2i = Vector2i(index % 30, index / 30)
		check(TownNaturePainter.blocks_at(at) == TownNaturePainter.blocks_at(at), "the same rock twice")
		blocks += TownNaturePainter.blocks_at(at)
	check(blocks > 200 and blocks < 900, "blocks on 900 tiles of rock: %d" % blocks)
	print("[LAND] %s" % ("ok" if failures == 0 else "%d failures" % failures))
	view.queue_free()
	quit(1 if failures > 0 else 0)
