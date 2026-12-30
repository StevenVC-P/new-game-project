extends SceneTree

# What the wagons carry (FoundingLoad; docs/FIRST_YEAR.md): each load adds its goods to the founding
# store once, a town founded without the window carries nothing more, and the window offers all four.

var failure_count: int = 0

func _init() -> void:
	for load_id: String in FoundingLoad.ORDER:
		var plain: City = City.new("Plain", Vector2.ZERO, City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
		var city: City = City.new("Loaded", Vector2.ZERO, City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
		FoundingLoad.apply(city, load_id)
		for good: String in ["food", "wood", "tools"]:
			var added: int = int(city.resources[good]) - int(plain.resources[good])
			_check(added == int(FoundingLoad.get_goods(load_id).get(good, 0)), "%s adds its %s (%d)" % [load_id, good, added])
			if added > 0:
				_check(FoundingLoad.describe(load_id).contains("%d %s" % [added, good]), "the window says how much: %s" % FoundingLoad.describe(load_id))
	_check(FoundingLoad.get_goods(FoundingLoad.NONE).is_empty() and FoundingLoad.get_goods("gold").is_empty(), "no load, or an unknown one, adds nothing")
	var dialog: FoundingDialog = FoundingDialog.new()
	_check(dialog.wagon_load == FoundingLoad.NONE, "a founding without the window carries nothing more")
	dialog.open()
	_check(dialog.wagon_load == FoundingLoad.DEFAULT, "the window starts on some of each")
	# What the families bring and what the wagons add come to the first morning's store, for every company.
	for kind: String in FoundingCompany.KINDS:
		dialog.company = {"kind": kind}
		var own: Dictionary = FoundingLoad.get_first_store(FoundingLoad.NONE, dialog.company)
		_check(dialog.describe_carries() == "%d food, %d wood, %d tools" % [own["food"], own["wood"], own["tools"]], "%s: all they bring is told outright" % kind)
		for load_id: String in FoundingLoad.ORDER:
			var store: Dictionary = FoundingLoad.get_first_store(load_id, dialog.company)
			for good: String in store:
				_check(int(store[good]) == int(own[good]) + int(FoundingLoad.get_goods(load_id).get(good, 0)), "%s with %s: the %s adds up" % [kind, load_id, good])
	dialog.wagon_load = FoundingLoad.TIMBER
	dialog.close()
	dialog.open()
	_check(dialog.wagon_load == FoundingLoad.TIMBER, "and keeps what was chosen")
	if failure_count > 0:
		push_error("Founding load validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Founding load validation passed.")
	quit()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error("FAILED: " + message)
