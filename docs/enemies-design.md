# Enemies: what lives and fights along the river

What the world needs is not more health to cut through but more questions to answer. Every enemy below asks one, and a hero with other styles answers it differently. The world follows [world-design.md](world-design.md): the people are ordinary people of the road, and everything strange comes from water and reflections.

**Built** = model, clips, moves and encounters are in the game. **Idea** = only written down here.

Numbers live in the data: `data/enemies.json` (body, health, temper), `data/styles/foe_*.json` (moves), `data/encounters.json`, `data/dungeons.json` and the `bands` of `data/world.json`.

## 1. People of the road

| Enemy | Lives | Fights | What makes it different | What it tests | |
|---|---|---|---|---|---|
| 刀手 Bladesman | Everywhere | One cut, one step | The first lesson | The dash | Built before |
| 水寇 River Raider | Reeds, landings, bamboo dungeon | Two hooks: drags you close, then rakes twice. Barefoot and quick, leaps after you | Distance is not safe | Archers' and needle styles; a dash through the pull | **Built** |
| 链锤客 Chain Hammer | Cloud Stairs dungeon, quarries | A spiked ball on a chain: ring, falling star, long cast | The ring has a safe middle. Go **in**, not away, and mind the knee | Short weapons and fists; courage | **Built**, elite |
| 开山汉 Mountain Splitter | Cloud Stairs dungeon, later quarries | A huge axe. Whirls through two turns, then is dizzy | Slow, long, cannot be staggered; the opening comes after the crimson whirl | Patience, posture styles, 内劲 against the armour | **Built**, elite |
| 铁扇娘 Lady of the Iron Fan | Bamboo dungeon, later the theatre boats | Fan before the face; whoever strikes then gets the gale. Throws the fan and it comes back | Punishes hammering the attack button | Watching; 外功 against her guard | **Built**, elite |
| 药婆婆 Gourd Granny | Bamboo dungeon, with any band | Pours for whoever is hurt; throws gourds of poison | Who falls first? She keeps away and must be reached | Movement, long weapons, killing one enemy fast | **Built** |
| 纤夫 Boat Hauler | Twin Bridges | Three men on one rope: they run past on both sides of you and trip you with it | One enemy made of three; cutting any of them ends the rope | Leaping, wide cuts | Idea |
| 货郎 False Pedlar | Market, forest road | Looks like a person to talk to. His pack is full of knives | Is a person until you come close at dusk | Attention; the parry | Idea |
| 渔网婆 Net Caster | Lotus Creek, Mirror Sea | Throws a net that slows; a spear follows | Holds you as you hold others | Dash charges, freeing oneself early | Idea |

## 2. Soldiers and sects

| Enemy | Lives | Fights | What makes it different | What it tests | |
|---|---|---|---|---|---|
| 枪客 Spearman | Everywhere | Long thrust | Reach | Stepping aside | Built before |
| 弓手 Archer | Rocks and roofs | One arrow, then three | Has to be reached | 轻功 | Built before |
| 藤牌手 Shield Bearer | Bamboo and cliff dungeons, border posts | Hides behind a painted rattan shield, rams, cuts from behind it | From the front only a fifth gets through. A heavy blow knocks the shield aside for 2.6 s; the back is always open | 强, 身法 styles that pass through, holds only once the shield is down | **Built** |
| 弩手 Crossbowman | Cliff dungeon, watchtowers | A very fast bolt after a long aim; kneels for three | One big shot instead of many: dash when he stops moving | Timing of the perfect dash | **Built** |
| 战鼓手 War Drummer | Cliff dungeon, with soldiers | His drum gives friends 25% more damage and shorter rests until he falls | A target worth crossing the room for | Choosing whom to strike; ground-breaking 强 | **Built** |
| 链锁双卫 Chained Guards | Border fort | Two men with one chain between them. Hurt one and the other grows angry | Best brought down together | Area styles, damage carried over | Idea |
| 阵师 Banner Master | The North | Plants banners; between them friends cannot be broken | The enemy is a place | Moving the fight elsewhere, pulls | Idea |
| 冰河骑 Ice Rider | Frozen river | Rides past, turns, rides past again | Only within reach for a moment | Answers and parries, freezing | Idea |
| 换剑生 Exchange Student | Sword Terrace | Uses one move of each of the five schools | You know the moves already: they are yours | Knowing the guide | Idea |

## 3. Animals

Animals have their own skeletons. They turn with their whole length: the nose is farther ahead than the feet and the flank is long, and one can hit any part of it. They leave hides, not iron. The smith makes five hides and two pieces of bamboo into shoes.

| Animal | Lives | Fights | What makes it different | What it tests | |
|---|---|---|---|---|---|
| 灰狼 Grey Wolf | Forest road, packs in both dungeons | Circles, looks for the back, bites in turns; a howl hurries the pack | Weak alone. The pack passes the turn on | Wide cuts, keeping them in front of you | **Built** |
| 野猪 Wild Boar | Bamboo Sea | Paws the ground, then runs ten metres in a straight line | Runs into a rock or a wall and is dazed | Standing in the right place | **Built** |
| 竹林青蟒 Bamboo Python | Bamboo Sea | Stays where it is, strikes far, sweeps low, spits | Poison goes on biting | Range, short visits, keeping healthy | **Built** |
| 云豹 Leopard | Cloud Stairs dungeon | Runs circles, passes right through you, claws on the way back | Hardly any health; it is never where it was | The perfect dash, quick styles, holds | **Built**, elite |
| 山君 Mountain Tiger | Deep in the Bamboo Sea, bamboo dungeon | Circles out of reach, pounces, throws you back with a roar | The pounce comes from outside of your reach; the opening is where it lands | Reading the wind-up; posture | **Built**, elite |
| 月熊 Moon Bear | Cloud Stairs, and its dungeon | Paws that throw you back; rises and falls on you in crimson | Never staggers; rising means leaving | Posture styles, bleeding, patience | **Built**, elite |
| 雪雕 Snow Eagle | The North | Cannot be reached until it dives | Fights in the air | 轻功 styles, arrows of 内功 | Idea |
| 猿群 Macaques | Bamboo Sea, Cloud Terrace | Throw stones from the bamboo, steal a medicine and flee with it | Wants your bag, not your life | Speed | Idea |
| 水牛 Water Buffalo | Fields by the creek | Peaceful until the drum or a fight comes near; then the whole herd runs | A danger for both sides | Leading enemies into its way | Built (0.44.0, White Reeds) |
| 獒 Mastiff | Border posts | Holds on to your sleeve while its master strikes | Two enemies that act as one | Perfect dash, parry | Built (0.44.0, Old Camp Valley) |

## 4. The strange things of the water

They are quiet and beautiful before they are dangerous. All are water and reflection, nothing else.

| Being | Lives | Fights | What makes it different | What it tests | |
|---|---|---|---|---|---|
| 影中鹭 Heron of the Reflection | Upturned bamboo dungeon | Stands on one leg and waits. Long beak, wings that push you far away; rises out of reach and falls on your shadow | Only the ring on the ground shows where it is | Watching the ground, 外功 against its guard | **Built**, elite |
| 倒影人 The One Below | Still pools | Your own shape, upside down under your feet. It strikes where you stood a moment ago | Keep moving, and it hits its own kind | Movement | Idea |
| 空衣 Empty Robe | Sunken Stage | Clothes whose wearer was drawn out of the water. Blades go through; blows of 内劲 fill it with water until it falls | 外功 hardly counts | 内劲 styles | Idea |
| 镜鲤 Mirror Carp | Mirror Sea | Leaps from one puddle to the next. In the air it can be caught | Only there in the leap | Launchers, air bonus | Idea |
| 雨客 Rain Guest | Any road in the rain | Visible only where the rain does not fall | A gap in the rain walks towards you | Eyes; wide cuts | Idea |
| 借面 Borrowed Face | Sunken Stage | Puts on the shape of the last enemy you felled, with its moves | You choose what it becomes by the order in which you strike | Planning | Idea |
| 无影鹿 Shadowless Deer | Cloud Terrace | Does not fight. Whoever strikes it wakes everything near | The right answer is to put the sword away | Restraint | Idea |

## 5. Good company

- **Shield in front, crossbow behind**: a heavy blow for the one, 轻功 for the other.
- **Drummer and bladesmen**: weak people who are suddenly dangerous.
- **Granny and raiders**: fast ones who are mended while you chase them.
- **Great animals come alone.** A pack that lives nearby comes first, never men.
- In one wave there are at most two archers, two shields, one crossbow, one drum and one granny.

## 6. Which to build next

1. 空衣 Empty Robe and 倒影人 The One Below: the first enemies that only this world can have.
2. 雪雕 Snow Eagle, when the North is built; it can use the heron's skeleton.
3. 换剑生 Exchange Student: no new model or clip is needed.
