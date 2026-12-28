class_name SiteHint
extends RefCounted

# Whether a town can stand on the land under the pointer, and why not, said beside the pointer itself (owner's
# playtest, 2026-12-28: the answer was in a panel at the far side of the screen). It waits until the pointer rests, so
# it never chases a hand crossing the map. The rule is FoundingSiteHelper's; the words are its explain().

const REST_MSEC: int = 220

var tile: Vector2i = Vector2i(-1, -1)
var since: int = 0
var was_due: bool = false

func point_at(new_tile: Vector2i) -> void:
	if new_tile != tile:
		tile = new_tile
		since = Time.get_ticks_msec()
		was_due = false

func is_due() -> bool:
	return tile != Vector2i(-1, -1) and Time.get_ticks_msec() - since >= REST_MSEC

# True once, when the pointer has rested long enough: the screen has something new to draw.
func just_became_due() -> bool:
	if was_due or not is_due():
		return false
	was_due = true
	return true

# `place`: the recommended place the tile belongs to (FirstSites), {} for ordinary land; `offers` what the tile holds.
static func get_words(reason: String, place: Dictionary, offers: String) -> Dictionary:
	if reason != FoundingSiteHelper.VALID_FOUNDING_SITE:
		return {"title": "No town here", "body": FoundingSiteHelper.explain(reason), "tone": VisualStyle.COLOR_WARNING}
	var more: String = "" if offers == "" else " Here: %s." % offers.to_lower()
	if not place.is_empty():
		return {"title": "Recommended: %s" % str(FirstSites.NAMES[place["kind"]]).to_lower(), "body": "%s Click to look it over." % (str(place["why"]).trim_suffix(".") + "."), "tone": UiKit.BRASS}
	return {"title": "A town can stand here", "body": "Click to see what the land would give.%s" % more, "tone": UiKit.GREEN}

func draw(canvas: CanvasItem, reason: String, place: Dictionary, offers: String, at: Vector2, area: Rect2) -> void:
	var words: Dictionary = get_words(reason, place, offers)
	UiKit.draw_note(canvas, words["title"], words["body"], at, area, words["tone"])
