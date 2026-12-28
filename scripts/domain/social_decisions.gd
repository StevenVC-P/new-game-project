class_name SocialDecisions
extends RefCounted

# What a household wants in its dealings with others (docs/HOUSEHOLD_SOCIAL_MODEL.md, Sections 6-8):
# helping with someone's construction, sharing in a shortage, pressing or settling a claim. Each
# returns {"score", "terms"} like FamilyInitiative: weighted reasons in plain words, compared with a
# threshold after a bounded unknown. Ability is checked by the caller (TownSocial).
#
# Every term reads the household's profile (personality, value strengths, trust, standing), its tie
# to the other household, and the town's state, so the same rules can later run on a
# representative profile for a group of households.

const HELP_THRESHOLD: float = 1.5
const SHARE_THRESHOLD: float = 1.5
const RAISE_THRESHOLD: float = 1.5
const AMENDS_THRESHOLD: float = 1.5
const NORM_APPEAL_WEIGHT: float = 1.5
const INCENTIVE_WEIGHT: float = 1.25

# --- POL1f: cohesion and friction (on in every whole world, WholeWorld.has_part; docs/sprint/briefs/POL1f_cohesion_friction.md) ---
# How far a family shares the town's ways (belonging, -1 a stranger to 1 of the town's ways) leans on
# who heeds, who helps, who shares, who presses a claim and who makes amends. Pure functions of state:
# no RNG, nothing saved. Off, none of it is read. Fit constants set by the director from the S0 check.
const FIT_PIVOT: float = 0.25
const FIT_SPAN: float = 0.15
const CLASH_STEP: float = 0.05
const CLASH_CAP: float = 0.15
const HEED_WEIGHT: float = 0.20
const HELP_WAYS_WEIGHT: float = 0.5
const HELP_CLASH_STEP: float = 0.1
const HELP_CLASH_CAP: float = 0.2
const COMMUNAL_WAYS_WEIGHT: float = 0.25
const SHARE_WAYS_WEIGHT: float = 0.25
const SHARE_CLASH_STEP: float = 0.05
const SHARE_CLASH_CAP: float = 0.1
const RAISE_WAYS_WEIGHT: float = -0.5
const RAISE_CLASH_STEP: float = 0.1
const RAISE_CLASH_CAP: float = 0.2
const AMENDS_WAYS_WEIGHT: float = 0.5
# The harsh side of a ways term (toward a stranger, or a clash) grows with the actor's clannish,
# insular and proud values and halves with welcoming, cosmopolitan or adaptable.
const HARSH_STEP: float = 0.25
const HARSH_CAP: float = 1.75
const HARSH_VALUES: Array[String] = ["clannish", "insular", "proud"]
const SOFT_VALUES: Array[String] = ["welcoming", "cosmopolitan", "adaptable"]
const WAYS_MIN_TERM: float = 0.005
# Below this many other households there is no "town's ways" yet: belonging is 0 and no term applies.
const WAYS_MIN_OTHERS: int = 5
const WAYS_BAND_AT: float = 0.33
# A pair clash counts only when both families hold their opposed values this strongly (convictions,
# not preferences; director, 2026-12-04).
const CLASH_PAIR_STRENGTH: int = 2

# --- Helping someone build ------------------------------------------------------------------------

# A household's wish to give its spare time this week to a project: a neighbour's (target set) or a
# communal one (target null).
static func get_help_desire(city: City, household: Household, project: ConstructionProject, target: Household) -> Dictionary:
	var terms: Array = []
	add(terms, -0.5, "it would cost a fifth of its own working day")
	var empathy: int = axis(household, HouseholdCharacter.EMPATHY)
	var sociability: int = axis(household, HouseholdCharacter.SOCIABILITY)
	var diligence: int = axis(household, HouseholdCharacter.DILIGENCE)
	var in_need: bool = target != null and TownSocial.is_in_need(city, target, project)
	if in_need:
		add(terms, 1.0, "they are building their first home" if project.is_home() else "they are in hardship")
	if empathy != 0:
		add(terms, (1.0 if in_need else 0.5) * empathy, ("it is attuned to their need" if in_need else "it notices others' troubles") if empathy > 0 else "it pays little heed to others' troubles")
	if sociability != 0:
		add(terms, 0.5 * sociability, "it enjoys working alongside others" if sociability > 0 else "it keeps to itself")
	if diligence != 0:
		add(terms, 0.5 * diligence, "it is glad of extra work" if diligence > 0 else "it guards its rest")
	add_strength(terms, household, "communal_labor", 0.75, "it values working together")
	add_strength(terms, household, "solitary", -0.75, "it prefers to work alone")
	if target == null:
		add_strength(terms, household, "self_governing", -0.75, "it holds that families should choose their own work")
		add_strength(terms, household, "private_holdings", -0.5, "it puts its own holding first")
		add_strength(terms, household, "deferential", 0.5, "it answers the community's needs")
		if household.trust != 0:
			add(terms, 0.5 * household.trust, "it trusts the gathering's decisions" if household.trust > 0 else "it distrusts the gathering's decisions")
		add_own_ways(terms, city, household, COMMUNAL_WAYS_WEIGHT, "it feels the town is its own", "it does not feel the town is its own")
	else:
		add_strength(terms, household, "mutual_aid", 0.5, "it believes neighbours should help one another")
		add_relationship(terms, household, target, 0.75, get_kin_obligation(household, target), -2.5)
		add_unreturned(terms, household, target)
		add_pair_ways(terms, city, household, target, HELP_WAYS_WEIGHT, HELP_CLASH_STEP, HELP_CLASH_CAP, -1.0, "they hold to the same ways", "their ways are unlike its own")
	add_own_security(city, household, terms, "it cannot spare time from its own work")
	if target != null and in_need:
		add_norm(city, household, TownSocial.NORM_HELP, terms)
	if city.social.incentive:
		add(terms, INCENTIVE_WEIGHT + 0.25 * maxi(0, axis(household, HouseholdCharacter.AMBITION)), "the gathering gives first claim on the stores to families who help")
	add_inspiration(city, household, TownSocial.RECOGNITION_SERVICE, terms, 0.5, "helping is honoured here")
	var appeal: float = CommunityPriority.add_help_appeal(city, household, project, terms)
	if TownCommons.offers_relief(city, project) and TownCommons.needs_relief(household):
		add(terms, EconomyBalance.RELIEF_WEIGHT, "the commons pays food for work on the town's site")
	return {"score": sum(terms), "terms": terms, "appeal": appeal}

# How strongly a household feels bound to help kin: always a strong pull, stronger for close-knit
# and clannish families and toward the household it came from when it reveres its elders, weaker
# for families who hold that children should leave the nest. It weighs the decision; it never
# makes it (owner decision: kinship influences willingness, it does not override autonomy).
static func get_kin_obligation(household: Household, other: Household) -> float:
	var obligation: float = 2.0
	obligation += 0.75 * HouseholdCharacter.get_strength(household, "close_knit")
	obligation += 0.5 * HouseholdCharacter.get_strength(household, "clannish")
	obligation -= 0.5 * HouseholdCharacter.get_strength(household, "leave_the_nest")
	if household.is_child_of(other.id):
		obligation += 0.5 * HouseholdCharacter.get_strength(household, "elder_reverence")
	return maxf(1.0, obligation)

# Help given again and again without return wears thin, even with kin (a little less so with them).
static func add_unreturned(terms: Array, household: Household, other: Household) -> void:
	var they_owe: int = -int(HouseholdMemory.get_tie(household, other.id).get("owes", 0))
	if they_owe < 3:
		return
	var weight: float = minf(2.0, 0.5 * (they_owe - 2))
	if HouseholdMemory.is_kin(household, other):
		weight *= 0.5
	add(terms, -weight, "it has helped them %d times without return" % they_owe)

# An honour the household saw as deserved, and wants to match (TownSocial.judge_recognition).
static func add_inspiration(city: City, household: Household, kind: String, terms: Array, weight: float, reason: String) -> void:
	if household.inspired_by == kind and household.inspired_until >= city.construction.day:
		add(terms, weight, reason)

# --- Long days ------------------------------------------------------------------------------------

# A household's wish to work long days this week: to give its spare time to building out of its
# rest instead of out of its holding. Diligence decides most; unfinished work of its own, a promise
# of help, and ambition add to it; weariness and its own security weigh against. More work, at a
# real cost: a month of long days is a month's hardship (HouseholdMigration).
static func get_hours_desire(city: City, household: Household, project: ConstructionProject, own: bool) -> Dictionary:
	var terms: Array = []
	add(terms, -1.0, "long days cost the family its rest")
	var diligence: int = axis(household, HouseholdCharacter.DILIGENCE)
	if diligence != 0:
		add(terms, 1.0 * diligence, "it is glad of the work" if diligence > 0 else "it guards its rest")
	if own:
		add(terms, 1.0, "its own %s is unfinished" % TownConstruction.get_display_name(project).to_lower())
		if project.is_home() and TownSocial.is_in_need(city, household, project):
			add(terms, 0.5, "it has no proper home yet")
	else:
		add(terms, 0.5, "it has promised its help")
	var ambition: int = axis(household, HouseholdCharacter.AMBITION)
	if ambition > 0:
		add(terms, 0.25 * ambition, "it wants to get on")
	if household.long_weeks_this_month >= 2:
		add(terms, -0.75 * (household.long_weeks_this_month - 1), "it is weary")
	add_own_security(city, household, terms, "it cannot afford to wear itself out")
	var pride: float = GuidingWisdom.add_appeal(city, household, GuidingWisdom.PRIDE, terms) if own else 0.0
	var appeal: float = CommunityPriority.add_hours_appeal(city, household, project, terms)
	return {"score": sum(terms), "terms": terms, "appeal": appeal, "pride": pride}

# --- Sharing in a shortage ------------------------------------------------------------------------

# A donor's wish to give up part of its ration to a household the shortage may drive away.
static func get_share_desire(city: City, donor: Household, recipient: Household) -> Dictionary:
	var terms: Array = []
	add(terms, 2.0, "they may have to leave")
	var empathy: int = axis(donor, HouseholdCharacter.EMPATHY)
	if empathy != 0:
		add(terms, 1.0 * empathy, "it is attuned to their hardship" if empathy > 0 else "it is little moved by others' hardship")
	add_strength(terms, donor, "charitable", 0.75, "it is charitable")
	add_strength(terms, donor, "sharing", 0.75, "it believes in sharing")
	add_strength(terms, donor, "mutual_aid", 0.5, "it believes neighbours should help one another")
	add_strength(terms, donor, "acquisitive", -0.75, "it holds on to what it has")
	add_strength(terms, donor, "each_to_their_own", -0.75, "it holds that each family fends for itself")
	add_strength(terms, donor, "thrifty", -0.25, "it is thrifty")
	GuidingWisdom.add_appeal(city, donor, GuidingWisdom.PREPARE, terms, -1.0)
	var after: int = TownSocial.get_margin_after_giving(donor)
	if after <= HouseholdMigration.DEPARTURE_WARNING_MARGIN:
		add(terms, -6.0, "it lacks reserves of its own")
	elif after <= 4:
		add(terms, -1.5, "its own margin is thin")
	elif after >= 7:
		add(terms, 0.5, "it can spare it")
	var risk: int = axis(donor, HouseholdCharacter.RISK)
	if risk < 0:
		add(terms, 0.5 * risk, "it keeps a margin against the worst")
	add_relationship(terms, donor, recipient, 0.75, get_kin_obligation(donor, recipient), -3.0)
	add_pair_ways(terms, city, donor, recipient, SHARE_WAYS_WEIGHT, SHARE_CLASH_STEP, SHARE_CLASH_CAP, -1.0, "they hold to the same ways", "their ways are unlike its own")
	add_norm(city, donor, TownSocial.NORM_HELP, terms)
	if city.social.incentive:
		add(terms, 1.0, "the gathering gives first claim on the stores to families who share")
	return {"score": sum(terms), "terms": terms}

# --- A claim on a field ---------------------------------------------------------------------------

# Whether a household whose field is trampled presses its claim against the household crossing it.
static func get_raise_desire(city: City, victim: Household, crosser: Household, loss: float) -> Dictionary:
	var terms: Array = []
	add(terms, -1.0, "a quarrel with neighbours costs something")
	if loss >= 0.15:
		add(terms, 2.0, "the crossing costs %d%% of its harvest" % roundi(loss * 100.0))
	elif loss >= 0.05:
		add(terms, 1.0, "the crossing costs %d%% of its harvest" % roundi(loss * 100.0))
	var assertiveness: int = axis(victim, HouseholdCharacter.ASSERTIVENESS)
	if assertiveness != 0:
		add(terms, 0.75 * assertiveness, "it presses its claims" if assertiveness > 0 else "it would rather not confront anyone")
	add_strength(terms, victim, "vindication", 1.0, "it believes wrongs must be answered")
	add_strength(terms, victim, "forgiveness", -1.0, "it is forgiving")
	add_strength(terms, victim, "respect_for_holdings", 0.5, "it holds that claims must be respected")
	if HouseholdMemory.is_kin(victim, crosser):
		add(terms, -2.0, "they are kin")
	var disposition: int = HouseholdMemory.get_disposition(victim, crosser.id)
	if disposition != 0:
		add(terms, -0.5 * disposition, "they are on good terms" if disposition > 0 else "they are already at odds")
	if crosser.standing > victim.standing:
		add(terms, -0.5 * (crosser.standing - victim.standing), "the other family is better regarded")
	add_pair_ways(terms, city, victim, crosser, RAISE_WAYS_WEIGHT, RAISE_CLASH_STEP, RAISE_CLASH_CAP, 1.0, "they hold to the same ways", "their ways are unlike its own")
	add_norm(city, victim, TownSocial.NORM_CLAIMS, terms)
	return {"score": sum(terms), "terms": terms}

# Whether the crossing household makes amends (fencing the field with its own labor) or refuses.
static func get_amends_desire(city: City, crosser: Household, victim: Household) -> Dictionary:
	var terms: Array = []
	add(terms, 0.5, "it would keep the peace")
	add_strength(terms, crosser, "respect_for_holdings", 1.0, "it respects others' holdings")
	add_strength(terms, crosser, "honesty", 0.5, "it owns up to what it does")
	add_strength(terms, crosser, "negotiation", 0.75, "it prefers to settle things")
	var assertiveness: int = axis(crosser, HouseholdCharacter.ASSERTIVENESS)
	if assertiveness != 0:
		add(terms, -0.75 * assertiveness, "it presses its own way" if assertiveness > 0 else "it yields rather than quarrel")
	add_relationship(terms, crosser, victim, 0.75, 1.5, -1.5)
	if victim.standing != 0:
		add(terms, 0.5 * victim.standing, "the other family is well regarded" if victim.standing > 0 else "the other family is little regarded")
	add_own_security(city, crosser, terms, "it cannot spare the labor")
	add_pair_ways(terms, city, crosser, victim, AMENDS_WAYS_WEIGHT, 0.0, 0.0, -1.0, "they hold to the same ways", "their ways are unlike its own")
	add_norm(city, crosser, TownSocial.NORM_CLAIMS, terms)
	add_inspiration(city, crosser, TownSocial.RECOGNITION_CIVIC, terms, 0.5, "keeping the peace is honoured here")
	return {"score": sum(terms), "terms": terms}

# --- Contested land -------------------------------------------------------------------------------

# Whether a household that wants land another household holds (or has just claimed) asks for it.
# `stake`: {"kind" (TownSocial.CONTEST_*), "nowhere_else" (no other land it may use), "nearer" (tiles
# nearer its home than its best other choice), "built" (the holder already works it)}.
static func get_press_desire(city: City, claimant: Household, holder: Household, stake: Dictionary) -> Dictionary:
	var terms: Array = []
	add(terms, -1.0, "asking a neighbour for its land costs something")
	if bool(stake.get("nowhere_else", false)):
		add(terms, 3.0, "it has no other land to work")
	elif float(stake.get("nearer", 0.0)) >= 4.0:
		add(terms, minf(2.0, 0.25 * float(stake["nearer"])), "the land is much nearer its home")
	if bool(stake.get("built", false)):
		add(terms, -1.5, "the other family already works it")
	var assertiveness: int = axis(claimant, HouseholdCharacter.ASSERTIVENESS)
	if assertiveness != 0:
		add(terms, 0.75 * assertiveness, "it presses its claims" if assertiveness > 0 else "it would rather not confront anyone")
	add_strength(terms, claimant, "respect_for_holdings", -1.0, "it holds that a claim belongs to whoever made it first")
	add_strength(terms, claimant, "landholding", 0.5, "it sets great store by land")
	add_strength(terms, claimant, "negotiation", 0.25, "it would rather talk it through")
	if HouseholdMemory.is_kin(claimant, holder):
		add(terms, 0.5, "they are kin and may make room")
	var disposition: int = HouseholdMemory.get_disposition(claimant, holder.id)
	if disposition < 0:
		add(terms, 0.5, "they are already at odds")
	if holder.standing > claimant.standing:
		add(terms, -0.5 * (holder.standing - claimant.standing), "the other family is better regarded")
	# Respecting claims, as a habit or a custom, means not asking for land another family holds.
	var norm_terms: Array = []
	add_norm(city, claimant, TownSocial.NORM_CLAIMS, norm_terms)
	for term: Dictionary in norm_terms:
		add(terms, -float(term["weight"]), str(term["reason"]))
	return {"score": sum(terms), "terms": terms}

# Whether the holder makes room for a household that asked for its land.
static func get_yield_desire(city: City, holder: Household, claimant: Household, stake: Dictionary) -> Dictionary:
	var terms: Array = []
	if bool(stake.get("built", false)):
		add(terms, -2.5, "it would give up the work it built")
	else:
		add(terms, -1.0, "it would give up the land it chose")
	if not bool(stake.get("holder_has_alternative", true)):
		add(terms, -3.0, "it has nowhere else to work")
	var empathy: int = axis(holder, HouseholdCharacter.EMPATHY)
	if bool(stake.get("nowhere_else", false)):
		add(terms, 1.0, "they have no other land")
		if empathy != 0:
			add(terms, 0.75 * empathy, "it is attuned to their need" if empathy > 0 else "it pays little heed to their need")
	add_strength(terms, holder, "sharing", 0.5, "it believes in sharing")
	add_strength(terms, holder, "mutual_aid", 0.5, "it believes neighbours should help one another")
	add_strength(terms, holder, "private_holdings", -0.75, "it puts its own holding first")
	add_strength(terms, holder, "landholding", -0.75, "it sets great store by land")
	add_strength(terms, holder, "acquisitive", -0.5, "it holds on to what it has")
	var assertiveness: int = axis(holder, HouseholdCharacter.ASSERTIVENESS)
	if assertiveness != 0:
		add(terms, -0.5 * assertiveness, "it stands its ground" if assertiveness > 0 else "it yields rather than quarrel")
	add_relationship(terms, holder, claimant, 0.75, get_kin_obligation(holder, claimant), -2.0)
	if claimant.standing != 0:
		add(terms, 0.5 * claimant.standing, "the other family is well regarded" if claimant.standing > 0 else "the other family is little regarded")
	add(terms, 0.5, "they offer their labor in return")
	add_strength(terms, holder, "negotiation", 0.25, "it prefers to settle things")
	var claims: Dictionary = city.social.norms[TownSocial.NORM_CLAIMS]
	if str(claims["status"]) == TownSocial.STATUS_CUSTOM:
		add(terms, -0.75, "the custom here backs its claim")
	add_inspiration(city, holder, TownSocial.RECOGNITION_CIVIC, terms, 0.5, "keeping the peace is honoured here")
	return {"score": sum(terms), "terms": terms}

# Whether a household gives up its holding when the gathering asks for the land for the town's use
# (TownSocial.ask_for_land): its deference, trust, and what it thinks of holding land weigh in,
# and the compensation offered, first claim on the stores for new work.
static func get_yield_to_community_desire(city: City, holder: Household, purpose: String) -> Dictionary:
	var terms: Array = []
	add(terms, -2.5, "it would give up the work it built")
	add(terms, 1.0, "the town needs the ground for its %s" % purpose)
	add(terms, 0.75, "the gathering offers first claim on the stores for new work")
	add_strength(terms, holder, "deferential", 0.75, "it answers the community's needs")
	add_strength(terms, holder, "communal_labor", 0.5, "it values working together")
	add_strength(terms, holder, "common_stores", 0.5, "it holds that the town's needs come first")
	add_strength(terms, holder, "self_governing", -0.75, "it holds that families should decide for themselves")
	add_strength(terms, holder, "private_holdings", -0.75, "it puts its own holding first")
	add_strength(terms, holder, "landholding", -0.75, "it sets great store by land")
	if holder.trust != 0:
		add(terms, 0.5 * holder.trust, "it trusts the gathering's decisions" if holder.trust > 0 else "it distrusts the gathering's decisions")
	add_own_security(city, holder, terms, "it cannot afford to lose its work")
	return {"score": sum(terms), "terms": terms}

# --- Shared terms ---------------------------------------------------------------------------------

static func axis(household: Household, axis_id: String) -> int:
	return HouseholdCharacter.get_axis(household, axis_id)

static func add(terms: Array, weight: float, reason: String) -> void:
	FamilyInitiative.add(terms, weight, reason)

static func sum(terms: Array) -> float:
	return FamilyInitiative.sum(terms)

static func add_strength(terms: Array, household: Household, value_id: String, per_level: float, reason: String) -> void:
	var strength: int = HouseholdCharacter.get_strength(household, value_id)
	if strength > 0:
		add(terms, per_level * strength, reason)

# Kinship, how the household feels about the other, favours it owes them, and any grievance. Kin
# ties start warm (HouseholdMemory.ensure_kin_ties), so with kin only feeling above or below that
# counts: relatives can fall out.
static func add_relationship(terms: Array, household: Household, other: Household, per_disposition: float, kin_weight: float, grievance_weight: float) -> void:
	var kin: bool = HouseholdMemory.is_kin(household, other)
	if kin:
		add(terms, kin_weight, "they are kin")
	var tie: Dictionary = HouseholdMemory.get_tie(household, other.id)
	if tie.is_empty():
		return
	var disposition: int = int(tie["disposition"]) - (HouseholdMemory.KIN_START_DISPOSITION if kin else 0)
	if disposition != 0:
		var words: String = ("they are close" if disposition > 0 else "they have fallen out") if kin else ("they are on good terms" if disposition > 0 else "they are on bad terms")
		add(terms, per_disposition * disposition, words)
	if int(tie["owes"]) > 0:
		add(terms, minf(2.0, float(tie["owes"])), "it owes them for past help")
	if str(tie["grievance"]) != "":
		add(terms, grievance_weight, "a grievance stands between them: " + str(tie["grievance"]))

# A household close to leaving, or a town short of food, keeps its hands at home.
static func add_own_security(city: City, household: Household, terms: Array, reason: String) -> void:
	if TownSocial.get_security_margin(household) <= 2:
		add(terms, -6.0, reason + ": it is close to having to leave")
	elif city.social.get_food_days() < 30.0:
		add(terms, -1.5, "every hand is needed for food")

# What the household sees its neighbours do about a norm, and the community's appeal if it promotes
# it. Conformity is scaled by sociability; the appeal by receptiveness and trust (FamilyInitiative).
# `toward` is -1 where keeping to the norm means not doing what is weighed (keeping something back
# rather than sharing it).
static func add_norm(city: City, household: Household, norm_id: String, terms: Array, toward: float = 1.0) -> void:
	var norm: Dictionary = city.social.norms[norm_id]
	var conformity: float = (float(norm["acceptance"]) - 0.5) * 2.0 * (1.0 + 0.25 * axis(household, HouseholdCharacter.SOCIABILITY))
	if absf(conformity) >= 0.2:
		add(terms, toward * conformity, ("most neighbours " if conformity > 0.0 else "few neighbours ") + str(TownSocial.NORM_PHRASES[norm_id]))
	if str(norm["status"]) == TownSocial.STATUS_CUSTOM:
		add(terms, toward * 0.5, "it is the custom here to " + str(TownSocial.NORM_PHRASES[norm_id]) if toward < 0.0 else "it is the custom here")
	if bool(norm["promoted"]):
		var receptive: Dictionary = FamilyInitiative.get_receptiveness(household, city)
		add(terms, toward * NORM_APPEAL_WEIGHT * float(receptive["factor"]), "the gathering asks families to " + str(TownSocial.NORM_ASKS[norm_id]) + str(receptive["note"]))

# --- POL1f: ways terms ----------------------------------------------------------------------------

static func cohesion_on(city: City) -> bool:
	return WholeWorld.has_part(city, "pol1f_cohesion")

# The terms apply only where cohesion is on (pol1f_read leaves play alone and only lets TownSocial.get_ways
# and the harness read). With fewer than WAYS_MIN_OTHERS other households there is no "town's ways" yet.
static func ways_apply(city: City) -> bool:
	return cohesion_on(city) and city.households.size() - 1 >= WAYS_MIN_OTHERS

# How hard the actor's own character is on what is strange to it: x(1 + 0.25 per clannish, insular
# and proud strength) up to x1.75, and half that again for a welcoming, cosmopolitan or adaptable one.
static func get_harsh_scale(actor: Household) -> float:
	var strengths: int = 0
	for value_id: String in HARSH_VALUES:
		strengths += HouseholdCharacter.get_strength(actor, value_id)
	var scale: float = minf(HARSH_CAP, 1.0 + HARSH_STEP * float(strengths))
	for value_id: String in SOFT_VALUES:
		if HouseholdCharacter.get_strength(actor, value_id) > 0:
			return scale * 0.5
	return scale

# The values a household holds (value id -> strength): the S0 reading (TownPetitions.get_value_fit),
# catalog values at strength > 0 and none of the migrated temperament values. Cached for the day.
static func get_held(city: City, household: Household) -> Dictionary:
	TownSocial.sync_ways_cache(city)
	var cache: Dictionary = city.social._held_cache
	var in_town: bool = city.households.has(household)
	if in_town and cache.has(household.id):
		return cache[household.id]
	var held: Dictionary = {}
	for value_id: String in HouseholdCharacter.get_held_values(household):
		var strength: int = HouseholdCharacter.get_strength(household, value_id)
		if strength > 0 and CultureValues.get_category_of(value_id) != "":
			held[value_id] = strength
	if in_town:
		cache[household.id] = held
	return held

# How much of the actor's own ways the other holds, mapped by the belonging pivot and span to -1..1.
static func get_likeness(city: City, actor: Household, other: Household) -> float:
	var mine: Dictionary = get_held(city, actor)
	if mine.is_empty():
		return 0.0
	var theirs: Dictionary = get_held(city, other)
	var common: int = 0
	for value_id: String in mine.keys():
		if theirs.has(value_id):
			common += 1
	return clampf((float(common) / float(mine.size()) - FIT_PIVOT) / FIT_SPAN, -1.0, 1.0)

# Convictions held against each other: [actor's, other's] pairs of exclusive opposites, both at
# CLASH_PAIR_STRENGTH or more, in the catalog's group order.
static func get_pair_clashes(city: City, actor: Household, other: Household) -> Array:
	var mine: Dictionary = get_held(city, actor)
	var theirs: Dictionary = get_held(city, other)
	var clashes: Array = []
	for group: Array in CultureValues.EXCLUSIVE_GROUPS:
		for first: String in group:
			if int(mine.get(first, 0)) < CLASH_PAIR_STRENGTH:
				continue
			for second: String in group:
				if second != first and int(theirs.get(second, 0)) >= CLASH_PAIR_STRENGTH:
					clashes.append([first, second])
	return clashes

# A pair term from how much the two families' ways are alike (the actor's held values the other also
# holds, through the belonging pivot and span), and a clash term per pair of opposed convictions.
# `harsh` is the sign of the unkind direction (-1 a withheld kindness, +1 a pressed claim): only that
# side is scaled by the actor's character. `clash_step` 0 leaves out the clash term.
static func add_pair_ways(terms: Array, city: City, actor: Household, other: Household, weight: float, clash_step: float, clash_cap: float, harsh: float, of_town: String, strange: String) -> void:
	if not ways_apply(city):
		return
	var likeness: float = get_likeness(city, actor, other)
	var term: float = weight * likeness
	if absf(term) >= WAYS_MIN_TERM:
		if term * harsh > 0.0:
			term *= get_harsh_scale(actor)
		add(terms, term, of_town if likeness > 0.0 else strange)
	if clash_step <= 0.0:
		return
	var clashes: Array = get_pair_clashes(city, actor, other)
	if clashes.is_empty():
		return
	var names: Array[String] = []
	for pair: Array in clashes.slice(0, 2):
		names.append("%s against %s" % [CultureValues.get_display_name(pair[0]), CultureValues.get_display_name(pair[1])])
	add(terms, harsh * minf(clash_cap, clash_step * float(clashes.size())) * get_harsh_scale(actor), "their ways clash: " + "; ".join(names))

# A term from the actor's own belonging alone (its feeling for the town).
static func add_own_ways(terms: Array, city: City, actor: Household, weight: float, of_town: String, strange: String) -> void:
	if not ways_apply(city):
		return
	var belonging: float = float(TownSocial.get_ways(city, actor)["belonging"])
	var term: float = weight * belonging
	if absf(term) < WAYS_MIN_TERM:
		return
	if term < 0.0:
		term *= get_harsh_scale(actor)
	add(terms, term, of_town if belonging > 0.0 else strange)
