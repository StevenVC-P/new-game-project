# M1: a town worth leading, the balance record

What each measure asked, its marks (written before the run), and what it showed. Lines 3, 4, 5 and 13 of `DEFINITION_OF_DONE.md` are judged here at small size. Worlds 1 to 60 are for tuning; **worlds 101 to 160 are kept for the final check and not looked at before it.**

## 1. Baseline, with companies, weather and the living market on (2026-12-26)

`tests/sim/campaign.gd` at 8c9f9a2, worlds 1 to 12, eight years, `--site=any` (any land the game doesn't call deadly), the company picked by the seed. The same worlds, sites and companies three ways: played with care (`--road=trade`), carelessly (`--temper=careless`), and left alone (`--road=alone`).

Marks, for the first town of each world:
- played with care, alive at year 8 in at least 10 of 12;
- left alone, clearly weaker: fewer people in at least 9 of 12, and half as many or fewer in the middle world;
- carelessly, no better than left alone in the middle world.

Result: **leading hurts, and the second mark fails.** People in the first town at year 8:

| World | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | middle |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| With care | 20 | 13 | 56 | 55 | 59 | 11 | 41 | 79 | 31 | 72 | 0 | 21 | 36 |
| Carelessly | 27 | 61 | 99 | 71 | 34 | 3 | 53 | 40 | 31 | 31 | 19 | 36 | 35 |
| Left alone | 37 | 30 | 85 | 92 | 87 | 59 | 69 | 52 | 81 | 99 | 12 | 22 | 64 |

- Alive with care: 11 of 12. Mark met.
- Left alone has fewer people in 1 world of 12 (world 8), and in 4 of 12 (3, 4, 8 and 10) if the player's later towns are counted: those realms hold 189, 109, 378 and 326 people. Mark failed.
- Careless is far below left alone and level with careful. Met in words, but for the wrong reason: any leading costs a town, however it is done.
- Left alone isn't safe either: four towns (6, 7, 8 and 12) lost a third to two thirds of their people in a late famine.

The careful player levies families' goods 40 to 90 times, sends 60 to 120 carts for food and wood, and in the towns that never grew ends with almost no tools.

## 2. Which lever does it (2026-12-26)

Worlds 1, 2, 5, 6 and 7, eight years, with the town's mood on: the careful trade player as it is, without levies, without carts, without asking families for work, without keeping families at their work, with the usual share for the community instead of the small one it sets (a fifth, where a town left alone keeps three fifths), with an ordinary wagon load, and the town left alone. One arm is the culprit if taking its lever away brings the middle world at least half way back to the town left alone. These worlds were picked because leading lost there, so the gap will look larger here than on fresh ones; the fix is judged on new worlds.

Result: running.
