# Military Units, Cultural Variety, and Simulated Battles — Proposal

**Status:** approved (owner, 2026-12-24: the proposal and all seven decisions). **M1 to M6 are built** (Sections 11 to 17) and in every founded town since 2026-12-26. Sits under `docs/GAME_VISION.md` and extends `docs/WARFARE_AND_CONFLICT_MODEL.md` with unit roles, horses, skill proficiencies, emergent cultural/doctrinal variety, national military policies, wounded vs. killed casualties, and Tribal Wars–style phased battle resolution.

This document is grounded in the codebase at `develop` (`41f0c53`, after `feature/needs-and-arms`). Every design choice obeys the scale guardrails in `docs/GAME_VISION.md` (*Families At Scale*): goods go through `TownLedger`, decisions read profiles and context, statistics keep distributions, rare combinations are never discarded, and no rule assumes one record is one family.

---

## Owner Decisions (2026-12-24)

1. **Mounted units via a `horses` good:** bred at a Pasture (`herder`) specialty, backed by regional wild/open-country availability (deterministic from geography, like `MineralDeposits`), and tradable between towns.
2. **Soft counters and tactical advantages**, not hard rock-paper-scissors triangles.
3. **Military skill proficiencies**, using the same household pattern as industries (`Household.proficiency` / `ProductLines.get_craft`).
4. **Peacetime drill has a real cost:** keeping proficiency sharp takes household days and worn training gear/arrows from the town's stores.
5. **Emergent unique units/styles** from **culture + resources + doctrine** — adopted, not unlocked, with no hard-locked faction rosters.
6. **Wounded tracked separately from killed:** wounded fighters mean temporary labor loss and recovery; killed fighters mean permanent loss, lineage impact, and a memory shock.
7. **Demographics from day one, households feel the loss:** every battle resolves over demographic cohorts (fast at any scale), while casualties map back to real households (`HouseholdMemory.experience`) and roll per member inside grouped records (`docs/archive/GROUPED_FAMILIES_BRIEF.md`).

---

## Audit: What Already Exists

| System | Where it lives | What it already gives us |
| --- | --- | --- |
| **Military craft goods** | `scripts/domain/town_arms.gd`, `scripts/domain/economy_balance.gd` (`LINE_ARMS`), `scripts/domain/line_specialties.gd` | `weapons` (swords), `spears`, `bows`, `crossbows`, `arrows`, `padded_armour`, `leather_armour`, `mail`, `plate_armour`, `shields`, `helmets`, `ballistas`, `catapults`, `rams`. |
| **Draft & saddlery hooks** | `scripts/domain/line_specialties.gd` | `ox_yard` (`oxen`, under `herder`), `saddler` (`harness`, under `tannery`), `cartwright` (`carts`), `boatyard` (`boats`), `linen_house` (`sailcloth`). **No `horses` good yet.** |
| **Village defense** | `scripts/domain/town_defense.gd` | Road-linked bandit raids with warning days, `watch_post` keepers, emergency militia call-up (`MILITIA_FAMILIES`), scalar guard check, `TownArms.spend`, contentment loss. |
| **Culture & values** | `scripts/domain/culture_values.gd`, `scripts/domain/culture_effects.gd` | All 12 categories live on households, including Conflict & Honor (`martial`/`peaceable`, `honor_bound`/`pragmatic`, `defenders`/`conquerors`, `mercenary`), Calling (`shield`, `forest`, `road`, `water`, `forge_bench`), Work Ethic (`steady`/`surging`, `communal_labor`/`solitary`, `perfectionist`/`expedient`), Change & Risk (`cautious`/`daring`), Trade & Coin (`coin_minded`, `fair_dealers`). |
| **Nation policies** | `scripts/domain/nation_policy.gd` | Four characters (`trading`, `hard_money`, `grasping`, `guarded`), annual events (`peace`, `war`, `poor_harvest`, `good_years`), 30 days' notice, `crown_good`, and `sought` (already pays +40% for `tools` and all `TownArms.is_arms` goods during `WAR`). |
| **Household skill & memory** | `scripts/domain/household.gd`, `scripts/domain/product_lines.gd`, `scripts/domain/household_memory.gd` | `Household.proficiency` (`0–1` by trade), `ProductLines.get_craft` (per-good mastery), `HouseholdMemory.experience` (bounded memories + lessons filtered by values + slow value drift). |
| **Mortality & scaling** | `scripts/domain/household_mortality.gd`, `scripts/domain/town_demographics.gd`, `docs/archive/GROUPED_FAMILIES_BRIEF.md` | Seeded mortality removing real household members; `TownDemographics.group(...)` grouping by labour/stage; approved `GROUPED_FAMILIES_BRIEF` design (`Household.weight` + per-member rows + non-folding roles, including active militia). |

**Gaps this proposal bridges:**
- `TownDefense.resolve_raid` compares one scalar `guard` against `raid_strength`; it does not distinguish roles, ammo, fortifications, morale, or retreat.
- `TownArms.get_carried` always hands out the best single item of each kind — ideal for an emergency militia, not for organized role-based forces.
- No `horses` good or wild/regional horse availability.
- No military skill keys, peacetime drill, wounded state, or battle loss memories.
- `NationPolicy` has currency and trade laws, but no military doctrine, levy law, arming rule, or conduct of war.

---

## 1. Horses and Logistics Goods

### Adding `horses`

- **Product family (`herder` / Pasture):** add a **`horse_yard` (Stud Yard / Horse Yard)** specialty under `herder` in `LineSpecialties`, alongside `ox_yard`. Baseline pasture stays unchanged; breeding horses requires `horse_yard` (consuming grain/fodder and optionally `harness` from `saddler` for trained mounts).
- **Regional wild / open-country availability:** follow `MineralDeposits`'s contract — a pure deterministic function of planet coordinates (never rolled, never saved) indicating whether a region holds wild/open-country horse stock (steppes, plains, dry meadows rich; deep forest, high mountain, marsh thin or absent). Towns with no local horse stock can still buy `horses` through `NationTrade` or breed slowly from traded breeding stock.
- **No rescue injection:** consistent with `docs/GAME_VISION.md` (*Land And Founding*), rocky or wooded frontier towns do not get free horses; geography shapes what armies they naturally raise.
- **Gear synergy:** `harness` (`saddler`) turns raw horses into properly outfitted riding/draft stock (missing harness lowers riding effectiveness and increases horse loss/exhaustion without hard-blocking emergency mounts).

### Existing logistics goods reused

- **Provisions:** preserved foods (`smoked`/`salted`, `bread`, `cheese`, `pickles`) feed armies away from home.
- **Haul & supply:** `oxen` and `carts` carry army supply and post-battle loot (plugging directly into the Tribal Wars–style haul cap).
- **Water mobility:** `boats` and `sailcloth` support river/coastal crossing and raiding.

---

## 2. Unit Model: Role + Kit + Proficiency + Culture

Units are **never unlocked from a tech tree**. A unit cohort is defined by four orthogonal pieces:

1. **Role** — how the fighters are organized and employed on the field.
2. **Kit band** — the actual goods from `TownLedger` / `TownArms` equipping them (light, medium, heavy).
3. **Proficiency band** — practiced combat skill (`0–1`, banded for cohorts).
4. **Culture slice** — the dominant relevant values of the families filling the cohort.

So the same role automatically plays and looks differently when filled by iron-poor foresters versus wealthy steel-working burghers.

### Starter role roster (all using `LINE_ARMS` + `horses`)

| Role | Primary arm | Secondary / armour | Mount / engine | Role niche |
| --- | --- | --- | --- | --- |
| **Spear Levy** | `spears` | `shields`, any body, optional `helmets` | — | Cheap, steady defense, braces against charges |
| **Footmen** | `weapons` (swords) | `shields`, `helmets`, `padded`–`plate_armour` | — | Sustained melee power; scales strongly with metal |
| **Archers** | `bows` + `arrows` | light body (`padded`/`leather`) | — | Fast early volley, strong vs. light targets; needs `arrows` |
| **Crossbowmen** | `crossbows` + `arrows` | `padded`–`mail`, optional `helmets` | — | Slower volley, better armour penetration, strong on walls/posts |
| **Skirmishers** | `bows` or `spears` | light only, no heavy shields | — | Fast, strong scouting/ambush/harassment; fragile in grind |
| **Light Horse** | `spears` or `bows` (+ `arrows`) | `padded`/`leather`, optional `shields` | `horses` (+ `harness`) | Scouting, flanking, raiding, pursuit, fast march |
| **Heavy Horse** | `spears` or `weapons` | `mail`/`plate_armour`, `helmets`, `shields` | `horses` (+ `harness`) | High-impact charge & melee shock; costly to arm & supply |
| **Field Engine Crew** | — | light kit | `ballistas` | Anti-approach volley in open defense and watch posts |
| **Siege Crew** | — | light kit | `catapults`, `rams` | `rams` breach gates/posts; `catapults` weaken walls & morale |

### Tribal Wars–style stat block

Every cohort computes a small, readable stat sheet from its **Role** base values modified by its **Kit**, **Proficiency**, and **Culture**:

- `attack` — raw offensive pressure in clash/melee (or volley for ranged).
- `def_melee` — staying power in close grind.
- `def_ranged` — mitigation against incoming volleys (boosted by `shields` and armour).
- `def_charge` — ability to blunt opening shock/mounted charges (boosted by `spears` and formation).
- `armour_pierce` — fraction of enemy armour mitigation ignored (`crossbows`, steel weapons).
- `siege` — effectiveness against fortifications/gates/watch posts (`rams`, `catapults`).
- `speed` — map travel, skirmish disengagement, and pursuit.
- `carry` — loot and supply haul capacity (scaled by `carts`/`oxen` and mounted pack).
- `ammo_use` — `arrows` consumed per volley phase.

**Militia vs. organized musters:**
- Emergency town call-ups (`TownDefense.call_militia`) keep `TownArms.get_carried`'s simple "best available of each kind" assignment and form mixed cohorts automatically from what families grab.
- Standing shield-families and field armies use explicit **muster templates** (target role counts/shares), pulling only the kit assigned to each role so archers don't steal plate meant for footmen.

---

## 3. Tactical Advantages and Soft Counters

Rather than hard RPS multipliers (like "spears deal 3× to cavalry"), each battlefield **situation** applies modest, stackable modifiers (generally ±10% to ±35%, capped per phase like `CULTURE_AND_VALUES_MODEL.md`):

| Condition / Interaction | Tactical effect (soft) |
| --- | --- |
| **Reach & brace** (`spears`, intact formation) vs. **opening charge** (horse, `surging`) | Reduces charge bonus on open ground; fades once melee tangles or in broken terrain. |
| **Mobility & flank** (mounted, `skirmishers`, `road`) | Bonus on open plains, screening, and pursuit/raiding; penalized in forest, steep hills, mud, and against walls. |
| **Armour vs. penetration** | `mail`/`plate_armour` strongly dampen `bows` and plain melee; `crossbows` and heavy melee retain higher share of damage. |
| **Cohesion / shieldwall** (`shields`, `communal_labor`, `steady`) | Blunts ranged volleys and shock charges when fighting in line; trades away speed and flanking. |
| **Terrain** | Open plains favor riders & formations; forests favor archers/skirmishers & ambushes; hills/rivers favor defenders; rivers penalize crossing without `water` skill/`boats`. |
| **Fortifications** | Watch posts, palisades, and walls multiply defender staying power and ranged cover until `rams`/`catapults` wear them down. |
| **Supply & ammo** | Running out of `arrows` drops bows/crossbows to weak emergency melee; short food/provisions drains morale and endurance before the fight even starts. |

A well-supplied, drilled, or well-positioned army can defeat a "better matchup" force — just at a higher cost in wounded, killed, arrows, or broken gear.

---

## 4. Cultural Variety and Emergent Traditions

Every modifier uses **existing** values from `scripts/domain/culture_values.gd`, always pairing an upside with a downside:

| Values | Military effect (upside / downside) |
| --- | --- |
| `martial` / `conquerors` | Stronger offense & slower morale break / restless in long peace, higher war appetite |
| `defenders` | Strong defense on home ground / reluctant on offensive marches |
| `honor_bound` | Fierce vs. raids & insults; hold the line longer / take heavier casualties rather than retreat |
| `pragmatic` | Disengage earlier to preserve families; better siege flexibility / morale breaks sooner |
| `mercenary` | High fighting effectiveness when paid in coin (`NationCoin`) / loyalty and morale collapse if unpaid |
| `shield` + `communal_labor` | Tighter shieldwall cohesion bonus when cohorts hold together / weaker in scattered skirmish |
| `solitary` / `surging` | Harder round-1 shock charge / weaker in extended attrition grind |
| `steady` / `perfectionist` | Lower variance, less gear breakage (`ARMS_LOST_A_FIGHT`) / slower readiness and refit |
| `forest` | Ambush, bow, and skirmisher bonus in woods / weaker on open plains |
| `road` | Faster march speed, better scouting & loot haul / restless guarding one spot |
| `water` | Better river/coastal crossings & boat raids / less suited to dry inland marches |
| `forge_bench` | Better field maintenance of arms & engines / resent poorly equipped levies |
| `cautious` / `daring` | Lower ambush losses & cleaner retreat / slower pursuit (`cautious`); fiercer charge & higher losses (`daring`) |
| `omen_watchers` | Boost after clear victories / extra morale hit and unrest after defeats |

### Emergent traditions (descriptive, never hard-locked)

When a town's cohorts consistently meet simple thresholds across **(1) dominant values, (2) recurring kit/resources, (3) proficiency, and (4) active doctrine**, the game assigns a readable tradition label — following *Settlement Identity* in `docs/CULTURE_AND_VALUES_MODEL.md`. Examples:

- *Steppe Riders / Road-Lancers:* open country + `horses` + `road`/`daring` + Raiding doctrine.
- *Guild-Forged Foot / Ironline:* iron/coal + `mail`/`plate_armour` + `forge_bench`/`perfectionist` + Heavy Steel doctrine.
- *Woodland Bowmen:* timber + `bows` + `forest`/`cautious` + Border Watch doctrine.
- *Free Companies:* trade hub + `coin_minded`/`mercenary` + Paid Companies doctrine.
- *Hearth Shieldwall:* `spears` + `shields` + `communal_labor`/`defenders` + Shieldwall doctrine.

Labels change **no hidden stats** — they simply name what the families' actual choices, land, and practice have produced. Because values and proficiencies travel through migration, trade, and conquest, neighbors can adopt or hire another people's style over time.

---

## 5. Military Skill Proficiencies and Peacetime Drill

### Skill keys (mirroring `Household.proficiency`)

Store combat skills in the same `0–1` dictionary pattern already used for trades (`Household.proficiency`, or a sibling `Household.military_proficiency` dictionary so trade scans stay untouched — see Open Decisions below):

- `spear_drill` — spear bracing, reach, levy discipline
- `bladework` — melee weapon attack & parry
- `archery` — bow volley accuracy, arrow economy
- `crossbow` — loading steadiness, penetration, wall firing
- `riding` — mounted control, flanking, charge recovery
- `siegecraft` — operating/protecting `ballistas`, `catapults`, `rams`
- `formation` — shared cohesion, morale steadiness, resisting panic

At grouped/demographic scale, skills stay **banded distributions** (e.g., *green*, *drilled*, *seasoned*, *veteran*) exactly as planned in `docs/archive/GROUPED_FAMILIES_BRIEF.md`.

### Industry cross-pollination

Existing livelihoods provide a modest starting edge (head start, never a hard gate):
- `hunter` → `archery`
- `herder`, `saddler`, `cartwright` → `riding`, haul/animal care
- `toolmaker`, `joiner`, `stoneworks` → `siegecraft`, field repair
- `watch_post` keepers / `shield` calling → `formation` + their armed kit's skill

### Growth, decay, and real peacetime drill cost

- **Combat & patrols:** active service raises the skills used most sharply (largest real-world gain).
- **Peacetime drill:** settlements can assign a light drill burden to standing soldier families and/or scheduled seasonal militia musters:
  - **Time cost:** real fraction of household working days spent drilling (reducing civilian/secondary output while drilling).
  - **Supply cost:** modest wear on training kit and expended practice `arrows` routed through `TownLedger` (if stores lack arrows or arms, drill still helps `formation` slightly, not `archery`/kit skill).
  - **Who drills:** `Of the Shield` / standing forces drill willingly; `Leisurely` or `Industrious` militia families resent peacetime call-ups that pull them from rest or peak harvest.
- **Rust / decay:** unused military skills drift slowly downward over seasons without drill or service (faster above seasoned level, slower for baseline muscle memory).
- **Inheritance & spread:** grown children inherit a partial share from parents (mirroring trade inheritance); `Teachers` spread drill faster to cohorts training together.

---

## 6. Nation Military Choices (Extending `NationPolicy`)

Extend `scripts/domain/nation_policy.gd` with four military axes, using the exact same **character defaults, annual event shifts, and 30 days' notice** already built for currency and trade:

| Axis | Example choices | Economic & political link | Battlefield effect |
| --- | --- | --- | --- |
| **Levy law** (`levy`) | `militia_only`, `shield_families`, `house_quotas`, `paid_companies` | Civilian output loss vs. food/coin upkeep vs. `Egalitarian`/`Free-Spirited` pushback | Available force mix, readiness speed, starting morale |
| **Doctrine** (`doctrine`) | `border_watch`, `shieldwall`, `skirmish_raid`, `heavy_steel`, `siegecraft`, `caravan_escort` | Drives which goods the nation marks `sought` in `NationPolicy.get_eagerness` (pulling town industry & trade!) | Modest bonus to aligned roles/phases; shapes AI army mixes |
| **Arming rule** (`arming`) | `self_armed`, `town_standard`, `crown_steel` | Ties into `TownCompact` & `crown_good` (e.g., crown restricts `steel`/`plate_armour` trade) | Uniform kit quality vs. household-wealth spread |
| **Conduct of war** (`conduct`) | `plunder`, `protected_trade`, `ransom_treaty`, `harsh_conquest` | Loot vs. trade reputation, `Fair Dealers`/`Honor-Bound` pushback, post-capture loyalty | Haul share, ransom coin income, captured-town unrest |

**Character defaults (starting sketch, aligned with existing `NationPolicy` characters):**
- *Trading nation:* `paid_companies` + `caravan_escort` + `self_armed` + `protected_trade`
- *Hard-money nation:* `shield_families` + `heavy_steel` + `town_standard` + `ransom_treaty`
- *Grasping crown:* `house_quotas` + `siegecraft` + `crown_steel` + `plunder`
- *Guarded nation:* `militia_only` (shifting to `shield_families` in war) + `border_watch` + `town_standard` + `protected_trade`

**Authority rule preserved:** while a town belongs to an AI nation, the **nation** sets these laws (announcing changes 30 days ahead so the player can stockpile, trade, or pivot industry around them). When independent or ruling a nation of their own, the **player** sets them directly — and culture pushes back if the law conflicts with widely held values.

---

## 7. Phased Battle Simulation (Tribal Wars–Style)

All battles run through one **deterministic, seeded** cohort resolver (`hash([seed, location, day, battle_id])` — safe for save/load and replays) and take two army summaries (even bandit raids become a tiny army of cohorts).

### Five phases

1. **Approach / Ranged Volley**
   - `bows`, `crossbows`, and `ballistas` fire; `arrows` spent from carried supply.
   - Reduced by enemy `shields`, armour (less so for `crossbows`), terrain cover, and intact fortifications.
2. **Wall / Siege Phase**
   - `rams` wear down gates/watch posts; `catapults` reduce wall level and apply morale pressure to defenders.
   - Skipped when neither side has fortifications or siege engines.
3. **Charge / Clash**
   - Mounted cohorts and `surging`/offensive shock units strike with opening momentum.
   - Blunted by enemy `spears` (`def_charge`), shieldwall cohesion, and bad terrain (forest/hills/mud).
4. **Melee Grind**
   - One or more exchange rounds comparing remaining `attack` vs. `def_melee` (plus armour mitigation vs. `armour_pierce`, `formation` proficiency, supply penalty, and culture modifiers).
   - After each round, check **morale break**: affected by losses taken, leadership/formation, `honor_bound` vs. `pragmatic`, `omen_watchers`, unpaid `mercenary`, and home defense (`defenders`). Breaking ends the grind and triggers pursuit.
5. **Pursuit, Loot, Gear Wear, and Aftermath**
   - Faster side (especially `light_horse`, `skirmishers`, `road`) inflicts limited pursuit losses on a broken foe (higher chance of capture/wounded vs. killed).
   - Winning raiders/attackers haul up to their remaining `carry` capacity (`oxen`/`carts`/pack horses) while keeping the food safety floor for village raids (`RAID_FOOD_KEPT_DAYS`).
   - `TownArms.spend` breaks/loses carried gear, reduced slightly by `perfectionist`/`steady`/`forge_bench`.
   - Casualties split into **wounded** and **killed**, then map back to households/demographics.

### Battle report format

Every battle emits a compact, readable report answering:
- **Outcome & headline:** winner, defender/attacker, day, terrain, fortification state.
- **Cohort table:** sent / wounded / killed / routed, by role + kit band.
- **Why it turned:** 2–4 plain sentences naming the decisive factors (e.g., *"Defenders' arrows ran dry in the volley"*, *"Spears blunted the horse charge"*, *"Watch post held until the ram cracked the gate"*, *"Pragmatic levies broke after losing a third of their line"*).
- **Supply, gear & haul:** arrows spent, arms lost/broken, horses lost, loot carried.
- **Who paid the price:** named households affected (at hamlet/village scale or for non-folded/prominent lines) alongside demographic totals (*"9 Spear Levy lost across 8 families — 4 wounded, 5 killed"*).

*(Later quality-of-life tool: a **pre-march estimate** running the exact same resolver against approximate scouted strength, giving fuzzy bounds when scouting is weak — keeping Tribal Wars' planning thrill without revealing hidden intel.)*

---

## 8. Wounded vs. Killed, Lived Experience, and Scaling

### Three casualty outcomes

For each cohort's total losses, split deterministically (shifted by armour, `shields`, pursuit vs. holding, and medicine/care later):
1. **Lightly battered / retreated** — returns to work soon after the force stands down (minimal effect).
2. **Wounded** — fighter returns home unable to work for a recovery window (e.g., 15–90 days depending on severity). The household's effective labor capacity drops temporarily (`Household.working_adults` stays intact; a wounded count/recovery timer subtracts from available labor), while food need stays the same — making war hurt production *without* immediately ending lineages. Unresolved severe wounds while starving/cold can escalate (connecting naturally to `HouseholdMortality`).
3. **Killed** — permanent loss of an adult using the same removal and succession/extinction mechanics as `HouseholdMortality.die` (`working_adults` / `adult_children` decremented, `update_labor_capacity()`, `recalculate_succession_pressure()`, ending the household if no adult remains).

### Lived household experience (`HouseholdMemory`)

When a household suffers a **killed** member, a **severe wound**, or fights in a decisive raid/battle, call `HouseholdMemory.experience(...)` with facets (`cost`, `fair`, `defensive`, `won`, `major`). Their **own values** filter what lesson they draw:
- `defenders` / `honor_bound` defending home may draw resolve or grudge (*"We stood for our own"*).
- `peaceable` / `pragmatic` taking heavy losses drift toward war weariness and peace demands.
- `omen_watchers` read defeats harshly; `mercenary` families tie bitterness to unpaid coin.
- `Industrious` / `Leisurely` militia pulled from harvest remember the lost season.

Because `HouseholdMemory.add_evidence` moves values slowly (at most once a year, capped evidence), a costly war shifts a town's culture organically over a generation instead of flipping a label overnight.

### Scaling seamlessly across representation bands

| Scale | How forces enter the battle | How casualties & loss land |
| --- | --- | --- |
| **Hamlet / Village (`weight = 1`)** | Exact households summed into cohorts by `(role, kit, skill_band, culture_slice)`. | Losses pick specific member households (seeded). Named in report; wounded timers & deaths applied directly; `HouseholdMemory.experience` runs on each affected family. |
| **Town / City (`weight > 1`, `GROUPED_FAMILIES_BRIEF`)** | Same cohort summary (`TownDemographics` + record weights). Non-folded families (founders, keystones, leaders, active militia) stay individual. | Losses roll **per member row** (no smoothing away extinction of a small group). Report leads with demographic counts plus named non-folded/prominent lines. Affected members unfold as needed and carry wounded timers & loss memory. |
| **Summary (distant AI nations / late empire)** | Cohort distributions directly from settlement summary stats. | Cohort counts, aggregate veterancy, wounded/recovery pool, and nation-level war weariness update with zero per-family objects. |

---

## 9. Smallest Build Order

All milestones sit behind a switch (default off) while being tuned and tested, and follow matched runs before becoming default (`AGENTS.md`):

1. **M1 — Cohort resolver & battle report (village defense):**
   - Pure-data role definitions + soft-counter table in `economy_balance.gd` and a new `scripts/domain/town_battle.gd`.
   - Convert `TownDefense.resolve_raid` to build cohorts for town defenders and bandit gangs, resolve the 5 phases, and produce a readable battle report (keeping `horses` optional at 0).
   - Add wounded tracking on `Household` (save-safe default 0) and `HouseholdMemory.experience` battle loss hooks.
2. **M2 — Horses, military proficiencies, and peacetime drill:**
   - Add `horses` good, `horse_yard` specialty under `herder`, deterministic regional horse availability (mirroring `MineralDeposits`), and `harness` synergy.
   - Add military skill keys (`0–1`), industry cross-pollination, decay, and paid peacetime drill (days + training wear via `TownLedger`).
3. **M3 — Cultural modifiers & emergent traditions:**
   - Wire existing `CultureValues` modifiers into the 5 battle phases and morale breaks.
   - Generate descriptive emergent tradition labels for qualifying cohorts.
4. **M4 — Nation military policies:**
   - Add `levy`, `doctrine`, `arming`, `conduct` to `NationPolicy` with 30 days' notice, linking `doctrine` into `sought` arms and `arming` into `crown_good`.
5. **M5 — Field armies, world-map movement, capture & pre-march simulator:**
   - Explicit muster templates, army map agents, supply lines, city capture/integration loyalty, and the scouted pre-march battle estimator.

**High-risk files expected across M1–M2:** `scripts/domain/household.gd` (wounded count/timer, military proficiency), `scripts/domain/city.gd` (drill tick, battle log hooks), `scripts/persistence/` (save fields with old-save defaults), `scripts/domain/nation_policy.gd` (M4), and map/region data if regional wild horse density is added alongside `MineralDeposits`. Keep each milestone strictly scoped and run `scripts/dev/gate.ps1` after each.

---

## 10. Tuning and Design Decisions (decided 2026-12-24)

The owner left these to the recommended defaults. All six are taken:

1. **Military skill** is stored in its own `Household.military_proficiency`, apart from trades (M2).
2. **Wounds** heal in 20 days (light) or 60 (severe) and take that adult's work meanwhile. A severe wound can kill only at mid-recovery, if the family is then in a month of severe hunger or cold. Built in M1 as a short list on the household, one entry for each wounded fighter, so two wounded heal on their own days.
3. **Peacetime drill** is one town stance (`none`, `light`, `regular`) for the watch and standing forces, plus optional seasonal musters (M2).
4. **Horse country** is a pure function of position, as `MineralDeposits` is, shown in the founding survey (M2).
5. **The pre-march simulator** comes with field armies (M5).
6. **Scouts, healers and engineers** stay inside existing roles and skills; no support units in M1 or M2.

## 11. M1 as Built (2026-12-24)

On in every founded town since 2026-12-26 (`WholeWorld`). A bare `City` leaves it off: the saved switch `TownDefense.battles`, or the meta `town_battles` in harness runs. Off, a raid is the old comparison of guard and strength.

- **`TownBattle`** sums each side into cohorts (role, kit band, practice) and fights the five phases from one seed (town, day, raid number). Roles, kit, soft counters and ground are tables in `EconomyBalance` (Battles by cohort); no matchup moves a blow by more than 35%. The two horse roles are defined, and nothing raises them until M2.
- **Who fights:** one fighter from each kept post and each called-up family, with the best arms the town holds. Up to half shoot if there are arrows. Families without arms bring farm tools (a `hearth_levy` role, added to the roster above). A band of strength N is N raiders.
- **Loot** is the old share, scaled by the raiders still standing and limited to what they can carry (130 each), so a very rich store loses less than before.
- **`WarWounds`** gives the fallen back to their families: killed, wounded or battered. A grown child goes in a last parent's place, and a lone parent of children is called up last. A family left with no adult ends, as any does.
- **Memory:** each family that fought draws its own lesson (`HouseholdMemory`, kind `battle`), in towns with the social model on.
- **The report** is on the Overview for 30 days: who fought, what turned it, what was spent, and which families paid. The last five are saved.

**Holding against a band** (300 seeded fights each, open ground):

| Guard | Band of 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Three militia, farm tools | 100% | 100% | 65% | 1% | 0% |
| One post | 100% | 85% | 0% | 0% | 0% |
| One post and three militia | 100% | 100% | 100% | 100% | 86% |
| Three militia, spears and shields | 100% | 100% | 100% | 83% | 18% |
| Three militia, swords, mail, shields | 100% | 100% | 100% | 100% | 100% |

**Smoke run** (`tests/sim/battle_smoke.gd`: six small road towns, six years, militia called every time; not a measure): 19 raids, 12 driven off, 9 killed, 11 wounded, and one family fewer than with battles off (115 people against 124). Nearly every fight was with farm tools: those small towns made almost no arms. Whether raids cost a small town too much is for the matched measure to say.

**Left for later:** practice beyond keeper and militia (M2), culture in the fight itself (M3), grouped records (`docs/archive/GROUPED_FAMILIES_BRIEF.md`, not built), and rams or catapults on the attack: bands bring none.

## 12. M2 as Built (2026-12-24)

Horses come with the product lines. Skill and drill come with "Raids are fought out". Both stay off by default.

- **Horse country** (`HorseCountry`): a pure function of place, told in the site survey ("herds of wild horses", "a few", "no wild horses"). About a third of the planet is horse country, and a site must also be open enough. A town keeps its first answer, since felling changes the map.
- **The Horse Yard**, a pasture's specialised building, breeds horses on straw and spare grain: from wild herds, at half pace where there are only a few, and elsewhere only from a pair the town bought, slower still. It costs 2 beams and 2 rope over the usual price.
- **Horses** are an arm of a new kind (`LINE_ARMS`, "mount"): towns on a road want them for half their defenders, towns trade in them, and a nation at war buys them. They also add to the old guard number when battles are off.
- **Who takes up what** now goes by skill: the best shots shoot, the best hands get the swords, and those who can ride take the horses. Mail or plate makes a rider heavy horse. Riding without harness is worse, and loses more horses.
- **Skill** (`MilitarySkill`): seven skills in `Household.military_proficiency`, banded green, drilled, seasoned, veteran. Head starts come from trades and are not stored. Full skill makes a fighter up to 75% better, and a side that can hold a line breaks later. A keeper's flat 50% from M1 is now the least a keeper has.
- **Learning:** most in a fight, a little each day on watch, and by drill; children learn half of what their parents know; unused skill rusts, a veteran's fastest.
- **Drill** is the town's policy, on the Community page: the watch drills never, one day in 10, or one in 4; and the militia musters, or not, for the first 3 days of each season. The cost is those days' work, 4 arrows a day for each archer, and wear on arms. Hard-working and leisure-loving families lose contentment at each muster. With no arms, families only learn to hold a line.

**One keeper with a bow, a year of each policy** (level 0 to 1):

| Drill | The bow | Holding a line | Days | Arrows |
|---|---|---|---|---|
| None | 0.00 | 0.26 | 0 | 0 |
| Light | 0.30 | 0.46 | 36 | 140 |
| Regular | 0.56 | 0.64 | 90 | 356 |

Three militia with spears and shields hold against five raiders in 26 of 150 fights when green, and in all 150 as veterans.

**Not balanced or measured.** Bandits still bring no horses, `harness` has only its small effect in a fight, and archers' skill does not save arrows.

## 13. M3 as Built (2026-12-24)

- **`WarCulture`** turns a family's values into its fighter's "temper": factors on each phase's blows, on staying power, pursuit, casualties, broken arms and luck, and a shift in where the side breaks. The table is `EconomyBalance.WAR_VALUES`; every value costs something. Conditions (ground, home or away, standing together, the last fight, paid or not) switch some on. `water` waits for river and coast fights.
- **Trust:** ties between those who stand together move the breaking point; kin and friends hold, grudges don't.
- **Pay** (a town choice, in the nation's coin) steadies mercenary families and takes the sting out of musters. A long peace without musters bores martial families.
- **Bands come in kinds** (outlaws, hungry folk, deserters, riders), swayed by the nation's year, and can be **paid off** from the community's goods: no one is hurt, more bands come for a year, proud families are ashamed.
- **`FightingTradition`:** ten names in `WAR_TRADITIONS`. Roles, values, skill and ground must all fit; three years or fights earn a name, and it fades as slowly. A name changes no blow. The town keeps spare arms of its kind, and more shoot in a town known for shooting.
- Of 200 fights, three militia with spears and shields against four outlaws hold 164 with no values, 200 as communal, honor-bound defenders and 108 as peaceable pragmatists.

## 14. M4 as Built (2026-12-24)

- **`NationArms`** adds `levy`, `doctrine`, `arming` and `conduct` to the nation's policy, by character and year, with the usual notice. They exist only where battles are on.
- **The summons:** once in a war year, for one fighter in 6 to 10 families. The player sends them (gone 90 days with the town's best arms; back with skill, coin, wounds, or not), pays, or refuses. No answer pays if the chest can, else refuses.
- **Standing** with the crown (-3 to 3) moves the duty on trade by 2 points each. A crown with a town standard inspects the town's arms yearly.
- **Doctrine** makes its arms dearer in the nation's towns and its skill quicker to drill. Crown steel bars towns from trading steel, mail and plate.
- **Enemy soldiers** raid in war, from a neighbouring nation. The band's card gives a **forecast** from the same fight run 40 times on its own seeds.
- Laws the player sets came with M6 (Section 17).

## 15. M5a as Built: Marching Out (2026-12-24)

- **`TownMarch`:** raiders go back to a camp one to three days off with what they took. While it stands it grows and bands come oftener. The town can leave it, scout it, or march on it with three or six families' fighters.
- **A march costs** the fighters' work there and back, food from the community, arms and lives; those away can't guard the town. They fight as the attackers, away from home, and break sooner. An unscouted camp is a day further and surprises them. Scouted, the card forecasts the fight.
- **A burned camp** gives the stolen goods back to the community and keeps most bands away for 540 days.
- **Scaled to the town:** a band is at most one raider for every two families, a camp two more, and the crown summons no one from a town under six families. Without this, small towns were wiped out in the smoke run.
- **Smoke run** (six unled road towns, six years, now with the monthly turn): 52 people with battles off, 43 with them on; 22 raids, all driven off. The M1 and M2 smoke runs above never ran the monthly turn, so their population comparisons mean little.
- Armies between nations came with M5b (Section 16).

## 16. M5b as Built: Nations at War (2026-12-24)

- **`WorldWars`** replays the world's wars year by year from the world seed and what the player's towns did, so only those facts are saved. Nations fight, settle open land, overreach and take revenge. Borders keep moving for the 60 years tested.
- **`TownFront`** brings it to the town each month (`TownDefense.front`): news of the wars, an army at the gates in the campaign season, soldiers sent by its own crown, and envoys to towns on open land. The town can fight, open the gates, join, decline, or rise for its old crown.
- **Changing crowns** changes the town's coin, laws and neighbours' trade, and leaves unrest that fades over years. A town under six families is not besieged; it goes with the land.
- **Fighters sent** to the crown's war count toward its result.
- Left out: supply lines, and armies moving on the map.

## 17. M6 as Built: A Nation of Your Own (2026-12-24)

- **`OwnNation`:** 150 people, in all the player's towns together, can found a nation and choose its coin's metal. A free town declares it; one under a crown must first beat the crown's garrison, or be punished.
- **Its laws are the player's,** the same ones other nations have, with the usual month's notice. Families welcome or resent each change by their values. This changes the first coin rule, that a player can't set nation policies: they still can't under another crown.
- **Each year** it keeps the peace, settles open land, or makes war on a neighbour. The card says how each war looks with and without the town's fighters. The land it holds pays the chest, and neighbours can take it back.
- **One seat:** with several towns in the nation, the founding one sets the laws and wars, and the others follow.
- Not balanced, and not played.
