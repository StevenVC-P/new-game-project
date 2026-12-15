extends RefCounted

# Player activity (owner, 2026-11-07, Player Agency option A): what the game puts before the player,
# day by day, and whether it is a choice. Read only: it looks at what the town sidebar would show
# (SidebarOverviewPage.get_attention) and at the openings the player has elsewhere, and changes
# nothing. A month's line (one JSON per town and month) holds:
# - every card shown, counted on the day it first appears (an onset) and by days shown;
# - each card as a decision or a notification. A decision offers the player something to do: a
#   button that acts on the town (an appeal, a land tool, a trade, the militia, a building), or one
#   that opens the community page, where the wisdoms and the priority are chosen. A card with no
#   button, or one that only opens a list to read, is a notification;
# - the other openings: families whose wish (FamilyAmbitions) has waited past their patience, wisdoms
#   the player may choose now, the Speaker to appoint, the trader in town;
# - what the stand-in player did (the divergence check's count), the stage, and the town's size.

const NAVIGATION_ONLY: Array[String] = ["families", "work", "town"]

var previous_titles: Dictionary = {}
var month: Dictionary = {}

func begin_month(city: City) -> void:
	month = {"cards": {}, "decision_onsets": 0, "notification_onsets": 0, "decision_days": 0, "trader_days": 0, "first_decision_day": -1, "onset_days": []}

static func is_decision(card: Dictionary) -> bool:
	for button: Variant in card.get("buttons", []):
		if not (button is Dictionary) or not (button as Dictionary).has("action"):
			continue
		var action: Dictionary = button["action"]
		if str(action.get("action", "")) != "show_tab":
			return true
		if not NAVIGATION_ONLY.has(str(action.get("tab", ""))):
			return true
	return false

func observe_day(city: City, day_of_month: int) -> void:
	if month.is_empty():
		begin_month(city)
	var titles: Dictionary = {}
	var any_decision: bool = false
	for card: Dictionary in SidebarOverviewPage.get_attention(city):
		var title: String = str(card["title"])
		var decision: bool = is_decision(card)
		titles[title] = decision
		any_decision = any_decision or decision
		var seen: Dictionary = (month["cards"] as Dictionary).get(title, {"days": 0, "onsets": 0, "decision": decision})
		seen["days"] = int(seen["days"]) + 1
		if not previous_titles.has(title):
			seen["onsets"] = int(seen["onsets"]) + 1
			if decision:
				month["decision_onsets"] = int(month["decision_onsets"]) + 1
				(month["onset_days"] as Array).append(day_of_month)
				if int(month["first_decision_day"]) < 0:
					month["first_decision_day"] = day_of_month
			else:
				month["notification_onsets"] = int(month["notification_onsets"]) + 1
		month["cards"][title] = seen
	month["decision_days"] = int(month["decision_days"]) + (1 if any_decision else 0)
	month["trader_days"] = int(month["trader_days"]) + (1 if city.trade.is_trader_here() else 0)
	previous_titles = titles

# The month's line, with the openings outside the cards read at its end.
func end_month(city: City, label: String, month_index: int, player_acts: int) -> Dictionary:
	var waiting_wishes: int = 0
	for household: Household in city.households:
		if household.ambition != "" and household.ambition_months > EconomyBalance.AMBITION_PATIENCE_MONTHS:
			waiting_wishes += 1
	var wisdoms: int = 0
	for wisdom: String in GuidingWisdom.ALL:
		wisdoms += 1 if GuidingWisdom.can_choose(city, wisdom) and not GuidingWisdom.is_active(city, wisdom) else 0
	var line: Dictionary = month.duplicate(true)
	line.merge({
		"label": label,
		"month": month_index,
		"stage": city.settlement.stage,
		"households": city.households.size(),
		"people": city.get_total_population(),
		"waiting_wishes": waiting_wishes,
		"wisdoms_choosable": wisdoms,
		"speaker_open": TownRegard.can_appoint(city),
		"player_acts": player_acts,
	})
	month = {}
	return line

static func append(path: String, line: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null:
		push_error("attention observer: cannot write " + path)
		return
	file.seek_end()
	file.store_line(JSON.stringify(line))
	file.close()
