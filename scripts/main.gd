extends Node2D

# The game menu (save, load, quit) is the app's (scripts/app.gd); this asks for it.
signal menu_requested
# The evening before has been sat through, or left.
signal evening_over
# The story of the realm (RealmTelling), asked for in the game.
signal telling_requested
# The player asked something of a town ("" where the panel answered for itself); the sound listens.
signal action_taken(action: String)
# Once a season, for the app's autosave.
signal autosave_due
# A saved game given in pending_save_state could not be restored.
signal load_failed(message: String)

const TILE_SIZE: int = 12
const MAP_WIDTH: int = 80
const MAP_HEIGHT: int = 50
const MIN_CITY_DISTANCE: int = 24
const RIVER_NEAR_RANGE: int = 5
const CITY_RESOURCE_RANGE: int = 7
const PANEL_MARGIN: int = VisualStyle.PANEL_MARGIN
const PANEL_WIDTH: int = 324
const PANEL_PADDING: int = VisualStyle.SIDEBAR_PADDING
const VIEW_REGION: String = "region"
const VIEW_CITY: String = "city"
const VIEW_WORLD: String = "world"
const CITY_TILE_SIZE: int = 12
const CITY_MAP_WIDTH: int = 64
const CITY_MAP_HEIGHT: int = 44
const TOP_BAR_HEIGHT: int = 42
const CITY_SIDEBAR_MARGIN: int = VisualStyle.PANEL_MARGIN
# The town sidebar is about a quarter of the window, kept between these widths (461 at 1920).
const CITY_SIDEBAR_MIN_WIDTH: float = 320.0
const CITY_SIDEBAR_MAX_WIDTH: float = 520.0
const CITY_SIDEBAR_WINDOW_SHARE: float = 0.24
const BUILDING_HOUSE: String = "house"
const BUILDING_FARM: String = "farm"
const BUILDING_WOODCUTTER: String = "woodcutter"
const BUILDING_TOOLMAKER: String = "toolmaker"
const BUILDING_QUARRY: String = "quarry"
const BUILDING_STONECUTTER: String = "stonecutter"
const BUILDING_BRICKWORKS: String = "brickworks"
const BUILDING_LIME_KILN: String = "lime_kiln"
const BUILDING_MORTAR_YARD: String = "mortar_yard"
const BUILDING_MASON_YARD: String = "mason_yard"
const BUILDING_SCULPTOR: String = "sculptor"
const BUILDING_CARVER: String = "carver"
const BUILDING_TILEWORKS: String = "tileworks"
const BUILDING_PAVER_YARD: String = "paver_yard"
const BUILDING_STOREHOUSE: String = "storehouse"
const WOODCUTTER_TREE_RADIUS: int = 5
const CITY_WALKER_CYCLE_SECONDS: float = 12.0
const FOUNDING_HOUSEHOLD_COUNT: int = EconomyBalance.FOUNDING_FAMILIES
const WORK_PREF_NEUTRAL: String = "neutral"
const WORK_PREF_AGRARIAN: String = "agrarian"
const WORK_PREF_INDUSTRIAL: String = "industrial"
const CITY_TREND_STABLE_THRESHOLD: float = 0.15
# Gameplay neighbourhood on the continuous regional map: about four of the old regional maps.
const NEIGHBOURHOOD_SIZE: Vector2i = Vector2i(160, 100)
# Before founding, the neighbourhood follows the camera once it settles closer than this to
# the neighbourhood's edge, so founding sites are wherever the player looks.
const NEIGHBOURHOOD_MARGIN_TILES: int = 30
const REGION_ENTRY_ZOOM: float = 1.2
# How long the regional camera must rest before the founding neighbourhood follows it.
const NEIGHBOURHOOD_FOLLOW_REST_MSEC: int = 350
# Atlas zoom when the World button opens it from the regional map: the surrounding regions.
const WORLD_BUTTON_ATLAS_ZOOM: float = 1.2

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var tiles: Array = []
var cities: Array[City] = []
var roads: Array[Array] = []
var trade_routes: Array[TradeRoute] = []
var top_bar_action_options: Array[Dictionary] = []
var region_action_options: Array[Dictionary] = []
# The town view's sidebar (TownSidebar): overview, families, planning, community.
var town_sidebar: TownSidebar = null
# Whether a top bar status chip's detail was drawn last frame (redraw when the mouse leaves it).
var top_bar_tooltip_shown: bool = false
var build_menu_options: Array[Dictionary] = []
var hovered_tile: Vector2i = Vector2i(-1, -1)
var hovered_city_index: int = -1
var city_hovered_tile: Vector2i = Vector2i(-1, -1)
var pending_founding_tile: Vector2i = Vector2i(-1, -1)
# The town map for the pending site, generated when the site is picked so the survey shown to the
# player describes exactly the map the town will get; reused at founding.
var pending_site_profile: SettlementSiteProfile = null
var pending_local_map: Array = []
var pending_site_survey: Array[String] = []
# What the pending site's land means for the founders, and how it differs from the last site looked
# at (SiteSurvey assessment; GEO1b). The last site's numbers live only here, never in a save; a site
# surveyed again keeps the comparison it had.
var pending_site_meaning: Array[Dictionary] = []
var last_surveyed_site: Dictionary = {}
var first_sites: FirstSites = FirstSites.new()
var site_compared_with: Dictionary = {}
# The founding compact for the new town (TownCompact preset). Founding from the window starts at
# EconomyBalance.DEFAULT_COMPACT_PRESET (owner, 2026-11-19: no longer chosen at founding; changed in
# town). Founding called directly (tests, sims) with none keeps the pooled store.
var pending_founding_compact: String = ""
# Preparation (FoundingPreparation): the founding seed drawn when a site is chosen, so the families
# shown are the ones who found the town, and the trade chosen for each (household id -> trade).
var pending_founding_seed: int = 0
var pending_founders: Array[Household] = []
var pending_founding_trades: Dictionary = {}
# Families of one of the player's towns choosing where to found another (DaughterTown): {"town": its index, "leader":
# the family's id}. Empty otherwise. Not saved: a game loaded starts with them still at home.
var pending_settlers: Dictionary = {}
# Land beyond the first town's country that those settlers are looking at, and how far their food would take them (tiles).
var far_land: SettlingLand = null
var settlers_reach: float = INF
var current_view: String = VIEW_REGION
var selected_city_index: int = -1
var household_debug_inspector: Control = null
var trade_menu: TradeMenu = TradeMenu.new()
var realm_list: RealmList = RealmList.new()
# The founding's required choices, in a window that opens when the player picks a site.
var founding_dialog: FoundingDialog = FoundingDialog.new()
# What can be staked, under the town map, where the player plans the town.
var build_strip: BuildStrip = BuildStrip.new()
var site_hint: SiteHint = SiteHint.new()
var charter_window: CharterWindow = CharterWindow.new()
var evening_window: EveningWindow = EveningWindow.new()
# A player's first town starts with the evening before (App: until they have seen it once).
var teaches: bool = false
var selected_building_type: String = BUILDING_HOUSE
# Nothing in hand until the player picks a tool: a stray click on the town must not plan a building.
var is_placing_building: bool = false
# First corner of a block being marked for clearing or tilling; (-1, -1) until the first click.
var block_start_tile: Vector2i = Vector2i(-1, -1)
# First end of a road being laid with the road tool; (-1, -1) until the first click.
var road_start_tile: Vector2i = Vector2i(-1, -1)
var is_build_menu_open: bool = false
# The town map's lens (TownLenses), "" for the plain map; the lens key cycles it, Esc clears it.
# A view setting, not saved.
var town_lens: String = ""
var city_walker_time: float = 0.0
var world_calendar: Calendar = Calendar.new()
var simulation_clock: SimulationClock = SimulationClock.new()
# The day under way, a few parts a frame (DayRunner), and the days the clock has passed that are still to be lived.
var day_runner: DayRunner = DayRunner.new()
var days_owed: int = 0
# What a frame gives to the day, and what it gives when the days fall behind; past the most owed, time runs slower instead.
const DAY_MS_A_FRAME: float = 8.0
const DAY_MS_WHEN_BEHIND: float = 28.0
# Enough to make up a month's end in a great realm over the lighter days after it. No more than the speed asks for, so a
# game slowed down to be watched doesn't first rush through what it owed.
const MOST_DAYS_OWED: int = 10
var building_placement: BuildingPlacement = BuildingPlacement.new(CITY_MAP_WIDTH, CITY_MAP_HEIGHT, WOODCUTTER_TREE_RADIUS)
var city_building_overlay: CityBuildingOverlay = CityBuildingOverlay.new(CITY_TILE_SIZE, TOP_BAR_HEIGHT, CITY_MAP_WIDTH, CITY_MAP_HEIGHT)

var city_pressure_debug_panel: Control = null
# The town map draws on its own canvas layer under this node's panels, like the regional map.
var town_map_layer: CanvasLayer = null
var town_map_view: TownMapView = null
# The world atlas draws on its own canvas layer above this node's screen-space drawing.
var world_map_layer: CanvasLayer = null
var world_map_view: WorldMapView = null
var world_map_data: WorldMapData = null
# Each game is played on a newly generated planet. Set world_seed (or pass --world-seed=N
# after "--" on the command line) to replay one; tests that look up places by name set
# use_authored_world for the hand-authored planet.
var world_seed: int = -1
# Towns are founded with the whole game (WholeWorld). Tests of one early system turn it off.
var whole_world: bool = true
# The game pauses itself when a family brings a petition or the season's council sits
# (TownPetitions), so the player never misses a decision; the menu's Your town page turns it off. A setting, not
# part of a save. The count of decisions already seen, -1 until the first day after starting or
# loading (so a loaded game doesn't pause for petitions it already showed).
var auto_pause_decisions: bool = true
var _decisions_seen: int = -1
# What each town had asked by then: {instance id: [claims, cards]}.
var _asked_by_town: Dictionary = {}
var use_authored_world: bool = false
# Which generator makes the planet (WorldMaker). A saved or replayed game keeps the one it began with.
var world_generation: int = WorldMaker.CURRENT
# A saved game (GameState.capture) to restore once the world is built; set before _ready,
# together with world_seed and use_authored_world from the save.
var pending_save_state: Dictionary = {}
# A town's start to play again (GameState.get_replay), set before _ready with world_seed from it.
var pending_replay: Dictionary = {}
# World region the current regional map was generated for; -1 before any region is entered.
var entered_world_region_id: int = -1
# The regional landscape draws on its own canvas layer under this node's panels. Without it
# (scripts that never enter the scene tree) the original tile drawing is used.
var region_map_layer: CanvasLayer = null
var region_map_view: RegionMapView = null
# Tiles where a town may be founded, refreshed when towns change rather than every frame.
var region_founding_sites: Array[Vector2i] = []
# The continuous regional map: the whole planet at regional scale, built on first use. Its
# game rules run on a neighbourhood of it: tiles, cities, and roads are the window of
# region_map_size tiles starting at the global tile neighbourhood_origin. Without it (scripts
# that build a bounded region directly) the window is the whole bounded map.
var regional_terrain: RegionalTerrain = null
var region_map_size: Vector2i = Vector2i(MAP_WIDTH, MAP_HEIGHT)
var neighbourhood_origin: Vector2i = Vector2i.ZERO
# The calendar waits until the regional map has been shown once.
var has_shown_region_map: bool = false
var last_region_in_view_id: int = -1
# The regional terrain is built on a worker thread while the atlas is shown (about a second).
var terrain_build_task: int = -1
var terrain_being_built: RegionalTerrain = null
# Before founding, the neighbourhood is prepared on a worker thread (see request_neighbourhood):
# the task, its result, the next center waiting for it, and the origin last asked for.
var neighbourhood_job: int = -1
var neighbourhood_job_result: Dictionary = {}
var pending_neighbourhood_center: Vector2i = Vector2i(-1, -1)
var requested_neighbourhood_origin: Vector2i = Vector2i(-1, -1)
# Region id per neighbourhood tile (row-major), for the founding rules' kingdom check.
var neighbourhood_regions: PackedInt32Array = PackedInt32Array()
# 1 per neighbourhood tile (row-major) where the ground is frozen; founding refuses it.
var neighbourhood_frozen: PackedByteArray = PackedByteArray()

func get_city_pressure_debug_city() -> City:
	if selected_city_index >= 0 and selected_city_index < cities.size():
		return cities[selected_city_index]
	return null

func _ensure_city_pressure_debug_panel() -> void:
	if city_pressure_debug_panel == null:
		city_pressure_debug_panel = preload("res://scripts/ui/city_pressure_debug_panel.gd").new()
		add_child(city_pressure_debug_panel)
		city_pressure_debug_panel.visible = false
func _ready():
	rng.randomize()
	world_calendar.month_changed.connect(on_calendar_month_changed)
	world_calendar.season_changed.connect(on_calendar_season_changed)
	_ensure_town_sidebar()
	_ensure_household_debug_inspector()
	_ensure_region_map_view()
	_ensure_town_map_view()
	# The game opens on the world atlas; the regional map is generated when a region is entered.
	open_world_map()
	if not pending_save_state.is_empty():
		var error: String = GameState.restore(self, pending_save_state)
		pending_save_state = {}
		if error != "":
			load_failed.emit.call_deferred(error)
		else:
			# What was already asked when it was saved isn't new, and what the first day asks is.
			pause_for_new_decision()
	elif not pending_replay.is_empty():
		start_replay()

# A new game at an earlier town's start (the menu's "Play this start again"): the same world,
# neighbourhood, founding day, site and founding families, so one start can be played more than one
# way. It stops at the founding window, paused; the founding choices are the player's again.
# Until founding, the neighbourhood stays put (a town's chances are drawn from its tile in it) and
# the site keeps its founders. Not saved: a game saved before founding loads as an ordinary one.
func start_replay() -> void:
	# Nothing lives in the world before founding, so only the calendar has to catch up.
	for _day in range(int(pending_replay["founding_days"])):
		world_calendar.advance_day()
	finish_day()
	# Those seasons turned before anyone was here: they mustn't save over the game just left.
	_save_is_due = false
	_ensure_regional_terrain()
	var origin: Vector2i = pending_replay["origin"]
	place_neighbourhood(origin + NEIGHBOURHOOD_SIZE / 2)
	# Entered at its center, which leaves it where it is; the camera then goes to the site.
	enter_regional_map_at(regional_terrain.tile_center_to_world(local_to_global_tile(NEIGHBOURHOOD_SIZE / 2)), REGION_ENTRY_ZOOM, Vector2(-1.0, -1.0))
	var site: Vector2i = pending_replay["tile"]
	region_map_view.focus_on_global_tile(Vector2(local_to_global_tile(site)) + Vector2(0.5, 0.5), REGION_ENTRY_ZOOM)
	simulation_clock.pause()
	if set_pending_founding_tile(site):
		open_founding_dialog()
	queue_redraw()

func is_replay_site(tile_pos: Vector2i) -> bool:
	return not pending_replay.is_empty() and tile_pos == Vector2i(pending_replay["tile"])

func _ensure_region_map_view() -> void:
	if region_map_view != null:
		return
	region_map_layer = CanvasLayer.new()
	region_map_layer.layer = -1
	add_child(region_map_layer)
	region_map_view = RegionMapView.new()
	region_map_view.set_shown(false)
	region_map_layer.add_child(region_map_view)
	region_map_view.map_clicked.connect(on_region_map_clicked)
	region_map_view.zoom_out_past_min.connect(on_region_zoom_out_past_min)

func _ensure_town_map_view() -> void:
	if town_map_view != null:
		return
	town_map_layer = CanvasLayer.new()
	town_map_layer.layer = -1
	add_child(town_map_layer)
	town_map_view = TownMapView.new()
	town_map_view.set_shown(false)
	town_map_layer.add_child(town_map_view)
	town_map_view.map_clicked.connect(on_town_map_clicked)
	town_map_view.quarters_layer.land_source = make_land_beside_town
	city_building_overlay.screen_rect_of_building = func(building: Building) -> Rect2: return town_map_view.tile_rect_to_screen(building.tile, building.size)
	city_building_overlay.screen_rect_of_footprint = func(tile_pos: Vector2i, size: Vector2i) -> Rect2: return town_map_view.tile_rect_to_screen(tile_pos, size)

func _ensure_town_sidebar() -> void:
	if town_sidebar != null:
		return
	town_sidebar = TownSidebar.new()
	town_sidebar.visible = false
	add_child(town_sidebar)

# The town view: the sidebar docked right under the top bar, the town map filling the rest.
func get_city_sidebar_rect() -> Rect2:
	var viewport_size: Vector2 = get_viewport_rect().size
	var width: float = clampf(roundf(viewport_size.x * CITY_SIDEBAR_WINDOW_SHARE), CITY_SIDEBAR_MIN_WIDTH, CITY_SIDEBAR_MAX_WIDTH)
	var x: float = maxf(viewport_size.x - width, 0.0)
	return Rect2(Vector2(x, TOP_BAR_HEIGHT), Vector2(width, maxf(viewport_size.y - TOP_BAR_HEIGHT, 200.0)))

# Keeps the sidebar in step with the town view: its place on screen, the town, what is selected on
# the map, and the tool in hand (the footer says what the tool would do where the cursor is).
func sync_town_sidebar() -> void:
	var shown: bool = current_view == VIEW_CITY and selected_city_index >= 0 and selected_city_index < cities.size()
	if town_sidebar.visible != shown:
		town_sidebar.visible = shown
	if not shown:
		return
	var rect: Rect2 = get_city_sidebar_rect()
	town_sidebar.position = rect.position
	town_sidebar.size = rect.size
	var city: City = cities[selected_city_index]
	var resident: Household = get_inspected_household()
	var footer: Array = []
	if is_placing_building:
		var message: String = get_placement_status_message()
		var tone: String = SidebarPainter.TONE_NEUTRAL
		if is_placement_ok_message(message):
			tone = SidebarPainter.TONE_CAUTION if message.ends_with("(waits for materials)") else SidebarPainter.TONE_GOOD
		elif message != "Move over the city map to place.":
			tone = SidebarPainter.TONE_ALERT
		var cost: Dictionary = building_placement.get_building_cost(selected_building_type)
		var told: String = message.trim_prefix("Valid placement").trim_prefix(": ")
		if told == "" or told.begins_with(" ("):
			told = "It can stand here" + told
		footer = TownSidebar.make_tool_footer(get_building_display_name(selected_building_type), SidebarPlanningPage.cost_text(cost) if not cost.is_empty() else "", told.left(1).to_upper() + told.substr(1), tone)
	elif is_inside_city_map(city_hovered_tile.x, city_hovered_tile.y):
		var stands: String = SidebarMapKey.describe(city, city_hovered_tile)
		footer = [{"kind": "text", "text": stands}] if stands != "" else [{"kind": "status", "label": "Ground", "value": TownSidebar.describe_ground(city, city_hovered_tile), "tone": SidebarPainter.TONE_NEUTRAL}]
	town_sidebar.update({"city": city, "map_household_id": resident.id if resident != null else -1, "tool": selected_building_type, "placing": is_placing_building}, footer)

func show_sidebar_tab(tab: String) -> void:
	town_sidebar.show_tab(tab)
	sync_town_sidebar()

# Selects a family's home on the map (its card opens there and its details in the sidebar).
func select_household(household: Household, focus_camera: bool = false) -> void:
	if selected_city_index < 0 or selected_city_index >= cities.size():
		return
	var city: City = cities[selected_city_index]
	clear_selected_household()
	town_sidebar.focus_household(household.id)
	var home: int = household.residence_building_id
	if home < 0 or home >= city.buildings.size() or not city.buildings[home].is_house():
		return
	is_placing_building = false
	city_building_overlay.inspected_building_index = home
	city_building_overlay.selected_house_building_index = home
	if focus_camera and town_map_view != null:
		var building: Building = city.buildings[home]
		town_map_view.focus_on((Vector2(building.tile) + Vector2(building.size) * 0.5) * TownMapStyle.TILE, maxf(town_map_view.zoom, 3.0))

# Turns the map to where a family lives or works, its tent in the camp included; the zoom stays unless it is far out.
func look_at_family(household: Household, what: String) -> void:
	var city: City = cities[selected_city_index]
	var place: Vector2
	if what == "work":
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding == null:
			return
		place = TownMapStyle.tile_rect(holding.tile, holding.size).get_center()
	else:
		place = town_map_view.overlay_layer.household_home(city, household.id, household.residence_building_id)
	town_map_view.focus_on(place, maxf(town_map_view.zoom, 3.0))

func get_town_map_screen_rect() -> Rect2:
	var viewport_size: Vector2 = get_viewport_rect().size
	var right: float = get_city_sidebar_rect().position.x - CITY_SIDEBAR_MARGIN * 0.5
	return Rect2(Vector2(0.0, TOP_BAR_HEIGHT), Vector2(maxf(right, 100.0), maxf(viewport_size.y - TOP_BAR_HEIGHT, 100.0)))

# Panels drawn over the town map: the top bar, the sidebar, the build menu, and the selected
# building's card.
func is_over_city_panels(mouse_pos: Vector2) -> bool:
	if mouse_pos.y < TOP_BAR_HEIGHT or is_inside_city_sidebar(mouse_pos):
		return true
	if is_build_menu_open and get_build_menu_rect().has_point(mouse_pos):
		return true
	if build_strip.has_point(mouse_pos):
		return true
	return city_building_overlay.overlay_rect.has_point(mouse_pos)

# Mouse events belong to the town map when they are over it, or when it is mid-drag.
func is_town_map_input(mouse_pos: Vector2) -> bool:
	if town_map_view == null:
		return false
	return town_map_view.press_button != MOUSE_BUTTON_NONE or not is_over_city_panels(mouse_pos)

# A click on the town map (released without dragging): select a building, or place one.
func on_town_map_clicked(mouse_pos: Vector2, shift_pressed: bool) -> void:
	update_city_hovered_tile(mouse_pos)
	if not is_placing_building and build_strip.is_shown(get_town_shown()) and build_strip.click_map(get_town_shown(), city_hovered_tile):
		clear_selected_household()
	elif is_placing_home_on_plot(city_hovered_tile):
		try_place_selected_building()
	elif city_hovered_tile.x < 0 and town_map_view.quarters_layer.quarter_at(town_map_view.screen_to_map(mouse_pos)) > 0:
		show_sidebar_tab(TownSidebar.TAB_COMMUNITY)
	elif not try_handle_building_click_at_tile(city_hovered_tile, shift_pressed):
		if city_building_overlay.has_selection():
			clear_selected_household()
		elif is_placing_building and not shift_pressed:
			try_place_selected_building()
	queue_redraw()

# The town on the town view, null when there is none.
func get_town_shown() -> City:
	return cities[selected_city_index] if current_view == VIEW_CITY and selected_city_index >= 0 and selected_city_index < cities.size() else null

# The ties of the family whose page is open, or of the one a house is held for with those it would live beside.
func get_bonds_to_draw(city: City) -> Array:
	if not FamilyFavours.is_on(city):
		return []
	var resident: Household = build_strip.get_meant_for(city)
	if resident != null:
		return FamilyBonds.get_beside_lines(city, resident, build_strip.get_corner(city, city_hovered_tile)) if city_hovered_tile.x >= 0 else []
	if town_sidebar == null or not town_sidebar.visible or town_sidebar.tab != TownSidebar.TAB_FAMILIES:
		return []
	var opened: Household = city.get_household_by_id(town_sidebar.focused_household_id)
	return FamilyBonds.get_lines(city, opened) if opened != null else []

# Keeps the town map's overlays in step with the town view's state.
func sync_town_map_view() -> void:
	if town_map_view == null or selected_city_index < 0 or selected_city_index >= cities.size():
		return
	var city: City = cities[selected_city_index]
	town_map_view.set_city(city)
	town_map_view.hovered_tile = city_hovered_tile
	town_map_view.preview_type = selected_building_type if is_placing_building else ""
	town_map_view.preview_size = get_building_size(selected_building_type)
	town_map_view.preview_valid = is_placing_building and is_inside_city_map(city_hovered_tile.x, city_hovered_tile.y) and is_valid_building_placement(selected_city_index, selected_building_type, city_hovered_tile)
	if not is_placing_building and build_strip.kind != "" and build_strip.is_shown(city):
		# Over a stake of the player's own the click pulls it up, so nothing is offered there.
		town_map_view.preview_type = build_strip.get_preview_type() if FounderBuilds.is_on(city) or FoundingStakes.get_at(city, city_hovered_tile).is_empty() else ""
		town_map_view.preview_size = city.construction.get_size(town_map_view.preview_type)
		town_map_view.hovered_tile = build_strip.get_corner(city, city_hovered_tile)
		town_map_view.preview_valid = is_inside_city_map(city_hovered_tile.x, city_hovered_tile.y) and (build_strip.is_marking_land() or FoundingStakes.check(city, build_strip.kind, town_map_view.hovered_tile)["is_valid"] == true)
	town_map_view.walked_routes = build_strip.get_walked(city, city_hovered_tile, day_runner.is_idle())
	if day_runner.is_idle():
		town_map_view.bonds = get_bonds_to_draw(city)
	town_map_view.legend_lift = build_strip.get_height(city) + 10.0 if build_strip.is_shown(city) or build_strip.is_listening(city) else 0.0
	town_map_view.block_preview = get_block_preview(city)
	town_map_view.road_preview = get_road_preview(city)
	town_map_view.inspected_index = city_building_overlay.inspected_building_index
	town_map_view.inspected_project_id = city_building_overlay.inspected_project_id
	town_map_view.inspected_plot_id = city_building_overlay.inspected_plot_id
	town_map_view.selected_house_index = city_building_overlay.selected_house_building_index
	var links: Array[int] = []
	if city_building_overlay.inspected_building_index >= 0:
		links = HouseholdHomeWorkLinkHelper.get_related_building_indices(city, city_building_overlay.inspected_building_index)
	town_map_view.linked_indices = links
	town_map_view.walker_time = city_walker_time
	town_map_view.walker_cycle_seconds = CITY_WALKER_CYCLE_SECONDS
	town_map_view.set_lens(get_shown_town_lens())

# The lens on the map: the player's (the lens key), or while a commission's area button is pointed at
# on the Planning page, that area (TownCommissions.get_lens).
func get_shown_town_lens() -> String:
	if town_sidebar != null and town_sidebar.visible:
		var hovered: Dictionary = town_sidebar.get_hovered_action()
		if hovered.has("lens"):
			return str(hovered["lens"])
	if build_strip.get_lens() != "" and build_strip.is_shown(get_town_shown()):
		return build_strip.get_lens()
	return town_lens

# Called after towns or roads change (founding, growth, building in the town view).
func notify_region_map_changed() -> void:
	# On the continuous map the founding sites change only when the neighbourhood moves or a
	# town is founded; rescanning 16,000 tiles on every monthly redraw would stall the frame.
	if has_player_city() or not is_continuous_region_map():
		refresh_founding_sites()
	if region_map_view != null:
		region_map_view.notify_changed(RegionMapView.LAYER_DEVELOPMENT, cities, roads)

func refresh_founding_sites() -> void:
	region_founding_sites.clear()
	if not is_choosing_site() or tiles.is_empty():
		return
	if is_continuous_region_map():
		var town_tiles: PackedVector2Array = PackedVector2Array()
		for city: City in cities:
			town_tiles.append(city.tile)
		region_founding_sites = scan_founding_sites(tiles, town_tiles, neighbourhood_frozen, region_map_size)
		if not pending_settlers.is_empty():
			var home: City = cities[int(pending_settlers["town"])]
			settlers_reach = DaughterTown.get_reach(home, home.get_household_by_id(int(pending_settlers["leader"])))
			if far_land != null:
				region_founding_sites.append_array(far_land.open_ground.filter(func(site: Vector2i) -> bool: return not is_inside_map(site.x, site.y) and not SettlingLand.is_near(site, town_tiles, MIN_CITY_DISTANCE)))
			region_founding_sites = region_founding_sites.filter(func(site: Vector2i) -> bool: return not is_beyond_settlers(site) and not is_too_far_for_settlers(site))
		return
	for y in range(region_map_size.y):
		for x in range(region_map_size.x):
			if is_valid_founding_tile(Vector2i(x, y)):
				region_founding_sites.append(Vector2i(x, y))

# Panels drawn over the regional map: the top bar, the inspector, and the trade menu.
func get_region_inspector_rect() -> Rect2:
	var viewport_size: Vector2 = get_viewport_rect().size
	var x: float = maxf(viewport_size.x - PANEL_WIDTH - PANEL_MARGIN, PANEL_MARGIN)
	return Rect2(Vector2(x, TOP_BAR_HEIGHT), Vector2(PANEL_WIDTH, maxf(viewport_size.y - TOP_BAR_HEIGHT - PANEL_MARGIN, 200.0)))

func get_region_map_screen_rect() -> Rect2:
	var viewport_size: Vector2 = get_viewport_rect().size
	var right: float = get_region_inspector_rect().position.x - PANEL_MARGIN * 0.5
	return Rect2(Vector2(0.0, TOP_BAR_HEIGHT), Vector2(maxf(right, 100.0), maxf(viewport_size.y - TOP_BAR_HEIGHT, 100.0)))

func is_over_region_panels(mouse_pos: Vector2) -> bool:
	# The founding window is modal: the map takes no input while it is open.
	if founding_dialog.is_open():
		return true
	if mouse_pos.y < TOP_BAR_HEIGHT or get_region_inspector_rect().has_point(mouse_pos):
		return true
	return trade_menu.is_open() and trade_menu.menu_rect.has_point(mouse_pos)

# Screen position to regional-map position (map units, TILE_SIZE per tile).
func region_screen_to_map(mouse_pos: Vector2) -> Vector2:
	if region_map_view == null:
		return mouse_pos
	return region_map_view.screen_to_map(mouse_pos)

func region_map_to_screen(map_pos: Vector2) -> Vector2:
	if region_map_view == null:
		return map_pos
	return region_map_view.map_to_screen(map_pos)

# Mouse events belong to the landscape when they are over it, or when it is mid-drag.
func is_region_map_input(mouse_pos: Vector2) -> bool:
	if region_map_view == null:
		return false
	return region_map_view.press_button != MOUSE_BUTTON_NONE or not is_over_region_panels(mouse_pos)

func on_region_map_clicked(mouse_pos: Vector2) -> void:
	if trade_menu.is_open():
		try_handle_trade_city_click(mouse_pos)
	elif not try_open_city_at_position(mouse_pos):
		# A numbered marker stands for its place, wherever on the marker the click lands.
		var marker: int = region_map_view.get_flag_at(mouse_pos) if region_map_view != null and is_choosing_site() else -1
		if marker >= 0 and marker < first_sites.found.size():
			apply_region_action({"action": "choose_good_place", "tile": first_sites.found[marker]["tile"]})
		else:
			try_select_founding_tile_at_position(mouse_pos)
	queue_redraw()

# Which of the recommended places the pointer is on: its entry in the panel, its marker, or the land beside it. -1: none.
func get_place_pointed_at() -> int:
	var pointer: Vector2 = get_pointer()
	for option_data: Dictionary in region_action_options:
		if option_data["action"] == "choose_good_place" and (option_data["rect"] as Rect2).has_point(pointer):
			return int(option_data["place"])
	if region_map_view == null or is_over_region_panels(pointer):
		return -1
	var marker: int = region_map_view.get_flag_at(pointer)
	if marker >= 0:
		return marker
	for index: int in range(first_sites.found.size()):
		if Vector2(first_sites.found[index]["tile"] - hovered_tile).length() <= 1.5:
			return index
	return -1

# Keeps the landscape's overlays in step with the founding state.
func sync_region_map_view() -> void:
	if region_map_view == null:
		return
	var choosing_site: bool = is_choosing_site()
	region_map_view.set_founding_state(choosing_site, region_founding_sites, pending_founding_tile, MIN_CITY_DISTANCE, CITY_RESOURCE_RANGE)
	region_map_view.set_highlighted_site(get_place_pointed_at())
	region_map_view.set_selected_city(selected_city_index)
	region_map_view.set_hover(hovered_tile, choosing_site and is_valid_founding_tile(hovered_tile), hovered_city_index)

func _ensure_world_map_view() -> void:
	if world_map_view != null:
		return
	if use_authored_world:
		world_map_data = FixedWorldDefinition.build()
	else:
		if not pending_save_state.is_empty() or not pending_replay.is_empty():
			world_generation = WorldMaker.generation_of(pending_replay if pending_save_state.is_empty() else pending_save_state)
		world_map_data = WorldMaker.build(resolve_world_seed(), world_generation)
		print("World seed: ", world_map_data.world_seed)
	# A new world's sites are never compared with another world's.
	last_surveyed_site = {}
	site_compared_with = {}
	world_map_layer = CanvasLayer.new()
	world_map_layer.layer = 1
	add_child(world_map_layer)
	world_map_view = WorldMapView.new()
	world_map_layer.add_child(world_map_view)
	world_map_view.setup(world_map_data)
	world_map_view.region_entry_requested.connect(on_world_region_entry_requested)
	world_map_view.zoom_in_past_max.connect(on_world_zoom_in_past_max)
	world_map_view.return_requested.connect(close_world_map)
	world_map_view.visit_requested.connect(visit_town)
	world_map_view.menu_requested.connect(menu_requested.emit)
	# Ready the regional terrain in the background, so zooming into the world never waits for it.
	terrain_being_built = null
	var world: WorldMapData = world_map_data
	terrain_build_task = WorkerThreadPool.add_task(func() -> void: terrain_being_built = RegionalTerrain.new(world), false, "Regional terrain")

func resolve_world_seed() -> int:
	if world_seed >= 0:
		return world_seed
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--world-seed=") and arg.trim_prefix("--world-seed=").is_valid_int():
			world_seed = int(arg.trim_prefix("--world-seed="))
			return world_seed
	var seed_source: RandomNumberGenerator = RandomNumberGenerator.new()
	seed_source.randomize()
	world_seed = seed_source.randi_range(1, 999999)
	return world_seed

func _exit_tree() -> void:
	if neighbourhood_job >= 0:
		WorkerThreadPool.wait_for_task_completion(neighbourhood_job)
		neighbourhood_job = -1
	if terrain_build_task >= 0:
		WorkerThreadPool.wait_for_task_completion(terrain_build_task)
		terrain_build_task = -1
	if regional_terrain != null:
		regional_terrain.wait_for_tasks()

func open_world_map() -> void:
	_ensure_world_map_view()
	var coming_from_region: bool = current_view == VIEW_REGION and is_continuous_region_map()
	current_view = VIEW_WORLD
	hovered_tile = Vector2i(-1, -1)
	hovered_city_index = -1
	trade_menu.close()
	if household_debug_inspector != null:
		household_debug_inspector.visible = false
	if city_pressure_debug_panel != null:
		city_pressure_debug_panel.visible = false
	# Once a town stands, new ones are founded by settlers from it; other regions are only looked at.
	world_map_view.set_home_region(entered_world_region_id, has_player_city())
	world_map_view.set_own_towns(get_own_towns_on_world_map())
	world_map_layer.visible = true
	world_map_view.set_active(true)
	if coming_from_region and region_map_view != null:
		# The atlas opens over the place the regional map was showing.
		var world_position: Vector2 = region_map_view.screen_to_world(region_map_view.screen_rect.get_center())
		world_map_view.focus_on(world_position, WORLD_BUTTON_ATLAS_ZOOM)
		world_map_view.select_region(world_map_data.region_id_at(world_position))
	elif entered_world_region_id >= 0:
		world_map_view.select_region(entered_world_region_id)
	queue_redraw()

# The player's towns for the world map (WorldRealmLayer.set_towns).
func get_own_towns_on_world_map() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if regional_terrain == null:
		return entries
	for city: City in get_player_towns():
		entries.append({"name": city.name, "position": regional_terrain.tile_center_to_world(local_to_global_tile(Vector2i(city.tile))),
			"people": TownQuarters.get_town_people(city), "seat": entries.is_empty()})
	return entries

func close_world_map() -> void:
	if not has_shown_region_map:
		return
	world_map_layer.visible = false
	world_map_view.set_active(false)
	current_view = VIEW_REGION
	queue_redraw()

# Entering a region looks at its main settlement. Before founding, the founding
# neighbourhood moves there; after, the home town stays where it is and the region is only viewed.
func on_world_region_entry_requested(region_id: int) -> void:
	var region: WorldMapData.Region = world_map_data.get_region(region_id)
	if region == null:
		return
	_ensure_regional_terrain()
	var focus: Vector2 = regional_terrain.region_focus(region)
	var player_index: int = get_player_city_index()
	if player_index < 0 and region.has_river:
		focus = get_river_in(region_id, focus)
	if player_index >= 0 and region_id == entered_world_region_id:
		focus = regional_terrain.tile_center_to_world(local_to_global_tile(Vector2i(cities[player_index].tile)))
	enter_regional_map_at(focus, REGION_ENTRY_ZOOM, Vector2(-1.0, -1.0))
	print("Entered world region: ", region.name, " (", region.climate, "; ", region.landscape, ")")

# Where a river runs through a region, nearest to a point: settlers look for water first, and a country told of as having a
# river should open on it.
func get_river_in(region_id: int, near: Vector2) -> Vector2:
	var best: Vector2 = near
	var least: float = INF
	for river: WorldMapData.River in world_map_data.rivers:
		for point: Vector2 in river.points:
			var distance: float = point.distance_squared_to(near)
			if distance < least and world_map_data.region_id_at(point) == region_id:
				least = distance
				best = point
	return best

# Zooming into the atlas past its closest view lands on the regional map at the same
# place and scale, and the zoom carries on there. Open water has no regional map, so the
# atlas stays.
func on_world_zoom_in_past_max(world_position: Vector2, screen_position: Vector2, remaining_factor: float) -> void:
	if not world_map_data.is_land_at(world_position):
		return
	enter_regional_map_at(world_position, RegionMapView.HANDOFF_ZOOM, screen_position)
	if region_map_view != null:
		region_map_view.continue_zoom(remaining_factor, screen_position)

# Zooming out of the regional map past its widest view lands on the atlas at the same place
# and scale, keeping the point under the cursor where it was, and the zoom carries on there.
func on_region_zoom_out_past_min(screen_position: Vector2, remaining_factor: float) -> void:
	var world_position: Vector2 = region_map_view.screen_to_world(screen_position)
	open_world_map()
	var atlas_zoom: float = WorldMapStyle.MAX_ZOOM
	var atlas_center: Vector2 = world_position - (screen_position - world_map_view.map_screen_rect().get_center()) / atlas_zoom
	world_map_view.focus_on(atlas_center, atlas_zoom)
	world_map_view.select_region(world_map_data.region_id_at(world_position))
	world_map_view.zoom_toward(remaining_factor, screen_position)

# Shows the regional map with world_position under screen_position (the view's middle when
# screen_position is negative).
func enter_regional_map_at(world_position: Vector2, zoom: float, screen_position: Vector2) -> void:
	_ensure_regional_terrain()
	var tile: Vector2i = regional_terrain.wrap_tile(regional_terrain.world_to_tile_index(world_position))
	if not has_player_city():
		request_neighbourhood(tile)
	has_shown_region_map = true
	close_world_map()
	if region_map_view != null:
		region_map_view.set_screen_rect(get_region_map_screen_rect())
		var anchor: Vector2 = screen_position if screen_position.x >= 0.0 else region_map_view.screen_rect.get_center()
		var center_tile: Vector2 = regional_terrain.world_to_tile(world_position) - (anchor - region_map_view.screen_rect.get_center()) / (zoom * RegionMapStyle.TILE)
		region_map_view.focus_on_global_tile(center_tile, zoom)

func _ensure_regional_terrain() -> void:
	if regional_terrain != null:
		return
	_ensure_world_map_view()
	if terrain_build_task >= 0:
		WorkerThreadPool.wait_for_task_completion(terrain_build_task)
		terrain_build_task = -1
	regional_terrain = terrain_being_built if terrain_being_built != null else RegionalTerrain.new(world_map_data)
	terrain_being_built = null
	if region_map_view != null:
		region_map_view.set_terrain(regional_terrain)

func is_continuous_region_map() -> bool:
	return regional_terrain != null

func local_to_global_tile(tile: Vector2i) -> Vector2i:
	if regional_terrain == null:
		return tile
	return Vector2i(regional_terrain.wrap_tile_x(neighbourhood_origin.x + tile.x), neighbourhood_origin.y + tile.y)

func global_to_local_tile(tile: Vector2i) -> Vector2i:
	var dx: int = posmod(tile.x - neighbourhood_origin.x, regional_terrain.size_tiles.x)
	if dx > regional_terrain.size_tiles.x / 2:
		dx -= regional_terrain.size_tiles.x
	return Vector2i(dx, tile.y - neighbourhood_origin.y)

# The neighbourhood's origin when centered on a global tile, kept off the poles.
func neighbourhood_origin_around(center: Vector2i) -> Vector2i:
	return neighbourhood_origin_for(regional_terrain, center)

static func neighbourhood_origin_for(terrain: RegionalTerrain, center: Vector2i) -> Vector2i:
	var y: int = clampi(center.y - NEIGHBOURHOOD_SIZE.y / 2, 0, terrain.size_tiles.y - NEIGHBOURHOOD_SIZE.y)
	return Vector2i(terrain.wrap_tile_x(center.x - NEIGHBOURHOOD_SIZE.x / 2), y)

# Before founding: moves the neighbourhood to a global tile. It is prepared on a worker
# thread (tiles, regions, settlements, founding sites) and applied when ready, so moving it
# never stalls the game; a newer request replaces one still waiting.
func request_neighbourhood(center: Vector2i) -> void:
	if not tiles.is_empty() and neighbourhood_origin_around(center) == neighbourhood_origin and neighbourhood_job < 0:
		# Already in place (returning to the same spot): rebuilding it would only redraw its land.
		pending_neighbourhood_center = Vector2i(-1, -1)
		return
	pending_neighbourhood_center = center
	start_neighbourhood_job()

func is_neighbourhood_pending() -> bool:
	return pending_neighbourhood_center.x >= 0 or neighbourhood_job >= 0

func start_neighbourhood_job() -> void:
	if neighbourhood_job >= 0 or pending_neighbourhood_center.x < 0:
		return
	var terrain: RegionalTerrain = regional_terrain
	var world: WorldMapData = world_map_data
	var center: Vector2i = pending_neighbourhood_center
	pending_neighbourhood_center = Vector2i(-1, -1)
	neighbourhood_job_result = {}
	neighbourhood_job = WorkerThreadPool.add_task(func() -> void: neighbourhood_job_result = prepare_neighbourhood(terrain, world, center), false, "Neighbourhood")

# Applies a finished neighbourhood job, then starts the next one if the camera moved on.
func finish_neighbourhood_job() -> void:
	if neighbourhood_job >= 0 and WorkerThreadPool.is_task_completed(neighbourhood_job):
		WorkerThreadPool.wait_for_task_completion(neighbourhood_job)
		apply_finished_neighbourhood_job()

func wait_for_neighbourhood_job() -> void:
	while neighbourhood_job >= 0:
		WorkerThreadPool.wait_for_task_completion(neighbourhood_job)
		apply_finished_neighbourhood_job()

# The job's task has been waited for (which releases its id).
func apply_finished_neighbourhood_job() -> void:
	neighbourhood_job = -1
	if not has_player_city() and pending_neighbourhood_center.x < 0:
		apply_neighbourhood(neighbourhood_job_result)
		queue_redraw()
	elif not pending_settlers.is_empty() and pending_neighbourhood_center.x < 0:
		open_far_land(neighbourhood_job_result)
	neighbourhood_job_result = {}
	if not is_choosing_site():
		pending_neighbourhood_center = Vector2i(-1, -1)
	start_neighbourhood_job()

# Everything about a neighbourhood that is pure data, so it can be prepared off the main
# thread: its tiles, the region of each, the world's settlements in it (local tiles), and
# the tiles where a town may be founded.
static func prepare_neighbourhood(terrain: RegionalTerrain, world: WorldMapData, center: Vector2i) -> Dictionary:
	var origin: Vector2i = neighbourhood_origin_for(terrain, center)
	var window_tiles: Array = terrain.extract_window(origin, NEIGHBOURHOOD_SIZE)
	var regions: PackedInt32Array = terrain.region_ids_in_window(origin, NEIGHBOURHOOD_SIZE)
	var frozen: PackedByteArray = terrain.frozen_in_window(origin, NEIGHBOURHOOD_SIZE)
	var settlements: Array = []
	var town_tiles: PackedVector2Array = PackedVector2Array()
	for pair: Array in terrain.settlements_in_window(origin, NEIGHBOURHOOD_SIZE):
		var local: Vector2i = (pair[1] as Vector2i) - origin
		settlements.append([(pair[0] as WorldMapData.Settlement).name, local])
		town_tiles.append(Vector2(local))
	return {
		"center": center,
		"origin": origin,
		"tiles": window_tiles,
		"regions": regions,
		"frozen": frozen,
		"settlements": settlements,
		"sites": scan_founding_sites(window_tiles, town_tiles, frozen, NEIGHBOURHOOD_SIZE),
		"region_id": world.region_id_at(terrain.tile_center_to_world(center)),
	}

# Tiles where a town may be founded: the founding rules, and the ground is not frozen. Land a kingdom
# holds is open too: the town belongs to it (NationCoin).
static func scan_founding_sites(window_tiles: Array, town_tiles: PackedVector2Array, frozen: PackedByteArray, size: Vector2i) -> Array[Vector2i]:
	var sites: Array[Vector2i] = []
	for y in range(size.y):
		for x in range(size.x):
			if not FoundingSiteHelper.is_valid_founding_site(window_tiles, town_tiles, Vector2i(x, y), MIN_CITY_DISTANCE):
				continue
			if frozen.size() == size.x * size.y and frozen[y * size.x + x] != 0:
				continue
			sites.append(Vector2i(x, y))
	return sites

# Before founding: makes a prepared neighbourhood the one the game's rules run on, with the
# world's settlements in it as neutral towns. A chosen site inside the new window is kept.
func apply_neighbourhood(data: Dictionary) -> void:
	var kept_site: Vector2i = local_to_global_tile(pending_founding_tile) if has_pending_founding_tile() else Vector2i(-1, -1)
	neighbourhood_origin = data["origin"]
	# Moving elsewhere leaves a replayed start (start_replay).
	if not pending_replay.is_empty() and neighbourhood_origin != Vector2i(pending_replay["origin"]):
		pending_replay = {}
	region_map_size = NEIGHBOURHOOD_SIZE
	tiles = data["tiles"]
	neighbourhood_regions = data["regions"]
	neighbourhood_frozen = data["frozen"]
	var neighbourhood_cities: Array[City] = []
	for entry: Array in data["settlements"]:
		var town: City = City.new(entry[0], Vector2(entry[1] as Vector2i), City.ROLE_NEUTRAL)
		if is_continuous_region_map():
			town.global_site = local_to_global_tile(entry[1] as Vector2i)
		# Neutral towns are never opened, so they get a site profile but no town map.
		town.site_profile = SettlementSiteProfile.analyze(town.tile, tiles, CITY_RESOURCE_RANGE)
		neighbourhood_cities.append(town)
	cities = neighbourhood_cities
	roads = []
	clear_pending_founding_tile()
	trade_routes.clear()
	trade_menu.close()
	selected_city_index = -1
	region_founding_sites = data["sites"]
	entered_world_region_id = data["region_id"]
	if region_map_view != null:
		region_map_view.set_neighbourhood(tiles, cities, roads, neighbourhood_origin)
	if kept_site.x >= 0:
		var local_site: Vector2i = global_to_local_tile(kept_site)
		if is_inside_map(local_site.x, local_site.y):
			set_pending_founding_tile(local_site)

# The neighbourhood around a global tile, at once (a click beyond the current one).
func place_neighbourhood(center: Vector2i) -> void:
	pending_neighbourhood_center = Vector2i(-1, -1)
	wait_for_neighbourhood_job()
	apply_neighbourhood(prepare_neighbourhood(regional_terrain, world_map_data, center))

# Settlers look beyond the first town's country: the land round a global tile, at once.
func look_farther(center: Vector2i) -> void:
	if pending_settlers.is_empty() or not is_continuous_region_map():
		return
	pending_neighbourhood_center = Vector2i(-1, -1)
	wait_for_neighbourhood_job()
	open_far_land(prepare_neighbourhood(regional_terrain, world_map_data, center))

func open_far_land(data: Dictionary) -> void:
	far_land = SettlingLand.from_window(data, global_to_local_tile(data["origin"]), CITY_RESOURCE_RANGE)
	if region_map_view != null:
		region_map_view.set_settling_land(far_land.get_rect())
	if has_pending_founding_tile() and not is_known_land(pending_founding_tile):
		clear_pending_founding_tile()
	refresh_founding_sites()
	queue_redraw()

func close_far_land() -> void:
	far_land = null
	requested_neighbourhood_origin = Vector2i(-1, -1)
	if region_map_view != null:
		region_map_view.set_settling_land(Rect2i())

# On the first town's country, or on the land settlers are looking at.
func is_known_land(tile_pos: Vector2i) -> bool:
	return is_inside_map(tile_pos.x, tile_pos.y) or is_far_land(tile_pos)

func is_far_land(tile_pos: Vector2i) -> bool:
	return far_land != null and tile_pos != Vector2i(-1, -1) and not is_inside_map(tile_pos.x, tile_pos.y) and far_land.has(tile_pos)

func get_land_tile(tile_pos: Vector2i) -> Dictionary:
	return far_land.get_tile(tile_pos) if is_far_land(tile_pos) else tiles[tile_pos.y][tile_pos.x] as Dictionary

func read_site(tile_pos: Vector2i) -> SettlementSiteProfile:
	return far_land.read_site(tile_pos, CITY_RESOURCE_RANGE) if is_far_land(tile_pos) else SettlementSiteProfile.analyze(Vector2(tile_pos), tiles, CITY_RESOURCE_RANGE)

# Before founding, the neighbourhood follows the camera once it comes to rest near the
# neighbourhood's edge. While settlers wait, the land they look at does.
func follow_camera_with_neighbourhood() -> void:
	if not is_continuous_region_map() or not is_choosing_site() or region_map_view == null or not pending_replay.is_empty():
		return
	if not region_map_view.is_camera_resting(NEIGHBOURHOOD_FOLLOW_REST_MSEC):
		return
	var center: Vector2i = Vector2i(region_map_view.camera_global_tile().floor())
	var local: Vector2i = global_to_local_tile(center)
	var margin: int = NEIGHBOURHOOD_MARGIN_TILES
	if local.x >= margin and local.y >= margin and local.x < region_map_size.x - margin and local.y < region_map_size.y - margin:
		return
	if has_player_city() and far_land != null and far_land.has(local, margin):
		return
	var origin: Vector2i = neighbourhood_origin_around(center)
	if origin == neighbourhood_origin or origin == requested_neighbourhood_origin:
		return
	requested_neighbourhood_origin = origin
	request_neighbourhood(center)

# Frozen ground refuses founding; only the continuous map knows the climate.
func is_frozen_tile(tile_pos: Vector2i) -> bool:
	if not is_inside_map(tile_pos.x, tile_pos.y) or neighbourhood_frozen.size() != region_map_size.x * region_map_size.y:
		return false
	return neighbourhood_frozen[tile_pos.y * region_map_size.x + tile_pos.x] != 0

# The kingdom that holds a tile's land, which a town founded there belongs to; null where none does.
func get_kingdom_holding_tile(tile_pos: Vector2i) -> WorldMapData.Kingdom:
	if regional_terrain == null:
		return null
	var region_id: int = -1
	if is_inside_map(tile_pos.x, tile_pos.y) and neighbourhood_regions.size() == region_map_size.x * region_map_size.y:
		region_id = neighbourhood_regions[tile_pos.y * region_map_size.x + tile_pos.x]
	else:
		region_id = regional_terrain.region_id_at_tile(local_to_global_tile(tile_pos))
	var region: WorldMapData.Region = world_map_data.get_region(region_id)
	if region == null:
		return null
	return world_map_data.get_kingdom(region.owner_kingdom_id)

# The world region the regional map is showing: the one under the camera.
func get_region_in_view() -> WorldMapData.Region:
	if regional_terrain == null or region_map_view == null:
		return world_map_data.get_region(entered_world_region_id) if world_map_data != null else null
	return world_map_data.get_region(regional_terrain.region_vote_at(region_map_view.camera_global_tile() * RegionalTerrain.TILE_WORLD_UNITS))

func _process(_delta: float):
	if region_map_view != null:
		region_map_view.set_shown(current_view == VIEW_REGION)
		region_map_view.set_screen_rect(get_region_map_screen_rect())
	if town_map_view != null:
		town_map_view.set_shown(current_view == VIEW_CITY)
		town_map_view.set_screen_rect(get_town_map_screen_rect())
	# Between days only: half a day's figures would flicker, and nothing on screen may look into a day under way.
	if town_sidebar != null and day_runner.is_idle():
		FocusedAppeal.in_passing = not simulation_clock.is_paused
		sync_town_sidebar()
		FocusedAppeal.in_passing = false
	if terrain_build_task >= 0 and WorkerThreadPool.is_task_completed(terrain_build_task):
		# The terrain finished building in the background: ready the regional view now, while the
		# atlas is shown, rather than on the first zoom into it.
		_ensure_regional_terrain()
	if current_view == VIEW_WORLD and not has_shown_region_map:
		# Nothing lives in the world simulation yet, so the calendar waits for the first region.
		return
	finish_neighbourhood_job()
	if current_view == VIEW_REGION:
		follow_camera_with_neighbourhood()
		# The title and inspector describe the region in view, which changes as the camera pans.
		var region_in_view: WorldMapData.Region = get_region_in_view() if world_map_data != null else null
		var region_in_view_id: int = region_in_view.id if region_in_view != null else -1
		if region_in_view_id != last_region_in_view_id:
			last_region_in_view_id = region_in_view_id
			queue_redraw()

	if not simulation_clock.is_paused:
		# At ten times the speed people hurry, but can still be followed by eye.
		city_walker_time += _delta * sqrt(maxf(1.0, simulation_clock.get_speed_multiplier()))
		if city_walker_time >= CITY_WALKER_CYCLE_SECONDS:
			city_walker_time = fmod(city_walker_time, CITY_WALKER_CYCLE_SECONDS)

	# No day passes before there is a town to live it: a player reading the map lost the best of the first spring.
	# The founding years go by more slowly where the player plans the town (WhoPlans).
	simulation_clock.day_seconds_at_1x = WhoPlans.get_day_seconds(get_town_in_hand())
	var days_passed: int = simulation_clock.advance_realtime(_delta)
	if has_player_city():
		days_owed = mini(days_owed + days_passed, clampi(roundi(simulation_clock.get_speed_multiplier()), 1, MOST_DAYS_OWED))
	if simulation_clock.is_paused and day_runner.is_idle():
		days_owed = 0
	var began: int = Time.get_ticks_usec()
	live_days(DAY_MS_WHEN_BEHIND if days_owed > 1 else DAY_MS_A_FRAME)
	if DayRunner.watching:
		DayRunner.watch("main.live_days", Time.get_ticks_usec() - began)
	# A frame that has done a day's heavy step leaves the map's redrawing to the next.
	if town_map_view != null:
		town_map_view.is_frame_spent = Time.get_ticks_usec() - began > int(DAY_MS_A_FRAME * 1000.0)

	if current_view == VIEW_REGION:
		if is_choosing_site() and region_map_view != null and is_continuous_region_map() and first_sites.step(self):
			region_map_view.set_flagged_sites(first_sites.found.map(func(place: Dictionary) -> Dictionary: return {"tile": place["tile"], "name": FirstSites.NAMES[place["kind"]]}))
			queue_redraw()
		var mouse_pos: Vector2 = get_pointer()
		update_hovered_tile(mouse_pos)
		update_hovered_city(mouse_pos)
		site_hint.point_at(hovered_tile if is_choosing_site() else Vector2i(-1, -1))
		if hovered_city_index != -1 or site_hint.just_became_due():
			queue_redraw()
	elif current_view == VIEW_CITY:
		update_city_hovered_tile(get_pointer())
		if day_runner.is_idle():
			sync_town_map_view()
		if town_map_view != null:
			town_map_view.is_town_at_rest = day_runner.is_idle()
			town_map_view.hovered_tile = city_hovered_tile
			town_map_view.walker_time = city_walker_time
		if hovered_tile != Vector2i(-1, -1):
			hovered_tile = Vector2i(-1, -1)
			queue_redraw()
		if hovered_city_index != -1:
			hovered_city_index = -1
			queue_redraw()
		queue_redraw()

# Where the mouse is, as its own events last told it. Asked of the system instead, a mouse sent to the game from outside
# (tests/visual/remote_play.gd) clicked in one place and pointed in another, and whoever played so saw no previews.
var pointed_at: Vector2 = Vector2.INF

func get_pointer() -> Vector2:
	return pointed_at if pointed_at.is_finite() else get_local_mouse_position()

func _input(event: InputEvent):
	if event is InputEventMouse:
		pointed_at = (make_input_local(event) as InputEventMouse).position
	finish_day_before(event)
	# The world map handles its own input.
	if current_view == VIEW_WORLD:
		return
	if event is InputEventKey:
		if founding_dialog.is_open() and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			founding_dialog.step_back()
			get_viewport().set_input_as_handled()
			queue_redraw()
			return
		if is_evening_open() and evening_window.handle_key(event):
			note_evening()
			get_viewport().set_input_as_handled()
			queue_redraw()
			return
		if is_charter_open() and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			charter_window.close()
			get_viewport().set_input_as_handled()
			queue_redraw()
			return
		# A family's name being typed: its letters are not the game's shortcuts.
		if current_view == VIEW_CITY and town_sidebar != null and town_sidebar.handle_key(event):
			get_viewport().set_input_as_handled()
			queue_redraw()
			return
		if OS.is_debug_build() and event.pressed and not event.echo and event.keycode == KEY_F4:
			if current_view != VIEW_CITY:
				if city_pressure_debug_panel != null:
					city_pressure_debug_panel.visible = false
				get_viewport().set_input_as_handled()
				return
			_ensure_city_pressure_debug_panel()
			city_pressure_debug_panel.set_city(get_city_pressure_debug_city())
			city_pressure_debug_panel.visible = not city_pressure_debug_panel.visible
			get_viewport().set_input_as_handled()
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		if current_view != VIEW_CITY:
			if household_debug_inspector != null:
				household_debug_inspector.visible = false
			print("Household debug inspector is only available in city view.")
			get_viewport().set_input_as_handled()
			return

		_ensure_household_debug_inspector()
		household_debug_inspector.set_city(get_household_debug_city())
		household_debug_inspector.set_selected_household(get_inspected_household())
		household_debug_inspector.visible = not household_debug_inspector.visible
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		# Where this click happened (this node sits at the screen origin, so it is local too).
		var local_mouse_pos: Vector2 = mouse_event.position
		if current_view == VIEW_REGION and trade_menu.handle_mouse_button(mouse_event, local_mouse_pos):
			queue_redraw()
			return
		# The landscape takes wheel zoom, drag panning, and clicks on the map itself; a click
		# comes back through on_region_map_clicked when the button is released without a drag.
		if current_view == VIEW_REGION and is_region_map_input(local_mouse_pos) and region_map_view.handle_mouse_event(mouse_event):
			queue_redraw()
			return
		# The evening before has the whole screen to itself, the bar with it: nothing behind it should start.
		if is_evening_open():
			if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
				evening_window.act(evening_window.get_action_at(local_mouse_pos))
				note_evening()
			get_viewport().set_input_as_handled()
			queue_redraw()
			return
		# The charter's sheet has the town to itself while it is open; the bar over it still works.
		if is_charter_open() and local_mouse_pos.y >= TOP_BAR_HEIGHT:
			if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
				var written: Dictionary = charter_window.get_action_at(local_mouse_pos)
				if str(written.get("action", "")) != "":
					answer_town(written, str(written.get("text", "")))
			get_viewport().set_input_as_handled()
			queue_redraw()
			return
		# The same for the town map; its clicks come back through on_town_map_clicked.
		if current_view == VIEW_CITY and is_town_map_input(local_mouse_pos) and town_map_view.handle_mouse_event(mouse_event):
			queue_redraw()
			return
		# The sidebar takes clicks and the wheel over itself; what a click asks of the town comes back.
		if current_view == VIEW_CITY and town_sidebar != null and town_sidebar.visible:
			var sidebar_action: Dictionary = town_sidebar.handle_mouse_button(mouse_event, local_mouse_pos)
			if not sidebar_action.is_empty():
				answer_town(sidebar_action, town_sidebar.pressed_text, mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT)
				get_viewport().set_input_as_handled()
				queue_redraw()
				return

		if not mouse_event.pressed:
			return

		if current_view == VIEW_REGION and mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			trade_menu.close()
			clear_pending_founding_tile()
			queue_redraw()
			return
		if current_view == VIEW_CITY and mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			is_placing_building = false
			build_strip.put_down()
			is_build_menu_open = false
			clear_selected_household()
			queue_redraw()
			return

		if current_view == VIEW_REGION and mouse_event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and get_region_inspector_rect().has_point(local_mouse_pos):
			realm_list.scroll_by(-1.0 if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0)
			get_viewport().set_input_as_handled()
			queue_redraw()
			return

		if mouse_event.button_index != MOUSE_BUTTON_LEFT:
			return

		if try_handle_top_bar_click(local_mouse_pos):
			# The World button opens the atlas during this press; unhandled, the same press
			# would reach the atlas and hit its "Back to" button in the same spot.
			get_viewport().set_input_as_handled()
			queue_redraw()
			return

		if current_view == VIEW_REGION:
			if try_handle_region_action_click(local_mouse_pos):
				queue_redraw()
			elif region_map_view == null:
				on_region_map_clicked(local_mouse_pos)
		elif current_view == VIEW_CITY:
			if build_strip.click(cities[selected_city_index], local_mouse_pos):
				is_placing_building = false
				if build_strip.wants_families:
					build_strip.wants_families = false
					show_sidebar_tab(TownSidebar.TAB_FAMILIES)
					town_sidebar.focus_household(-1)
				if build_strip.wants_road:
					build_strip.wants_road = false
					select_building_type(TownConstruction.ROAD)
				queue_redraw()
			elif try_handle_build_menu_click(local_mouse_pos):
				queue_redraw()
			elif try_handle_building_action_click(local_mouse_pos):
				queue_redraw()
			elif is_inside_city_sidebar(local_mouse_pos):
				return
			else:
				if not try_handle_building_click_at_tile(city_hovered_tile, mouse_event.shift_pressed):
					if city_building_overlay.has_selection():
						clear_selected_household()
						queue_redraw()
					elif is_placing_building and not mouse_event.shift_pressed:
						try_place_selected_building()
	elif event is InputEventMagnifyGesture or event is InputEventPanGesture:
		if current_view == VIEW_REGION and region_map_view != null and region_map_view.handle_gesture(event):
			get_viewport().set_input_as_handled()
			queue_redraw()
		elif current_view == VIEW_CITY and town_map_view != null and town_map_view.handle_gesture(event):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if current_view == VIEW_CITY and town_sidebar != null and town_sidebar.visible:
			town_sidebar.handle_mouse_motion(get_pointer())
		# Status chips in the top bar show their detail while hovered.
		if current_view == VIEW_CITY and (get_pointer().y < TOP_BAR_HEIGHT or top_bar_tooltip_shown):
			queue_redraw()
		if current_view == VIEW_REGION and trade_menu.handle_mouse_motion(get_pointer(), get_viewport_rect().size):
			queue_redraw()
		elif current_view == VIEW_REGION and region_map_view != null and region_map_view.handle_mouse_event(event):
			queue_redraw()
		elif current_view == VIEW_CITY and town_map_view != null and town_map_view.handle_mouse_event(event):
			queue_redraw()
	elif event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if current_view == VIEW_REGION and region_map_view != null and region_map_view.handle_key(key_event):
			get_viewport().set_input_as_handled()
			return
		if current_view == VIEW_CITY and town_map_view != null and town_map_view.handle_key(key_event):
			get_viewport().set_input_as_handled()
			return
		if handle_simulation_speed_key_event(key_event):
			get_viewport().set_input_as_handled()
			return
		if handle_region_trade_key_event(key_event):
			get_viewport().set_input_as_handled()
			return
		if handle_clear_selection_key(key_event):
			get_viewport().set_input_as_handled()
			return
		if handle_build_menu_toggle_key_event(key_event):
			get_viewport().set_input_as_handled()
			return
		if handle_building_selection_key_event(key_event):
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent):
	if current_view == VIEW_WORLD:
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if handle_simulation_speed_key_event(key_event):
			get_viewport().set_input_as_handled()
			return
		if handle_region_trade_key_event(key_event):
			get_viewport().set_input_as_handled()
			return
		if handle_clear_selection_key(key_event):
			get_viewport().set_input_as_handled()
			return
		if handle_build_menu_toggle_key_event(key_event):
			get_viewport().set_input_as_handled()
			return
		if handle_building_selection_key_event(key_event):
			get_viewport().set_input_as_handled()

func update_hovered_tile(mouse_pos: Vector2):
	var tile_pos: Vector2i = get_region_tile_at_position(mouse_pos)
	var new_hovered_tile: Vector2i = Vector2i(-1, -1)

	if is_known_land(tile_pos):
		new_hovered_tile = tile_pos

	if new_hovered_tile != hovered_tile:
		hovered_tile = new_hovered_tile
		queue_redraw()

func update_hovered_city(mouse_pos: Vector2):
	var new_hovered_city_index: int = get_city_index_at_position(mouse_pos)

	if new_hovered_city_index != hovered_city_index:
		hovered_city_index = new_hovered_city_index
		queue_redraw()

func update_city_hovered_tile(mouse_pos: Vector2):
	var new_hovered_tile: Vector2i = Vector2i(-1, -1)
	if town_map_view != null:
		if not is_over_city_panels(mouse_pos):
			new_hovered_tile = town_map_view.screen_to_tile(mouse_pos)
	else:
		var tile_x: int = int(floor(mouse_pos.x / CITY_TILE_SIZE))
		var tile_y: int = int(floor((mouse_pos.y - TOP_BAR_HEIGHT) / CITY_TILE_SIZE))
		if is_inside_city_map(tile_x, tile_y):
			new_hovered_tile = Vector2i(tile_x, tile_y)

	if new_hovered_tile != city_hovered_tile:
		city_hovered_tile = new_hovered_tile
		queue_redraw()

func generate_roads():
	var generator: RegionMapGenerator = make_region_map_generator()
	generator.tiles = tiles
	if is_continuous_region_map():
		roads = generate_spur_roads(generator)
	else:
		roads = generator.generate_roads_for_cities(cities)

# On the continuous map the world's roads are already on the land; the player's town gets a
# track to the nearest of them.
func generate_spur_roads(generator: RegionMapGenerator) -> Array[Array]:
	var spurs: Array[Array] = []
	for city: City in cities:
		if city.is_player_city():
			add_spur_road(generator, Vector2i(city.tile), spurs)
	return spurs

func add_spur_road(generator: RegionMapGenerator, town: Vector2i, spurs: Array[Array]) -> void:
	var target: Vector2i = Vector2i(-1, -1)
	var best: float = INF
	for y in range(region_map_size.y):
		for x in range(region_map_size.x):
			if tiles[y][x]["has_road"] != true:
				continue
			var distance: float = Vector2(x - town.x, y - town.y).length_squared()
			if distance < best:
				best = distance
				target = Vector2i(x, y)
	if target.x < 0 or target == town:
		return
	generator.add_routed_road(generator.make_road_astar(), town, target, spurs)

func make_region_map_generator() -> RegionMapGenerator:
	return RegionMapGenerator.new(rng, region_map_size.x, region_map_size.y, MIN_CITY_DISTANCE, RIVER_NEAR_RANGE, CITY_RESOURCE_RANGE)

# A site's town map: the regional land around it, magnified (LocalCityMapGenerator).
func make_town_map(tile_pos: Vector2i, profile: SettlementSiteProfile) -> Array:
	var generator: LocalCityMapGenerator = LocalCityMapGenerator.new(CITY_MAP_WIDTH, CITY_MAP_HEIGHT)
	if is_continuous_region_map():
		return generator.generate_from_terrain(regional_terrain, local_to_global_tile(tile_pos), profile.climate)
	return generator.generate(tile_pos, tiles, Vector2i.ZERO, profile.climate)

# The planet's land beside a town, for its quarters to stand on: a piece of land_size town tiles
# whose middle is offset regional tiles from the town's own. Empty where there is no planet.
func make_land_beside_town(town: City, offset: Vector2i, land_size: Vector2i) -> Array:
	if not is_continuous_region_map():
		return []
	var climate: Dictionary = town.site_profile.climate if town.site_profile != null else get_site_climate(Vector2i(town.tile))
	return LocalCityMapGenerator.new(land_size.x, land_size.y).generate_base_from_terrain(regional_terrain, local_to_global_tile(Vector2i(town.tile)) + offset, climate)

func analyze_site(tile_pos: Vector2i) -> SettlementSiteProfile:
	var profile: SettlementSiteProfile = read_site(tile_pos)
	profile.climate = get_site_climate(tile_pos)
	return profile

func get_site_climate(tile_pos: Vector2i) -> Dictionary:
	if is_continuous_region_map():
		return regional_terrain.climate_at(local_to_global_tile(tile_pos))
	return LocalCityMapGenerator.DEFAULT_CLIMATE.duplicate()

func analyze_city_site_profiles():
	for city: City in cities:
		city.site_profile = SettlementSiteProfile.analyze(city.tile, tiles, CITY_RESOURCE_RANGE)
		print(city.name, " site profile: ", city.site_profile.get_debug_summary())

func is_inside_map(x: int, y: int) -> bool:
	return x >= 0 and x < region_map_size.x and y >= 0 and y < region_map_size.y

func try_open_city_at_position(mouse_pos: Vector2) -> bool:
	var city_index: int = get_city_index_at_position(mouse_pos)
	if city_index == -1:
		return false
	var city: City = cities[city_index]
	if not city.is_controllable_city():
		print(city.name, " is neutral and cannot be controlled yet.")
		return true

	selected_city_index = city_index
	current_view = VIEW_CITY
	hovered_tile = Vector2i(-1, -1)
	hovered_city_index = -1
	queue_redraw()
	return true

func try_select_founding_tile_at_position(mouse_pos: Vector2) -> bool:
	var tile_pos: Vector2i = get_region_tile_at_position(mouse_pos)
	if not is_inside_map(tile_pos.x, tile_pos.y) and is_continuous_region_map() and not has_player_city() and not is_over_region_panels(mouse_pos):
		# A site beyond the neighbourhood: the neighbourhood moves there first.
		var global_tile: Vector2i = region_map_view.screen_to_global_tile(mouse_pos)
		if global_tile.x >= 0:
			place_neighbourhood(global_tile)
			tile_pos = get_region_tile_at_position(mouse_pos)
	if not is_known_land(tile_pos) and not pending_settlers.is_empty() and is_continuous_region_map() and not is_over_region_panels(mouse_pos):
		var far_tile: Vector2i = region_map_view.screen_to_global_tile(mouse_pos)
		if far_tile.x >= 0:
			look_farther(far_tile)
			tile_pos = global_to_local_tile(far_tile)
	if not is_known_land(tile_pos):
		return false
	if set_pending_founding_tile(tile_pos):
		print("Pending founding site: ", tile_pos)
		open_founding_dialog()
	else:
		print(get_founding_tile_invalid_reason(tile_pos))
	queue_redraw()
	return true

func get_region_tile_at_position(mouse_pos: Vector2) -> Vector2i:
	if region_map_view != null:
		if is_over_region_panels(mouse_pos):
			return Vector2i(-1, -1)
		return region_map_view.screen_to_tile(mouse_pos)
	return Vector2i(int(floor(mouse_pos.x / TILE_SIZE)), int(floor(mouse_pos.y / TILE_SIZE)))

func is_valid_founding_tile(tile_pos: Vector2i) -> bool:
	if is_far_land(tile_pos):
		return get_founding_tile_invalid_reason(tile_pos) == FoundingSiteHelper.VALID_FOUNDING_SITE
	if not FoundingSiteHelper.is_valid_founding_tile(tiles, cities, tile_pos, MIN_CITY_DISTANCE):
		return false
	return not is_frozen_tile(tile_pos) and not is_beyond_settlers(tile_pos)

# Settlers found their town under the crown their own town is under, or under none if it has none.
func is_beyond_settlers(tile_pos: Vector2i) -> bool:
	if pending_settlers.is_empty():
		return false
	var kingdom: WorldMapData.Kingdom = get_kingdom_holding_tile(tile_pos)
	return int((cities[int(pending_settlers["town"])] as City).nation.get("id", -1)) != (kingdom.id if kingdom != null else -1)

# How far families can go is set by the food the town can send with them, beyond the country they know.
func is_too_far_for_settlers(tile_pos: Vector2i) -> bool:
	return not pending_settlers.is_empty() and get_settlers_way(tile_pos) > settlers_reach

func get_settlers_way(tile_pos: Vector2i) -> float:
	return (cities[int(pending_settlers["town"])] as City).tile.distance_to(Vector2(tile_pos)) if is_far_land(tile_pos) else 0.0

func get_founding_tile_invalid_reason(tile_pos: Vector2i) -> String:
	var reason: String = ""
	if is_far_land(tile_pos):
		reason = far_land.get_why_not(tile_pos, PackedVector2Array(cities.map(func(city: City) -> Vector2: return city.tile)), MIN_CITY_DISTANCE)
	else:
		reason = FoundingSiteHelper.get_founding_tile_invalid_reason(tiles, cities, tile_pos, MIN_CITY_DISTANCE)
	if reason == FoundingSiteHelper.VALID_FOUNDING_SITE:
		if is_frozen_tile(tile_pos):
			return FoundingSiteHelper.REASON_FROZEN
		if is_beyond_settlers(tile_pos):
			return "under another crown than their town"
		if is_too_far_for_settlers(tile_pos):
			return "%d days on the road, and the town can't send food for so many" % DaughterTown.get_days_out(get_settlers_way(tile_pos))
	return reason

func set_pending_founding_tile(tile_pos: Vector2i) -> bool:
	if not is_valid_founding_tile(tile_pos):
		return false
	if tile_pos != pending_founding_tile:
		survey_pending_site(tile_pos)
	pending_founding_tile = tile_pos
	return true

func survey_pending_site(tile_pos: Vector2i) -> void:
	pending_site_profile = analyze_site(tile_pos)
	pending_local_map = make_town_map(tile_pos, pending_site_profile)
	pending_site_survey = SiteSurvey.get_lines(MineralDeposits.get_laid(pending_local_map, local_to_global_tile(tile_pos), pending_site_profile.climate) if whole_world else pending_local_map, pending_site_profile)
	pending_site_survey.append(MineralDeposits.describe_site(pending_local_map, local_to_global_tile(tile_pos), pending_site_profile.climate))
	pending_site_survey.append_array(NationCoin.describe_site(world_map_data.world_seed if world_map_data != null else -1, get_kingdom_holding_tile(tile_pos)))
	pending_founding_seed = int(pending_replay["founding_seed"]) if is_replay_site(tile_pos) else rng.randi()
	pending_founders = get_settlers() if not pending_settlers.is_empty() else FoundingPreparation.preview_founders(tile_pos, pending_founding_seed, founding_dialog.company)
	pending_founding_trades.clear()
	var people: int = 0
	for founder: Household in pending_founders:
		people += founder.total_population
	var assessment: Dictionary = SiteSurvey.get_assessment(pending_local_map, pending_site_profile, {}, people)
	assessment["site"] = local_to_global_tile(tile_pos)
	if last_surveyed_site.is_empty() or last_surveyed_site["site"] != assessment["site"]:
		site_compared_with = last_surveyed_site
	last_surveyed_site = assessment
	pending_site_meaning = SiteSurvey.get_meaning_entries(assessment, site_compared_with)

# The founding window, with the companies this world has ready to leave (FoundingCompany).
func open_founding_dialog() -> void:
	if pending_settlers.is_empty() and founding_dialog.companies.is_empty():
		founding_dialog.companies = FoundingCompany.get_offers(world_map_data)
	founding_dialog.open()
	if pending_settlers.is_empty() and founding_dialog.company.is_empty():
		choose_company(founding_dialog.companies[0])

# Who the founders are changes with the company ({} for founders drawn at random), so their trades are chosen again.
func choose_company(company: Dictionary) -> void:
	founding_dialog.company = company
	pending_founders = FoundingPreparation.preview_founders(pending_founding_tile, pending_founding_seed, company)
	pending_founding_trades.clear()
	queue_redraw()

func clear_pending_founding_tile() -> void:
	pending_founding_tile = Vector2i(-1, -1)
	pending_site_profile = null
	pending_local_map = []
	pending_site_survey.clear()
	pending_site_meaning.clear()
	pending_founders.clear()
	pending_founding_trades.clear()
	founding_dialog.close()

func has_pending_founding_tile() -> bool:
	return is_known_land(pending_founding_tile)

func can_found_player_city() -> bool:
	if not has_pending_founding_tile():
		return false
	if not is_choosing_site():
		return false
	return is_valid_founding_tile(pending_founding_tile)

func has_player_city() -> bool:
	return get_player_city_index() != -1

# A site is being chosen: for the player's first town, or for families leaving one of them to found another.
func is_choosing_site() -> bool:
	return not has_player_city() or not pending_settlers.is_empty()

func get_settlers() -> Array[Household]:
	var home: City = cities[int(pending_settlers["town"])]
	var leader: Household = home.get_household_by_id(int(pending_settlers["leader"]))
	return DaughterTown.get_party(home, leader) if leader != null else [] as Array[Household]

# Families of the town shown will found another: the regional map asks where.
func send_settlers(leader_id: int) -> void:
	var home: City = cities[selected_city_index]
	if not is_continuous_region_map() or DaughterTown.get_why_not(home, home.get_household_by_id(leader_id)) != "":
		return
	clear_pending_founding_tile()
	close_far_land()
	pending_settlers = {"town": selected_city_index, "leader": leader_id}
	simulation_clock.pause()
	try_return_to_region(Vector2.ZERO)
	refresh_founding_sites()
	queue_redraw()

func keep_settlers_home() -> void:
	pending_settlers = {}
	clear_pending_founding_tile()
	close_far_land()
	refresh_founding_sites()
	queue_redraw()

# As found_player_city_at_pending_site, for families who come from another of the player's towns.
func found_daughter_town() -> bool:
	if pending_settlers.is_empty() or not can_found_player_city():
		return false
	var home: City = cities[int(pending_settlers["town"])]
	var leader: Household = home.get_household_by_id(int(pending_settlers["leader"]))
	if DaughterTown.get_why_not(home, leader) != "":
		return false
	var town: City = DaughterTown.make_town(home, DaughterTown.get_name_for(home, leader, cities), Vector2(pending_founding_tile), pending_founding_seed)
	town.global_site = local_to_global_tile(pending_founding_tile)
	town.site_profile = pending_site_profile
	town.local_map = pending_local_map
	var kingdom: WorldMapData.Kingdom = get_kingdom_holding_tile(pending_founding_tile)
	if NationCoin.is_on(home) and kingdom != null:
		NationCoin.change_nation(town, world_map_data, kingdom, regional_terrain.tile_center_to_world(town.global_site))
	elif kingdom == null:
		FreeCoin.begin(town, world_map_data, regional_terrain.tile_center_to_world(town.global_site))
	Perils.read_land(town, world_map_data, regional_terrain.tile_center_to_world(town.global_site), world_calendar.get_elapsed_years() + 3)
	if not DaughterTown.settle(home, leader, town, DaughterTown.get_days_out(get_settlers_way(pending_founding_tile))):
		return false
	cities.append(town)
	var from_far: bool = is_far_land(pending_founding_tile)
	var partner: String = far_land.get_nearest_town(pending_founding_tile) if from_far else get_nearest_neutral_town_name(town)
	pending_settlers = {}
	clear_pending_founding_tile()
	town.trade.partner_name = partner if partner != "" else home.name
	close_far_land()
	# Only its own track: the first town's already stands on the map, so asking for both would drop the first. Beyond the
	# first town's country only the world's own roads are drawn.
	if not from_far:
		var generator: RegionMapGenerator = make_region_map_generator()
		generator.tiles = tiles
		add_spur_road(generator, Vector2i(town.tile), roads)
	refresh_founding_sites()
	notify_region_map_changed()
	selected_city_index = cities.size() - 1
	current_view = VIEW_CITY
	hovered_tile = Vector2i(-1, -1)
	hovered_city_index = -1
	simulation_clock.pause()
	queue_redraw()
	return true

# The ground a town of the wide world stands on, for TakenTown.
func make_far_site(settlement: WorldMapData.Settlement) -> Dictionary:
	var site: Vector2i = regional_terrain.settlement_tile(settlement)
	var land: Array = regional_terrain.extract_window(site - Vector2i.ONE * CITY_RESOURCE_RANGE, Vector2i.ONE * (CITY_RESOURCE_RANGE * 2 + 1))
	var profile: SettlementSiteProfile = SettlementSiteProfile.analyze(Vector2.ONE * CITY_RESOURCE_RANGE, land, CITY_RESOURCE_RANGE)
	profile.climate = regional_terrain.climate_at(site)
	return {"map": make_town_map(global_to_local_tile(site), profile), "profile": profile, "global": site}

func get_far_past(id: int) -> Array:
	var state: Dictionary = world_map_data.get_meta(WorldTowns.SHOWN, {})
	var town: Dictionary = (state.get("towns", {}) as Dictionary).get(id, {})
	return TownScars.from_log(state.get("town_log", []), id, world_calendar.get_elapsed_years(), float(town.get("people", 1.0)))

# Looks round a town the player doesn't rule (TownVisit). Nothing in the game changes by it; time waits meanwhile.
func visit_town(id: int) -> void:
	var settlement: WorldMapData.Settlement = world_map_data.get_settlement(id)
	var state: Dictionary = world_map_data.get_meta(WorldTowns.SHOWN, {})
	var there: Dictionary = (state.get("towns", {}) as Dictionary).get(id, {})
	if settlement == null or not has_player_city() or not is_continuous_region_map() or there.is_empty() or int(there.get("empty", -1)) >= 0 or town_visit != null:
		return
	var place: Dictionary = TakenTown.describe_place(world_map_data, there, id, TakenTown.PEACEFUL).merged({"past": get_far_past(id)})
	# The same town each time it is looked at, whatever the year.
	var town: City = TakenTown.raise(get_player_towns()[0], place, Vector2(global_to_local_tile(regional_terrain.settlement_tile(settlement))), hash([world_map_data.world_seed, id, "visited"]), make_far_site(settlement))
	town_visit = TownVisit.new()
	add_child(town_visit)
	town_visit.open(town, world_map_data, settlement, make_land_beside_town)
	town_visit.closed.connect(func() -> void:
		town_visit.queue_free()
		town_visit = null
		simulation_clock.is_paused = paused_before_visit
		world_map_view.set_active(current_view == VIEW_WORLD))
	paused_before_visit = simulation_clock.is_paused
	simulation_clock.pause()
	world_map_view.set_active(false)

# Before a save, so that a game closed while looking round a town isn't saved as one the player had stopped.
func close_visit() -> void:
	if town_visit != null:
		town_visit.closed.emit()

var town_visit: TownVisit = null
var paused_before_visit: bool = true

# A town on the nation's land becomes one the player lives in (TakenTown), wherever in the world it stands.
func take_town(id: int) -> void:
	var seat: City = cities[selected_city_index]
	var settlement: WorldMapData.Settlement = world_map_data.get_settlement(id)
	if not is_continuous_region_map() or settlement == null or TakenTown.get_why_not(seat, id, get_town_places().size()) != "":
		return
	var ground: Dictionary = make_far_site(settlement)
	var site: Vector2i = ground["global"]
	var place: Dictionary = TakenTown.get_place(seat, id).merged({"past": get_far_past(id)})
	var town: City = TakenTown.make(seat, place, Vector2(global_to_local_tile(site)), hash([world_map_data.world_seed, id, world_calendar.get_elapsed_years(), "taken"]), ground, world_calendar.get_elapsed_years())
	NationCoin.change_nation(town, world_map_data, world_map_data.get_kingdom(int(seat.nation["id"])), regional_terrain.tile_center_to_world(site))
	Perils.read_land(town, world_map_data, regional_terrain.tile_center_to_world(site), world_calendar.get_elapsed_years() + 3)
	town.trade.partner_name = seat.name
	cities.append(town)
	(seat.defense.front[TakenTown.HELD] as Array).erase(TakenTown.get_place(seat, id))
	notify_region_map_changed()
	selected_city_index = cities.size() - 1
	current_view = VIEW_CITY
	simulation_clock.pause()
	queue_redraw()

# A town of the world the player had in hand lives on in the world's own record, and leaves the player's list.
func let_town_go(town: City) -> void:
	var index: int = cities.find(town)
	if index < 0 or not TakenTown.is_lived(town):
		return
	cities.remove_at(index)
	# Trade routes know their towns by place in the list.
	trade_routes = trade_routes.filter(func(route: TradeRoute) -> bool: return route.source_city_id != index and route.destination_city_id != index)
	for route: TradeRoute in trade_routes:
		route.source_city_id -= 1 if route.source_city_id > index else 0
		route.destination_city_id -= 1 if route.destination_city_id > index else 0
	pending_settlers = {}
	close_far_land()
	trade_menu.close()
	hovered_city_index = -1
	if selected_city_index == index:
		try_return_to_region(Vector2.ZERO)
	elif selected_city_index > index:
		selected_city_index -= 1
	notify_region_map_changed()

func get_player_city_index() -> int:
	for city_index in range(cities.size()):
		var city: City = cities[city_index]
		if city.is_player_city():
			return city_index
	return -1

# The player's town, or null before founding: the town the menu's Your town page applies to.
func get_player_city() -> City:
	var index: int = get_player_city_index()
	return cities[index] if index != -1 else null

# The seat first.
func get_player_towns() -> Array[City]:
	return cities.filter(func(city: City) -> bool: return city.is_player_city())

# The town being looked at if it is the player's, else the first: what the menu's Your town page is about.
func get_town_in_hand() -> City:
	if selected_city_index >= 0 and selected_city_index < cities.size() and cities[selected_city_index].is_player_city():
		return cities[selected_city_index]
	return get_player_city()

# Families lead: the influence prototype (families take up and improve their own work) and the
# household social model (help, hours, land and trust decided by each family) together. Off: the
# earlier rules, where the player places the work and help is automatic.
func found_player_city_at_pending_site() -> bool:
	if not can_found_player_city():
		return false

	var founded_city: City = create_player_city_at_tile(pending_founding_tile)
	pending_replay = {}
	FoundingCompany.apply(founded_city, founding_dialog.company)
	FoundingPreparation.apply(founded_city, pending_founding_trades)
	FoundingLoad.apply(founded_city, founding_dialog.wagon_load)
	if is_continuous_region_map():
		founded_city.global_site = local_to_global_tile(pending_founding_tile)
	# A player's first town has a founder at their elbow through its first year.
	if whole_world and not has_player_city():
		FirstYearGuide.turn_on(founded_city)
		# And a panel that opens as the town grows.
		GrowingMenus.turn_on(founded_city)
	cities.append(founded_city)
	# Families lead (docs/FAMILIES_LEAD_PLAY.md), with petitions and councils.
	founded_city.influence.enabled = true
	founded_city.set_hand_method_fallback(true)
	founded_city.social.set_enabled(true)
	founded_city.influence.town_view = TownInfluence.PLAYED_VIEW
	var founded_city_index: int = cities.size() - 1
	if not pending_local_map.is_empty():
		founded_city.site_profile = pending_site_profile
		founded_city.local_map = pending_local_map
	else:
		configure_new_city_map(founded_city)
	# Families lead: a modest block of land is set aside for their homes (HomeSites).
	HomeSites.ensure_starting_land(founded_city)
	if pending_founding_compact != "":
		TownCompact.set_preset(founded_city, pending_founding_compact)
	if whole_world:
		WholeWorld.turn_on(founded_city)
		TownWeather.turn_on(founded_city, world_map_data.world_seed if world_map_data != null else founded_city.founding_seed)
		# The world's own weather, its plates and its robbers. Games begun before them keep their dice, in every town they go on to found
		# or take (Perils.carry_on).
		if world_map_data != null and regional_terrain != null:
			var site: Vector2i = local_to_global_tile(Vector2i(founded_city.tile))
			Perils.turn_on(founded_city, world_map_data.world_seed, TroubledCountry.read(world_map_data, regional_terrain.tile_center_to_world(site), founded_city.site_profile.climate if founded_city.site_profile != null else {}, site, EconomyBalance.PERIL_YEARS), true)
	# A town on a kingdom's land belongs to it and uses its coin (owner, 2026-12-23).
	NationCoin.join(founded_city, world_map_data.world_seed if world_map_data != null else -1, get_kingdom_holding_tile(Vector2i(founded_city.tile)))
	if regional_terrain != null:
		WorldWeather.follow_crowns({"city": founded_city, "position": regional_terrain.tile_center_to_world(local_to_global_tile(Vector2i(founded_city.tile)))}, world_map_data)
		NationTrade.meet_towns(founded_city, world_map_data, regional_terrain.tile_center_to_world(local_to_global_tile(Vector2i(founded_city.tile))))
		# On land no kingdom holds it uses what coins it can get, or its own.
		if not NationCoin.is_on(founded_city):
			FreeCoin.begin(founded_city, world_map_data, regional_terrain.tile_center_to_world(local_to_global_tile(Vector2i(founded_city.tile))))
	clear_pending_founding_tile()
	founded_city.trade.partner_name = get_nearest_neutral_town_name(founded_city)
	generate_roads()
	notify_region_map_changed()
	if is_continuous_region_map():
		# The town's region is home now: the neighbourhood stays around it.
		entered_world_region_id = regional_terrain.region_id_at_tile(local_to_global_tile(Vector2i(founded_city.tile)))

	selected_city_index = founded_city_index
	current_view = VIEW_CITY
	charter_window.close()
	hovered_tile = Vector2i(-1, -1)
	hovered_city_index = -1
	# A new town starts paused so the player can plan the first buildings before time runs.
	simulation_clock.pause()
	if teaches and FirstYearGuide.is_on(founded_city):
		open_evening()
	queue_redraw()
	return true

# Traders come from the nearest neutral town in the neighbourhood (TownTrade.partner_name).
func get_nearest_neutral_town_name(town: City) -> String:
	var nearest: City = null
	for other: City in cities:
		if other.is_neutral_city() and (nearest == null or other.tile.distance_to(town.tile) < nearest.tile.distance_to(town.tile)):
			nearest = other
	return nearest.name if nearest != null else town.trade.partner_name

func create_player_city_at_tile(tile_pos: Vector2i) -> City:
	var founding_seed: int = pending_founding_seed if tile_pos == pending_founding_tile and not pending_founders.is_empty() else rng.randi()
	var town: City = City.new("", Vector2(tile_pos.x, tile_pos.y), City.ROLE_PLAYER, FOUNDING_HOUSEHOLD_COUNT, founding_seed)
	# Called after one of its founders until the player renames it (the menu's Your town page).
	town.name = DaughterTown.get_name_for(town, town.households[0], cities)
	# What its people eat, before the first day counts it: the bar told a new town its food would last five times as long.
	town.resources["food_consumption_rate"] = town.get_food_consumption_for_population(town.get_total_population())
	# Nor what day it is: what was sworn on the first morning of spring was written down as winter's.
	town.day_of_year = world_calendar.get_day_of_year()
	return town

func configure_new_city_map(city: City) -> void:
	city.site_profile = analyze_site(Vector2i(city.tile))
	city.local_map = make_town_map(Vector2i(city.tile), city.site_profile)

func get_city_index_at_position(mouse_pos: Vector2) -> int:
	if region_map_view != null and is_over_region_panels(mouse_pos):
		return -1
	var map_pos: Vector2 = region_screen_to_map(mouse_pos)
	for city_index in range(cities.size()):
		var city: City = cities[city_index]
		var tile_pos: Vector2 = city.tile
		var center: Vector2 = tile_to_center(tile_pos)

		if center.distance_to(map_pos) <= TILE_SIZE * 1.2:
			return city_index

	return -1

func try_handle_region_action_click(mouse_pos: Vector2) -> bool:
	if founding_dialog.is_open():
		var dialog_action: Dictionary = founding_dialog.get_action_at(mouse_pos)
		if not dialog_action.is_empty():
			apply_region_action(dialog_action)
			if current_view != VIEW_REGION:
				get_viewport().set_input_as_handled()
		return true
	for option_data: Dictionary in region_action_options:
		var option_rect: Rect2 = option_data["rect"] as Rect2
		if not option_rect.has_point(mouse_pos):
			continue

		apply_region_action(option_data)
		return true

	if trade_menu.handle_menu_click(mouse_pos, cities):
		create_trade_route_from_menu_if_ready()
		return true

	return false

func try_handle_top_bar_click(mouse_pos: Vector2) -> bool:
	for option_data: Dictionary in top_bar_action_options:
		var option_rect: Rect2 = option_data["rect"] as Rect2
		if not option_rect.has_point(mouse_pos):
			continue

		var action: String = option_data["action"] as String
		if action == "back_to_region":
			try_return_to_region(mouse_pos)
		elif action == "open_world_map":
			open_world_map()
		elif action == "open_menu":
			menu_requested.emit()
		elif action == "open_page":
			show_sidebar_tab(str(option_data["tab"]))
		else:
			apply_time_control_action(action)
		return true

	return false

func apply_region_action(option_data: Dictionary):
	var action: String = option_data["action"] as String

	if action == "new_trade_route":
		trade_menu.open(cities)
	elif action == "choose_families_carefully":
		founding_dialog.show_trades()
		queue_redraw()
	elif action == "founding_window":
		founding_dialog.turn(option_data)
		queue_redraw()
	elif action == "reset_founding_trades":
		pending_founding_trades.clear()
		queue_redraw()
	elif action == "choose_founding_trade":
		var founder_id: int = int(option_data["household"])
		var current: String = str(pending_founding_trades.get(founder_id, FoundingPreparation.OWN_CHOICE))
		pending_founding_trades[founder_id] = str(option_data["trade"]) if option_data.has("trade") else FoundingPreparation.next_choice(current)
		queue_redraw()
	elif action == "look_elsewhere":
		clear_pending_founding_tile()
		queue_redraw()
	elif action == "choose_good_place":
		var place: Vector2i = option_data["tile"]
		if set_pending_founding_tile(place):
			region_map_view.focus_on_global_tile(Vector2(local_to_global_tile(place)) + Vector2(0.5, 0.5), region_map_view.zoom)
		queue_redraw()
	elif action == "choose_company":
		choose_company(founding_dialog.companies[int(option_data["company"])])
	elif action == "choose_wagon_load":
		founding_dialog.wagon_load = str(option_data["load"])
		queue_redraw()
	elif action == "open_founding_dialog":
		if can_found_player_city():
			open_founding_dialog()
	elif action == "close_founding_dialog":
		founding_dialog.close()
	elif action == "open_town":
		selected_city_index = int(option_data["town"])
		current_view = VIEW_CITY
		hovered_tile = Vector2i(-1, -1)
		hovered_city_index = -1
		queue_redraw()
	elif action == "keep_settlers_home":
		keep_settlers_home()
	elif action == "found_player_city" and not pending_settlers.is_empty():
		found_daughter_town()
	elif action == "found_player_city":
		if pending_founding_compact == "":
			pending_founding_compact = EconomyBalance.DEFAULT_COMPACT_PRESET
		if found_player_city_at_pending_site() and option_data.has("planner"):
			WhoPlans.found(cities[selected_city_index], str(option_data["planner"]))
	else:
		apply_time_control_action(action)

# The evening before (EveningWindow): it changes nothing, and the days wait for it.
func open_evening() -> void:
	if current_view != VIEW_CITY or selected_city_index < 0 or not FirstEvening.is_ready(cities[selected_city_index]):
		return
	charter_window.close()
	evening_window.open()
	simulation_clock.pause()
	queue_redraw()

func is_evening_open() -> bool:
	return evening_window.is_open() and current_view == VIEW_CITY and selected_city_index >= 0 and selected_city_index < cities.size()

func note_evening() -> void:
	if not evening_window.is_open():
		teaches = false
		evening_over.emit()

func is_charter_open() -> bool:
	return charter_window.is_open() and current_view == VIEW_CITY and selected_city_index >= 0 and selected_city_index < cities.size()

# What the player decided in the town, by the panel or the charter's sheet: done, remembered, and said back.
func answer_town(action: Dictionary, pressed_text: String, heard: bool = true) -> void:
	if heard:
		action_taken.emit(str(action.get("action", "")))
	var chosen_in: City = cities[selected_city_index]
	var foreseen: Dictionary = ChoiceEchoes.foresee(chosen_in, action)
	apply_city_action(action)
	ChoiceEchoes.note(chosen_in, foreseen)
	town_sidebar.dirty = true
	if not str(action.get("action", "")) in ["", "open_charter", "close_charter", "open_evening"] and selected_city_index >= 0:
		town_sidebar.say(SidebarAnswerNote.describe(cities[selected_city_index], action, pressed_text))

# What a click in the sidebar asks of the town (TownSidebar returns it; its own page and section
# changes come back as "").
func apply_city_action(option_data: Dictionary) -> void:
	var action: String = str(option_data.get("action", ""))
	if action == "" or selected_city_index < 0 or selected_city_index >= cities.size():
		return
	var city: City = cities[selected_city_index]
	if action == "trade_lot":
		city.trade.accept_lot(int(option_data["lot"]))
	elif action == "nation_trade":
		NationTrade.act(city, option_data)
	elif action == "community_lever":
		CommunityLevers.act(city, option_data)
	elif action == "town_order":
		TownOrders.act(city, option_data)
	elif action == "foreign":
		ForeignAffairs.act(city, option_data)
	elif action == "realm":
		Realm.act(city, option_data, cities)
	elif action == "realm_guard":
		RealmGuard.send(get_town_places(), str(option_data["from"]), str(option_data["to"]))
	elif action == "quarters":
		TownQuarters.act(city, option_data)
	elif action == "hear_telling":
		telling_requested.emit()
	elif action == "let_town_go":
		if option_data.has("sure"):
			var seat: City = get_player_city()
			TownFront.hand_over(city, seat, false)
			SisterTowns.change_deal(seat, SisterTowns.get_key(city), {"how": SisterTowns.NONE})
			let_town_go(city)
		else:
			city.product_lines[TakenTown.KEY]["letting"] = not option_data.has("keep")
	elif action == "take_town":
		if option_data.has("leave"):
			city.defense.front.erase(TakenTown.OFFER)
		else:
			take_town(int(option_data["id"]))
	elif action == TradeWake.PART:
		TradeWake.act(city, option_data)
	elif action == FoundingStakes.ACTION:
		# From Planning: the common work's mark is in the player's hand, for the map.
		build_strip.kind = str(option_data["work"])
	elif action == WhoPlans.ACTION:
		WhoPlans.act(city, option_data)
	elif action == Bargains.ACTION:
		Bargains.act(city, option_data)
	elif action == FamilyFavours.ACTION:
		FamilyFavours.act(city, option_data)
	elif action == SentFor.ACTION:
		SentFor.send(city, int(option_data["place"]))
	elif action == "house_for":
		# The house is in the player's hand, for the map.
		var housed: Household = city.get_household_by_id(int(option_data["household"]))
		if housed != null:
			build_strip.hold_house_for(city, housed)
	elif action == GroundQuarrels.ACTION:
		GroundQuarrels.act(city, option_data)
	elif action == "settlers_chest":
		SettlersChest.act(city, option_data)
	elif action == "send_settlers":
		send_settlers(int(option_data["id"]))
	elif action == "town_steward":
		TownSteward.act(city, option_data)
	elif action == "town_master":
		TownMasters.act(city, option_data)
	elif action == "common_call":
		CommonCall.act(city, option_data)
	elif action == "wagon_train":
		WagonTrain.act(city, option_data)
	elif action == "common_woods":
		CommonWoods.act(city, option_data)
	elif action == "land_ways":
		LandWays.act(city, option_data)
	elif action == LandCompanies.PART:
		LandCompanies.act(city, option_data)
	elif action == TownMonuments.PART:
		TownMonuments.act(city, option_data)
	elif action == "parting":
		Partings.act(city, option_data)
	elif action == "mood":
		TownMood.act(city, option_data)
	elif action == "guide":
		FirstYearGuide.act(city, option_data)
	elif action == "menus":
		GrowingMenus.open_all(city)
	elif action == "works":
		GreatWorks.act(city, option_data)
	elif action == "laws":
		TownLaws.act(city, option_data)
	elif action == "charter":
		TownCharter.act(city, option_data)
	elif action == "open_charter":
		charter_window.open()
	elif action == "close_charter":
		charter_window.close()
	elif action == "open_evening":
		open_evening()
	elif action == "tenure":
		TownTenure.act(city, option_data)
	elif action == "weather":
		TownWeather.act(city, option_data)
	elif action == "shock":
		TownShocks.act(city, option_data)
	elif action == "year_tale":
		YearTale.act(city, option_data)
	elif action == "call_militia":
		city.defense.call_militia()
	elif action == "train":
		city.defense.set_training(option_data)
	elif action == "petition":
		TownPetitions.answer(city, int(option_data["id"]), str(option_data["answer"]))
	elif action == "council_done":
		TownPetitions.close_council(city)
	elif action == "commission":
		var commissioned: Dictionary = TownCommissions.commission(city, str(option_data["work"]), str(option_data["area"]))
		if bool(option_data.get("open", false)) and not commissioned.is_empty():
			TownLandOpening.open(city, int(commissioned["id"]))
	elif action == "open_commission_land":
		TownLandOpening.open(city, int(option_data["id"]))
	elif action == "withdraw_commission":
		TownCommissions.withdraw(city, int(option_data["id"]))
	elif action == "policy":
		TownPolicies.change(city, option_data)
	elif action == "set_policies":
		TownPolicies.set_enabled(city, bool(option_data["on"]))
	elif action == "show_policies":
		# A view switch: the sidebar's click handler marks the click handled after this returns.
		SidebarCommunityPage.open_policies(town_sidebar, city, option_data)
		sync_town_sidebar()
	elif action == "set_priority":
		city.influence.set_priority(str(option_data["priority"]))
		if bool(option_data.get("council", false)):
			TownPetitions.close_council(city)
	elif action == "make_appeal":
		FocusedAppeal.make(city, str(option_data["good"]))
		Bargains.ask(city, str(option_data["good"]))
		show_answers()
	elif action == "ask_more":
		FocusedAppeal.ask_more(city, str(option_data["good"]))
		Bargains.ask(city, str(option_data["good"]))
		show_answers()
	elif action == "withdraw_ask":
		FocusedAppeal.withdraw(city, str(option_data["good"]))
	elif action == "set_commons_relief":
		TownCommons.set_relief(city, bool(option_data["on"]))
	elif action == "look_at_family":
		var looked_at: Household = city.get_household_by_id(int(option_data["household"]))
		if looked_at != null and town_map_view != null:
			look_at_family(looked_at, str(option_data["what"]))
	elif action == "set_kept_at_work":
		var kept: Household = city.get_household_by_id(int(option_data["household"]))
		if kept != null:
			KeptAtWork.set_kept(kept, bool(option_data["on"]))
	elif action == "leave_felling":
		SidebarOverviewPage.leave_felling(city, option_data["buildings"])
	elif action == "keep_hunting_ground":
		for building: Building in city.buildings:
			if building.id == int(option_data["building"]):
				city.woodland.keep_hunting_ground(building)
	elif action == "set_store_rule":
		city.influence.store_rule = str(option_data["rule"])
	elif action == "set_build_material":
		city.influence.build_material = str(option_data["material"])
	elif action == "set_compact_preset":
		TownCompact.set_preset(city, str(option_data["preset"]))
	elif action == "change_compact_rate":
		TownCompact.change_rate(city, str(option_data["category"]), int(option_data["steps"]))
	elif action == "set_winter_option":
		# Winter stores (WIN1c): a locked option is refused by WinterOptions; barter's value is a good.
		WinterOptions.set_option(city, str(option_data["id"]), option_data["value"])
	elif action == "give_wood":
		var gifted: Household = city.get_household_by_id(int(option_data["household"]))
		if gifted != null:
			WinterOptions.donate(city, gifted)
	elif action == "show_winter_stores":
		# A view switch: the sidebar's click handler marks the click handled after this returns
		# (get_viewport().set_input_as_handled()).
		SidebarWinterStores.open(town_sidebar)
		sync_town_sidebar()
	elif action == "change_release":
		TownRelease.change_release(city, int(option_data["steps"]))
	elif action == "set_commons_reserve":
		TownCommons.set_reserve_days(city, int(option_data["days"]))
	elif action == "set_commons_grants":
		TownCommons.set_grants(city, str(option_data["rule"]))
	elif action == "choose_wisdom":
		GuidingWisdom.choose(city, str(option_data["wisdom"]))
	elif action == "appoint_speaker":
		TownRegard.appoint(city, city.get_household_by_id(int(option_data["household"])))
	elif action == "select_tool":
		select_building_type(str(option_data["tool"]))
	elif action == "stop_placing":
		is_placing_building = false
		block_start_tile = Vector2i(-1, -1)
		road_start_tile = Vector2i(-1, -1)
	elif action == "open_build_menu":
		is_build_menu_open = true
	elif action == "select_household":
		var household: Household = city.get_household_by_id(int(option_data["household"]))
		if household == null:
			clear_selected_household()
		else:
			select_household(household, bool(option_data.get("focus_camera", false)))
	queue_redraw()

func try_handle_build_menu_click(mouse_pos: Vector2) -> bool:
	if not is_build_menu_open:
		return false
	if not get_build_menu_rect().has_point(mouse_pos):
		return false

	for option_data: Dictionary in build_menu_options:
		var option_rect: Rect2 = option_data["rect"] as Rect2
		if not option_rect.has_point(mouse_pos):
			continue

		var building_id: String = option_data["building_id"] as String
		select_building_type(building_id)
		is_build_menu_open = false
		return true

	return true

# A press meant to stop the clock, just after the game stopped it for a decision, used to start it again.
const STOPPED_ITSELF_MSEC: int = 700
var stopped_itself_at: int = -STOPPED_ITSELF_MSEC

func toggle_pause() -> void:
	if simulation_clock.is_paused and Time.get_ticks_msec() - stopped_itself_at < STOPPED_ITSELF_MSEC:
		return
	simulation_clock.toggle_pause()

func apply_time_control_action(action: String):
	if action == "toggle_pause":
		toggle_pause()
	elif action == "speed_1x":
		simulation_clock.set_speed_by_index(0)
	elif action == "speed_3x":
		simulation_clock.set_speed_by_index(1)
	elif action == "speed_10x":
		simulation_clock.set_speed_by_index(2)
	elif action == "speed_30x":
		simulation_clock.set_speed_by_index(3)

func handle_simulation_speed_key_event(key_event: InputEventKey) -> bool:
	if not key_event.pressed or key_event.echo:
		return false

	var keycode: int = key_event.keycode
	var physical_keycode: int = key_event.physical_keycode
	var unicode_value: int = key_event.unicode

	if keycode == KEY_SPACE or physical_keycode == KEY_SPACE:
		toggle_pause()
	elif is_building_key(keycode, physical_keycode, unicode_value, KEY_1, 49):
		simulation_clock.set_speed_by_index(0)
	elif is_building_key(keycode, physical_keycode, unicode_value, KEY_2, 50):
		simulation_clock.set_speed_by_index(1)
	elif is_building_key(keycode, physical_keycode, unicode_value, KEY_3, 51):
		simulation_clock.set_speed_by_index(2)
	elif is_building_key(keycode, physical_keycode, unicode_value, KEY_4, 52):
		simulation_clock.set_speed_by_index(3)
	else:
		return false

	queue_redraw()
	return true

func handle_region_trade_key_event(key_event: InputEventKey) -> bool:
	if current_view != VIEW_REGION:
		return false

	if trade_menu.handle_key_event(key_event, cities):
		queue_redraw()
		return true

	return false

func try_handle_trade_city_click(mouse_pos: Vector2):
	var city_index: int = get_city_index_at_position(mouse_pos)
	if city_index == -1:
		queue_redraw()
		return

	trade_menu.handle_city_selection(city_index, cities)

	queue_redraw()

func create_trade_route_from_menu_if_ready():
	if not trade_menu.has_pending_route():
		return

	var route_data: Dictionary = trade_menu.consume_pending_route_data()
	var source_index: int = int(route_data["source"])
	var destination_index: int = int(route_data["destination"])
	var resource_name: String = route_data["resource"] as String
	var amount: int = int(route_data["amount"])
	var route: TradeRoute = TradeRoute.new(trade_routes.size(), source_index, destination_index, resource_name, amount)
	trade_routes.append(route)

func try_return_to_region(_mouse_pos: Vector2):
	current_view = VIEW_REGION
	selected_city_index = -1
	# Buildings added in the town view show on the regional map.
	notify_region_map_changed()
	city_building_overlay.clear()
	city_hovered_tile = Vector2i(-1, -1)
	if household_debug_inspector != null:
		household_debug_inspector.visible = false
	queue_redraw()

func is_inside_city_map(x: int, y: int) -> bool:
	return x >= 0 and x < CITY_MAP_WIDTH and y >= 0 and y < CITY_MAP_HEIGHT

func is_inside_city_sidebar(mouse_pos: Vector2) -> bool:
	return get_city_sidebar_rect().has_point(mouse_pos)

func try_handle_building_click_at_tile(tile_pos: Vector2i, toggle_maintenance: bool) -> bool:
	if selected_city_index < 0 or selected_city_index >= cities.size():
		return false
	if not is_inside_city_map(tile_pos.x, tile_pos.y):
		return false

	var city: City = cities[selected_city_index]
	if city_building_overlay.select_building_at_tile(city, tile_pos, toggle_maintenance) or city_building_overlay.select_site_at_tile(city, tile_pos):
		is_placing_building = false
		block_start_tile = Vector2i(-1, -1)
		road_start_tile = Vector2i(-1, -1)
		queue_redraw()
		return true

	return false

func try_handle_building_action_click(mouse_pos: Vector2) -> bool:
	if selected_city_index < 0 or selected_city_index >= cities.size():
		return false
	var city: City = cities[selected_city_index]
	return city_building_overlay.handle_action_click(mouse_pos, city)

func clear_selected_household():
	city_building_overlay.clear()

func handle_clear_selection_key(key_event: InputEventKey) -> bool:
	if current_view != VIEW_CITY:
		return false
	if not key_event.pressed or key_event.echo:
		return false
	if key_event.keycode != KEY_ESCAPE and key_event.physical_keycode != KEY_ESCAPE:
		return false

	is_placing_building = false
	build_strip.put_down()
	is_build_menu_open = false
	block_start_tile = Vector2i(-1, -1)
	road_start_tile = Vector2i(-1, -1)
	town_lens = ""
	clear_selected_household()
	town_sidebar.close_household()
	queue_redraw()
	return true

func handle_build_menu_toggle_key_event(key_event: InputEventKey) -> bool:
	if current_view != VIEW_CITY:
		return false
	if not key_event.pressed or key_event.echo:
		return false
	if not is_letter_key(key_event.keycode, key_event.physical_keycode, KEY_B):
		return false

	is_build_menu_open = not is_build_menu_open
	queue_redraw()
	return true

func handle_building_selection_key_event(key_event: InputEventKey) -> bool:
	if current_view != VIEW_CITY:
		return false
	if not key_event.pressed or key_event.echo:
		return false

	var keycode: int = key_event.keycode
	var physical_keycode: int = key_event.physical_keycode

	if is_letter_key(keycode, physical_keycode, KEY_M):
		if selected_city_index >= 0 and selected_city_index < cities.size():
			cities[selected_city_index].defense.call_militia()
	elif is_letter_key(keycode, physical_keycode, KEY_P):
		select_building_type(TownConstruction.PLOT)
	elif is_letter_key(keycode, physical_keycode, KEY_C):
		select_building_type(TownWoodland.CLEAR)
	elif is_letter_key(keycode, physical_keycode, KEY_F):
		select_building_type(TownFarmland.TILL)
	elif is_letter_key(keycode, physical_keycode, KEY_V):
		select_building_type(TownWoodland.PROTECT)
	elif is_letter_key(keycode, physical_keycode, KEY_G):
		select_building_type(TownConstruction.ROAD)
	elif is_letter_key(keycode, physical_keycode, KEY_K) and selected_city_index >= 0 and selected_city_index < cities.size() and cities[selected_city_index].influence.enabled:
		select_building_type(TownInfluence.WORK_GROUND)
	elif is_letter_key(keycode, physical_keycode, KEY_N):
		select_building_type(HomeSites.TOOL_LAND)
	elif is_letter_key(keycode, physical_keycode, KEY_Z):
		# The map's next lens, and after the last the plain map (SidebarPlanningPage.LENS_KEY).
		town_lens = TownLenses.next_lens(town_lens)
	elif is_letter_key(keycode, physical_keycode, KEY_L):
		# The families page, and back to the overview.
		town_sidebar.show_tab(TownSidebar.TAB_OVERVIEW if town_sidebar.tab == TownSidebar.TAB_FAMILIES else TownSidebar.TAB_FAMILIES)
	elif keycode == KEY_TAB or physical_keycode == KEY_TAB:
		town_sidebar.cycle_tab(-1 if key_event.shift_pressed else 1)
	else:
		return false

	queue_redraw()
	return true

func select_building_type(building_type: String):
	# With commissions on the player places no building (C2b the commons, C2c families' own): the keys,
	# catalog entries and rows of a building pick up nothing.
	if selected_city_index >= 0 and selected_city_index < cities.size() and TownCommissions.is_retired_tool(cities[selected_city_index], building_type):
		return
	selected_building_type = building_type
	is_placing_building = true
	block_start_tile = Vector2i(-1, -1)
	road_start_tile = Vector2i(-1, -1)
	clear_selected_household()

func is_building_key(keycode: int, physical_keycode: int, unicode_value: int, number_key: int, expected_unicode: int) -> bool:
	if keycode == number_key or physical_keycode == number_key:
		return true
	if unicode_value == expected_unicode:
		return true

	return false

func is_letter_key(keycode: int, physical_keycode: int, letter_key: int) -> bool:
	return keycode == letter_key or physical_keycode == letter_key

# Plans what the build tool holds at the hovered tile. Buildings become construction sites the
# town's families build (TownConstruction); a plot sets land aside for a family home; the road
# tool takes two clicks, one at each end, and plans the road between them; the clearing tool
# takes two clicks, at opposite corners, and marks the woods between for the woodcutters
# (TownWoodland). Paths nobody builds: they wear where people walk (TownLogistics), and a road
# is only quicker ground, used where it is the easiest way.
func try_place_selected_building():
	if selected_city_index < 0 or selected_city_index >= cities.size():
		return
	if not is_inside_city_map(city_hovered_tile.x, city_hovered_tile.y):
		return

	var city: City = cities[selected_city_index]
	if selected_building_type == TownConstruction.ROAD:
		place_road_end(city)
		queue_redraw()
		return
	if is_block_tool(selected_building_type):
		place_block_corner(city)
		queue_redraw()
		return
	if selected_building_type == TownConstruction.PLOT:
		if city.construction.designate_plot(city_hovered_tile) < 0:
			print("Cannot set aside a plot: ", get_building_placement_status(selected_city_index, selected_building_type, city_hovered_tile))
		queue_redraw()
		return

	# A building's tool picked up before commissions came on places nothing (C2b, C2c).
	if TownCommissions.is_retired_tool(city, selected_building_type):
		is_placing_building = false
		queue_redraw()
		return
	var origin: Vector2i = city_hovered_tile
	if is_placing_home_on_plot(city_hovered_tile):
		origin = city.construction.get_plot_at(city_hovered_tile)["tile"]
	if city.construction.request_building(selected_building_type, origin) == null:
		print("Cannot place ", selected_building_type, ": ", get_building_placement_status(selected_city_index, selected_building_type, origin))
	queue_redraw()

func place_road_end(city: City) -> void:
	if road_start_tile.x < 0:
		if city.construction.is_roadable(city_hovered_tile) or (city.local_map[city_hovered_tile.y][city_hovered_tile.x] as Dictionary).get("has_road", false) == true:
			road_start_tile = city_hovered_tile
		return
	var route: Array[Vector2i] = city.construction.plan_road(road_start_tile, city_hovered_tile)
	if route.is_empty() or city.construction.request_road(route) == null:
		print("Cannot lay a road there")
	road_start_tile = Vector2i(-1, -1)

# The road the tool would lay from its first click to the hovered tile.
func get_road_preview(city: City) -> Array[Vector2i]:
	var route: Array[Vector2i] = []
	if not is_placing_building or selected_building_type != TownConstruction.ROAD or road_start_tile.x < 0:
		return route
	if not is_inside_city_map(city_hovered_tile.x, city_hovered_tile.y):
		return route
	return city.construction.plan_road(road_start_tile, city_hovered_tile)

# The clearing and tilling tools mark a block between two clicks.
static func is_block_tool(building_type: String) -> bool:
	return building_type == TownWoodland.CLEAR or building_type == TownWoodland.PROTECT or building_type == TownFarmland.TILL or building_type == TownInfluence.WORK_GROUND or HomeSites.TOOL_LEVELS.has(building_type)

func place_block_corner(city: City) -> void:
	if block_start_tile.x < 0:
		block_start_tile = city_hovered_tile
		return
	if selected_building_type == TownInfluence.WORK_GROUND:
		city.influence.mark_work_ground(block_start_tile, city_hovered_tile)
	elif HomeSites.TOOL_LEVELS.has(selected_building_type):
		HomeSites.mark(city, block_start_tile, city_hovered_tile, int(HomeSites.TOOL_LEVELS[selected_building_type]))
	elif selected_building_type == TownFarmland.TILL:
		var tilled: int = city.farmland.mark_block(block_start_tile, city_hovered_tile)
		town_sidebar.say(city.farmland.describe_why_none(block_start_tile, city_hovered_tile) if tilled == 0 else describe_block(tilled, "to be tilled: families turn it to farmland as they find the time", city.farmland.get_tillable_in_block(block_start_tile, city_hovered_tile).any(city.farmland.is_marked)))
	elif selected_building_type == TownWoodland.PROTECT:
		var kept: int = city.woodland.protect_block(block_start_tile, city_hovered_tile)
		town_sidebar.say("There are no woods there to keep." if kept == 0 else describe_block(kept, "of woods kept: no one may fell them", city.woodland.get_wooded_in_block(block_start_tile, city_hovered_tile).any(func(tile: Vector2i) -> bool: return city.woodland.protected.has(tile))))
	else:
		var felled: int = city.woodland.mark_block(block_start_tile, city_hovered_tile)
		town_sidebar.say("There are no woods there to clear." if felled == 0 else describe_block(felled, "of woods to be cleared: families fell them for timber and firewood", city.woodland.get_wooded_in_block(block_start_tile, city_hovered_tile).any(func(tile: Vector2i) -> bool: return city.woodland.marked.has(tile))))
	block_start_tile = Vector2i(-1, -1)

static func describe_block(tiles: int, what: String, is_marked: bool) -> String:
	return "%d tile%s %s." % [tiles, "" if tiles == 1 else "s", what] if is_marked else "The marks are taken off %d tile%s." % [tiles, "" if tiles == 1 else "s"]

# The block the clearing or tilling tool would mark from its first click to the hovered tile.
func get_block_preview(city: City) -> Rect2i:
	if not is_placing_building and build_strip.is_marking_land():
		return build_strip.get_block(city, city_hovered_tile) if is_inside_city_map(city_hovered_tile.x, city_hovered_tile.y) else Rect2i()
	if not is_placing_building or not is_block_tool(selected_building_type) or block_start_tile.x < 0:
		return Rect2i()
	if not is_inside_city_map(city_hovered_tile.x, city_hovered_tile.y):
		return Rect2i()
	return city.woodland.block_rect(block_start_tile, city_hovered_tile)

# Whether a click would put the chosen home on an open residential plot.
func is_placing_home_on_plot(tile_pos: Vector2i) -> bool:
	if not is_placing_building or BuildingTiers.get_base_type(selected_building_type) != BUILDING_HOUSE:
		return false
	if selected_city_index < 0 or selected_city_index >= cities.size() or not is_inside_city_map(tile_pos.x, tile_pos.y):
		return false
	var plot: Variant = cities[selected_city_index].construction.get_plot_at(tile_pos)
	return plot != null and int(plot["project_id"]) < 0

# After a day: a petition or council opened in the player's town, and the player wants the game to
# stop for it. Returns whether the clock was paused.
func pause_for_new_decision() -> bool:
	if not has_player_city():
		return false
	# Every town of the player's. Where a family keeps it for them, only its people asking for another keeper is theirs to answer.
	# Each town is counted by itself: what a keeper answered isn't new when the town comes back to the player.
	var opened: int = 0
	for town: City in cities:
		if not town.is_player_city():
			continue
		var asked: Array[int] = [KeeperClaims.get_claims_made(town), town.decisions_opened]
		var seen: Array = _asked_by_town.get(town.get_instance_id(), [0, 0])
		_asked_by_town[town.get_instance_id()] = asked
		opened += maxi(0, asked[0] - int(seen[0])) + (0 if TownSteward.is_kept(town) else maxi(0, asked[1] - int(seen[1])))
	var is_new: bool = _decisions_seen >= 0 and opened > 0
	_decisions_seen = maxi(0, _decisions_seen) + opened
	if is_new and auto_pause_decisions:
		if not simulation_clock.is_paused:
			stopped_itself_at = Time.get_ticks_msec()
		simulation_clock.pause()
		return true
	return false

# A whole day at once.
func run_simulation_day():
	finish_day()
	begin_day()
	finish_day()

# As much of the day as fits in `ms` of this frame, and never past its end, so the panel and map see every day whole.
# The same parts in the same order as a day lived at once, so a town comes out the same however its days were cut up.
func live_days(ms: float) -> void:
	if day_runner.is_idle():
		if days_owed <= 0:
			return
		days_owed -= 1
		begin_day()
	day_runner.run(Time.get_ticks_usec() + int(ms * 1000.0))
	if day_runner.is_idle() and pause_for_new_decision():
		days_owed = 0
	# The first family to ask where to build, or to mark its spot, slows the days to 1x, once.
	if day_runner.is_idle() and (FoundingStakes.take_first_ask(get_town_shown()) or GroundMarks.take_first(get_town_shown())) and simulation_clock.get_speed_multiplier() > 1.0:
		simulation_clock.set_speed_by_multiplier(1.0)
		days_owed = 0

# The families' answers to being asked for work stand at the top of the Overview (Bargains).
func show_answers() -> void:
	if town_sidebar != null and not Bargains.get_table(get_town_in_hand()).is_empty():
		town_sidebar.show_tab(TownSidebar.TAB_OVERVIEW)
		town_sidebar.scroll_to(0.0)

# The rest of the day under way, before anything is saved or the player acts.
func finish_day() -> void:
	day_runner.run()

func finish_day_before(event: InputEvent) -> void:
	if not (event is InputEventMouseButton or event is InputEventKey):
		return
	if town_sidebar != null:
		town_sidebar.is_stale = true
	if town_map_view != null and town_map_view.overlay_layer != null:
		town_map_view.overlay_layer.is_stale = true
	if day_runner.is_idle():
		return
	finish_day()
	if pause_for_new_decision():
		days_owed = 0

func begin_day() -> void:
	# The month's turn and the season's, if today begins one, come first (on_calendar_month_changed).
	world_calendar.advance_day()
	day_runner.add_abreast(cities.map(func(city: City) -> Array: return [open_town_day.bind(city), end_town_day.bind(city)]))
	day_runner.add([close_world_day])
	if _save_is_due:
		_save_is_due = false
		day_runner.add([save_the_season])

# Asked for a decision first, so a town saved with a card just opened is loaded paused at it.
func save_the_season() -> Array:
	if pause_for_new_decision():
		days_owed = 0
	captured_towns = []
	return DayRunner.each(cities, func(city: City) -> void: captured_towns.append(GameState.capture_city(city))) + [announce_save]

# The towns as they stand, taken one at a time for the save that follows (GameState.capture).
var captured_towns: Array = []

func announce_save() -> void:
	autosave_due.emit()
	captured_towns = []

func open_town_day(city: City) -> Array:
	if not city.should_tick_simulation():
		return []
	city.day_of_year = world_calendar.get_day_of_year()
	return city.get_day_parts()

func end_town_day(city: City) -> Array:
	return city.get_last_parts() if city.should_tick_simulation() else []

func close_world_day() -> void:
	# A town of the player's newly in danger, that another could stand with, stops the clock wherever they are looking.
	if RealmGuard.advance_day(get_town_places()) and auto_pause_decisions:
		simulation_clock.pause()

	apply_trade_routes()
	for city: City in cities:
		if city.should_tick_simulation():
			city.record_resource_history()

	if current_view == VIEW_CITY:
		queue_redraw()

func on_calendar_month_changed(_calendar: Calendar):
	day_runner.add_abreast(range(cities.size()).map(func(city_index: int) -> Array: return [open_town_month.bind(cities[city_index], city_index)]))
	day_runner.add([turn_world_month, turn_realm_month])

func open_town_month(city: City, city_index: int) -> Array:
	return city.get_month_parts(city_index) if city.should_tick_simulation() else []

func turn_world_month() -> Array:
	var parts: Array = TownFront.get_month_parts(world_map_data, get_town_places(), world_calendar.get_elapsed_years(), world_calendar.current_month)
	return parts + [func() -> Array: return SisterTowns.get_month_parts(get_town_places(), world_calendar.current_month)]

func turn_realm_month() -> Array:
	var gone: Array[City] = []
	return Realm.get_month_parts(get_town_places(), gone) + [close_realm_month.bind(gone)]

func close_realm_month(gone: Array[City]) -> void:
	hear_from_the_realm(gone)
	# Growing towns change size on the regional map; it is redrawn only while shown.
	if current_view == VIEW_REGION:
		notify_region_map_changed()

# A town that has just refused the player, or gone its own way, stops the clock, whoever keeps the seat.
func hear_from_the_realm(gone: Array[City]) -> void:
	if auto_pause_decisions and (not gone.is_empty() or cities.any(func(city: City) -> bool: return Realm.has_just_refused(city))):
		simulation_clock.pause()
	if current_view == VIEW_CITY and selected_city_index >= 0 and gone.has(cities[selected_city_index]):
		try_return_to_region(Vector2.ZERO)
	for town: City in gone:
		let_town_go(town)

# Where the player's towns stand in the world, for its wars (TownFront).
func get_town_places() -> Array[Dictionary]:
	var places: Array[Dictionary] = []
	if regional_terrain == null:
		return places
	for city: City in cities:
		if city.is_player_city() and city.global_site.x >= 0:
			places.append({"city": city, "position": regional_terrain.tile_center_to_world(city.global_site), "region": regional_terrain.region_id_at_tile(city.global_site)})
	return places

# Saved once the season's first day has been lived, never in the middle of one.
var _save_is_due: bool = false

func on_calendar_season_changed(calendar: Calendar):
	_save_is_due = true
	day_runner.add([turn_season.bind(calendar)])

func turn_season(calendar: Calendar) -> void:
	for city_index in range(cities.size()):
		var city: City = cities[city_index]
		if city.should_tick_simulation():
			city.advance_household_birth_rolls_season(calendar, city_index)

	print("Season changed: ", calendar.get_current_season(), " - Year ", calendar.current_year)

func apply_trade_routes():
	for route: TradeRoute in trade_routes:
		var source_index: int = route.source_city_id
		var destination_index: int = route.destination_city_id

		if source_index < 0 or source_index >= cities.size():
			continue
		if destination_index < 0 or destination_index >= cities.size():
			continue

		var source_city: City = cities[source_index]
		var destination_city: City = cities[destination_index]
		if not source_city.is_controllable_city() or not destination_city.is_controllable_city():
			continue
		route.transfer_tick(source_city, destination_city)

func get_preferred_worker_for_building(building_type: String) -> String:
	building_type = BuildingTiers.get_base_type(building_type)
	if building_type == BUILDING_FARM:
		return WORK_PREF_AGRARIAN
	if building_type == BUILDING_WOODCUTTER or building_type == BUILDING_TOOLMAKER:
		return WORK_PREF_INDUSTRIAL

	return WORK_PREF_NEUTRAL

func is_valid_building_placement(city_index: int, building_type: String, origin: Vector2i) -> bool:
	var result: Dictionary = get_building_placement_result(city_index, building_type, origin)
	return result["is_valid"] == true

func get_building_placement_status(city_index: int, building_type: String, origin: Vector2i) -> String:
	var result: Dictionary = get_building_placement_result(city_index, building_type, origin)
	return result["message"] as String

# Whether the build tool may plan here. Materials are not needed yet: a site waits for them.
func get_building_placement_result(city_index: int, building_type: String, origin: Vector2i) -> Dictionary:
	var city: City = cities[city_index]
	if is_block_tool(building_type):
		return get_block_result(city, origin)
	return city.construction.validate(building_type, origin)

# The clearing tool may start anywhere; its block must hold woods.
func get_block_result(city: City, origin: Vector2i) -> Dictionary:
	var footprint: Array[Vector2i] = [origin]
	if selected_building_type == TownInfluence.WORK_GROUND:
		return building_placement.make_result(true, "Valid placement: click %s corner of the ground families may open work on (all marked: unmark)" % ("one" if block_start_tile.x < 0 else "the opposite"), footprint)
	if HomeSites.TOOL_LEVELS.has(selected_building_type):
		var corner: String = "one" if block_start_tile.x < 0 else "the opposite"
		match selected_building_type:
			HomeSites.TOOL_CLEAR:
				return building_placement.make_result(true, "Valid placement: click %s corner of the land to stop setting aside for homes" % corner, footprint)
			HomeSites.TOOL_PREFERRED:
				return building_placement.make_result(true, "Valid placement: click %s corner of the land the community would rather families build on (all marked: unmark)" % corner, footprint)
		return building_placement.make_result(true, "Valid placement: click %s corner of the land set aside for homes (all marked: unmark)" % corner, footprint)
	if block_start_tile.x < 0:
		return building_placement.make_result(true, "Valid placement: click one corner of the " + ("land to till" if selected_building_type == TownFarmland.TILL else "woods to keep" if selected_building_type == TownWoodland.PROTECT else "woods to clear"), footprint)
	if selected_building_type == TownFarmland.TILL:
		var open: int = city.farmland.get_tillable_in_block(block_start_tile, origin).size()
		if open == 0:
			return building_placement.make_result(false, city.farmland.describe_why_none(block_start_tile, origin), footprint)
		return building_placement.make_result(true, "Valid placement: click the opposite corner (%d tiles to till; all marked: unmark)" % open, footprint)
	var woods: int = city.woodland.get_wooded_in_block(block_start_tile, origin).size()
	if woods == 0:
		return building_placement.make_result(false, "No woods in that block", footprint)
	if selected_building_type == TownWoodland.PROTECT:
		return building_placement.make_result(true, "Valid placement: click the opposite corner (%d wooded tiles to keep; all kept: lift)" % woods, footprint)
	return building_placement.make_result(true, "Valid placement: click the opposite corner (%d wooded tiles; all marked: unmark)" % woods, footprint)

func get_building_size(building_type: String) -> Vector2i:
	if is_block_tool(building_type) or building_type == TownConstruction.ROAD:
		return Vector2i.ONE
	if building_type == TownConstruction.PLOT:
		return TownConstruction.PLOT_SIZE
	return building_placement.get_building_size(building_type)

func get_new_house_work_preference(building_type: String) -> String:
	if building_type != BUILDING_HOUSE:
		return WORK_PREF_NEUTRAL
	if rng.randi_range(0, 1) == 0:
		return WORK_PREF_AGRARIAN
	return WORK_PREF_INDUSTRIAL

func _ensure_household_debug_inspector() -> void:
	if household_debug_inspector != null:
		return

	var inspector_script: Script = preload("res://scripts/ui/household_debug_inspector.gd")
	household_debug_inspector = inspector_script.new() as Control
	add_child(household_debug_inspector)
	household_debug_inspector.visible = false
	household_debug_inspector.set_city(get_household_debug_city())

func get_inspected_household() -> Household:
	var city: City = get_household_debug_city()
	if city == null:
		return null
	var building_index: int = city_building_overlay.inspected_building_index
	if building_index < 0 or building_index >= city.buildings.size():
		return null
	if not city.buildings[building_index].is_house():
		return null
	return city.get_household_for_building_id(building_index)

func get_household_debug_city():
	if current_view != VIEW_CITY:
		return null
	if selected_city_index >= 0 and selected_city_index < cities.size():
		return cities[selected_city_index]

	return null

func _draw():
	if current_view == VIEW_WORLD:
		return
	if current_view == VIEW_CITY:
		draw_city_view()
		return

	if region_map_view != null:
		# The landscape, towns, and founding marks are drawn by region_map_view.
		sync_region_map_view()
		draw_trade_routes()
	else:
		for y in range(region_map_size.y):
			for x in range(region_map_size.x):
				draw_tile(x, y)

		draw_roads()
		draw_trade_routes()
		draw_fords()
		draw_cities()
		draw_pending_founding_site()
		draw_hover()
	draw_inspector_panel()
	draw_trade_menu_popup()
	draw_site_hint()
	draw_founding_dialog()
	draw_city_resource_tooltip()
	draw_top_bar()

func draw_tile(x: int, y: int):
	var pos: Vector2 = Vector2(x * TILE_SIZE, y * TILE_SIZE)
	var rect: Rect2 = Rect2(pos, Vector2(TILE_SIZE - 1, TILE_SIZE - 1))
	var tile: Dictionary = tiles[y][x] as Dictionary

	TerrainVisuals.draw_region_tile(self, rect, tile, Vector2i(x, y))

func draw_roads():
	for road: Array in roads:
		var path: Array = road
		for i in range(path.size() - 1):
			var start_tile: Vector2 = path[i] as Vector2
			var end_tile: Vector2 = path[i + 1] as Vector2
			var start_center: Vector2 = tile_to_center(start_tile)
			var end_center: Vector2 = tile_to_center(end_tile)
			MapElementVisuals.draw_road_segment(self, start_center, end_center)

func draw_trade_routes():
	for route: TradeRoute in trade_routes:
		if not route.active:
			continue

		var source_index: int = route.source_city_id
		var destination_index: int = route.destination_city_id
		if source_index < 0 or source_index >= cities.size():
			continue
		if destination_index < 0 or destination_index >= cities.size():
			continue

		var source_city: City = cities[source_index]
		var destination_city: City = cities[destination_index]
		var source_tile: Vector2 = source_city.tile
		var destination_tile: Vector2 = destination_city.tile
		var source_center: Vector2 = region_map_to_screen(tile_to_center(source_tile))
		var destination_center: Vector2 = region_map_to_screen(tile_to_center(destination_tile))

		MapElementVisuals.draw_trade_route(self, source_center, destination_center)

func draw_fords():
	for y in range(region_map_size.y):
		for x in range(region_map_size.x):
			if not tiles[y][x]["has_ford"]:
				continue

			var pos: Vector2 = Vector2(x * TILE_SIZE, y * TILE_SIZE)
			var tile_rect: Rect2 = Rect2(pos, Vector2(TILE_SIZE, TILE_SIZE))
			MapElementVisuals.draw_ford(self, tile_rect)

func draw_cities():
	var font: Font = ThemeDB.fallback_font
	for city_index in range(cities.size()):
		var city: City = cities[city_index]
		var tile_pos: Vector2 = city.tile
		var center: Vector2 = tile_to_center(tile_pos)
		MapElementVisuals.draw_city_marker(self, center, TILE_SIZE, city_index == hovered_city_index, city_index == selected_city_index, city.role)
		draw_city_marker_label(font, city, center)

func draw_city_marker_label(font: Font, city: City, center: Vector2) -> void:
	var label: String = "Neutral"
	var color: Color = VisualStyle.COLOR_MUTED
	if city.is_player_city():
		label = "Player"
		color = VisualStyle.COLOR_UI_TITLE
	elif city.is_debug_city():
		label = "Debug"
		color = VisualStyle.COLOR_WARNING

	draw_string(font, center + Vector2(-22.0, TILE_SIZE * 1.55), label, HORIZONTAL_ALIGNMENT_CENTER, 44.0, 11, color)

func draw_pending_founding_site():
	if not has_pending_founding_tile():
		return

	var marker_pos: Vector2 = Vector2(pending_founding_tile.x * TILE_SIZE, pending_founding_tile.y * TILE_SIZE)
	var marker_rect: Rect2 = Rect2(marker_pos, Vector2(TILE_SIZE, TILE_SIZE))
	MapElementVisuals.draw_founding_site_marker(self, marker_rect)

func draw_top_bar():
	top_bar_action_options.clear()

	var font: Font = UiKit.title_font()
	var font_size: int = 14
	var title_size: int = 18
	var viewport_width: float = max(1100.0, get_viewport_rect().size.x)
	var x: float = 12.0
	var y: float = 26.0

	UiKit.draw_band(self, Rect2(Vector2.ZERO, Vector2(viewport_width, TOP_BAR_HEIGHT)))

	if current_view == VIEW_CITY:
		x = draw_top_bar_button("Back", x, 70.0, {"action": "back_to_region"})
		x += 14.0
	elif world_map_view != null:
		x = draw_top_bar_button("World", x, 74.0, {"action": "open_world_map"})
		x += 14.0

	# The clock's buttons come before anything whose width changes: they slid sideways as the date's words grew, and a
	# press meant for one speed hit another. The lit button is the clock's state, so no label repeats it, and a stopped
	# clock is lit whole in brass: a town standing still must never look like a slow one.
	if has_player_city():
		var speed: String = simulation_clock.get_speed_label()
		x = draw_top_bar_button("Paused" if speed == "Paused" else "Pause", x, 84.0, {"action": "toggle_pause"}, speed == "Paused", "pause")
		for label: String in ["1x", "3x", "10x", "30x"]:
			x = draw_top_bar_button(label, x, 46.0, {"action": "speed_" + label}, speed == label)
		x = draw_top_bar_divider(x + 2.0)

	# Groups, divided by thin rules: where (the town and its stage), when (the date), and the town's
	# status chips. Each takes the room its text needs, so the chips get the rest.
	var in_town: bool = current_view == VIEW_CITY and selected_city_index >= 0 and selected_city_index < cities.size()
	var title: String = get_top_bar_title()
	draw_string(font, Vector2(x, y + 1.0), title, HORIZONTAL_ALIGNMENT_LEFT, 320.0, title_size, UiKit.CREAM)
	x += minf(320.0, UiKit.width_of(font, title, title_size)) + 14.0
	x = draw_top_bar_divider(x)
	var date: String = world_calendar.get_formatted_date()
	draw_string(font, Vector2(x, y), date, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, UiKit.BRASS_LIGHT)
	x += UiKit.width_of(font, date, font_size) + 12.0
	draw_top_bar_button("Menu", get_viewport_rect().size.x - 82.0, 70.0, {"action": "open_menu"})
	top_bar_tooltip_shown = false
	if in_town:
		x = draw_top_bar_divider(x + 2.0)
		draw_town_status_chips(UiKit.body_font(), font_size, cities[selected_city_index], x, y, get_viewport_rect().size.x - 94.0)

func draw_top_bar_divider(x: float) -> float:
	draw_rect(Rect2(Vector2(x, 9.0), Vector2(1.0, TOP_BAR_HEIGHT - 18.0)), Color(UiKit.BRASS, 0.7))
	return x + 12.0

# The town's status at a glance (TownStatusBar): people, free homes, labor, and alerts while they
# matter, with detail on hover.
func draw_town_status_chips(font: Font, font_size: int, city: City, x: float, y: float, max_x: float) -> void:
	var chips: Array[Dictionary] = TownStatusBar.get_chips(city)
	(chips[0]["tooltip"] as Array).append("Agrarian/Industrial homes: " + get_house_preference_count_text(city))
	var drawn: Array[Dictionary] = TownStatusBar.draw_chips(self, font, font_size, chips, x, y, max_x)
	var mouse: Vector2 = get_pointer()
	for chip: Dictionary in drawn:
		var rect: Rect2 = chip["rect"]
		top_bar_action_options.append({"action": "open_page", "tab": chip["tab"], "rect": rect})
		if rect.has_point(mouse):
			TownStatusBar.draw_tooltip(self, font, font_size, chip["tooltip"], Vector2(rect.position.x, TOP_BAR_HEIGHT + 4.0), get_viewport_rect().size.x)
			top_bar_tooltip_shown = true

func get_top_bar_title() -> String:
	if current_view == VIEW_CITY:
		if selected_city_index >= 0 and selected_city_index < cities.size():
			return get_selected_city_name() + " · " + cities[selected_city_index].settlement.get_title()
		return get_selected_city_name() + " Local Map"
	if world_map_data != null and (entered_world_region_id >= 0 or is_continuous_region_map()):
		var region: WorldMapData.Region = get_region_in_view()
		if region != null:
			return region.name

	return "Regional Map"

func draw_top_bar_button(text: String, x: float, width: float, option_data: Dictionary, lit: bool = false, sign: String = "") -> float:
	var button_rect: Rect2 = Rect2(Vector2(x, 7.0), Vector2(width, 26.0))
	var stored_option: Dictionary = option_data.duplicate()
	stored_option["rect"] = button_rect
	top_bar_action_options.append(stored_option)
	UiKit.draw_button(self, button_rect, text if sign == "" else "    " + text, UiKit.BAR, {"chosen": lit, "mouse": get_pointer()})
	if sign == "pause":
		var ink: Color = UiKit.INK if lit else UiKit.CREAM
		draw_rect(Rect2(x + 10.0, 14.0, 3.0, 12.0), ink)
		draw_rect(Rect2(x + 16.0, 14.0, 3.0, 12.0), ink)
	return x + width + 5.0

func draw_city_view():
	var font: Font = ThemeDB.fallback_font
	var font_size: int = 14

	# The town itself is drawn by town_map_view, and the sidebar by town_sidebar, under these panels.
	if selected_city_index < 0 or selected_city_index >= cities.size():
		draw_string(font, Vector2(24, 82), "No city map selected.", HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, VisualStyle.COLOR_UI_TEXT)
		draw_top_bar()
		return

	build_strip.draw(self, get_town_map_screen_rect(), cities[selected_city_index], city_hovered_tile, get_pointer(), day_runner.is_idle())
	draw_building_overlay(font, font_size)
	draw_build_menu(font, font_size)
	if is_charter_open():
		charter_window.draw(self, Rect2(0.0, TOP_BAR_HEIGHT, get_viewport_rect().size.x, get_viewport_rect().size.y - TOP_BAR_HEIGHT), cities[selected_city_index], get_pointer())
	draw_top_bar()
	if is_evening_open():
		evening_window.draw(self, get_viewport_rect(), cities[selected_city_index], get_pointer())

func get_placement_status_message() -> String:
	if not is_placing_building:
		return "Placement off"

	var message: String = "Move over the city map to place."
	if selected_building_type == TownConstruction.ROAD and road_start_tile.x >= 0:
		return "Valid placement: click where the road ends"

	if selected_city_index >= 0 and selected_city_index < cities.size() and is_inside_city_map(city_hovered_tile.x, city_hovered_tile.y):
		message = get_building_placement_status(selected_city_index, selected_building_type, city_hovered_tile)
		var cost: Dictionary = building_placement.get_building_cost(selected_building_type)
		if is_placement_ok_message(message) and not cities[selected_city_index].construction.can_supply(cost):
			message += " (waits for materials)"

	return message

func is_placement_ok_message(message: String) -> bool:
	return message.begins_with("Valid placement") or message.begins_with("On a residential plot")

# Tall enough for the whole catalog: a header, each category's label, and a row per entry.
func get_build_menu_rect() -> Rect2:
	var catalog: Array[Dictionary] = BuildMenuHelper.get_tools(cities[selected_city_index] if selected_city_index >= 0 and selected_city_index < cities.size() else null)
	var categories: Dictionary = {}
	for entry: Dictionary in catalog:
		categories[entry["category"]] = true
	return Rect2(Vector2(16.0, TOP_BAR_HEIGHT + 16.0), Vector2(330.0, 48.0 + categories.size() * 17.0 + catalog.size() * 22.0))

func draw_build_menu(font: Font, font_size: int):
	build_menu_options.clear()
	if not is_build_menu_open:
		return

	var menu_rect: Rect2 = get_build_menu_rect()
	var text_x: float = menu_rect.position.x + 12.0
	var y: float = menu_rect.position.y + 24.0
	var current_category: String = ""

	UiKit.draw_panel(self, menu_rect)
	draw_string(UiKit.title_font(), Vector2(text_x, y), "Build Menu", HORIZONTAL_ALIGNMENT_LEFT, menu_rect.size.x - 24.0, 16, VisualStyle.COLOR_UI_SECTION_HEADER)
	y += 24.0

	for building_data: Dictionary in BuildMenuHelper.get_tools(cities[selected_city_index] if selected_city_index >= 0 and selected_city_index < cities.size() else null):
		var category: String = str(building_data["category"])
		if category != current_category:
			current_category = category
			draw_string(font, Vector2(text_x, y), category, HORIZONTAL_ALIGNMENT_LEFT, menu_rect.size.x - 24.0, max(10, font_size - 1), VisualStyle.COLOR_MUTED)
			y += 17.0

		var building_id: String = str(building_data["id"])
		var display_name: String = str(building_data["display_name"])
		var option_rect: Rect2 = Rect2(Vector2(text_x, y - 13.0), Vector2(menu_rect.size.x - 24.0, 19.0))
		var option_color: Color = VisualStyle.COLOR_UI_BUTTON_DISABLED
		var label_color: Color = VisualStyle.COLOR_UI_TEXT
		if building_id == selected_building_type and is_placing_building:
			option_color = VisualStyle.COLOR_UI_BUTTON_ACTIVE
			label_color = UiKit.CREAM

		var cost_text: String = building_placement.get_cost_text(building_placement.get_building_cost(building_id))
		var label: String = display_name + "  " + cost_text
		var stored_option: Dictionary = {"rect": option_rect, "building_id": building_id}
		build_menu_options.append(stored_option)

		draw_rect(option_rect, option_color)
		draw_rect(option_rect, VisualStyle.COLOR_UI_OPTION_BORDER, false, VisualStyle.OPTION_BORDER_WIDTH)
		draw_string(font, Vector2(text_x + 5.0, y), label, HORIZONTAL_ALIGNMENT_LEFT, menu_rect.size.x - 34.0, font_size, label_color)
		y += 22.0

func get_building_display_name(building_type: String) -> String:
	if BuildingTiers.is_tier0(building_type) or BuildingTiers.DISPLAY_NAMES.has(building_type):
		return BuildingTiers.get_display_name(building_type)
	if building_type == BUILDING_HOUSE:
		return "House"
	if building_type == BUILDING_FARM:
		return "Farm"
	if building_type == BUILDING_WOODCUTTER:
		return "Woodcutter"
	if building_type == BUILDING_TOOLMAKER:
		return "Toolmaker"
	if building_type == BUILDING_QUARRY:
		return "Quarry"
	if building_type == BUILDING_STONECUTTER:
		return "Stonecutter"
	if building_type == BUILDING_BRICKWORKS:
		return "Brickworks"
	if building_type == BUILDING_LIME_KILN:
		return "Lime Kiln"
	if building_type == BUILDING_MORTAR_YARD:
		return "Mortar Yard"
	if building_type == BUILDING_MASON_YARD:
		return "Mason Yard"
	if building_type == BUILDING_SCULPTOR:
		return "Sculptor"
	if building_type == BUILDING_CARVER:
		return "Carver"
	if building_type == BUILDING_TILEWORKS:
		return "Tileworks"
	if building_type == BUILDING_PAVER_YARD:
		return "Paver Yard"
	if HomeSites.TOOL_NAMES.has(building_type):
		return HomeSites.TOOL_NAMES[building_type]
	if building_type == BUILDING_STOREHOUSE or building_type == TownConstruction.ROAD or building_type == TownConstruction.PLOT or is_block_tool(building_type):
		return BuildMenuHelper.get_display_name(building_type)

	return building_type

func get_house_preference_count_text(city: City) -> String:
	var counts: Dictionary = city.get_household_counts_by_preference()
	var agrarian_houses: int = int(counts[WORK_PREF_AGRARIAN])
	var industrial_houses: int = int(counts[WORK_PREF_INDUSTRIAL])
	return str(agrarian_houses) + "/" + str(industrial_houses)

func draw_building_overlay(font: Font, font_size: int):
	if selected_city_index < 0 or selected_city_index >= cities.size():
		return
	var city: City = cities[selected_city_index]
	city_building_overlay.bounds = get_town_map_screen_rect()
	city_building_overlay.draw(self, font, font_size, city)

func get_selected_city_name() -> String:
	if selected_city_index < 0 or selected_city_index >= cities.size():
		return "City"

	var city: City = cities[selected_city_index]
	return city.name

func draw_hover():
	if not is_inside_map(hovered_tile.x, hovered_tile.y):
		return

	var hover_pos: Vector2 = Vector2(hovered_tile.x * TILE_SIZE, hovered_tile.y * TILE_SIZE)
	var hover_rect: Rect2 = Rect2(hover_pos, Vector2(TILE_SIZE, TILE_SIZE))
	MapElementVisuals.draw_tile_hover_outline(self, hover_rect)

func draw_inspector_panel():
	region_action_options.clear()
	# The founding window has the site's facts itself, and the screen to itself while it is open.
	if founding_dialog.is_open():
		return

	var panel_rect: Rect2 = get_region_inspector_rect()
	var font: Font = UiKit.body_font()
	var font_size: int = 14
	var x: float = panel_rect.position.x + PANEL_PADDING + 4.0
	var width: float = PANEL_WIDTH - (PANEL_PADDING + 4.0) * 2.0
	var region_in_view: WorldMapData.Region = get_region_in_view() if world_map_data != null else null
	UiKit.draw_panel(self, panel_rect, false)
	draw_string(UiKit.title_font(), Vector2(x, panel_rect.position.y + 32.0), region_in_view.name if region_in_view != null else "The land", HORIZONTAL_ALIGNMENT_LEFT, width, 21, UiKit.INK)

	var y: float = panel_rect.position.y + 56.0
	if region_in_view != null:
		var kingdom: WorldMapData.Kingdom = world_map_data.get_kingdom(region_in_view.owner_kingdom_id)
		var status: String = "Held by " + kingdom.name if kingdom != null else ("Contested frontier" if region_in_view.is_contested() else "Open frontier")
		y = draw_sidebar_like_line(UiKit.story_font(), font_size, "%s. %s, %s." % [status, region_in_view.climate, region_in_view.landscape.to_lower()], x, y, width, UiKit.INK_SOFT)
	UiKit.draw_rule(self, x, y - 8.0, width)
	y += 14.0
	if is_choosing_site():
		y = draw_region_section_title(font, get_founding_prompt_text(), x, y)
	if is_choosing_site() and not has_pending_founding_tile():
		y = draw_good_places(font, font_size, x, y, width)
	if has_pending_founding_tile():
		y = draw_chosen_site(font, font_size, x, y, width)
	if not pending_settlers.is_empty():
		y = draw_region_action_option(font, font_size, "Keep the settlers home", x, y + 4.0, width, {"action": "keep_settlers_home"}, UiKit.QUIET)
	# What is under the pointer comes last, so that nothing above it moves away from a hand on its way there.
	if not has_pending_founding_tile():
		if is_choosing_site() or not pending_settlers.is_empty():
			UiKit.draw_rule(self, x, y, width)
			y += 24.0
		y = draw_region_section_title(font, "Under the pointer", x, y)
		if is_known_land(hovered_tile):
			y = draw_region_hover_summary(font, font_size, x, y, width)
		else:
			y = draw_sidebar_like_line(font, font_size, "Point at the land to see what it holds.", x, y, width, UiKit.INK_SOFT)
		y = maxf(y, panel_rect.position.y + 200.0) + 10.0

	# Nothing to trade between before there is a town.
	if not has_player_city():
		return
	y = realm_list.draw(self, cities, x, y, width, panel_rect.end.y - TRADE_ROUTES_HEIGHT, region_action_options)
	y += 24.0
	y = draw_region_section_title(font, "Trade routes", x, y)
	y = draw_region_action_option(font, font_size, "Trade", x, y, width, {"action": "new_trade_route"}, UiKit.CHOICE)
	y += 8.0
	draw_trade_route_summaries(font, font_size, x, y, width)

# Room under the towns for the trade button and the first routes.
const TRADE_ROUTES_HEIGHT: float = 150.0

# The site chosen: what is hardest about it, what it gives, and the way on.
func draw_chosen_site(font: Font, font_size: int, x: float, y: float, width: float) -> float:
	y = draw_sidebar_like_line(UiKit.story_font(), 15, RegionTileDisplayHelper.describe_site_character(pending_site_profile), x, y, width, UiKit.INK_SOFT) + 2.0
	if not last_surveyed_site.is_empty():
		var concern: Dictionary = SiteSurvey.get_first_concern(last_surveyed_site)
		var rows: float = UiKit.height_of(font, str(concern["text"]), width - 74.0, 13, 16.0)
		var box: Rect2 = Rect2(x - 4.0, y - 12.0, width + 8.0, maxf(66.0, rows + 34.0))
		draw_rect(box, Color(0.955, 0.845, 0.640) if not concern["grave"] else Color(0.935, 0.765, 0.660))
		draw_rect(box, UiKit.BRASS if not concern["grave"] else VisualStyle.COLOR_WARNING, false, 1.5)
		UiKit.draw_icon(self, str(concern["icon"]), Rect2(box.position + Vector2(6.0, 8.0), Vector2(50.0, 50.0)))
		var word_y: float = UiKit.write(self, UiKit.title_font(), str(concern["title"]), x + 62.0, box.position.y + 5.0, width - 66.0, 15, UiKit.INK, 20.0)
		UiKit.write(self, font, str(concern["text"]), x + 62.0, word_y, width - 66.0, 13, UiKit.INK, 16.0)
		y = box.end.y + 8.0
		for fact: Dictionary in FoundingDialog.get_site_facts(last_surveyed_site, pending_site_survey):
			y = UiKit.draw_fact(self, fact["icon"], fact["label"], fact["value"], x, y, width, 112.0, UiKit.INK if fact["good"] else VisualStyle.COLOR_WARNING)
		y += 22.0
	if region_map_view != null:
		y = draw_sidebar_like_line(font, 13, "The gold circle on the map is the town's land.", x, y, width, UiKit.INK_SOFT) + 6.0
	if can_found_player_city():
		var prepared: int = FoundingDialog.count_prepared(pending_founding_trades) if pending_settlers.is_empty() else 0
		y = draw_region_action_option(font, font_size, "Prepare the founding" if pending_settlers.is_empty() else "Look it over and send them", x, y, width, {"action": "open_founding_dialog"}, UiKit.PRIMARY)
		y = draw_sidebar_like_line(font, 13, "%d families will settle here%s." % [pending_founders.size(), "" if prepared == 0 else ", %d with a trade you chose" % prepared], x, y, width, UiKit.INK_SOFT)
	return draw_region_action_option(font, font_size, "Look elsewhere  (right-click)", x, y, width, {"action": "look_elsewhere"}, UiKit.QUIET)

# The recommended places (FirstSites), numbered as their markers on the map are, and how to choose any other.
func draw_good_places(font: Font, font_size: int, x: float, y: float, width: float) -> float:
	if region_founding_sites.is_empty() and not pending_settlers.is_empty():
		return draw_sidebar_like_line(font, font_size, "No town can stand on this land. Move the map to look farther. The farther they go, the more of the town's food they take for the road.", x, y, width, UiKit.INK)
	var pointed: int = region_map_view.highlighted_site if region_map_view != null else -1
	for index in range(first_sites.found.size()):
		var place: Dictionary = first_sites.found[index]
		var why: String = str(place["why"])
		var card: Rect2 = Rect2(x - 4.0, y - 10.0, width + 8.0, 36.0 + UiKit.height_of(font, why, width - 46.0, 13, 16.0))
		var lit: bool = index == pointed
		draw_rect(card, UiKit.GREEN if lit else UiKit.PAPER_LIGHT)
		draw_rect(card, UiKit.BRASS_LIGHT if lit else UiKit.RULE, false, 2.0 if lit else 1.0)
		UiKit.draw_shield(self, card.position + Vector2(20.0, 22.0), 13.0, str(index + 1), UiKit.BRASS_LIGHT if lit else UiKit.GREEN, UiKit.INK if lit else UiKit.CREAM)
		draw_string(UiKit.title_font(), Vector2(x + 38.0, y + 10.0), FirstSites.NAMES[place["kind"]], HORIZONTAL_ALIGNMENT_LEFT, width - 42.0, 16, UiKit.CREAM if lit else UiKit.INK)
		UiKit.write(self, font, why, x + 38.0, y + 17.0, width - 46.0, 13, UiKit.CREAM_SOFT if lit else UiKit.INK_SOFT, 16.0)
		region_action_options.append({"action": "choose_good_place", "tile": place["tile"], "place": index, "rect": card})
		y = card.end.y + 16.0
	if first_sites.is_looking():
		y = draw_sidebar_like_line(UiKit.story_font(), 15, "Your people are looking over the land for good places...", x, y + 6.0, width, UiKit.INK) + 4.0
	return draw_sidebar_like_line(font, 13, "%s any ground with a pale dot: a town can stand there. Rest the pointer on the land to see why or why not." % ("Click" if first_sites.found.is_empty() else "These are your people's picks. You can also click"), x, y + 6.0, width, UiKit.INK_SOFT)

func draw_trade_route_summaries(font: Font, font_size: int, x: float, y: float, width: float) -> float:
	if trade_routes.is_empty():
		return draw_sidebar_like_line(font, font_size, "No active routes.", x, y, width, VisualStyle.COLOR_MUTED)

	for route_index in range(trade_routes.size()):
		var route: TradeRoute = trade_routes[route_index]
		var summary: String = get_trade_route_summary(route)
		y = draw_sidebar_like_line(font, font_size, summary, x, y, width, VisualStyle.COLOR_RESOURCE_FOOD)
		if route_index >= 3:
			return draw_sidebar_like_line(font, font_size, "...", x, y, width, VisualStyle.COLOR_MUTED)

	return y

func draw_region_section_title(_font: Font, text: String, x: float, y: float) -> float:
	draw_string(UiKit.title_font(), Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, UiKit.INK)
	return y + 22.0

func draw_region_label_value(font: Font, font_size: int, label: String, value: String, x: float, y: float, width: float, color: Color) -> float:
	draw_string(UiKit.title_font(), Vector2(x, y), label, HORIZONTAL_ALIGNMENT_LEFT, 74.0, font_size, UiKit.INK_SOFT)
	draw_multiline_string(font, Vector2(x + 76.0, y), value, HORIZONTAL_ALIGNMENT_LEFT, width - 76.0, font_size, -1, color)
	return y + maxf(18.0, font.get_multiline_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, width - 76.0, font_size).y + 2.0)

func draw_region_hover_summary(font: Font, font_size: int, x: float, y: float, width: float) -> float:
	var tile: Dictionary = get_land_tile(hovered_tile)
	var city_name: String = get_city_name_at_tile(hovered_tile.x, hovered_tile.y)

	y = draw_region_label_value(font, font_size, "Land", RegionTileDisplayHelper.describe_terrain(tile), x, y, width, UiKit.INK)
	var offer: String = RegionTileDisplayHelper.describe_offer(tile)
	if offer != "":
		y = draw_region_label_value(font, font_size, "Offers", offer, x, y, width, UiKit.INK)
	if city_name != "none":
		y = draw_region_label_value(font, font_size, "Town", city_name, x, y, width, UiKit.INK)
		var city: City = get_city_at_tile(hovered_tile.x, hovered_tile.y)
		if city != null:
			y = draw_region_label_value(font, font_size, "Whose", get_city_role_display_name(city), x, y, width, UiKit.INK)
			y = draw_region_label_value(font, font_size, "Site", city.site_profile.get_tag_text(), x, y, width, UiKit.INK)
	if is_choosing_site():
		y = draw_region_label_value(font, font_size, "A town", get_founding_hover_status_text(hovered_tile).replace(FoundingSiteHelper.VALID_FOUNDING_SITE, "Can stand here"), x, y, width, VisualStyle.COLOR_POSITIVE if is_valid_founding_tile(hovered_tile) else VisualStyle.COLOR_WARNING)
	return y

# Beside the pointer: whether a town can stand there and why not.
func draw_site_hint() -> void:
	if region_map_view == null or not is_choosing_site() or has_pending_founding_tile() or founding_dialog.is_open() or trade_menu.is_open():
		return
	if not site_hint.is_due() or not is_known_land(hovered_tile) or hovered_city_index != -1 or region_map_view.is_dragging or is_over_region_panels(get_pointer()):
		return
	var marked: int = region_map_view.highlighted_site
	var place: Dictionary = first_sites.found[marked] if marked >= 0 and marked < first_sites.found.size() else {}
	# Beside the marker the ground speaks for itself where a click would be refused.
	if region_map_view.get_flag_at(get_pointer()) < 0 and not is_valid_founding_tile(hovered_tile):
		place = {}
	var reason: String = get_founding_tile_invalid_reason(hovered_tile) if place.is_empty() else FoundingSiteHelper.VALID_FOUNDING_SITE
	site_hint.draw(self, reason, place, RegionTileDisplayHelper.describe_offer(get_land_tile(hovered_tile)), get_pointer(), get_region_map_screen_rect())

func get_founding_prompt_text() -> String:
	if not is_choosing_site():
		return "Player town founded."
	if has_pending_founding_tile():
		return "Confirm the chosen site."
	return "Choose a founding site." if pending_settlers.is_empty() else "Choose where your settlers go."

func get_founding_hover_status_text(tile_pos: Vector2i) -> String:
	if not is_choosing_site():
		return "Player town already founded"
	var reason: String = get_founding_tile_invalid_reason(tile_pos)
	if reason == FoundingSiteHelper.VALID_FOUNDING_SITE:
		return "Valid founding site"
	return "Not here: " + reason

func draw_founding_dialog() -> void:
	if not founding_dialog.is_open():
		return
	var site_lines: Array[String] = [RegionTileDisplayHelper.describe_site_character(pending_site_profile)]
	site_lines.append_array(pending_site_survey)
	var settlers: Array[String] = []
	if not pending_settlers.is_empty():
		var home: City = cities[int(pending_settlers["town"])]
		settlers = DaughterTown.describe_party(home, home.get_household_by_id(int(pending_settlers["leader"])))
	var region: WorldMapData.Region = world_map_data.get_region(regional_terrain.region_id_at_tile(local_to_global_tile(pending_founding_tile))) if world_map_data != null and regional_terrain != null else null
	var kingdom: WorldMapData.Kingdom = get_kingdom_holding_tile(pending_founding_tile)
	var names: Dictionary = {}
	for founder: Household in pending_founders:
		names[founder.id] = FamilyNames.get_founder(pending_founding_seed, Vector2(pending_founding_tile), founder.id)
	var viewport_size: Vector2 = get_viewport_rect().size
	founding_dialog.draw(self, Rect2(0.0, TOP_BAR_HEIGHT, viewport_size.x, viewport_size.y - TOP_BAR_HEIGHT), {
		"lines": site_lines, "meaning": pending_site_meaning, "assessment": last_surveyed_site, "founders": pending_founders, "names": names,
		"trades": pending_founding_trades, "settlers": settlers, "mouse": get_pointer(),
		"place": "%s  ·  %s" % [region.name if region != null else "The frontier", kingdom.name if kingdom != null else "under no crown"],
	})

func draw_trade_menu_popup():
	var font: Font = ThemeDB.fallback_font
	trade_menu.draw(self, font, cities, get_viewport_rect().size)

func draw_region_action_option(_font: Font, _font_size: int, text: String, x: float, y: float, width: float, option_data: Dictionary, kind: String = UiKit.CHOICE) -> float:
	var tall: float = 38.0 if kind == UiKit.PRIMARY else 26.0
	var option_rect: Rect2 = Rect2(Vector2(x - 4.0, y - 13.0), Vector2(width + 8.0, tall))
	var stored_option: Dictionary = option_data.duplicate()
	stored_option["rect"] = option_rect
	region_action_options.append(stored_option)
	UiKit.draw_button(self, option_rect if kind != UiKit.QUIET else Rect2(Vector2(x, y - 13.0), Vector2(width, tall)), text, kind, {"mouse": get_pointer(), "size": 16 if kind == UiKit.PRIMARY else 14, "arrow": kind == UiKit.PRIMARY})
	return y + tall + 8.0

func draw_sidebar_like_line(font: Font, font_size: int, text: String, x: float, y: float, width: float, color: Color) -> float:
	return UiKit.write(self, font, text, x, y - 14.0, width, font_size, color) + 14.0

func get_trade_city_label(city_index: int) -> String:
	if city_index < 0 or city_index >= cities.size():
		return "click city"

	var city: City = cities[city_index]
	return city.name

func get_city_role_display_name(city: City) -> String:
	if city == null:
		return "unknown"
	if city.is_neutral_city():
		return "neutral town"
	if city.is_debug_city():
		return "debug city"

	return "player town"

func get_trade_route_summary(route: TradeRoute) -> String:
	var source_label: String = get_trade_city_label(route.source_city_id)
	var destination_label: String = get_trade_city_label(route.destination_city_id)
	return route.get_summary(source_label, destination_label)

func draw_city_resource_tooltip():
	if hovered_city_index < 0 or hovered_city_index >= cities.size():
		return

	var font: Font = ThemeDB.fallback_font
	var font_size: int = 13
	var mouse_pos: Vector2 = get_pointer()
	var tooltip_size: Vector2 = Vector2(230.0, 112.0)
	var tooltip_pos: Vector2 = mouse_pos + Vector2(18.0, 16.0)
	var map_rect: Rect2 = get_region_map_screen_rect()
	var max_x: float = map_rect.end.x - tooltip_size.x - 4.0
	var max_y: float = map_rect.end.y - tooltip_size.y - 4.0
	if max_x < 4.0:
		max_x = 4.0
	if max_y < 4.0:
		max_y = 4.0
	tooltip_pos.x = clamp(tooltip_pos.x, 4.0, max_x)
	tooltip_pos.y = clamp(tooltip_pos.y, 4.0, max_y)

	var city: City = cities[hovered_city_index]
	var resources: Dictionary = city.resources
	var trends: Dictionary = city.get_resource_trends()
	var tooltip_rect: Rect2 = Rect2(tooltip_pos, tooltip_size)
	var text_x: float = tooltip_pos.x + 10.0
	var y: float = tooltip_pos.y + 18.0

	UiKit.draw_paper(self, tooltip_rect, UiKit.PAPER_LIGHT)
	draw_rect(tooltip_rect, UiKit.BRASS, false, 1.0)
	draw_string(UiKit.title_font(), Vector2(text_x, y), city.name, HORIZONTAL_ALIGNMENT_LEFT, tooltip_size.x - 20.0, 15, VisualStyle.COLOR_UI_SECTION_HEADER)
	y += 22.0
	y = draw_city_resource_tooltip_line(font, font_size, "Food", int(resources["food"]), float(trends["food"]), text_x, y, tooltip_size.x)
	y = draw_city_resource_tooltip_line(font, font_size, "Wood", int(resources["wood"]), float(trends["wood"]), text_x, y, tooltip_size.x)
	draw_city_resource_tooltip_line(font, font_size, "Tools", int(resources["tools"]), float(trends["tools"]), text_x, y, tooltip_size.x)

func draw_city_resource_tooltip_line(font: Font, font_size: int, label: String, amount: int, trend: float, x: float, y: float, tooltip_width: float) -> float:
	var text: String = label + ": " + str(amount) + " (" + trend_text(trend) + ") - " + trend_status_text(trend)
	var color: Color = trend_status_color(trend)
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, tooltip_width - 20.0, font_size, color)
	return y + 20.0

func trend_text(trend: float) -> String:
	if abs(trend) < CITY_TREND_STABLE_THRESHOLD:
		return "trend stable"

	var rounded_trend: float = snapped(trend, 0.1)
	var text: String = str(rounded_trend)
	if rounded_trend > 0.0:
		text = "+" + text

	return "trend " + text + "/tick"

func trend_status_text(trend: float) -> String:
	if trend > CITY_TREND_STABLE_THRESHOLD:
		return "Rising"
	if trend < -CITY_TREND_STABLE_THRESHOLD:
		return "Falling"

	return "Stable"

func trend_status_color(trend: float) -> Color:
	if trend > CITY_TREND_STABLE_THRESHOLD:
		return VisualStyle.COLOR_POSITIVE
	if trend < -CITY_TREND_STABLE_THRESHOLD:
		return VisualStyle.COLOR_WARNING

	return VisualStyle.COLOR_UI_TEXT_SOFT

func get_hover_info_lines() -> Array[String]:
	var tile: Dictionary = get_land_tile(hovered_tile)
	var resource: String = tile["resource"] as String
	var city_name: String = get_city_name_at_tile(hovered_tile.x, hovered_tile.y)
	var lines: Array[String] = []

	lines.append("Tile: " + str(hovered_tile.x) + ", " + str(hovered_tile.y))
	lines.append("Terrain: " + str(tile["type"]))
	lines.append("Forest: " + yes_no(tile["has_forest"] == true))
	lines.append("Fertile: " + yes_no(tile["is_fertile"] == true))
	lines.append("Stone: " + yes_no(resource == "stone"))
	lines.append("Iron: " + yes_no(resource == "iron"))
	lines.append("City: " + city_name)
	lines.append("Founding: " + get_founding_hover_status_text(hovered_tile))

	return lines

func get_city_name_at_tile(x: int, y: int) -> String:
	var city: City = get_city_at_tile(x, y)
	if city != null:
		return city.name

	return "none"

func get_city_at_tile(x: int, y: int) -> City:
	for city: City in cities:
		var tile_pos: Vector2 = city.tile
		if int(tile_pos.x) == x and int(tile_pos.y) == y:
			return city

	return null

func yes_no(value: bool) -> String:
	if value:
		return "yes"
	return "no"

func tile_to_center(tile_pos: Vector2) -> Vector2:
	return Vector2(tile_pos.x * TILE_SIZE, tile_pos.y * TILE_SIZE) + Vector2(TILE_SIZE / 2, TILE_SIZE / 2)
