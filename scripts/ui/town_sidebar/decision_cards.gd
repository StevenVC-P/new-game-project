class_name SidebarDecisions
extends RefCounted

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")

# How what needs the player is shown (docs/TOWN_UI.md, One decision at a glance). Systems say all they know about a
# matter, line by line; a player first needs what it is and what can be done. So a card shows its first words, each
# answer carries what follows from it, and the rest opens on a click. Only the most pressing matters stand open; the
# others wait behind one line. Nothing is dropped, and nothing here changes a card's own content.

# Cards that stand open, and how much of a card's text does.
const OPEN_CARDS: int = 3
const OPEN_TEXT: int = 130
# Below this a matter is an idea for a quiet day: never open, never counted.
const PRESSING: int = 50
# At or above this a matter always stands open: hunger, an army at the gates.
const ALWAYS_OPEN: int = 95
const WHY: String = "Why, and what follows"

# Something to know and nothing to answer, unless it is pressing.
static func is_news(card: Dictionary) -> bool:
	return (card.get("buttons", []) as Array).is_empty() and int(card.get("priority", 0)) < ALWAYS_OPEN and card.get("tone", "") != SP.TONE_ALERT

# How many matters want an answer: the number on the Overview tab.
static func count(cards: Array) -> int:
	return cards.filter(func(card: Dictionary) -> bool: return not is_news(card) and int(card.get("priority", 0)) >= PRESSING).size()

static func get_blocks(cards: Array[Dictionary]) -> Array:
	var blocks: Array = []
	var waiting: Array = []
	var news: Array = []
	for card: Dictionary in cards:
		if is_news(card):
			news.append(shape(card))
		elif int(card.get("priority", 0)) >= (PRESSING if blocks.size() < OPEN_CARDS else ALWAYS_OPEN):
			blocks.append(shape(card))
		else:
			waiting.append(shape(card))
	add_folded(blocks, waiting, "attention_more", "%d more can wait" % waiting.size())
	add_folded(blocks, news, "attention_news", "Word about town (%d)" % news.size())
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
	var open: Array = []
	var length: int = 0
	while not lines.is_empty() and (open.is_empty() or length + str(lines[0]).length() <= OPEN_TEXT):
		length += str(lines[0]).length()
		open.append(lines.pop_front())
	shaped["lines"] = open
	if not lines.is_empty():
		shaped["more"] = {"id": "why:" + str(card.get("title", "")), "title": why, "lines": lines}
	return shaped
