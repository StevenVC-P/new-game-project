# Troubles, laws and great works

What a town does about the problems only size brings, and what it raises to last (M4 of `DEFINITION_OF_DONE.md`). Quarters themselves: `CITY_QUARTERS.md`. Every number is in `EconomyBalance` (Troubles of size, Laws, Great works).

## Troubles (`QuarterTroubles`)

- **Fever** comes of crowding, summer and hunger. It runs two to five months, spreads from quarter to quarter and into the old town, and falls hardest on small children. The player may shut a sick quarter's gates: it spreads less, and no food goes in.
- **Fire** comes of thatch and timber close together in a dry season. The poorer the quarter, the more of it is thatch.

Neither can be bought off. Without laws or works a river city stops somewhere over 100,000 people; with both, one reached 759,000 (`DEFINITION_OF_DONE.md`, Evidence).

## Laws (`TownLaws`)

**A law is only proposed because something happened here:** a fire, a fever, a hungry season, more strangers than the town could take in, a year when many left, debts, a year of too many shops, a quarrel over an inheritance. The event stays on the law's card. So a town's book of laws is its own history, and no two books match.

- **Each helps with one thing and costs somebody something**, and families feel about it as their beliefs lean. The card says both before the player decides.
- **A named family of the old town keeps each one.** An upright keeper makes it bite. One who loses by it looks away, so who is appointed matters. When the line ends, the town finds another.
- **A law can be struck out.** Those who held to it mind more the longer it has stood.
- **One asking at a time**, at least a year and a half apart. Leaving it unanswered lets it lapse.

### What a family leaves (`Inheritance`)

When a home ends, what it had goes to the homes its children founded. A family that believed in a line of descent leaves it **whole** to one child, and one that believed in equals **shares** it among all. Shared, no one quarrels and no fortune lasts. Whole, one home grows strong and the others may never forgive it.

Children who can't agree over something worth having bring it to the player. The judgement moves the goods, costs the losers' trust, and is remembered, so the town may ask for a law: one heir, or equal shares. The law then holds for every family, whatever it believes. In the quarters it decides how large the fortunes grow (`QuarterHouses`). With no child in the town, everything goes to the community.

### What families owe one another (`FamilyDebts`)

A hungry family that still has its own field or workshop asks a neighbour for food before it hires itself out. Whom it can ask, and at what return, depends on the lender's beliefs and their tie: kin ask for less in return, and some beliefs lend more freely than others. It pays out of what it can spare.

A debt left too long is forgiven, given more time, or called in, again by the lender's beliefs. A lender may claim the workshop, and that comes to the player: let it go, pay from the common store, or forbid it. Either way someone remembers. A town that has seen it may ask for a law that no workshop is taken for debt. Then nobody loses one, and lenders are slower to lend. A debt is paid from an estate before the heirs see it.

This changes the old rule of no credit or debt (`ECONOMY_MODEL.md` section 7).

### The price of bread

This changes an owner rule ("the player never sets a price"), under the owner's leave of 2026-12-26. Prices still come from supply and demand. A law can hold bread below its price, and then growers keep part back, sell part at the back door, and in time leave the fields. It feeds the poor this month and can empty the market next year. Whether that trade is worth it is the player's to find out. No law sets a wage or a rent.

## Great works (`GreatWorks`)

Conduit, bridge, walls, great shrine, great granary, college, quay. This also changes an owner rule ("the player never places a building"): the player picks **which of these few, and in which quarter**. Everything a family owns, it still places itself.

- **One at a time, from the Town stage**, paid month by month out of the quarters' common chest in stone, timber, tools and food. A lean chest leaves it half built for years.
- **It costs the same whoever builds it**, so a town of a thousand begins what its grandchildren finish.
- **Where it stands decides who it serves.** A conduit, bridge or quay serves its own side. Walls go round the quarters standing the day they are begun; what comes later lies outside.
- **A family of builders has the raising of it**, and it carries their name.
- **It stands on the map** (`GreatWorkSites` finds the ground, `GreatWorkPainter` draws it as far up as it is paid for). A bridge needs a river; a sea or lake can only be landed on.

A town left to its own leaders makes the law its families most want and begins the work they most want (`TownRule`).

## Checks

`tests/town_laws_validation.gd` and `tests/great_works_validation.gd`. A century with and without laws: `tests/sim/city_growth.gd --laws=best|none`. Turn either off in a whole world with the metas `no_laws` and `no_works`.
