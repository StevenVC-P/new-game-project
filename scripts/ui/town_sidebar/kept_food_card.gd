class_name KeptFoodCard
extends RefCounted

# Families going hungry beside a store the player keeps shut (docs/HUNGRY_FAMILIES.md). Under a compact the player's
# rules keep food back from the common table: so many days of it (City.commons_reserve_days), or a share of all of it
# (TownRelease), whichever is more. It opens to a family only once the family has gone short DANGER_SHORT_DAYS days in
# a month. In the test towns of the views that keep a reserve this was most of all hunger, while the card said "Food
# has run out" and offered farms. This one says whose rule it is, what opening it would do, and offers that.
# It reads the town and changes nothing in play.

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")
# Less kept back than this is as good as an empty store.
const LEAST_DAYS: float = 3.0

static func get_card(city: City) -> Dictionary:
	# With the living market the town's own shortage waits for several hungry families; this card is for any.
	if not TownCommons.is_on(city) or (city.resources["food_shortage"] != true and not city.live_market):
		return {}
	var hungry: int = city.households.filter(func(family: Household) -> bool: return family.short_days_this_month > 0).size()
	var eats: float = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))
	var community: int = TownLedger.get_community(city, "food")
	var kept: int = mini(community, TownCommons.get_reserve(city))
	if hungry == 0 or float(kept) < LEAST_DAYS * eats:
		return {}
	var wait: int = EconomyBalance.DANGER_SHORT_DAYS
	var lines: Array = [
		"%d famil%s gone hungry this month, while the store holds %d food that your rules keep back." % [hungry, "y has" if hungry == 1 else "ies have", kept],
		"A family is let in to it only after %d hungry days in a month." % wait,
		"Opened to all, it would feed the town about %d days. Kept, it is there for a worse month." % int(floor(float(kept) / eats)),
	]
	var buttons: Array = []
	var days: int = city.commons_reserve_days
	if days > 0:
		lines.append("The table keeps back %d days of food." % days)
		var steps: Array[int] = EconomyBalance.COMMONS_RESERVE_STEPS
		var lower: int = steps[maxi(0, steps.find(days) - 1)]
		if lower > 0:
			buttons.append(get_reserve_button(lower))
		buttons.append(get_reserve_button(0))
	if TownRelease.get_release(city) < 1.0:
		lines.append("The community opens %d%% of what it holds to families." % roundi(100.0 * TownRelease.get_release(city)))
		buttons.append({"text": "Let families take more", "action": {"action": "change_release", "steps": 1}})
	if days > 0 and TownRelease.get_release(city) < 1.0:
		lines.append("Whichever of the two keeps back more is the one that holds.")
	return SidebarOverviewPage.make_card(100, SP.TONE_ALERT, "Hungry beside a full store", lines, buttons)

static func get_reserve_button(days: int) -> Dictionary:
	return {"text": "Keep %d days" % days if days > 0 else "Keep none back", "action": {"action": "set_commons_reserve", "days": days}}
