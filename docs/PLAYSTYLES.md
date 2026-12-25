# Playstyles in the tests

Owner, 2026-12-25: the simulations should try a wider range of playstyles, and that comes before relying on tests to drive direction.

**What was wrong.** Nearly every measure since the leadership work used one player, `led_wise`. It answers cards and plugs whatever is short, alike on every map. It never changed the community's share, set a food reserve, commissioned work in an ordinary run, traded with other towns, drilled, or chose its wagons to suit the land. And the harness's nation had no other towns in it, so living by trade could not be tried at all. What those measures showed is true of that one player.

## The ten (`tests/sim/playstyles.gd`, `--policies=style_<name>`)

| Style | What it is after |
|---|---|
| `hands_off` | Founds the town and lets the families be. The floor. |
| `firefighter` | The old led player's habits: plugs what is short. The baseline. |
| `land_first` | Picks the spot for its plenty, puts hands to it, sells it for what the land lacks. |
| `granary` | Winter first: full stores, slow growth. |
| `trader` | Lives by the road. |
| `commons` | Everything shared, every door open. |
| `free_hand` | What a family makes is its own; the office does little. |
| `iron_hand` | A strong office: levies, fines, drill, few let in. |
| `boomer` | A city as fast as it will go. |
| `tradition` | A people before a place: callings, shared ways, a Speaker. |

All of them act once a week through the game's own controls, in the same town: commissions on, as a real founding has, and four neighbour towns in its nation.

## Using them

- **A claim about "the player" needs all ten,** on every kind of land, with the spread shown. A claim resting on one style names it.
- **Compare styles by land,** not only pooled. The question is whether a style suits a place.
- **A change is good for play** when it widens what works. One style winning everywhere is a dominant answer; every style ending alike means choices don't matter.
- **Size is not the only score.** Read people, hunger, families who left, trust, wealth and its spread, trades practised and what was traded.
- They are scripts, not people. They don't learn, get curious or change their minds. The owner's play outranks them; when it differs, add or correct a style.

## Not covered yet

Founding on a chosen site (the sites are given), road building, war beyond calling the militia, by-laws, a player who changes course mid-game, and careless or experimental play.
