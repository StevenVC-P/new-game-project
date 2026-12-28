class_name TownStatusBar
extends RefCounted

# The town's at-a-glance status in the top bar (owner request, 2026-10-28): people, food in days,
# free homes, and labor always; alerts only while they matter (hunger, families thinking of
# leaving, bandits on the road, a trader in town). Each chip is a small drawn symbol, a short
# number, and a colour for its state, with a line or two of detail on hover. Where there is room the
# number says what it counts ("long"). Other stores stay in
# the sidebar (docs/TOWN_UI.md).

const ICON_SIZE: float = 16.0
const CHIP_HEIGHT: float = 24.0
const CHIP_PADDING: float = 7.0
const CHIP_GAP: float = 6.0

const COLOR_OK: Color = Color(0.965, 0.930, 0.830)
const COLOR_ALERT: Color = Color(1.0, 0.42, 0.36)
const COLOR_CAUTION: Color = Color(0.98, 0.78, 0.32)
const COLOR_GOOD: Color = Color(0.95, 0.86, 0.45)
const COLOR_CHIP: Color = Color(0.055, 0.150, 0.110)
const COLOR_TOOLTIP: Color = Color(0.980, 0.958, 0.900)
const COLOR_BORDER: Color = Color(0.690, 0.530, 0.230)
const COLOR_TEXT: Color = Color(0.150, 0.125, 0.090)
const QUARTERS_SHORT_DAYS: float = 15.0

# The chips for a town, in order: {"icon", "text", "color", "tooltip": Array[String]}.
static func get_chips(city: City) -> Array[Dictionary]:
	var chips: Array[Dictionary] = []
	var resources: Dictionary = city.resources
	var households: int = TownQuarters.get_town_families(city)
	var people: int = TownQuarters.get_town_people(city)
	chips.append({"icon": "people", "tab": "families", "text": "%s · %s" % [TakenTown.format_people(households), TakenTown.format_people(people)], "long": "%s families, %s people" % [TakenTown.format_people(households), TakenTown.format_people(people)], "color": COLOR_OK, "tooltip": ["%s households, %s people" % [TakenTown.format_people(households), TakenTown.format_people(people)]]})
	# Food in days at today's rate, coloured by the town's own food pressure.
	var food: Dictionary = city.get_pressure_summary()["food"]
	var food_days: int = int(floor(float(food["values"]["days_stored"])))
	var food_color: Color = COLOR_ALERT if food["severity"] == "danger" else (COLOR_CAUTION if food["severity"] == "warning" else COLOR_OK)
	var food_lines: Array = ["Food: %d in the town, the common store's and the families' together; %d eaten a day" % [int(resources["food"]), int(resources["food_consumption_rate"])], "About %d days at today's rate (%s)" % [food_days, str(food["status"]).to_lower()]]
	if TownQuarters.get_people(city) > 0:
		# A grown town mostly lives in its quarters, and eats there.
		var larder: Dictionary = TownQuarters.get_larder(city)
		food_days = floori(float(larder["days"]))
		if float(larder["quarter_days"]) < QUARTERS_SHORT_DAYS and food_color == COLOR_OK:
			food_color = COLOR_CAUTION
		food_lines = ["Food: %s in the whole town; %s eaten a day" % [TakenTown.format_people(int(larder["food"])), TakenTown.format_people(int(larder["eaten"]))], "The old town has %d days' worth, the quarters %d" % [floori(float(larder["old_days"])), floori(float(larder["quarter_days"]))]]
	chips.append({"icon": "food", "tab": "overview", "text": "%dd" % food_days, "long": "Food in store: %d days" % food_days, "color": food_color, "tooltip": food_lines})
	var free_homes: int = city.get_empty_house_building_ids().size()
	var blocker: String = HouseholdMigration.get_arrival_blocker(city)
	# Families with no house and houses with no family are two different things, and the first matters more.
	var unhoused: int = SidebarFirstYear.count_unhoused(city)
	chips.append({"icon": "house", "tab": "planning", "text": "%d unhoused" % unhoused if unhoused > 0 else "%d free" % free_homes, "long": "%d without a house" % unhoused if unhoused > 0 else "%d empty home%s" % [free_homes, "" if free_homes == 1 else "s"], "color": COLOR_CAUTION if free_homes == 0 or unhoused > 0 else COLOR_OK, "tooltip": ["Families without a house of their own: %d of %d" % [unhoused, city.households.size()], "Houses standing empty: %d (newcomers need one)" % free_homes, "Newcomers: " + HouseholdMigration.get_arrival_blocker_text(blocker)]})
	var labor: Dictionary = city.get_pressure_summary()["labor"]
	var open_jobs: int = int((labor.get("values", {}) as Dictionary).get("unassigned_jobs", 0))
	var labor_color: Color = COLOR_ALERT if str(labor.get("severity", "")) == "danger" and open_jobs > 1 else (COLOR_CAUTION if str(labor.get("severity", "")) in ["danger", "warning"] else COLOR_OK)
	if TownQuarters.get_people(city) > 0:
		# Its other hands are in the quarters, and the old workshops they left are no loss.
		open_jobs = 0
		labor_color = COLOR_OK
	chips.append({"icon": "labor", "tab": "families", "text": "%d/%d" % [int(resources["assigned_workers"]), int(resources["total_labor_capacity"])], "long": "%d of %d hands at work%s" % [int(resources["assigned_workers"]), int(resources["total_labor_capacity"]), "" if open_jobs == 0 else ", %d job%s open" % [open_jobs, "" if open_jobs == 1 else "s"]], "color": labor_color, "tooltip": ["Labor: %s" % str(labor.get("status", "")), str(labor.get("detail", "")), "%d idle" % int(resources["idle_workers"])]})
	if resources["food_shortage"] == true:
		chips.append({"icon": "hunger", "tab": "overview", "text": "Hungry", "color": COLOR_ALERT, "tooltip": ["Families are going hungry", "Hardship builds; newcomers stay away"]})
	var leaving: int = int(resources.get("households_considering_departure", 0))
	if leaving > 0:
		chips.append({"icon": "leaving", "tab": "families", "text": "%d leaving?" % leaving, "color": COLOR_CAUTION, "tooltip": ["%d famil%s thinking of leaving" % [leaving, "y is" if leaving == 1 else "ies are"], "Ease food, housing, and crowding"]})
	# TOOLW: the outlook's warning, with the same lines as the overview card (tools_outlook). Not while the
	# danger card shows: the tools are already running out.
	if ToolOutlook.is_on(city) and str(city.get_pressure_summary()["tools"]["severity"]) != "danger":
		var outlook: Dictionary = ToolOutlook.read_cached(city)
		if ToolOutlook.shows_card(city, outlook):
			var tooltip: Array[String] = ["Tools will run short"]
			for line in ToolOutlook.get_lines(outlook):
				tooltip.append(str(line))
			chips.append({"icon": "tools", "tab": "overview", "text": ("Tools %d mo" % floori(float(outlook["cover_months"])) if float(outlook["balance"]) < 0.0 else "Tools: winter"), "color": COLOR_CAUTION, "tooltip": tooltip})
	if city.defense.is_band_coming():
		var days: int = maxi(0, city.defense.raid_day - city.construction.day)
		chips.append({"icon": "bandits", "tab": "overview", "text": "%s %dd" % ["Army" if TownFront.is_besieged(city) else "Bandits", days], "color": COLOR_ALERT, "tooltip": ["%s: here in %d days" % ["An army marches on the town" if TownFront.is_besieged(city) else "Bandits on the road", days], "Band %d against guard %d (M: call the militia)" % [city.defense.raid_strength, city.defense.get_guard()]]})
	if city.trade.is_trader_here():
		var stay: int = city.trade.trader_until_day - city.construction.day + 1
		chips.append({"icon": "trader", "tab": "trade", "text": "Trader %dd" % stay, "color": COLOR_GOOD, "tooltip": ["A trader from %s is in town for %d more days" % [city.trade.partner_name, stay], "Click for what it buys and sells"]})
	return chips

static func get_chip_width(font: Font, font_size: int, chip: Dictionary) -> float:
	return CHIP_PADDING * 2.0 + ICON_SIZE + 5.0 + font.get_string_size(str(chip["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x

# Draws chips from x while they fit before max_x (alerts come last, so the most important stay);
# returns each drawn chip's rect alongside it for hover.
static func draw_chips(canvas: CanvasItem, font: Font, font_size: int, chips: Array[Dictionary], x: float, baseline: float, max_x: float) -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	# In full words where they fit. Where the bar is crowded the plainest to read shorten first, and food last.
	var spelled: Array[Dictionary] = []
	var needed: float = 0.0
	for chip: Dictionary in chips:
		spelled.append(chip.merged({"text": chip.get("long", chip["text"])}, true))
		needed += get_chip_width(font, font_size, spelled.back()) + CHIP_GAP
	for icon: String in ["people", "house", "labor", "food"]:
		if x + needed <= max_x:
			break
		for index: int in chips.size():
			if chips[index]["icon"] == icon:
				needed += get_chip_width(font, font_size, chips[index]) - get_chip_width(font, font_size, spelled[index])
				spelled[index] = chips[index]
	for chip: Dictionary in spelled:
		var width: float = get_chip_width(font, font_size, chip)
		if x + width > max_x:
			break
		var rect: Rect2 = Rect2(Vector2(x, baseline - 17.0), Vector2(width, CHIP_HEIGHT))
		canvas.draw_rect(rect, COLOR_CHIP)
		canvas.draw_rect(rect, Color(chip["color"]).darkened(0.35), false, 1.0)
		draw_icon(canvas, str(chip["icon"]), Rect2(rect.position + Vector2(CHIP_PADDING, (CHIP_HEIGHT - ICON_SIZE) * 0.5), Vector2(ICON_SIZE, ICON_SIZE)), chip["color"])
		canvas.draw_string(font, Vector2(x + CHIP_PADDING + ICON_SIZE + 5.0, baseline), str(chip["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, chip["color"])
		drawn.append({"rect": rect, "tab": chip["tab"], "tooltip": chip["tooltip"]})
		x += width + CHIP_GAP
	return drawn

static func draw_tooltip(canvas: CanvasItem, font: Font, font_size: int, lines: Array, anchor: Vector2, viewport_width: float) -> void:
	var shown: Array[String] = []
	var width: float = 0.0
	for line in lines:
		if str(line) == "":
			continue
		shown.append(str(line))
		width = maxf(width, font.get_string_size(str(line), HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x)
	if shown.is_empty():
		return
	var size: Vector2 = Vector2(width + 16.0, shown.size() * 18.0 + 10.0)
	var position: Vector2 = Vector2(minf(anchor.x, viewport_width - size.x - 8.0), anchor.y)
	canvas.draw_rect(Rect2(position, size), COLOR_TOOLTIP)
	canvas.draw_rect(Rect2(position, size), COLOR_BORDER, false, 1.0)
	for i in range(shown.size()):
		canvas.draw_string(font, position + Vector2(8.0, 19.0 + i * 18.0), shown[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, COLOR_TEXT)

# Small symbols drawn in a 16x16 box: no font glyphs, so they look the same everywhere.
static func draw_icon(c: CanvasItem, icon: String, r: Rect2, color: Color) -> void:
	var p: Vector2 = r.position
	var s: float = r.size.x
	match icon:
		"people":
			c.draw_circle(p + Vector2(s * 0.34, s * 0.3), s * 0.15, color)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 0.12, s * 0.95), p + Vector2(s * 0.2, s * 0.5), p + Vector2(s * 0.48, s * 0.5), p + Vector2(s * 0.56, s * 0.95)]), color)
			c.draw_circle(p + Vector2(s * 0.7, s * 0.4), s * 0.12, color.darkened(0.2))
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 0.52, s * 0.95), p + Vector2(s * 0.58, s * 0.58), p + Vector2(s * 0.82, s * 0.58), p + Vector2(s * 0.9, s * 0.95)]), color.darkened(0.2))
		"house":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 0.08, s * 0.5), p + Vector2(s * 0.5, s * 0.12), p + Vector2(s * 0.92, s * 0.5)]), color)
			c.draw_rect(Rect2(p + Vector2(s * 0.2, s * 0.5), Vector2(s * 0.6, s * 0.42)), color)
			c.draw_rect(Rect2(p + Vector2(s * 0.43, s * 0.65), Vector2(s * 0.16, s * 0.27)), COLOR_CHIP)
		"labor":
			# A hammer.
			c.draw_line(p + Vector2(s * 0.25, s * 0.9), p + Vector2(s * 0.62, s * 0.38), color, s * 0.13)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 0.42, s * 0.18), p + Vector2(s * 0.62, s * 0.06), p + Vector2(s * 0.92, s * 0.48), p + Vector2(s * 0.72, s * 0.6)]), color)
		"food":
			# A sheaf of grain: three stalks bound at the middle.
			c.draw_line(p + Vector2(s * 0.5, s * 0.95), p + Vector2(s * 0.5, s * 0.2), color, s * 0.1)
			c.draw_line(p + Vector2(s * 0.5, s * 0.6), p + Vector2(s * 0.22, s * 0.12), color, s * 0.1)
			c.draw_line(p + Vector2(s * 0.5, s * 0.6), p + Vector2(s * 0.78, s * 0.12), color, s * 0.1)
			c.draw_circle(p + Vector2(s * 0.5, s * 0.16), s * 0.12, color)
			c.draw_circle(p + Vector2(s * 0.22, s * 0.1), s * 0.1, color)
			c.draw_circle(p + Vector2(s * 0.78, s * 0.1), s * 0.1, color)
			c.draw_line(p + Vector2(s * 0.3, s * 0.6), p + Vector2(s * 0.7, s * 0.6), color, s * 0.12)
		"hunger":
			# An empty bowl.
			c.draw_arc(p + Vector2(s * 0.5, s * 0.45), s * 0.38, 0.0, PI, 12, color, s * 0.12)
			c.draw_line(p + Vector2(s * 0.08, s * 0.45), p + Vector2(s * 0.92, s * 0.45), color, s * 0.1)
		"leaving":
			# A door and an arrow out of it.
			c.draw_rect(Rect2(p + Vector2(s * 0.08, s * 0.12), Vector2(s * 0.34, s * 0.78)), color, false, s * 0.09)
			c.draw_line(p + Vector2(s * 0.35, s * 0.5), p + Vector2(s * 0.92, s * 0.5), color, s * 0.11)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 0.98, s * 0.5), p + Vector2(s * 0.7, s * 0.28), p + Vector2(s * 0.7, s * 0.72)]), color)
		"bandits":
			# Crossed blades.
			c.draw_line(p + Vector2(s * 0.12, s * 0.12), p + Vector2(s * 0.88, s * 0.88), color, s * 0.11)
			c.draw_line(p + Vector2(s * 0.88, s * 0.12), p + Vector2(s * 0.12, s * 0.88), color, s * 0.11)
			c.draw_line(p + Vector2(s * 0.62, s * 0.78), p + Vector2(s * 0.78, s * 0.62), color, s * 0.16)
			c.draw_line(p + Vector2(s * 0.22, s * 0.62), p + Vector2(s * 0.38, s * 0.78), color, s * 0.16)
		"tools":
			# A wrench: a handle and an open jaw.
			c.draw_line(p + Vector2(s * 0.2, s * 0.88), p + Vector2(s * 0.62, s * 0.42), color, s * 0.15)
			c.draw_arc(p + Vector2(s * 0.68, s * 0.32), s * 0.26, 0.6, PI * 2.0 - 0.2, 12, color, s * 0.13)
		"trader":
			# A tied sack.
			c.draw_circle(p + Vector2(s * 0.5, s * 0.62), s * 0.34, color)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 0.36, s * 0.32), p + Vector2(s * 0.5, s * 0.1), p + Vector2(s * 0.64, s * 0.32)]), color)
			c.draw_line(p + Vector2(s * 0.34, s * 0.32), p + Vector2(s * 0.66, s * 0.32), COLOR_CHIP, s * 0.08)
		_:
			c.draw_circle(r.get_center(), s * 0.3, color)
