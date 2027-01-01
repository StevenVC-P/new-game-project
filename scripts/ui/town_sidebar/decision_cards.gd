class_name SidebarDecisions
extends RefCounted

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")

# How what needs the player is shown (docs/TOWN_UI.md, One decision at a glance). Systems say all they know about a
# matter, line by line; a player first needs what it is and what can be done. So a card shows its first words, each
# answer carries its price, and the rest opens on a click. Only the most pressing matters stand open; the others wait
# behind one line. What asks for nothing is told apart, under What happened. Nothing is dropped, and nothing here changes
# a card's own content.

# Cards that stand open, and how much of a card's text does.
const OPEN_CARDS: int = 3
const OPEN_TEXT: int = 130
# What there is to read on a card before answering, its title and answers with their prices among it.
const OPEN_WORDS: int = 60
# News told in full; the rest waits behind a line.
const OPEN_NEWS: int = 2
# Below this a matter is an idea for a quiet day: never open, never counted.
const PRESSING: int = 50
# At or above this a matter always stands open: hunger, an army at the gates.
const ALWAYS_OPEN: int = 95
const WHY: String = "Why, and what follows"
# Buttons that only lead elsewhere.
const NAVIGATION: Array[String] = ["show_tab", "focus_household", "select_household", "look_at_family", "show_policies", "open_charter"]

# Whether something on the card can be decided here.
static func is_question(card: Dictionary) -> bool:
	return (card.get("buttons", []) as Array).any(func(button: Dictionary) -> bool: return not NAVIGATION.has(str((button.get("action", {}) as Dictionary).get("action", ""))))

# Something to know and nothing to answer. A danger that points at what can be done about it is not news.
static func is_news(card: Dictionary) -> bool:
	return not is_question(card) and ((card.get("buttons", []) as Array).is_empty() or card.get("tone", "") != SP.TONE_ALERT)

# How many matters want an answer: the number on the Overview tab.
static func count(cards: Array) -> int:
	return cards.filter(func(card: Dictionary) -> bool: return not is_news(card) and int(card.get("priority", 0)) >= PRESSING).size()

# A matter with one free answer, asking the families for some work, is a reminder and not a choice (docs/DECISION_CARDS.md,
# fix 7). Two or more of them make one card that names each and asks for any; hunger and the like still stand alone.
const ASKS: Array[String] = ["make_appeal", "ask_more"]
const ASKS_TITLE: String = "Work the town is short of"

static func is_plain_ask(card: Dictionary) -> bool:
	var buttons: Array = card.get("buttons", [])
	return is_question(card) and int(card.get("priority", 0)) < ALWAYS_OPEN and not card.has("household") and buttons.all(func(button: Dictionary) -> bool: return ASKS.has(str((button.get("action", {}) as Dictionary).get("action", ""))))

static func join_asks(cards: Array[Dictionary]) -> Array[Dictionary]:
	var asks: Array = cards.filter(is_plain_ask)
	if asks.size() < 2:
		return cards
	# The first is the most pressing, and the card stands where it stood.
	var joined: Dictionary = {"kind": "card", "priority": asks[0]["priority"], "tone": asks[0]["tone"], "title": ASKS_TITLE, "lines": [], "buttons": [], "columns": 2, "muted": ["Asking costs nothing. Each family decides for itself."]}
	var asked: Array = []
	var rest: Array = []
	for card: Dictionary in asks:
		joined["lines"].append(str(card["title"]) + ".")
		for line: Variant in card.get("lines", []):
			rest.append("%s: %s" % [card["title"], line] if line == card["lines"][0] else line)
		for button: Dictionary in card["buttons"]:
			if not asked.has(button["action"]["good"]):
				asked.append(button["action"]["good"])
				joined["buttons"].append({"text": button["text"], "action": button["action"]})
	joined["lines"].append_array(rest)
	var kept: Array[Dictionary] = []
	for card: Dictionary in cards:
		if card == asks[0]:
			kept.append(joined)
		elif not asks.has(card):
			kept.append(card)
	return kept

static func get_blocks(cards: Array[Dictionary]) -> Array:
	var blocks: Array = []
	var waiting: Array = []
	for card: Dictionary in cards:
		if is_news(card):
			continue
		if int(card.get("priority", 0)) >= (PRESSING if blocks.size() < OPEN_CARDS else ALWAYS_OPEN):
			blocks.append(shape(card))
		else:
			waiting.append(shape(card))
	add_folded(blocks, waiting, "attention_more", "%d more can wait" % waiting.size())
	return blocks

# What happened: the news among `cards`, then `more` (blocks from elsewhere), with its heading; [] when nothing did.
static func get_news(cards: Array[Dictionary], more: Array = []) -> Array:
	var news: Array = cards.filter(is_news).map(func(card: Dictionary) -> Dictionary: return shape(card)) + more
	if news.is_empty():
		return []
	var blocks: Array = [{"kind": "heading", "text": "What happened"}]
	blocks.append_array(news.slice(0, OPEN_NEWS))
	add_folded(blocks, news.slice(OPEN_NEWS), "attention_news", "%d more" % (news.size() - OPEN_NEWS))
	return blocks

# Cards behind one line that names the first of them.
static func add_folded(blocks: Array, cards: Array, id: String, title: String) -> void:
	if cards.is_empty():
		return
	var names: PackedStringArray = []
	for card: Dictionary in cards.slice(0, 2):
		names.append(str(card["title"]))
	blocks.append({"kind": "expander", "id": id, "title": title, "blocks": cards})
	blocks.append({"kind": "text", "text": "; ".join(names) + (", and others" if cards.size() > 2 else ""), "muted": true})

static func shape(card: Dictionary, why: String = WHY) -> Dictionary:
	var shaped: Dictionary = card.duplicate()
	var lines: Array = (card.get("lines", []) as Array).duplicate()
	var buttons: Array = []
	for button: Dictionary in card.get("buttons", []):
		var shown: Dictionary = button.duplicate()
		for line: String in lines:
			# "Stand firm: the angry grow angrier." belongs on the button that says Stand firm.
			if not shown.has("detail") and line.begins_with(str(button["text"]) + ": "):
				var detail: String = line.trim_prefix(str(button["text"]) + ": ")
				shown["detail"] = detail.left(1).to_upper() + detail.substr(1)
				lines.erase(line)
				break
		buttons.append(shown)
	if not buttons.is_empty():
		shaped["buttons"] = buttons
	# The title, the answers and what stands under the lines are always read; the lines get what is left.
	var read: int = count_words(shaped.merged({"lines": []}, true))
	var open: Array = []
	var length: int = 0
	while not lines.is_empty():
		var words: int = str(lines[0]).split(" ", false).size()
		if read + words > OPEN_WORDS or (not open.is_empty() and length + str(lines[0]).length() > OPEN_TEXT):
			break
		read += words
		length += str(lines[0]).length()
		open.append(lines.pop_front())
	if open.is_empty() and not lines.is_empty():
		# Its first sentence at least, so that no card is only a title.
		var line: String = str(lines.pop_front())
		var ends: int = line.find(". ")
		open.append(line if ends < 0 else line.left(ends + 1))
		if ends >= 0:
			lines.push_front(line.substr(ends + 2))
	shaped["lines"] = open
	if not lines.is_empty():
		shaped["more"] = {"id": "why:" + str(card.get("title", "")), "title": why, "lines": lines}
	return shaped

# All there is to read on a card as it stands, without what is behind "more".
static func count_words(card: Dictionary) -> int:
	var read: PackedStringArray = [str(card.get("title", "")), str(card.get("tag", ""))]
	for line: Variant in (card.get("lines", []) as Array) + (card.get("muted", []) as Array):
		read.append(str(line))
	for button: Dictionary in card.get("buttons", []):
		read.append("%s %s" % [button["text"], button.get("detail", "")])
	return " ".join(read).split(" ", false).size()
