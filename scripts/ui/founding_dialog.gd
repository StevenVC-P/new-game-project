class_name FoundingDialog
extends RefCounted

# The founding, in one window over the regional map (owner, 2026-11-10: after picking a site, the choices come as a
# popup, then the player goes to the site), redrawn after the owner's playtest of 2026-12-28 (docs/OPENING_PLAYTEST.md).
#
# The last page asks who plans the town (WhoPlans): two cards alike, and choosing one founds it.
#
# Before it, two pages. The first holds the three choices of a founding: who comes, whether this is the place, and what the
# wagons carry, each with what follows from it, and the first morning's store as it will be. The second, "Prepare
# founding families", is a choice and never needed: a trade for each family, with what it would do to them before it
# is chosen. Everything said is read from the rules: FoundingLoad.get_first_store, FoundingPreparation.get_outlook,
# SiteSurvey.get_first_concern. The trades stay on main.gd (pending_founding_trades), so closing the window or
# turning its pages keeps them for the same site. A click returns the region action main.gd applies.

const WIDTH: float = 1180.0
const COLUMN_GAP: float = 40.0
const PADDING: float = 26.0
const LINE: float = 18.0
const FONT_SIZE: int = 14
const MEANING_GAP: float = 8.0
const HEAD: float = 62.0
const FOOT: float = 62.0
const LOAD_HEIGHT: float = 140.0
# Under this the painting gives way, so that the words always fit.
const PICTURE_LEAST: float = 90.0

const CARD: float = 100.0
const CARD_GAP: float = 6.0
const SUMMARY: float = 318.0

const TRADE_ICONS: Dictionary = {"": "", "farm": "wheat", "woodcutter": "logs", "toolmaker": "hammer", "fisher": "fish", "hunter": "deer", "herder": "sheep"}
const CHIP_NAMES: Dictionary = {"": "Let them choose", "farm": "Farm", "woodcutter": "Wood", "toolmaker": "Tools", "fisher": "Fish", "hunter": "Hunt", "herder": "Herd"}
const LOAD_ICONS: Dictionary = {FoundingLoad.MIXED: "wagon", FoundingLoad.GRAIN: "sack", FoundingLoad.TIMBER: "logs", FoundingLoad.TOOLS: "axe"}

const WAYS: String = "ways"
const SURVEY: String = "survey"
const PLANNER: String = "planner"

# The last page: who plans the town.
var planner_asked: bool = false

var open_state: bool = false
# The second page: the founders' trades.
var trades_shown: bool = false
# Which of the two folded parts is open: WAYS, SURVEY or neither.
var unfolded: String = ""
# What the wagons carry (FoundingLoad); a town founded without this window carries nothing more.
var wagon_load: String = FoundingLoad.NONE
# The companies the world offers and the one chosen (FoundingCompany); {} is founders drawn at random, as a town
# founded without this window has.
var companies: Array[Dictionary] = []
var company: Dictionary = {}
var rect: Rect2 = Rect2()
var action_options: Array[Dictionary] = []
var pointer: Vector2 = Vector2.INF

func open() -> void:
	open_state = true
	if wagon_load == FoundingLoad.NONE:
		wagon_load = FoundingLoad.DEFAULT

func show_trades() -> void:
	trades_shown = true

func close() -> void:
	open_state = false
	trades_shown = false
	planner_asked = false
	unfolded = ""
	rect = Rect2()
	action_options.clear()

func is_open() -> bool:
	return open_state

# Escape: back to the first page, and from there to the map.
func step_back() -> void:
	if planner_asked:
		planner_asked = false
	elif trades_shown:
		trades_shown = false
	else:
		close()

# What is only about the window itself: its page and its folded parts.
func turn(option_data: Dictionary) -> void:
	if option_data.has("page"):
		trades_shown = str(option_data["page"]) == "trades"
		planner_asked = str(option_data["page"]) == PLANNER
	if option_data.has("unfold"):
		unfolded = "" if unfolded == str(option_data["unfold"]) else str(option_data["unfold"])

# The action under a click, {} if none; a click inside the window that hits nothing is still its own.
func get_action_at(mouse_pos: Vector2) -> Dictionary:
	for option_data: Dictionary in action_options:
		if (option_data["rect"] as Rect2).has_point(mouse_pos):
			return option_data
	return {}

# Draws the window centred in `area`. `about`: "lines" (the site's character and survey), "meaning" (what the land will
# mean, SiteSurvey.get_meaning_entries), "assessment", "founders", "names" (id -> name), "trades", "settlers" (families
# of the player's own town, already settled on), "place" (the region and whose land it is), "mouse".
func draw(canvas: CanvasItem, area: Rect2, about: Dictionary) -> void:
	action_options.clear()
	if not open_state:
		return
	pointer = about.get("mouse", Vector2.INF)
	canvas.draw_rect(area, Color(0.0, 0.0, 0.0, 0.45))
	if not (about["settlers"] as Array).is_empty():
		draw_settlers(canvas, area, about)
	elif planner_asked:
		draw_planner_page(canvas, area, about)
	elif trades_shown:
		draw_trades_page(canvas, area, about)
	else:
		draw_founding_page(canvas, area, about)

# --- The first page -------------------------------------------------------------------------------------------

func draw_founding_page(canvas: CanvasItem, area: Rect2, about: Dictionary) -> void:
	var width: float = minf(WIDTH, area.size.x - 32.0) - PADDING * 2.0
	var half: float = (width - COLUMN_GAP) * 0.5
	var story: String = FoundingCompany.describe_story(company)
	var story_rows: float = UiKit.height_of(UiKit.story_font(), story, half, 16, 21.0)
	# The painting takes what the words leave.
	var fixed: float = HEAD + 14.0 + 30.0 + 46.0 + story_rows + 8.0 + 72.0 + 40.0
	var least_right: float = HEAD + 14.0 + 30.0 + 96.0 + 34.0 * 6.0 + 26.0
	var most: float = area.size.y - 24.0 - LOAD_HEIGHT - FOOT
	var picture_height: float = clampf(most - fixed - 8.0, 0.0, roundf(half * ScenePictures.SHAPE))
	if picture_height < PICTURE_LEAST or companies.is_empty():
		picture_height = 0.0
	var tall: float = minf(most, maxf(fixed + (picture_height + 8.0 if picture_height > 0.0 else 0.0), least_right))
	begin(canvas, area, width + PADDING * 2.0, tall + LOAD_HEIGHT + FOOT, "%s families, looking for a home" % count_word((about["founders"] as Array).size()), str(about.get("place", "")), "wagon")
	var x: float = rect.position.x + PADDING
	var y: float = rect.position.y + HEAD + 14.0
	var right_x: float = x + half + COLUMN_GAP
	var bottom: float = rect.position.y + tall
	canvas.draw_rect(Rect2(x + half + COLUMN_GAP * 0.5, y, 1.0, bottom - y - 6.0), UiKit.RULE)
	if not companies.is_empty():
		draw_company(canvas, x, y, half, bottom, story, picture_height, about)
	draw_site(canvas, right_x, y, half, bottom, about)
	draw_load(canvas, x, bottom, width, about["founders"])
	var foot: float = rect.end.y - FOOT + 10.0
	button(canvas, "Back to the map  (Esc)", Rect2(x, foot, 190.0, 40.0), {"action": "close_founding_dialog"}, UiKit.QUIET)
	var prepared: int = count_prepared(about["trades"])
	button(canvas, "Prepare founding families", Rect2(rect.end.x - PADDING - 236.0 - 268.0 - 14.0, foot, 268.0, 42.0), {"action": "choose_families_carefully"}, UiKit.CHOICE, {"icon": "family", "note": "Optional: every family will find work" if prepared == 0 else "%d prepared, %d left to choose" % [prepared, (about["founders"] as Array).size() - prepared]})
	button(canvas, "Begin the settlement", Rect2(rect.end.x - PADDING - 236.0, foot, 236.0, 42.0), {"action": "founding_window", "page": PLANNER}, UiKit.PRIMARY, {"arrow": true, "size": 17})

# Who the player leads: one company of three.
func draw_company(canvas: CanvasItem, x: float, y: float, width: float, bottom: float, story: String, picture_height: float, about: Dictionary) -> void:
	y = heading(canvas, "Who you lead", x, y)
	var wide: float = (width - 8.0 * (companies.size() - 1)) / companies.size()
	for i: int in range(companies.size()):
		button(canvas, FoundingCompany.get_company_name(companies[i]), Rect2(x + i * (wide + 8.0), y, wide, 36.0), {"action": "choose_company", "company": i}, UiKit.CHOICE, {"chosen": companies[i] == company, "centred": true})
	y += 46.0
	if unfolded == WAYS:
		y = UiKit.write(canvas, UiKit.story_font(), story, x, y, width, 16, UiKit.INK, 21.0) + 8.0
		for row: String in FoundingCompany.describe_ways(company):
			y = UiKit.write(canvas, UiKit.body_font(), row, x, y, width, FONT_SIZE, UiKit.INK) + 6.0
		var percent: int = roundi(float(EconomyBalance.COMPACT_PRESETS[EconomyBalance.DEFAULT_COMPACT_PRESET]) * 100.0)
		y = UiKit.write(canvas, UiKit.title_font(), "The common store", x, y + 4.0, width, 15, UiKit.INK, 21.0)
		UiKit.write(canvas, UiKit.body_font(), "Of all they make, %d parts in 100 go to the common store. You can change that, and what it gives back, once the town stands." % percent, x, y, width, FONT_SIZE, UiKit.INK_SOFT)
		fold(canvas, "Back to their story", WAYS, x, bottom - 28.0)
		return
	var picture: Texture2D = ScenePictures.get_picture(ScenePictures.name_company(str(company.get("kind", "")))) if picture_height > 0.0 else null
	if picture != null:
		# Cut to the room there is, never squeezed.
		var shape: Vector2 = picture.get_size()
		var shown: float = minf(shape.y, shape.x * picture_height / width)
		canvas.draw_texture_rect_region(picture, Rect2(x, y, width, picture_height), Rect2(0.0, (shape.y - shown) * 0.5, shape.x, shown))
		canvas.draw_rect(Rect2(x, y, width, picture_height), UiKit.BRASS, false, 1.0)
		y += picture_height + 8.0
	y = UiKit.write(canvas, UiKit.story_font(), story, x, y, width, 16, UiKit.INK, 21.0) + 8.0
	UiKit.draw_rule(canvas, x, y, width)
	y = UiKit.draw_fact(canvas, "axe", "They know", describe_skills(about["founders"]), x, y + 1.0, width, 100.0)
	UiKit.draw_fact(canvas, "sack", "They bring", describe_carries(), x, y, width, 100.0)
	fold(canvas, "Beliefs, history and the common store", WAYS, x, bottom - 28.0)

# The site: what is hardest about it first, then what the land gives, lined up.
func draw_site(canvas: CanvasItem, x: float, y: float, width: float, bottom: float, about: Dictionary) -> void:
	var assessment: Dictionary = about["assessment"]
	var lines: Array = about["lines"]
	y = heading(canvas, "The site", x, y)
	canvas.draw_string(UiKit.story_font(), Vector2(x + 92.0, y - 9.0), str(lines[0]) if not lines.is_empty() else "", HORIZONTAL_ALIGNMENT_LEFT, width - 92.0, 15, UiKit.INK_SOFT)
	if unfolded == SURVEY:
		var room: float = bottom - 34.0 - y
		var facts: Array[String] = wrap_lines(UiKit.body_font(), [". ".join(lines.slice(1)) + "."] as Array[String], width)
		for row: String in fit_meaning(UiKit.body_font(), about["meaning"], width, room - LINE * facts.size()):
			y = UiKit.write(canvas, UiKit.body_font(), row, x, y, width + 20.0, FONT_SIZE, UiKit.INK, LINE)
		y += 6.0
		for row: String in facts:
			if y + LINE <= bottom - 30.0:
				y = UiKit.write(canvas, UiKit.body_font(), row, x, y, width + 20.0, FONT_SIZE, UiKit.INK_SOFT, LINE)
		fold(canvas, "Back to the short view", SURVEY, x, bottom - 28.0)
		return
	if not assessment.is_empty():
		var concern: Dictionary = SiteSurvey.get_first_concern(assessment)
		var box: Rect2 = Rect2(x, y, width, 86.0)
		canvas.draw_rect(box, Color(0.955, 0.845, 0.640) if not concern["grave"] else Color(0.935, 0.765, 0.660))
		canvas.draw_rect(box, UiKit.BRASS if not concern["grave"] else VisualStyle.COLOR_WARNING, false, 1.5)
		UiKit.draw_icon(canvas, str(concern["icon"]), Rect2(x + 10.0, y + 8.0, 70.0, 70.0))
		canvas.draw_rect(Rect2(x + 90.0, y + 12.0, 1.0, 62.0), UiKit.BRASS)
		var word_y: float = UiKit.write(canvas, UiKit.title_font(), str(concern["title"]), x + 104.0, y + 6.0, width - 114.0, 17, UiKit.INK, 23.0)
		UiKit.write(canvas, UiKit.body_font(), str(concern["text"]), x + 104.0, word_y, width - 114.0, 13, UiKit.INK, 16.0)
		y += 96.0
		UiKit.draw_rule(canvas, x, y - 1.0, width)
		for fact: Dictionary in get_site_facts(assessment, lines):
			y = UiKit.draw_fact(canvas, fact["icon"], fact["label"], fact["value"], x, y, width, 124.0, UiKit.INK if fact["good"] else VisualStyle.COLOR_WARNING)
	fold(canvas, "Full land survey", SURVEY, x, bottom - 28.0)

# What the land gives, a line each: {"icon", "label", "value", "good"}. Food is told in people fed, the same for fields and
# for the wild, so it can be set against the founders and the town to come. Families at work read as families fed (owner,
# 2026-12-30).
static func get_site_facts(assessment: Dictionary, lines: Array) -> Array[Dictionary]:
	var facts: Array[Dictionary] = []
	var room: int = int(assessment["fields_room"])
	var needed: int = int(assessment["farms_needed"])
	facts.append({"icon": "field", "label": "Farmland", "value": "No room for a field; the founders need %d" % needed if room == 0 else "Enough for about %d people (%d field%s; you need %d)" % [roundi(float(assessment["field_people"])), room, "" if room == 1 else "s", needed], "good": room >= needed})
	var years: float = float(assessment["fuel_years"])
	facts.append({"icon": "logs", "label": "Firewood", "value": "Mild winters: hearths need none" if years < 0.0 else "%s at your size, in the woods nearby" % UiKit.capital(SiteSurvey._years(years)), "good": years < 0.0 or years >= SiteSurvey.FUEL_SHORT_YEARS})
	var far: bool = SiteSurvey.is_water_far(assessment)
	facts.append({"icon": "well", "label": "Drinking water", "value": "A long walk, until a well is dug" if far else "By the heart of the town", "good": not far})
	var wild: int = roundi(float(assessment["fish_people"]) + float(assessment["game_people"]))
	facts.append({"icon": "fish", "label": wild_name(assessment), "value": "Enough for about %d people, year after year. Dried or smoked, it sells for %s its weight in grain" % [wild, "two to three times"] if wild > 0 else "Too little near the heart to live on", "good": true})
	var stuff: Array[String] = []
	for kind: String in ["stone", "limestone", "clay"]:
		if int(assessment[kind + "_tiles"]) > 0:
			stuff.append(kind)
	facts.append({"icon": "stone", "label": "To build with", "value": "Timber, " + ", ".join(stuff) if not stuff.is_empty() else "Timber only: no stone or clay", "good": true})
	for line: Variant in lines:
		if str(line).begins_with("Iron: "):
			var iron: String = str(line).trim_prefix("Iron: ")
			facts.append({"icon": "iron", "label": "Iron", "value": UiKit.capital(iron), "good": true})
			break
	return facts

static func wild_name(assessment: Dictionary) -> String:
	if int(assessment["fishers"]) > 0 and int(assessment["hunters"]) == 0:
		return "Fish"
	return "Game" if int(assessment["hunters"]) > 0 and int(assessment["fishers"]) == 0 else "Fish and game"

# What the wagons carry, and the whole store of the first morning: what every founding brings, the wagons and what
# this company brings more or less of.
func draw_load(canvas: CanvasItem, x: float, y: float, width: float, founders: Array) -> void:
	UiKit.draw_rule(canvas, x, y, width)
	y = heading(canvas, "What the wagons add", x, y + 8.0)
	var wide: float = (width - 10.0 * (FoundingLoad.ORDER.size() - 1)) / FoundingLoad.ORDER.size()
	for i: int in range(FoundingLoad.ORDER.size()):
		var load_id: String = FoundingLoad.ORDER[i]
		button(canvas, str(FoundingLoad.NAMES[load_id]), Rect2(x + i * (wide + 10.0), y, wide, 52.0), {"action": "choose_wagon_load", "load": load_id}, UiKit.CHOICE, {"icon": LOAD_ICONS[load_id], "chosen": load_id == wagon_load, "note": describe_goods(FoundingLoad.get_goods(load_id), "+"), "size": 16})
	y += 59.0
	var store: Dictionary = FoundingLoad.get_first_store(wagon_load, company)
	var people: int = 0
	for founder: Household in founders:
		people += founder.total_population
	var days: int = int(store["food"]) / maxi(1, ceili(float(people) / EconomyBalance.PEOPLE_FED_PER_FOOD))
	var parts: String = "%d food, %d wood, %d tools" % [store["food"], store["wood"], store["tools"]]
	var font: Font = UiKit.title_font()
	canvas.draw_string(font, Vector2(x, y + 15.0), "In store on the first morning:", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, UiKit.INK_SOFT)
	var at: float = x + UiKit.width_of(font, "In store on the first morning:", 15) + 10.0
	canvas.draw_string(font, Vector2(at, y + 15.0), parts, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, UiKit.INK)
	at += UiKit.width_of(font, parts, 17) + 14.0
	canvas.draw_string(UiKit.body_font(), Vector2(at, y + 15.0), "their own and the wagons'. The food lasts %d people about %d days." % [people, days], HORIZONTAL_ALIGNMENT_LEFT, x + width - at, 13, UiKit.INK_SOFT)

# --- Who plans the town ----------------------------------------------------------------------------------------

# Two cards alike in size, words and button, and no way past them but one of the two. What each leads to is said on it.
func draw_planner_page(canvas: CanvasItem, area: Rect2, about: Dictionary) -> void:
	var width: float = minf(940.0, area.size.x - 32.0) - PADDING * 2.0
	var tall: float = 330.0
	begin(canvas, area, width + PADDING * 2.0, HEAD + 14.0 + 48.0 + tall + 16.0 + FOOT, "Who plans this town?", str(about.get("place", "")), "field")
	var x: float = rect.position.x + PADDING
	var y: float = rect.position.y + HEAD + 14.0
	UiKit.write(canvas, UiKit.story_font(), "Families choose their own work, build with their own hands and own what they build, whichever you pick. What you settle now is whose word it is where things go. People grow used to it.", x, y, width, 16, UiKit.INK, 21.0)
	y += 50.0
	var wide: float = (width - 20.0) * 0.5
	for i: int in range(WhoPlans.ORDER.size()):
		var planner: String = WhoPlans.ORDER[i]
		var card: Dictionary = WhoPlans.CARDS[planner]
		var box: Rect2 = Rect2(x + i * (wide + 20.0), y, wide, tall)
		canvas.draw_rect(box, Color(UiKit.PAPER_LIGHT, 0.75))
		canvas.draw_rect(box, UiKit.BRASS, false, 1.5)
		UiKit.draw_icon(canvas, str(card["icon"]), Rect2(box.position + Vector2(14.0, 10.0), Vector2(48.0, 48.0)))
		canvas.draw_string(UiKit.title_font(), box.position + Vector2(74.0, 42.0), str(card["title"]), HORIZONTAL_ALIGNMENT_LEFT, wide - 84.0, 22, UiKit.INK)
		var at: float = box.position.y + 68.0
		for part: Array in [["What you do", card["does"]], ["What people come to expect", card["raises"]], ["The trouble it brings", card["trouble"]]]:
			UiKit.draw_rule(canvas, box.position.x + 14.0, at, wide - 28.0)
			canvas.draw_string(UiKit.title_font(), Vector2(box.position.x + 14.0, at + 20.0), str(part[0]), HORIZONTAL_ALIGNMENT_LEFT, wide - 28.0, 14, UiKit.INK_SOFT)
			UiKit.write(canvas, UiKit.body_font(), str(part[1]), box.position.x + 14.0, at + 25.0, wide - 28.0, 15, UiKit.INK, 19.0)
			at += 68.0
		button(canvas, str(card["title"]), Rect2(box.position.x + 14.0, box.end.y - 50.0, wide - 28.0, 40.0), {"action": "found_player_city", "planner": planner}, UiKit.PRIMARY, {"size": 17, "centred": true})
	var foot: float = rect.end.y - FOOT + 14.0
	button(canvas, "Back  (Esc)", Rect2(x, foot, 110.0, 40.0), {"action": "founding_window", "page": "founding"}, UiKit.QUIET)
	canvas.draw_string(UiKit.body_font(), Vector2(x + 130.0, foot + 25.0), "It can be handed over once, later, from the town's Planning page.", HORIZONTAL_ALIGNMENT_RIGHT, width - 130.0, 13, UiKit.INK_SOFT)

# --- The second page ------------------------------------------------------------------------------------------

func draw_trades_page(canvas: CanvasItem, area: Rect2, about: Dictionary) -> void:
	var founders: Array = about["founders"]
	var trades: Dictionary = about["trades"]
	var width: float = minf(WIDTH + 60.0, area.size.x - 32.0) - PADDING * 2.0
	var tall: float = HEAD + 58.0 + founders.size() * (CARD + CARD_GAP) + FOOT
	begin(canvas, area, width + PADDING * 2.0, minf(tall, area.size.y - 16.0), "Prepare founding families", str(about.get("place", "")), "family")
	var x: float = rect.position.x + PADDING
	var y: float = rect.position.y + HEAD + 10.0
	var list: float = width - SUMMARY - 28.0
	UiKit.write(canvas, UiKit.body_font(), "Choose the trade a family sets out ready for, or let it choose for itself when it sees the town. You can do this for all of them, some or none. It decides how they start; they may change their work later.", x, y, list, FONT_SIZE, UiKit.INK)
	y += 46.0
	# In a short window the cards draw together before anything is lost.
	var step: float = minf(CARD + CARD_GAP, (rect.end.y - FOOT - y) / maxi(1, founders.size()))
	for founder: Household in founders:
		var names: Dictionary = about.get("names", {})
		var face: String = FamilyFaces.get_face(str(names.get(founder.id, "")), founder, func(id: int) -> String: return str(names.get(id, "")))
		draw_family(canvas, founder, str(names.get(founder.id, "")), face, str(trades.get(founder.id, FoundingPreparation.OWN_CHOICE)), Rect2(x, y, list, step - CARD_GAP))
		y += step
	draw_summary(canvas, about, Rect2(x + list + 28.0, rect.position.y + HEAD + 14.0, SUMMARY, rect.end.y - FOOT - rect.position.y - HEAD - 20.0))
	var foot: float = rect.end.y - FOOT + 12.0
	button(canvas, "Back  (Esc)", Rect2(x, foot, 110.0, 40.0), {"action": "founding_window", "page": "founding"}, UiKit.QUIET)
	button(canvas, "Let every family choose", Rect2(rect.end.x - PADDING - 236.0 - 236.0, foot, 222.0, 42.0), {"action": "reset_founding_trades"}, UiKit.CHOICE, {"centred": true, "enabled": count_prepared(trades) > 0})
	button(canvas, "Keep these choices", Rect2(rect.end.x - PADDING - 222.0, foot, 222.0, 42.0), {"action": "founding_window", "page": "founding"}, UiKit.PRIMARY, {"size": 17})

func draw_family(canvas: CanvasItem, founder: Household, name: String, face: String, chosen: String, card: Rect2) -> void:
	canvas.draw_rect(card, Color(UiKit.PAPER_LIGHT, 0.75))
	canvas.draw_rect(card, UiKit.RULE, false, 1.0)
	var face_height: float = card.size.y - 12.0
	UiKit.draw_face(canvas, face, Rect2(card.position + Vector2(6.0, 6.0), Vector2(face_height * 0.8, face_height)))
	var x: float = card.position.x + face_height * 0.8 + 18.0
	var room: float = card.end.x - x - 8.0
	var y: float = card.position.y + 18.0
	var title: Font = UiKit.title_font()
	canvas.draw_string(title, Vector2(x, y), name, HORIZONTAL_ALIGNMENT_LEFT, room, 16, UiKit.INK)
	var after: float = x + UiKit.width_of(title, name, 16) + 12.0
	var hands: int = founder.get_fit_adults()
	canvas.draw_string(UiKit.body_font(), Vector2(after, y), "%s, %d fit to work%s" % [FamilyFaces.describe_home(founder), hands, "" if hands >= int(EconomyBalance.FULL_FAMILY_WORKING_ADULTS) else ": half a family's work a day"], HORIZONTAL_ALIGNMENT_LEFT, card.end.x - after - 8.0, 13, UiKit.INK_SOFT)
	var known: Array[String] = FoundingPreparation.get_known_trades(founder)
	# The marks on its trades say what its calling adds or takes.
	var about: String = "Called to: %s.%s%s" % [FoundingPreparation.get_callings_text(founder).to_lower(), "" if FoundingPreparation.get_outlook(founder, "farm", true)["fit_percent"] != 0 or FoundingPreparation.describe_callings(founder).begins_with("Makes") else " " + FoundingPreparation.describe_callings(founder), " Knows %s already." % ", ".join(known.map(func(t: String) -> String: return FoundingPreparation.get_trade_name(t))) if not known.is_empty() else ""]
	canvas.draw_string(UiKit.body_font(), Vector2(x, y + 18.0), about, HORIZONTAL_ALIGNMENT_LEFT, room, UiKit.fit_size(UiKit.body_font(), about, room, 13, 11), UiKit.INK)
	var choices: Array[String] = [FoundingPreparation.OWN_CHOICE]
	choices.append_array(FoundingPreparation.TRADES)
	var own_width: float = 122.0
	var chip: float = (room - own_width - 6.0 * FoundingPreparation.TRADES.size()) / FoundingPreparation.TRADES.size()
	var chip_y: float = y + 25.0
	var at: float = x
	for trade: String in choices:
		var wide: float = own_width if trade == FoundingPreparation.OWN_CHOICE else chip
		var percent: int = int(FoundingPreparation.get_outlook(founder, trade, true)["fit_percent"]) if trade != FoundingPreparation.OWN_CHOICE else 0
		button(canvas, str(CHIP_NAMES[trade]), Rect2(at, chip_y, wide, 28.0), {"action": "choose_founding_trade", "household": founder.id, "trade": trade}, UiKit.CHOICE, {"icon": TRADE_ICONS[trade], "chosen": trade == chosen, "size": 13, "tight": true, "centred": trade == FoundingPreparation.OWN_CHOICE, "mark": "" if percent == 0 else "+%d%%" % percent if percent > 0 else "−%d%%" % -percent})
		at += wide + 6.0
	if card.size.y >= 88.0:
		canvas.draw_string(UiKit.story_font(), Vector2(x, chip_y + 45.0), describe_effect(founder, chosen), HORIZONTAL_ALIGNMENT_LEFT, room, 14, UiKit.GREEN)

# What a choice does to the family, before it is settled on.
static func describe_effect(founder: Household, trade: String) -> String:
	if trade == FoundingPreparation.OWN_CHOICE:
		var known: Array[String] = FoundingPreparation.get_known_trades(founder)
		if known.is_empty():
			return "Free to turn to whatever the town is short of. Learns its work from the start, at %d%% of a skilled day." % roundi(HouseholdEconomy.NOVICE_OUTPUT * 100.0)
		return "Free to turn to whatever the town is short of. At %s it would begin at %d%% of a skilled day." % [FoundingPreparation.get_trade_name(known[0]), roundi(float(FoundingPreparation.get_outlook(founder, known[0], false)["first_output"]) * 100.0)]
	var alone: int = roundi(float(FoundingPreparation.get_outlook(founder, trade, false)["first_output"]) * 100.0)
	var fit: int = int(FoundingPreparation.get_outlook(founder, trade, true)["fit_percent"])
	var text: String = "Starts skilled at %s: a full day's work from the first morning, not %d%% of one." % [FoundingPreparation.get_trade_name(trade), alone]
	return text + ("" if fit == 0 else " Its calling adds %d%%." % fit if fit > 0 else " Its callings pull elsewhere: %d%% less." % -fit)

# The group against the land it is going to, as it stands with the choices made so far.
func draw_summary(canvas: CanvasItem, about: Dictionary, box: Rect2) -> void:
	var founders: Array = about["founders"]
	var trades: Dictionary = about["trades"]
	var land: Dictionary = about["assessment"]
	canvas.draw_rect(box, UiKit.PAPER_DEEP)
	canvas.draw_rect(box, UiKit.BRASS, false, 1.0)
	var x: float = box.position.x + 14.0
	var width: float = box.size.x - 28.0
	var y: float = heading(canvas, "Your people and this land", x, box.position.y + 10.0, 17)
	var counts: Dictionary = {}
	for founder: Household in founders:
		var trade: String = str(trades.get(founder.id, FoundingPreparation.OWN_CHOICE))
		counts[trade] = int(counts.get(trade, 0)) + 1
	var room: Dictionary = {}
	if not land.is_empty():
		room = {
			"farm": "%d fields needed, room for %d" % [int(land["farms_needed"]), int(land["fields_room"])],
			"woodcutter": "%s timber near" % TownLenses.thousands(int(land["timber_near"])),
			"toolmaker": "%d tools in the wagons" % int(FoundingLoad.get_first_store(wagon_load, company)["tools"]),
			"fisher": "water near for %d" % int(land["fishers"]),
			"hunter": "woods near for %d" % int(land["hunters"]),
			"herder": "pasture near for %d" % int(land["folds"]),
		}
	var limits: Dictionary = {"farm": "fields_room", "fisher": "fishers", "hunter": "hunters", "herder": "folds"}
	for trade: String in FoundingPreparation.TRADES:
		var count: int = int(counts.get(trade, 0))
		var over: bool = limits.has(trade) and not land.is_empty() and count > int(land[limits[trade]])
		UiKit.draw_icon(canvas, TRADE_ICONS[trade], Rect2(x, y, 24.0, 24.0), UiKit.INK if count > 0 else Color(UiKit.INK, 0.45))
		canvas.draw_string(UiKit.title_font(), Vector2(x + 32.0, y + 17.0), "%d  %s" % [count, CHIP_NAMES[trade]], HORIZONTAL_ALIGNMENT_LEFT, 80.0, 15, UiKit.INK if count > 0 else UiKit.INK_SOFT)
		canvas.draw_string(UiKit.body_font(), Vector2(x + 112.0, y + 17.0), str(room.get(trade, "")), HORIZONTAL_ALIGNMENT_LEFT, width - 112.0, 13, VisualStyle.COLOR_WARNING if over else UiKit.INK_SOFT)
		y += 28.0
	canvas.draw_string(UiKit.title_font(), Vector2(x + 32.0, y + 17.0), "%d  left to choose for themselves" % int(counts.get(FoundingPreparation.OWN_CHOICE, 0)), HORIZONTAL_ALIGNMENT_LEFT, width - 32.0, 15, UiKit.INK)
	y += 30.0
	UiKit.draw_rule(canvas, x, y, width)
	y += 6.0
	var counsel: String = FoundingPreparation.get_counsel(trades, founders.size())
	if counsel != "":
		y = UiKit.write(canvas, UiKit.body_font(), counsel, x, y, width, 13, VisualStyle.COLOR_WARNING, 16.0) + 6.0
	var body: Font = UiKit.body_font()
	for part: Array in [
		["Certain", "A prepared family starts skilled, and knows the trade for good."],
		["Likely", "It holds to that trade as firmly as to a calling, unless it goes hungry."],
		["Up to them", "Those left to choose look at what the town lacks and what they are called to. They start less skilled, but they bend to the land."],
		["Hands", "A family with two fit to work does a full day; with one, half. Children eat but don't work yet."],
	]:
		if y + 20.0 + UiKit.height_of(body, part[1], width, 13, 16.0) > box.end.y - 4.0:
			break
		y = UiKit.write(canvas, UiKit.title_font(), part[0], x, y, width, 14, UiKit.INK, 18.0)
		y = UiKit.write(canvas, body, part[1], x, y, width, 13, UiKit.INK_SOFT, 16.0) + 5.0

# --- Families from a town of the player's own -------------------------------------------------------------------

# Families of one of the player's towns founding another (DaughterTown): who they are and what they bring is settled
# already, so the window only says it and asks for the site.
func draw_settlers(canvas: CanvasItem, area: Rect2, about: Dictionary) -> void:
	var width: float = minf(900.0, area.size.x - 32.0) - PADDING * 2.0
	var font: Font = UiKit.body_font()
	var lines: Array = about["lines"]
	var site_rows: Array[String] = wrap_lines(font, ([str(lines[0]) + ". " + ", ".join(lines.slice(1)) + "."] as Array[String]), width)
	var settler_rows: Array[String] = wrap_lines(font, about["settlers"], width)
	var fixed: float = HEAD + 14.0 + (site_rows.size() + settler_rows.size()) * LINE + 34.0 * 2.0 + FOOT
	var meaning_rows: Array[String] = fit_meaning(font, about["meaning"], width, area.size.y - 16.0 - fixed)
	begin(canvas, area, width + PADDING * 2.0, fixed + LINE * meaning_rows.size(), "Found another town here", str(about.get("place", "")), "wagon")
	var x: float = rect.position.x + PADDING
	var y: float = rect.position.y + HEAD + 12.0
	for line: String in site_rows:
		y = UiKit.write(canvas, font, line, x, y, width + 20.0, FONT_SIZE, UiKit.INK_SOFT, LINE)
	if not meaning_rows.is_empty():
		y = heading(canvas, "What this land means", x, y + 4.0, 17)
		for line: String in meaning_rows:
			y = UiKit.write(canvas, font, line, x, y, width + 20.0, FONT_SIZE, UiKit.INK, LINE)
	y = heading(canvas, "Who goes", x, y + 4.0, 17)
	for line: String in settler_rows:
		y = UiKit.write(canvas, font, line, x, y, width + 20.0, FONT_SIZE, UiKit.INK, LINE)
	var foot: float = rect.end.y - FOOT + 12.0
	button(canvas, "Back to the map  (Esc)", Rect2(x, foot, 190.0, 40.0), {"action": "close_founding_dialog"}, UiKit.QUIET)
	button(canvas, "Keep them home", Rect2(rect.end.x - PADDING - 200.0 - 190.0, foot, 176.0, 42.0), {"action": "keep_settlers_home"}, UiKit.CHOICE, {"centred": true})
	button(canvas, "Send them", Rect2(rect.end.x - PADDING - 200.0, foot, 200.0, 42.0), {"action": "found_player_city"}, UiKit.PRIMARY, {"arrow": true, "size": 17})

# --- Words -----------------------------------------------------------------------------------------------------

# What the founders themselves can do: read from the families, not from what their company is said to be.
static func describe_skills(founders: Array) -> String:
	var counts: Dictionary = {}
	for founder: Household in founders:
		for skill: Variant in founder.proficiency:
			if float(founder.proficiency[skill]) >= FoundingPreparation.KNOWS:
				var name: String = FoundingCompany.get_skill_name(str(skill))
				counts[name] = int(counts.get(name, 0)) + 1
	if counts.is_empty():
		return "No trade yet"
	var parts: Array[String] = []
	for name: String in counts:
		parts.append("%s (%d)" % [name, counts[name]])
	return UiKit.capital(", ".join(parts))

# All the families bring themselves, so that with the wagons it adds up to the first morning's store (owner, 2026-12-30).
func describe_carries() -> String:
	return describe_goods(FoundingLoad.get_first_store(FoundingLoad.NONE, company))

static func describe_goods(goods: Dictionary, sign: String = "") -> String:
	var parts: Array[String] = []
	for good: String in goods:
		parts.append("%s%d %s" % [sign, int(goods[good]), good])
	return ", ".join(parts)

static func count_prepared(trades: Dictionary) -> int:
	return trades.values().filter(func(trade: Variant) -> bool: return str(trade) != FoundingPreparation.OWN_CHOICE).size()

static func count_word(count: int) -> String:
	var words: Array[String] = ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten"]
	return words[count] if count >= 0 and count < words.size() else str(count)

# The meaning's rows that fit in `room` pixels (a heading included): in a short window the lowest ranked lines give way
# first (the comparison, then wild food; SiteSurvey.RANK_*), the later of two alike first, so fuel and food stay
# longest. Reading order is kept.
static func fit_meaning(font: Font, meaning: Array[Dictionary], width: float, room: float) -> Array[String]:
	var kept: Array[Dictionary] = meaning.duplicate()
	while not kept.is_empty():
		var rows: Array[String] = []
		for entry: Dictionary in kept:
			rows.append_array(wrap_lines(font, [str(entry["text"])] as Array[String], width))
		if MEANING_GAP + LINE * (rows.size() + 1) <= room:
			return rows
		var lowest: int = kept.size() - 1
		for i in range(kept.size() - 1, -1, -1):
			if int(kept[i]["rank"]) < int(kept[lowest]["rank"]):
				lowest = i
		kept.remove_at(lowest)
	return [] as Array[String]

# Lines broken at spaces to fit `width` at the window's font size; continuation rows are indented
# and measured with their indent.
static func wrap_lines(font: Font, lines: Array[String], width: float) -> Array[String]:
	var rows: Array[String] = []
	for line: String in lines:
		var row: String = ""
		for word: String in line.split(" ", false):
			var longer: String = word if row == "" else row + " " + word
			if row != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x > width:
				rows.append(row)
				row = "    " + word
			else:
				row = longer
		rows.append(row)
	return rows

# --- Drawing ----------------------------------------------------------------------------------------------------

# The window's sheet and its head.
func begin(canvas: CanvasItem, area: Rect2, width: float, height: float, title: String, place: String, icon: String) -> void:
	rect = Rect2(area.position + ((area.size - Vector2(width, height)) * 0.5).floor(), Vector2(width, height))
	rect.position.y = maxf(rect.position.y, area.position.y + 6.0)
	UiKit.draw_panel(canvas, rect)
	var band: Rect2 = Rect2(rect.position + Vector2(3.0, 3.0), Vector2(rect.size.x - 6.0, HEAD - 6.0))
	UiKit.draw_band(canvas, band)
	UiKit.draw_icon(canvas, icon, Rect2(band.position + Vector2(20.0, 2.0), Vector2(52.0, 52.0)), UiKit.BRASS_LIGHT)
	canvas.draw_rect(Rect2(band.position.x + 88.0, band.position.y + 12.0, 1.0, 32.0), UiKit.BRASS)
	var room: float = band.size.x - 106.0 - 330.0
	canvas.draw_string(UiKit.title_font(), Vector2(band.position.x + 106.0, band.position.y + 38.0), title, HORIZONTAL_ALIGNMENT_LEFT, room, UiKit.fit_size(UiKit.title_font(), title, room, 28), UiKit.CREAM)
	canvas.draw_string(UiKit.title_font(), Vector2(band.end.x - 330.0, band.position.y + 35.0), place, HORIZONTAL_ALIGNMENT_RIGHT, 306.0, UiKit.fit_size(UiKit.title_font(), place, 306.0, 16), UiKit.CREAM_SOFT)

func heading(canvas: CanvasItem, text: String, x: float, y: float, size: int = 20) -> float:
	canvas.draw_string(UiKit.title_font(), Vector2(x, y + 18.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, UiKit.INK)
	return y + 30.0

# A part of the page kept folded until asked for.
func fold(canvas: CanvasItem, text: String, part: String, x: float, y: float) -> void:
	var wide: float = UiKit.width_of(UiKit.title_font(), text, 14) + 26.0
	button(canvas, text + ("  ›" if unfolded != part else ""), Rect2(x, y, wide, 24.0), {"action": "founding_window", "unfold": part}, UiKit.QUIET, {"size": 14})

func button(canvas: CanvasItem, label: String, button_rect: Rect2, option_data: Dictionary, kind: String, options: Dictionary = {}) -> void:
	var shown: Dictionary = options.duplicate()
	shown["mouse"] = pointer
	if options.get("enabled", true):
		var stored: Dictionary = option_data.duplicate()
		stored["rect"] = button_rect
		action_options.append(stored)
	UiKit.draw_button(canvas, button_rect, label, kind, shown)
