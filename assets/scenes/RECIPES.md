# How the scenes were made

The local picture tool (`D:/AI/shared/asset-tools/make_asset.py image`, model FLUX.2 klein 4B, Apache 2.0), 880x304, three versions each from seed 11, the best kept. Then 20 pixels were cut from each side and 7 from top and bottom, which removes rounded corners and stray marks, and saved as JPEG. Shown by `scripts/ui/scene_pictures.gd`.

Every prompt is the scene below, then:

> gouache painting for a game, plain medieval northern country, muted greens and browns with warm light, wide low horizon, figures small and seen from a distance, no text, no lettering, no border

| File | Seed | Scene |
|---|---|---|
| `company_dissenters.jpg` | 12 | a few families in plain dark clothes walking a road at dawn beside a covered wagon, a woman holding a closed book, a walled town with a tall spire left behind them |
| `company_pilgrims.jpg` | 13 | tired pilgrims with staffs and bundles standing before the burnt stone shell of a hilltop shrine, soft morning light |
| `company_old_rites.jpg` | 12 | families in heavy wool cloaks beside toppled standing stones on a moor, one old man with his hand on a fallen stone |
| `company_levellers.jpg` | 12 | country people with mallets and axes beside a long broken wooden fence across open common pasture, late summer evening |
| `company_broken_guild.jpg` | 11 | craftsmen loading an anvil and wooden tool chests onto a cart in a narrow town street, a closed workshop behind them |
| `company_drowned_pit.jpg` | 11 | miners with picks on their shoulders standing at the edge of a flooded mine pit, a wooden winding frame over still grey water, overcast |
| `company_ruined_merchants.jpg` | 13 | two loaded merchant wagons leaving an empty timber warehouse by a road, an ox team, long evening shadows |
| `company_silted_harbour.jpg` | 11 | fisherfolk with rolled nets on their backs walking away from wooden boats stranded on wide mud flats, pale sky |
| `company_evicted_tenants.jpg` | 11 | a farming family with a hand cart of furniture leaving a thatched cottage, a large flock of sheep grazing over their old ploughed field |
| `company_disbanded_soldiers.jpg` | 13 | weary medieval foot soldiers in worn padded coats carrying spears walking home along a muddy road, one small cart, a distant village with closed gates |
| `company_younger_children.jpg` | 12 | young grown men and women in medieval wool tunics, hoods and long dresses walking beside a loaded ox wagon away from a prosperous thatched medieval farmstead, an old couple in long robes at the farm gate, bright spring morning |
| `company_burned_valley.jpg` | 12 | families with bundles and a goat looking back from a hill road at a valley with smoke rising from burnt farms, red evening sky |
| `stage_1.jpg` | 12 | a tiny hamlet of five or six thatched timber houses round a well, small vegetable plots, a stream and forest beyond, spring morning |
| `stage_2.jpg` | 13 | a village of a dozen thatched houses with ploughed strip fields, a small hall and a mill by the river, people at harvest |
| `stage_3.jpg` | 13 | a busy medieval market town square with canvas stalls, timber framed houses and a stone hall, carts coming in through a gate |
| `stage_4.jpg` | 13 | a walled medieval city on a river with many tiled roofs, towers, a stone bridge and boats at the quays, seen from a hill |
| `stage_5.jpg` | 13 | a vast medieval river city spreading to the horizon, thousands of roofs, several bridges, domes and towers in haze, golden evening, seen from a hill |

## The years

For the years a town has a name for (`scripts/domain/year_names.gd`), made and cut the same way. After each scene:

> gouache painting for a game, plain medieval northern country, medieval wool tunics hoods and long dresses, muted greens and browns with warm light, wide low horizon, figures small and seen from a distance, no text, no lettering, no signature, no border

| File | Seed | Scene |
|---|---|---|
| `year_fire.jpg` | 12 | thatched village houses burning at night, people in a line passing buckets from the river, orange glow on smoke |
| `year_fever.jpg` | 12 | a quiet village street at grey dawn, closed doors marked with bundles of straw, one woman carrying a water jug, a covered cart |
| `year_battle.jpg` | 13 | townspeople with spears standing together on an earth bank before their timber houses as a beaten army withdraws over the fields, evening |
| `year_lost.jpg` | 12 | a column of mounted soldiers with plain banners riding into a small timber town between silent townspeople, overcast sky |
| `year_raid.jpg` | 12 | raiders on foot carrying sacks and driving cattle away from a village barn at dusk, villagers running with torches |
| `year_leaving.jpg` | 13 | several covered wagons leaving a small town along a river road at sunrise, those who stay waving from the last fence |
| `year_oath.jpg` | 12 | a crowd of townspeople gathered in a ring on a green under a great oak, one speaker with a raised hand |
| `year_wedding.jpg` | 11 | a wedding procession with green branches walking from a timber hall through a village, musicians with pipe and drum in front |
| `year_feud.jpg` | 13 | two groups of angry families facing each other across a muddy village street, a broken cart between them |
| `year_building.jpg` | 12 | a great stone hall under construction with wooden scaffolding and a treadwheel crane, masons cutting blocks, onlookers |
| `year_gates.jpg` | 11 | a timber town gate barred shut with carts and beams, people with farm tools standing on top, watchmen outside in the road |
| `year_drought.jpg` | 12 | cracked dry fields with thin yellow grain, a farmer kneeling by a nearly empty stream bed, white hot sky |
| `year_flood.jpg` | 12 | flooded fields under heavy rain, haystacks and fence tops standing out of brown water, people moving sheep along a bank |
| `year_snow.jpg` | 12 | a small village deep in snow at blue dusk, smoke from every roof, one man hauling a sledge of firewood |
| `year_wagons.jpg` | 11 | a line of loaded trade wagons with oxen arriving at a small town, people coming out to meet them, bright day |
| `year_coin.jpg` | 13 | a moneyer's workshop with an open front, a man striking coins with a hammer on a small anvil, townspeople watching from the street |
| `year_craft.jpg` | 13 | a master smith hammering glowing iron at an open forge under a thatched roof, three young apprentices watching from the yard, finished tools hanging on a beam |
| `year_feast.jpg` | 12 | long tables set out on a village green at harvest time, sheaves of grain, people eating together, lanterns at golden evening |
| `year_hunger.jpg` | 13 | a thin family sitting before an empty medieval thatched stone tithe barn in late winter, bare ploughed field, one crow on a wattle fence, pale light |
