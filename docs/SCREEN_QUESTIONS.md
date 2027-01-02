# Screen Questions

Can a player tell what is going on in their town? Owner, 2027-01-01: someone testing the game is stopped at random and asked what a player should know or easily find ("how much wood do you have?", "what is your population?"). They answer from the screen alone, with some time to open menus, and the answer is checked against the save.

## How it works

`tests/visual/remote_play.gd` runs the real game and shows it as pictures. About every 10 commands, at no set time, while the player's own town is on the screen, it asks one of the questions in `tests/visual/screen_quiz.gd`.

- **The clock stands** until they answer. They have 8 commands to look with: open a page, scroll, rest the pointer on something.
- **They answer with what they read and where:** `answer 165 @ the Stores card`, or `answer unknown`. They aren't told whether it was right.
- **The truth comes from a save** written as the question is asked, loaded again and read by the rules, never by the panels. So a page that shows a wrong figure is caught too. If the player changed something while looking, what is true by then counts as well.
- **Looking starts when the question is seen.** `play.py` holds back a blind player's commands until it has opened a picture that came with the question; its guard notes what it opens. Another player, without that guard, isn't held back.
- **Nothing gives the answer away.** The truth, the saves and the log are in `<session folder>-judge`. The `blind-player` agent isn't shown the project's instructions, and its guard (`scripts/dev/blind_player_guard.py`) refuses everything but `play.py` and the pictures.

## Running one

```powershell
# The game, off screen and silent, until it is sent "quit". --ask-every=0 asks nothing; --quiz-seed=N fixes the draw.
.\scripts\dev\godot_run.ps1 tests/visual/remote_play.gd -Windowed -TimeoutSeconds 14400 -ScriptArgs "--folder=C:/path/to/session"

# Then the blind-player agent, given only the session folder and how long to play. Afterwards:
python scripts/dev/play.py C:/path/to/session quit
python scripts/dev/screen_report.py C:/path/to/session [more sessions]
```

To start in a town already grown, put a copy of a save in `<session folder>/saves/` first: the title screen then offers Continue. Use a folder outside the project.

## Reading the report

| Verdict | Meaning | What to do |
|---|---|---|
| misread | They read an answer and it was wrong | The worst: look at the picture. Either the figure is wrong, or two things look alike |
| not found | They couldn't find it in 8 commands | It is missing, or not where a player looks |
| slow | Right, but with more looking than it should take | Worth moving if several are slow |
| clear | Right, and quickly | Nothing |

One miss is one reader's slip. Two players missing the same question is the screen's fault. What is wrong with the screen or the game goes in `docs/BACKLOG.md`; what is wrong with the questions is mended here. An agent reads small print better than most people and knows other games, so a question it misses is likely missed by people too, but one it answers isn't proven clear: people still have to play (`docs/STRANGERS_PLAY.md`).

## The first five sessions (2027-01-01)

| Session | Player | Played | Questions |
|---|---|---|---|
| 1 | A general agent given the blind player's rules. It had been shown the project's instructions | A new world, 113 commands, to autumn of year 2 | 9: none misread, 1 not found, 4 slow, 4 clear |
| 2 | The `blind-player` agent, told nothing | The same town, 59 commands, to spring of year 3 | 8: none misread, 1 not found, 2 slow, 5 clear |
| 3 | The `blind-player` agent, told nothing, with looking counted from when the question is seen | The same town, 38 commands, to autumn of year 3 | 9: none misread, none not found, 1 slow (families with no house), 8 clear |
| 4 | The `blind-player` agent, told nothing | A new world, 120 commands, to summer of year 3 | 10: none misread, none not found, 3 slow, 7 clear |
| 5 | The `blind-player` agent, told nothing | A new world, 128 commands, to the first day of year 2 | 10: none misread, none not found, 4 slow, 6 clear |
| 6 | The `blind-player` agent, told nothing | A new world where the player builds, 119 commands, to summer of year 2 | 10: none misread (one marked so, "undecided", was right; the marking is mended), none not found, 1 slow (families leaving), 9 clear |

All six kept to the screen, and all but the two not found were answered right, from a picture opened after the question was asked. What they found hard to read is in `docs/BACKLOG.md` (F8 to F15, G12 to G24). Six players are few, and all are agents, so those rows are leads.

**Some of the first two sessions' "slow" marks are too harsh.** Players send commands in batches, and those already on their way when a question came were counted as looking. Wood, families with no house, food eaten and newcomers were slowed by that; tools, robbers and families leaving were not, or hardly. Since then nothing a blind player sends is carried out until it has opened a picture with the question on it, so compare later sessions with each other, not with these.

**Slow in the fair sessions (3 to 5):** families with no house, all three times; a trader in town, twice; robbers, a family leaving and one family's home, once each. All but the last are things the screen tells by showing nothing. All five played before the pages were shortened the same evening, so the next session measures that.

The first two players had also been told never to work an answer out, which left no way to say "none shown". They may now.

## The questions

**To be read on the main screen, with no looking:** people, families, days of food, season, year, the size of the place, families with no house, hands at work, enemies on the way, a trader in town, families thinking of leaving.

**To be found within two to four commands:** food, wood and tools in store, food eaten a day, whether newcomers could come, how much is being built, who is thinking of leaving, and of one family picked at random: how many they are, what they live in, and whether they have a workplace.

Each is asked once before any is asked again, and only where it fits the town. Which questions belong in the first group is a judgment of what should be obvious. To add one: a line in `QUESTIONS` and its truth in `get_truth`. `tests/screen_quiz_validation.gd` checks that each has a truth in a saved game and that the bar at the top agrees with it.
