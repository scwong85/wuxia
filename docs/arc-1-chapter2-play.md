# Chapter 2 as a game · 过路人 People on the Road

**Steps 1 to 5 and the main story of step 6 are built (versions 0.38.0 to 0.42.0). The rest of the side quests is a plan.** What is in the game now, and what to look at when testing, is in the [chapter 2 guide](arc-1-chapter2-guide.md). The script to it: [Chinese](script/arc1-chapter2.zh.md) and [English](script/arc1-chapter2.en.md). It follows [chapter 1 as a game](arc-1-chapter1-play.md) and answers what you wrote after finishing it:

| You said | What this plan does |
| --- | --- |
| The open lands of chapter 1 repeat themselves | Every land gets **one rule of its own**, its own events, and its own way through (sections 3 to 5) |
| Keep some events, add some | 5 kinds stay, 18 are new, and **no new kind appears in more than one land** (section 5) |
| You like freeing people from One Voice in different ways | Three new ways, none of them a chorus around a leader (section 4) |
| You could brute-force them, and the right way didn't show | Five rules for every such fight (section 2), and the same repair for chapter 1 (section 8) |
| Aunt Jiu's mark can't be seen | True, and there is a mistake behind it as well (section 8) |

## 1. Why chapter 1 repeats itself

Counted from the game's data:

- Its four lands draw their events from **20 kinds. Five of them are in all four lands** (tiger's den, old hunter, wounded traveller, peddler, river shrine), and four more in three of them.
- What lies scattered about is the same everywhere: thief, booby-trapped chest, chest on a rock, stele, plain chest.
- Every land is the same shape: a road through open ground, a band every 25 metres, and events to the left and right of it.
- Nearly every event asks for the same thing: **beat whoever stands there, then open or talk.**

New pictures would not change that. The *verb* has to change.

## 2. Five rules for a fight with a trick

These hold for all special fights from now on.

1. **One mark, used for nothing else.** Whoever matters has a tall band of ink over them, a ring on the ground and a bright outline, and everybody else turns pale. It is gold, because red already means "a blow is coming". Off the screen an arrow points to it.
2. **The first time is safe.** The trick comes once with nobody else attacking, before it comes in earnest.
3. **The right way pays at once and loudly.** A bell, a word from your companion that says *what* you did right, and a long opening.
4. **Brute force works, but costs.** Nobody gets stuck. The right way should be about twice as fast and need no remedy.
5. **Falling teaches.** After the first fall the hint is said plainly, and after the second it stays on the screen.

**How it is checked:** two bots play each of these fights, one that only strikes and one that uses the trick. If the first is nearly as fast, the trick is too weak. If the second needs remedies, the fight is too hard.

## 3. Three lands, three rules

![Sketch of the three lands](arc-1-chapter2-map.png)

| | **白苇荡** ✚ The White Reeds | **老营谷** ✚ The Old Camp Valley | **渡头** The Landing |
| --- | --- | --- | --- |
| Looks | Last year's dead reeds, white, dry, higher than your head, up to the horizon. In other years they stand in water. One hill in the middle with your aunt's tea stand | Three terraces cut into a steep valley: ditch, palisade, two straight rows of tents | Houses and piers on long legs above mud, and a thin brown river that moves |
| **Its rule** | **You can't see into the reeds.** They rustle where somebody walks. Your blows cut them down, and what you cut stays cut | **They keep watch.** Sentries have a cone of sight and a gong. Unseen, you choose your fights. Seen, a patrol comes | **The river breathes.** Every minute and a half it rises for half a minute. Fords go under, and stranded boats float and become bridges |
| Its way through | No road leads to everything. You make your own paths | Three ways up: the gate, the cliff, the cook's path | A ring of piers, and a middle that is open only at low water |
| Fights | Out of nowhere, at arm's length | One squad at a time, or all at once | On narrow planks. A strong blow sends people into the mud |
| Size | 300 × 200 m | 240 × 200 m | 260 × 160 m |
| Enemies | about 155 (built) | about 127 (built) | about 110 |

- **The three together** are 150,000 m², about as much as the outdoor lands of chapter 1. The village, the tea stand and the valley mouth of the first test version make way for them.
- **Fewer roaming bands, and they do something.** Raiders lie in the reeds. Patrols walk their round. Net casters work in pairs. In chapter 1 they only stand about.
- **Low water and the hard border:** deep water stays a border that nobody can enter. A ford is drawn with stones, and six seconds before it goes under the stones turn dark and a bell rings. Whoever is late is washed to the nearest pier and loses a little health.
- **The fight in the reeds on a phone:** cutting them uses what the bamboo already does. Whoever is about to strike shows above the stalks.

## 4. Main quests: seven shapes

No quest repeats the shape of another. ▓ is action, ░ is story.

| | Quest | Shape | What you do |
| --- | --- | --- | --- |
| **M1** | **四天的米** Four Days of Rice | ░ Setting out | The masters may not leave, so you go, alone. Three people give you something to do on the way (section 6) |
| **M2** | **下一处** Next Town Over | ▓ **Lead astray** | One Voice on the move, see below |
| **M3** | **欠饷** Unpaid | ▓ **Get in** | Reach Big Luo's tent by one of three ways, then the duel in front of his men |
| **M4** | **三车米** Three Carts | ▓ **Bring home** | Three carts of rice, two roads, and the friends you made |
| **M5** | **枯水** The Lowest Water | ░ **Listen** | Find the one who doesn't believe in the flood, sit up with him, and walk across the river with those who did |
| **M6** | **他是怎么说的** How Did He Tell It? | ░ **Decide** | Tell the mender about him or don't |
| **M7** | **客人** Visitors | ▓ **Interrupt** | Two nights later. What you find depends on M6 |

### M2 · Next Town Over: One Voice that walks

Forty people with shovels and sandbags walk along the road, day and night. They are going to help. The flood was in the next town over, and in the next town they say the same, so they have been walking since the morning after the Trial. Wherever they pass, somebody puts down his work and goes along. At dusk they'll reach your aunt.

- **They don't fight.** If you strike down the one in front, the next one takes a step forward and says his sentence. **That is what brute force gets you: it only slows them.**
- **The trick: they go where the signposts point.** Three posts, each turned by hand (A). Turn all three the right way, and the road becomes a ring around the mat weavers' yard.
- **Meanwhile** raiders come out of the reeds, because nobody robs more easily than people who don't look up. You protect the column and run ahead of it to the next post.
- **Three rounds.** When they pass the same scarecrow for the third time, the one in front slows down: "I know that hat." Somebody laughs, and it is over.
- **What is counted:** how many walk in the ring at the end. All forty: a better reward.
- **First and safe:** at the first post nobody attacks, and you see the whole column turn with it.

### M3 · Unpaid: three ways, and a man who gives orders

| Way | How | What it saves |
| --- | --- | --- |
| **The gate** | Openly, against everybody. Or with the password, which you can overhear or be told | Nothing, but the most enemies and finds |
| **The cliff** | 轻功 over three ledges, past the archers' nests | You come down behind the shields |
| **The cook's path** | Low under the palisade, past the dogs | You find Bean first, and he stops cooking: no healing for the camp. *(The dogs are not built yet)* |

**The duel with 罗大山 Big Luo.** His men stand around in a ring and don't interfere, unless he gives an order. Before each order a flag goes up, and the man with the flag carries the mark:

| Flag | Order | If you strike down the flag in time |
| --- | --- | --- |
| **盾** | Shields around Luo, and hardly anything gets through | The shields stand facing the wrong way, and Luo is alone |
| **箭** | Archers aim at the ground where you stand | They shoot at the empty ring |
| **围** | The ring closes | It opens, and two men fall over each other |

- **First and safe:** the first flag goes up while Luo is still talking.
- **At the end** the last flag lies in the grass. Pick it up (A), and *you* shout. You don't know where you have the word from. Twenty old soldiers stand still, and Luo in the middle of his swing.
- **Brute force:** Luo behind shields takes a fifth of your damage. It works, and it takes long.

### M4 · Three Carts: what your answer was worth

Three carts go from the valley to the library. You choose the road, and it matters whom you have with you.

| Road | Danger |
| --- | --- |
| **Through the reeds** | Short. Raiders from both sides. You can cut the edges clear beforehand |
| **Along the ridge** | Long. Archers above, and a broken bridge for which you have to find two planks |

| Who goes along | When |
| --- | --- |
| **Big Luo and seven of his men**, who hold a shield wall. **You give the order:** hold, push or down, with one button | You asked him what he wants |
| **The people with the shovels.** They mend a cart twice as fast and dig the wheels out | You woke all forty |
| **The muleteer,** who only swears | Always |

Each cart that arrives is counted. With three there is rice for the villages on the road as well. With one the quest still goes on. **Neither answer to Luo is the wrong one:** if you sent his men home, some of them stand at their own doors along the way, and three ambushes don't happen.

### M5 · The Lowest Water: the quiet one

- **A question instead of a search.** "Where was the flood?" gets the same old answer. Yan's new question works better: *What did you do that summer?* People stop and think, and out comes something that doesn't fit: four hundred shirts in one size, boats painted black.
- **The night with Old Pole:** you learn 养息诀 by doing it. Hold the button while the river comes in, let go while it goes out.
- **The crossing.** While he tells it, you stand in it: by moonlight, in water up to your ankles, among men who carry their boots around their necks. You only walk. Nothing attacks, nothing is explained. Whoever strikes or runs finds the river empty for a moment. About forty figures near you and a painted column behind them, so that phones can bear it.

### M7 · Visitors: interrupt them

| | If you told the mender | If you didn't |
| --- | --- | --- |
| Where | Old Pole's room at the Landing | The bridge in front of the library |
| What | Three men in gray sit at his bed and are very kind. They say the sentence with him, in turn. At the top stand **three lines of his own story**, and each finished sentence strikes one out | The girl brings his oar. Two men in gray walk beside her and offer to carry it |
| The trick | The mark is on whoever is about to speak. **Strike that one, and the line stays** | One keeps you busy, the other reaches for the oar. Stay between them and the girl |
| It ends | He believes in the flood. But for each line you saved, his hands still know something: he ties a new rope to a boat that he no longer remembers | He is well, and has kept everything |

So the player pays for telling, but **what they do in the fight still counts.**

## 5. What happens on the way

**Five kinds stay:** the peddler, the wounded traveller, the thief, the river shrine and the plain chest. Each at most once or twice in a land.

**Not in this chapter:** the booby-trapped chest, the chest on a rock, the peddler in trouble, the old hunter's bet, boar wallow, wolf pack, tiger's den, bear, leopard, snake thicket and robbers' lean-to.

**18 new ones, six for each land.** L is the work: S up to a day's piece, M needs a new rule, L needs a new kind of enemy or place.

### 白苇荡 The White Reeds

| Event | What you do | |
| --- | --- | --- |
| **会喘气的草人** The Scarecrow That Breathes | Seven scarecrows on a bean patch. One of them breathes, and raiders lie around it. Strike the right one first, and they run | S |
| **风火** Fire on the Wind | The dry reeds are burning and the wind carries it to a hut. **Cut a gap** before it arrives | M |
| **捉迷藏** Hide and Seek | A child has hidden and won't come out. Follow the giggling. No fight | S |
| **惊牛** Buffalo | A herd grazes. It runs from noise, in a straight line. **Drive it through the raiders' camp** | L |
| **苇席场** The Mat Yard | Beat the reeds flat in turn with three weavers. Whoever keeps the beat eats with them | S |
| **干净的货郎** The Peddler with Clean Shoes | His goods are cheap. Look at his mule, his shoes, his pack. Ask him the one question he can't answer, or buy and be robbed | M |

### 老营谷 The Old Camp Valley

| Event | What you do | |
| --- | --- | --- |
| **口令** The Password | Listen to two sentries. Say it at the next post, and they let you by. The wrong one calls the patrol | M |
| **滚木** Logs on the Slope | They mean them for you. Get up there first and **let them go when the patrol is underneath** | M |
| **单挑** One at a Time | A ring of old soldiers. One steps forward, no tricks, nobody interferes. Three bouts, each man better than the last | S |
| **歪松三十步** Thirty Paces from the Crooked Pine | A scratched map: thirty paces east, then towards the smoke. Dig in the right place | S |
| **獒栏** The Kennel | Big dogs. They hold on to your sleeve while their master strikes. **Open the kennel when he's away, and they follow you a while** | L |
| **伤兵棚** The Sick Tent | These don't fight. Give a remedy, and they give you what they know: a path, a password | S |

### 渡头 The Landing

| Event | What you do | |
| --- | --- | --- |
| **陷船** Stuck | A boat with three people sits in the mud, and the river is coming. Cut the ropes, throw out the ballast, push | M |
| **渔网婆** The Net Wives | Nets on poles, and two women who throw them. A net holds you, a spear follows. **Nets can be cut, and they catch the women as well** | L |
| **漂箱** The Chest That Swims | It floats by with the rising water. Follow it over boats and piers before it gets stuck out of reach | S |
| **沉钟** The Bell in the Mud | At low water a bell stands in the mud. **Whoever rings it calls every raider at the Landing,** in three waves, while the river comes in. The hardest and richest event of the chapter | M |
| **以物易物** Swap | Nobody wants money. A rowlock for a net, the net for a pot, the pot for what you really want | S |
| **水里的人** The One in the Water | A pool that doesn't move. Your reflection stands upside down under your feet and strikes where you were a moment ago. **Keep moving, and it hits its own kind.** Rare, and nobody will believe you | M |

**How they are laid out:** no kind twice in a land, never two of the same verb next to each other, and at least two of the six without a fight.

## 6. Side quests

| | Quest | From | What you do | What it adds | You gain |
| --- | --- | --- | --- | --- | --- |
| **S1** | **那年夏天** That Summer | Yan | Ask nine people *what they did that summer.* They replace the steles as things to find | Shirts, trenches, black boats. She lays them side by side and says a word that nobody uses | A page for each three, and Yan's trust in chapter 3 |
| **S2** | **两个姓罗的** Two Men Named Luo | Steward Luo | He keeps a receipt that says his brother drowned. Big Luo has a pay slip | The only two papers in the land that contradict each other | 1 珍品 to choose |
| **S3** | **那双鞋** The Shoes | Ah Shu | Fetch the shoes he forgot eleven years ago | They are the size of a child's. He's forgotten that he grew | Shu fights better from now on |
| **S4** | **三点** Three Points | Su He | Hold the half-awake brickmaker without hurting him, then six raiders | What she was asked in the tent | **问脉手** Pulse Seeker |
| **S5** | **空井** The Dry Well | A reed cutter | **One Voice with nobody there.** The sentence comes up out of a well, and copies of you come with it. They repeat your last move, a breath later. Let them hit each other | It doesn't need people any more. It has learned to wait | A stone: 回音石 Echo Stone |
| **S6** | **三十一个名字** Thirty-One Names | The pay slip | Find the men of Luo's troop: some alive, some a grave. Say the name | What's left of an army that never was | 真气 for good, a little |
| **S7** | **军粮洞** The Army's Cellar | A path in the valley, or thirty paces from the pine | **A dungeon of four rooms** full of twenty-year-old rice, stamped *for nineteen days* | The first proof that you can touch | Equipment, a page. Can be repeated |

The script has the main quests, S2 to S4 and the well. **S1, S6 and S7 are only outlined so far;** their lines come with the step that builds them.

**Bean** and the notice boards at the tea stand and the Landing come on top. Bean's three endings are in the script. If he comes to the library, there is a new dish on the table each time you return.

## 7. Enemies, finds, levels

**New enemies:** buffalo, dog and dog handler, net caster, flag bearer. All other soldiers and raiders exist. Big Luo is a stronger Mountain Splitter with orders.

**Finds by region** (step 3 of the [item plan](items-plan.md)). This makes the lands differ in what they give, too:

| Land | Mostly gives |
| --- | --- |
| The White Reeds | 竹节 Bamboo-Jointed weapons, 蓑衣 Straw Raincoat |
| The Old Camp Valley | 寒铁 Cold Iron, 夹棉袍 Quilted Robe, 旧铜钱 Worn Coin |
| The Landing | 百磨 Honed weapons, 千层底 Thick Cloth Soles, 清玉 Clear Jade |

**Levels:** you arrive at 7 to 9 and leave at **8 to 9 on the roads, 10 to 11 with everything.** 珍品 stays the best grade, about six of them. 养息诀 is learned by everybody.

**What doesn't change with the hero:** all of it works with every weapon, alone and in a party. In a party everybody can turn a post or strike a flag, and the story speaks to the host.

## 8. Repairs in chapter 1

**Built in version 0.38.0.** A bot that plays the trick now beats the Kiln Master in one to two minutes without remedies and without falling. One that strikes whatever is near still can, but it takes longer and usually falls on the way.

You were right about Aunt Jiu, and I looked at why.

| What is wrong | What I'd do |
| --- | --- |
| **Her mark** is a chopstick 4.5 cm thick and a small red 箸. The seals for danger and for leaders are red too, twelve people stand in a heap, and your blows hit the right one by chance | The mark from section 2: band of ink, ring, outline, everybody else pale. The chopstick stays as the thing she throws |
| **At the brickyard Aunt Jiu isn't there,** yet the same red 箸 appears, and Captain Huo speaks *her* line about "my chopstick in the hat". That is a mistake | Huo gets his own mark and line: he points with his spear and shouts who it is |
| **The Kiln Master takes only 30% of your damage** while the drum beats, **and 12%** while his men sing, as long as he isn't opened. The game says how to open him once, in a line that fades. That is why it cost you two remedies | The beat gets a ring that closes around him, so that you see when to dash. If your blows only scratch him, Huo says so: "Not him! The one who's calling it!" |
| **Willow Bend and the ferry house** can be won by striking everybody | They stay easy. The leader gets the new mark after ten seconds, so that you learn the trick there and not only at the brickyard |
| **The hamlet** has no such problem | Stays |

His health and damage I'd leave as they are at first, and measure again with both bots once the trick can be seen.

## 9. In which order

Each step is playable, goes to the branch `test`, and waits for your word.

1. **The repairs in chapter 1.** They build the mark and the hints that chapter 2 needs anyway
2. **The White Reeds** with M1, M2 and four of its events. *You play it, and we know whether the lands feel different.* **Built in 0.39.0**, with five events: the scarecrow, the fire, hide and seek, the mat yard and the peddler with clean shoes. The buffalo wait until the end, because they need a new body
3. **The Old Camp Valley** with M3, Bean and the finds by region. **Built in 0.40.0**, with five events: the password, the logs, one at a time, thirty paces and the sick tent. The kennel waits, because dogs need a new body
4. **Three Carts** (M4) and the two men named Luo. **Built in 0.42.0**
5. **The Landing** with M5, the crossing and Three Points. **Built in 0.42.0**, without the net wives, who need a new body
6. **M6, M7,** the shoes and the dry well: **built in 0.42.0.** Still open: the rest of the side quests, the cellar, and the chapter in the chapter selection

**If something has to go,** I'd drop the dogs, the buffalo and the net wives first. Each needs a new body, and the chapter stands without them.

## 10. What I need from you

1. **Do the three rules feel right:** reeds that hide, sentries, a river that comes and goes?
2. **M2 without a fight against the people:** is it all right that striking them doesn't solve it?
3. **M7:** may the player save a piece of Old Pole's memory by fighting well? In the first script nothing could be saved.
4. **The script:** anything that still sounds wrong, in either language.
