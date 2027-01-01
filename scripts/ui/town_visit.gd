class_name TownVisit
extends CanvasLayer

# A walk round a town the player doesn't rule (docs/FAMILY_TO_WORLD.md, FW3): its streets on its own land, who lives there,
# what life there is like and what befell it. It is the town TakenTown would give the player, made to be looked at and
# thrown away: nothing is ordered here and nothing in the game changes by it. main.visit_town opens it and stops the clock.

signal closed

const BAR: float = 46.0
const SHEET: float = 330.0
const PAD: float = 16.0
const STREETS_ZOOM: float = 1.9

var city: City = null
var world: WorldMapData = null
var settlement: WorldMapData.Settlement = null
var view: TownMapView = null
var sheet: Sheet = null
var clock: float = 0.0
# Whether the view has been brought to the town's streets, or the player has moved it first.
var aimed: bool = false
var lines: Array = []

class Sheet extends Control:
	var visit: TownVisit = null
	var back: Rect2 = Rect2()
	func _draw() -> void:
		visit.draw_sheet(self)

func _init() -> void:
	layer = 20

func open(town: City, world_data: WorldMapData, place: WorldMapData.Settlement, land_source: Callable) -> void:
	city = town
	world = world_data
	settlement = place
	lines = gather_lines()
	var cloth: ColorRect = ColorRect.new()
	cloth.color = Color(0.13, 0.11, 0.09)
	cloth.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cloth)
	view = TownMapView.new()
	add_child(view)
	view.quarters_layer.land_source = land_source
	view.set_screen_rect(get_map_rect())
	view.set_city(town)
	sheet = Sheet.new()
	sheet.visit = self
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sheet)

func get_screen() -> Vector2:
	return get_viewport().get_visible_rect().size

func get_map_rect() -> Rect2:
	var screen: Vector2 = get_screen()
	return Rect2(0.0, BAR, screen.x - SHEET, screen.y - BAR)

func _process(delta: float) -> void:
	clock = fmod(clock + delta, view.walker_cycle_seconds)
	view.walker_time = clock
	view.set_screen_rect(get_map_rect())
	sheet.queue_redraw()
	look_at_streets()

# Most of a town lives in its streets, some way from the few old houses the map opens on. They are laid out a moment after
# the visit begins, and until then the map ends at the old town's edge.
func look_at_streets() -> void:
	var plan: QuarterPlan = view.quarters_layer.shown_plan
	if aimed or plan == null or plan.centers.is_empty():
		return
	aimed = true
	view.focus_on(plan.centers[0] * TownMapStyle.TILE, STREETS_ZOOM)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
		closed.emit()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and sheet.back.has_point(event.position):
		closed.emit()
	elif event is InputEventMouseMotion or event is InputEventMouseButton and (get_map_rect().has_point(event.position) or not event.pressed):
		aimed = aimed or event is InputEventMouseButton and event.pressed
		view.handle_mouse_event(event)
	elif event is InputEventMagnifyGesture or event is InputEventPanGesture:
		view.handle_gesture(event)
	elif event is InputEventKey:
		view.handle_key(event)
	get_viewport().set_input_as_handled()

# [kind ("head" or "text"), words]
func gather_lines() -> Array:
	var told: Array = [["text", "%s people live here." % TakenTown.format_people(TownQuarters.get_town_people(city))]]
	var seen: Array[String] = TownScars.describe(city)
	if not seen.is_empty():
		told.append(["head", "What you see"])
		for line: String in seen:
			told.append(["text", line])
	told.append(["head", "What is known of it"])
	for line: String in WorldTowns.get_map_lines(world, settlement):
		told.append(["text", line])
	return told

func draw_sheet(canvas: Sheet) -> void:
	var screen: Vector2 = get_screen()
	UiKit.draw_band(canvas, Rect2(0.0, 0.0, screen.x, BAR))
	UiKit.write(canvas, UiKit.title_font(), settlement.name, PAD, 9.0, screen.x * 0.5, 21, UiKit.CREAM, 26.0)
	canvas.back = Rect2(screen.x - 176.0, 8.0, 160.0, 30.0)
	UiKit.draw_button(canvas, canvas.back, "Back to the map", UiKit.PRIMARY, {"mouse": canvas.get_local_mouse_position(), "size": 15})
	var page: Rect2 = Rect2(screen.x - SHEET, BAR, SHEET, screen.y - BAR)
	UiKit.draw_paper(canvas, page)
	canvas.draw_rect(Rect2(page.position, Vector2(2.0, page.size.y)), UiKit.BRASS)
	var x: float = page.position.x + PAD
	var y: float = page.position.y + PAD
	for line: Array in lines:
		if line[0] == "head":
			y += 8.0
			UiKit.draw_rule(canvas, x, y, SHEET - PAD * 2.0)
			y = UiKit.write(canvas, UiKit.title_font(), line[1], x, y + 6.0, SHEET - PAD * 2.0, 16, UiKit.INK, 23.0)
		else:
			y = UiKit.write(canvas, UiKit.body_font(), line[1], x, y, SHEET - PAD * 2.0, 14, UiKit.INK, 19.0) + 4.0
	UiKit.write(canvas, UiKit.story_font(), "You are only a visitor here.", x, screen.y - 34.0, SHEET - PAD * 2.0, 14, UiKit.INK_SOFT, 19.0)
