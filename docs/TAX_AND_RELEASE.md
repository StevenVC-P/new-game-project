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

## Left for later (owner, 2026-11-19: staged)

- **Stage 2, neighbours notice:** resentment of hoarders, standing for the proud (TownRegard).
- **Stage 3, culture shifts:** generous release teaching reliance, a tight one hardening families. The shame memory carries no value lesson yet.
- Hoarders paying for their own projects from the community first (it changes who owns a building).
- The commons' "keep N days" reserve overlaps the release; it stays for old saves and sims until the owner decides whether to retire it.
