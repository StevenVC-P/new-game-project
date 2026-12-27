# How a town comes to a trade: proposal

**Status:** T0 (the second craft) and T1 (the town's order) built 2026-12-25 on `feature/second-craft`, off by default and on with the whole world. T2 (masters) built the same day on the same terms: `docs/MASTERS_AND_WAYS.md`. T3 (who owns the workshop) built 2026-12-26 on `feature/v1`; T4 is not built. The owner took the four recommendations the same day. T1 as built: see First milestone.
**From:** the owner's research on historical settlement economics (2026-12-25). Its cases are at the end; they were not checked against sources here.
**Code read:** `feature/common-fields` at 685e253, which is ahead of `develop`. `docs/PLAYSTYLES.md`, `docs/MIDDLE_YEARS.md` and `OutsideDemand` are on that branch.

## Where it stands (handoff, 2026-12-25, evening)

Branch `feature/second-craft`, worktree `ngg-town-trades`, with `develop` (ee5935d) merged in. Gate 133 of 133 at 02a0775: the failures at 640e695 went once `town_orders` was listed as an added saved field, so default play is unchanged. Unmerged, unplayed.

**Smoke runs at 02a0775** (forested and balanced, five starts each, four years, `style_middle@carving`; one run each, not a measure). One balanced town dies in all three arms, so nine live towns:

| | Neither | Second craft | Both |
|---|---|---|---|
| People a town (mean) | 57 | 56 | 58 |
| Days of food in store (median) | 117 | 66 | 85 |
| Days families went short of food, a town (mean) | 116 | 103 | 103 |
| Deaths from hunger | 0 | 0 | 0 |
| Baskets made a town (mean) | 58 | 73 | 95 |
| Carved goods made a town (mean) | 34 | 38 | 129 |

- **Orders now fill in five live towns of nine** (one at 640e695): 160, 110, 44, 20 and 10 bought. Both the specialism fix and the merge of `develop` came between, so the gain isn't put down to either.
- **Where they don't fill:** two are towns of six families where no family ever reviewed its work for the order; in two larger ones families did review (147 and 133 times) and nobody sold a carving.
- **Carvers make far more than the order buys** (804 made, 160 bought in the clearest town).
- **The rise in hungry days did not repeat.** It was 110 to 197 at 640e695 and is 116 to 103 here. The dead town supplies most of both means, and among the rest one town got worse and one better.
- **The second craft costs about 3% of a town's food** (3.4% and 2.9% over ten towns, in two versions of the game), and stores are lower in seven live towns of nine. No more towns die. Balanced start 1, which made 18% less, swings that much by chance.

**T2, masters, is built** (`docs/MASTERS_AND_WAYS.md`, with its checklist). T3 (who owns the workshop) and T4 (a merchant's advance) are not started.

## The problem

The research concludes that the player should shape not only which trades grow, but how they are paid for, owned, organized and regulated. Today:

- **Most trades can't be asked for.** The player can encourage food, wood, tools or home improvement (`TownInfluence.ACTIVITIES`). A player who wants a town of carvers, lime burners, masons or sculptors plays as if they had chosen nothing (`docs/PLAYSTYLES.md`).
- **Nobody owns a workshop.** A building records who works it (`assigned_household_id`), not who owns it. "Who owns what's made?" is the first of the five questions that tell world views apart, and for workshops it has no answer in play.
- **A small town can't start a trade.** Every family already has a job, and a town of six families needs a tenth of a tanner (`docs/FAMILY_WORK_PROPOSAL.md`, on `docs/family-work`).

## What the research confirms, and what it changes

| Finding | In the game |
|---|---|
| Families combined farming with seasonal craft | **Missing.** Proposed as the second craft at home, waiting since 2026-12-22 |
| Regional demand matters more than the town's size | `OutsideDemand`, built, never earned its place, removed 2026-12-27 |
| Resources, transport and food security steer trades | Built: deposits, trade routes, hunger in every family's choice |
| Trades call up supporting trades | Built: `LineNeeds`, off with the product lines |
| Skill lives in people and passes through families | Built: `HouseholdEconomy.learn`, inheritance, the guildhall. **Missing:** learning from another family, and skill the town keeps |
| Government changes the reasons and doesn't assign the work | Already the rule. The levers are too few |
| The same trade can be owned in different ways | **Missing** |
| Trades fail through fuel, customers, debt or lost craftsmen | Partly: deposits, woods and inputs run out. **Missing:** a lost customer, a family's debt, a craftsman lured away |

## The player's decision

For a trade the town lacks or wants more of: **do we back it, how, and who will own it?** This comes up a few times a year, as a petition or on the Trade page. Each backing also brings a later moment, when its term ends, its debt falls due or its craftsman gets a better offer.

The right answer depends on the land, on who would buy, on what the community can pay, and on what its families believe. Families still choose their own work: a backing adds a reason to their scoring and never assigns anyone.

## How it works: four backings

**1. The town's order.** The community promises to buy a set amount of one good each month, for one or two years, paying in coin or food.
- It pays the market's price on the day. What it guarantees is the sale, not the price, because the player never sets a price (owner, 2026-12-12).
- Families weigh it as a sure customer.
- The cost is a store of goods the town may not be able to use or sell. Breaking the order costs trust, most with the families who took up the work. When it ends, families who lived on it look at their work again.

**2. Bringing in a master.** The community offers a home, a year's food and tools to a family that knows a trade nobody here does.
- Who answers depends on the offer, on the nation's towns, and on whether their values fit.
- For its keep, the family teaches one local family.
- The cost is what was paid, and the resentment of families who got no such help. A master may also leave when the term ends, taking the skill along if nobody learned it.

**3. Who owns the workshop.** Chosen when the community helps pay for one, and changeable later at a cost in trust.

| Owner | Who pays to build and mend | Who keeps the goods | What goes wrong |
|---|---|---|---|
| The family | The family | The family, less the town's share | It may leave or sell elsewhere, and rich families pull ahead |
| The town, leased | The community | The family, less a rent | A high rent empties it, and the community carries the repairs |
| Several families together | Those families | Shared by the work each gave | Quarrels over shares, and one feud can stop it |

A fourth way, a workshop the town runs with its own workers, waits. It needs wages, which the game doesn't have.

**4. A merchant's advance.** A merchant lends a family materials against finished goods. The family starts with nothing of its own, then owes. A bad season leaves it in debt and working for the merchant. The town may forbid advances, allow them, or buy a family out.

**What the player sees of a trade:** *unknown, known, established, specialized* or *renowned*, read from the town as it is (who has the skill, whether it feeds a household, how much is sold away, how many have learned it). These are descriptions. They unlock nothing, and they fall as well as rise.

## All sixteen interventions

| Research | Where it goes |
|---|---|
| Guaranteed purchases, production contracts | The town's order |
| Recruiting masters, sponsored apprenticeships, free land or housing | Bringing in a master |
| Public workshops, leases, cooperative investment | Who owns the workshop |
| Merchant recruitment and advances, startup loans | The merchant's advance. `TownCredit` lends to the town only |
| Exclusive privileges | Exists for great families (`GreatFamilies.give_right`). Later: for a term, and for any family |
| Preferential access to resources | Later, with the rules for the woods |
| Tax exemptions | Later: a trade's share waived for a term (`TownCompact` has a share per trade) |
| Startup grants, bounties | Left out at first. An order does the same work and gives the town goods for its money |
| Artisans kept by the community | Later: suits towns that hold goods in common, once orders work |
| Market rights, quality certification | Later: needs a town's reputation abroad, and goods that differ in quality |

## Order of building

Each step has its own switch, off by default.

- **T0. The second craft at home** (`docs/FAMILY_WORK_PROPOSAL.md`, steps 1 and 2). It comes first because without it an order for ten baskets a month has nobody to fill it. Three of the research's cases (Lavenham, Bergslagen, Cihuatecpan) are of this kind.
- **T1. The town's order.** The first milestone of this brief.
- **T2. Bringing in a master.** Orders then have trades the town never knew.
- **T3. Who owns the workshop.** The largest step: ownership has to be saved, inherited, and settled when a family leaves.
- **T4. The merchant's advance,** after ownership, since a debt needs something to be held against.

## T3 as built (2026-12-26)

`scripts/domain/town_tenure.gd` (`TownTenure`, saved on `City.tenure`, numbers `TENURE_*`, test `tests/town_tenure_validation.gd`), on with the whole world. Where it differs from the table above:
- The town has one way of holding workshops, not a choice at each building, so the decision stays one at city size. It takes nothing from anyone: it holds for new workshops, and for old ones as they change hands. It can be raised again after two years.
- A family keeps its workshop when it turns to other work, and whoever works it then pays a fifth of their own part in goods. Hungry owners sell cheap to families with food to spare who like to own. So a famine moves workshops into fewer hands, and nobody chose it.
- When one family lets two or more, the player is asked whether to forbid it.
- Partners join by belief and by how they get on; a feud breaks the partnership up.

The trade standings can come with T1, as text only.

## First milestone: T1

**As built** (`scripts/domain/town_orders.gd`, numbers `ORDER_*` in `economy_balance.gd`, test `tests/town_orders_validation.gd`, harness `--meta=town_orders`), where it differs from the plan below:
- An order is also a reason for a family to look at its work again (`OccupationReview.ORDERED`). A price alone never was one.
- It pays in food or coin, so it works outside a nation too. It keeps a month of the town's food back.
- Goods brought and not paid for also cost trust. An order that runs its term costs none.
- It raises what the town wants in store, so workshops and second crafts make more of the good.
- The standings shown stop at *specialized*. *Renowned* needs a record of what is sold away, which nothing keeps yet.

**The plan:**

- **New file** `scripts/domain/town_orders.gd` (`TownOrders`), switch `town_orders`. Orders are kept in a saved table on the city: good, monthly amount, what pays, start, term, amount delivered.
- **Families' choice:** one term in `FamilyInitiative`, built like `OutsideDemand.add_term`. It eases "others already make it" up to the amount ordered, and it fades as hunger nears.
- **Monthly purchase:** the split and payment in `CommunityLevers.buy`, limited to the order. Goods move through `TownLedger`, and rates go in `economy_balance.gd`.
- **Player's side:** a card on the Trade page showing what the order will cost over its term and what the community holds now. One open order at first.
- **Needs** a nation's town for coin. Paying in food would let it work anywhere.
- **Test:** an order draws a family; a hungry family ignores it; the community never pays more than it has; a broken order costs trust; an order survives a save.

## Scale

An order, a lease and a standing are one record per trade, not per family. The family's side is one more term in a choice it already makes, so the daily cost should not grow with the number of orders. At city size, grouped families answer an order by the share of them it suits.

## Measures

One smoke run at T1. Before anything becomes a default, a matched measure using the playstyles and not only `led_wise`:
- **Main:** do players who choose carving, lime, masonry or statues get towns that work at them? Today the choice does nothing.
- **Second:** at T3, do `commune`, `guild` and `merchant_lord` end up with different owners and different troubles?
- **Costs to watch:** hunger (hands drawn off the fields was how led towns fell), community stores drained by orders, trust.

## Risks, and the cheapest check

- **An order may starve the town.** Led towns already fall by calling hands off the fields. The card should say how many the town's work feeds, as the newcomer's card does.
- **The riskiest assumption is that a sure customer changes what families do.** Price alone once didn't: no family cut wood at a high price, because price never made a family reconsider its work (C1f). Check it first by tracing one town with a large order. If no family's choice changes, the fault is in when families reconsider, not in the order's size.
- **Too many levers.** Four backings, not sixteen, and each has to give a different trouble to earn its place.

## Decisions (all taken as recommended, owner 2026-12-25)

1. **Build the second craft at home first, with its own five recommendations.** *Recommended: yes.*
2. **An order guarantees the sale and never the price.** *Recommended: yes.* The research's "agreed prices" would reopen the rule that the player sets no price.
3. **Three kinds of owner at first,** leaving town-run workshops until there are wages. *Recommended: yes.*
4. **A trade's standing describes and never unlocks.** *Recommended: yes.* The research says the same.

## The research's cases, and what each teaches the design

Supplied by the owner. Treat figures as estimates: no rate in the game should rest on one until it has been sourced.

| Place | What happened | For the design |
|---|---|---|
| Bethabara, North Carolina | About a dozen founders made a regional craft and trade center within years | A tiny town can have a trade if the region buys |
| Lavenham, England | Nearly 40% of taxable people worked in cloth, often on and off | Second craft |
| India's villages | Artisans kept by harvest shares or land in return for service | Artisans kept by the community |
| Bergslagen, Sweden | Farming families ran mines and furnaces together, by season | Shared ownership, winter work |
| Jiangnan, China | Cloth towns brought in food and sold cloth | A town can live by trade, and starve by it |
| Tosa, Japan | A government buying monopoly was resented; loosening it raised output and tax | Orders must not become the only buyer |
| Arita, Japan | Potters from abroad and good clay made an industry that ate its fuel | Bringing in a master, and the rule for the woods |
| Cihuatecpan, Mexico | About 200 houses farmed, made stone tools and worked fiber | Second craft |
| Maras, Peru | Shared salt water, ponds held family by family | Common resource, private workplace |
| Mande communities, West Africa | Specialist families kept several related crafts | Related crafts within a line |
| Philippine uplands | Sold forest goods, bought coastal manufactures | Trade for what the land lacks |
| Pacific islands | Exchange carried by alliance and prestige as well as need | Trade that rests on standing between towns (later) |
