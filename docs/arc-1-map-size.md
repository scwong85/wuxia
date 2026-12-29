# How big the map has to be

**Plan to review. Nothing here is built.** It corrects the sizes and times of [chapter 1 as a game](arc-1-chapter1-play.md).

## 1. What Diablo 3 does

Marks: **S** has a source (section 7; read as search summaries, because the pages themselves cannot be opened from here), **C** is my calculation, **M** is from memory and may be wrong.

| Question | Diablo 3 | |
| --- | --- | --- |
| Running speed | About 6 yards a second = 5.5 m. **Ours is 5.2 m**, so their distances can be used directly | S |
| Enemies in one large outdoor zone | Bounties ask for **150 kills** in Fields of Misery, Southern and Northern Highlands, 125 in Festering Woods, 100 in Weeping Hollow. So a zone holds at least that many | S |
| Large outdoor zones in Act I | Those five, with more than a dozen dungeon levels between them | S / M |
| Width of a large zone | About 250 to 300 m, a minute of running in a straight line | M |
| Quests in Act I | 10 | S |
| Rushing through Act I | Speed runners plan at most **16 minutes**. The whole campaign, alone: 40 to 53 minutes | S |
| First time through | Players reported anything from 7 hours for the whole campaign to 5 or more for Act I alone | S |
| How zones are built | Outdoors, borders, roads and towns are **fixed**. Holes in the land are filled from a set of pieces that fit: small events, strong enemies, scenery. Dungeons are random | S |

**The most useful line is the gap between 16 minutes and several hours.** The story is short. The time is in the land around it, and the player decides how much of it to take.

**An act of theirs is an arc of ours.** Their Act I has 10 quests, about five large zones and a chain of dungeons. One of our chapters is one or two of their quests.

## 2. Where we are

| | Ours today | A large zone in Diablo 3 |
| --- | --- | --- |
| Largest fighting area | 40 × 28 m | about 250 to 300 m wide |
| Time to run across | 8 seconds | about 50 seconds |
| Enemies in it | 8 | 150 and more |

All four areas of the prologue together are 4,100 m². One large zone is ten to twenty times that. **You are right: the maps are far too small.**

## 3. Time: my numbers were wrong

I planned the prologue for 30 minutes and it took you less than 10. By your factor of five, the "84 minutes" of chapter 1 would have been **about 17**.

From now on time is calculated from things that were measured:

- running 5.2 m a second
- 1.5 seconds for each ordinary enemy in a group (the computer player needs 1 to 2)
- dialogue counted as skipped or read quickly
- and each number is replaced as soon as you have played the first zone

## 4. Chapter 1, new size

![Map to scale](arc-1-chapter1-map.png)

| Place | Size | Enemies | Straight across | Everything in it |
| --- | --- | --- | --- | --- |
| **古道** Old Road, with Willow Bend | 320 × 110 m | 100 | 1 min | 6 min |
| **旱滩** Dry Shallows, with the Ferry House | 240 × 180 m | 130 | 46 s | 7 to 8 min |
| **茶坡** Tea Terraces, with the inn and the eastern hamlet | 260 × 220 m | 150 | 50 s | 9 to 10 min |
| **泥坑** Clay Pits, before the brickyard | 180 × 160 m | 90 | 35 s | 5 min |
| **砖窑** Brickyard, dungeon with 3 levels | 3 × 120 × 90 m | 150 and the boss | – | 8 to 10 min |
| Cellars, caves, a wreck: 3 of 6 in each game | 40 × 30 m each | 60 | – | 1 min each |
| **Together** | **164,000 m² outdoors, about 150 times our largest fighting area** | **about 680** | | |

| How you play | Calculated |
| --- | --- |
| Straight through the story, passing most enemies | about 20 minutes |
| Every corner | about 50 minutes |

With all six chapters the arc is two to five hours. The other chapters reuse and extend these zones.

## 5. What fills the land

Big and empty is worse than small. For every zone:

- **A group of 5 to 12 enemies about every 25 metres,** so a fight every 5 to 8 seconds of running. Quiet stretches are placed on purpose, before something big.
- **Strong groups:** 3 to 5 in each zone, with a leader who has a trait of their own, and better finds.
- **Fixed:** borders, roads, the places of the story.
- **Different each game:** 6 to 8 open spots in each zone, filled from about 15 pieces. Examples: a robbers' camp, an overturned cart with a survivor, a tiger's den, a peddler under attack, a shrine that makes you stronger for a minute, a locked cellar, a hunter who bets that you cannot fell ten wolves in a minute.
- **Something to see from afar:** the kiln smoke, a lone tree, a boat on dry ground. Whoever sees it wants to go there.
- **Short cuts that open** and a way back to the library from each zone, so nobody walks a cleared road twice.
- **A map that uncovers itself** as you walk.

Beaten groups stay away until the game is started again, as you decided. The dungeon can be repeated.

### How often the story speaks

| Between two story scenes | Before | Now |
| --- | --- | --- |
| Enemies | 5 to 14 | 60 to 150 |
| Ground | one or two rooms | a whole zone |

The five fallen places and all quests stay as planned. They now lie at the far ends of the zones, and side quests are met on the way.

## 6. What it takes to build

| | |
| --- | --- |
| **Large areas** | The game builds an area whole when it is entered. At this size it must load ground, plants and enemies only around the hero. This is the hardest part, above all on a phone and in the browser |
| **Enemies asleep** | 150 in a zone, but only those nearby think and move |
| **Land from pieces** | Nobody can place 160,000 m² by hand. Roads and borders are drawn, a tool fills in ground, bamboo, rocks and groups by rule, and the important places are made by hand |
| **Small map** with uncovered ground, and way points | |
| **Playing together** | Friends in different corners of a zone. Today everybody stands in one small place |

**First step: only the Dry Shallows,** at full size, with 130 enemies, 6 random spots and no story. It answers the three questions that decide everything else: does it run on your phone, is it fun to cross, and how long does it really take you? Zones for the other places and the story come after that.

### The Dry Shallows are built (version 0.29.0)

240 × 180 m, 130 enemies in about 23 groups, 4 of them led by somebody special, 6 random spots out of 10, three places to wake up at. A new start of the game lays it all out anew. Measured with a bot that plays the real game, not guessed:

| | Seconds | Beaten |
| --- | --- | --- |
| Along the road, past everybody | 44 | 0 |
| Along the road, fighting only who comes | 62 | 18 |
| Everything, level 14 | 414 (about 7 min), 227 of them fighting | 130 |
| Everything, level 8 | 466 to 498 (about 8 min), 241 to 245 fighting | 130 |
| A weak player, level 5 | gave 404 s, 5 falls | 70 |

The bot always knows where the next group is and never stops to look at anything, so a person needs longer. The map page counts the real time.

What the large land needed: scenery in tiles of 20 m, enemies that exist only within 32 m, a map that is painted once, and a check of only the nearby rocks. Entering takes 0.2 s on the computer that builds the game, and a step of the fight at most 9 ms. In a browser without a graphics card the zone was no slower than the bamboo grove. The first test on a real phone answered the rest:

| Question | Answer from the play test |
| --- | --- |
| Does it run on a phone? | Yes, 50 to 60 pictures per second, no stutter |
| Is the size right? | Yes, not too empty, but it wants more to find |
| How long does it take? | **20 minutes** to explore everything, with 129 of 130 beaten and two falls. The bot needs 7 to 8, so a person who looks around needs about 2.5 times as long as the bot |
| Do special leaders stand out? | Yes, by their longer health and special attacks |
| Does it feel right? | Like exploring in Diablo, which is the aim |

What that says about time: multiply the bot by 2.5 for a first visit. The other zones in this plan can be counted that way.

### More to find (version 0.30.0)

What the play test asked for:

- **Every visit now has** 10 random spots out of 12, and on top of them about 6 chests on rocks that only a leap reaches, 8 small chests in far corners, 6 steles with one of four blessings, 3 chests that are bait for an ambush, and 2 thieves who run with their loot. A wounded traveller asks for a salve, and a peddler sells on the way. The chest on the stranded ship needs a leap too.
- **The last 12 enemies are marked on both maps,** so nobody has to search for the last one. Thieves and ambushers do not count among the 130.
- **Captions:** people call out and places are remarked upon in a line at the foot of the picture. The game never stops for it.
- **What is got** stands large at the top centre, and the same thing adds up in one line.

**Later:** entrances on the map that lead into a small dungeon for a side task.

### The Old Road is built (version 0.31.0)

320 × 110 m from Creekside to the teahouse, about 100 enemies, 3 of them strong groups, 10 random spots out of 13, five milestones, and Willow Bend with its 11 houses. The river cuts the land in two. It is 14 m wide and too swift to leap on, the robbers have pulled up the planks of the only bridge, and it stays shut until they are beaten. The bot needs 131 seconds along the road, fighting only who comes and the robbers at the bridge, and 522 to 601 seconds (about 9 to 10 minutes) for everything, at level 8. Times 2.5, that is a first visit of about 22 to 25 minutes.

Since version 0.32.0 the [script](script/arc1-old-road.en.md) is in the game, with the supper at Willow Bend. The minutes above were measured without it.

## 7. Sources

- Speed: [Movement Speed, Diablo Wiki](https://www.diablowiki.net/Movement_Speed)
- Kills in each zone: [Act I Bounties, Diablo Wiki](https://www.diablowiki.net/Act_I_Bounties)
- Quests in Act I: [walkthrough, TrueAchievements](https://www.trueachievements.com/game/Diablo-III/walkthrough/3)
- Speed runs: [thread in the Diablo 3 forums](https://us.forums.blizzard.com/en/d3/t/possible-to-solo-act-1-5-in-under-one-hour-for-leaderboard/12472)
- First time through: [Tom's Hardware](https://www.tomshardware.com/news/Diablo-Blizzard-PC-Gaming-7-hours-Korea,15649.html), [GameFAQs](https://gamefaqs.gamespot.com/boards/930659-diablo-iii/62816659)
- Fixed land with random pieces: [Level, Diablo Wiki](https://www.diablowiki.net/Level), [PureDiablo](https://www.purediablo.com/blue-explains-how-dungeons-are-randomized-or-not)

Nobody seems to have published the size of the zones in metres, neither Blizzard nor players. The kill counts and the speed runs are the solid part, the width is not.
