class_name SidebarWinterStores
extends RefCounted

# Winter stores (WIN1c; docs/sprint/briefs/WIN1_winter_options.md, sections 1-2): what the community keeps
# back for winter and what it does with the wood it holds, in the Community page's Shared resources in both
# modes. A lead card says where homes' wood came from and who holds it (always shown, it is the reading);
# under one expander each option is a card with its state tag, what it does, what it costs now, and whether
# it is working or misfiring, and its switch. Every word comes from WinterOptions (and FamilyWood) readings;
# nothing here decides anything. Clicks answer through main.gd's set_winter_option, give_wood and
# show_winter_stores.

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")
const SECTION_ID: String = "community_winter_stores"
const FOOTER: String = "None of these is always right. Wood kept warms hearths; wood traded or given goes where you send it."

# The blocks for Shared resources: the lead card, then the expander holding the options. Empty where no
# hearth burns (no winter fuel in this town).
static func get_blocks(city: City) -> Array:
	if not TownFuel.is_on(city):
		return []
	var open: int = 0
	var on: int = 0
	for id: String in WinterOptions.IDS:
		var state: String = WinterOptions.get_state(city, id)
		open += 1 if state != WinterOptions.LOCKED else 0
		on += 1 if state == WinterOptions.ON or state == WinterOptions.PAUSED else 0
	var inner: Array = []
	for id: String in WinterOptions.IDS:
		if id == WinterOptions.SELL:
			inner.append(get_offer_card(city))
		inner.append(get_option_card(city, id))
	inner.append(get_gift_card(city))
	inner.append({"kind": "text", "text": FOOTER, "muted": true})
	return [
		get_lead_card(city, open, on),
		{"kind": "expander", "id": SECTION_ID, "title": "Winter options (%d open, %d on)" % [open, on], "blocks": inner},
	]

# Where homes' wood came from last month, who holds it, and the cold homes by reason; with a pointer to
# the options when hearths are cold now.
static func get_lead_card(city: City, open: int, on: int) -> Dictionary:
	var lines: Array = []
	lines.append_array(WinterOptions.get_town_warmth_lines(city))
	if lines.is_empty():
		lines.append("No month's warmth has been read yet: the first month of cold will show where homes' wood comes from.")
	lines.append(WinterOptions.get_holders_line(city))
	var muted: Array = []
	var plan_line: String = FamilyWood.get_plan_line(city)
	if plan_line != "":
		muted.append(plan_line)
	var cold: int = WinterOptions.count_cold_now(city)
	var tone: String = SP.TONE_ALERT if cold > 0 else ""
	if cold > 0:
		lines.append("%d hearth%s cold now." % [cold, " is" if cold == 1 else "s are"])
	muted.append("Winter options open to you: %d; on: %d. Open the list below to set them." % [open, on])
	var card: Dictionary = {"kind": "card", "title": "Winter stores", "tag": "%d cold" % cold if cold > 0 else "", "lines": lines, "muted": muted}
	if tone != "":
		card["tone"] = tone
	return card

# The tag, tone and lines shared by the option cards: what it does, what it costs now, then how it is going.
static func get_option_card(city: City, id: String) -> Dictionary:
	var state: String = WinterOptions.get_state(city, id)
	var title: String = WinterOptions.NAMES[id]
	var lines: Array = [WinterOptions.get_does_line(city, id)]
	var muted: Array = []
	var tone: String = ""
	if state == WinterOptions.LOCKED:
		muted.append(WinterOptions.OPENS[id])
		return {"kind": "card", "title": title, "tag": "locked", "lines": lines, "muted": muted}
	lines.append(WinterOptions.get_now_line(city, id))
	var outcome: Dictionary = WinterOptions.get_outcome(city, id)
	match str(outcome["kind"]):
		"working":
			tone = SP.TONE_GOOD
		"misfiring", "paused":
			tone = SP.TONE_CAUTION
	if str(outcome["text"]) != "":
		lines.append(("Misfiring: " if str(outcome["kind"]) == "misfiring" else "Working: " if str(outcome["kind"]) == "working" else "") + str(outcome["text"]))
	var notice: String = WinterOptions.get_notice(city, id)
	if notice != "":
		muted.append("Why it opened: " + notice)
	var card: Dictionary = {"kind": "card", "title": title, "tag": state, "lines": lines, "muted": muted, "columns": 2, "buttons": get_switches(city, id)}
	if tone != "":
		card["tone"] = tone
	return card

static func get_switches(city: City, id: String) -> Array:
	var buttons: Array = []
	if id == WinterOptions.BARTER:
		var chosen: String = WinterOptions.get_barter_good(city)
		buttons.append({"text": "Off", "toggle": true, "active": chosen == "", "action": {"action": "set_winter_option", "id": id, "value": ""}})
		for good: String in WinterOptions.BARTER_GOODS:
			buttons.append({"text": WinterOptions.get_good_name(good), "toggle": true, "active": chosen == good, "action": {"action": "set_winter_option", "id": id, "value": good}})
		return buttons
	var on: bool = WinterOptions.is_on(city, id)
	buttons.append({"text": "On", "toggle": true, "active": on, "action": {"action": "set_winter_option", "id": id, "value": true}})
	buttons.append({"text": "Off", "toggle": true, "active": not on, "action": {"action": "set_winter_option", "id": id, "value": false}})
	return buttons

# Offering freely is the release (TownRelease), always the player's: a mirror of Giving back's buttons.
static func get_offer_card(city: City) -> Dictionary:
	var percent: int = roundi(TownRelease.get_release(city) * 100.0)
	var lines: Array = ["Families take what's offered as their natures lead: those who take first, then the ordinary, the proud last. %d wood is kept back for hearths in danger." % TownRelease.get_held_back(city, "wood")]
	var summary: Dictionary = WinterOptions.get_warmth_summary(city)
	var short: int = (summary["reasons"].get(WinterOptions.STORE_SHORT, []) as Array).size()
	lines.append("Last month %d wood was taken from the store; %d hearth%s it didn't reach." % [roundi(float(summary["store"])), short, "" if short == 1 else "s"])
	var humbled: int = city.households.filter(func(h: Household) -> bool: return h.humbled_months > 0).size()
	if humbled > 0:
		lines.append("Misfiring: %d proud famil%s went cold or were humbled rather than take." % [humbled, "y" if humbled == 1 else "ies"])
	var card: Dictionary = {"kind": "card", "title": "Offered to families: %d%%" % percent, "tag": "always", "lines": lines, "muted": [], "columns": 2}
	if TownRelease.is_on(city):
		card["buttons"] = [
			{"text": "Release less", "action": {"action": "change_release", "steps": -1}},
			{"text": "Release more", "action": {"action": "change_release", "steps": 1}},
		]
	else:
		card["muted"] = ["Offering applies once the town keeps a compact: until then every hearth burns from the one store."]
	return card

# Give firewood is on each family's card (Families page); this row says what it is and how it went.
static func get_gift_card(city: City) -> Dictionary:
	var lines: Array = ["On a family's card (Families page): Give firewood gives it a month of its hearth's wood from the community's store.", WinterOptions.get_gift_line(city), WinterOptions.get_gift_outcome(city)]
	var muted: Array = ["Resentment shows on the family's tie lines and the trust reading." if city.social.enabled else "Social life is off here, so no one judges a gift."]
	var buttons: Array = [{"text": "Show families", "action": {"action": "show_tab", "tab": "families"}}]
	return {"kind": "card", "title": "Give firewood", "tag": "always" if TownCompact.is_set(city) else "compact only", "lines": lines, "muted": muted, "buttons": buttons}

# main.gd's "show_winter_stores" (the fuel card's and the notices' button): the Community page with the
# options open and scrolled to them. A view switch: the sidebar's click handler marks the click handled.
static func open(sidebar: TownSidebar) -> void:
	sidebar.show_tab(TownSidebar.TAB_COMMUNITY)
	sidebar.expanded[SECTION_ID] = true
	sidebar.rebuild()
	var target: float = 0.0
	for prim: Dictionary in sidebar.prims:
		if str(prim.get("p", "")) == "hit" and prim["action"].get("id", "") == SECTION_ID:
			target = (prim["rect"] as Rect2).position.y - TownSidebar.HEADER_HEIGHT - 8.0
			break
	sidebar.dirty = true
	sidebar.scroll_to(maxf(0.0, target))

# The Overview's notice for an option that opened and was not taken: the problem, once, and the way to it.
static func get_notice_cards(city: City) -> Array:
	var cards: Array = []
	for entry: Array in WinterOptions.get_open_notices(city):
		cards.append({"kind": "card", "priority": 40, "tone": SP.TONE_INFO, "title": "%s is open to you" % WinterOptions.NAMES[entry[0]], "lines": [entry[1]], "buttons": [{"text": "Winter stores", "action": {"action": "show_winter_stores"}}]})
	return cards
