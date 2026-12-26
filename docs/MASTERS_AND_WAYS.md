# Masters, and the ways of a craft

**Status:** built 2026-12-25 on `feature/second-craft` (`TownMasters`, `CraftWays`); off by default, on with the whole world; harness `--meta=town_masters`, with the product lines. Unplayed and unbalanced: every number is a first guess (`WAY_*`, `MASTER_*`, `BID_*` in `economy_balance.gd`).
**From:** `docs/TOWN_TRADES_PROPOSAL.md`, T2. The owner, 2026-12-25: a master "should be meaningful to the other mechanics and interplay in consequence with the longer game".

## The idea

Any family can learn a trade by doing it, and in a year or two is as good as anyone needs. So a master who only taught faster would matter for one year.

A master brings a **way** instead: knowledge that practice doesn't give. It lives in families and nowhere else. It passes to pupils and to children, it can grow into the town's tradition, and it dies with the last family that holds it. The player isn't buying a bonus. They decide **who will own the knowledge**, and what the town owes for it.

## The choice that lasts: who may learn

| Terms | At first | Years later |
|---|---|---|
| **It keeps its secrets** | Masters come gladly | One family holds the town's craft. If it leaves or dies out, the craft goes. It can grow into a great family |
| **One family learns** (18 months) | The player picks from three; an ambitious family passed over resents it | Two families hold it. The town picked a winner |
| **Anyone may learn** (30 months) | Fewer masters come | The pupil and up to three more families who want the craft learn it. Nobody owns it, and it spreads widest. It is also the slowest to teach, so a master who leaves early leaves nothing |

These answer the first of the world-view questions, who owns what's made, for knowledge.

## How it reaches the rest of the game

| System | What passes between them |
|---|---|
| Food | No master sets out until the community can show its first six months' keep, handed over when it comes. After that the community owes it food every month, for three years in all. In a hungry month the families going short see it fed, and trust falls, most among the egalitarian. Where the community is short, a family learning from it pays, if it keeps two months of its own food. Two months unpaid, it teaches no one, and leaves if it can't feed itself |
| Homes | With no house empty it lodges, and builds its own from the community's timber as any family does. With none in half a year it leaves |
| The town's word | If it leaves unpaid or homeless, every family trusts the town less, and for three years other masters are slow to come |
| Culture | The master holds its own region's values, not the town's. A pupil slowly takes one on |
| Families' ties | Teacher and pupil grow close; those set below the master, or passed over, do not |
| Generations | A child who takes up the trade takes the way along. A family that leaves the trade forgets it in some years |
| Great families | Where one holds the right to a trade, no master of it will come |
| Work | A holder makes up to 30% more at its craft, and is drawn to it. A small town can open a trade it is too small for |
| The town's order | An order for the craft's goods brings a master sooner, and helps keep one |
| Trade | The craft's goods fetch 8% more in other towns for each holder, up to three; half as much again once a tradition |
| Newcomers | A tradition (three holders, eight years) draws families |
| Other towns | They send for families who hold a way: match them, let the family choose, or forbid it. Forbidden, it stays, resents it, and remembers at the next offer |
| The chronicle | Arrivals, learning, traditions and losses are recorded |

**Staying** at the end of its years is read from how it lived: its keep, its trust, friends and enemies, children with homes here, a place to work, and whether it thinks as the town does. The card gives the reasons, so the player can see a loss coming and act.

## Rules it keeps

- The player assigns no one. A pupil is offered teaching; what the family then works at is its own choice.
- A town houses its own families first. A master gets no house ahead of them.
- Nothing is taken from a town without masters: no trade is capped for want of one.

## Why a master comes before its home (2026-12-25)

At first a master who had agreed waited on the road until a house stood empty, and the town planned one from the community's goods. In eight-year runs that house often never came: nobody had reason to give their time to it, and where families own what they make the community had no timber. One town waited more than five years. Keep failed the same way: a town of the merchant lord sent for nine masters and lost each to an empty community store, with months of food in its families' larders. So the master now comes and builds for itself, and a pupil's family may pay.

That was still not enough where families own what they make: guild and merchant-lord towns went on losing masters over a stipend no common store of theirs could pay. So a master who can live by its craft now stays unpaid, and teaches no one. The terms then suit different world views: open teaching needs a community that pays, one family's learning can be bought by that family, and secrets cost nothing.

**The first keep (2026-12-25).** Of 24 towns that then sent for a master, nine lost it, most within months. They were small, hungry towns that promised three years' food with three months' in store. Nothing stopped them, so the player learned the price by breaking the town's word. Now a master comes only where the town can show its first six months' keep, and brings that food into its larder: the town is told it can't afford one before it promises, and the master has time to live by its craft.

## Not built

- Research questions 6 and 7 (how long an apprentice took, what towns offered) would replace the teaching times and the keep.
- A way improved here, rather than only kept.
- The town that wins a master away growing stronger for it.
- Two masters at once.

## Done means

The owner left the definition to Claude (2026-12-25). Town trades (second craft, the town's order, masters and ways) are done when each line below is ticked, with its evidence. Until then the branch stays unmerged.

- [x] Masters and ways built, with their own test (fa284b5, 14 checks pass).
- [x] **It happens in play.** Of 24 towns over eight years (fa70755), 13 had a master by the end of year 5, and 10 of those hold its way at year 8 (one of them through a second master). Five had one later: two hold the way, three lost it, all in small hungry towns. Four never sent for one, and two sent and no one came.
- [x] **The choice matters, most in the first years.** The three kinds of teaching leave different towns: who holds the way, and whether it is lost. Read on the same seven towns under each kind (`open_house`, 8 years; the open runs at 76c3687, the others at fa70755; the eighth open town was still playing). Six had a master by year 2. Families holding the way in those six at the end of year 5: 23 taught openly, 16 through one pupil, 11 kept in the family. Open teaching reaches most families but finishes last, so a master who leaves in year 3 leaves nothing: that lost the way in two towns, and one pupil had already learned it in one of them. Kept in the family, only the master's own line ever holds it. By year 8 the counts have closed up (15, 18 and 15), and no effect on how many people a town has can be told from luck in so few towns.
- [x] **It does no hidden harm.** Four towns end empty with masters and the same four without. A town has 4 more people with them on average (from 41 fewer to 50 more); luck alone moves it by 5 fewer (from 52 fewer to 97 more). Hungry days are 27 fewer a town. Hunger deaths fall from 24 to 6, but 18 of the 24 were one town's.
- [x] **The control is untouched.** `free_town`, which sends for no one, plays the same with the switch on or off (4 towns, 8 years: the same people, food, hunger and trust).
- [x] **The cards read well** on screen: nothing cut off, every choice showing its cost (`tests/visual/masters_capture.gd`, 2026-12-25).
- [x] **The second craft's food question is answered.** Balanced start 1 made 18% less food with as many farms. Over ten towns the craft costs 3% of the food made (3.4% and 2.9% in two versions of the game), and no more towns die. That town swings by chance: with the craft it made 36,805 in one version and 40,787 in the other.
- [x] A save and determinism audit finds nothing open: the whole branch diff read by its author, not a second reader, and `tests/town_trades_save_validation.gd`, which plays on 390 days from a real save file (passes at fa70755).
- [x] The full gate is green on the final code (76c3687: 135 of 135; only docs and test id files since).
- [x] Merged into `develop`, off by default and on with the whole world, with `docs/HANDOFF.md` and `docs/TOWN_TRADES_PROPOSAL.md` up to date.

**How the open lines are judged** (written before the last runs). Twenty-four towns, eight years, three world views, each played three ways: with masters, without, and without but with its luck dealt again from day 300 (`--meta=reroll`).

- *In play:* of the towns whose master came by the end of year 5, and so had its three years, most hold its way at year 8. Towns whose master came later are counted apart, and so are towns that never could send.
- *Harm:* no more towns end empty than without masters, and the change in people, town by town, is no worse than luck alone makes it.

Not part of done: who owns the workshop (T3), the merchant's advance (T4), balance across all ten world views, and becoming a default. The owner playing it is the real test, and comes after.
