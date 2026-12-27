# M1: a town worth leading, the balance record

What each measure asked, its marks (written before the run), and what it showed. Lines 3, 4, 5 and 13 of `DEFINITION_OF_DONE.md` are judged here at small size. Worlds 1 to 60 are for tuning; **worlds 101 to 160 are kept for the final check and not looked at before it.**

## 1. Baseline, with companies, weather and the living market on (2026-12-26)

`tests/sim/campaign.gd` at 8c9f9a2, worlds 1 to 12, eight years, `--site=any` (any land the game doesn't call deadly), the company picked by the seed. The same worlds, sites and companies three ways: played with care (`--road=trade`), carelessly (`--temper=careless`), and left alone (`--road=alone`).

Marks, for the first town of each world:
- played with care, alive at year 8 in at least 10 of 12;
- left alone, clearly weaker: fewer people in at least 9 of 12, and half as many or fewer in the middle world;
- carelessly, no better than left alone in the middle world.

Result so far (8 of 12 worlds in the two played arms, all 12 unled): every town is alive, and **leading hurts**. In the five worlds inside a nation (1, 2, 5, 6, 7) the first town ends with 20, 13, 59, 11 and 41 people when played with care, 37, 30, 87, 59 and 69 when left alone. Careless play is better than careful play in most. The careful player levies families' goods 40 to 90 times, sends 60 to 120 carts for food and wood, and ends with no tools.

## 2. Which lever does it (2026-12-26)

Worlds 1, 2, 5, 6 and 7, eight years, with the town's mood on: the careful trade player as it is, without levies, without carts, without asking families for work, without keeping families at their work, and the town left alone. One arm is the culprit if taking its lever away brings the middle world at least half way back to the town left alone. These worlds were picked because leading lost there, so the gap will look larger here than on fresh ones; the fix is judged on new worlds.

Result: running.
