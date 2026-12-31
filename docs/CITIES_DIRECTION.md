# Cities Direction

**Owner direction, 2026-12-12.** It replaces the builder direction (2026-11-16, now `docs/archive/BUILDER_DIRECTION.md`) and extends families-lead play (`docs/FAMILIES_LEAD_PLAY.md`, 2026-11-21). The milestone roadmap below is approved (owner, 2026-12-12: "love it, go for all of it"): C0–C7 are authorized, built in order, each measured on and off before it becomes the default. C0 is built.

**2026-12-29:** what this direction says about who builds and who decides still holds. What comes next, and why, is `docs/FAMILY_TO_WORLD.md`; the order is in `docs/MASTER_ROADMAP.md`.

**2026-12-30:** the owner wants the player to have the opportunity to build the town in a slower opening, unless they choose to be hands off. Who plans the town is chosen at the founding, shapes its culture, and brings different quarrels either way. So "the player never places a building" no longer holds for the founding years: the player may choose the ground, and families still choose their work, build and own (`docs/BUILD_THE_TOWN.md`, not built yet).

## The direction in the owner's words

"We don't build buildings, the people do. We want to make decisions on culture, markets, and military. We want to expand the economy and give it a sense of real production lines, growing these towns into cities, and expanding the town map as cities develop."

So:
- **Families build everything.** That covers homes, fields, workshops, and the commons the town asks for. The player never places a building.
- **The player decides.** Culture covers wisdom, councils, who is welcome and what the town honours. Markets covers what the town sells, stores, opens up and commissions. Military covers levies, the watch, walls and what defence costs in production. The player never sets a price or a wage (HANDOFF, Decisions Made, 2026-12-03 and 2026-12-12).
- **Production lines are real.** Goods pass through stages (ore → charcoal and bloom → iron → tools) made by different families, and each stage can be short. A town that grows past what its lines supply meets new problems, not only bigger numbers.
- **Towns grow into cities.** The map grows with them.

## The four decisions (owner, 2026-12-12)

1. **The builder mode retires and is archived, not deleted.** New towns no longer offer "You build the town". Its flag, `-- --builder`, and the switch for old saves were removed on 2026-12-27, when 1.0 was to hold no dead switches (`docs/DEFINITION_OF_DONE.md`, line 1); they are in the history before that. The home ladder keeps running in every town. Its design is in `docs/archive/BUILDER_DIRECTION.md`.
2. **Commissioning (option a).** The player decides what the community commissions (a well, a granary, a meeting hall) and which area or land opens for it. Families choose the site within that area and build it, with the labour and materials the town has. The player never places a family's building.
3. **Grouped families (Phase 4).** The design brief is written now and built later, once played towns pass about 300 people. Until then, households stay individual.
4. **The map grows by districts.** A district is a new piece of land opened beside the existing core map, as in the roadmap's continuous land in sectors (MASTER_ROADMAP settled decision 2). The core map is not replaced by one bigger map.

## Why the order

- **The market comes first.** Production lines only feel real if prices tell families what is short. Measured on 2026-12-12 (`docs/market/MARKET_MEASURE.md`), M1 cost 17% of people and raised hunger deaths. That has to be understood and fixed before anything reads the market.
- **Tools are the wall.** Grown towns still collapse around years 5–8 for want of tools (HANDOFF). The first production line is the one that answers the game's present failure.
- **Each step is playable.** The 2026-11-27 sprint measured experiments that mostly ended switched off, and nothing reached play (owner, 2026-12-12). From now on every milestone ends in something the owner can play from `develop`, and it is measured on and off before it becomes the default.

## Milestones

Each one has a playable target (what the owner sees in play), a measure (what decides whether it becomes the default) and its place in `docs/MASTER_ROADMAP.md`.

| # | Milestone | Playable target | Measure | Roadmap |
|---|---|---|---|---|
| **C0** | Retire the builder mode | Town rules offers families leading only; a saved builder town can switch to families leading | Gate; builder tests still pass behind `--builder` | — |
| **C1** | Fix the family market | Market prices move with real shortages and the market card explains them, without the M1 losses | Trace emergency food sales under M1; fix the food keep; 30 towns, boom and natural growth, BASE vs fixed M1+M2; people and hunger within noise of BASE | E13 V2 (Phase 2) |
| **C2** | Commissioning commons | The council or a petition commissions a well or granary in an area the player opens; families pick the site and build it; the card says who built it and what it cost | Commons get built without player placement; build time and cost are reported; regard follows | Phase 3 (village depth) |
| **C3** | The tools line | Ore, charcoal, iron and tools are made by different families; a broken stage shows on the market card and in prices; towns grow past the tools wall toward 200–500 people | Matched runs: towns alive at year 10, people, tools per worker, and how often a stage fails | Phase 3, Track D (S15, S16) |
| **C4** | A second line | Chosen from C3's evidence: cloth (fibre → yarn → cloth → clothing) or building stone and lime | Same as C3, for its own good | Phase 3 |
| **C5** | Grouped families brief | A design brief only, with no code | `vision-keeper` and `systems-designer` review; owner approval before Phase 4 is built | Phase 4 (brief) |
| **C6** | Districts | When the core map fills, the player opens a district beside it; families move there and build; production lines can span districts | Benchmarks (Phase 1 benchmark); save size; districts form from real activity | Phases 5–6 |
| **C7** | Military decisions | Levies take workers from production lines; walls and the watch are commissioned commons; bandits and raids test them | Matched runs: what defence costs in output, and what it saves when a raid comes | `docs/WARFARE_AND_CONFLICT_MODEL.md` |

C5 can be written in parallel with C1–C3, because it changes no code. *Proposed, not an owner decision:* C6 after C5's approval, since districts holding many hundreds of families will likely need grouped families. C7's levies, walls and watch are proposals for what the owner's "military" means.

## Next: the tools line becomes a real line (plan, 2026-12-13)

The next expansion is the economy's: C3's line split across families, which is what moves towns past the tools wall toward cities. Districts (C6) wait for C5's owner calls, as proposed above. Two things block C3's measure, and the plan clears them first.

1. **C1's market has to work.** C3 is measured on it (`docs/TOOLS_LINE_BRIEF.md`, Risks). C1b (the community at market) is merged, off. The smoke runs traced the remaining loss to the price rule. C1c priced from paying demand, which fixed a 6× tool price but trapped prices at 0.01 when nobody could pay. C1d (in progress, `feature/c1b-community-market`): the price moves only on paying demand; with none, the last price stands. Then the 60-town measure, with its targets fixed before running: led and unled stand-ins; the people median not below BASE; hunger deaths not above; fewer tool-crash towns; prices outside 0.05–20× worth in no more than 5% of town-years; a `run.txt` beside the output. Passing it, the market metas get a saved field and become the default offer, which is an owner call.
2. **Ore towns for the harness.** Only 1 of 222 pool sites has ore with woods (C3a check a). A harness-only seed sweep of the hill and mountain environments finds 15 sites with 8+ iron tiles and 40+ woods within 6. Godot time only, no game code; it runs alongside step 1.
3. **C3b, the line splits** (meta `c3_iron_line`, as briefed), with the fix the C1b save audit found: the community never offers its iron at market, because its goods list is fixed and iron is no `PRODUCTION` input; the list has to be per town. Gate and one smoke run, as for every milestone that ships off (`.claude/rules/tokens.md`).
4. **One measure for C3a and C3b** on C1's market, once both are built: the brief's design, targets 1–6, ore towns against standard ones. It also says whether iron still strands in the smelter's share once the market sees the whole town.
5. **C3c, tool kinds by values**, after C3b's measure. Ask the historian before its life and output factors are tuned.
6. **C4 is chosen from C3's evidence:** cloth, or stone and lime.

Alongside, on their own tracks: C2b (every commons kind, the petition, and first claim on spare builder days for a commission) and C2c (opening land, the step before districts). C2a's measure is in `docs/COMMISSIONING_BRIEF.md`.

## What this changes in earlier docs

- `docs/GAME_VISION.md`: the one-page description, the Player Role and What Pulls The Player Forward now follow this direction.
- `docs/FAMILIES_LEAD_PLAY.md` §3, "the player builds the commons": replaced by commissioning (decision 2) when C2 is built. Until then the commons are built as today.
- `docs/MASTER_ROADMAP.md`: its phases still hold. This doc orders the next work within Phases 2–6 (see the table) and authorizes the Phase 4 brief.
