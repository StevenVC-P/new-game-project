# Taxing and giving back

Owner decisions, 2026-11-19 (playtest of the founding window). Code: `scripts/domain/town_release.gd` (`TownRelease`), with the compact in `TownCompact`. Test: `tests/town_release_validation.gd`.

## What the owner decided

- **The compact is not chosen at founding.** The founding window is a choice to *begin the settlement* or *choose families carefully* (the founders' trades). A fuller family menu comes later. A town founded through the window starts at the Shared compact (60% of what families make goes to the community, `EconomyBalance.DEFAULT_COMPACT_PRESET`). The player changes it in town, on the Community page ("Share of production").
- **Two levers: tax and redistribution.** The compact is the tax. The new lever, *Giving back*, is one percentage: how much of what the community holds families may draw on (`city.release`, default 100%, in 10% steps). What it holds back feeds, warms and builds only for families in danger.
- **Families draw by their culture.** The owner wants a tax-and-redistribution system that differs by culture: some families hoard and take from the commons first, others are too proud to take. **Everyone tries to survive first, but taking makes the proud unhappy.**

## How it works

Each family's stance comes from its value strengths (`TownRelease.get_stance`), weighted:

| Stance | Values that lean to it | Food and fuel |
|---|---|---|
| Hoards | acquisitive, private holdings, lavish (against: sharing, common stores) | The community's first; its own only when the community's runs out |
| Ordinary | neither lean reaches the threshold (2) | Its own first, the community's for the rest (the game before this) |
| Proud | proud, self-reliant, thrifty (against: adaptable, common stores) | Its own, its larder, neighbours, the market; the community's only rather than go without |

A proud family that takes from the community (food at the table, wood at the hearth, or the danger reserve) is **humbled** at the month's end: contentment falls by one, it remembers the shame, and for three months it endures one point less hardship before leaving (`HUMBLED_MONTHS`, `HUMBLED_DEPARTURE_STRAIN`).

The release holds back food (the table's reserve is the larger of the old reserve days and the held-back share), wood at the hearths (families in danger may still burn it), and every material from families' own projects (`TownInfluence.get_protected_reserve`). Grants and relief pay only from what lies above it.

Only under a compact; pooled towns are unchanged. The comparison meta `no_draw_stances` makes every family ordinary. The divergence check takes `--release=F` and reports stances, proud days taken, and humbled families.

## First results (2026-11-19, commit 9bb1c2b)

Divergence check, Shared compact, ordinary condition, 5 environments × 3 starts, 3 years, the same sites and founders in each batch (labels TR-off, TR-on, TR-half). No player acts, no invariant violations.

| Year 3 | Stances off | Stances on | On, 50% released |
|---|---|---|---|
| People (sum) | 344 | 312 | 291 |
| Towns failed / succeeded | 5 / 10 | 6 / 7 | 7 / 5 |
| Hunger deaths (sum) | 10 | 19 | 8 |
| Families departed (sum) | 46 | 55 | 46 |
| Days the town ran short (sum) | 2519 | 4104 | 5276 |
| Unevenness of families' holdings (Gini, median) | 0.67 | 0.53 | 0.55 |
| Hungry families asking neighbours (sum) | 639 | 7223 | 6634 |

- Stances at year 3 (on): 56 ordinary, 27 hoarders, 9 proud. Hoarders are common because founders often hold acquisitive and private holdings.
- **Hoarders cost towns.** They eat the open table first, so it empties sooner and ordinary families go short. Two towns that lived with stances off failed with them on (balanced 0, marginal 2), and neither had a proud family taking.
- **Proud families concentrate.** Three towns hold most of the proud days taken (forested 2: 848, marginal 0: 510, fertile 2: 203). Proud families ask their neighbours on hungry days before coming to the table, hence the jump in asking.
- **Holding back half with no player watching makes things worse.** That's expected: the release is for a player who keeps stores for a hard winter, and these runs have no player.
- Fifteen towns is a small sample, and any change to who eats when shifts every later decision, so single towns can't be read as cause and effect. The direction (fewer people, more failures) is consistent across the totals.

## Second reading (balance review, 2026-11-21)

- **The robust costs of the stances are hunger and asking, more than people.** Hunger deaths 10 → 19, days short 2519 → 4104, and help asks 639 → 7223 (eleven times as many). The people total (344 → 312) rests on 15 towns, and much of it may come from one or two of them. Check town by town before reading it as a trend.
- **Holding back half isn't simply worse.** It has the fewest hunger deaths of the three (8), but the most towns failed (7), the fewest people (291) and the most days short (5276). With no player acting, the runs can't judge the lever.
- **Run before working to need.** How the stances interact with `HouseholdEffort` (both read what a family holds) is unmeasured.

## Left for later (owner, 2026-11-19: staged)

- **Stage 2, neighbours notice:** resentment of hoarders, standing for the proud (TownRegard).
- **Stage 3, culture shifts:** generous release teaching reliance, a tight one hardening families. The shame memory carries no value lesson yet.
- Hoarders paying for their own projects from the community first (it changes who owns a building).
- The commons' "keep N days" reserve overlaps the release; it stays for old saves and sims until the owner decides whether to retire it.
