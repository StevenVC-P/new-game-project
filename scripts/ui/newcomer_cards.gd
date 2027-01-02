class_name NewcomerCards
extends RefCounted

# The families who would come to an empty house, on the Families page above those who live here (SentFor): each with what it is
# like and whom it would get on with, and one button. Read-only.

static func get_blocks(city: City) -> Array:
	if not SentFor.is_on(city):
		return []
	var coming: String = SentFor.describe_coming(city)
	if coming != "":
		return [{"kind": "text", "text": coming, "muted": true}]
	var offers: Array = SentFor.get_offers(city)
	if offers.is_empty():
		return []
	var price: int = SentFor.get_price(city)
	var held: int = TownLedger.get_community(city, "food")
	var blocks: Array = [
		{"kind": "heading", "text": "Who shall have the empty house?", "note": "one a season"},
		{"kind": "text", "text": "Send for one of these, or leave it to whoever comes.", "muted": true},
	]
	for place: int in range(offers.size()):
		var family: Household = SentFor.make(offers[place], -1)
		var ways: Array = FamilyBonds.get_ways_block(family)["items"].map(func(item: Dictionary) -> String: return str(item["text"]))
		var calling: String = SidebarFamiliesPage.get_calling(family)
		var source: Dictionary = offers[place]["source"]
		blocks.append({
			"kind": "card", "title": "From %s" % source["name"] if source.has("name") else "From far off", "tag": "%d people" % family.total_population,
			"lines": [(calling + ". " if calling != "" else "") + ", ".join(ways) + "."],
			"muted": [SentFor.describe_fits(city, offers[place])],
			"buttons": [{"text": "Send for them: %d food" % price, "enabled": held >= price, "detail": "" if held >= price else "The common store has %d." % held, "action": {"action": SentFor.ACTION, "place": place}}],
		})
	return blocks
