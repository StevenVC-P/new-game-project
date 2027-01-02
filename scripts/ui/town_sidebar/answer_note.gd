class_name SidebarAnswerNote
extends RefCounted

# What a press in the panel did, said back at once (docs/TOWN_UI.md): the first stranger to play pressed "Ask families for
# wool", saw the button go, and never knew whether anyone had been asked. Read after the town has changed, so it tells
# what is true now. Views and tools answer for themselves and get "".

const SILENT: Array[String] = ["", "house_for", "select_household", "focus_household", "select_tool", "stop_placing", "open_build_menu", "show_policies", "show_winter_stores", "hear_telling", "show_tab", "toggle_expand", "look_at_family"]

static func describe(city: City, action: Dictionary, pressed: String) -> String:
	var name: String = str(action.get("action", ""))
	if SILENT.has(name):
		return ""
	match name:
		"make_appeal", "ask_more":
			return describe_asking(city, str(action["good"]))
		"bargain":
			return describe_bargain(city, action)
		"withdraw_ask":
			return "The families are no longer asked for %s." % name_good(str(action["good"]))
		"charter":
			return describe_charter(city, action)
		"set_compact_preset":
			return "From now on the community gets %d%% of everything families make." % roundi(TownCompact.get_category_rate(city, TownCompact.FOOD) * 100.0)
		"change_compact_rate":
			var category: String = str(action["category"])
			return "%s: %d%% to the community from now on; the families keep the rest." % [TownCompact.CATEGORY_NAMES[category], roundi(TownCompact.get_category_rate(city, category) * 100.0)]
		"change_release":
			return "Families may now draw on %d%% of what the community holds." % roundi(TownRelease.get_release(city) * 100.0)
		"set_priority":
			return "The community puts this first: %s." % CommunityPriority.get_display_name(city.influence.priority).to_lower()
		"choose_wisdom":
			var wisdom: String = str(action["wisdom"])
			return "The town now holds to this: %s." % GuidingWisdom.NAMES[wisdom] if city.social.wisdoms.has(wisdom) else "That wisdom can't be chosen now."
		"set_kept_at_work":
			var kept: Household = city.get_household_by_id(int(action["household"]))
			return "" if kept == null else ("%s is kept at its work: when food runs short, it eats first." if kept.kept_at_work else "%s eats with everyone else again.") % city.get_household_label(kept.id)
		FamilyFavours.ACTION:
			return describe_favour(city, action)
		SentFor.ACTION:
			return SentFor.describe_coming(city)
		"give_wood":
			var warmed: Household = city.get_household_by_id(int(action["household"]))
			return "" if warmed == null else "Given: %s now has %d wood of its own, and the community's store %d." % [city.get_household_label(warmed.id), TownLedger.get_share(warmed, "wood"), TownLedger.get_community(city, "wood")]
		"menus":
			return "Every page is open now."
		"council_done":
			return "The council goes home. The town keeps the course it was on until the next one."
	return "" if pressed == "" else "You chose: \"%s\"" % pressed

static func describe_bargain(city: City, action: Dictionary) -> String:
	var name: String = city.get_household_label(int(action.get("household", -1))) if action.has("household") else ""
	match str(action["do"]):
		"strike":
			var household: Household = city.get_household_by_id(int(action["household"]))
			var bargain: Dictionary = Bargains.get_bound(city, household) if household != null else {}
			if bargain.is_empty():
				return "%s couldn't take it up after all. Nothing was paid." % name
			return "Agreed: %s takes up the work, and keeps to it for a year.%s" % [name, " You owe them %s within %d days." % [Bargains.describe_goods(bargain), int(bargain["due"]) - city.construction.day] if int(bargain["due"]) >= 0 else ""]
		"pay":
			return "Paid: %s has what you promised." % name
	return "The town has been asked, and no one in particular."

static func describe_favour(city: City, action: Dictionary) -> String:
	var household: Household = city.get_household_by_id(int(action["household"]))
	if household == null:
		return ""
	var name: String = city.get_household_label(household.id)
	match str(action["do"]):
		"ask":
			return describe_bargain(city, {"do": "strike", "household": household.id})
		"honour":
			var honoured: Dictionary = city.favours.get("honoured", {})
			if int(honoured.get("household", -1)) != household.id:
				return "They can't be honoured now."
			return "%s is honoured for %s. %d famil%s call%s it deserved%s." % [name, FamilyFavours.HONOURED_FOR[honoured["category"]], int(honoured["glad"]), "y" if int(honoured["glad"]) == 1 else "ies", "s" if int(honoured["glad"]) == 1 else "", ", and %d mind%s" % [int(honoured["mind"]), "s" if int(honoured["mind"]) == 1 else ""] if int(honoured["mind"]) > 0 else ""]
		"give_place":
			return "It is theirs now, and the town asks no more of it than of any family's own." if FamilyFavours.has_own(city, household) else "It can't be given now."
	return ""

static func describe_asking(city: City, good: String) -> String:
	if not Bargains.get_table(city).is_empty():
		return "Asked: the families know the town wants %s, and those nearest to yes have answered, at the top of the Overview." % name_good(good)
	if not FocusedAppeal.is_active(city, good):
		return "No one was asked: the town has asked too much lately."
	var days: int = FocusedAppeal.get_until(city.influence.appeals[good]) - city.construction.day
	return "Asked: the families know the town wants %s. The asking stands %d days, and any family that takes it up is named on this page." % [name_good(good), days]

static func describe_charter(city: City, action: Dictionary) -> String:
	var id: String = str(action.get("aim", ""))
	match str(action.get("do", "")):
		"choose":
			var picked: bool = not TownCharter.get_aim(city, id).is_empty()
			return "%s \"%s\" %s Nothing is sworn yet." % ["Chosen:" if picked else "Taken back:", TownCharter.AIMS[id]["words"], TownCharter.describe_chosen(city)]
		"swear":
			var words: PackedStringArray = []
			for aim: Dictionary in TownCharter.get_aims(city):
				words.append("\"%s\"" % TownCharter.AIMS[aim["id"]]["words"])
			return "Sworn: %s How the town keeps each is on the Community page." % " and ".join(words)
		"strike":
			return "Struck out: \"%s\"" % TownCharter.AIMS[id]["words"]
		"again":
			return "Sworn again: \"%s\"" % TownCharter.AIMS[id]["words"]
		"add":
			return "Added to the charter: \"%s\"" % TownCharter.AIMS[id]["words"]
	return "The charter stays as it is."

static func name_good(good: String) -> String:
	return GoodsNeedBucketHelper.get_good_display_name(good).to_lower()
