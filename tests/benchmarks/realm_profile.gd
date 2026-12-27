extends SceneTree

# What the pieces of a town's day cost in a saved realm (tests/sim/campaign.gd --keep): each is called for everything it
# is called for in a day, with nothing changed, and the whole is printed in ms a day. For finding what to make cheaper;
# --parts on the campaign itself says which part of the day to look in.
#   --from=<file.save>
#   --days=30   plays that many days instead, for Godot's own profiler (scripts/dev/profile.ps1)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var path: String = ""
	var days: int = 0
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--from="):
			path = argument.get_slice("=", 1)
		elif argument.begins_with("--days="):
			days = int(argument.get_slice("=", 1))
	var state: Dictionary = SaveStore.new().read_state(path) if path.ends_with(".save") else bytes_to_var(FileAccess.get_file_as_bytes(path))
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.world_seed = int(state["world_seed"])
	main.pending_save_state = state
	root.add_child(main)
	for _frame in range(5):
		await process_frame
	for _day in range(3):
		main.run_simulation_day()
	if days > 0:
		DayRunner.in_turn = true
		var began: int = Time.get_ticks_msec()
		for _day in range(days):
			main.run_simulation_day()
		print("[P] %d days, %.0f ms a day" % [days, float(Time.get_ticks_msec() - began) / days])
		quit()
		return
	for town: City in main.cities:
		if not town.is_player_city() or town.households.is_empty():
			continue
		town.open_work()
		var working: Array = town.buildings.filter(func(building: Building) -> bool: return not building.is_house() and building.can_produce())
		print("[P] %s: %d families, %d buildings, %d working" % [town.name, town.households.size(), town.buildings.size(), working.size()])
		var pieces: Dictionary = {
			"skips_work_today": func(b: Building) -> void: town.skips_work_today(b.assigned_household_id),
			"buys_inputs": func(b: Building) -> void: IronLine.buys_inputs(town, b),
			"output_amount": func(b: Building) -> void: town.get_current_building_output_amount(b, -1.0),
			"deposit": func(b: Building) -> void: TownDeposits.draws_on_deposit(b) and TownDeposits.get_left_under(town, b) > 0,
			"worked_out": func(b: Building) -> void: TownDeposits.is_worked_out(town, b),
			"inputs_outworth": func(b: Building) -> void: outworth(town, b),
			"payer": func(b: Building) -> void: town.get_upkeep_payer(b),
			" labour": func(b: Building) -> void: town.get_family_labor_factor(home(town, b)),
			" work_time": func(b: Building) -> void: town.get_work_time_factor(b),
			"  water": func(b: Building) -> void: TownWater.get_share_of(town, b.assigned_household_id),
			"  search": func(b: Building) -> void: FoodSearch.get_share_of(town, b.assigned_household_id),
			"  hired": func(b: Building) -> void: HiredHands.get_share_of(town, b.assigned_household_id),
			"  laws": func(_b: Building) -> void: TownLaws.get_factor(town, "work"),
			"  travel": func(b: Building) -> void: town.logistics.get_travel_share(b),
			" skill": func(b: Building) -> void: HouseholdEconomy.get_output_factor(town, home(town, b), b.type),
			"  craft_ways": func(b: Building) -> void: CraftWays.get_output_factor(town, home(town, b), b.type),
			" ladder": func(b: Building) -> void: HomeLadder.get_output_factor(town, home(town, b)),
			" effort": func(b: Building) -> void: HouseholdEffort.get_output_factor(town, home(town, b)),
			" trample": func(b: Building) -> void: town.logistics.get_field_trample_loss(b),
			" land": func(b: Building) -> void: town.land.get_output_factor(b),
			"  land_reach": func(b: Building) -> void: town.land.get_reach_factor(b) if BuildingTiers.get_base_type(b.type) in ["fisher", "hunter"] else 0.0,
			"  land_field": func(b: Building) -> void: town.land.get_field_yield(b.tile, b.size) * CommonFields.get_yield(town, b) if TownLogistics.is_field(b) else 0.0,
			"  land_felling": func(b: Building) -> void: town.woodland.get_felling_factor(b) if BuildingTiers.get_base_type(b.type) == "woodcutter" else 0.0,
			"  land_wolves": func(b: Building) -> void: town.land.is_wolf_exposed(b),
			"  land_weather": func(b: Building) -> void: TownWeather.get_output_factor(town, b),
			"  r_fill": func(b: Building) -> void: recipes(b, func(recipe: Dictionary) -> void: ProductLines.get_fill(town, recipe)),
			"  r_can_make": func(b: Building) -> void: recipes(b, func(recipe: Dictionary) -> void: ProductLines.can_make(town, b, recipe)),
			"  r_reach": func(b: Building) -> void: recipes(b, func(recipe: Dictionary) -> void: ProductLines.is_in_reach(town, b, recipe)),
			"  r_runs": func(b: Building) -> void: recipes(b, func(recipe: Dictionary) -> void: ProductLines.get_runs(town, b, recipe, 1)),
			"  lacks_props": func(b: Building) -> void: LineNeeds.lacks_props(town, b),
			" gear": func(b: Building) -> void: ProductLines.get_gear_factor(town, b),
			" carts": func(b: Building) -> void: FamilyCarts.get_hands_left(town, home(town, b)),
			" glut": func(b: Building) -> void: FamilyMarket.get_glut_pace(town, b),
			" fed_for_work": func(b: Building) -> void: HiredHands.get_output_factor(town, home(town, b)),
			" percent": func(b: Building) -> void: town.get_worker_output_percent(b),
			"choose_recipe": func(b: Building) -> void: ProductLines.choose_recipe(town, b),
		}
		for piece: String in pieces:
			var from: int = Time.get_ticks_usec()
			for building: Building in working:
				(pieces[piece] as Callable).call(building)
			print("[P]   %-20s %7.2f ms" % [piece, (Time.get_ticks_usec() - from) / 1000.0])
		# The real thing, last, as it changes the town.
		var by_type: Dictionary = {}
		for building: Building in working:
			var from: int = Time.get_ticks_usec()
			town.apply_building_production(building)
			by_type[building.type] = float(by_type.get(building.type, 0.0)) + (Time.get_ticks_usec() - from) / 1000.0
		town.close_work()
		var types: Array = by_type.keys()
		types.sort_custom(func(a: String, b: String) -> bool: return by_type[a] > by_type[b])
		print("[P]   production by kind: %s" % ", ".join(types.slice(0, 10).map(func(type: String) -> String: return "%s %.2f" % [type, by_type[type]])))
	quit()

func home(town: City, building: Building) -> Household:
	return town.get_household_by_id(building.assigned_household_id)

func recipes(building: Building, what: Callable) -> void:
	for recipe: Dictionary in ProductLines.get_recipes(BuildingTiers.get_base_type(building.type)):
		what.call(recipe)

func outworth(town: City, building: Building) -> void:
	var chain: Dictionary = EconomyBalance.PRODUCTION.get(BuildingTiers.get_base_type(building.type), {})
	if not chain.is_empty():
		FamilyMarket.inputs_outworth(town, str(chain["output"]), chain["inputs"], 1)
