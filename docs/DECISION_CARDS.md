# The decision cards: which are real choices

*2026-12-30. For the owner. An audit of the game as it was that day. **Fixes 1 to 4 were built the same night;** what follows describes the cards before them.*

Every question the game puts under **Needs attention** was read in the code and sorted by one test: **is there a town where each answer is the right one, and does the card say what each costs?** Then three games of twelve years were played by script, one by each road (culture, trade, conquest), counting every card in the towns led in person.

## In short

1. **The good choices are rare and the plain ones are constant.** Ten kinds of question make up 62 to 83 of every 100 asked. The best writing and hardest choices in the game (the makers' plea, the quarrel over an estate, a law, what a stone says) came once to six times each in twelve years.
2. **Saying nothing beats saying no.** Let a family's request lie for 30 days and nothing happens. Answer "Not now" and that family trusts you less. An honest player does worse than a silent one.
3. **Too much stands at once.** On an average day a town had four to five questions open, and at worst 11 or 12, with notices that ask nothing mixed in among them.
4. **Most cards are well made.** They name the family and usually the cost. This needs mending and cutting, not a new system.

## What comes up most

How often each came in twelve years, by game. "Words" is the most there was to read on the card, buttons included.

| Question | Culture | Trade | Conquest | Words | What it is |
|---|---|---|---|---|---|
| Another town offers a trade | 50 | 23 | 58 | 39 | **A sum.** The card gives both sides' worth at your prices. A choice only when the makers over there would be hurt, or you are short of the good |
| The season's council: what comes first | 48 | 49 | 49 | 253 | **A choice, asked too often and at too great length** |
| A newcomer asks to stay | 42 | 36 | 47 | 208 | **A real choice.** Too long |
| Woodcutters and hunters share the woods | 48 | 21 | 33 | 303 | **A real choice**, but the longest card in the game, and it comes back for each lodge |
| A trader is in town | 30 | 31 | 37 | 97 | **A sum**, with up to 12 answers |
| The common store is out of a good | 0 | 74 | 7 | 118 | **One answer is best.** Asking families costs almost nothing; buying costs food, and a levy costs trust |
| No clothing to be had | 18 | 30 | 31 | 119 | **Not a choice:** one button, "ask families". It stood most of the time |
| A family would work a watch post or the like, if the town built it | 0 | 27 | 34 | 124 | **A real choice**, but it keeps coming back. The scripted players refused all 61 |
| Food supply not yet established | 22 | 8 | 20 | 194 | **Not a choice:** asking is free |
| Workplaces stand empty | 12 | 9 | 11 | 54 | **Not a choice:** asking is free |

## The rest, sorted

**Real choices. Keep these, and build new ones like them:** the makers who ask you to hold back; family debts (take, pay or forbid); land companies; places left alone; what a stone says; an inheritance; a drowned summer or a drought; laws; feuds; letting workshops to others; whom the master teaches; a town of their own; the city's say, bread and stalls; bandits at the gate; the crown's summons; the fever gates; a line of the charter nobody keeps; relief for a hungry family; a family asking for common works.

Some of these never came up in the three games: feuds, debts, fever and the city's questions. They were judged from the code only.

**Look like choices, but one answer wins:**

| Card | Why |
|---|---|
| Caught in the woods | The card tells you whether talking will work. If it will, talk: it is free. If not, fine them |
| A family wants land | "Set a block aside" costs nothing and pleases them |
| A family would settle, if there were a home | "Not now" costs nothing, because nobody is there yet to mind |

**The cost is missing or vague:**

| Card | What it leaves out |
|---|---|
| Relief for a hungry family | Refusing costs twice the trust of any other no, and the family remembers it. The card says only "Others will judge whether it was fair" |
| Every "Not now" and "Decline" | That the family will trust you less |
| The makers' plea | How much holding back costs your own maker, and that the ruined one may come to your gate |
| Inheritance and letting workshops, "Let it be" | Speaks in general; doesn't say what this family will do |

**Notices, with nothing to decide:** food rotting, signs of the season, what the market day said, who has left, and others: 132 to 254 a game. They are worth telling, but they sit in the same list as the questions.

## Fixed, in the night of 30 December

- **Silence counts.** A request left to lapse costs what "Not now" costs, relief included, at most once a season for each family. The card says so from its first day. A newcomer left waiting goes away. Switch: `silence_counts`.
- **Every answer says its price,** read from the number the rule itself uses.
- **Questions and news part ways:** "Needs attention" holds only what can be answered, and the rest is under "What happened".
- **At most 60 words before answering,** the rest behind "more", and never a price behind it. Since 2027-01-01 only the first sentence stands open, however short the card (`docs/TOWN_UI.md`, Signs Before Words). Still over: a trader's list (128), "A drowned summer" and the stone to it (72), workshops let out (69).
- The hunting ground's card has a real "no", *Let the felling go on*, for half a year.

**1 January 2027, half of fix 7:** two or more cards whose only answer is to ask families for some work are one card, *Work the town is short of*, with a button for each good (`SidebarDecisions.join_asks`). Hunger still stands alone. Asking is still free. The number on the Overview tab counts the joined card once.

Fixes 5, 6 and 8 are not built, nor is the other half of 7.

## What to change, in order

The first four make one small milestone, with no new system. **I recommend those four, then your play, before the rest.**

1. **Silence counts as an answer.** A request left to lapse costs what "no" costs, and the card says so. The town's own mood already works this way: there, being ignored is worse than being refused. *Changes a rule, and makes the game a little harder on a player who ignores cards, so it needs a measured comparison.*
2. **Every answer says its price,** "no" included, relief first. *Words only.*
3. **Questions and news part ways.** Needs attention holds only what can be answered; notices go in a short "What happened" beneath. *The panel only.*
4. **Shorter cards.** About 60 words to read before answering, the rest behind "more". First the hunting ground, the council, the newcomer and the food cards. *The panel only.*
5. **Ask once.** Work refused twice isn't proposed again until something has changed, such as a new need or a new family. An ordinary trade offer can be left to a standing answer, so only the ones that hurt someone or bring what you lack reach you. *Changes rules.*
6. **One card for the woods.** Felling, the hunters' share and who was caught are three cards about one question: whose woods are these? *A merge.*
7. **Asking families should cost something, or stop being a question.** Either each new ask is heard a little less, or the gathering asks by itself and you are told. *I lean to the second: it takes three of the ten commonest questions away.*
8. **Newer choices come back to you.** "What came of it" follows welcomes, relief, asks and backing, but not the makers, stones, land sales or estates. Those are the choices most worth hearing about again. *Small.*

The harder question is the first line of this page: how to bring the rare choices up more often. More cards isn't the answer. Clearing the plain ones away lets the good ones be noticed; whether that is enough is for your play to say.

## How far to trust this

- One game for each road, on worlds used before for tuning (201, 242 and 286). The counts say what tends to come up; they are not a measure of balance.
- The scripted player answers at once and never tires. A person who leaves cards standing sees fewer new ones and more old ones.
- A card that goes away and returns counts again, so the counts of cards that hang on a store or a season run high.
- Sorting a card as "real" is a reading of its rules, not proof that players feel it. Where your play disagrees, your play is right.
- Counted at `834aa4b`, before the simpler start (`docs/TOWN_UI.md`), which holds many cards back early in a player's first town. It changes the first year or so, not what comes after.
- To count again: `tests/sim/campaign.gd` with `--cards` (`docs/TESTING.md`).

## Where the design questions come from

The six questions in the `design-brief` skill are drawn from the YouTube series *Extra Credits*, mostly "Depth vs. Complexity", "Choice and Conflict", "Starting Off Right", "Strategic Uncertainty", "Politics in Games", "Playtesting" and "Fail Faster". They were taken from the episodes' published summaries and memory of them, not from transcripts.
