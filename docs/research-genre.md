# Research: what the game lacks and what can be better

*December 28, 2026. Compared with the game as it stands on the branch `test`, version 0.19. Proposals only: nothing here is built or decided.*

## 1. In short

- **Can this be done without the world? Yes, for most of it.** Nine of the ten things in the top ten need no story, no map and no new area. Only the content that goes into them grows later.
- **The fight itself is not the gap.** Thirty styles with a rule of their own, ten 内功, 相合, 变招, two weapons and a perfect dash are more than most games of this kind have. What is thin is **what a fight is about**: nearly every room asks for the same thing, "defeat everybody".
- **The nearest rival has shown the risk.** Realm of Ink (墨境, full release May 2026) is also an ink-drawn Chinese action game seen from above. Its look and builds are praised; its rooms and its easy fights are what reviewers complain about ([The Xbox Hub][ri1], [The Sixth Axis][ri2], [Game8][ri3]).
- **Our three real advantages:** co-op for four in a browser with nothing to install, styles that ask different questions, and roofs, walls and water to run on.

**How to read this.** "Sources say" is what reviews and guides report. "My judgement" is mine. I read search results and their summaries, not every page in full, and I played none of these games for this document. "Framework" means the game cannot do it yet; "content" means it can, but there are few examples. You said content comes later, so missing content is not counted as a weakness.

## 2. What sources say about other games

| Game | Players and critics praise | They complain about | What it means for us |
| --- | --- | --- | --- |
| **Where Winds Meet** (Nov 2025) | Fights, landscape, much to find beside the road ([GamesRadar][wwm1], [worthplaying][wwm2]) | Menus within menus, too many systems, little explained ([GamingTrend][wwm3], [Shacknews][wwm4]) | Our systems are many too. Each must be met one at a time |
| **Phantom Blade Zero** (Oct 2026) | Speed, weapons, bosses; about 88 on Metacritic ([Otakukart][pbz1]) | Tangled story, frame rate, some bosses that wait when you wait ([The Loadout][pbz2], [iXBT][pbz3]) | Bosses must punish waiting. Our 守 of 孤灯剑法 is a case to test |
| **Black Myth: Wukong** (2024) | A great number of very different bosses ([Dot Esports][bm1]) | Invisible walls, no map, dull stretches between bosses ([PC Gamer][bm2], [Windows Central][bm3]) | We have a map and visible edges. The stretches between bosses are our weak spot too |
| **Nine Sols** (2024) | A deflection that fills a second weapon, the talisman: defence makes attack ([Ginx][ns1]) | Hard to get into for who does not like deflecting ([PC Gamer][ns2]) | Our perfect dash and answer follow the same thought, with a wider window |
| **Sifu** (2022) | Learning a fight until it is yours ([GamesRadar][si1]) | No way to practise a boss without the road to it ([Tom's Guide][si2] and others) | We already have single fights. Good |
| **Wuchang** (2025) | Free rebuilding, a large tree ([RPG Site][wu1]) | Bosses that leave no gap; strong backlash of players about a patch ([OpenCritic][wu2], [ITC][wu3]) | Free change of points and 变招 is right. Keep it |
| **Naraka** (2021) | Clear triangle of blows, shown by colour ([PC Gamer][na1]) | Timing that fails when the line is slow ([Edge][na2]) | Our rule "whoever is attacked decides about their own dash" avoids this |
| **Tale of Immortal** (2021) | The dream of climbing | Later hours become grind, thin story ([Gamebrain summary][ti1]) | Never let practice become repetition of easy fights. We have rules for that |
| **Wandering Sword, Hero's Adventure** (2023) | People who can join you, freedom to help or harm ([RPG Site][ws1], [Gcores][ha1]) | Wordy, many menus ([Capsule Computers][ws2]) | For the time after the world: people matter more than places |
| **Hades 2** (Sept 2025) | People and fights that stay fresh over a hundred hours ([VGC][h2a], [ComicBook][h2b]) | Runs somewhat long, gathering at the start, end of the story ([PC Gamer][h2c]) | Our runs of seven rooms are short. Keep them so |
| **Diablo IV** (2023 on) | Fights | Dungeons with the same tasks and running back; much changed since ([GameRant][d41], [Wowhead][d42]) | A dungeon needs more than another carpet and other enemies |
| **Curse of the Dead Gods** (2021) | Greed as a rule: every gain can bring a curse ([Game Informer][cg1]) | A feeling of false choice after a while ([RPGFan][cg2]) | Doors that show only a reward are a mild choice. A price makes a real one |
| **V Rising** (2024) | Powers come from bosses, not from levels ([PC Gamer][vr1]) | not looked into | Fits wuxia perfectly: you learn an art from who beat you with it |
| **Ravenswatch, SWORN** (co-op) | Four players at once, builds that help each other ([God is a Geek][ra1], [Co-Optimus][sw1]) | Noise on the screen, tiny signs for talking, no replacement when the host leaves ([Full Cleared][sw2], [Co-Optimus][sw1]) | We have the replacement and fade friends' effects. We have **no signs at all** |
| **Monster Hunter Wilds** (2025) | Calling for help, helpers when nobody comes ([Game8][mh1]) | Players argue that monsters are too weak for four; numbers are measured by players, not official ([Gfinity][mh2]) | Our 3.1 times health for four is on the safe side |
| **Dead Cells, Hades on phones** | Buttons can be moved and sized; Dead Cells can strike by itself ([MacStories][dc1], [TouchArcade][dc2], [TouchArcade on Hades][hm1]) | Several arts at once are hard to press; figures are small ([148Apps][dc3]) | Our buttons change size and side, but cannot be moved |

## 3. What this game has already

Checked in `data/` and `scripts/`, so that nothing below is called missing by mistake.

| Part | Today |
| --- | --- |
| Fighting | 30 styles, 10 内功, 180 变招, perfect dash with answer, posture and finisher, six buttons, soft aim |
| Enemies | 4 ordinary, 3 strong, 2 bosses, 5 masters. Attack turns, armour 甲 and guard 罡, warnings by colour, shape and the seal 危 |
| Runs | 7 rooms and a duel, two doors after each, 19 handmade rooms and 2 for bosses, 14 顿悟, five levels of difficulty |
| Between runs | Equipment, crafting, stones, medicine, meals, notices, roaming bands, tasks with lasting choices |
| Co-op | Rooms by code, four heroes, revive, keeper of the enemies is replaced at once, own finds for everybody |
| Comfort | Two languages, text size, hit pause in three steps, all keys free to change, touch size and side, single fights against every boss |
| Loss | Names the blow that ended it and how to meet it. Nothing found is lost |
| Not there (searched for) | Room goals, dangers of a room, traits of strong enemies, signs between players, vibration, a switch for camera kicks, a gentler mode, a lesson one plays, a record of journeys |

## 4. Gaps and possible improvements

Size: **S** = days, **M** = one to three weeks, **L** = longer, for a very small team. These are my guesses.

| # | What | Who does it well | We have | Why it matters here | Size | When |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Goals of a room**: hold, chase, protect, break, endure | Hades has rooms to survive for a time, and rooms to win unhurt ([wiki][ha2]) | Waves to defeat, one crossing goal | Realm of Ink and Diablo IV are blamed for exactly this sameness. Ours is worse, because our rooms are fewer | M | **Now** |
| 2 | **Traits of strong enemies**, one or two drawn for each run | Hades, Diablo, Path of Exile | None. Only 甲 and 罡 | Three strong enemies become thirty meetings | M | **Now** |
| 3 | **Rooms that take part**: dangers that wake with each wave | Hades' Asphodel starts calm and gets worse ([its level designer][ha3]) | Water, edges and breakable things; nothing hurts | 轻功 becomes part of the fight, not only a way around | M | **Now** |
| 4 | **A first lesson that is played** | Common advice: the best mechanic first, no long texts ([Unity][on1], [Roblox][on2]) | Five lines of text on the first journey | A browser player leaves faster than they came. We have dash, answer, 强, 绝, leap, swap, signature | M | **Now** |
| 5 | **Vows 立誓**: choose your own difficulty in pieces | Hades 2 has 16 vows ([Mobalytics][vo1]) | Five fixed steps | Gives long life to few rooms, and lets a party choose together | M | **Now** |
| 6 | **Signs between players** without a microphone | Players miss them in SWORN | Nothing | Phone players do not type | S | **Now** |
| 7 | **Arts that join**: what one hero prepares, another uses | Ember Knights was built around it ([Xbox Wire][ek1]) | States on enemies are shared, one banner for all; no reward for doing it together | Co-op is our rarest strength and is now four soloists | M | **Now** |
| 8 | **More 顿悟, and of new kinds**: for a signature, for two weapons, with a price, for a party | Hades, SWORN | 14, all plain gains | One run takes several, so 14 are seen in two or three runs. Framework is there; kinds are missing | M | **Now** |
| 9 | **A gentler mode** that grows with defeat | Hades: 20% less harm, 2% more after each defeat, up to 80% ([GamesRadar][gm1]) | None; difficulty 1 is the floor | Friends of different skill should be able to play in one room | S | **Now** |
| 10 | **Comfort for senses**: camera kick off, vibration, warnings by pattern | [Xbox guideline 103][xa1]: nothing important by colour alone | Warnings differ by colour and a seal; no switch for kicks, no vibration | Ink greys and amber on a small phone are hard to read | S | **Now** |
| 11 | **Touch**: move the buttons, and hold-to-fight for one hand | Dead Cells, Hades | Size, side, floating stick; holding 攻 goes on already | Every hand and phone differs | S | **Now** |
| 12 | **Own movements** for the 17 newer styles | Phantom Blade Zero is loved for this | 96 clips for 30 styles, some used by 5 or 6 styles | Two styles with the same movement feel alike, whatever the rule | L | **Now**, a few at a time |
| 13 | **Enemies that work together**: shield before archer, one who heals, one who calls | Genre standard | Attack turns, but nobody helps anybody | Makes the choice of the target a decision | M | **Now** |
| 14 | **Learn from who beats you** (偷师) | V Rising: bosses give powers. Where Winds Meet: watch a master and copy ([Allthings.how][wt1]) | Pages, deeds, teachers | Perfectly in the spirit of wuxia. The mechanism needs no story | M | Mechanism **now**, scenes later |
| 15 | **Record of journeys**: build, time, how it ended, same seed again | Usual in roguelikes | Only the highest difficulty is kept | A seed exists already, so "try my run" to a friend is nearly free | S | **Now** |
| 16 | **Bosses that change with difficulty** | Hades | Two phases, more haste | Two bosses must last long | M | **Now** |
| 17 | **People who notice what you did** | Hades: a small team, 22,000 lines ([Game Developer][ha4]) | Talk with conditions exists | The best medicine against repeated runs | L | **After** the world |
| 18 | **An opponent who comes back** and knows you | Shadow of Mordor ([GamesRadar][ne1]) | Bands stay beaten | Wuxia lives from rivals. **Careful:** a patent covers that game's system ([PC Gamer][ne2]). One written rival is a different thing | M | **After** |
| 19 | **Ways without a fight** | Hero's Adventure | Tasks and choices exist | Depends on people | L | **After** |
| 20 | **A book of enemies and people** | Genre standard | None | Also teaches 甲 and 罡 | S | **After**, when the enemies are final |

## 5. The top ten, in order

**1. Goals of a room.** Five goals would change more than fifty new enemies. *Hold* a circle until a bell has rung three times. *Chase* somebody over the roofs. *Protect* a cart or a person (followers exist). *Break* three things while enemies keep coming (breakables exist). *Endure* for forty seconds. Most of the parts are in the code already. A crossing room is already one of them, so the framework has a place for it. A door should show the goal beside the reward.

**2. Traits of strong enemies and enemies that help each other** (rows 2 and 13). A trait is one word over the head and one rule: "splits when it falls", "its armour comes back unless you break the drum", "changes places with an archer". Two drawn from ten give 45 pairs. Add three helpers: a shield bearer, a drummer who hastens, a healer. Each trait should ask for another answer, not for more blows. That is the warning from Diablo IV, where players disliked traits that only slowed them down.

**3. The first ten minutes as a played lesson.** One small yard, one opponent, one thing at a time: strike, dash as the ring closes, answer, leap to a roof, then the signature of the chosen style. No page of text. The other systems (内功, 变招, stones, notices) stay closed until they are needed, and each opens with one sentence. Where Winds Meet shows what happens otherwise: a loved fight behind menus nobody understands.

**4. Rooms that take part.** Three dangers that need no new enemy: reeds that burn and spread, a beam that swings on a rope, water that rises with each wave. They hurt enemies as well. Then 扫叶棍法, 踏浪腿 and 抱石手 become clever and not only strong. Today attacks never carry anybody over an edge. Keep that rule for heroes, and think about it again for enemies in special rooms.

**5. Signs and arts that join** (rows 6 and 7). Signs first: hold a button for a ring of six, "here", "help", "wait", "ready", "thanks", "this one". They cost little and help phones most. Then one rule for all: when a hero uses what a *friend* prepared (frozen, tied, gathered, in the air), a short 合击 follows. One rule for everybody is easier to balance than thirty special cases, and `styles-design.md` already lists who prepares what.

**6. New kinds of 顿悟.** Not only more: other kinds. Some that change a signature ("the rain does not stop when you dash"). Some that need two weapons. Some with a price ("强 is ready twice as fast; medicine does nothing"). Some that belong to a party. About 40 in all would let three runs in a row share hardly any. The file format carries most of it; a price and a signature need a little code.

**7. Vows.** After the first victory over a boss: a list of about ten, each with a weight. "Archers in every room", "strong enemies have two traits", "no medicine", "the boss has a third phase". Rewards grow with the weight. It also gives traits, dangers and goals a second use, so it comes after them.

**8. A gentler mode and comfort for the senses** (rows 9 and 10). Less harm after each defeat, free to switch on and off, without a mark of shame and without closing anything. In a party each hero has their own setting, which our rule "each hero decides about their own hits" makes easy. In the same step: a switch for camera kicks, vibration for controllers, stripes in the crimson warning. Vibration in the browser does not work everywhere: Safari on the iPhone does not support it ([caniuse][vi1]).

**9. Learn from who beats you.** A master who has defeated you with a move three times has also shown it three times. Dash through it perfectly three times, and a page of that art is yours. It turns defeat into progress, rewards the best skill of the game, and works in the present trials. Later each beat of the story uses the same mechanism.

**10. Own movements for the new styles.** The dearest item, therefore last, and best spread over the months. Begin with the five that `styles-design.md` names: 扶醉拳, 并蒂刺, 归雁弓, 系舟钩, 坠星枪法. One idle stance and one strong attack of its own for each style do more than ten small ones.

**Beside the list:** movable touch buttons and the record of journeys with "play this seed" are both small and can fill gaps between larger steps.

**Suggested order of work:** 3 (lesson) could come first if you want to show the game to friends soon. Otherwise 1, 2 and 4 belong together, because they share one piece of code: what a room is and when it is finished.

## 6. What we should deliberately not copy

| Not this | Why |
| --- | --- |
| **A market of systems** as in Where Winds Meet | Its most common complaint. A new system should replace or open an old one |
| **Endless small bonuses on equipment** as in Diablo and Path of Exile | Hard to read on a phone, large to balance. Our equipment is "fine tuning", and that is right |
| **A huge skill tree** | Decided in PLAN.md already. 变招 and 顿悟 do the same with pictures one remembers |
| **Punishment for defeat**: lost silver, broken equipment, growing old | Sifu carries it because the whole game is about it. In a party on the internet it feels like bad luck |
| **A narrow deflection as the only way** | Nine Sols and Sekiro are loved for it and closed to many. Phones and slow lines make it worse. Keep the dash |
| **Daily duties, passes, lotteries** | Complained about even in a well-liked free game. We sell nothing, so we do not need them |
| **A large open world** | Even Elden Ring is blamed for repeated caves and bosses ([PCGamesN and players][er1]). A tiny team should make few places that change |
| **Gathering before one may play** | The first hours of Hades 2 are criticised for it. Materials should come from what one does anyway |
| **Longer runs** | Hades 2 again. A phone session is short; seven rooms are a strength |
| **Health as difficulty** | "Sponges" are the usual complaint in co-op. PLAN.md already says: behaviour first, health last |
| **The system of remembering enemies from Shadow of Mordor** | Patented. A single written rival gives the feeling without it |
| **A book or painting that dictates the hero's fate** | That is the premise of Realm of Ink, the game most like ours |

## 7. What I am not sure about

- Whether players of *this* game miss room goals as much as critics of others do. A test: build two goals, play ten runs, compare.
- How much a phone can carry. Rooms with dangers and more enemies cost frames, so measure one danger on a phone before planning six.
- Prices of the changes (S, M, L) are guesses from reading the code, not a plan.
- `docs/builds.md` is named in PLAN.md but is not in the repository, so I could not use its rankings.
- Path of Wuxia, Gujian and Warframe gave little usable material in the searches, so nothing is built on them. Some reviews are of early versions; where a game has changed, the year is given.

## Sources

Read through search results in December 2026.

**Wuxia and close games:** [GamesRadar on Where Winds Meet][wwm1] · [Worthplaying][wwm2] · [GamingTrend][wwm3] · [Shacknews][wwm4] · [Skill theft][wt1] · [Phantom Blade Zero scores][pbz1] · [The Loadout][pbz2] · [iXBT][pbz3] · [Wukong, Dot Esports][bm1] · [PC Gamer][bm2] · [Windows Central][bm3] · [Nine Sols, Ginx][ns1] · [PC Gamer][ns2] · [Sifu, GamesRadar][si1] · [Tom's Guide][si2] · [Wuchang, RPG Site][wu1] · [OpenCritic][wu2] · [ITC][wu3] · [Naraka, PC Gamer][na1] · [Edge][na2] · [Tale of Immortal][ti1] · [Wandering Sword, RPG Site][ws1] · [Capsule Computers][ws2] · [大侠立志传, Gcores][ha1] · [Realm of Ink, The Xbox Hub][ri1] · [The Sixth Axis][ri2] · [Game8][ri3] · [Gcores on 墨境 1.0](https://www.gcores.com/articles/215530)

**Close genres:** [Hades 2, VGC][h2a] · [ComicBook][h2b] · [PC Gamer][h2c] · [Diablo IV, GameRant][d41] · [Wowhead][d42] · [Curse of the Dead Gods, Game Informer][cg1] · [RPGFan][cg2] · [V Rising, PC Gamer][vr1] · [Ravenswatch][ra1] · [SWORN, Co-Optimus][sw1] · [Full Cleared][sw2] · [Monster Hunter Wilds, Game8][mh1] · [Gfinity][mh2] · [Ember Knights][ek1] · [Hades rooms, wiki][ha2] · [Level design of Hades][ha3] · [Dialogue of Hades][ha4] · [God Mode][gm1] · [Vows][vo1] · [Shadow of Mordor][ne1] · [the patent][ne2] · [Elden Ring][er1]

**Phones, lessons, comfort:** [Dead Cells, MacStories][dc1] · [TouchArcade][dc2] · [148Apps][dc3] · [Hades on iOS][hm1] · [Unity on first minutes][on1] · [Roblox on first minutes][on2] · [Xbox guideline 103][xa1] · [Vibration in browsers][vi1]

[wwm1]: https://www.gamesradar.com/games/open-world/where-winds-meet-review
[wwm2]: https://www.worthplaying.com/article/2025/11/12/reviews/148206-pc-review-where-winds-meet
[wwm3]: https://gamingtrend.com/reviews/where-winds-meet-review-living-out-a-wuxia-fantasy/
[wwm4]: https://www.shacknews.com/article/147173/where-winds-meet-review-quantity-over-quality?amphtml=1
[wt1]: https://allthings.how/how-to-steal-martial-arts-with-skill-theft-in-where-winds-meet/
[pbz1]: https://otakukart.com/phantom-blade-zero-earns-88-on-metacritic-and-92-on-opencritic-as-critics-praise-its-combat-and-boss-battles/
[pbz2]: https://theloadout.com/phantom-blade-zero-wins-praise-for-combat-stumbles-on-story-and-frame-rate
[pbz3]: https://ixbt.games/en/reviews/2026/11/05/obzor-phantom-blade-zero-krasivoe-razocarovanie.amp.html
[bm1]: https://dotesports.com/?p=1315815
[bm2]: https://www.pcgamer.com/games/action/black-myth-wukong-would-feel-a-lot-more-epic-if-it-didn-t-keep-faking-scale-so-poorly
[bm3]: https://www.windowscentral.com/gaming/black-myth-wukong-review
[ns1]: https://www.ginx.tv/en/nine-sols-review
[ns2]: https://www.pcgamer.com/games/adventure/nine-sols-review
[si1]: https://gamesradar.com/sifu-review
[si2]: https://www.tomsguide.com/uk/reviews/sifu
[wu1]: https://www.rpgsite.net/review/18009-wuchang-fallen-feathers-review
[wu2]: https://opencritic.com/game/18943/view
[wu3]: https://itc.ua/en/news/frieze-festival-from-chinese-dark-soul-wuchang-fallen-feathers-received-only-21-positive-reviews-on-steam
[na1]: https://www.pcgamer.com/uk/naraka-bladepoint-tips-guide
[na2]: https://www.pressreader.com/australia/edge/20210909/283137136896005
[ti1]: https://gamebrain.co/game/tale-of-immortal
[ws1]: https://www.rpgsite.net/review/15320-wandering-sword-review
[ws2]: https://www.capsulecomputers.com.au/wandering-sword-review/
[ha1]: https://www.gcores.com/articles/163967
[ri1]: https://www.thexboxhub.com/realm-of-ink-review/
[ri2]: https://www.thesixthaxis.com/2026/06/05/realm-of-ink-review/
[ri3]: https://game8.co/articles/reviews/realm-of-ink-review
[h2a]: https://www.videogameschronicle.com/review/hades-2/
[h2b]: https://comicbook.com/gaming/review/hades-2-is-absolute-perfection-review
[h2c]: https://www.pcgamer.com/games/action/hades-2-review
[d41]: https://gamerant.com/diablo-4-beta-dungeon-world-tier-nightmare-procedurally-generated-progression-repetitive/
[d42]: https://www.wowhead.com/diablo-4/ko/news/why-diablo-4-nightmare-dungeons-arent-so-great-right-now-333501
[cg1]: https://www.gameinformer.com/review/curse-of-the-dead-gods/curse-of-the-dead-gods-review-a-roguelite-lesson-in-greed-and
[cg2]: https://rpgfan.com/review/curse-of-the-dead-gods
[vr1]: https://www.pcgamer.com/uk/games/survival-crafting/v-rising-review/
[ra1]: https://godisageek.com/reviews/ravenswatch-review/
[sw1]: https://www.co-optimus.com/review/2521/page/1/sworn-co-op-review.html
[sw2]: https://fullcleared.com/reviews/sworn-review/
[mh1]: https://game8.co/games/Monster-Hunter-Wilds/archives/482352
[mh2]: https://www.gfinityesports.com/article/monster-hunter-wilds-monsters-are-dropping-too-fast-capcom-needs-to-buff-their-health
[ek1]: https://news.xbox.com/en-us/2025/10/22/ember-knights-co-op-xbox/
[ha2]: https://hades.fandom.com/wiki/Chambers_and_Encounters
[ha3]: https://threadreaderapp.com/thread/1311777010239193088
[ha4]: https://gamedeveloper.com/audio/dive-into-the-dialogue-of-i-hades-i-at-gdc-2021
[gm1]: https://www.gamesradar.com/hades-god-mode-achievements
[vo1]: https://mobalytics.gg/hades-2/guides/oath-of-the-unseen
[ne1]: https://gamesradar.com/shadow-of-mordor-excellent-nemesis-system
[ne2]: https://www.pcgamer.com/why-hasnt-anyone-copied-shadow-of-mordors-nemesis-system
[er1]: https://www.pcgamesn.com/elden-ring/open-world-lessons
[dc1]: https://www.macstories.net/reviews/game-day-dead-cells/
[dc2]: https://toucharcade.com/2019/08/28/dead-cells-iphone-review/
[dc3]: https://www.148apps.com/reviews/dead-cells-review
[hm1]: https://toucharcade.com/2024/03/20/hades-ios-review-2024-controller-support-cloud-saves-vs-switch-steam-deck-netflix-games/
[on1]: https://unity.com/how-to/10-first-time-user-experience-tips-games
[on2]: https://create.roblox.com/docs/production/game-design/onboarding
[xa1]: https://learn.microsoft.com/en-gb/gaming/accessibility/xbox-accessibility-guidelines/103
[vi1]: https://caniuse.com/mdn-api_navigator_vibrate
