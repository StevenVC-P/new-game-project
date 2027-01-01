class_name RealmTelling
extends RefCounted

# The story of the player's realm, told from what it remembers (docs/DEFINITION_OF_DONE.md, M6). There is no victory
# screen: the menu tells it whenever it is asked for, a card offers it at each generation's end, and it closes a game
# whose last family has gone. It says what the founders swore and whether it was kept, what happened, which families
# made the place, and what it cost. It judges nothing and changes nothing.
#
# tell() gives [{"heading", "lines": [String], "scene" (a picture's name, ScenePictures; may be wanting)}], the first one the
# title.

const GENERATION: int = 25
# {the year a chapter ends: its heading}. After the last, a chapter for every thirty years.
const CHAPTERS: Array[Array] = [[3, "The first years"], [10, "Putting down roots"], [25, "The children's time"], [50, "The grandchildren's time"]]
const LATER: int = 30
const EVENTS_MOST: int = 5
const FAMILIES_MOST: int = 4
const YEARS_MOST: int = 8
# How much each kind of event matters to the story, by the start of its key in the chronicle (SettlementStage.record).
# The longest that fits counts; the rest are everyday.
const WEIGHTS: Dictionary = {
	"nation_": 10.0, "taken": 9.0, "fell_": 9.0, "crown_marriage_": 9.0, "realm_lost_": 9.0, "daughter_": 9.0, "charter_known_": 8.0,
	"charter_struck_": 8.0, "charter_resworn_": 7.0, "charter_added_": 7.0, "fever_": 8.0, "held_": 8.0, "risen_": 8.0, "rising_crushed_": 8.0,
	"nation_crushed_": 9.0, "monument_": 6.5, "monument_cut_": 6.0, "monument_old_": 5.5, "monument_lost_": 6.5, "age_": 8.0, "age_over_": 7.0, "feud_wedding_": 8.0, "great_": 7.5, "stage_": 7.0, "fire_": 7.0, "fallen_": 7.0, "feud_": 6.5, "feud_over_": 6.0, "quarrel_": 4.5, "house_": 4.5, "belief_": 7.0, "belief_lost_": 6.5,
	"way_old_": 6.0, "way_lost_": 6.0, "treaty_": 6.0, "broke_word_": 7.0, "refused_summons_": 7.0, "camp_burned_": 6.5, "seized_": 6.5,
	"death_": 6.0, "battle_death_": 6.5, "quarter_": 5.5, "law_struck_": 5.0, "say_": 7.0, "ties_": 8.0, "met_": 5.0, "bars_": 7.5, "bars_broken_": 8.0, "bars_fed_": 6.0, "seats_taken_": 9.0, "bread_": 6.5, "law_": 5.0, "tradition_": 5.0, "tradition_lost_": 5.0, "hall_age_": 5.0,
	"first_trade": 5.0, "first_wagon_train": 5.0, "new_family": 5.5, "winter": 5.0, "steward_": 4.0, "weather_": 5.0, "rose_": 9.0, "master_": 4.5,
	"governor_": 5.5, "governor_broke_": 9.0, "coin_first": 6.0, "coin_doubted_": 6.5, "coin_trusted_": 5.0, "coin_famed": 7.0, "coin_recalled_": 5.5,
	# What the people of a place made, and what they fell out over: until 2026-12-28 none of it had a weight, and a dry summer
	# was told of before a hall twenty years in the building.
	"work_done_": 8.5, "work_": 3.0, "hall_": 7.5, "hall_closed_": 6.0, "hall_shut_": 4.0, "hall_keeper_": 1.5, "hall_day_": 2.0,
	"way_": 7.5, "way_gone_": 7.0, "way_learned_": 3.0, "honours_": 5.0, "feast_": 3.0, "right_": 6.0, "right_over_": 4.0,
	"great_end_": 6.5, "holder_left_": 5.0, "mood_": 6.5, "demand_": 6.0, "estate_": 5.5, "parted_": 3.5, "common_woods": 5.5,
	"first_common_levy": 4.0, "tenure_limit_": 6.0, "stalls_": 6.5, "debt_failed_": 7.0, "debt_taken_": 6.5, "debt_work_": 6.0,
	"debt_paid_": 4.0, "borrowed_": 3.0, "grant_town": 7.0, "grant_house": 7.0, "grant_broken_": 6.5, "claim_": 3.0,
	"realm_refused_": 7.0, "realm_left": 9.0, "joined_": 9.0, "passed_to_": 9.0, "quartered_": 6.0, "lent_": 4.5,
	"first_raid": 5.5, "raid_driven_off": 5.0, "moved_out": 5.0, "first_winter": 3.0,
	"hall_for_": 4.5, "left_": 3.0, "sent_to_war_": 6.0, "tenure_": 5.5, "forgiven_": 4.0, "charter": 0.0, "founded_from": 0.0,
}
const EVERYDAY: float = 2.0
# Each more of the same kind in a chapter matters this much less.
const AGAIN: float = 0.55
# Below this it isn't worth a line: one everyday thing in a quiet chapter, never a list of them.
const LEAST: float = 1.5
# A family no one tells anything of is named only if so many homes bear its name.
const MANY_HOMES: int = 3

static func tell(towns: Array[City]) -> Array[Dictionary]:
	if towns.is_empty():
		return []
	var seat: City = towns[0]
	var told: Array[Dictionary] = [{"heading": "The telling of %s" % seat.name, "lines": [describe_span(seat)]}]
	told.append({"heading": "How it began", "lines": get_beginning(seat), "scene": "company_%s" % seat.founding_company["kind"] if seat.founding_company.has("kind") else ""})
	told.append_array(get_chapters(seat))
	for part: Array in [["What they swore", get_charter(seat)], ["The years they speak of", YearNames.get_remembered(seat, YEARS_MOST)], ["The families who made it", get_families(seat)], ["What it cost", get_cost(seat)], ["The other towns", get_others(towns.slice(1))], ["What is left of the founders", get_legacy(seat)]]:
		if not (part[1] as Array).is_empty():
			told.append({"heading": part[0], "lines": part[1]})
	return told

static func get_year(day: int) -> int:
	return day / Calendar.DAYS_PER_YEAR + 1

static func count(number: int, one: String, many: String) -> String:
	return "%s %s" % [TakenTown.format_people(number), one if number == 1 else many]

# A full stop, unless its last words are quoted with theirs.
static func end(text: String) -> String:
	return text if text.ends_with(".") or text.ends_with(".\"") else text + "."

static func describe_span(city: City) -> String:
	var years: int = city.construction.day / Calendar.DAYS_PER_YEAR
	if city.households.is_empty():
		return "It lasted %s. No one lives there now." % (count(years, "year", "years") if years > 0 else "less than a year")
	return "%s after its founding, %s live there." % [count(years, "year", "years") if years > 0 else "Less than a year", count(TownQuarters.get_town_people(city), "person", "people")]

# --- The beginning ---------------------------------------------------------------------------------------------------

static func get_beginning(city: City) -> Array:
	var lines: Array = []
	var story: String = FoundingCompany.describe_story(city.founding_company)
	if story != "":
		lines.append(story)
	for entry: Dictionary in get_events(city):
		if str(entry["key"]) == "founded_from" or str(entry["key"]) == "charter":
			lines.append(end(entry["text"]))
	if lines.is_empty():
		lines.append("A few families stopped here and stayed.")
	return lines

# --- What happened -------------------------------------------------------------------------------------------------------

# The chronicle, each entry with its key. The two are written together (SettlementStage.record), so they run in step.
static func get_events(city: City) -> Array[Dictionary]:
	var keys: Array = city.settlement.recorded.keys()
	var events: Array[Dictionary] = []
	for index: int in city.settlement.chronicle.size():
		var entry: Dictionary = city.settlement.chronicle[index]
		events.append({"key": str(keys[index]) if keys.size() == city.settlement.chronicle.size() else "", "day": int(entry["day"]), "text": str(entry["text"])})
	return events

static func get_kind(key: String) -> String:
	var kind: String = ""
	for start: String in WEIGHTS:
		if key.begins_with(start) and start.length() > kind.length():
			kind = start
	return kind

static func get_chapters(city: City) -> Array[Dictionary]:
	var chapters: Array[Dictionary] = []
	var today: int = city.construction.day
	var events: Array[Dictionary] = get_events(city)
	var from: int = 0
	var index: int = 0
	var shown: Array[String] = []
	while from * Calendar.DAYS_PER_YEAR <= today:
		var until: int = int(CHAPTERS[index][0]) if index < CHAPTERS.size() else from + LATER
		var heading: String = str(CHAPTERS[index][1]) if index < CHAPTERS.size() else "Years %d to %d" % [from + 1, until]
		var first: int = from * Calendar.DAYS_PER_YEAR
		var last: int = until * Calendar.DAYS_PER_YEAR
		var lines: Array = choose(events.filter(func(entry: Dictionary) -> bool: return int(entry["day"]) >= first and int(entry["day"]) < last))
		var size: String = describe_size(city, first, mini(last, today))
		if size != "":
			lines.append(size)
		if not lines.is_empty():
			var scene: String = choose_scene(city, first, last, shown)
			shown.append(scene)
			chapters.append({"heading": heading, "lines": lines, "scene": scene})
		from = until
		index += 1
	return chapters

# The picture of what the town remembers best of those years (YearNames), else of the size it came to in them, else none;
# no picture comes twice.
static func choose_scene(city: City, first: int, last: int, shown: Array[String]) -> String:
	var best: String = ""
	var most: float = 0.0
	for entry: Dictionary in city.year_tale.get("past", []):
		var day: int = (int(entry["year"]) - 1) * Calendar.DAYS_PER_YEAR
		var called: Dictionary = entry.get("called", {})
		var scene: String = YearNames.get_scene(called)
		if day >= first and day < last and scene != "" and not shown.has(scene) and float(called.get("weight", 0.0)) > most:
			best = scene
			most = float(called["weight"])
	if best != "":
		return best
	for stage: int in range(city.settlement.stage_days.size() - 1, 0, -1):
		if city.settlement.stage_days[stage] >= first and city.settlement.stage_days[stage] < last and not shown.has("stage_%d" % stage):
			return "stage_%d" % stage
	return ""

# The few that matter most, in the order they happened.
static func choose(events: Array) -> Array:
	var left: Array = events.duplicate()
	var seen: Dictionary = {}
	var chosen: Array = []
	while chosen.size() < EVENTS_MOST and not left.is_empty():
		var best: Dictionary = {}
		var most: float = LEAST
		for entry: Dictionary in left:
			var kind: String = get_kind(entry["key"])
			var weight: float = float(WEIGHTS.get(kind, EVERYDAY)) * pow(AGAIN, float(seen.get(kind, 0)))
			if weight > most:
				best = entry
				most = weight
		if best.is_empty():
			break
		seen[get_kind(best["key"])] = int(seen.get(get_kind(best["key"]), 0)) + 1
		chosen.append(best)
		left.erase(best)
	chosen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["day"]) < int(b["day"]))
	return chosen.map(func(entry: Dictionary) -> String: return "Year %d. %s" % [get_year(int(entry["day"])), end(entry["text"])])

# How it grew or shrank over those years, from the season's figures (TownRecord).
static func describe_size(city: City, first: int, last: int) -> String:
	if not TownRecord.is_on(city):
		return ""
	var before: float = -1.0
	var after: float = -1.0
	for index: int in (city.record["days"] as Array).size():
		var day: int = int(city.record["days"][index])
		if day <= first or before < 0.0:
			before = float(city.record[TownRecord.PEOPLE][index])
		if day <= last:
			after = float(city.record[TownRecord.PEOPLE][index])
	if before <= 0.0 or after < 0.0 or first >= last:
		return ""
	var people: String = TakenTown.format_people(roundi(after))
	if after >= before * 1.25:
		return "The town grew from %s people to %s." % [TakenTown.format_people(roundi(before)), people]
	if after <= before * 0.8:
		return "The town shrank from %s people to %s." % [TakenTown.format_people(roundi(before)), people]
	return "The town held at about %s people." % people

# --- What they swore -------------------------------------------------------------------------------------------------

static func get_charter(city: City) -> Array:
	var lines: Array = []
	for aim: Dictionary in TownCharter.get_aims(city):
		var years: int = int(aim.get("years", 0))
		var held: int = int(aim.get("held", 0))
		var words: String = "\"%s\"" % TownCharter.AIMS[aim["id"]]["words"]
		if years == 0:
			lines.append("%s It is too soon to say." % words)
		elif held == years:
			lines.append("%s They kept it, all %s." % [words, count(years, "year", "years")] if years > 1 else "%s They kept it, the one year it has been asked." % words)
		elif held == 0:
			lines.append("%s They never kept it, in %s." % [words, count(years, "year", "years")])
		else:
			lines.append("%s They kept it %d years in %d." % [words, held, years])
	for id: String in city.charter.get("struck", []):
		if TownCharter.AIMS.has(id):
			lines.append("\"%s\" They struck it out." % TownCharter.AIMS[id]["words"])
	return lines

# --- Who made it -----------------------------------------------------------------------------------------------------

# The lines with the most homes and the most said of them, each with what is remembered.
static func get_families(city: City) -> Array:
	var homes: Dictionary = {}
	for household: Household in city.households:
		var line: int = city.get_lineage_origin_id(household)
		homes[line] = int(homes.get(line, 0)) + 1
	for line: int in GreatFamilies.get_known(city):
		homes.get_or_add(line, 0)
	var events: Array[Dictionary] = get_events(city)
	var rows: Array = []
	var named: Dictionary = {}
	for line: int in homes:
		var family: String = FamilyNames.pick(FamilyNames.LINEAGES, city, line, "lineage")
		# Two lines may share a name, and the chronicle can't tell them apart.
		if named.has(family):
			continue
		named[family] = true
		var deeds: Array = events.filter(func(entry: Dictionary) -> bool: return is_named(entry["text"], family) and str(entry["key"]) != "charter")
		var all: int = int(homes[line]) + QuarterHouses.count_kin(city, line)
		var worth: float = sqrt(float(all)) + deeds.reduce(func(sum: float, entry: Dictionary) -> float: return sum + float(WEIGHTS.get(get_kind(entry["key"]), EVERYDAY)) * 0.4, 0.0)
		rows.append([worth, line, family, all, deeds])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or a[0] == b[0] and int(a[1]) < int(b[1]))
	var told: Array = rows.filter(func(row: Array) -> bool: return not (row[4] as Array).is_empty() or int(row[3]) >= MANY_HOMES)
	var lines: Array = []
	for row: Array in (told if not told.is_empty() else rows.slice(0, 1)).slice(0, FAMILIES_MOST):
		var deeds: Array = choose(row[4]).slice(0, 2)
		var begin: String = "The %s line %s" % [row[2], "was here from the first." if int(row[1]) < EconomyBalance.FOUNDING_FAMILIES and not TakenTown.is_lived(city) else "came later."]
		var now: String = " No home bears its name now." if int(row[3]) == 0 else " %s its name." % ("One home bears" if int(row[3]) == 1 else "%s homes bear" % TakenTown.format_people(int(row[3])))
		var long: String = FamilyLines.describe_line(city, int(row[1]))
		lines.append("%s%s%s%s" % [begin, now, "" if long == "" else " " + long, "" if deeds.is_empty() else " " + " ".join(deeds)])
	return lines

# The name as a word of its own: "Ash" isn't in "Ashford".
static func is_named(text: String, family: String) -> bool:
	var at: int = text.find(family)
	while at >= 0:
		var next: String = text.substr(at + family.length(), 1)
		if (at == 0 or text[at - 1] == " ") and (next == "" or not (next.to_lower() >= "a" and next.to_lower() <= "z")):
			return true
		at = text.find(family, at + 1)
	return false

# --- What it cost ------------------------------------------------------------------------------------------------------

static func get_cost(city: City) -> Array:
	var lines: Array = []
	var causes: Array = city.hardship_deaths.keys().filter(func(cause: String) -> bool: return int(city.hardship_deaths[cause]) > 0)
	causes.sort_custom(func(a: String, b: String) -> bool: return int(city.hardship_deaths[a]) > int(city.hardship_deaths[b]))
	if causes.is_empty():
		lines.append("No one died of want.")
	else:
		lines.append("%s." % ", ".join(causes.map(func(cause: String) -> String: return "%s died of %s" % [TakenTown.format_people(int(city.hardship_deaths[cause])), str(cause).replace("_", " ")])))
	var left: int = int(city.resources.get("departed_households", 0))
	if left > 0:
		lines.append("%s gave up and left." % count(left, "family", "families"))
	var refused: int = int(city.resources.get("turned_away_households", 0))
	if refused > 0:
		lines.append("%s asked to stay and %s sent away." % [count(refused, "family", "families"), "was" if refused == 1 else "were"])
	return lines

# --- The rest of the realm ----------------------------------------------------------------------------------------------

static func get_others(towns: Array[City]) -> Array:
	return towns.map(func(town: City) -> String:
		var how: String = "founded from here"
		if TakenTown.is_lived(town):
			how = "taken in war" if str(town.product_lines[TakenTown.KEY]["won"]) == TakenTown.WON else "which came without a fight"
		var bond: String = "" if not Realm.is_held(town) else " It %s." % Realm.describe_bond(town).replace("content to be yours", "is content to belong").replace("proud to be yours", "is proud to belong").replace("refuses you", "will send nothing more").replace("uneasy", "is uneasy")
		return "%s, %s: %s.%s" % [town.name, how, count(TownQuarters.get_town_people(town), "person", "people"), bond])

# --- What is left ----------------------------------------------------------------------------------------------------------

static func get_legacy(city: City) -> Array:
	var creed: String = str(city.charter.get("creed", ""))
	if creed == "" or city.households.is_empty():
		return []
	var known: Dictionary = TownDemographics.read(city)
	var share: float = float((known["values"] as Dictionary).get(creed, 0)) / maxf(1.0, float(known["families"]))
	var belief: String = CultureValues.get_display_name(creed).to_lower()
	var held: String = "Nearly every family still holds" if share >= 0.85 else "Most families still hold" if share >= 0.5 else "Some families still hold" if share >= 0.15 else "Hardly a family still holds"
	var lines: Array = ["What the founders held to above all was to be %s. %s to it." % [belief, held]]
	var most: Array = TownDemographics.rank(known["values"])
	if not most.is_empty() and str(most[0][0]) != creed and share < 0.5:
		lines.append("The town is known now for being %s." % CultureValues.get_display_name(str(most[0][0])).to_lower())
	return lines

# --- For the player ----------------------------------------------------------------------------------------------------------

# For the first page: a generation has passed, or no one is left (SidebarOverviewPage.add_warnings).
static func get_cards(city: City) -> Array[Dictionary]:
	var day: int = city.construction.day
	var years: int = day / Calendar.DAYS_PER_YEAR
	if years == 0 or years % GENERATION != 0 or day % Calendar.DAYS_PER_YEAR >= EconomyBalance.TELLING_CARD_DAYS or TakenTown.is_lived(city):
		return []
	return [{"priority": 40, "title": "%d years since the founding" % years, "lines": ["Those who remember the first winter are few. The old ones would tell how it was."], "buttons": [{"text": "Hear it told", "action": {"action": "hear_telling"}}]}]
