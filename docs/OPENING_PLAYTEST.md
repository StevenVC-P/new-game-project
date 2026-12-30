# The Opening, After The Owner's First Playtest

The owner's notes of 2026-12-28 on the first hour (world seed 290568, Heycliff Valley), and what was built from them on `feature/opening-redesign`. The notes were suggestions; the calls below are Claude's as lead designer (owner, the same day) and open to veto. No simulation rule changed: this is what the screens say and how they look and sound.

**What the notes asked for:** make clear what the player can influence, why a choice matters, and what families decide for themselves. Keep the regional map, the founding pictures, the family stories and the depth underneath.

## The look

A historical atlas and a town clerk's ledger: parchment, dark forest green, aged brass, engraved ink. All of it is drawn by `scripts/ui/ui_kit.gd` (`UiKit`) in `VisualStyle`'s colours. Buttons have three weights: `PRIMARY` (the one thing a window is for), `CHOICE` (one of several) and `QUIET` (back, or out). Serif for names and headings, italic for people's own words, the plain face for everything that has to be read. The engravings are in `assets/ui/`, with their recipes.

## What changed, screen by screen

| Screen | Now |
|---|---|
| **Atlas** | Washed colour on paper with a grain, lines that follow the coast, engraved peaks and trees where the world's own relief and forest are (`WorldArtLayer`), ships and strokes on the open sea. A crown is a shield in its colour beside its name; the chosen region is filled, edged and named at every zoom. A crown's name looks for room on its own land, clear of towns, and never lies over another crown's. |
| **Regional map** | Resting the pointer says whether a town can stand there and, if not, exactly why (`SiteHint`, `FoundingSiteHelper.EXPLAINED`). Recommended places carry numbered shields that light up together with their entry in the list. River names stand at fixed marks on the river, so panning never moves one. |
| **Founding window** | The site's first hardship or task stands first (`SiteSurvey.get_first_concern`), then the land in labelled rows. The store shown is the whole first morning's store: what the families bring themselves, plus what the wagons add. Fields, fish and game are told in people fed (owner, 2026-12-30: "hunting for 6 families" read as six families fed). Beliefs and the land survey are behind named links. |
| **Prepare founding families** | Each family's face, size, hands, calling and what it knows already, with what each trade would gain or lose. "Let them choose" replaces "Own". At the side: the group against the land, and what is certain, what is likely and what stays up to them. |
| **First morning** | The view opens on the camp. The first family speaks, with its face. **The first year** lists promises, food, homes and winter from the first day, each with its deadline, opening on a click (`SidebarFirstYear`). The stage card shows 0 of 6 families housed. Stores show quantity, use a day and days left. "6 without a house" replaces "0 empty homes" while any are. |
| **The charter** | A sheet of its own (`CharterWindow`), opened from the list, the guide or the Community page. Each promise has a family speaking for it, how it is judged at the year's end, and who is for and against by name. Chosen promises are read over together, then sealed. Opened later it says how each stands. |
| **Sound** | The "dink" was `fx_answer` and `fx_petition`: both are lower and softer now, and several answers in a row ring once. A loop is never joined end to start: the next copy comes up under the last (`TownSound.keep_going`). Tunes rise and fade. |

## The questions in the notes, answered from the rules

- **What a calling does:** a trade that fits it yields 25% more, one that goes against it 25% less.
- **What preparing does:** the family starts skilled (a full day's work, where a beginner does 60% of one), knows the trade for good, and holds to it about as firmly as to a calling, unless it goes hungry.
- **Skill they had already:** counts; the screen shows the day they would start at. Preparing never lowers it.
- **Size and life stage:** hands do the work, not heads. Two grown members make a full day, one makes half. Children eat and don't work yet.
- **What autonomy costs:** a family left to choose starts less skilled, but turns to what the town is short of. Families prepared for other work than food are why small towns starve in their second year, and the screen says so.
- **Well or river:** water within reach of the heart is enough. Without it every family loses part of its day to carrying, until they dig a well, which they do by themselves.

## Where this departs from the mockups

- A pennant marks a capital only, as in the rules, not every town.
- The store is the whole store, not only what the wagons add.
- The panel beside the regional map is narrower, so the map keeps the room.
- The atlas keeps its deep blue sea and its terrain's true shapes; mountains stand only where the world has them.

## The signature sound

**Settled the same day.** The owner liked the mood of the music but not its sound: "so whistly it hurts". The same three themes played by recorded harp, cello and violas were "much better", if a bit slow. So the music model is dropped for music: `road` is now spring's tune, `stones` autumn's and `hearth` winter's, each faster and with a second strain, and summer has a new dance (`scripts/dev/play_tunes.py`). What follows is how the sketches stood; their files are the old, harsh versions.

Three original themes in `docs/media/signature/`, each also as `_in_play`: at the game's own volumes, with the birds and the button sounds over it.

| Theme | Idea |
|---|---|
| `hearth` | D major in three: a cradle tune, home |
| `road` | G mixolydian: the wagons, open and walking |
| `stones` | A minor: old land, slower and darker |

Still open: a theme for the title and the seal of the charter.

## Seeing it again

```powershell
.\scripts\dev\godot_run.ps1 tests/visual/opening_capture.gd -Windowed -ScriptArgs "<output_dir> --world-seed=290568"
```

Before and after, on the same seed and region (the site itself is the nearest recommended one, not the exact tile the owner chose): `docs/media/opening/`. The rules behind the screens: `tests/opening_validation.gd`.
