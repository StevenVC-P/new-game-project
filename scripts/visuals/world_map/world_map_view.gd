class_name WorldMapView
extends Node2D

# The world map screen. Owns the atlas layers, the camera (pan, zoom toward the cursor,
# horizontal wrap, vertical clamp), hover and selection, and the HUD. It reads
# WorldMapData and redraws layers when the data announces a change; it never edits
# the world. What "entering a region" means is up to the owner (main.gd or a demo).
#
# The camera is a transform on world_root rather than a Camera2D so the map can live
# on its own CanvasLayer without disturbing the screen-space drawing in main.gd.

signal region_entry_requested(region_id: int)
# The zoom eased in to the atlas's closest view while the player was still zooming in: the
# regional map takes over there. remaining_factor is the zoom still to go (above 1), so the
# regional map can carry on without a jump.
signal zoom_in_past_max(world_position: Vector2, screen_position: Vector2, remaining_factor: float)

# How far past the closest view a zoom-in may aim; the part beyond it is handed to the regional map.
const HANDOFF_OVERSHOOT: float = 8.0
# While zooming, layers are re-recorded once the zoom has changed this much (see refresh_layer_recordings).
const REDRAW_ZOOM_DRIFT: float = 1.15
# How far past the view, in views, the layers draw on every side.
const RECORDED_MARGIN: float = 0.6

var recorded_zoom: float = -1.0
var recorded_area: Rect2 = Rect2()
signal return_requested
# Look round the town that is picked out on the map (main.visit_town).
signal visit_requested(settlement_id: int)
# The top bar's Menu button: save, load, quit (scripts/app.gd).
signal menu_requested

const ZOOM_STEP: float = 1.25
const ZOOM_SMOOTHING: float = 14.0
# Close enough to read a chosen country by, with its neighbours round it.
const COUNTRY_ZOOM: float = 0.9
const KEY_PAN_SPEED_PX: float = 750.0
const DRAG_THRESHOLD_PX: float = 4.0
# Longitude the camera opens on: the old kingdoms of the Heartland on the authored and the first generated worlds. Newer
# worlds have their date line at sea and open on the whole sheet, its edges at the date line.
const START_LONGITUDE: float = 195.0

var data: WorldMapData = null
var world_root: Node2D = null
var terrain_layer: WorldTerrainLayer = null
var river_layer: WorldRiverLayer = null
# Engraved peaks, trees and sea marks: ornament that follows the terrain.
var art_layer: WorldArtLayer = null
var felled_layer: WorldFelledLayer = null
var footprint_layer: WorldSettlementLayer = null
var road_layer: WorldRoadLayer = null
var icon_layer: WorldSettlementLayer = null
# The player's own towns, above the world's.
var realm_layer: WorldRealmLayer = null
var label_layer: WorldLabelLayer = null
var marker_layer: WorldMarkerLayer = null
var panel: WorldMapPanel = null
var plate: WorldPlateLayer = null
var layers: Array[WorldMapLayer] = []

var camera_center: Vector2 = Vector2.ZERO
var zoom: float = 0.2
var target_zoom: float = 0.2
var zoom_anchor_screen: Vector2 = Vector2.ZERO
var is_dragging: bool = false
var drag_button: int = MOUSE_BUTTON_NONE
var drag_distance: float = 0.0
var last_mouse: Vector2 = Vector2.ZERO

var hovered_region_id: int = -1
var selected_region_id: int = -1
var hovered_settlement_id: int = -1
var selected_settlement_id: int = -1

# Set by the owner: the region the player already lives in, and whether settling a
# different region is blocked (only one player settlement is supported today).
var home_region_id: int = -1
var other_regions_locked: bool = false

var show_borders: bool = true
var show_roads: bool = true
var show_settlements: bool = true
var show_labels: bool = true

func setup(world_data: WorldMapData) -> void:
	data = world_data
	world_root = Node2D.new()
	world_root.name = "WorldRoot"
	add_child(world_root)

	terrain_layer = WorldTerrainLayer.new()
	river_layer = WorldRiverLayer.new()
	art_layer = WorldArtLayer.new()
	felled_layer = WorldFelledLayer.new()
	footprint_layer = WorldSettlementLayer.new()
	footprint_layer.pass_kind = WorldSettlementLayer.Pass.FOOTPRINTS
	road_layer = WorldRoadLayer.new()
	icon_layer = WorldSettlementLayer.new()
	icon_layer.pass_kind = WorldSettlementLayer.Pass.ICONS
	realm_layer = WorldRealmLayer.new()
	label_layer = WorldLabelLayer.new()
	label_layer.realm = realm_layer
	# Bottom to top: footprints sit under roads so roads visibly run into towns.
	add_layer(terrain_layer, "Terrain")
	add_layer(art_layer, "Art")
	add_layer(river_layer, "Rivers")
	add_layer(felled_layer, "Felled")
	add_layer(footprint_layer, "Footprints")
	add_layer(road_layer, "Roads")
	add_layer(icon_layer, "Settlements")
	add_layer(realm_layer, "Realm")
	add_layer(label_layer, "Labels")
	marker_layer = WorldMarkerLayer.new()
	add_layer(marker_layer, "Markers")

	plate = WorldPlateLayer.new()
	plate.name = "Plate"
	plate.view = self
	add_child(plate)
	panel = WorldMapPanel.new()
	panel.name = "Panel"
	panel.view = self
	add_child(panel)

	begin_plan()
	data.changed.connect(on_world_data_changed)
	get_viewport().size_changed.connect(on_viewport_resized)
	show_places()
	reset_camera()

func add_layer(layer: WorldMapLayer, layer_name: String) -> void:
	layer.name = layer_name
	world_root.add_child(layer)
	layer.setup(data)
	layers.append(layer)

# What takes the atlas a moment to work out arrives while the map is already up: see AtlasPlan.
var plan: AtlasPlan = null
var plan_task: int = -1

func begin_plan() -> void:
	finish_plan()
	var world: WorldMapData = data
	plan_task = WorkerThreadPool.add_task(func() -> void: plan = AtlasPlan.make(world), false, "Atlas")

func finish_plan() -> void:
	if plan_task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(plan_task)
	plan_task = -1
	terrain_layer.set_plan(plan)
	art_layer.set_plan(plan)
	label_layer.set_plan(plan)

func _exit_tree() -> void:
	if plan_task >= 0:
		WorkerThreadPool.wait_for_task_completion(plan_task)
		plan_task = -1

func set_active(active: bool) -> void:
	visible = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if active:
		apply_camera()
		panel.queue_redraw()

func set_home_region(region_id: int, lock_other_regions: bool) -> void:
	home_region_id = region_id
	other_regions_locked = lock_other_regions
	show_places()
	panel.queue_redraw()

# The player's towns as they stand now; see WorldRealmLayer.set_towns.
func set_own_towns(entries: Array[Dictionary]) -> void:
	realm_layer.set_towns(entries)
	felled_layer.queue_redraw()
	label_layer.forget()

# The suggested places, pinned to the map until the player has a home.
func show_places() -> void:
	var regions: PackedInt32Array = PackedInt32Array()
	if home_region_id < 0:
		for place: Dictionary in panel.get_places():
			regions.append(int(place["region"]))
	marker_layer.set_places(regions)
	label_layer.set_pins(regions)

func _draw() -> void:
	# Backdrop for the strip under the top bar and any frame before the map draws.
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), WorldMapStyle.COLOR_BACKGROUND)

# --- Camera ----------------------------------------------------------------

# The part of the screen the map shows through: everything below the top bar.
func map_screen_rect() -> Rect2:
	var viewport_size: Vector2 = get_viewport_rect().size
	var top: float = minf(WorldMapPanel.TOP_BAR_HEIGHT, viewport_size.y * 0.5)
	return Rect2(Vector2(0.0, top), Vector2(viewport_size.x, viewport_size.y - top))

func min_zoom() -> float:
	var map_size: Vector2 = map_screen_rect().size
	if data == null or map_size.x <= 0.0 or map_size.y <= 0.0:
		return WorldMapStyle.MIN_ZOOM_FALLBACK
	# Zoomed fully out, pole to pole fills the screen height. The sides need no fit
	# because the map wraps east-west.
	return map_size.y / data.world_size.y

func reset_camera() -> void:
	zoom = min_zoom()
	target_zoom = zoom
	flight.clear()
	camera_center = Vector2((180.0 if data.generation >= WorldMaker.ATLAS else START_LONGITUDE) / 360.0 * data.world_size.x, data.world_size.y * 0.5) - get_focus_offset() / zoom
	apply_camera()

# --- Flights: the camera carried smoothly to a place ------------------------------

# {"from", "to", "from_zoom", "to_zoom", "part", "seconds"}; empty when the camera is the player's.
var flight: Dictionary = {}

# How far the middle of the open map (beside the sidebar) is from the middle of the whole map area, in pixels.
func get_focus_offset() -> Vector2:
	return get_open_rect().get_center() - map_screen_rect().get_center()

# The part of the map nothing covers.
func get_open_rect() -> Rect2:
	var rect: Rect2 = map_screen_rect()
	var covered: float = panel.get_sidebar_width() if panel != null else 0.0
	return Rect2(rect.position + Vector2(covered, 0.0), rect.size - Vector2(covered, 0.0))

# To a place, so that it ends in the middle of the open map. Any touch of the map by the player takes the camera back.
func fly_to(world_position: Vector2, new_zoom: float) -> void:
	var goal_zoom: float = clampf(new_zoom, min_zoom(), WorldMapStyle.MAX_ZOOM)
	var goal: Vector2 = world_position - get_focus_offset() / goal_zoom
	goal = Vector2(camera_center.x + data.wrapped_delta_x(camera_center.x, data.wrap_x(goal.x)), goal.y)
	var far: float = camera_center.distance_to(goal) * minf(zoom, goal_zoom) / 900.0
	flight = {"from": camera_center, "to": goal, "from_zoom": zoom, "to_zoom": goal_zoom, "part": 0.0, "seconds": clampf(0.55 + 0.25 * far + 0.18 * absf(log(goal_zoom / zoom)), 0.55, 1.6)}
	target_zoom = goal_zoom

func fly_on(delta: float) -> void:
	flight["part"] = minf(1.0, float(flight["part"]) + delta / float(flight["seconds"]))
	var part: float = smoothstep(0.0, 1.0, float(flight["part"]))
	var from_zoom: float = flight["from_zoom"]
	var to_zoom: float = flight["to_zoom"]
	zoom = from_zoom * pow(to_zoom / from_zoom, part)
	# Closing in, the way is measured on the screen, not on the ground, or the place would rush past at the end.
	var along: float = part if absf(to_zoom - from_zoom) < 0.001 else (1.0 / from_zoom - 1.0 / zoom) / (1.0 / from_zoom - 1.0 / to_zoom)
	camera_center = (flight["from"] as Vector2).lerp(flight["to"], clampf(along, 0.0, 1.0))
	if float(flight["part"]) >= 1.0:
		zoom = to_zoom
		flight.clear()
	apply_camera()

func stop_flight() -> void:
	if not flight.is_empty():
		flight.clear()
		target_zoom = zoom

func focus_on(world_position: Vector2, new_zoom: float) -> void:
	flight.clear()
	camera_center = world_position
	zoom = new_zoom
	target_zoom = new_zoom
	apply_camera()

func apply_camera() -> void:
	if data == null:
		return
	var map_rect: Rect2 = map_screen_rect()
	zoom = clampf(zoom, min_zoom(), WorldMapStyle.MAX_ZOOM)
	target_zoom = clampf(target_zoom, min_zoom(), WorldMapStyle.MAX_ZOOM * HANDOFF_OVERSHOOT)
	camera_center.x = data.wrap_x(camera_center.x)
	var half_height: float = map_rect.size.y * 0.5 / zoom
	if half_height * 2.0 >= data.world_size.y:
		camera_center.y = data.world_size.y * 0.5
	else:
		camera_center.y = clampf(camera_center.y, half_height, data.world_size.y - half_height)
	world_root.scale = Vector2(zoom, zoom)
	world_root.position = map_rect.get_center() - camera_center * zoom
	var copies: Array[int] = visible_wrap_copies(get_viewport_rect().size)
	refresh_layer_recordings()
	terrain_layer.set_visible_copies(copies)
	plate.queue_redraw()
	queue_redraw()

# Layers record their drawing for an area around the view at one zoom. Re-recording all of them at once shows as a hitch, so
# while the map moves they take turns, one a frame (see _process), and start before the view reaches the edge of what is
# recorded. They are re-recorded when the zoom has drifted REDRAW_ZOOM_DRIFT (strokes and symbols are briefly a little off
# their exact size) and once more when it settles. A jump to somewhere else re-records them all on the spot.
var to_record: Array[WorldMapLayer] = []
var recorded_copies: Array[int] = []

func refresh_layer_recordings() -> void:
	terrain_layer.set_view_zoom(zoom)
	river_layer.set_live_zoom(zoom)
	var view_rect: Rect2 = Rect2(camera_center - map_screen_rect().size * 0.5 / zoom, map_screen_rect().size / zoom)
	var drift: float = INF if recorded_zoom <= 0.0 else maxf(zoom / recorded_zoom, recorded_zoom / zoom)
	var settled: bool = is_equal_approx(zoom, target_zoom) and flight.is_empty()
	var margin: Vector2 = view_rect.size * RECORDED_MARGIN
	var near_edge: bool = not recorded_area.encloses(view_rect.grow_individual(margin.x * 0.4, margin.y * 0.4, margin.x * 0.4, margin.y * 0.4))
	if drift <= REDRAW_ZOOM_DRIFT and not (settled and not is_equal_approx(zoom, recorded_zoom)) and not near_edge:
		return
	var jumped: bool = drift > REDRAW_ZOOM_DRIFT * REDRAW_ZOOM_DRIFT or not recorded_area.encloses(view_rect)
	if not jumped and not to_record.is_empty() and not settled:
		return
	recorded_zoom = zoom
	label_layer.lowest_zoom = min_zoom()
	recorded_area = view_rect.grow_individual(margin.x, margin.y, margin.x, margin.y)
	recorded_copies = []
	for copy: int in [-1, 0, 1]:
		if recorded_area.position.x < (copy + 1) * data.world_size.x and recorded_area.end.x > copy * data.world_size.x:
			recorded_copies.append(copy)
	to_record = layers.filter(func(layer: WorldMapLayer) -> bool: return layer != terrain_layer)
	if jumped:
		while not to_record.is_empty():
			record_next()

func record_next() -> void:
	var layer: WorldMapLayer = to_record.pop_front()
	layer.set_cull_rect(recorded_area)
	layer.set_visible_copies(recorded_copies)
	layer.set_view_zoom(recorded_zoom)

# Wrap copies (one world-width apart) that overlap the screen, with a margin so labels
# and icons hanging over the seam are not clipped.
func visible_wrap_copies(viewport_size: Vector2) -> Array[int]:
	var margin: float = 240.0 / zoom
	var half_width: float = viewport_size.x * 0.5 / zoom + margin
	var copies: Array[int] = []
	for copy in [-1, 0, 1]:
		var copy_left: float = copy * data.world_size.x
		if camera_center.x + half_width > copy_left and camera_center.x - half_width < copy_left + data.world_size.x:
			copies.append(copy)
	return copies

func screen_to_world(screen_position: Vector2) -> Vector2:
	return (screen_position - world_root.position) / zoom

func zoom_toward(factor: float, screen_position: Vector2) -> void:
	stop_flight()
	target_zoom = clampf(target_zoom * factor, min_zoom(), WorldMapStyle.MAX_ZOOM * HANDOFF_OVERSHOOT)
	zoom_anchor_screen = screen_position

func on_viewport_resized() -> void:
	apply_camera()
	panel.queue_redraw()

func _process(delta: float) -> void:
	if plan_task >= 0 and WorkerThreadPool.is_task_completed(plan_task):
		finish_plan()
	if not to_record.is_empty():
		record_next()
	var moved: bool = false
	var pan: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		pan.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		pan.x += 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		pan.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		pan.y += 1.0
	if pan != Vector2.ZERO:
		stop_flight()
		camera_center += pan.normalized() * KEY_PAN_SPEED_PX * delta / zoom
		moved = true

	if not flight.is_empty():
		fly_on(delta)
		update_hover(get_local_mouse_position())
	elif target_zoom > WorldMapStyle.MAX_ZOOM and zoom >= WorldMapStyle.MAX_ZOOM * 0.999:
		# Eased in to the closest view with zoom still to go: the regional map carries on.
		var remaining: float = target_zoom / WorldMapStyle.MAX_ZOOM
		target_zoom = WorldMapStyle.MAX_ZOOM
		var world_position: Vector2 = screen_to_world(zoom_anchor_screen)
		zoom_in_past_max.emit(Vector2(data.wrap_x(world_position.x), world_position.y), zoom_anchor_screen, remaining)
	elif not is_equal_approx(zoom, target_zoom):
		# Keep the world point under the cursor fixed while the zoom eases in.
		var anchor_world: Vector2 = screen_to_world(zoom_anchor_screen)
		zoom = lerpf(zoom, target_zoom, 1.0 - exp(-ZOOM_SMOOTHING * delta))
		if absf(zoom - target_zoom) / target_zoom < 0.002:
			zoom = target_zoom
		# A target past the closest view (the regional map takes the rest) never pulls the zoom past it.
		zoom = clampf(zoom, min_zoom(), WorldMapStyle.MAX_ZOOM)
		camera_center = anchor_world - (zoom_anchor_screen - map_screen_rect().get_center()) / zoom
		moved = true

	if moved:
		apply_camera()
		update_hover(get_local_mouse_position())

# --- Input -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if data == null:
		return
	if event is InputEventMouseButton:
		handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		if is_dragging:
			var delta: Vector2 = motion.position - last_mouse
			last_mouse = motion.position
			drag_distance += delta.length()
			camera_center -= delta / zoom
			apply_camera()
		update_hover(motion.position)
	elif event is InputEventMagnifyGesture:
		var magnify: InputEventMagnifyGesture = event as InputEventMagnifyGesture
		zoom_toward(magnify.factor, magnify.position)
	elif event is InputEventPanGesture:
		camera_center += (event as InputEventPanGesture).delta * 12.0 / zoom
		apply_camera()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		if handle_key((event as InputEventKey).keycode):
			get_viewport().set_input_as_handled()
		return
	else:
		return
	get_viewport().set_input_as_handled()

func handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.pressed and panel.handle_mouse_button(event):
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				zoom_toward(ZOOM_STEP, event.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				zoom_toward(1.0 / ZOOM_STEP, event.position)
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
			if event.pressed:
				stop_flight()
				is_dragging = true
				drag_button = event.button_index
				drag_distance = 0.0
				last_mouse = event.position
				if event.double_click and event.button_index == MOUSE_BUTTON_LEFT:
					select_at(event.position)
					request_region_entry(selected_region_id)
			elif event.button_index == drag_button:
				is_dragging = false
				if drag_distance < DRAG_THRESHOLD_PX:
					if event.button_index == MOUSE_BUTTON_LEFT:
						select_at(event.position)
					elif event.button_index == MOUSE_BUTTON_RIGHT:
						clear_selection()
				panel.queue_redraw()

func handle_key(keycode: int) -> bool:
	match keycode:
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			zoom_toward(ZOOM_STEP, map_screen_rect().get_center())
		KEY_MINUS, KEY_KP_SUBTRACT:
			zoom_toward(1.0 / ZOOM_STEP, map_screen_rect().get_center())
		KEY_HOME:
			reset_camera()
		KEY_ENTER, KEY_KP_ENTER:
			request_region_entry(selected_region_id)
		KEY_ESCAPE:
			clear_selection()
		KEY_B:
			apply_hud_action("toggle_borders")
		KEY_R:
			apply_hud_action("toggle_roads")
		KEY_T:
			apply_hud_action("toggle_settlements")
		KEY_L:
			apply_hud_action("toggle_labels")
		_:
			return false
	return true

func apply_hud_action(action: String) -> void:
	if action.begins_with("country_"):
		var chosen: WorldMapData.Region = data.get_region(int(action.trim_prefix("country_")))
		select_region(chosen.id)
		fly_to(chosen.centroid, maxf(zoom, COUNTRY_ZOOM))
	match action:
		"toggle_sidebar":
			var was: Vector2 = get_focus_offset()
			panel.sidebar_open = not panel.sidebar_open
			# The place in the middle of the open map stays there, so a sheet wholly in view stays framed.
			camera_center += (was - get_focus_offset()) / zoom
			apply_camera()
		"all_places":
			clear_selection()
			fly_to(data.world_size * 0.5, min_zoom())
		"toggle_borders":
			show_borders = not show_borders
			terrain_layer.set_borders_visible(show_borders)
		"toggle_roads":
			show_roads = not show_roads
			road_layer.visible = show_roads
		"toggle_settlements":
			show_settlements = not show_settlements
			icon_layer.visible = show_settlements
			footprint_layer.visible = show_settlements
		"toggle_labels":
			show_labels = not show_labels
			label_layer.visible = show_labels
		"toggle_legend":
			panel.show_legend = not panel.show_legend
		"visit_town":
			visit_requested.emit(selected_settlement_id)
		"enter_region":
			request_region_entry(selected_region_id)
		"return":
			return_requested.emit()
		"open_menu":
			menu_requested.emit()
	panel.queue_redraw()

# --- Hover and selection ---------------------------------------------------

func update_hover(screen_position: Vector2) -> void:
	var settlement_id: int = -1
	var region_id: int = -1
	var place: int = panel.get_place_at(screen_position) if panel.is_over_hud(screen_position) else place_at(screen_position)
	if place >= 0:
		region_id = place
	elif not panel.is_over_hud(screen_position):
		settlement_id = settlement_at(screen_position)
		region_id = data.region_id_at(screen_to_world(screen_position))
	if region_id != marker_layer.hovered_region_id:
		marker_layer.set_hovered(region_id)
	if settlement_id != hovered_settlement_id or region_id != hovered_region_id:
		hovered_settlement_id = settlement_id
		hovered_region_id = region_id
		refresh_highlights()
	panel.queue_redraw()

# The suggested place whose pin is here, or -1.
func place_at(screen_position: Vector2) -> int:
	for region_id: int in marker_layer.places:
		var anchor: Vector2 = world_root.position + data.get_region(region_id).centroid * zoom
		for copy: int in [-1, 0, 1]:
			if WorldMarkerLayer.get_rect(anchor + Vector2(copy * data.world_size.x * zoom, 0.0)).has_point(screen_position):
				return region_id
	return -1

func settlement_at(screen_position: Vector2) -> int:
	if not show_settlements:
		return -1
	var best_id: int = -1
	var best_distance: float = INF
	var world_width_px: float = data.world_size.x * zoom
	for settlement: WorldMapData.Settlement in data.settlements:
		if WorldMapStyle.settlement_visibility(settlement, zoom) < 0.3:
			continue
		var reach: float = WorldMapStyle.settlement_icon_radius(settlement, zoom) * 1.2
		var screen: Vector2 = world_root.position + settlement.position * zoom
		for copy in [-1, 0, 1]:
			var distance: float = (screen + Vector2(copy * world_width_px, 0.0)).distance_to(screen_position)
			if distance < reach and distance < best_distance:
				best_distance = distance
				best_id = settlement.id
	return best_id

func select_at(screen_position: Vector2) -> void:
	var place: int = place_at(screen_position)
	if place >= 0:
		apply_hud_action("country_%d" % place)
		return
	var settlement_id: int = settlement_at(screen_position)
	if settlement_id >= 0:
		selected_settlement_id = settlement_id
		selected_region_id = data.settlements[settlement_id].region_id
	else:
		selected_settlement_id = -1
		selected_region_id = data.region_id_at(screen_to_world(screen_position))
	refresh_highlights()

func select_region(region_id: int) -> void:
	selected_settlement_id = -1
	selected_region_id = region_id
	refresh_highlights()

func clear_selection() -> void:
	selected_settlement_id = -1
	selected_region_id = -1
	refresh_highlights()

func refresh_highlights() -> void:
	terrain_layer.set_region_highlight(hovered_region_id, selected_region_id)
	icon_layer.set_highlight(hovered_settlement_id, selected_settlement_id)
	label_layer.set_selected_region(selected_region_id)
	plate.queue_redraw()
	panel.queue_redraw()

# --- Entering regions ------------------------------------------------------

# Every region can be looked at on the regional map. A town may be founded on a kingdom's land, and
# then belongs to it (owner, 2026-12-23), or on land no kingdom holds. Once the player has a town,
# new ones are founded by settlers going out from it, so other regions are only looked at from here.
func get_region_entry_status(region: WorldMapData.Region) -> Dictionary:
	if region == null:
		return {"allowed": false, "button": "Look for a site here", "reason": "", "can_settle": false}
	if region.id == home_region_id and other_regions_locked:
		return {"allowed": true, "button": "Return to region", "reason": "Your people live here.", "can_settle": false}
	if other_regions_locked and home_region_id >= 0:
		var home: WorldMapData.Region = data.get_region(home_region_id)
		return {"allowed": true, "button": "View region", "reason": "Your first town is in %s. When settlers set out from one of your towns, they can go as far as this." % home.name, "can_settle": false}
	if data.is_frozen_region(region):
		return {"allowed": true, "button": "View region", "reason": "Frozen land: too cold for free settlers to found a town.", "can_settle": false}
	var kingdom: WorldMapData.Kingdom = data.get_kingdom(region.owner_kingdom_id)
	if kingdom != null:
		return {"allowed": true, "button": "Look for a site here", "reason": "Held by %s. A town founded here belongs to it and uses its coin, the %s." % [kingdom.name, NationCoin.describe(data.world_seed, kingdom)["one"]], "can_settle": true}
	var reason: String = "Open frontier. Enter to survey founding sites."
	if region.is_contested():
		reason = "Contested frontier: claimed by kingdoms but held by none. Enter to survey founding sites."
	return {"allowed": true, "button": "Look for a site here", "reason": reason, "can_settle": true}

func request_region_entry(region_id: int) -> void:
	var region: WorldMapData.Region = data.get_region(region_id)
	if region == null or not bool(get_region_entry_status(region)["allowed"]):
		return
	region_entry_requested.emit(region_id)

# --- World changes ---------------------------------------------------------

func on_world_data_changed(layer: String) -> void:
	match layer:
		WorldMapData.LAYER_TERRAIN:
			terrain_layer.rebuild_terrain()
			begin_plan()
			river_layer.rebuild()
		WorldMapData.LAYER_POLITICAL:
			terrain_layer.rebuild_political()
			icon_layer.queue_redraw()
			begin_plan()
		WorldMapData.LAYER_SETTLEMENTS:
			terrain_layer.rebuild_development()
			footprint_layer.queue_redraw()
			icon_layer.queue_redraw()
			label_layer.forget()
		WorldMapData.LAYER_ROADS:
			footprint_layer.rebuild_road_angles()
			footprint_layer.queue_redraw()
			road_layer.queue_redraw()
	panel.queue_redraw()
