# Working to need (proposal)

Owner, 2026-11-19: "families may only work as hard as they need. If they need nothing, they may not work much." Not built; decisions below.

## The idea

Each family works its holding with an **effort** from its own situation, recalculated monthly. A family short of what it needs works full days. One that already holds what it needs eases off, and its holding makes less. Effort scales output only, through the same per-family percentage that callings and values already use (`City.get_worker_output_percent`), so production formulas don't change.

What it does to the player's levers:
- **Tax:** a family keeping 40% of its work needs longer to meet its needs, so it works harder. A low tax lets families get comfortable and slack off.
- **Giving back:** generous release means families can count on the stores and work less. That's dependency. Holding back makes them provide for themselves.
- **Building:** new wants (the home ladder's next rung, goods to buy) give comfortable families a reason to work again. A town with nothing to want stagnates, which is the "felt unneeded" problem turned into something the player can fix.
- **Culture:** diligent, ambitious and acquisitive families work beyond their need. Others stop when they have enough. Proud families don't count the stores as theirs; hoarders count all of them.

## Owner answers (2026-11-19)

1. Need is the **player's decision**: a lever, not a fixed target (form to confirm).
2. **Yes**, the stores count, scaled by release and stance.
3. Floor: asked again, explained in plainer terms.
4. **Main production only** (the family's holding).
5. Display: asked again, explained in plainer terms.

## Decisions for the owner (as first proposed)

1. **What counts as "need".** Recommended: days of food and winter fuel the family can count on (larder and own share, plus its draw on the stores) against a comfortable target (about 90 days, more as winter nears), plus whatever its home lacks for the next rung of the ladder.
2. **Do the stores count?** Recommended: yes, scaled by the release and by stance (proud 0, ordinary half, hoarders all). This is what makes giving back create dependency.
3. **How little is "not much".** Recommended: effort never falls below 40% of a full day, easing in steps (100%, 80%, 60%, 40%), not all at once.
4. **Where effort applies.** Recommended: only the family's own holding. Building sites and helping neighbours are unchanged for now. Spare time could later go to the town's sites.
5. **How it shows.** The family panel gets "Works easy: it has what it needs" or "Works hard: short of food". The Overview counts families easing off.

## Risks

- Towns produce less. That's intended for comfortable towns, but the stores feeding the needy (and the tax) come from what comfortable families make, so the community's share shrinks when everyone is comfortable. A town can drift into "everyone fine, stores thin" until a bad winter. That fits the fragility principle, but the matched runs need to show it isn't simply a slow decline.
- A town where everyone eases off at once could seesaw: comfortable, then short, then working hard. Monthly steps and the 40% floor are there to damp that, and the runs should check for it.
