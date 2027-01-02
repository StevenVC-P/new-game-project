extends SceneTree

# What stands in a saved game's own town, what its player marked and what is still waiting: read before
# replaying a playtest. Reads the copy it is given and never writes it.
#   <godot> --headless --path . --script res://tests/sim/save_story.gd -- --save=C:/path/copy.save

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--save="):
			path = argument.trim_prefix("--save=")
	var state: Dictionary = SaveStore.new().read_state(path)
	if state.is_empty() or not state.has("cities"):
		print("[STORY] no town could be read from %s" % path)
		quit(1)
		return
	var city: City = GameState.restore_city(state["cities"][int(state.get("selected_city_index", 0))])
	print("[STORY] %s, day %d, %d families, %d people; the player plans: %s" % [city.name, city.construction.day, city.households.size(), city.get_total_population(), WhoPlans.is_planned(city)])
	print("[STORY] stores: %s" % str(city.resources))
	for building: Building in city.buildings:
		print("[STORY] stands: %s at %s, family %d" % [building.type, building.tile, building.assigned_household_id])
	for project: ConstructionProject in city.construction.projects:
		print("[STORY] going up: %s at %s for family %d, since day %d; needs %s, has %s, work %.1f of %.1f, held up: '%s'" % [project.building_type, project.tile, project.requester_household_id, project.created_day, project.materials_needed, project.materials_delivered, project.work_done, project.work_required, project.blocked_reason])
	for plot: Dictionary in city.construction.plots:
		print("[STORY] plot: %s" % str(plot))
	for household: Household in city.households:
		print("[STORY] family %d %s: %s, %s" % [household.id, city.get_household_label(household.id), household.housing_status, household.initiative_note])
	for key: String in city.founding:
		print("[STORY] founding, %s: %s" % [key, str(city.founding[key]).left(1800)])
	# Every cell feet have worn, as the town map draws it.
	print("[STORY] worn cells: %s" % str(city.logistics.cell_levels).left(6000))
	quit()
