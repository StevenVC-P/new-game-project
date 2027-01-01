# Screen Questions

Can a player tell what is going on in their town? Owner, 2027-01-01: someone testing the game is stopped at random and asked what a player should know or easily find ("how much wood do you have?", "what is your population?"). They answer from the screen alone, with some time to open menus, and the answer is checked against the save.

## How it works

`tests/visual/remote_play.gd` runs the real game and shows it as pictures. About every 10 commands, at no set time, while the player's own town is on the screen, it asks one of the questions in `tests/visual/screen_quiz.gd`.

- **The clock stands** until they answer. They have 8 commands to look with: open a page, scroll, rest the pointer on something.
- **They answer with what they read and where:** `answer 165 @ the Stores card`, or `answer unknown`. They aren't told whether it was right.
- **The truth comes from a save** written as the question is asked, loaded again and read by the rules, never by the panels. So a page that shows a wrong figure is caught too. If the player changed something while looking, what is true by then counts as well.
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

One miss is one reader's slip. Two players missing the same question is the screen's fault. An agent reads small print better than most people and knows other games, so a question it misses is likely missed by people too, but one it answers isn't proven clear: people still have to play (`docs/STRANGERS_PLAY.md`).

## The first two sessions (2027-01-01)

| Session | Player | Played | Questions |
|---|---|---|---|
| 1 | A general agent given the blind player's rules. It had been shown the project's instructions | A new world, 113 commands, to autumn of year 2 | 9: none misread, 1 not found, 4 slow, 4 clear |
| 2 | The `blind-player` agent, told nothing | The same town, 59 commands, to spring of year 3 | 8: none misread, 1 not found, 2 slow, 5 clear |

Both kept to the screen. Two players are few, and both are agents, so these are leads, not findings:

| Lead | Seen by |
|---|---|
| **Stores are far down a long Overview.** Wood took 4 looks, tools 3, food eaten a day 3, and whether newcomers could come 4. The first player expected wood and tools in the top bar | both |
| **Nothing says plainly that no robbers are coming,** or that nobody is leaving: 3 looks and 6 for robbers, and two answers of "unknown". Partly the test's fault: both had been told not to work anything out. Since then they may answer "none shown" | both |
| **A hut is and isn't a house.** "2 families live in a tent or a hut" stands beside "Every family has a house", and the bar says "0 empty homes", which is another matter. Whether anyone had no house took 4 looks | both |
| "1 workplaces stand empty", "1 carts" | both |
| The player can't tell why the clock has stopped at the start of a month | 2 |
| Clothing "1 in store, 1 wanted" beside "6 homes lack clothing"; tools "Running low" with 108 in store and "324 days left" | 2 |
| "No family would set out for it" beside "A family would settle here"; food "lasts 47 days" and carries the town "about 259 days" | 1 |

The last three rows are the players' words, not checked against the pictures or the rules.

## The questions

**To be read on the main screen, with no looking:** people, families, days of food, season, year, the size of the place, families with no house, hands at work, enemies on the way, a trader in town, families thinking of leaving.

**To be found within two to four commands:** food, wood and tools in store, food eaten a day, whether newcomers could come, how much is being built, who is thinking of leaving, and of one family picked at random: how many they are, what they live in, and whether they have a workplace.

Each is asked once before any is asked again, and only where it fits the town. Which questions belong in the first group is a judgment of what should be obvious. To add one: a line in `QUESTIONS` and its truth in `get_truth`. `tests/screen_quiz_validation.gd` checks that each has a truth in a saved game and that the bar at the top agrees with it.
