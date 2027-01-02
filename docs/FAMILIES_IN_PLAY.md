# Families in play: knowing them and moving them

Owner, 2027-01-01: "I want to place buildings more, I want to understand and influence families more, and do more designation at least in the early game ... The challenge has been in not really understanding how families work, and the core features surrounding them." And on how far influence should go: "I need you to do the research, then from game reviews and comments online adjust how the game works. I'm not sure we are getting interesting gameplay from how families work right now."

Decided the same day: building becomes the main way to start (`FOUNDER_BUILDS.md`). Nothing here joins `develop` until the owner has played it.

## In short

**The families are deep and the player can't reach them.** Seven traits, twelve areas of belief, up to eight ties each, memories, hopes and trust run under every family. On a family's own page the player had two buttons: *Keep at its work* and *Give firewood*. What a family thinks of the player, and whom it likes or can't stand, sat in folded text at the foot of the page. Honouring a family, with every neighbour judging whether it was deserved, was built and tested in October and had no button at all (`TownSocial.recognize`).

**What changes:** one family's page answers three questions (what do they think of me, who are they close to, what would they do for me), and everything you do for one family is noticed by its friends and its rivals.

## What other games do, and what players said

Gathered 2027-01-01 from reviews, developer writing and Steam threads. **Read** means the page itself was read; **summary** means only a search engine's summary of it, so treat those as leads. Threads are a few loud voices, not a poll.

| Game | How you influence people | What was liked | What went wrong | Source |
|---|---|---|---|---|
| RimWorld | Direct priorities; people like and hate each other | Family ties "imbue cold mechanical interactions with deeper meaning in the player's mind" (its designer) | | [Game Developer](https://gamedeveloper.com/design/how-i-rimworld-i-fleshes-out-the-i-dwarf-fortress-i-formula), read |
| The same designer, on all such games | | | Whatever the player doesn't notice is "worthless", and deep hidden systems become noise | [The Simulation Dream](https://gamedeveloper.com/design/the-simulation-dream), read in part |
| Crusader Kings 3 | Favours, threats and a cost for acting against your own character | That cost called its "smartest feature" | Events that repeat with shallow results | [PC Gamer](https://pcgamer.com/crusader-kings-3s-best-feature-is-that-you-can-get-so-stressed-out-you-die), read in part; [thread](https://steamcommunity.com/app/1158310/discussions/0/572641938358930147/), summary |
| Total War: Three Kingdoms | Officers have ambitions, friends and rivals, and may leave | The reviewer held off a war because "I genuinely cared about my relationship" | Hard to read: 15 hours to find the marriage option | [bit-tech](https://www.bit-tech.net/reviews/gaming/pc/total-war-three-kingdoms-review/1), read |
| Norland | Orders to a few nobles with needs of their own | Characters' needs and intrigue | They "often will ignore it"; "you dont know why something happened"; "a micromanagement annoyance" | [thread](https://steamcommunity.com/app/1857090/discussions/1/4522262234241672537/), [reviews](https://steamcommunity.com/app/1857090/reviews/?browsefilter=toprated&snr=1_5_100010_), read |
| Dwarf Fortress | Nobles demand goods they fancy | An odd demand can be "an occasional puzzle" | Repeated demands for goods: "just tedious", only more clicks | [thread](https://steamcommunity.com/app/975370/discussions/0/4629231220481427271/), read |
| Imperator: Rome | Great families want a share of offices | | A rule nobody understood ("It makes no sense"); reshuffling called "a continual irritation" | [thread](https://steamcommunity.com/app/859580/discussions/0/3108019435237652515/), read; the last quote, summary |
| The Sims 2 and 4 | Wants and fears, then whims | Wants that fitted the person | "Every Sim wants to buy a bee box just because it's Spring" | [TheGamer](https://www.thegamer.com/sims-2-gameplay-missing-4/), read |
| Old World | Noble families hold cities and opinions of you | The idea, widely | "Characters don't actually have much to do" | [Cultured Vultures](https://culturedvultures.com/old-world-pc-review/), read |
| Lakeburg Legacies | Matchmaking villagers | The couples are the draw | "Oddly cold and impersonal" | [PC Gamer](https://www.pcgamer.com/uk/lakeburg-legacies-review-an-oddly-cold-and-impersonal-village-management-sim/), headline |
| Clanfolk | A clan you run person by person | Watching them "grow up, get married, have children" | After a few years "its not really important who lives in your colony"; that player's best was about 40 people | [thread](https://steamcommunity.com/app/1700870/discussions/0/819206023683342155/), read |
| Manor Lords | Families assigned to work, without traits | | Its developer ruled out traits and family trees because of scale | [developer's Q&A](https://store.steampowered.com/news/app/1363080/view/3087774682018978651), summary |
| King of Dragon Pass | Advisers who disagree, and consequences years on | The writing and the choices | "At times you will be forced to choose blindly" | [GOG reviews](https://www.gog.com/en/game/king_of_dragon_pass), read |
| Majesty | Rewards, never orders | Watching people decide for themselves | No help when it was urgent | search summaries only |

Looked for and not found: reviews of *Yes, Your Grace*, and any real discussion of placing houses against painting areas for them.

### What is ours

- **The family as the unit.** Manor Lords has it without character; the character games have single people and lose them at about 40. Forty families is 150 people or more.
- **Families that build and own their town for reasons of their own**, and can be asked why.
- **Beliefs that reach the economy.** None of the games above was described that way.

Found nowhere else isn't proof: this was an evening's reading.

### Seven lessons

1. **Show it or cut it.** What isn't noticed doesn't exist for the player.
2. **A no needs a reason,** and something the player could do about it. Being ignored is the loudest complaint about people with minds of their own.
3. **One act, then it holds.** Nothing that must be renewed, reshuffled or clicked again.
4. **Wants must be that family's,** and few. The same want from everybody is a chore.
5. **Pleasing one should touch another.** Where a bond changed what players did, it was because of a third person.
6. **Ties need something to do.** A family tree nobody can use is decoration.
7. **A handful at a time.** Attachment thins out somewhere around 40.

## Persuade, never order

Recommended, for the owner to overturn after playing. Assigning families outright would end the complaint about being ignored, and with it the thing no other game here has. Ordering at a price was the middle way. But the complaint in the threads is about not knowing *why*, and today's asking hides that: press "ask", the whole town is asked, and often nothing happens. Mend that first. If it still feels like pleading with a wall, ordering at a price is the next step.

## What is built

**On a family's page, in this order:**

1. **Who they are, and what they think of you:** their firmest beliefs and marked temper in a word each, then a bar from distrust to trust and what moved it most this year.
2. **Close to / at odds with:** up to four families by face, with what happened between them; one click goes to them. On the map, lines run from their home to those homes.
3. **Ask them:** each kind of work the town can use, with this family's answer standing there before you press: *gladly*, *for 12 food*, *no: it holds the woods sacred*. The same rules and prices as `BARGAINS.md`, begun from the family. A family that can't be asked says why. Two refusals were wrong and are mended: a cold family wouldn't cut wood because it was "in want", and a town's only toolmaker wouldn't leave its work though there was no wood to work with.
4. **Honour them:** one family a season, for what it has done most of. Before you press: who would call it deserved, and who would mind and why.
5. **Give them their workplace,** once they have come to hope for it (below).
6. **Build them a house** (where you build): the ground under the pointer is judged by *that* family, whom it would live beside included.

**Everyone notices.** A bargain struck with one family, a house built for it or its workplace given to it warms its friends to you and cools those at odds with it, by a little. The page names them first. (Goods given and honours are judged by every neighbour already.)

**Who lives next door comes to matter.** Nothing between two families came of living side by side, which is much of why it hardly mattered where a house went. Now each season a family draws one step closer to, or away from, its nearest three neighbours, by how far their beliefs agree. It stops short of a feud or the closest friendship: those need something to happen. A family you housed yourself also thinks better or worse of you for the neighbours you gave it, for its first four seasons there. Hold a house over the ground and it says whom its family would get on with there. What friends and rivals then do (help with building, food in a shortage, quarrels) was in the game already.

**You mark out land from the strip under the map** (where you build): woods to clear, woods nobody may fell, ground to till. Two clicks make a block. The tools existed, on a page that opens only as the town grows. What is new is that families answer: one that holds the land holy or hunts there is glad to see woods kept, one that fells there or takes what the land gives minds, and the other way round for clearing. The strip names them before the second click. Nine tiles or more near the town, and each family once a season either way, so it can't be farmed for goodwill.

**You can choose who comes** (where you build). While a house stands empty, three families are known each season, with what they are like and who would live next door to them. Send for one and the store pays twelve days of the town's food, at least 80; they come in twenty days, trusting you a little, and take the empty house that suits them best. They hold you to its neighbours, like a family you housed. Or leave the house to whoever turns up. It gives the large store of year two a use, and makes an empty house a question about people.

**A roof before more tools** (where you build): while a family has no house and ten tools lie in store, the workshops leave the wood for a house.

**A new hope: a workplace of its own.** A family that prizes its own holdings, working a place the town owns, comes to want it. Give it up and you lose the town's part of what is made there; hold it and the wish goes unmet.

## The design questions (`design-brief`)

1. **Deepens** trust, ties, bargains, honours and where a house stands, which exist. **Goes:** the folded "Among neighbours" lines shown above; the trial's wordy strip.
2. **Given up:** goods, timber left standing or a hunting ground felled, one honour a season, the town's part of a workplace, and the goodwill of whoever is at odds with the family helped. Where nobody has a rival yet, the cost is only the goods.
3. **Met** on the first day a family is opened; honours wait for the first hamlet, when there is something to honour.
4. **Can't know:** how far a friendship or a grudge will go later. Every cost is on the button.
5. **Says is good:** knowing people before helping them. It doesn't say whom to help.
6. **Look for in play:** *did you ever not help a family because of who would mind?* If never, the noticing is too weak or too hidden, and should be strengthened or cut.

## Measured

A scripted builder looks at the town once a week for two years; twelve worlds a side, the same worlds on both sides, the marks written before each run.

**First run, 2027-01-02, worlds 599 to 610.**

1. *Neighbours, favours and marked land do no harm* (people within 10%, hunger no more than 1 in 100 higher): **met**. 75 people with and without, nobody hungry in year two.
2. *Where a house goes matters* (beside friends against beside foes: a quarter fewer ties gone sour, trust 0.2 higher): **not a fair run**. The towns came out the same in 11 worlds of 12, because only finished houses counted as neighbours, and a new town orders its houses in one week. A house going up counts now.
3. *Building too much costs something* (2 wood a month for each empty place past one): **missed**. 99.5 people with the upkeep, 100.4 without. The rule is out of the game.

**Second run, 2027-01-02, worlds 611 to 622.**

1. Met again: 75 people with the rules, 76 without.
2. **Missed.** Beside friends or foes, ties gone sour and trust came out alike. Families help each other about 370 times in two years, and one step a season from living side by side drowns in that. So a family the player housed now holds its neighbours to the player's credit, or against them, for its first four seasons there.

**Third run, 2027-01-02, worlds 623 to 634.**

1. *The two builders really differ* (beside friends, ten more neighbours of their own ways in a town, less those they can't abide, than beside foes): **missed**, 4 more. Only the six founders were ever housed by name, and everyone after them took whatever house stood empty.
2. *Where a house goes matters* (trust 0.2 higher beside friends): **just missed**, 0.19 higher, in 9 worlds of 12. Ties gone sour 10 against 14, which is within chance.
3. *Sending for a family gives the food a use and does no harm* (a store at least a tenth smaller, people no fewer, no more hunger): **met**. 92 people against 79, nobody hungry in year two, and a store 14% smaller. The store's figure is uncertain: it was smaller in only 7 worlds of 12.
4. *A roof before more tools* (everyone housed at the end of year one): held in every town, but it did in the earlier runs too, so this says nothing for the rule. It was found in one town on the plains, in the real game.

So a family sent for now takes the empty house whose neighbours suit it best, its card says who they would be, and it holds them to the player's credit as the founders do.

**Fourth run, 2027-01-02, worlds 635 to 646.** Beside friends against beside foes again, both builders now sending for families too. The same two marks, written before running.

1. *The two builders really differ:* **met**, 20 more good neighbours a town.
2. *Trust 0.2 higher beside friends:* **missed**. 1.52 against 1.58, no difference. The 0.19 of the third run was probably chance.

What did differ: ties gone sour, 8.5 a town against 17.5, fewer beside friends in 11 worlds of 12. People, food and hunger came out alike. So where a house goes now decides **who quarrels with whom**, not how the town as a whole regards the player. Each family's page still shows when its neighbours moved its trust; over a town that is too little to see.

## Not done

- **Year two where you build** (`FOUNDER_BUILDS.md`, Results) is still easy: nobody goes hungry. Choosing who comes gives the food one use; nothing yet makes the year hard.
- Wants drawn from a family's history, such as living beside kin or marrying into a house.
- Most of the new numbers (what a favour, an honour or a marked wood is worth) are judgment.

## A blind play

2027-01-02, a player told nothing, a new world, to the summer of year two (`SCREEN_QUESTIONS.md`, session 6). It read the families' page without help: it asked one to grow food because the page said *gladly*, honoured another after seeing who would be glad, and weighed what the rest would make of it. It lost its place three times: the strip's buttons moved when *Land* appeared, words ran under the buttons, and a friendship showed on one family's page and not on the other's. All three are mended. What isn't is in `BACKLOG.md`.
