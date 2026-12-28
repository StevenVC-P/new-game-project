class_name RealmList
extends RefCounted

# The player's towns, in the regional map's panel (docs/REALM.md): those that need the player first, each with why, then the
# ones they look to themselves, then each governor's. It scrolls, for a realm of fifty towns is an ordinary one. Before this
# the panel listed them in the order they were founded and stopped at the tenth.
#
# Reads the towns and changes nothing. What needs the player is told from what each town already keeps, not by working out
# its whole page: with fifty towns that would cost more than the day itself.

const ROW: float = 21.0
const LINE: float = 17.0
const STEP: float = 63.0
const FONT_SIZE: int = 14
const SMALL: int = 12
# Milliseconds between two readings, for the panel is redrawn every frame while the clock runs.
const REREAD: int = 500
# A town with food for longer than this has enough: anyone hungry there can't get at it.
const WELL_STOCKED_DAYS: float = 90.0

# Rows of the last reading: {"kind": "heading" | "town" | "why" | "note", "text", "side", "town" (index in cities)}.
var rows: Array[Dictionary] = []
var read_at: int = -REREAD
var scroll: float = 0.0
var room: float = 0.0
var tall: float = 0.0

# Why a town needs its player now, the most pressing first: [[how pressing, words]].
static func get_needs(city: City) -> Array:
	var needs: Array = []
	if TownFront.is_besieged(city):
		needs.append([98, "An army is at its gates"])
	if Realm.is_refusing(city):
		needs.append([95, Realm.REFUSES_LINE])
	if Governors.is_governor(city):
		var post: Dictionary = city.realm[Governors.KEY]
		if int(post["breaking"]) > 0:
			needs.append([93, "Its governor means to leave you"])
		elif post.has("asked"):
			needs.append([86, "Its governor asks for more"])
	if city.defense.is_band_coming():
		needs.append([90, "Raiders are on the road to it"])
	if city.resources["food_shortage"] == true:
		needs.append([88, "Families are going hungry" if TownRule.get_food_days(city) < WELL_STOCKED_DAYS else "Some go hungry though its store is full"])
	if KeeperClaims.get_claimant(city) != null:
		needs.append([84, "Its families want another keeper"])
	if Realm.is_held(city) and not Realm.is_refusing(city) and Realm.get_bond(city) < EconomyBalance.REALM_UNEASY:
		needs.append([80, Realm.UNEASY_LINE])
	if RealmTies.get_state(city).has("ask") and str(RealmTies.get_state(city)["ask"]["answer"]) == "":
		needs.append([78, "The meeting of the towns waits for an answer"])
	if Realm.is_held(city) and not TownSteward.is_kept(city):
		needs.append([72, "No one keeps it for you"])
	var asking: int = city.petitions.size() if not TownSteward.is_kept(city) else 0
	if asking > 0:
		needs.append([60, "%s for an answer" % ("A family waits" if asking == 1 else "%d families wait" % asking)])
	needs.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	return needs

static func read(cities: Array[City]) -> Array[Dictionary]:
	var held: Array = range(cities.size()).filter(func(index: int) -> bool: return cities[index].is_player_city())
	var told: Array[Dictionary] = []
	if held.size() < 2:
		return told
	var people: int = held.reduce(func(sum: int, index: int) -> int: return sum + TownQuarters.get_town_people(cities[index]), 0)
	told.append({"kind": "heading", "text": "Your towns", "side": "%d, with %s people" % [held.size(), TakenTown.format_people(people)]})
	var pressing: Array = []
	for index: int in held:
		var needs: Array = get_needs(cities[index])
		if not needs.is_empty():
			pressing.append([-int(needs[0][0]), index, needs])
	pressing.sort()
	if pressing.is_empty():
		told.append({"kind": "note", "text": "None of them needs you now."})
	else:
		told.append({"kind": "heading", "text": "Need you", "side": str(pressing.size())})
		for one: Array in pressing:
			told.append(make_row(cities, one[1]))
			for need: Array in (one[2] as Array).slice(0, 2):
				told.append({"kind": "why", "text": str(need[1])})
	var provinces: Dictionary = {}
	var own: Array = []
	for index: int in held:
		if Governors.is_under(cities[index]):
			var key: String = str(cities[index].realm[Governors.UNDER]["key"])
			provinces[key] = provinces.get(key, []) + [index]
		elif not Governors.is_governor(cities[index]):
			own.append(index)
	var seat: City = cities[held[0]]
	var over: bool = Realm.get_stretched(seat) > 0
	told.append({"kind": "heading", "text": "In your own hands", "side": str(own.size())})
	if over:
		told.append({"kind": "why", "text": "More than one leader can look to: the towns drift from you. Set keepers over those around them."})
	for index: int in own:
		told.append(make_row(cities, index))
	for index: int in held:
		if Governors.is_governor(cities[index]):
			var under: Array = provinces.get(SisterTowns.get_key(cities[index]), [])
			var governor: Household = Governors.get_family(cities[index])
			told.append({"kind": "heading", "text": "Under %s" % (FamilyNames.get_full(cities[index], governor) if governor != null else "a governor"), "side": str(under.size() + 1)})
			for town: int in [index] + under:
				told.append(make_row(cities, town))
	return told

static func make_row(cities: Array[City], index: int) -> Dictionary:
	return {"kind": "town", "town": index, "text": cities[index].name, "side": "%s  food %d days" % [TakenTown.format_people(TownQuarters.get_town_people(cities[index])), mini(999, floori(float(TownQuarters.get_larder(cities[index])["days"])))]}

static func get_height(row: Dictionary, font: Font, width: float) -> float:
	match str(row["kind"]):
		"town":
			return ROW
		"heading":
			return ROW + 5.0
	return LINE * FoundingDialog.wrap_lines(font, [str(row["text"])] as Array[String], width - 10.0).size() + 3.0

func scroll_by(steps: float) -> void:
	scroll = clampf(scroll + steps * STEP, 0.0, maxf(0.0, tall - room))

# Draws what fits between `y` and `bottom`, adds a button for each town shown to `options`, and returns where it ended.
func draw(canvas: CanvasItem, cities: Array[City], x: float, y: float, width: float, bottom: float, options: Array[Dictionary]) -> float:
	var font: Font = ThemeDB.fallback_font
	if Time.get_ticks_msec() - read_at >= REREAD:
		read_at = Time.get_ticks_msec()
		rows = read(cities)
	tall = rows.reduce(func(sum: float, row: Dictionary) -> float: return sum + get_height(row, font, width), 0.0)
	room = maxf(0.0, bottom - y)
	scroll = clampf(scroll, 0.0, maxf(0.0, tall - room))
	var at: float = y - scroll
	for row: Dictionary in rows:
		var height: float = get_height(row, font, width)
		# Whole rows only: nothing here is clipped by a panel of its own.
		if at >= y - 0.5 and at + height <= bottom + 0.5:
			draw_row(canvas, font, row, x, at, width, options)
		at += height
	if tall > room:
		var track: Rect2 = Rect2(x + width + 6.0, y, 3.0, room)
		canvas.draw_rect(track, VisualStyle.COLOR_UI_BUTTON_DISABLED)
		canvas.draw_rect(Rect2(track.position + Vector2(0.0, room * scroll / tall), Vector2(3.0, maxf(18.0, room * room / tall))), VisualStyle.COLOR_MUTED)
	return minf(at, bottom)

func draw_row(canvas: CanvasItem, font: Font, row: Dictionary, x: float, y: float, width: float, options: Array[Dictionary]) -> void:
	var side: String = str(row.get("side", ""))
	var side_width: float = font.get_string_size(side, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL).x
	match str(row["kind"]):
		"heading":
			canvas.draw_string(UiKit.title_font(), Vector2(x, y + 19.0), str(row["text"]), HORIZONTAL_ALIGNMENT_LEFT, width - side_width - 8.0, 15, VisualStyle.COLOR_UI_SECTION_HEADER)
			canvas.draw_string(font, Vector2(x + width - side_width, y + 19.0), side, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL, VisualStyle.COLOR_MUTED)
		"town":
			var rect: Rect2 = Rect2(x - 4.0, y + 1.0, width + 8.0, ROW - 3.0)
			options.append({"action": "open_town", "town": row["town"], "rect": rect})
			canvas.draw_rect(rect, VisualStyle.COLOR_UI_BUTTON_DISABLED)
			canvas.draw_rect(rect, VisualStyle.COLOR_UI_OPTION_BORDER, false, VisualStyle.OPTION_BORDER_WIDTH)
			canvas.draw_string(font, Vector2(x, y + 15.0), str(row["text"]), HORIZONTAL_ALIGNMENT_LEFT, width - side_width - 8.0, FONT_SIZE, VisualStyle.COLOR_UI_TEXT)
			canvas.draw_string(font, Vector2(x + width - side_width, y + 14.0), side, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL, VisualStyle.COLOR_UI_TEXT_SOFT)
		_:
			for line: String in FoundingDialog.wrap_lines(font, [str(row["text"])] as Array[String], width - 10.0):
				canvas.draw_string(font, Vector2(x + 6.0, y + 13.0), line, HORIZONTAL_ALIGNMENT_LEFT, width - 6.0, 13, VisualStyle.COLOR_WARNING if row["kind"] == "why" else VisualStyle.COLOR_MUTED)
				y += LINE
