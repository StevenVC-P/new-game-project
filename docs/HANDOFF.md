# Handoff

What is true right now. The plan and the finish line: **`docs/DEFINITION_OF_DONE.md`**. Every other doc, and which to believe: `docs/README.md`. Everything before 26 December: `docs/archive/HANDOFF_2026-12-26.md`.

*Updated 2027-01-01.*

## Start here

- **Now** (owner, 2027-01-01): the faults and gaps below ("Next") are closed, bar speed in a large realm. FW2 to FW5 are built and unplayed. What is left towards fully complete needs people (FW6) or long runs (FW7, FW8).
- **Direction** (owner, 2026-12-29): what a family does reaches the world and comes back (`docs/FAMILY_TO_WORLD.md`). The order, FW1 to FW8, is in `docs/MASTER_ROADMAP.md`; a city of a million is the end game, FW7.
- **The owner now plays more and more** (2026-12-30), and is the fresh eyes a designer who built the thing can't have. What they say after playing outranks any measure. A new game overwhelmed them: prefer mending, joining and cutting to adding (`docs/DECISION_CARDS.md`; the six design questions in the `design-brief` skill).
- **Where work lands:** a branch from `develop`, in its own worktree. Claude Code sessions merge into `develop` when every test passes, and push; `main` is the owner's.
- **Every town founded in the game has the whole world on.** A bare `City.new()` has none of it, so the pinned reference towns hold. A test that founds through `main.gd` gets the whole game unless it sets `main.whole_world = false`.
- The game is called Hearthlines, a working title.

## Waiting for the owner

New since 28 December, all in every new game and all merged. None of the rules here has been measured over many worlds unless it says so; their numbers are judgment.

| Built | What to look for in play | Doc |
|---|---|---|
| **Trouble with reasons:** weather that moves over the world, restless ground where its plates meet, and robbers who weigh a town's riches against its guard and its law. New games only. Measured on 24 worlds: every mark met, two just; no quake struck a town in them | A **new** game, to the end of year three. *When a band came, could you tell why it chose you? Was keeping a watch a real choice?* | `PERILS.md` |
| **What life is like here:** five questions about a town, answered for each kind of family with the cause, on the Community page; a family that finds life hard for long enough goes. On 8 fresh worlds it cost a town led fairly nothing. A grasping ruler loses about a third of their people by it, where a fifth was the limit set; kept until someone has played it. One fair town in four reads harsh, for being closed to people of other ways | Lead a town for three years, then read the card. *Did it say something about your town you hadn't noticed? Did a family's reason for going seem fair?* | `FAMILY_TO_WORLD.md`, As built (FW2) |
| **Places keep their scars, and you can visit them:** pick a town out on the world map and press "Look round" | Look round a town after a war, and again some years on. *Could you tell what had happened before you read it?* | `FAMILY_TO_WORLD.md`, As built (FW3) |
| **What the town sells and why, and what far towns will pay:** the first card of the Trade page; each far town's card says what its people care for | *Did you ever choose where to send a cart by what its people believe?* | `FAMILY_TO_WORLD.md`, As built (FW4, FW5) |
| **Who plans the town,** asked as a first town is founded: you (stakes for homes and work, a slower first year) or its families. The owner played the first three months planning it (2027-01-01) and didn't know what was needed, how much, or what it cost. Bars, numbers and costs on the strip now show all three, the first year's panel says each thing once ("less is more"), the unasked-for block of land for homes is gone, and worn paths are curves whose walkers' ways light up | A **new** game, planning it yourself. *Did you know what to stake next, and why? Did the paths make sense? Is anything still too wordy, or now too bare?* Then one the families plan | `BUILD_THE_TOWN.md` |
| **Families name their price:** press any "ask" button and the nearest to yes answer by name, with what each wants. A promise you don't keep is remembered for a year. Measured: dealing doesn't cost the town food, once farmers refuse to leave a hungry town | *Did asking someone feel like making a deal? Was any price plainly right or plainly silly?* | `BARGAINS.md` |
| **Families say why they build there** (towns the families plan): a spot is marked some days first; lend a hand, ask them elsewhere, or let them be | *Did it still feel like watching?* | `BARGAINS.md` |
| **The cards mended:** saying nothing costs what "Not now" costs, every answer says its price, and news stands apart from questions | *Did you ever feel a card had only one sensible answer?* | `DECISION_CARDS.md` |
| **A simpler start:** a first town opens with two pages and one question, and the rest opens as it grows | Start a **new** game (an older save keeps every page): do things open too slowly, or too fast? | `TOWN_UI.md`, Pages open as the town grows |
| The road runs both ways (FW1) | A trading town for four or five years: is the makers' plea a real choice, and does the one who comes matter? FW1 isn't widened before this | `FAMILY_TO_WORLD.md`, As built |
| Land companies and buying land abroad | Is selling the woods a real choice? How does a fishing town feel? | `LAND_WAYS.md` |
| How families see the land | Do two towns come to treat their woods differently? | `LAND_WAYS.md` |
| Ages of kingdoms | Does a free town's climb feel right beside what a crown gives? | `AGES.md` |
| Monuments | Does choosing the words feel like it matters? | `MONUMENTS.md` |
| Coin in a town of no nation (40 matched games) | Such towns grow about 15% larger with it: too easy? | `COINS_AND_NATIONS.md` |
| Families in large towns, houses of influence (40 matched games) | The Families page in a large town; do the houses move enough to notice? | `CITY_QUARTERS.md` |
| The town map and the land, redrawn | Look at them, winter above all | `TOWN_MAP.md` |
| **People, roads and great works, redrawn** (the people to the owner's pick, design 6, a little smaller, dressed for their trade and climate); the regional map's roads, bridges and trees too | Zoom in on a working day: *can you tell who is doing what, by their dress?* Look at towns in other climates. Follow one person at 10x: too fast, too small? | `TOWN_MAP.md` |
| **Built of what the land gives:** a hard and a soft wood in stands for each climate, the country's rock, and walls of earth, each with its own look, work, wear, warmth and weakness in a quake. Measured on 48 matched towns: no effect on how they do that can be told from luck | Found towns in two climates. *Can you tell what a house is built of? Did you ever care which wood was felled?* | `LOCAL_MATERIALS.md` |
| The evening before, and the menus | Play the evening and the first days; four decisions at the end of the doc | `MENU_REVIEW.md` |
| The opening, after the first playtest | Play it again, and hear the season tunes in play | `OPENING_PLAYTEST.md` |
| **Worlds their plates have shaped:** fire mountains raised in the land, black soil at their feet, copper and tin where the plates leave them. New games only | Settle below a smoking mountain. *Was the soil worth the danger? Could you tell from the map where trouble would come from?* | `WORLD_MAP.md`, The Third Generation |
| New worlds and atlas | Look, and send the brief's reference pictures, which never arrived | `WORLD_MAP.md` |

To read the owner's game: the `playtest-analyst` agent on a copy of `%APPDATA%/Hearthlines/saves/autosave.save`.

## How far each milestone is (`docs/DEFINITION_OF_DONE.md`)

- **M0, one game:** built, bar the last dead switches (line 1).
- **M1, a town worth leading:** built. On 24 used worlds of ordinary land, eight years: careful 354 people, careless 303, a grasping ruler 48, a town left alone 104. Left: line 3's last check (`docs/M1_BALANCE.md`, section 14). Those measures were made on the old planets and haven't been repeated.
- **M2, the first hour:** built. Blind plays (line 2): three of three have reached year 2, and four of five must. Nobody has listened to the sound.
- **M3 and M4, quarters and cities:** built (`docs/CITY_QUARTERS.md`, `docs/LAWS.md`). Open: the quarters send no one to the militia.
- **M5, a living world:** built (`docs/LIVING_WORLD.md`). The hundred-year check holds on four marks of five; trade between other towns is too small.
- **M6, the long climb:** built, not proven (`docs/REALM.md`). The one long climb, on rules since replaced, reached 407,000 people at year 60.
- **M7, release:** begun: settings, crash records, credits, a save kept for each version (`tests/old_saves`, never replace one), a draft store page (`release/`). **Before the game is sold, the owner has to register for Stability AI's community licence.**
- **On trial, on in every game:** `LivedBy`, `GreatQuarrels`, `word_home` and `pol1f_cohesion`. On six used worlds the first two cost 10% of people, which is the limit.
- **Line 9, smoothness: not met.** In the Windows build a realm of 45 towns lives 79 of 100 days at 10x, a month's end taking 1.5 s. The build of 2027-01-01 on another late save (34 towns by its count, so not to be compared): 43 of 45 days at 3x, 107 of 150 at 10x, 110 of 450 at 30x, the worst day 2.1 s. An ordinary town keeps up at every speed. Measure with `Hearthlines.exe -- --self-check=<folder> --speed-from=<save>`, with nothing else running.
- **Open in a founding camp:** a general ask for food does almost nothing (`docs/FIRST_YEAR.md`), since families go for food anyway; the answers now say so (`docs/BARGAINS.md`).
- **Open in free towns' coin:** it gathers in the community's chest, striking takes none of the smith's time, and there are no merchants' loans.

## Next (owner, 2027-01-01: "those gaps and faults first, and then work towards fully complete")

From a look at the running game at a7caf08: the opening, every menu, a village in year 10, a staged great city, the story screen. Not looked at: sound, live play, the realm screens. What was seen is fact; how complete it feels is one reader's judgment.

**A. Faults: mended 2027-01-01** (`opening_validation`, `lived_by_validation`, `town_charter_validation`). Worth knowing:
- *Faces:* there are only ten engravings. A third founder of an age borrows one from the next age, turned round; in 34 of 40 test charters all six looked different. Twelve more are described in `assets/ui/RECIPES.md` and wait for a PC with 13 GB of memory free.
- *The family's page:* the family really had let the belief go. Its profile keeps the last of each kind, so a page asks `HouseholdCharacter.still_holds`.
- *The leap in wood:* during winter the page looked on to the winter after. Only the page was mended; families still plan that far ahead.
- *The realm screens,* looked at once the script loaded again: sound, bar a charter sworn on the first morning that named no belief, now mended.
- *A departed family's number* is no longer given to a new one. A town saved before 2027-01-01 may still do it once more.
- *Still open:* in winter, families plan for the winter after this one as well.

**B. Gaps.**
1. *Years 2 to 10 are heavy to read:* built 2027-01-01. Plain asks for hands are one card, "Work the town is short of", and a trade proposal is five steppers. Not yet played.
2. *A city looks like a city:* built 2027-01-01 (`docs/CITY_QUARTERS.md`). Joined rows and paved streets in the middle, looser houses outward, stalls on a square, and a temple, market hall, guildhall, belfry and inn a player knows from afar. Not yet played.
3. *The realm's story:* built 2027-01-01, a book to leaf through (`telling_book.gd`).
4. *Speed in a realm of 45 towns* (line 9): **still open.** Cheaper look-ups took under a tenth off a mean day, with both test realms ending exactly the same. A day's work is spread thinly over hundreds of functions, and the main thread waits while the towns live it. Going much further means towns finishing their day across several frames, which touches every rule that reads another town.
5. *A new Windows build:* made 2027-01-01 from `develop`, in `ngg-scars\build\Hearthlines`. The owner plays that one.
6. *Towns with no toolmaker:* mended 2027-01-01. A price for a good nobody had sold stood still for ever; now it fades (`docs/MARKET_MODEL.md`). One town of three families, a daughter town in world 553, still began with no tools, with the rule and without it.

**C. Then fully complete.** FW2 to FW8 in the roadmap's order, until every line of the definition of done holds. None of the 14 is closed today. Three need more than building:
   - *Differences between games* (lines 4 and 13): three marks of six, on rules since changed; the ten-view measure below.
   - *The great city* (line 14): 159,000 people at most in a campaign, on old rules; the mark is a million.
   - *Play:* the table above is still waiting. Only people can say if it is fun.

**Not to be merged without the owner:** `feature/founder-builds` (worktree `ngg-build`, its doc `FOUNDER_BUILDS.md` there), where the player places the buildings. They want to play it first. Whether building is a core mechanic is theirs to say, so leave the founding choice as it is meanwhile.

Look at the game again with `scripts/dev/godot_run.ps1 tests/visual/<name>_capture.gd -Windowed -ScriptArgs "<folder>"` (off screen and muted): `opening`, `menus` (add `grown=720`), `town_looks` (`save=<file>`), `quarters`, `families`, `telling`. In `town_looks`, autumn and winter stop at a straight line because the script turns the season without letting a day pass. That is the picture, not the game.

### Later, and the long measures

1. **The owner plays the opening both ways** (`docs/BUILD_THE_TOWN.md`; the night's report is at the top of `docs/sprint/briefs/BUILD1_overnight.md`).
2. **Hear how FW2 to FW5 play** before widening any of them.
3. **FW6 and FW7:** strangers play (only the owner can find the five; `docs/STRANGERS_PLAY.md` says how to run each hour), then the great city.
4. **Kept for FW8,** because the rules will change before then:
   - *The ten-view measure* on unused worlds 421 to 430 (388 to 397 were used by `docs/BARGAINS.md` on 2026-12-31): `python scripts/dev/ten_views.py --trial` in a worktree nobody edits, about eight hours with four games at a time. It decides the four rules on trial (no worse than 10% fewer people; feuds in a quarter to six in ten games; one that measures as nothing is deleted) and lines 4 and 13. It was stopped after 14 games on 2026-12-28. In world 388 the commune's town died at year 8 and strong office's fell to 7 people, out of wood and tools after three years of bad weather, where the other views had 370 to 820: see whether the game had shown them why.
   - *Line 3's last check:* ten years, worlds 101 to 160, four players, marks in `docs/M1_BALANCE.md`, section 14. About seven hours.
   - *Nine long campaigns* on worlds 379 to 387, by three roads, for the new line 6, and the clean timing of line 9.
   - *Two more blind plays* (line 2 needs four of five; three of three so far). The game draws no pictures while its window is minimised. Use the `blind-player` agent, which is now asked at random what the screen shows and marked against the save (`docs/SCREEN_QUESTIONS.md`, with what its first two sessions found). Its first session, a new world, reached year 2 as well, but that player had been shown the project's instructions, so whether it is the fourth is the owner's to say.
   - *Release* (lines 10 to 12): pictures at 4K, store screenshots, measured requirements, a clean-folder install, ten campaigns without script errors.

## Decisions that stand (don't reopen without the owner)

- The five fixed points in `DEFINITION_OF_DONE.md`.
- No price caps or floors in barter; families plan needs 1 to 12 months ahead by their values.
- Token budget: writing 70%, planning 20%, testing 10% (`.claude/rules/tokens.md`). Balance claims need a matched measure on sites not used for tuning, its marks written first.
- Agents (owner, 2026-12-26): only for blind plays and for checking saves on risky merges.

## Risks and gotchas

- Still to do with a window: `tests/benchmarks/great_city_bench.gd` (never run).
- `pow()` and `exp()` round differently on the main thread than on a worker: anything a town works out in its day must run through `DayRunner.run_abreast`, or a saved game may drift from one played on.
- D: is a spinning disk: run `scripts/dev/fast_logs.ps1` in a new worktree, and import once.
- A save whose second town was founded after its first year may show different borders on the regional map: a nation's age is now counted from the day its town was founded. Saves from before 2026-12-28 keep their old planets.
- The perils are in games begun from 2026-12-31 on: an older save keeps the old dice for weather and raids, in every town it founds or takes.
- **Worlds used up to 595** (2027-01-01), and 421 to 430 kept for the ten-view measure. A fresh measure starts at 596.
- Three generations of worlds now, each pinned in `tests/world_generator_validation.gd`. A change to what a world looks like is a fourth, never an edit to the third. A game begun on the evening of 2026-12-31, between 39778ae and the merge that brought the third, finds its faults moved (`docs/SAVED_GAMES.md`).
- Saves from before 2026-12-31 have no founding choice, stakes or ground quarrels, and play on as they did.
- Relative paths land in the main folder. Use absolute ones.
- `tests/world_map_flow_validation.gd` is flaky (wheel-zoom drift); the gate reruns it once.
- Luck alone moves a town's people at year 8 by about 30. `--meta=reroll` in `divergence_check.gd` measures it.
- Older worktrees: `ngg-auth-runs`, `ngg-authority`, `ngg-market`, `ngg-merge`, `ngg-s-pol1f`, `ngg-s-woodm` and `ngg-sprint` hold uncommitted files. Leave them.
