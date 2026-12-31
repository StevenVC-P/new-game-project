extends RefCounted

# What the player is asked, counted in play (docs/DECISION_CARDS.md): each kind of card on the Overview's Needs attention in
# the towns the player leads in person, how often it comes and in which years, how many answers it offers and how much there is
# to read. It reads what the panel would show and changes nothing. A card's kind is what its first answer does, because its
# title names people and places; a card with nothing to press is told by its title without the names and numbers.
#
#   [CARDS] KIND lines are one JSON a kind, the commonest first; [CARDS] SUM is the game.

const NAVIGATION: Array[String] = ["show_tab", "focus_household", "show_policies"]
# "words" is what stands open on a card before it is answered (SidebarDecisions.shape); "all" is with everything behind "more".

var kinds: Dictionary = {}
# town -> the cards that stood there at the last look, so that one standing for a month counts once.
var standing: Dictionary = {}
var most_at_once: int = 0
var looks: int = 0
var stood: int = 0

func look(towns: Array[City], day: int) -> void:
	for town: City in towns:
		if TownSteward.is_kept(town) or town.households.is_empty():
			continue
		var now: Dictionary = {}
		var asking: int = 0
		for card: Dictionary in SidebarOverviewPage.get_attention(town):
			var kind: String = get_kind(town, card)
			var asks: bool = not get_answers(card).is_empty()
			asking += 1 if asks else 0
			now["%s|%s" % [kind, card["title"]]] = true
			if not (standing.get(town, {}) as Dictionary).has("%s|%s" % [kind, card["title"]]):
				add(kind, card, asks, day)
			kinds[kind]["days"] += 1
		standing[town] = now
		most_at_once = maxi(most_at_once, asking)
		looks += 1
		stood += asking

func add(kind: String, card: Dictionary, asks: bool, day: int) -> void:
	if not kinds.has(kind):
		kinds[kind] = {"kind": kind, "asks": asks, "came": 0, "days": 0, "first_year": day / Calendar.DAYS_PER_YEAR + 1, "answers": 0, "words": 0, "all": 0, "title": card["title"]}
	var one: Dictionary = kinds[kind]
	one["came"] += 1
	one["asks"] = bool(one["asks"]) or asks
	one["answers"] = maxi(int(one["answers"]), get_answers(card).size())
	var read: PackedStringArray = [str(card["title"])]
	for line: Variant in card["lines"]:
		read.append(str(line))
	for button: Dictionary in card["buttons"]:
		read.append("%s %s" % [button["text"], button.get("detail", "")])
	one["all"] = maxi(int(one["all"]), " ".join(read).split(" ", false).size())
	one["words"] = maxi(int(one["words"]), SidebarDecisions.count_words(SidebarDecisions.shape(card)))

# The buttons that do something, and not only lead elsewhere.
static func get_answers(card: Dictionary) -> Array:
	return (card["buttons"] as Array).filter(func(button: Dictionary) -> bool: return not NAVIGATION.has(str((button.get("action", {}) as Dictionary).get("action", ""))))

static func get_kind(town: City, card: Dictionary) -> String:
	var answers: Array = get_answers(card)
	if answers.is_empty():
		return "notice: " + strip_names(str(card["title"]))
	var action: Dictionary = answers[0]["action"]
	var what: String = str(action["action"])
	if what == "petition":
		return "petition: %s" % TownPetitions.get_petition(town, int(action["id"])).get("kind", "gone")
	# "train" and its like carry the matter as the next key: {"action": "train", "feud": ...}.
	var parts: Array = action.keys().filter(func(key: String) -> bool: return key != "action")
	return what if parts.is_empty() else "%s: %s" % [what, action["do"] if action.has("do") else parts[0]]

static func strip_names(title: String) -> String:
	var words: Array = Array(title.split(" ", false)).map(func(word: String) -> String: return "#" if word[0].is_valid_int() else word)
	for index: int in range(1, words.size()):
		if str(words[index]) != "#" and str(words[index])[0] == str(words[index])[0].to_upper():
			words[index] = "~"
	return " ".join(words)

func report(world_seed: int, acts: Dictionary) -> void:
	var list: Array = kinds.values()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["came"] > b["came"] or a["came"] == b["came"] and a["kind"] < b["kind"])
	for one: Dictionary in list:
		print("[CARDS] KIND %s" % JSON.stringify(one.merged({"seed": world_seed})))
	print("[CARDS] SUM %s" % JSON.stringify({"seed": world_seed, "kinds": list.size(), "asking_at_once": most_at_once, "asking_on_a_day": snappedf(float(stood) / maxf(1.0, looks), 0.01), "acts": acts}))
