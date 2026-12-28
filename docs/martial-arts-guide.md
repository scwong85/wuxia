# Martial arts guide

For planning new styles. Part 1 to 4 list everything that takes part in a fight today. Part 5 says what a new style can do with data alone. Part 6 lists gaps and ideas.

The tables are made from the files in `data/` by a script, as they stood in version 0.17.2. When a number here and a number in `data/` differ, `data/` is right. Stones in weapons, medicine and meals are in `data/craft.json` and in part 4. Chinese names come first, English names after them, and ids in `code`.

**Contents:** [1 How combat works](#1-how-combat-works) · [2 Styles](#2-styles) · [3 内功](#3-内功-inner-arts) · [4 Everything else in a fight](#4-everything-else-in-a-fight) · [5 Design toolbox](#5-design-toolbox) · [6 Gaps and ideas](#6-gaps-and-ideas)

## 1. How combat works

A hero carries two styles and one active 内功. The **style** decides the moves. The **内功** adds one effect to every hit. **Attributes** and **equipment** change the numbers. **顿悟** change the behaviour until the journey ends.

| Button | Keyboard and mouse | Pad | What it does |
| --- | --- | --- | --- |
| 攻 attack | left mouse or J | X | Plays the chain, one blow for each press, or held down. No waiting time. |
| 强 strong attack | right mouse or K | Y | One press plays all its stages. Waits 6 to 8 s. A dash cuts it short. |
| 绝 ultimate | Q or L | LT and RT | One great move. Waits 45 to 55 s. |
| 闪 dash | Space | B | 3.2 m. Safe for the first 0.23 s. Next dash after 0.55 s, or at once after a perfect one. |
| 换 swap | Tab | RB | Changes to the other weapon. The place in the chain is kept. |
| 轻 leap | hold Shift | A | Leaps to roofs, over water, up walls. It is the only thing that uses 真气. |

**Waits.** Each weapon keeps its own waits. Every landed hit takes 0.35 s off 强 and 0.6 s off 绝 of the weapon in hand. Hits closer together than 0.1 s count once.

**Perfect dash and answer.** A blow that lands within 0.18 s after the dash begins does no harm. The attacker stumbles and loses posture, 强 is ready at once, and 绝 comes 4 s sooner. For 1.3 s the next 强 is the **answer**: a special move that jumps at the attacker. Each weapon family adds its own reward (part 4). Attacks painted **crimson** can be dashed and answered too, but the attacker does not stumble. The same holds for an attacker more than 5 m away.

**Posture and break.** Every hit fills the target's posture bar. After 1.6 s without a hit it drains by 16 a second. When it is full the target is 破 (broken) for 2.7 s: it takes 50% more damage and its ward is gone. 攻 from within 2.6 m then becomes the **finisher**, which kills at once. A boss with a phase left goes to its next phase instead.

**外功 and 内劲.** Every blow is partly outer force and partly inner force. The style sets the shares. 外功 grows with 力道 or 身法, by weapon family. 内劲 grows with 内息. What a 内功 adds is always 内劲.

**Enemy wards.** 甲 (armour) takes 30% off 外功 and lets 15% more 内劲 through. 罡 (guard) does the opposite. Mixed blows lie in between. Posture damage is never held off.

**Swap bonus.** The first hit within 1.6 s after a swap does 30% more damage and posture damage.

**真气.** 100 at first. It returns 5 a second, 5 for each blow of 攻 that hits, and 12 for a perfect dash. A leap costs 12, and 4 more for each further leap in a row. No attack costs 真气. The `qi` number of a move only says whether a hit gives some back: 0 does.

**Leaping into a fight.** 攻 on the way up is 回燕 (a cut all around, 2.1 m), on the way down 落鹰 (a heavy blow, 2.2 m). Both are the same for every style.

**Mastery.** A style and a 内功 grow from level 1 to 10 by being used. Levels 4, 7 and 10 need a 突破 (breakthrough): a 秘籍 page, a teacher, or a won trial. Level 10 needs a duel with the school's master, or four pages without a school.

| Level | Tier | What it brings to a style | What it brings to a 内功 |
| --- | --- | --- | --- |
| 1 | 初窥门径 First Glimpse | 攻 of three blows, 强, 绝, the answer | Its rule |
| 4 突破 | 登堂入室 Past the Threshold | 强 after a dash, a wider 绝, first 变招 | First milestone, a third of its passive |
| 7 突破 | 炉火纯青 Pure Flame | A fourth blow, a longer 强, a new 绝, second 变招 | Second milestone, its one choice, two thirds of its passive |
| 10 突破 | 登峰造极 The Summit | The full 强, a stronger answer, 绝 at its height, third 变招 | Third milestone, the whole passive |

Levels also raise numbers: at level 10 a style does 25% more damage and 18% more posture damage than at level 1. Each level of a 内功 between two breakthroughs adds 2% to its effect.

**变招 (variations).** At each 突破 of a style the player picks one of two changes to one part of it. The pick can be changed freely outside a fight. One is usually for duels, the other for crowds.

## 2. Styles

There are 30 styles a hero can learn, five for each weapon. This part is written by `tools/guide.py` from the files in `data/`.

Every style has a **signature**, one small rule of its own that works from the first level, and one 内功 it is in accord with (**相合**): once both have passed their first 突破, the signature does more while that 内功 is active.

| Style | Id | Weapon | Learned | 外功 / 内劲 | Factor | Signature | 相合 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 听雨剑法 Listening to Rain | `tingyu` | 剑 | 青檐阁 | 50 / 50 | ×0.9 | 雨势 Rainfall | 流岚诀: 双雨 Double Rain |
| 裁云剑法 Cloud Shears | `caiyun` | 剑 | 青檐阁 | 50 / 50 | ×1 | 云势 Gathering Clouds | 沉疴诀: 瘴云 Sick Clouds |
| 孤灯剑法 Lone Lamp | `gudeng` | 剑 | found | 40 / 60 | ×1.42 | 守 Keeping Still | 见隙诀: 一念 One Thought |
| 行草剑法 Running Script | `xingcao` | 剑 | found | 30 / 70 | ×1 | 笔画 Strokes | 养息诀: 静写 Quiet Writing |
| 离手剑 Unhanded Sword | `lishou` | 剑 | found | 40 / 60 | ×1.12 | 离手 Unhanded | 归墟诀: 剑冢 Sword Grave |
| 断江刀法 River Cleaver | `duanjiang` | 刀 | 寒汀宫 | 90 / 10 | ×0.62 | 截流 Cut the Stream | 寒潭心法: 冰河 Frozen River |
| 薄冰刀法 Thin Ice | `baobing` | 刀 | 寒汀宫 | 60 / 40 | ×0.8 | 薄冰 Thin Ice | 赤曜诀: 冰火 Ice and Fire |
| 朔风刀法 North Wind | `beishuo` | 刀 | found | 90 / 10 | ×0.78 | 不停 Without Rest | 饮锋诀: 血风 Red Wind |
| 退潮刀法 Ebb Tide | `tuichao` | 刀 | found | 70 / 30 | ×0.8 | 潮 The Tide | 归墟诀: 吞潮 Swallowing Tide |
| 孤注刀法 All on One Cut | `guzhu` | 刀 | found | 80 / 20 | ×0.7 | 孤注 The Stake | 回镜功: 同归 Together |
| 撼岳拳 Mountain Shaker | `hanyue` | 拳脚 | 镇岳门 | 80 / 20 | ×0.78 | 震 The Fourth Blow | 磐岳功: 山鸣 The Mountain Answers |
| 抱石手 Stone Bearer | `baoshi` | 拳脚 | 镇岳门 | 70 / 30 | ×1 | 抱 In Your Arms | 沉疴诀: 掷病 Hurled Sickness |
| 踏浪腿 Wave Treader | `talang` | 拳脚 | found | 60 / 40 | ×1.1 | 浪 Keep Them Up | 流岚诀: 御风 Riding the Wind |
| 问脉手 Pulse Seeker | `wenmai` | 拳脚 | found | 20 / 80 | ×1 | 穴 Three Points | 养息诀: 回春 Spring Returns |
| 扶醉拳 Leaning Drunkard | `fuzui` | 拳脚 | found | 70 / 30 | ×1 | 杯 Cups | 回镜功: 借力 Borrowed Force |
| 破阵枪法 Line Breaker | `pozhen` | 长兵器 | 北朔营 | 80 / 20 | ×1.03 | 阵 In a Row | 赤曜诀: 火阵 Line of Fire |
| 铁闩枪法 Barred Gate | `tieshuan` | 长兵器 | 北朔营 | 80 / 20 | ×1 | 闩 The Bar | 磐岳功: 山门 Mountain Gate |
| 扫叶棍法 Leaf Sweeper | `saoye` | 长兵器 | found | 80 / 20 | ×0.85 | 落叶 Falling Leaves | 回镜功: 风回叶 The Wind Turns |
| 坠星枪法 Falling Star | `zhuixing` | 长兵器 | found | 70 / 30 | ×1 | 坠 Falling | 寒潭心法: 霜坠 Falling Frost |
| 立旗枪法 Standing Banner | `liqi` | 长兵器 | found | 60 / 40 | ×1 | 旗 The Banner | 饮锋诀: 血旗 Red Banner |
| 藏锋匕法 Hidden Edge | `cangfeng` | 短兵器 | 无灯巷 | 80 / 20 | ×1.12 | 背 Behind Them | 归墟诀: 噬影 Swallowed by the Shadow |
| 留影匕法 Left-Behind Shadow | `liuyingbi` | 短兵器 | 无灯巷 | 50 / 50 | ×1 | 影 The Shadow | 流岚诀: 双影 Two Shadows |
| 听松扇法 Listening Pines | `tingsong` | 短兵器 | found | 50 / 50 | ×1.25 | 开合 Open and Shut | 寒潭心法: 雪压松 Snow on the Pines |
| 并蒂刺 Twin Stems | `bingdi` | 短兵器 | found | 80 / 20 | ×1 | 拍 The Beat | 见隙诀: 同心 One Heart |
| 系舟钩 Mooring Hook | `xizhou` | 短兵器 | found | 60 / 40 | ×1 | 系 The Rope | 饮锋诀: 渡血 Ferry of Blood |
| 流萤飞刀 Firefly Knives | `liuying` | 暗器 | found | 60 / 40 | ×1.5 | 回 Caught Knives | 赤曜诀: 流火 Flowing Fire |
| 牵丝针 Thread Needle | `qiansi` | 暗器 | found | 30 / 70 | ×1.6 | 丝 On One Thread | 沉疴诀: 病丝 Sick Thread |
| 归雁弓 Homing Goose Bow | `guiyan` | 暗器 | found | 70 / 30 | ×1.1 | 远 Distance | 见隙诀: 一隙 A Single Gap |
| 落子手 Placed Stones | `luozi` | 暗器 | found | 40 / 60 | ×1.15 | 围 Surrounded | 磐岳功: 镇盘 Weight of the Board |
| 夜雾砂 Night Mist Powder | `yewu` | 暗器 | found | 50 / 50 | ×1.4 | 雾 The Cloud | 养息诀: 吐纳 Breathing the Mist |

- **外功 / 内劲**: how much of each blow is outer and inner force. 甲 holds the outer part off, 罡 the inner part.
- **Factor** (`might`): multiplies all damage and posture damage of the style. It evens the styles out and says nothing about how strong a style is.
- **Damage** and **posture** below are for one enemy touched by every hit at the first level, with the factor. An ordinary enemy has 40 to 74 health and 40 to 64 posture.
- **Free after** is the time until the next attack can start. **Changed** moves are played while the signature asks for them.

### 听雨剑法 Listening to Rain (`tingyu`)

剑 Sword · taught by 青檐阁 Green Eaves Pavilion (first) · grows with agility and breath · 强 every 7 s, 绝 every 45 s

Fast and precise: many small hits and long thrusts.

- **Signature 雨势 Rainfall:** Blows without a pause come quicker and quicker, up to five drops. *Its deed for a 突破 without a teacher: Bring the rain to its fullest 30 times.* (then 120, then 300)
- **相合 with 流岚诀 Drifting Mist: 双雨 Double Rain.** At its fullest, every third blow falls once more on everybody near, and the rain lasts longer.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 起手 Opening | 13 | 6 | arc in front, 2.3 m, 150° | 0.23 s | – |
| 攻 2 | 回锋 Returning Edge | 13 | 6 | arc in front, 2.3 m, 150° | 0.21 s | – |
| 攻 3 | 点水 Touch the Water | 16 | 10 | narrow line, 2.7 m, 0.9 m wide | 0.23 s | – |
| 攻 4 (level 7) | 滴石 Dripping Stone | 22 | 14 | circle of 1.1 m, 1.5 m ahead | 0.29 s | heavy |
| 强 | 疏雨敲竹 Rain on Bamboo | 40 in 3 hits | 23 | narrow line, 2.8 m, 1.1 m wide | 0.38 s | – |
| 强 (level 7) | 骤雨打荷 Rain on Lotus | 67 in 6 hits | 41 | circle of 2.4 m | 0.7 s | last hit heavy, 1.6 m forward |
| 强 (level 10) | 檐前初滴 First Drop from the Eaves | 25 | 22 | circle of 1.1 m, 1.5 m ahead | 0.29 s | heavy |
| 强 after a dash (level 4) | 斜风入帘 Wind through the Curtain | 22 | 9 | narrow line, 3.2 m, 1 m wide | 0.24 s | 2.8 m forward, passes through enemies |
| answer | 听雨还剑 Rain Returns the Sword | 23 | 23 | narrow line, 2.8 m, 1.2 m wide | 0.2 s | heavy |
| answer (level 10) | 听雨还剑 Rain Returns the Sword | 40 | 31 | narrow line, 2.8 m, 1.2 m wide | 0.2 s | heavy, passes through enemies |
| 绝 | 雨歇天青 Clear Sky after Rain | 72 | 50 | arc in front, 5 m, 220° | 0.9 s | heavy |
| 绝 (level 4) | 雨歇天青 Clear Sky after Rain | 79 | 50 | arc in front, 6.5 m, 270° | 0.9 s | heavy |
| 绝 (level 7) | 满城风雨 Storm over the City | 137 in 5 hits | 76 | circle of 10 m | 1.5 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 满城风雨 Storm over the City | 182 in 8 hits | 105 | circle of 10 m | 1.5 s | last hit heavy, small hits do not stop you |
| finisher | 一滴 One Drop | 90 | 0 | narrow line, 3 m, 1.2 m wide | 0.52 s | heavy, 1.8 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **密雨 Dense Rain** (强). After the thrusts of 强, five quick drops drum on the same enemy. | **斜雨 Slanting Rain** (强). 强 becomes a wide curtain of rain: it reaches further, hits all in front and passes on to those beside them. |
| Level 7 | **滴水穿石 Water Wears Stone** (攻). Every blow of 攻 at the same enemy is stronger than the last. | **连雨 Lasting Rain** (攻). The fourth blow of 攻 sweeps all around you. |
| Level 10 | **倾盆 Downpour** (绝). 绝 seeks the strongest enemy. | **满城 All Over Town** (绝). After 绝 the rain follows you for three seconds. |

### 裁云剑法 Cloud Shears (`caiyun`)

剑 Sword · taught by 青檐阁 Green Eaves Pavilion (second) · grows with agility and breath · 强 every 8 s, 绝 every 50 s

Wide, flowing arcs that carry a whole crowd along.

- **Signature 云势 Gathering Clouds:** Everybody whom an arc touches makes the next ones wider and stronger, up to five. *Its deed for a 突破 without a teacher: Gather five clouds 20 times.* (then 80, then 200)
- **相合 with 沉疴诀 Slow Sickness: 瘴云 Sick Clouds.** From three clouds on, every blow passes poison to everybody around its target.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 推云 Push the Clouds | 13 | 8 | arc in front, 2.7 m, 200° | 0.27 s | – |
| 攻 2 | 拂袖 Brush of the Sleeve | 13 | 8 | arc in front, 2.7 m, 200° | 0.27 s | – |
| 攻 3 | 回云 Turning Cloud | 20 | 14 | circle of 2.7 m | 0.39 s | – |
| 攻 4 (level 7) | 余霞 Afterglow | 23 | 17 | arc in front, 3.6 m, 170° | 0.33 s | heavy |
| 强 | 云开半山 Clouds Open | 44 in 2 hits | 38 | arc in front, 3 m, 130° | 0.48 s | last hit heavy |
| 强 (level 7) | 卷云归岫 Clouds Go Home | 49 in 4 hits | 34 | circle of 3.6 m | 0.72 s | last hit heavy, pulls 1.3 m |
| 强 (level 10) | 叠云千重 A Thousand Layers | 68 in 5 hits | 52 | arc in front, 3.1 m, 210° | 0.76 s | last hit heavy, 2.6 m forward |
| 强 after a dash (level 4) | 裁云一线 Cut the Cloud Line | 26 | 18 | arc in front, 3.6 m, 170° | 0.33 s | heavy, 2.2 m forward |
| answer | 送客 See the Guest Out | 22 | 26 | arc in front, 2.9 m, 240° | 0.23 s | heavy |
| answer (level 10) | 送客 See the Guest Out | 33 | 35 | arc in front, 3.6 m, 240° | 0.23 s | heavy |
| 绝 | 云散月明 Clear Moon | 84 in 2 hits | 60 | circle of 5.2 m | 0.98 s | last hit heavy |
| 绝 (level 4) | 云散月明 Clear Moon | 87 in 2 hits | 60 | circle of 6.5 m | 0.98 s | last hit heavy |
| 绝 (level 7) | 云海倾月 Moon over a Sea of Clouds | 109 in 4 hits | 69 | circle of 7.3 m | 1.25 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 云海倾月 Moon over a Sea of Clouds | 130 in 5 hits | 78 | circle of 8.3 m | 1.35 s | last hit heavy, small hits do not stop you |
| finisher | 月落 Moonset | 100 | 0 | arc in front, 3.4 m, 120° | 0.56 s | heavy, 1.8 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **断云 Parted Cloud** (强). 强 cuts the same enemy once more. | **层云 Banked Clouds** (强). 强 is wider and carries the crowd towards you. |
| Level 7 | **云手 Cloud Hands** (answer). The answer holds its target and takes more posture. | **流云 Drifting Cloud** (攻). Blows of 攻 pass on to those beside the target. |
| Level 10 | **坠月 Falling Moon** (绝). 绝 seeks the strongest enemy. | **云海 Sea of Clouds** (绝). After 绝 the clouds go on drawing enemies in. |

### 孤灯剑法 Lone Lamp (`gudeng`)

剑 Sword · found on the road · grows with agility and breath · 强 every 7 s, 绝 every 50 s

Waits, answers a blow, and ends it in a few strokes.

- **Signature 守 Keeping Still:** Standing still for a second makes the next blow far stronger. Guards count. *Its deed for a 突破 without a teacher: Strike 15 times out of full stillness.* (then 60, then 160)
- **相合 with 见隙诀 Seeing the Gap: 一念 One Thought.** Stillness comes sooner, and the blow out of full stillness is 会心 for certain.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 起灯 Raise the Lamp | 21 | 13 | arc in front, 2.4 m, 130° | 0.23 s | – |
| 攻 2 | 落灯 Lower the Lamp | 21 | 13 | arc in front, 2.4 m, 150° | 0.25 s | – |
| 攻 3 | 指月 Point at the Moon | 31 | 20 | narrow line, 2.9 m, 0.9 m wide | 0.28 s | heavy |
| 攻 4 (level 7) | 残焰 Last Embers | 33 | 24 | arc in front, 2.6 m, 140° | 0.2 s | heavy |
| 强 | 挑灯 Trim the Lamp | 3 | 6 | arc in front, 2 m, 120° | 0.52 s | waits for a blow and answers it |
| 强 | 剪烛 Cut the Wick | 74 in 2 hits | 57 | arc in front, 2.5 m, 170° | 0.38 s | last hit heavy |
| 强 (level 7) | 灯花落 Falling Spark | 85 | 54 | circle of 2 m, 0.9 m ahead | 0.8 s | heavy, 3.4 m forward |
| 强 (level 10) | 掩火 Cover the Flame | 54 | 34 | arc in front, 3.7 m, 200° | 0.54 s | heavy, 1.9 m back |
| 强 after a dash (level 4) | 掩火 Cover the Flame | 54 | 34 | arc in front, 3.7 m, 200° | 0.54 s | heavy, 1.9 m back |
| answer | 还灯 Return the Lamp | 48 | 34 | arc in front, 2.6 m, 140° | 0.2 s | heavy |
| answer (level 10) | 还灯 Return the Lamp | 57 | 46 | arc in front, 3.2 m, 140° | 0.2 s | heavy |
| 绝 | 长夜独明 Alone in the Long Night | 176 | 128 | strip, 8.5 × 2.6 m | 1.42 s | heavy, 6.5 m forward, passes through enemies, small hits do not stop you, waits for a blow and answers it |
| 绝 (level 4) | 长夜独明 Alone in the Long Night | 194 | 128 | strip, 8.5 × 3.2 m | 1.42 s | heavy, 6.5 m forward, passes through enemies, small hits do not stop you, waits for a blow and answers it |
| 绝 (level 7) | 万家灯火 Ten Thousand Lamps | 229 in 5 hits | 147 | strip, 8.5 × 5.2 m | 1.96 s | last hit heavy, 6.5 m forward, passes through enemies, small hits do not stop you, waits for a blow and answers it |
| 绝 (level 10) | 万家灯火 Ten Thousand Lamps | 274 in 7 hits | 166 | strip, 8.5 × 6.8 m | 2.17 s | last hit heavy, 6.5 m forward, passes through enemies, small hits do not stop you, waits for a blow and answers it |
| finisher | 人灭 Snuffed Out | 148 | 0 | narrow line, 3 m, 1.4 m wide | 0.58 s | heavy, 1.8 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **一灯 One Lamp** (强). 强 is stronger, most of all against a wounded enemy. | **分灯 Lamp to Lamp** (强). 强 passes on to everybody near the target. |
| Level 7 | **熄灯 Lights Out** (answer). The answer ends a wounded enemy. | **灯影 Lamplight** (answer). The answer strikes all around you. |
| Level 10 | **长夜 Long Night** (绝). 绝 seeks the strongest enemy. | **灯会 Lantern Feast** (绝). After 绝 the ground burns around you. |

### 行草剑法 Running Script (`xingcao`)

剑 Sword · found on the road · grows with agility and breath · 强 every 7 s, 绝 every 50 s

Writes with the sword: a dot, a stroke, a hook. Three of them make a sign.

- **Signature 笔画 Strokes:** 攻 writes a dot, 强 a stroke, a dash a hook. Every three make a sign; one of each is the greatest. *Its deed for a 突破 without a teacher: Write 15 signs with a dot, a stroke and a hook.* (then 60, then 150)
- **相合 with 养息诀 Tended Breath: 静写 Quiet Writing.** The greatest sign draws a breath: health returns, and 强 and 绝 are ready sooner.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 点墨 Dot of Ink | 15 | 8 | arc in front, 2.7 m, 200° | 0.27 s | – |
| 攻 2 | 侧锋 Side of the Brush | 15 | 9 | arc in front, 2.4 m, 150° | 0.25 s | – |
| 攻 3 | 悬针 Hanging Needle | 18 | 11 | narrow line, 2.7 m, 0.9 m wide | 0.23 s | – |
| 攻 4 (level 7) | 收笔 Lift the Brush | 23 | 17 | arc in front, 2.6 m, 140° | 0.2 s | heavy |
| 强 | 起笔 Set the Brush | 32 | 24 | strip, 4.4 × 1.6 m | 0.33 s | heavy |
| 强 (level 7) | 飞白 Flying White | 53 in 2 hits | 40 | arc in front, 2.5 m, 170° | 0.38 s | last hit heavy |
| 强 (level 10) | 连笔 Joined Strokes | 68 in 5 hits | 52 | arc in front, 3.1 m, 210° | 0.76 s | last hit heavy, 2.6 m forward |
| 强 after a dash (level 4) | 带钩 Trailing Hook | 26 | 10 | narrow line, 3.2 m, 1 m wide | 0.24 s | 2.8 m forward, passes through enemies |
| answer | 顿笔 Press Down | 32 | 24 | arc in front, 2.6 m, 140° | 0.2 s | heavy |
| answer (level 10) | 顿笔 Press Down | 39 | 32 | arc in front, 2.9 m, 140° | 0.2 s | heavy |
| 绝 | 一笔书 In One Stroke | 84 in 2 hits | 60 | circle of 5.2 m | 0.98 s | last hit heavy |
| 绝 (level 4) | 一笔书 In One Stroke | 87 in 2 hits | 60 | circle of 6.5 m | 0.98 s | last hit heavy |
| 绝 (level 7) | 永字八法 Eight Strokes of Forever | 109 in 4 hits | 69 | circle of 7.3 m | 1.25 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 永字八法 Eight Strokes of Forever | 130 in 5 hits | 78 | circle of 8.3 m | 1.35 s | last hit heavy, small hits do not stop you |
| finisher | 封笔 Last Stroke | 100 | 0 | arc in front, 3.4 m, 120° | 0.56 s | heavy, 1.8 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **藏头 Hidden Head** (强). 强 strikes the same enemy a second time. | **枯笔 Dry Brush** (强). 强 is wider and passes on to those beside the target. |
| Level 7 | **积墨 Gathered Ink** (攻). Every blow of 攻 at the same enemy is stronger than the last. | **泼墨 Splashed Ink** (攻). Blows of 攻 pass on to those beside the target. |
| Level 10 | **孤篇 Single Page** (绝). 绝 is written for the strongest enemy. | **长卷 Long Scroll** (绝). After 绝 the writing goes on around you. |

### 离手剑 Unhanded Sword (`lishou`)

剑 Sword · found on the road · grows with agility and breath · 强 every 7 s, 绝 every 50 s

Throws the sword and fights on with open hands, then calls it back through the enemies.

- **Signature 离手 Unhanded:** The thrown sword stays where it lands. Dash to it, or call it back through the enemies. *Its deed for a 突破 without a teacher: Call the sword back through two enemies 8 times.* (then 30, then 80)
- **相合 with 归墟诀 Returning Void: 剑冢 Sword Grave.** The standing sword drags enemies towards it.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 问路 Ask the Way | 18 | 8 | arc in front, 2.3 m, 150° | 0.23 s | – |
| 攻 2 | 回身 Turn Back | 18 | 8 | arc in front, 2.3 m, 150° | 0.21 s | – |
| 攻 3 | 送别 Farewell | 22 | 12 | narrow line, 2.7 m, 0.9 m wide | 0.23 s | – |
| 攻 4 (level 7) | 顿足 Stamp | 26 | 18 | circle of 1.1 m, 1.5 m ahead | 0.29 s | heavy |
| 攻, changed | 空掌 Empty Palm | 17 | 11 | narrow line, 1.5 m, 1.2 m wide | 0.17 s | – |
| 攻, changed | 翻掌 Turned Palm | 19 | 13 | narrow line, 1.6 m, 1.2 m wide | 0.18 s | – |
| 攻, changed | 托月 Hold up the Moon | 27 | 22 | narrow line, 1.6 m, 1.5 m wide | 0.24 s | heavy |
| 强 | 脱手 Let Go | 43 | 27 | throw, 1 × 6.5 × 24 × 0.6 × 1 m | 0.2 s | – |
| 强 (level 7) | 空手推门 Open the Door Bare-handed | 25 | 25 | arc in front, 2.3 m, 130° | 0.28 s | heavy |
| 强 (level 10) | 乱叩 Hurried Knocking | 76 in 5 hits | 67 | narrow line, 1.7 m, 1.1 m wide | 0.59 s | last hit heavy |
| 强 after a dash (level 4) | 追剑 Follow the Sword | 31 | 11 | narrow line, 3.2 m, 1 m wide | 0.24 s | 2.8 m forward, passes through enemies |
| answer | 空手夺刃 Take the Blade | 34 | 29 | narrow line, 2.8 m, 1.2 m wide | 0.2 s | heavy |
| answer (level 10) | 空手夺刃 Take the Blade | 41 | 39 | narrow line, 3.1 m, 1.3 m wide | 0.2 s | heavy |
| 强, changed | 归来 Come Back | 29 | 25 | arc in front, 2.6 m, 140° | 0.2 s | heavy |
| 绝 | 十步 Ten Steps | 132 | 101 | strip, 8.5 × 2.6 m | 1.42 s | heavy, 6.5 m forward, passes through enemies, small hits do not stop you |
| 绝 (level 4) | 十步 Ten Steps | 145 | 101 | strip, 8.5 × 3.2 m | 1.42 s | heavy, 6.5 m forward, passes through enemies, small hits do not stop you |
| 绝 (level 7) | 千里不留 A Thousand Miles | 175 in 5 hits | 116 | strip, 8.5 × 5.2 m | 1.96 s | last hit heavy, 6.5 m forward, passes through enemies, small hits do not stop you |
| 绝 (level 10) | 千里不留 A Thousand Miles | 208 in 7 hits | 131 | strip, 8.5 × 6.8 m | 2.17 s | last hit heavy, 6.5 m forward, passes through enemies, small hits do not stop you |
| finisher | 十里 Ten Miles | 112 | 0 | narrow line, 3 m, 1.2 m wide | 0.52 s | heavy, 1.8 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **钉影 Pinned Shadow** (强). The thrown sword holds whoever it hits. | **留锋 Edge Left Behind** (强). 强 leaves a wound that bleeds. |
| Level 7 | **双手 Both Hands** (攻). Every blow of 攻 at the same enemy is stronger than the last. | **空山 Empty Mountain** (攻). Blows of 攻 pass on to those beside the target. |
| Level 10 | **一去 Gone for Good** (绝). 绝 seeks the strongest enemy. | **百回 A Hundred Returns** (绝). After 绝 the sword circles you for three seconds. |

### 断江刀法 River Cleaver (`duanjiang`)

刀 Sabre · taught by 寒汀宫 Cold Isle Palace (first) · grows with force and breath · 强 every 8 s, 绝 every 55 s

Slow, heavy single cuts. Gather, strike once, and watch it land.

- **Signature 截流 Cut the Stream:** A cut into the enemy's own blow is far stronger and breaks more posture. *Its deed for a 突破 without a teacher: Cut into 20 blows.* (then 80, then 200)
- **相合 with 寒潭心法 Cold Pool: 冰河 Frozen River.** Enemies in frost or ice count as well, and cutting them off leaves more frost.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 斜劈 Slanting Chop | 12 | 9 | arc in front, 2.5 m, 130° | 0.33 s | – |
| 攻 2 | 横斩 Level Cut | 12 | 9 | arc in front, 2.7 m, 190° | 0.32 s | – |
| 攻 3 | 回斩 Returning Cut | 17 | 15 | arc in front, 2.7 m, 190° | 0.34 s | heavy |
| 攻 4 (level 7) | 断浪 Broken Wave | 14 | 11 | narrow line, 2.8 m, 1.2 m wide | 0.34 s | heavy |
| 强 | 横舟 Boat Across | 33 | 29 | arc in front, 3.8 m, 220° | 0.64 s | heavy, 1.6 m forward, small hits do not stop you |
| 强 (level 7) | 截流 Stop the Stream | 20 | 32 | narrow line, 2.8 m, 1.2 m wide | 0.34 s | heavy |
| 强 (level 10) | 劈浪 Split the Wave | 30 | 27 | circle of 2.8 m, 1.2 m ahead | 0.62 s | heavy, 3.2 m forward |
| 强 after a dash (level 4) | 逆水 Against the Stream | 24 | 19 | strip, 4.2 × 1.4 m | 0.42 s | heavy, 2.4 m forward |
| answer | 回流 Backflow | 24 | 25 | narrow line, 2.8 m, 1.2 m wide | 0.34 s | heavy |
| answer (level 10) | 回流 Backflow | 35 | 33 | narrow line, 3.5 m, 1.5 m wide | 0.34 s | heavy |
| 绝 | 一刀断江 Sever the River | 74 | 68 | strip, 9.5 × 2.4 m | 1.22 s | heavy, small hits do not stop you |
| 绝 (level 4) | 一刀断江 Sever the River | 82 | 68 | strip, 9.5 × 3 m | 1.22 s | heavy, small hits do not stop you |
| 绝 (level 7) | 大江倒流 The River Turns Back | 97 in 5 hits | 78 | strip, 9.5 × 4.8 m | 1.76 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 大江倒流 The River Turns Back | 115 in 7 hits | 89 | strip, 9.5 × 6.2 m | 1.97 s | last hit heavy, small hits do not stop you |
| finisher | 沉江 Sinking River | 68 | 0 | circle of 2 m, 1.2 m ahead | 0.66 s | heavy, 2.2 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **断流 Severed Stream** (强). 强 takes more posture, and hits a lone enemy harder. | **横江 Across the River** (强). 强 reaches further, and is stronger in a crowd. |
| Level 7 | **沉刀 Sunken Blade** (攻). 攻 takes more posture. | **回澜 Returning Wave** (攻). Blows of 攻 pass on to those beside the target. |
| Level 10 | **定江 Still River** (绝). 绝 seeks the strongest enemy. | **决堤 Broken Dam** (绝). After 绝 the river goes on where it struck. |

### 薄冰刀法 Thin Ice (`baobing`)

刀 Sabre · taught by 寒汀宫 Cold Isle Palace (second) · grows with force and breath · 强 every 7 s, 绝 every 50 s

Light cuts gather ice on the blade. One heavy cut breaks it over everybody in front.

- **Signature 薄冰 Thin Ice:** 攻 gathers ice on the blade, up to six. 强 breaks it over everybody around the target. *Its deed for a 突破 without a teacher: Break six layers of ice at once 12 times.* (then 50, then 130)
- **相合 with 赤曜诀 Crimson Sun: 冰火 Ice and Fire.** The breaking ice scalds: everybody it touches burns as well.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 凝霜 Settling Frost | 13 | 8 | arc in front, 2.3 m, 150° | 0.23 s | – |
| 攻 2 | 薄刃 Thin Edge | 13 | 8 | arc in front, 2.3 m, 150° | 0.23 s | – |
| 攻 3 | 履冰 Walk on Ice | 16 | 11 | arc in front, 3 m, 220° | 0.32 s | heavy |
| 攻 4 (level 7) | 叩冰 Knock on the Ice | 18 | 14 | narrow line, 2.8 m, 1.2 m wide | 0.34 s | heavy |
| 强 | 破冰 Break the Ice | 27 | 24 | arc in front, 3.1 m, 190° | 0.34 s | heavy |
| 强 (level 7) | 碎琼 Broken Jade Snow | 21 | 21 | arc in front, 3 m, 220° | 0.32 s | heavy |
| 强 (level 10) | 坠冰 Falling Ice | 32 | 35 | circle of 2.8 m, 1.2 m ahead | 0.62 s | heavy, 3.2 m forward |
| 强 after a dash (level 4) | 滑刃 Sliding Edge | 42 in 3 hits | 32 | arc in front, 2.6 m, 160° | 0.51 s | last hit heavy, 4 m forward |
| answer | 凝刃 Freezing Edge | 24 | 16 | arc in front, 2.8 m, 200° | 0.2 s | heavy, holds 0.7 s |
| answer (level 10) | 凝刃 Freezing Edge | 29 | 22 | arc in front, 3.1 m, 200° | 0.2 s | heavy, holds 0.7 s |
| 绝 | 千里冰封 A Thousand Miles of Ice | 77 | 88 | circle of 4.6 m, 1 m ahead | 1.22 s | heavy, small hits do not stop you |
| 绝 (level 4) | 千里冰封 A Thousand Miles of Ice | 84 | 88 | circle of 5.5 m, 1 m ahead | 1.22 s | heavy, small hits do not stop you |
| 绝 (level 7) | 冰河倒悬 Hanging River of Ice | 107 in 5 hits | 101 | circle of 6.4 m, 1 m ahead | 1.76 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 冰河倒悬 Hanging River of Ice | 125 in 7 hits | 114 | circle of 7.4 m, 1 m ahead | 1.97 s | last hit heavy, small hits do not stop you |
| finisher | 冰消 The Ice Is Gone | 88 | 0 | circle of 2 m, 1.2 m ahead | 0.66 s | heavy, 2.2 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **厚冰 Thick Ice** (强). 强 strikes one enemy far harder. | **冻土 Frozen Ground** (强). 强 reaches further and leaves frost. |
| Level 7 | **呵气 Breath on the Blade** (攻). Blows of 攻 leave frost. | **春汛 Spring Flood** (攻). Blows of 攻 pass on to those beside the target. |
| Level 10 | **冰棺 Coffin of Ice** (绝). 绝 seeks the strongest enemy. | **不化 Never Melts** (绝). After 绝 the cold stays around you. |

### 朔风刀法 North Wind (`beishuo`)

刀 Sabre · found on the road · grows with force and breath · 强 every 7 s, 绝 every 50 s

Always forward, always turning. Many hits that never let the enemy breathe.

- **Signature 不停 Without Rest:** While you go on hitting, small blows cannot stop you and yours grow stronger. *Its deed for a 突破 without a teacher: Reach the full wind 15 times.* (then 60, then 150)
- **相合 with 饮锋诀 Drinking Edge: 血风 Red Wind.** Every kill brings the full wind at once, and 强 and 绝 sooner.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 迎风 Into the Wind | 13 | 8 | arc in front, 2.3 m, 150° | 0.23 s | – |
| 攻 2 | 逆风 Against the Wind | 13 | 8 | arc in front, 2.3 m, 150° | 0.23 s | – |
| 攻 3 | 回风 Turning Wind | 25 in 2 hits | 20 | circle of 2.3 m, 0.2 m ahead | 0.36 s | last hit heavy |
| 攻 4 (level 7) | 扫雪 Sweep the Snow | 18 | 13 | arc in front, 3 m, 220° | 0.32 s | heavy |
| 强 | 朔风起 North Wind Rises | 44 in 3 hits | 31 | arc in front, 2.6 m, 160° | 0.51 s | last hit heavy, 4 m forward |
| 强 (level 7) | 卷蓬 Tumbleweed | 45 in 4 hits | 28 | circle of 2.6 m | 0.74 s | 4.2 m forward, small hits do not stop you |
| 强 (level 10) | 飞沙 Flying Sand | 47 in 3 hits | 37 | circle of 2.6 m, 0.4 m ahead | 0.62 s | last hit heavy, 3.4 m forward |
| 强 after a dash (level 4) | 折草 Bent Grass | 21 | 20 | arc in front, 3 m, 220° | 0.32 s | heavy, wound |
| answer | 截风 Cut the Wind | 23 | 16 | arc in front, 2.8 m, 200° | 0.2 s | heavy |
| answer (level 10) | 截风 Cut the Wind | 30 | 21 | arc in front, 3.5 m, 200° | 0.2 s | heavy |
| 绝 | 万里雪 Endless Snow | 120 in 7 hits | 76 | circle of 3.4 m, 0.4 m ahead | 1.4 s | last hit heavy, 8 m forward, small hits do not stop you |
| 绝 (level 4) | 万里雪 Endless Snow | 129 in 7 hits | 76 | circle of 4.2 m, 0.4 m ahead | 1.4 s | last hit heavy, 8 m forward, small hits do not stop you |
| 绝 (level 7) | 雪满天山 Snow Fills the Heavens | 157 in 9 hits | 88 | circle of 4.8 m, 0.4 m ahead | 1.67 s | last hit heavy, 8 m forward, small hits do not stop you |
| 绝 (level 10) | 雪满天山 Snow Fills the Heavens | 187 in 10 hits | 99 | circle of 5.4 m, 0.4 m ahead | 1.77 s | last hit heavy, 8 m forward, small hits do not stop you |
| finisher | 封山雪 Snowbound Mountain | 78 | 0 | circle of 2.2 m, 0.8 m ahead | 0.65 s | heavy, 2.6 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **逐风 Chasing Wind** (强). Every hit of 强 at the same enemy is stronger than the last. | **风卷 Whirlwind** (强). 强 is wider and draws enemies in. |
| Level 7 | **不息 Restless** (攻). Every hit of 攻 brings 强 and 绝 back sooner still. | **旋雪 Whirling Snow** (攻). The fourth blow of 攻 turns all around you. |
| Level 10 | **寒锋 Cold Edge** (绝). 绝 seeks the strongest enemy. | **风雪 Snowstorm** (绝). After 绝 the snow follows you and slows whom it touches. |

### 退潮刀法 Ebb Tide (`tuichao`)

刀 Sabre · found on the road · grows with force and breath · 强 every 7 s, 绝 every 50 s

Gives ground with every cut, then comes in like the flood, as far as it has gone out.

- **Signature 潮 The Tide:** Every blow of 攻 goes out with the tide, up to four. 强 floods in, further and harder for each. *Its deed for a 突破 without a teacher: Let a full tide in 12 times.* (then 50, then 130)
- **相合 with 归墟诀 Returning Void: 吞潮 Swallowing Tide.** 攻 drags enemies after you, and every hit of the flood returns 真气 and brings your arts back sooner.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 退步 Step Back | 15 | 8 | arc in front, 2.6 m, 150° | 0.23 s | 0.5 m back |
| 攻 2 | 回潮 Returning Water | 15 | 8 | arc in front, 2.6 m, 150° | 0.23 s | 0.5 m back |
| 攻 3 | 拖沙 Dragging Sand | 19 | 14 | arc in front, 3 m, 220° | 0.32 s | heavy, 0.6 m back |
| 攻 4 (level 7) | 搁浅 Run Aground | 18 | 14 | narrow line, 2.8 m, 1.2 m wide | 0.34 s | heavy |
| 强 | 涨潮 Rising Tide | 30 | 24 | strip, 4.2 × 1.4 m | 0.42 s | heavy, 2 m forward |
| 强 (level 7) | 逐浪回头 Rolling Back | 46 in 4 hits | 29 | circle of 2.6 m | 0.74 s | 2 m forward, small hits do not stop you |
| 强 (level 10) | 拍岸 Break on the Shore | 34 | 35 | circle of 2.8 m, 1.2 m ahead | 0.62 s | heavy, 3.2 m forward |
| 强 after a dash (level 4) | 回头 Look Back | 29 in 2 hits | 22 | circle of 2.3 m, 0.2 m ahead | 0.36 s | last hit heavy |
| answer | 逆潮 Against the Tide | 30 | 32 | narrow line, 2.8 m, 1.2 m wide | 0.34 s | heavy |
| answer (level 10) | 逆潮 Against the Tide | 37 | 43 | narrow line, 3.1 m, 1.3 m wide | 0.34 s | heavy |
| 绝 | 千里潮 Tide of a Thousand Miles | 91 | 88 | strip, 9 × 3.4 m | 1.22 s | heavy, small hits do not stop you |
| 绝 (level 4) | 千里潮 Tide of a Thousand Miles | 100 | 88 | strip, 10.8 × 4.1 m | 1.22 s | heavy, small hits do not stop you |
| 绝 (level 7) | 海立千寻 The Sea Stands Up | 120 in 5 hits | 101 | strip, 12.6 × 4.8 m | 1.76 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 海立千寻 The Sea Stands Up | 143 in 7 hits | 114 | strip, 14.4 × 5.4 m | 1.97 s | last hit heavy, small hits do not stop you |
| finisher | 潮尽 The Tide Is Out | 88 | 0 | circle of 2 m, 1.2 m ahead | 0.66 s | heavy, 2.2 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **暗流 Undertow** (强). 强 carries the crowd towards you. | **连潮 Wave on Wave** (强). 强 strikes once more on its way back. |
| Level 7 | **浅滩 Shallows** (攻). Blows of 攻 reach further. | **漩涡 Whirlpool** (攻). Blows of 攻 drag the target after you. |
| Level 10 | **没顶 Over the Head** (绝). 绝 seeks the strongest enemy. | **夜潮 Night Tide** (绝). After 绝 the water goes on rising around you. |

### 孤注刀法 All on One Cut (`guzhu`)

刀 Sabre · found on the road · grows with force and breath · 强 every 7 s, 绝 every 50 s

强 costs health, and the less you have left, the more it does.

- **Signature 孤注 The Stake:** 强 costs 8% of your health. It is stronger, and more so the less health is left. A kill or a broken posture wins 6% back. *Its deed for a 突破 without a teacher: Win your stake back 10 times.* (then 40, then 110)
- **相合 with 回镜功 Returning Mirror: 同归 Together.** What you pay strikes everybody near as well.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 敞怀 Open Guard | 14 | 10 | arc in front, 2.5 m, 130° | 0.33 s | – |
| 攻 2 | 不顾 Heedless | 14 | 10 | arc in front, 2.7 m, 190° | 0.32 s | – |
| 攻 3 | 掷骰 Throw the Dice | 20 | 17 | arc in front, 2.7 m, 190° | 0.34 s | heavy |
| 攻 4 (level 7) | 加注 Raise the Stake | 16 | 12 | narrow line, 2.8 m, 1.2 m wide | 0.34 s | heavy |
| 强 | 孤注 All In | 36 | 32 | arc in front, 3.8 m, 220° | 0.52 s | heavy, 1.6 m forward, small hits do not stop you |
| 强 (level 7) | 再押 Once More | 28 | 31 | circle of 2.8 m, 1.2 m ahead | 0.62 s | heavy, 3.2 m forward |
| 强 (level 10) | 倾囊 Empty the Purse | 28 | 21 | strip, 4.2 × 1.4 m | 0.42 s | heavy, 2.4 m forward |
| 强 after a dash (level 4) | 赴火 Into the Fire | 41 in 3 hits | 28 | arc in front, 2.6 m, 160° | 0.51 s | last hit heavy, 4 m forward |
| answer | 以伤换伤 Wound for Wound | 31 | 28 | narrow line, 2.8 m, 1.2 m wide | 0.34 s | heavy |
| answer (level 10) | 以伤换伤 Wound for Wound | 38 | 38 | narrow line, 3.1 m, 1.3 m wide | 0.34 s | heavy |
| 绝 | 沉舟 Sink the Boats | 84 | 77 | arc in front, 5.2 m, 240° | 1.22 s | heavy, small hits do not stop you |
| 绝 (level 4) | 沉舟 Sink the Boats | 92 | 77 | arc in front, 6.2 m, 240° | 1.22 s | heavy, small hits do not stop you |
| 绝 (level 7) | 破釜沉舟 No Way Back | 109 in 5 hits | 89 | arc in front, 7.3 m, 240° | 1.76 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 破釜沉舟 No Way Back | 130 in 7 hits | 100 | arc in front, 8.3 m, 240° | 1.97 s | last hit heavy, small hits do not stop you |
| finisher | 通杀 Take All | 77 | 0 | circle of 2 m, 1.2 m ahead | 0.66 s | heavy, 2.2 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **死地 Dead Ground** (强). 强 does far more to one enemy alone. | **满盘 The Whole Table** (强). 强 passes on to those beside the target. |
| Level 7 | **快手 Quick Hand** (攻). Blows of 攻 bring 强 and 绝 back sooner. | **狠手 Hard Hand** (攻). Blows of 攻 do more to those who are nearly beaten. |
| Level 10 | **见底 Bottom of the Purse** (绝). 绝 does far more to those who are nearly beaten. | **余生 The Rest of a Life** (绝). After 绝 the blade keeps swinging around you. |

### 撼岳拳 Mountain Shaker (`hanyue`)

拳脚 Fists · taught by 镇岳门 Mountain Gate (first) · grows with force and breath · 强 every 7 s, 绝 every 50 s

Close and heavy. Breaks posture.

- **Signature 震 The Fourth Blow:** Every fourth blow at the same enemy shakes its stance, and the ground under everybody near. *Its deed for a 突破 without a teacher: Land 30 fourth blows.* (then 120, then 300)
- **相合 with 磐岳功 Bedrock: 山鸣 The Mountain Answers.** The fourth blow throws everybody around the target off their feet.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 探手 Reaching Hand | 9 | 7 | narrow line, 1.5 m, 1.2 m wide | 0.17 s | – |
| 攻 2 | 沉拳 Heavy Fist | 12 | 9 | narrow line, 1.6 m, 1.2 m wide | 0.18 s | – |
| 攻 3 | 掀山 Lift the Mountain | 17 | 16 | narrow line, 1.6 m, 1.5 m wide | 0.24 s | heavy |
| 攻 4 (level 7) | 叩岳 Knock on the Peak | 18 | 13 | arc in front, 2.3 m, 130° | 0.28 s | heavy |
| 强 | 开山门 Open the Mountain Gate | 20 | 23 | arc in front, 2.3 m, 130° | 0.28 s | heavy |
| 强 (level 7) | 崩石 Breaking Stone | 27 | 31 | circle of 2.1 m, 0.9 m ahead | 0.38 s | heavy |
| 强 (level 10) | 连岳 Linked Peaks | 53 in 5 hits | 47 | narrow line, 1.7 m, 1.1 m wide | 0.59 s | last hit heavy |
| 强 after a dash (level 4) | 撞钟 Ram the Bell | 22 | 25 | narrow line, 1.5 m, 1.5 m wide | 0.28 s | heavy, 2.6 m forward |
| answer | 顺水推山 Push the Mountain | 16 | 23 | narrow line, 1.9 m, 1.6 m wide | 0.2 s | heavy |
| answer (level 10) | 顺水推山 Push the Mountain | 23 | 32 | narrow line, 2.4 m, 2 m wide | 0.2 s | heavy |
| 绝 | 山河倾 Falling Mountain | 66 | 62 | circle of 4.6 m, 0.6 m ahead | 0.9 s | heavy, 1.6 m forward |
| 绝 (level 4) | 山河倾 Falling Mountain | 72 | 62 | circle of 5.8 m, 0.6 m ahead | 0.9 s | heavy, 1.6 m forward |
| 绝 (level 7) | 五岳齐崩 Five Peaks Fall | 85 in 5 hits | 72 | circle of 6.4 m, 0.6 m ahead | 1.44 s | last hit heavy, 1.6 m forward, small hits do not stop you |
| 绝 (level 10) | 五岳齐崩 Five Peaks Fall | 102 in 7 hits | 81 | circle of 7.4 m, 0.6 m ahead | 1.65 s | last hit heavy, 1.6 m forward, small hits do not stop you |
| finisher | 定岳 Settle the Peak | 78 | 0 | narrow line, 1.8 m, 1.8 m wide | 0.54 s | heavy, 1.6 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **寸劲 One-Inch Force** (强). 强 takes much more posture. | **震山 Shaken Mountain** (强). 强 shakes everybody near the target. |
| Level 7 | **叠劲 Layered Force** (攻). Every blow of 攻 at the same enemy is stronger than the last. | **推山 Push the Mountain** (answer). The answer throws the whole crowd back. |
| Level 10 | **崩岳 Falling Peak** (绝). 绝 seeks the strongest enemy. | **余震 Aftershock** (绝). After 绝 the ground goes on shaking there. |

### 抱石手 Stone Bearer (`baoshi`)

拳脚 Fists · taught by 镇岳门 Mountain Gate (second) · grows with force and breath · 强 every 7 s, 绝 every 50 s

Seizes an enemy, hides behind them, and hurls them into the others.

- **Signature 抱 In Your Arms:** 强 seizes an enemy, who takes part of the blows for you. 强 again hurls it into the others. Great ones lose their stance instead. *Its deed for a 突破 without a teacher: Hurl an enemy into two others 8 times.* (then 30, then 80)
- **相合 with 沉疴诀 Slow Sickness: 掷病 Hurled Sickness.** Whoever is hurled carries poison into everybody they hit.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 推磨 Turn the Mill | 16 | 12 | narrow line, 1.6 m, 1.2 m wide | 0.18 s | – |
| 攻 2 | 抵门 Lean on the Door | 15 | 9 | narrow line, 1.5 m, 1.2 m wide | 0.17 s | – |
| 攻 3 | 靠山 Shoulder | 23 | 20 | narrow line, 1.6 m, 1.5 m wide | 0.24 s | heavy |
| 攻 4 (level 7) | 夯土 Ram the Earth | 23 | 17 | arc in front, 2.3 m, 130° | 0.28 s | heavy |
| 强 | 抱石 Seize the Stone | 18 | 20 | narrow line, 2.4 m, 1.6 m wide | 0.28 s | 1.8 m forward, holds 2.4 s |
| 强 (level 7) | 撞门 Through the Gate | 28 | 32 | narrow line, 1.5 m, 1.5 m wide | 0.28 s | heavy, 2.6 m forward |
| 强 (level 10) | 落磐 Drop the Rock | 34 | 40 | circle of 2.1 m, 0.9 m ahead | 0.38 s | heavy |
| 强 after a dash (level 4) | 肩山 Mountain on the Shoulder | 30 | 32 | narrow line, 1.5 m, 1.5 m wide | 0.28 s | heavy, 4 m forward |
| answer | 借力 Borrowed Strength | 28 | 30 | narrow line, 1.9 m, 1.6 m wide | 0.2 s | heavy |
| answer (level 10) | 借力 Borrowed Strength | 34 | 40 | narrow line, 2.1 m, 1.8 m wide | 0.2 s | heavy |
| 强, changed | 投石 Thrown Stone | 46 | 36 | narrow line, 2.8 m, 1.8 m wide | 0.24 s | heavy |
| 绝 | 移山 Move the Mountain | 88 | 80 | circle of 4.6 m, 0.6 m ahead | 0.9 s | heavy, 1.6 m forward |
| 绝 (level 4) | 移山 Move the Mountain | 97 | 80 | circle of 5.8 m, 0.6 m ahead | 0.9 s | heavy, 1.6 m forward |
| 绝 (level 7) | 担山赶月 Carry Mountains, Chase the Moon | 113 in 5 hits | 92 | circle of 6.4 m, 0.6 m ahead | 1.44 s | last hit heavy, 1.6 m forward, small hits do not stop you |
| 绝 (level 10) | 担山赶月 Carry Mountains, Chase the Moon | 135 in 7 hits | 104 | circle of 7.4 m, 0.6 m ahead | 1.65 s | last hit heavy, 1.6 m forward, small hits do not stop you |
| finisher | 立碑 Raise the Stele | 100 | 0 | narrow line, 1.8 m, 1.8 m wide | 0.54 s | heavy, 1.6 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **举鼎 Lift the Cauldron** (强). 强 breaks far more posture. | **连珠 String of Stones** (强). 强 passes on to those beside the target. |
| Level 7 | **千斤 A Thousand Pounds** (攻). Every blow of 攻 at the same enemy is stronger than the last. | **推山门 Push the Mountain Gate** (攻). Blows of 攻 throw enemies far back. |
| Level 10 | **镇石 Weighing Stone** (绝). 绝 seeks the strongest enemy. | **滚石 Rolling Stones** (绝). After 绝 stones go on rolling around you. |

### 踏浪腿 Wave Treader (`talang`)

拳脚 Fists · found on the road · grows with force and breath · 强 every 7 s, 绝 every 50 s

Kicks that throw enemies into the air and keep them there.

- **Signature 浪 Keep Them Up:** Every hit at somebody in the air keeps them there, and the next is stronger, up to six. *Its deed for a 突破 without a teacher: Hit somebody in the air six times in a row, 6 times.* (then 25, then 70)
- **相合 with 流岚诀 Drifting Mist: 御风 Riding the Wind.** Hits in the air return 真气 and bring 强 and 绝 back sooner.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 踢水 Kick the Water | 15 | 10 | narrow line, 2 m, 1 m wide | 0.17 s | – |
| 攻 2 | 分流 Part the Stream | 16 | 10 | narrow line, 2.1 m, 1 m wide | 0.18 s | – |
| 攻 3 | 旋涡 Whirlpool | 24 | 18 | arc in front, 2.2 m, 220° | 0.28 s | heavy |
| 攻 4 (level 7) | 回涌 Rising Swell | 25 | 19 | circle of 2.6 m | 0.43 s | heavy |
| 强 | 点水 Touch the Water | 22 | 18 | arc in front, 2.2 m, 120° | 0.28 s | holds 1.1 s |
| 强 (level 7) | 千层浪 A Thousand Waves | 99 in 7 hits | 66 | strip, 2.5 × 1.3 m | 0.78 s | last hit heavy, more in the air |
| 强 (level 10) | 逐波 Chase the Wave | 70 in 3 hits | 46 | strip, 2.4 × 1.2 m | 0.5 s | last hit heavy, 4.4 m forward, more in the air |
| 强 after a dash (level 4) | 回澜 Turning Tide | 26 | 37 | circle of 2.6 m | 0.43 s | heavy |
| answer | 卸浪 Shed the Wave | 26 | 24 | arc in front, 2.4 m, 220° | 0.21 s | heavy |
| answer (level 10) | 卸浪 Shed the Wave | 40 | 33 | arc in front, 3 m, 220° | 0.21 s | heavy |
| 绝 | 踏浪登天 Walk the Wave to Heaven | 145 in 5 hits | 110 | circle of 3 m, 0.6 m ahead | 1.2 s | last hit heavy, 1.6 m forward, more in the air, holds 0.7 s |
| 绝 (level 4) | 踏浪登天 Walk the Wave to Heaven | 153 in 5 hits | 110 | circle of 3.8 m, 0.6 m ahead | 1.2 s | last hit heavy, 1.6 m forward, more in the air, holds 0.7 s |
| 绝 (level 7) | 沧海横流 The Sea Overflows | 189 in 7 hits | 127 | circle of 4.2 m, 0.6 m ahead | 1.47 s | last hit heavy, 1.6 m forward, small hits do not stop you, more in the air, holds 0.7 s |
| 绝 (level 10) | 沧海横流 The Sea Overflows | 225 in 8 hits | 143 | circle of 4.8 m, 0.6 m ahead | 1.57 s | last hit heavy, 1.6 m forward, small hits do not stop you, more in the air, holds 0.7 s |
| finisher | 沉波 Sinking Wave | 110 | 0 | circle of 2 m, 0.8 m ahead | 0.54 s | heavy, 1.6 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **逐浪 Chasing Waves** (强). 强 kicks the same enemy twice more. | **叠浪 Wave on Wave** (强). 强 reaches further, and is stronger in a crowd. |
| Level 7 | **踏燕 Treading Swallows** (攻). 攻 is stronger, most of all against a lone enemy. | **涌潮 Rising Tide** (攻). The last blow of 攻 reaches much further. |
| Level 10 | **沉海 Sunk in the Sea** (绝). 绝 seeks the strongest enemy. | **潮生 The Tide Comes In** (绝). After 绝 the tide follows you for three seconds. |

### 问脉手 Pulse Seeker (`wenmai`)

拳脚 Fists · found on the road · grows with force and breath · 强 every 7 s, 绝 every 50 s

Closes three points on an enemy, one with 攻, one after a dash, one into their blow. Then one palm counts for all.

- **Signature 穴 Three Points:** 攻, a blow right after a dash, and a blow into the enemy's own each close a point. With all three, 强 is devastating. *Its deed for a 突破 without a teacher: Close all three points 12 times.* (then 50, then 130)
- **相合 with 养息诀 Tended Breath: 回春 Spring Returns.** With all three points closed, 强 returns health and 真气 to you.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 问寸 First Touch | 14 | 8 | narrow line, 2.2 m, 0.9 m wide | 0.23 s | – |
| 攻 2 | 问关 Second Touch | 14 | 9 | narrow line, 1.5 m, 1.2 m wide | 0.17 s | – |
| 攻 3 | 问尺 Third Touch | 18 | 12 | narrow line, 1.6 m, 1.2 m wide | 0.18 s | – |
| 攻 4 (level 7) | 合脉 Pulses Meet | 22 | 14 | arc in front, 2.2 m, 170° | 0.17 s | heavy |
| 强 | 问脉 Seek the Pulse | 30 | 30 | arc in front, 2.3 m, 130° | 0.28 s | heavy |
| 强 (level 7) | 封穴 Close the Point | 20 | 20 | narrow line, 2.6 m, 1 m wide | 0.24 s | 2.2 m forward, holds 0.9 s |
| 强 (level 10) | 连点 Row of Points | 68 in 5 hits | 60 | narrow line, 1.7 m, 1.1 m wide | 0.59 s | last hit heavy |
| 强 after a dash (level 4) | 绕身 Around the Body | 28 | 18 | narrow line, 2 m, 1.4 m wide | 0.36 s | heavy, 3.4 m forward, passes through enemies, turns round behind them |
| answer | 截脉 Cut the Pulse | 32 | 24 | arc in front, 2.2 m, 170° | 0.17 s | heavy, holds 0.9 s |
| answer (level 10) | 截脉 Cut the Pulse | 39 | 32 | arc in front, 2.5 m, 170° | 0.17 s | heavy, holds 0.9 s |
| 绝 | 百脉俱寂 Every Pulse Silent | 84 | 80 | circle of 4.8 m, 0.4 m ahead | 0.9 s | heavy, 1.6 m forward, holds 0.9 s |
| 绝 (level 4) | 百脉俱寂 Every Pulse Silent | 92 | 80 | circle of 5.8 m, 0.4 m ahead | 0.9 s | heavy, 1.6 m forward, holds 0.9 s |
| 绝 (level 7) | 一掌太虚 Palm of the Great Void | 110 in 5 hits | 92 | circle of 6.7 m, 0.4 m ahead | 1.44 s | last hit heavy, 1.6 m forward, small hits do not stop you, holds 0.9 s |
| 绝 (level 10) | 一掌太虚 Palm of the Great Void | 130 in 7 hits | 104 | circle of 7.7 m, 0.4 m ahead | 1.65 s | last hit heavy, 1.6 m forward, small hits do not stop you, holds 0.9 s |
| finisher | 归寂 Return to Silence | 100 | 0 | narrow line, 1.8 m, 1.8 m wide | 0.54 s | heavy, 1.6 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **点死 Dead Point** (强). 强 strikes the same enemy a second time. | **通脉 Open Pulse** (强). Every hit of 强 brings your arts back sooner. |
| Level 7 | **寸进 Inch by Inch** (攻). Every blow of 攻 at the same enemy is stronger than the last. | **游走 Wandering Hands** (攻). Blows of 攻 bring 强 and 绝 back sooner. |
| Level 10 | **独脉 One Pulse** (绝). 绝 seeks the strongest enemy. | **余韵 After-Sound** (绝). After 绝 the stillness follows you. |

### 扶醉拳 Leaning Drunkard (`fuzui`)

拳脚 Fists · found on the road · grows with force and breath · 强 every 7 s, 绝 every 50 s

Every dash is a cup. A cup makes the blows harder and lets a small blow slip past.

- **Signature 杯 Cups:** A dash is a cup, up to three. Cups make you stronger, and each lets one small blow slip past. *Its deed for a 突破 without a teacher: Let 12 blows slip past.* (then 50, then 130)
- **相合 with 回镜功 Returning Mirror: 借力 Borrowed Force.** Whoever you slip past is struck by their own force.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 举杯 Raise the Cup | 19 | 12 | arc in front, 2.2 m, 220° | 0.28 s | – |
| 攻 2 | 让席 Offer the Seat | 17 | 12 | narrow line, 1.6 m, 1.2 m wide | 0.18 s | – |
| 攻 3 | 推盏 Push the Bowl Away | 22 | 20 | narrow line, 1.6 m, 1.5 m wide | 0.24 s | heavy |
| 攻 4 (level 7) | 扫案 Sweep the Table | 23 | 17 | circle of 2.6 m | 0.43 s | heavy |
| 强 | 醉倒 Fall Over | 38 | 40 | circle of 2.1 m, 0.9 m ahead | 0.38 s | heavy, 1.8 m forward |
| 强 (level 7) | 卧榻 Lie Down | 26 | 34 | circle of 2.6 m | 0.43 s | heavy |
| 强 (level 10) | 酒令 Drinking Game | 68 in 5 hits | 60 | narrow line, 1.7 m, 1.1 m wide | 0.59 s | last hit heavy |
| 强 after a dash (level 4) | 踉跄 Stumble | 60 in 3 hits | 42 | strip, 2.4 × 1.2 m | 0.5 s | last hit heavy, 4.4 m forward |
| answer | 借酒 Blame the Wine | 30 | 22 | arc in front, 2.4 m, 220° | 0.21 s | heavy |
| answer (level 10) | 借酒 Blame the Wine | 37 | 30 | arc in front, 2.7 m, 220° | 0.21 s | heavy |
| 绝 | 长醉 Long Drunk | 154 in 7 hits | 98 | circle of 3.4 m, 0.4 m ahead | 1.4 s | last hit heavy, 8 m forward, small hits do not stop you |
| 绝 (level 4) | 长醉 Long Drunk | 165 in 7 hits | 98 | circle of 4.2 m, 0.4 m ahead | 1.4 s | last hit heavy, 8 m forward, small hits do not stop you |
| 绝 (level 7) | 玉山倾倒 The Jade Mountain Falls | 201 in 9 hits | 113 | circle of 4.8 m, 0.4 m ahead | 1.67 s | last hit heavy, 8 m forward, small hits do not stop you |
| 绝 (level 10) | 玉山倾倒 The Jade Mountain Falls | 239 in 10 hits | 127 | circle of 5.4 m, 0.4 m ahead | 1.77 s | last hit heavy, 8 m forward, small hits do not stop you |
| finisher | 大醉 Dead Drunk | 100 | 0 | narrow line, 1.8 m, 1.8 m wide | 0.54 s | heavy, 1.6 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **千杯 A Thousand Cups** (强). 强 is stronger among a crowd. | **独酌 Drinking Alone** (强). 强 does far more to one enemy alone. |
| Level 7 | **酒力 Strength of Wine** (攻). Blows of 攻 break more posture. | **乱步 Wild Steps** (攻). Blows of 攻 pass on to those beside the target. |
| Level 10 | **不醒 Never Sober** (绝). 绝 seeks the strongest enemy. | **余香 Lingering Scent** (绝). After 绝 you go on swaying through the crowd. |

### 破阵枪法 Line Breaker (`pozhen`)

长兵器 Long weapon · taught by 北朔营 Northern Camp (first) · grows with force and breath · 强 every 8 s, 绝 every 50 s

Long thrusts that pierce a whole line, and sweeps that keep the crowd away.

- **Signature 阵 In a Row:** Each further enemy on one thrust is hit harder than the one before. *Its deed for a 突破 without a teacher: Pierce three enemies at once 10 times.* (then 40, then 110)
- **相合 with 赤曜诀 Crimson Sun: 火阵 Line of Fire.** Rows and heavy thrusts burst into flame behind the target.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 直刺 Straight Thrust | 16 | 9 | strip, 3.7 × 1.3 m | 0.23 s | – |
| 攻 2 | 连刺 Twin Thrust | 21 in 2 hits | 12 | strip, 3.7 × 1.3 m | 0.31 s | – |
| 攻 3 | 横扫 Wide Sweep | 23 | 18 | arc in front, 3.4 m, 190° | 0.31 s | heavy |
| 攻 4 (level 7) | 压阵 Hold the Rear | 24 | 18 | strip, 3.8 × 1.6 m | 0.33 s | heavy |
| 强 | 出阵 Sally Out | 29 | 19 | strip, 5 × 1.8 m | 0.3 s | heavy, 3.4 m forward |
| 强 (level 7) | 挑旗 Lift the Banner | 29 | 35 | strip, 3.2 × 1.6 m | 0.33 s | heavy, holds 0.7 s |
| 强 (level 10) | 连营 Camp after Camp | 83 in 7 hits | 62 | strip, 4 × 1.7 m | 0.83 s | last hit heavy, 1.8 m forward |
| 强 after a dash (level 4) | 拒马 Hold the Line | 33 in 2 hits | 29 | circle of 3.4 m | 0.52 s | heavy, small hits do not stop you |
| answer | 推门 Push the Door | 14 | 21 | arc in front, 3.8 m, 200° | 0.25 s | heavy |
| answer (level 10) | 推门 Push the Door | 22 | 28 | arc in front, 4.8 m, 200° | 0.25 s | heavy |
| 绝 | 破阵 Break the Line | 115 in 3 hits | 91 | strip, 3.4 × 2.2 m | 1 s | heavy, 8 m forward, passes through enemies, small hits do not stop you |
| 绝 (level 4) | 破阵 Break the Line | 122 in 3 hits | 91 | strip, 4.2 × 2.8 m | 1 s | heavy, 8 m forward, passes through enemies, small hits do not stop you |
| 绝 (level 7) | 千军辟易 An Army Gives Way | 150 in 5 hits | 104 | strip, 4.8 × 4.4 m | 1.27 s | heavy, 8 m forward, passes through enemies, small hits do not stop you |
| 绝 (level 10) | 千军辟易 An Army Gives Way | 179 in 6 hits | 118 | strip, 5.4 × 5.7 m | 1.38 s | heavy, 8 m forward, passes through enemies, small hits do not stop you |
| finisher | 插旗 Plant the Banner | 103 | 0 | strip, 4 × 1 m | 0.54 s | heavy, 2 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **穿云 Through the Clouds** (强). 强 is stronger, most of all against a lone enemy. | **横扫 Broad Sweep** (强). 强 passes on to those beside the target. |
| Level 7 | **点将 Name the General** (攻). Every blow of 攻 at the same enemy is stronger than the last. | **拒马 Barricade** (answer). The answer sweeps all around and throws enemies back. |
| Level 10 | **擒王 Take the King** (绝). 绝 seeks the strongest enemy. | **鼓阵 War Drums** (绝). After 绝 the drums go on around you. |

### 铁闩枪法 Barred Gate (`tieshuan`)

长兵器 Long weapon · taught by 北朔营 Northern Camp (second) · grows with force and breath · 强 every 8 s, 绝 every 50 s

强 bars the way in front of you: whoever runs into it is stopped.

- **Signature 闩 The Bar:** For three seconds 强 bars the way in front of you: whoever moves or strikes there is thrown back, and you lose less. *Its deed for a 突破 without a teacher: Throw 15 attackers back at the gate.* (then 60, then 150)
- **相合 with 磐岳功 Bedrock: 山门 Mountain Gate.** The gate stands longer, nothing moves you behind it, and it shakes everybody near whom it stops.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 探门 Try the Gate | 16 | 9 | strip, 3.7 × 1.3 m | 0.23 s | – |
| 攻 2 | 守门 Hold the Gate | 17 | 9 | strip, 3.7 × 1.3 m | 0.23 s | – |
| 攻 3 | 关门 Shut the Gate | 22 | 17 | arc in front, 3.4 m, 190° | 0.31 s | heavy |
| 攻 4 (level 7) | 顶门 Prop the Door | 23 | 17 | strip, 3.8 × 1.6 m | 0.33 s | heavy |
| 强 | 落闩 Drop the Bar | 38 in 2 hits | 28 | circle of 3.4 m | 0.52 s | heavy, small hits do not stop you |
| 强 (level 7) | 挑帘 Lift the Curtain | 28 | 34 | strip, 3.2 × 1.6 m | 0.33 s | heavy, holds 0.6 s |
| 强 (level 10) | 乱枪 Many Spears | 80 in 7 hits | 60 | strip, 4 × 1.7 m | 0.83 s | last hit heavy, 1.8 m forward |
| 强 after a dash (level 4) | 退守 Fall Back | 28 | 24 | arc in front, 3.4 m, 190° | 0.31 s | heavy, 2.2 m back |
| answer | 推闩 Push the Bar | 20 | 26 | arc in front, 3.8 m, 200° | 0.25 s | heavy |
| answer (level 10) | 推闩 Push the Bar | 24 | 35 | arc in front, 4.3 m, 200° | 0.25 s | heavy |
| 绝 | 万夫莫开 Not for Ten Thousand | 131 in 6 hits | 116 | circle of 5.2 m | 1.62 s | last hit heavy, small hits do not stop you |
| 绝 (level 4) | 万夫莫开 Not for Ten Thousand | 141 in 6 hits | 116 | circle of 6.6 m | 1.62 s | last hit heavy, small hits do not stop you |
| 绝 (level 7) | 铁壁千关 A Thousand Iron Gates | 158 in 6 hits | 116 | circle of 6.6 m | 1.62 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 铁壁千关 A Thousand Iron Gates | 175 in 6 hits | 116 | circle of 6.6 m | 1.62 s | last hit heavy, small hits do not stop you |
| finisher | 封门 Seal the Gate | 100 | 0 | strip, 4 × 1 m | 0.54 s | heavy, 2 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **拒门 Closed to All** (强). 强 breaks far more posture. | **开门 Open Gate** (强). 强 is wider and throws enemies far back. |
| Level 7 | **一夫 One Man** (攻). Blows of 攻 are stronger among a crowd. | **长关 Long Pass** (攻). Blows of 攻 reach further. |
| Level 10 | **破关 Break the Pass** (绝). 绝 seeks the strongest enemy. | **连关 Pass after Pass** (绝). After 绝 the spears go on around you. |

### 扫叶棍法 Leaf Sweeper (`saoye`)

长兵器 Long weapon · found on the road · grows with force and breath · 强 every 8 s, 绝 every 55 s

Wide sweeps that decide who stands where.

- **Signature 落叶 Falling Leaves:** Enemies that you sweep away knock over whom they hit. *Its deed for a 突破 without a teacher: Knock over two others at once 12 times.* (then 50, then 130)
- **相合 with 回镜功 Returning Mirror: 风回叶 The Wind Turns.** Whoever hurts you makes the leaves fly: everybody near is swept back.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 左扫 Left Sweep | 12 | 8 | arc in front, 2.9 m, 180° | 0.27 s | – |
| 攻 2 | 右扫 Right Sweep | 12 | 8 | arc in front, 2.9 m, 180° | 0.27 s | – |
| 攻 3 | 敲钟 Strike the Bell | 24 | 20 | narrow line, 3 m, 1.2 m wide | 0.29 s | heavy |
| 攻 4 (level 7) | 回风 Turning Wind | 24 in 2 hits | 20 | arc in front, 3.6 m, 220° | 0.46 s | pulls 1 m |
| 强 | 扫阶 Sweep the Steps | 29 | 37 | arc in front, 3.6 m, 240° | 0.37 s | heavy |
| 强 (level 7) | 旋风 Whirlwind | 116 in 5 hits | 73 | circle of 3.4 m | 1.14 s | last hit heavy, 3.6 m forward, small hits do not stop you |
| 强 (level 10) | 拨叶 Part the Leaves | 36 in 2 hits | 24 | arc in front, 3.6 m, 220° | 0.46 s | pulls 2.2 m |
| 强 after a dash (level 4) | 落木 Falling Wood | 41 | 36 | strip, 4.4 × 1.6 m | 0.62 s | heavy, 2.8 m forward |
| answer | 回帚 Returning Broom | 14 | 19 | arc in front, 3.6 m, 220° | 0.23 s | heavy |
| answer (level 10) | 回帚 Returning Broom | 27 | 29 | circle of 4.4 m | 0.23 s | heavy |
| 绝 | 满山秋 Autumn on the Mountain | 111 in 6 hits | 99 | circle of 5.2 m | 1.62 s | last hit heavy, small hits do not stop you, pulls 1.4 m |
| 绝 (level 4) | 满山秋 Autumn on the Mountain | 120 in 6 hits | 99 | circle of 6.6 m | 1.62 s | last hit heavy, small hits do not stop you, pulls 1.4 m |
| 绝 (level 7) | 游龙出海 The Dragon Rises | 122 | 76 | spirits, 1 × 16 × 18 × 1.1 m | 1.3 s | heavy, small hits do not stop you |
| 绝 (level 10) | 双龙出海 Two Dragons Rise | 71 | 47 | spirits, 2 × 16 × 18 × 1.1 m | 1.3 s | heavy, small hits do not stop you |
| finisher | 叶落归根 Leaves to the Root | 85 | 0 | circle of 2.2 m, 1.4 m ahead | 0.64 s | heavy, 2 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **重帚 Heavy Broom** (强). 强 is stronger and takes more posture. | **落叶 Falling Leaves** (强). 强 is wider and sweeps enemies together. |
| Level 7 | **叩门 Knock at the Gate** (攻). 攻 takes more posture. | **满地 Leaves Everywhere** (攻). Blows of 攻 pass on to those beside the target. |
| Level 10 | **争珠 One Pearl** (绝). The dragons strike the strongest enemy harder. | **群龙 Host of Dragons** (绝). A third dragon joins the two. |

### 坠星枪法 Falling Star (`zhuixing`)

长兵器 Long weapon · found on the road · grows with force and breath · 强 every 7 s, 绝 every 50 s

Vaults on the spear and comes down on the crowd. Each landing that hits brings the next one closer.

- **Signature 坠 Falling:** A landing that hits makes the next 强 come sooner and harder, up to three in a row. *Its deed for a 突破 without a teacher: Land three times in a row 8 times.* (then 35, then 90)
- **相合 with 寒潭心法 Cold Pool: 霜坠 Falling Frost.** Every landing leaves frost on everybody around it.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 仰刺 Upward Thrust | 16 | 9 | strip, 3.7 × 1.3 m | 0.23 s | – |
| 攻 2 | 双星 Twin Stars | 20 in 2 hits | 12 | strip, 3.7 × 1.3 m | 0.31 s | – |
| 攻 3 | 起势 Rise | 22 | 17 | arc in front, 3.4 m, 190° | 0.31 s | heavy |
| 攻 4 (level 7) | 踏地 Stamp the Ground | 23 | 17 | narrow line, 3 m, 1.2 m wide | 0.29 s | heavy |
| 强 | 坠星 Falling Star | 38 | 34 | circle of 2.5 m, 1.3 m ahead | 0.62 s | heavy, 4 m forward |
| 强 (level 7) | 流火 Trailing Fire | 32 | 44 | circle of 2.8 m, 1.2 m ahead | 0.62 s | heavy, 3.2 m forward |
| 强 (level 10) | 陨落 Meteor | 44 | 44 | circle of 3.4 m, 1.2 m ahead | 0.62 s | heavy, 3.2 m forward |
| 强 after a dash (level 4) | 踏杆 Step off the Shaft | 36 | 30 | circle of 2.3 m, 0.6 m ahead | 0.62 s | heavy, 5 m forward, passes through enemies |
| answer | 拔地 Leave the Ground | 26 | 26 | arc in front, 3.8 m, 200° | 0.25 s | heavy |
| answer (level 10) | 拔地 Leave the Ground | 32 | 35 | arc in front, 4.3 m, 200° | 0.25 s | heavy |
| 绝 | 七星 Seven Stars | 131 in 6 hits | 116 | circle of 5.2 m | 1.62 s | last hit heavy, small hits do not stop you |
| 绝 (level 4) | 七星 Seven Stars | 141 in 6 hits | 116 | circle of 6.6 m | 1.62 s | last hit heavy, small hits do not stop you |
| 绝 (level 7) | 天河倒泻 The Sky River Pours Down | 158 in 6 hits | 116 | circle of 6.6 m | 1.62 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 天河倒泻 The Sky River Pours Down | 175 in 6 hits | 116 | circle of 6.6 m | 1.62 s | last hit heavy, small hits do not stop you |
| finisher | 星沉 The Star Sinks | 100 | 0 | circle of 2.2 m, 1.4 m ahead | 0.64 s | heavy, 2 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **天火 Fire from Heaven** (强). 强 leaves a wound that burns on. | **连星 Row of Stars** (强). Every hit of 强 brings your arts back sooner. |
| Level 7 | **登高 Climb** (攻). Blows of 攻 bring 强 and 绝 back sooner. | **望气 Read the Sky** (攻). Blows of 攻 pass on to those beside the target. |
| Level 10 | **孤星 Lone Star** (绝). 绝 seeks the strongest enemy. | **星雨 Rain of Stars** (绝). After 绝 stars go on falling around you. |

### 立旗枪法 Standing Banner (`liqi`)

长兵器 Long weapon · found on the road · grows with force and breath · 强 every 8 s, 绝 every 55 s

Plants a banner. Inside its circle you and your friends hit harder and lose less.

- **Signature 旗 The Banner:** 强 and 绝 plant a banner for eight seconds. Inside its circle every hero does 15% more and loses 20% less. *Its deed for a 突破 without a teacher: Bring down 15 enemies at the banner.* (then 60, then 150)
- **相合 with 饮锋诀 Drinking Edge: 血旗 Red Banner.** Kills at the banner keep it standing and return health.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 展旗 Unfurl | 16 | 10 | arc in front, 2.9 m, 180° | 0.27 s | – |
| 攻 2 | 卷旗 Furl | 16 | 10 | arc in front, 2.9 m, 180° | 0.27 s | – |
| 攻 3 | 点兵 Call the Roll | 28 | 24 | narrow line, 3 m, 1.2 m wide | 0.29 s | heavy |
| 攻 4 (level 7) | 巡营 Walk the Camp | 23 | 17 | arc in front, 3.6 m, 240° | 0.37 s | heavy |
| 强 | 立旗 Plant the Banner | 32 | 30 | arc in front, 3.6 m, 240° | 0.37 s | heavy |
| 强 (level 7) | 击鼓 Beat the Drum | 34 | 26 | narrow line, 3 m, 1.2 m wide | 0.29 s | heavy |
| 强 (level 10) | 翻旗 Banner Whirl | 132 in 5 hits | 86 | circle of 3.4 m | 1.14 s | last hit heavy, 3.6 m forward, small hits do not stop you |
| 强 after a dash (level 4) | 掠阵 Along the Line | 28 | 18 | strip, 4 × 1.8 m | 0.3 s | heavy, 3.4 m forward |
| answer | 护旗 Guard the Colours | 24 | 22 | arc in front, 3.6 m, 220° | 0.23 s | heavy |
| answer (level 10) | 护旗 Guard the Colours | 29 | 30 | arc in front, 4 m, 220° | 0.23 s | heavy |
| 绝 | 大旗不倒 The Banner Stands | 131 in 6 hits | 116 | circle of 5.2 m | 1.62 s | last hit heavy, small hits do not stop you |
| 绝 (level 4) | 大旗不倒 The Banner Stands | 141 in 6 hits | 116 | circle of 6.6 m | 1.62 s | last hit heavy, small hits do not stop you |
| 绝 (level 7) | 山河一旗 One Banner, All the Land | 158 in 6 hits | 116 | circle of 6.6 m | 1.62 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 山河一旗 One Banner, All the Land | 175 in 6 hits | 116 | circle of 6.6 m | 1.62 s | last hit heavy, small hits do not stop you |
| finisher | 夺旗 Take Their Colours | 100 | 0 | circle of 2.2 m, 1.4 m ahead | 0.64 s | heavy, 2 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **战鼓 War Drum** (强). Every hit of 强 brings your arts back sooner. | **列阵 In Formation** (强). 强 is stronger among a crowd. |
| Level 7 | **夺气 Take Their Spirit** (攻). Blows of 攻 break more posture. | **长旗 Long Banner** (攻). Blows of 攻 reach further. |
| Level 10 | **斩将 Strike the General** (绝). 绝 seeks the strongest enemy. | **旌旗 A Field of Flags** (绝). After 绝 the banners go on sweeping around you. |

### 藏锋匕法 Hidden Edge (`cangfeng`)

短兵器 Short weapon · taught by 无灯巷 Lampless Lane (first) · grows with agility and breath · 强 every 6 s, 绝 every 45 s

Slip behind, make them bleed, finish. Short reach, very quick.

- **Signature 背 Behind Them:** Blows from behind, or at the helpless, are stronger and leave a wound. *Its deed for a 突破 without a teacher: Strike 25 times from behind.* (then 100, then 260)
- **相合 with 归墟诀 Returning Void: 噬影 Swallowed by the Shadow.** A blow from behind drags everybody near towards its target and brings your arts back sooner.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 点刺 Point Thrust | 12 | 7 | narrow line, 1.6 m, 0.9 m wide | 0.14 s | – |
| 攻 2 | 反削 Reverse Cut | 12 | 7 | arc in front, 1.8 m, 160° | 0.16 s | – |
| 攻 3 | 双错 Twin Cross | 36 in 2 hits | 25 | arc in front, 1.8 m, 170° | 0.3 s | last hit heavy |
| 攻 4 (level 7) | 归鞘 Back to the Sheath | 26 | 19 | narrow line, 2 m, 1.2 m wide | 0.17 s | heavy |
| 强 | 露刃 Bared Blade | 40 in 2 hits | 22 | arc in front, 2 m, 170° | 0.29 s | wound |
| 强 (level 7) | 连环 Linked Stabs | 93 in 8 hits | 59 | narrow line, 1.8 m, 1.1 m wide | 0.73 s | last hit heavy, 1.6 m forward, wound |
| 强 (level 10) | 错身 Slip Past | 36 in 2 hits | 20 | circle of 2.1 m | 0.32 s | 1.6 m back |
| 强 after a dash (level 4) | 贴影 Close as a Shadow | 43 | 20 | narrow line, 2 m, 1.4 m wide | 0.36 s | heavy, 3.4 m forward, passes through enemies, turns round behind them |
| answer | 背刺 Backstab | 35 | 27 | narrow line, 2 m, 1.2 m wide | 0.17 s | heavy, wound |
| answer (level 10) | 背刺 Backstab | 36 | 36 | narrow line, 2.5 m, 1.5 m wide | 0.17 s | heavy, wound |
| 绝 | 藏锋 Hidden Edge | 125 in 5 hits | 90 | circle of 3.4 m, 0.6 m ahead | 1.05 s | last hit heavy, wound |
| 绝 (level 4) | 藏锋 Hidden Edge | 133 in 5 hits | 90 | circle of 4.2 m, 0.6 m ahead | 1.05 s | last hit heavy, wound |
| 绝 (level 7) | 十面无影 Ten Sides, No Shadow | 163 in 7 hits | 103 | circle of 4.8 m, 0.6 m ahead | 1.32 s | last hit heavy, small hits do not stop you, wound |
| 绝 (level 10) | 十面无影 Ten Sides, No Shadow | 195 in 8 hits | 116 | circle of 5.4 m, 0.6 m ahead | 1.43 s | last hit heavy, small hits do not stop you, wound |
| finisher | 封喉 Throat Seal | 112 | 0 | narrow line, 2.4 m, 1.4 m wide | 0.5 s | heavy, 3 m forward, passes through enemies, turns round behind them |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **见血 Drawn Blood** (强). 强 leaves deeper wounds. | **掠影 Passing Shadow** (强). 强 passes on to those beside the target. |
| Level 7 | **封喉 Sealed Throat** (answer). The answer ends a wounded enemy. | **穿花 Among the Flowers** (攻). Every hit of 攻 brings 强 and 绝 back sooner still. |
| Level 10 | **夺命 Last Breath** (绝). 绝 seeks the strongest enemy. | **影舞 Dance of Shadows** (绝). After 绝 shadows go on cutting around you. |

### 留影匕法 Left-Behind Shadow (`liuyingbi`)

短兵器 Short weapon · taught by 无灯巷 Lampless Lane (second) · grows with agility and breath · 强 every 6 s, 绝 every 45 s

A dash leaves your shadow behind. 强 returns to it and cuts everybody between.

- **Signature 影 The Shadow:** A dash leaves your shadow, which enemies take for you. 强 returns to it through everybody between. While it stands, you are stronger. *Its deed for a 突破 without a teacher: Return through two enemies 8 times.* (then 35, then 90)
- **相合 with 流岚诀 Drifting Mist: 双影 Two Shadows.** The return strikes at both ends, and leaves another shadow where you came from.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 试影 Try the Shadow | 12 | 6 | narrow line, 1.6 m, 0.9 m wide | 0.14 s | – |
| 攻 2 | 掠影 Skim the Shadow | 12 | 6 | arc in front, 1.8 m, 160° | 0.16 s | – |
| 攻 3 | 叠影 Shadow on Shadow | 33 in 2 hits | 22 | arc in front, 1.8 m, 170° | 0.3 s | last hit heavy |
| 攻 4 (level 7) | 断影 Cut the Shadow | 23 | 17 | narrow line, 2 m, 1.2 m wide | 0.17 s | heavy |
| 强 | 归影 Back to the Shadow | 40 in 2 hits | 26 | circle of 2.3 m | 0.32 s | – |
| 强 (level 7) | 影舞 Shadow Dance | 83 in 8 hits | 53 | narrow line, 1.8 m, 1.1 m wide | 0.73 s | last hit heavy, 1.6 m forward |
| 强 (level 10) | 穿影 Through the Shadow | 32 | 18 | narrow line, 2 m, 1.4 m wide | 0.36 s | heavy, 3.4 m forward, passes through enemies, turns round behind them |
| 强 after a dash (level 4) | 双影归一 Two Shadows, One | 48 in 2 hits | 32 | circle of 2.4 m | 0.32 s | – |
| answer | 移影 Shadow Steps Aside | 31 | 24 | narrow line, 2 m, 1.2 m wide | 0.17 s | heavy |
| answer (level 10) | 移影 Shadow Steps Aside | 38 | 32 | narrow line, 2.2 m, 1.3 m wide | 0.17 s | heavy |
| 绝 | 千身 A Thousand Bodies | 118 in 5 hits | 80 | circle of 3.4 m, 0.6 m ahead | 1.05 s | last hit heavy |
| 绝 (level 4) | 千身 A Thousand Bodies | 126 in 5 hits | 80 | circle of 4.2 m, 0.6 m ahead | 1.05 s | last hit heavy |
| 绝 (level 7) | 影满空山 Shadows Fill the Mountain | 155 in 7 hits | 92 | circle of 4.8 m, 0.6 m ahead | 1.32 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 影满空山 Shadows Fill the Mountain | 187 in 8 hits | 104 | circle of 5.4 m, 0.6 m ahead | 1.43 s | last hit heavy, small hits do not stop you |
| finisher | 无影 No Shadow | 100 | 0 | narrow line, 2.4 m, 1.4 m wide | 0.5 s | heavy, 3 m forward, passes through enemies, turns round behind them |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **影刺 Shadow Stab** (强). 强 strikes the same enemy a second time. | **群影 Many Shadows** (强). 强 passes on to those beside the target. |
| Level 7 | **换影 Trade Places** (answer). The answer holds its target. | **疾影 Quick Shadow** (攻). Blows of 攻 bring 强 and 绝 back sooner. |
| Level 10 | **一影 One Shadow** (绝). 绝 seeks the strongest enemy. | **残影 What Remains** (绝). After 绝 shadows go on cutting around you. |

### 听松扇法 Listening Pines (`tingsong`)

短兵器 Short weapon · found on the road · grows with agility and breath · 强 every 7 s, 绝 every 50 s

Deflects, taps a pressure point, and shuts the fan. Its forms answer blows by themselves.

- **Signature 开合 Open and Shut:** 强 opens and shuts the fan. Open it reaches further and turns a small blow away every six seconds. Shut it hits harder and breaks stances. *Its deed for a 突破 without a teacher: Turn 10 blows away with the open fan.* (then 40, then 110)
- **相合 with 寒潭心法 Cold Pool: 雪压松 Snow on the Pines.** The shut fan leaves frost, and the open one turns blows away sooner.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 拂面 Brush the Face | 15 | 9 | arc in front, 1.9 m, 160° | 0.18 s | – |
| 攻 2 | 挑帘 Lift the Curtain | 15 | 9 | arc in front, 1.9 m, 160° | 0.18 s | – |
| 攻 3 | 叩门 Knock on the Door | 25 | 20 | narrow line, 2.2 m, 0.9 m wide | 0.23 s | heavy |
| 攻 4 (level 7) | 叠扇 Folded Fan | 24 | 21 | arc in front, 2.2 m, 170° | 0.17 s | heavy |
| 强 | 开扇 Open the Fan | 30 | 20 | arc in front, 2.8 m, 170° | 0.63 s | waits for a blow and answers it |
| 强 (level 7) | 点穴 Pressure Point | 20 | 25 | narrow line, 2.6 m, 1 m wide | 0.24 s | 2.2 m forward, holds 1.9 s |
| 强 (level 10) | 合扇 Shut the Fan | 82 in 2 hits | 60 | narrow line, 2.5 m, 1.2 m wide | 0.53 s | last hit heavy, 1.8 m forward, more against held |
| 强 after a dash (level 4) | 拂尘 Dust Off | 30 | 18 | circle of 2.9 m | 0.4 s | 1.2 m back |
| answer | 回扇 Turning Fan | 42 | 30 | arc in front, 2.2 m, 170° | 0.17 s | heavy, holds 0.7 s |
| answer (level 10) | 回扇 Turning Fan | 43 | 40 | arc in front, 2.8 m, 170° | 0.17 s | heavy, holds 0.7 s |
| 绝 | 松涛 Wind in the Pines | 125 in 3 hits | 100 | arc in front, 6 m, 200° | 1.14 s | last hit heavy, waits for a blow and answers it |
| 绝 (level 4) | 松涛 Wind in the Pines | 132 in 3 hits | 100 | arc in front, 7.5 m, 200° | 1.14 s | last hit heavy, waits for a blow and answers it |
| 绝 (level 7) | 万壑松风 Pines of a Thousand Valleys | 162 in 5 hits | 115 | arc in front, 8.4 m, 200° | 1.41 s | last hit heavy, small hits do not stop you, waits for a blow and answers it |
| 绝 (level 10) | 万壑松风 Pines of a Thousand Valleys | 194 in 6 hits | 130 | arc in front, 9.6 m, 200° | 1.51 s | last hit heavy, small hits do not stop you, waits for a blow and answers it |
| finisher | 曲终 The Song Ends | 125 | 0 | narrow line, 2.6 m, 1.4 m wide | 0.58 s | heavy, 1.6 m forward |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **点睛 The Final Dot** (强). 强 is stronger and holds its target for a moment. | **松风 Wind in the Pines** (强). 强 reaches further and blows enemies back. |
| Level 7 | **封脉 Sealed Meridian** (answer). The answer holds its target for longer. | **扇影 Shadow of the Fan** (answer). The answer passes on to everybody near. |
| Level 10 | **孤松 Lone Pine** (绝). 绝 seeks the strongest enemy. | **松涛 Roar of the Pines** (绝). After 绝 the wind follows you for three seconds. |

### 并蒂刺 Twin Stems (`bingdi`)

短兵器 Short weapon · found on the road · grows with agility and breath · 强 every 6 s, 绝 every 45 s

Two blades, every blow twice. Press in time and the pace grows.

- **Signature 拍 The Beat:** Press 攻 just as the last blow ends and the pace grows, up to six. Holding the button keeps a slow beat. *Its deed for a 突破 without a teacher: Reach the full beat 15 times.* (then 60, then 150)
- **相合 with 见隙诀 Seeing the Gap: 同心 One Heart.** From the fourth beat on, every fifth blow is 会心 for certain.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 并蒂 Twin Stems | 30 in 2 hits | 20 | arc in front, 1.8 m, 170° | 0.3 s | last hit heavy |
| 攻 2 | 交枝 Crossed Branches | 20 in 2 hits | 12 | arc in front, 1.9 m, 160° | 0.27 s | – |
| 攻 3 | 同根 One Root | 28 in 2 hits | 18 | arc in front, 1.8 m, 170° | 0.3 s | – |
| 攻 4 (level 7) | 双开 Both in Bloom | 26 in 2 hits | 18 | arc in front, 2 m, 170° | 0.29 s | – |
| 强 | 缠枝 Winding Branches | 93 in 8 hits | 53 | narrow line, 1.8 m, 1.1 m wide | 0.73 s | last hit heavy, 1.6 m forward |
| 强 (level 7) | 分花 Part the Flowers | 34 in 2 hits | 18 | circle of 2.1 m | 0.32 s | – |
| 强 (level 10) | 落花 Falling Flowers | 44 in 2 hits | 20 | arc in front, 2 m, 170° | 0.29 s | wound |
| 强 after a dash (level 4) | 折枝 Break the Twig | 34 | 18 | narrow line, 2 m, 1.4 m wide | 0.36 s | heavy, 3.4 m forward, passes through enemies, turns round behind them |
| answer | 剪 Scissors | 31 | 24 | narrow line, 2 m, 1.2 m wide | 0.17 s | heavy |
| answer (level 10) | 剪 Scissors | 38 | 32 | narrow line, 2.2 m, 1.3 m wide | 0.17 s | heavy |
| 绝 | 花开两面 Both Sides of the Flower | 115 in 5 hits | 80 | circle of 3.4 m, 0.6 m ahead | 1.05 s | last hit heavy |
| 绝 (level 4) | 花开两面 Both Sides of the Flower | 122 in 5 hits | 80 | circle of 4.2 m, 0.6 m ahead | 1.05 s | last hit heavy |
| 绝 (level 7) | 万花齐放 Ten Thousand Flowers | 150 in 7 hits | 92 | circle of 4.8 m, 0.6 m ahead | 1.32 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 万花齐放 Ten Thousand Flowers | 181 in 8 hits | 104 | circle of 5.4 m, 0.6 m ahead | 1.43 s | last hit heavy, small hits do not stop you |
| finisher | 并谢 Wither Together | 100 | 0 | narrow line, 2.4 m, 1.4 m wide | 0.5 s | heavy, 3 m forward, passes through enemies, turns round behind them |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **相思 Longing** (强). 强 leaves a wound that bleeds. | **急管 Hurried Flute** (强). Every hit of 强 brings your arts back sooner. |
| Level 7 | **连理 Grown Together** (攻). Every blow of 攻 at the same enemy is stronger than the last. | **散枝 Scattered Twigs** (攻). Blows of 攻 pass on to those beside the target. |
| Level 10 | **独放 Single Bloom** (绝). 绝 seeks the strongest enemy. | **花期 Season of Flowers** (绝). After 绝 petals go on cutting around you. |

### 系舟钩 Mooring Hook (`xizhou`)

短兵器 Short weapon · found on the road · grows with agility and breath · 强 every 7 s, 绝 every 50 s

Hooks an enemy from afar. The light ones come to you, you go to the heavy ones, and the rope makes the next blows harder.

- **Signature 系 The Rope:** 强 ties an enemy to you. The next four blows at it are stronger. *Its deed for a 突破 without a teacher: Bring down 10 enemies on the rope.* (then 40, then 110)
- **相合 with 饮锋诀 Drinking Edge: 渡血 Ferry of Blood.** A kill on the rope readies 强, returns health and drags everybody near to you.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 抛绳 Cast Off | 13 | 6 | arc in front, 2.2 m, 160° | 0.16 s | – |
| 攻 2 | 收缆 Haul In | 32 in 2 hits | 22 | arc in front, 2.2 m, 170° | 0.3 s | last hit heavy |
| 攻 3 | 横桨 Oar Across | 42 in 2 hits | 31 | circle of 1.9 m, 0.2 m ahead | 0.36 s | last hit heavy |
| 攻 4 (level 7) | 下锚 Drop Anchor | 23 | 17 | narrow line, 2 m, 1.2 m wide | 0.17 s | heavy |
| 强 | 系舟 Moor the Boat | 26 | 18 | throw, 1 × 9 × 26 × 0.6 m | 0.25 s | pulls 5 m, holds 0.7 s |
| 强 (level 7) | 拖网 Drag the Net | 26 | 26 | arc in front, 3.1 m, 220° | 0.32 s | heavy |
| 强 (level 10) | 旋锚 Whirling Anchor | 40 in 2 hits | 32 | circle of 3 m, 0.2 m ahead | 0.36 s | last hit heavy |
| 强 after a dash (level 4) | 荡索 Swing on the Rope | 32 | 14 | throw, 1 × 9 × 28 × 0.6 m | 0.25 s | pulls 3 m |
| answer | 缠腕 Round the Wrist | 31 | 24 | narrow line, 2 m, 1.2 m wide | 0.17 s | heavy, holds 0.8 s |
| answer (level 10) | 缠腕 Round the Wrist | 38 | 32 | narrow line, 2.2 m, 1.3 m wide | 0.17 s | heavy, holds 0.8 s |
| 绝 | 铁索连舟 Chained Boats | 106 in 3 hits | 78 | circle of 6.4 m | 1.24 s | last hit heavy, small hits do not stop you, pulls 3 m, holds 1.1 s |
| 绝 (level 4) | 铁索连舟 Chained Boats | 110 in 3 hits | 78 | circle of 8 m | 1.24 s | last hit heavy, small hits do not stop you, pulls 3 m, holds 1.1 s |
| 绝 (level 7) | 百舸争流 A Hundred Boats | 138 in 5 hits | 90 | circle of 9 m | 1.51 s | last hit heavy, small hits do not stop you, pulls 3 m, holds 1.1 s |
| 绝 (level 10) | 百舸争流 A Hundred Boats | 166 in 6 hits | 101 | circle of 10.2 m | 1.61 s | last hit heavy, small hits do not stop you, pulls 3 m, holds 1.1 s |
| finisher | 沉锚 The Anchor Sinks | 100 | 0 | narrow line, 2.4 m, 1.4 m wide | 0.5 s | heavy, 3 m forward, passes through enemies, turns round behind them |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **收帆 Take in the Sail** (强). 强 passes on to those beside the target. | **倒刺 Barbs** (强). 强 leaves a wound that bleeds. |
| Level 7 | **短缆 Short Rope** (攻). Blows of 攻 break more posture. | **长缆 Long Rope** (攻). Blows of 攻 reach further. |
| Level 10 | **孤舟 Lone Boat** (绝). 绝 seeks the strongest enemy. | **风涛 Wind and Waves** (绝). After 绝 the chains go on dragging enemies in. |

### 流萤飞刀 Firefly Knives (`liuying`)

暗器 Hidden weapon · found on the road · grows with agility and breath · 强 every 7 s, 绝 every 50 s

Fights from a distance. The knives come back and hit again, so stand where they cross you.

- **Signature 回 Caught Knives:** Every knife that comes back to your hand makes the next ones stronger, up to four. *Its deed for a 突破 without a teacher: Catch four knives in a row 15 times.* (then 60, then 150)
- **相合 with 赤曜诀 Crimson Sun: 流火 Flowing Fire.** With three knives caught, your knives burst into flame where they hit.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 弹指 Flick | 16 | 8 | throw, 1 × 8.5 × 17 × 0.4 m | 0.17 s | – |
| 攻 2 | 反手 Backhand | 16 | 8 | throw, 1 × 8.5 × 17 × 0.4 m | 0.17 s | – |
| 攻 3 | 散星 Scattered Stars | 15 | 9 | throw, 3 × 34 × 7.5 × 17 × 0.4 m | 0.23 s | – |
| 攻 4 (level 7) | 三萤 Three Fireflies | 12 | 14 | throw, 3 × 46 × 8 × 16 × 0.5 × 1 × 1 × 1 m | 0.26 s | – |
| 强 | 双萤 Two Fireflies | 20 | 15 | throw, 2 × 46 × 8 × 16 × 0.5 × 1 × 1 × 1 m | 0.26 s | – |
| 强 (level 7) | 一萤 One Firefly | 36 | 21 | throw, 1 × 10 × 20 × 0.6 × 1 × 1 m | 0.2 s | – |
| 强 (level 10) | 回萤 Homing Firefly | 30 in 2 hits | 21 | throw, 6 × 360 × 4.6 × 15 × 0.5 × 1 × 1 m | 0.42 s | – |
| 强 after a dash (level 4) | 逐光 Chasing Light | 26 | 14 | throw, 3 × 16 × 9 × 21 × 0.4 m | 0.3 s | 2.6 m back |
| answer | 还礼 Return the Gift | 21 | 12 | throw, 3 × 24 × 8 × 20 × 0.4 m | 0.16 s | – |
| answer (level 10) | 还礼 Return the Gift | 29 | 16 | throw, 5 × 24 × 10 × 20 × 0.4 m | 0.16 s | – |
| 绝 | 满天流萤 Sky of Fireflies | 54 in 3 hits | 40 | throw, 9 × 360 × 8.5 × 17 × 0.6 × 1 × 1 × 1 m | 1.04 s | – |
| 绝 (level 4) | 满天流萤 Sky of Fireflies | 54 in 3 hits | 40 | throw, 12 × 360 × 10.6 × 17 × 0.6 × 1 × 1 × 1 m | 1.04 s | – |
| 绝 (level 7) | 星河落 Falling River of Stars | 90 in 5 hits | 68 | throw, 13 × 360 × 11.9 × 17 × 0.6 × 1 × 1 × 1 m | 1.31 s | small hits do not stop you |
| 绝 (level 10) | 星河落 Falling River of Stars | 108 in 6 hits | 81 | throw, 16 × 360 × 12 × 17 × 0.6 × 1 × 1 × 1 m | 1.42 s | small hits do not stop you |
| finisher | 灭灯 Lights Out | 150 | 0 | narrow line, 3.2 m, 1.4 m wide | 0.52 s | heavy |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **聚萤 Gathered Fireflies** (强). Knives of 强 hit the same enemy once more. | **散萤 Scattered Fireflies** (强). 强 throws two more knives. |
| Level 7 | **追星 Chasing a Star** (攻). Every knife of 攻 into the same enemy is stronger than the last. | **贯珠 String of Pearls** (攻). Knives of 攻 fly on through whom they hit. |
| Level 10 | **流星 Shooting Star** (绝). 绝 seeks the strongest enemy. | **萤海 Sea of Fireflies** (绝). After 绝 fireflies follow you for three seconds. |

### 牵丝针 Thread Needle (`qiansi`)

暗器 Hidden weapon · found on the road · grows with agility and breath · 强 every 8 s, 绝 every 55 s

Ties enemies up from a distance, then pulls every thread at once.

- **Signature 丝 On One Thread:** Whoever you touch hangs on one thread for a while and feels a part of what the others feel. *Its deed for a 突破 without a teacher: Tie three enemies together 12 times.* (then 50, then 130)
- **相合 with 沉疴诀 Slow Sickness: 病丝 Sick Thread.** Poison runs along the thread to all of them.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 飞针 Flying Needle | 16 | 8 | throw, 1 × 8.5 × 22 × 0.3 m | 0.17 s | – |
| 攻 2 | 连针 Linked Needles | 16 | 8 | throw, 1 × 8.5 × 22 × 0.3 m | 0.17 s | – |
| 攻 3 | 散针 Scattered Needles | 13 | 8 | throw, 4 × 40 × 7.5 × 20 × 0.3 m | 0.23 s | – |
| 攻 4 (level 7) | 余线 Loose Ends | 12 | 14 | throw, 3 × 30 × 8 × 22 × 0.4 m | 0.15 s | – |
| 强 | 引丝 Drawing Silk | 24 | 14 | throw, 5 × 70 × 9 × 20 × 0.5 × 1 m | 0.3 s | pulls 5 m |
| 强 (level 7) | 缠结 Tangled Knot | 29 | 19 | circle of 3 m, 3.2 m ahead | 0.34 s | 1 m back, holds 2.4 s |
| 强 (level 10) | 收线 Pull the Threads | 42 | 32 | strip, 8 × 3 m | 0.43 s | heavy, more against held, pulls 3 m |
| 强 after a dash (level 4) | 穿线 Threading | 45 | 22 | throw, 1 × 11 × 26 × 0.6 × 1 m | 0.25 s | holds 1.1 s |
| answer | 还针 Return the Needle | 18 | 13 | throw, 4 × 30 × 8 × 22 × 0.4 m | 0.15 s | holds 0.7 s |
| answer (level 10) | 还针 Return the Needle | 27 | 17 | throw, 6 × 30 × 10 × 22 × 0.4 m | 0.15 s | holds 0.7 s |
| 绝 | 千丝 A Thousand Threads | 166 in 3 hits | 125 | circle of 6.4 m | 1.24 s | last hit heavy, small hits do not stop you, pulls 2 m, holds 1.1 s |
| 绝 (level 4) | 千丝 A Thousand Threads | 173 in 3 hits | 125 | circle of 8 m | 1.24 s | last hit heavy, small hits do not stop you, pulls 2 m, holds 1.1 s |
| 绝 (level 7) | 天罗地网 Net of Heaven and Earth | 216 in 5 hits | 143 | circle of 9 m | 1.51 s | last hit heavy, small hits do not stop you, pulls 2 m, holds 1.1 s |
| 绝 (level 10) | 天罗地网 Net of Heaven and Earth | 258 in 6 hits | 162 | circle of 10.2 m | 1.61 s | last hit heavy, small hits do not stop you, pulls 2 m, holds 1.1 s |
| finisher | 断线 Cut Thread | 160 | 0 | narrow line, 3.4 m, 1.6 m wide | 0.54 s | heavy |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **绞丝 Tightened Thread** (强). 强 leaves its target bleeding. | **结网 Woven Net** (强). 强 passes on to those beside the target. |
| Level 7 | **锁心 Locked Heart** (answer). The answer holds its target for longer. | **连针 Paired Needles** (攻). 攻 throws one more needle. |
| Level 10 | **一线牵 A Single Thread** (绝). 绝 seeks the strongest enemy. | **蛛网 Spider Web** (绝). After 绝 the web goes on drawing enemies in. |

### 归雁弓 Homing Goose Bow (`guiyan`)

暗器 Hidden weapon · found on the road · grows with agility and breath · 强 every 7 s, 绝 every 50 s

The arrow gains with every metre. Keep away, and shoot through the row.

- **Signature 远 Distance:** The arrow gains with every metre, up to eleven. *Its deed for a 突破 without a teacher: Hit from far away with 强 12 times.* (then 50, then 130)
- **相合 with 见隙诀 Seeing the Gap: 一隙 A Single Gap.** 强 from far away makes the next blow 会心 for certain.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 试弦 Try the String | 16 | 6 | throw, 1 × 11.5 × 27 × 0.4 m | 0.24 s | – |
| 攻 2 | 再弦 Again | 16 | 6 | throw, 1 × 11.5 × 27 × 0.4 m | 0.24 s | – |
| 攻 3 | 雁行 Geese in Line | 12 | 7 | throw, 3 × 22 × 10 × 25 × 0.4 m | 0.28 s | – |
| 攻 4 (level 7) | 惊弦 Startling String | 25 | 19 | throw, 1 × 12 × 30 × 0.5 × 1 m | 0.28 s | heavy |
| 强 | 引弓 Draw | 59 | 33 | throw, 1 × 13 × 32 × 0.6 × 1 m | 0.42 s | heavy, small hits do not stop you |
| 强 (level 7) | 落羽 Falling Feathers | 15 | 7 | throw, 5 × 46 × 9 × 24 × 0.4 m | 0.23 s | – |
| 强 (level 10) | 穿云 Through the Clouds | 44 | 26 | throw, 1 × 14 × 34 × 0.8 × 1 m | 0.34 s | heavy |
| 强 after a dash (level 4) | 回身射 Shoot over the Shoulder | 22 | 10 | throw, 2 × 8 × 11 × 27 × 0.5 m | 0.3 s | 3.6 m back |
| answer | 夺矢 Return the Arrow | 30 | 24 | throw, 1 × 12 × 30 × 0.6 × 1 m | 0.16 s | – |
| answer (level 10) | 夺矢 Return the Arrow | 36 | 33 | throw, 1 × 12 × 30 × 0.7 × 1 m | 0.16 s | – |
| 绝 | 雁归 The Geese Return | 42 in 3 hits | 30 | throw, 9 × 360 × 8.5 × 17 × 0.6 × 1 × 1 × 1 m | 1.04 s | – |
| 绝 (level 4) | 雁归 The Geese Return | 42 in 3 hits | 30 | throw, 12 × 360 × 10.6 × 17 × 0.6 × 1 × 1 × 1 m | 1.04 s | – |
| 绝 (level 7) | 万雁回翔 Ten Thousand Geese | 69 in 5 hits | 50 | throw, 13 × 360 × 11.9 × 17 × 0.6 × 1 × 1 × 1 m | 1.31 s | small hits do not stop you |
| 绝 (level 10) | 万雁回翔 Ten Thousand Geese | 83 in 6 hits | 59 | throw, 16 × 360 × 12 × 17 × 0.6 × 1 × 1 × 1 m | 1.42 s | small hits do not stop you |
| finisher | 落雁 The Goose Falls | 110 | 0 | narrow line, 3.6 m, 1.6 m wide | 0.52 s | heavy |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **一箭 One Arrow** (强). 强 seeks the strongest enemy. | **连弩 Three Side by Side** (强). 强 sends more arrows. |
| Level 7 | **冷箭 Cold Arrow** (answer). The answer strikes the same enemy again. | **贯羽 Feather after Feather** (攻). Every arrow of 攻 at the same enemy is stronger than the last. |
| Level 10 | **头雁 Lead Goose** (绝). 绝 seeks the strongest enemy. | **雁阵 Skein** (绝). After 绝 arrows go on falling around you. |

### 落子手 Placed Stones (`luozi`)

暗器 Hidden weapon · found on the road · grows with agility and breath · 强 every 8 s, 绝 every 55 s

Every hit leaves a stone on the ground. 强 closes the line around them and takes whoever is inside.

- **Signature 围 Surrounded:** Hits and dashes leave stones, up to nine. With three or more, 强 takes everybody inside their line, harder for each stone. *Its deed for a 突破 without a teacher: Take two enemies at once 12 times.* (then 50, then 130)
- **相合 with 磐岳功 Bedrock: 镇盘 Weight of the Board.** Closing the line throws down everybody taken and halves the harm you take for two seconds.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 小飞 Small Knight | 16 | 6 | throw, 1 × 8.5 × 19 × 0.4 m | 0.17 s | – |
| 攻 2 | 大飞 Large Knight | 16 | 6 | throw, 1 × 8.5 × 19 × 0.4 m | 0.17 s | – |
| 攻 3 | 三连星 Three Stars | 13 | 7 | throw, 3 × 34 × 7.5 × 18 × 0.4 m | 0.23 s | – |
| 攻 4 (level 7) | 镇 Cap | 12 | 10 | throw, 3 × 20 × 8 × 20 × 0.5 m | 0.26 s | – |
| 强 | 围 Surround | 28 | 21 | circle of 3 m, 3.2 m ahead | 0.34 s | – |
| 强 (level 7) | 打吃 Atari | 16 | 7 | throw, 5 × 60 × 8 × 20 × 0.4 m | 0.23 s | – |
| 强 (level 10) | 提 Capture | 30 | 23 | circle of 3 m, 3.2 m ahead | 0.34 s | – |
| 强 after a dash (level 4) | 飞 Leap | 20 | 10 | throw, 3 × 20 × 9 × 21 × 0.4 m | 0.3 s | 2.6 m back |
| answer | 挡 Block | 21 | 9 | throw, 3 × 20 × 8 × 22 × 0.5 m | 0.16 s | – |
| answer (level 10) | 挡 Block | 25 | 12 | throw, 3 × 20 × 8 × 22 × 0.5 m | 0.16 s | – |
| 绝 | 天元 Centre of Heaven | 129 in 3 hits | 90 | circle of 6.4 m | 1.24 s | last hit heavy, small hits do not stop you |
| 绝 (level 4) | 天元 Centre of Heaven | 134 in 3 hits | 90 | circle of 8 m | 1.24 s | last hit heavy, small hits do not stop you |
| 绝 (level 7) | 满盘皆落 The Whole Board | 172 in 5 hits | 103 | circle of 9 m | 1.51 s | last hit heavy, small hits do not stop you |
| 绝 (level 10) | 满盘皆落 The Whole Board | 207 in 6 hits | 117 | circle of 10.2 m | 1.61 s | last hit heavy, small hits do not stop you |
| finisher | 收官 Endgame | 115 | 0 | narrow line, 3.4 m, 1.6 m wide | 0.52 s | heavy |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **劫 Ko** (强). 强 strikes the same enemy a second time. | **大场 Open Board** (强). 强 is wider. |
| Level 7 | **紧气 Short of Breath** (攻). Blows of 攻 do more to those who are nearly beaten. | **厚势 Thickness** (攻). 攻 throws one more stone. |
| Level 10 | **屠龙 Slay the Dragon** (绝). 绝 seeks the strongest enemy. | **官子 Last Points** (绝). After 绝 stones go on falling around you. |

### 夜雾砂 Night Mist Powder (`yewu`)

暗器 Hidden weapon · found on the road · grows with agility and breath · 强 every 7 s, 绝 every 50 s

Leaves a cloud in the air. Whoever stands in it strikes weakly, and it takes on what your 内功 is made of.

- **Signature 雾 The Cloud:** 强 and 绝 leave a cloud. Enemies in it strike weakly and lose health. It takes on frost, fire, pull or poison from your 内功. *Its deed for a 突破 without a teacher: Bring down 12 enemies in the cloud.* (then 50, then 130)
- **相合 with 养息诀 Tended Breath: 吐纳 Breathing the Mist.** In your own cloud you breathe: health and 真气 return.

| Button | Move | Damage | Posture | Shape | Free after | Also |
| --- | --- | --- | --- | --- | --- | --- |
| 攻 1 | 扬砂 Toss Sand | 20 | 7 | arc in front, 3.6 m, 60° | 0.17 s | – |
| 攻 2 | 拂砂 Brush Sand | 20 | 7 | arc in front, 3.6 m, 60° | 0.17 s | – |
| 攻 3 | 漫砂 Spread Sand | 27 | 8 | arc in front, 4 m, 100° | 0.23 s | – |
| 攻 4 (level 7) | 扑面 In the Face | 29 | 22 | arc in front, 4 m, 80° | 0.26 s | – |
| 强 | 撒雾 Scatter Mist | 36 | 22 | circle of 2.6 m, 3 m ahead | 0.26 s | – |
| 强 (level 7) | 迷目 Sand in the Eyes | 34 | 22 | arc in front, 4.6 m, 110° | 0.23 s | holds 0.5 s |
| 强 (level 10) | 旋雾 Whirling Mist | 45 in 2 hits | 20 | circle of 3.6 m | 0.42 s | – |
| 强 after a dash (level 4) | 遁 Vanish | 36 | 13 | arc in front, 3.8 m, 120° | 0.3 s | 2.6 m back |
| answer | 障目 Blindfold | 20 | 11 | arc in front, 3.8 m, 110° | 0.16 s | holds 0.7 s |
| answer (level 10) | 障目 Blindfold | 25 | 15 | arc in front, 4.3 m, 110° | 0.16 s | holds 0.7 s |
| 绝 | 入夜 Nightfall | 68 in 3 hits | 38 | circle of 6 m | 1.04 s | – |
| 绝 (level 4) | 入夜 Nightfall | 68 in 3 hits | 38 | circle of 7.2 m | 1.04 s | – |
| 绝 (level 7) | 长夜无月 Moonless Night | 113 in 5 hits | 63 | circle of 8.4 m | 1.31 s | small hits do not stop you |
| 绝 (level 10) | 长夜无月 Moonless Night | 136 in 6 hits | 76 | circle of 9.6 m | 1.42 s | small hits do not stop you |
| finisher | 夜尽 End of Night | 140 | 0 | narrow line, 3.2 m, 1.6 m wide | 0.52 s | heavy |

| 变招 at | One way | The other way |
| --- | --- | --- |
| Level 4 | **浓雾 Thick Mist** (强). 强 leaves its cloud for longer: it goes on striking. | **风起 The Wind Rises** (强). 强 reaches further. |
| Level 7 | **铁砂 Iron Sand** (攻). Blows of 攻 leave a wound that bleeds. | **细砂 Fine Sand** (攻). Blows of 攻 bring 强 and 绝 back sooner. |
| Level 10 | **暗杀 Killing in the Dark** (绝). 绝 does far more to those who are nearly beaten. | **不散 Never Lifts** (绝). After 绝 the mist stays around you. |

## 3. 内功 (inner arts)

One 内功 is active. It acts on every hit of every style, and it colours the ink. It can only act at a few moments: a move starts, a hit lands, a hit is taken, a dash turns a blow away, an enemy falls. All learned 内功 keep their passive, in thirds with each 突破. **"Goes well with" is a suggestion**, reasoned from the rules and not measured.

| 内功 | Id | School | Nature | Always | Its rule in short | Passive when mastered |
| --- | --- | --- | --- | --- | --- | --- |
| 赤曜诀 Crimson Sun | `chiyao` | 北朔营 Northern Camp | 阳 | posture damage +16% | Breaks posture faster. Every third hit bursts behind the target. | Posture damage +5% |
| 寒潭心法 Cold Pool | `hantan` | 寒汀宫 Cold Isle Palace | 阴 | attack speed −3%, posture damage +4%, damage +6% | Hits slow and leave frost. Five layers freeze, and the next heavy hit shatters. | Dodges protect 20 ms longer |
| 磐岳功 Bedrock | `panyue` | 镇岳门 Mountain Gate | Steady | attack speed −12%, damage +24%, own posture +10% | Slower, but small hits cannot stop your attacks. Heavy hits send a shockwave. | Maximum posture +5% |
| 流岚诀 Drifting Mist | `liulan` | 青檐阁 Green Eaves Pavilion | Light | attack speed +4%, moves can be left 45 ms earlier, knockback −20% | You can move on earlier, and an afterimage repeats part of each hit. | 轻功 costs 20% less 真气 |
| 归墟诀 Returning Void | `guixu` | 无灯巷 Lampless Lane | Inward | damage +10%, waits of 强 and 绝 −5% | Hits drag enemies closer. Damage you take charges your next strong attack. | Every kill returns 4 真气 |

### 赤曜诀 Crimson Sun (`chiyao`)

| Level | Milestone | In numbers |
| --- | --- | --- |
| 1 | Every third hit bursts | every 3rd hit bursts with 25.2% of a plain blow, over 1.8 m |
| 4 | Bursts reach further and hit harder | every 3rd hit bursts with 37.2% of a plain blow, over 2.2 m |
| 7 | Bursts leave burning ink | every 3rd hit bursts with 42% of a plain blow, over 2.2 m; leaves a wound of 20 health |
| 10 | A burst on something that burns sets off another | every 3rd hit bursts with 34.8% of a plain blow, over 2.3 m; leaves a wound of 22 health; a burst on something that burns sets off up to three more |

**Choice at level 7:** 燎原 Prairie Fire: Bursts are much wider. (reach of its effect ×1.45) **or** 焚心 Burning Heart: Bursts are stronger and burn deeper. (strength ×1.15, wound ×1.6)

**Goes well with (suggestion):** Styles with many separate hits: 朔风刀法, 听雨剑法, 藏锋匕法, 踏浪腿. Every hit counts towards the third one. Its bursts are 内劲, so they help sabres and spears against 甲. Weakest with slow single cuts such as 断江刀法.

### 寒潭心法 Cold Pool (`hantan`)

| Level | Milestone | In numbers |
| --- | --- | --- |
| 1 | Five layers of frost freeze | 5 layers freeze for 1.5 s; the next heavy hit does ×1.6 |
| 4 | Ice holds longer | 5 layers freeze for 2.2 s; the next heavy hit does ×1.8 |
| 7 | Shattering ice cuts and chills everybody near | 5 layers freeze for 2.2 s; the next heavy hit does ×2; the ice cuts everybody within 2.4 m for 72% of a plain blow and adds 2 layers |
| 10 | Four layers are enough | 4 layers freeze for 2.4 s; the next heavy hit does ×2.2; the ice cuts everybody within 2.4 m for 90% of a plain blow and adds 2 layers |

**Choice at level 7:** 坚冰 Hard Ice: Ice holds longer. (time of the ice ×1.45) **or** 碎玉 Broken Jade: Ice holds shorter, but shatters harder and wider. (time of the ice ×0.75, shattering blow ×1.25, strength of the shards ×1.3, reach of its effect ×1.3)

**Goes well with (suggestion):** Quick hits to build frost, with a heavy blow at the end: 踏浪腿, 朔风刀法. Or a quick style beside 断江刀法 in the other hand: freeze, swap, shatter with the bonus. Moves that are stronger against held enemies count ice as a hold, so 合扇 of 听松扇法 and 收线 of 牵丝针 gain from it. Great enemies shake off most of the frost and most of the freeze.

### 磐岳功 Bedrock (`panyue`)

| Level | Milestone | In numbers |
| --- | --- | --- |
| 1 | Heavy hits send a shockwave | a heavy hit sends a wave of 44% of a plain blow, 4.6 × 2.2 m, once for each move |
| 4 | The wave is wider and stronger | a heavy hit sends a wave of 57.8% of a plain blow, 5.8 × 2.8 m, once for each move |
| 7 | A strong attack shields you: half the harm for a moment | a heavy hit sends a wave of 68.8% of a plain blow, 5.8 × 2.8 m, once for each move; 强 halves harm for 2.5 s |
| 10 | Nothing interrupts your ultimate | a heavy hit sends a wave of 92.4% of a plain blow, 6.2 × 3 m, once for each move; 强 halves harm for 3 s; nothing interrupts 绝 |

**Choice at level 7:** 地裂 Split Earth: The wave runs further and wider. (reach of its effect ×1.45) **or** 不动 Immovable: The shield lasts much longer. (time of the shield ×1.8)

**Goes well with (suggestion):** Styles with many heavy moves and slow starts: 断江刀法, 撼岳拳, 扫叶棍法, 破阵枪法. Their moves are no longer interrupted. The wave runs straight on from the hero, so stand before the crowd, not in it.

### 流岚诀 Drifting Mist (`liulan`)

| Level | Milestone | In numbers |
| --- | --- | --- |
| 1 | An afterimage repeats part of each hit | an image repeats 14% of the hit, 0.16 s later |
| 4 | The afterimage hits harder | an image repeats 20% of the hit, 0.16 s later |
| 7 | A perfect dash returns 真气 | an image repeats 21% of the hit, 0.16 s later; a perfect dash returns 20 真气 |
| 10 | Two afterimages follow you | two images repeat 16% of the hit each, 0.16 s later; a perfect dash returns 25 真气 |

**Choice at level 7:** 追影 Hunting Shadow: The afterimage hits harder. (strength of the image ×1.35) **or** 乘风 Riding the Wind: For a moment after a leap, one more afterimage follows you. (one more image for hits within 2.5 s after a leap)

**Goes well with (suggestion):** Styles that already hit fast and strong at one enemy: 藏锋匕法, 听雨剑法. Its cheap 轻功 also suits the 顿悟 落星 and the milestone 惊鸿. The image repeats the plain damage of the move, without what a 变招 or the button adds.

### 归墟诀 Returning Void (`guixu`)

| Level | Milestone | In numbers |
| --- | --- | --- |
| 1 | Hits pull, and harm you take is stored | hits pull 0.7 m; harm taken is stored, up to +60% for the next 强 or 绝 (full after losing 40% of your health) |
| 4 | The pull is stronger, and more is stored | hits pull 1.1 m; harm taken is stored, up to +80% for the next 强 or 绝 (full after losing 40% of your health) |
| 7 | Every hit returns a little 真气 | hits pull 1.1 m; harm taken is stored, up to +100% for the next 强 or 绝 (full after losing 40% of your health); each hit returns 1.5 真气 |
| 10 | The ultimate lets go of nearly twice what is stored | hits pull 1.3 m; harm taken is stored, up to +120% for the next 强 or 绝 (full after losing 40% of your health); each hit returns 2 真气; 绝 lets go of ×1.8 |

A stage that is only a guard, such as 挑灯 of 孤灯剑法, keeps what is stored for the stage after it.

**Choice at level 7:** 吞海 Swallow the Sea: Hits pull from much further. (pull ×1.6) **or** 反噬 Turned Back: Harm you take is stored faster, and more of it. (most that can be stored ×1.4)

**Goes well with (suggestion):** Short styles that want everybody close: 撼岳拳, 藏锋匕法. Also 裁云剑法 and 扫叶棍法 for circles. What is stored goes into the **first** stage of 强 only. 孤灯剑法 and 听松扇法 begin 强 with a guard, so there it is lost. Keep it for 绝 with those two.

The words "reach further" (赤曜诀, level 4) and "wider" (磐岳功, level 4) are only true for the painted effect. The area that is hit stays the same, unless the choice at level 7 widens it.

"A plain blow" here is a move with damage 1 in the style in hand. So bursts, shards, waves and images grow with everything that makes the style itself stronger, and count as 内劲 against wards.

### The five wandering 内功

They have no element and no school. They leave the moves alone and work on the hero and on the course of the fight. No teacher: a 突破 asks for a deed, or for 秘籍 pages. Milestones and numbers are in PLAN.md under "Five wandering 内功" and in `data/neigong.json`.

| 内功 | Id | Its rule in short | Choice at level 7 | Passive when mastered | Goes well with (suggestion) |
| --- | --- | --- | --- | --- | --- |
| 养息诀 Tended Breath | `yangxi` | A breath every 5 s of a fight returns health and 真气 | 养身: more health, 养气: more 真气 and shorter waits | 1% health every 10 s of a fight | Styles that keep out of reach: 牵丝针, 流萤飞刀, 破阵枪法 |
| 见隙诀 Seeing the Gap | `jianxi` | 会心: some blows do +60%; certain after a perfect dash | 一线: rare and strong, 连隙: often and weaker | 会心 +4% | One large blow after a dash: 断江刀法, 孤灯剑法 |
| 回镜功 Returning Mirror | `huijing` | Harm strikes back; a perfect dash raises a mirror that turns the next blow | 明鉴: more strikes back, 静水: a longer mirror | A little harm strikes back | Styles that stay close: 撼岳拳, 听松扇法 |
| 沉疴诀 Slow Sickness | `chenke` | Poison in layers, weaker enemies, called out by 强 or 绝 | 缠绵: longer and weaker, 骤发: a stronger outbreak | +4% to the poisoned, bleeding, chilled or held | Styles that touch many: 裁云剑法, 扫叶棍法, 流萤飞刀 |
| 饮锋诀 Drinking Edge | `yinfeng` | Kills give damage and 会心 for a while, later blows return health | 长锋: lasts longer, 嗜血: drinks more | A kill returns 1.5% health | Waves: 朔风刀法, 藏锋匕法 |

## 4. Everything else in a fight

### Weapon families

| Family | Id | 外功 / 内劲 | Grows with | Pause on a hit, light / heavy | Perfect dash takes | And also | Weapon models | Styles |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 剑 Sword | `sword` | 50 / 50 | 身法 Agility | 40 / 85 ms | 26 posture | – | Sword | 听雨剑法, 裁云剑法, 孤灯剑法 (40 / 60) |
| 拳脚 Fists | `fist` | 60 / 40 | 力道 Force | 30 / 80 ms | 26 posture | sends the attacker stumbling past with an open back | none, bare hands | 撼岳拳 (80 / 20), 踏浪腿 |
| 刀 Sabre | `sabre` | 90 / 10 | 力道 Force | 65 / 120 ms | 58 posture | – | Dao, Sabre | 断江刀法, 朔风刀法 |
| 长兵器 Long weapon | `long` | 80 / 20 | 力道 Force | 70 / 130 ms | 26 posture | – | Spear, Staff | 破阵枪法, 扫叶棍法 |
| 短兵器 Short weapon | `short` | 80 / 20 | 身法 Agility | 30 / 80 ms | 26 posture | the answer starts behind the attacker | Dagger, Fan | 藏锋匕法, 听松扇法 (50 / 50) |
| 暗器 Hidden weapon | `hidden` | 60 / 40 | 身法 Agility | 15 / 60 ms | 22 posture | pins the attacker for 0.9 s; dashed missiles fly back | Knife, Needle | 流萤飞刀, 牵丝针 (30 / 70) |

Styles with other shares than their family have them in brackets. The family also decides the sound.

### Attributes

Two points for each level, at most 40 in one attribute. Level 30 is the highest, so 58 points. Equipment adds up to 10 more to one attribute.

| Attribute | Id | Each point gives | 10 points | 20 points | 35 points |
| --- | --- | --- | --- | --- | --- |
| 力道 Force | `force` | 外功 of heavy weapons +1%, posture damage +0.8% | **震地 Quake**: A finisher shakes the ground and strikes everybody near. | **撞阵 Tumble**: Enemies thrown by a heavy blow knock over whoever they hit. | **崩山 Landslide**: Breaking a posture sends a shockwave through the crowd. |
| 身法 Agility | `agility` | 外功 of light weapons +1%, perfect dash window +0.75 ms, attack speed +0.2%, cost of 轻功 −0.7% | **惊鸿 Startled Swan**: After a leap your first hit throws the enemy off balance. | **留影 Left Behind**: A dash leaves an image that enemies strike at. Every 4 seconds. | **凝光 Still Light**: A perfect dash slows every enemy near you. |
| 根骨 Constitution | `body` | health +1.5%, own posture +1%, damage taken −0.3% | **回春 Second Spring**: A finisher gives back a tenth of your health. | **磐石 Bedrock**: Every 8 seconds one small hit cannot interrupt you. | **不倒 Unfallen**: Once in each room a deadly blow leaves you standing. |
| 内息 Breath | `breath` | 内劲 +1%, most 真气 +1, return of 真气 +1% | **盈气 Brimming**: While 真气 is above half, your 内劲 is 10% stronger. | **换气 Change of Breath**: A swap lets off the effect of your 内功. Every 5 seconds. | **归元 Return to One**: The last blow of 绝 lets off the effect of your 内功, twice as strong. |
| 悟性 Insight | `insight` | waits of 强 and 绝 −0.4%, damage of 绝 +0.8% | **会意 Understanding**: A finisher makes 强 ready. | **连珠 String of Pearls**: The bonus of a swap counts for three hits. | **贯通 All as One**: A perfect dash also makes 强 of the other weapon ready. |

Limits for everything together: perfect dash window 215 ms, waits −35%, attack speed +20%, damage taken −40%, cost of 轻功 −50%.

### 顿悟 (epiphanies)

Found on a journey, gone at its end. Each works with every style unless it says otherwise. They stack with the chosen 变招: factors multiply, amounts add up.

| 顿悟 | Id | Changes | What it does | In numbers |
| --- | --- | --- | --- | --- |
| 连环 Linked Blows | `chain` | 攻 | The last touch of every 攻 is followed by another. | 1 more touch of 40% |
| 环环相扣 Unbroken Chain | `chain2` | 攻 | One more touch follows every 攻. | 1 more touch of 40%; needs 连环 |
| 回风 Whirling Wind | `whirl` | 攻 | Every 攻 sweeps all around you. | damage ×0.85; hits all around |
| 寒意 Chill | `cold` | 攻 | 攻 leaves frost and slows. | 1 layer of frost |
| 裂帛 Torn Silk | `spill` | 强 | 强 passes on to everybody beside its target. | 60% to others within 3.2 m of the target |
| 引潮 Drawing Tide | `draw` | 强 | 强 pulls enemies in, and is stronger in a crowd. | +30% with three or more near; pulls 1.6 m |
| 余烬 Embers | `embers` | 强 | 强 leaves a field that goes on striking. | field of 2.2 m for 3 s, 18% every 0.5 s, stays there |
| 借势 Borrowed Force | `borrow` | 强 | 强 is followed by the 强 of your other weapon. | adds the first 强 of the other weapon |
| 封脉 Sealed Meridians | `seal` | answer | The answer after a perfect dash holds its target still. | holds 1.2 s |
| 化雨 Gathering Storm | `storm` | 绝 | 绝 goes on around you and walks with you. | field of 3 m for 3 s, 25% every 0.5 s, follows you |
| 散花 Scattered Petals | `scatter` | every part | Whatever you throw comes in greater number and goes through. | +2 missiles; missiles go through; only 暗器 Hidden weapon |
| 掠影 Passing Shadow | `trail` | a dash | A dash strikes everybody you pass. | 80% to everybody within 1.6 m |
| 换锋 New Edge | `draw_new` | a swap | A swap strikes everybody around you. | 70% to everybody within 2.6 m |
| 落星 Falling Star | `meteor` | a landing | Landing from a leap strikes everybody around you. | 100% to everybody within 2.8 m |

### Equipment

| Slot | Pieces, with what a plain one gives |
| --- | --- |
| 兵器 Weapon | 寒铁 Cold Iron (`cold_iron`): damage +6%; 红缨 Red Tassel (`tassel`): posture damage +7%; 旧磨石 Old Whetstone (`whetstone`): reach +5% |
| 衣袍 Robe | 麻衣 Hemp Robe (`hemp`): health +7%; 夹棉袍 Quilted Robe (`quilted`): damage taken −5%; 青衫 Scholar's Gown (`scholar`): return of 真气 +8%; 软甲 Soft Armour (`soft_armour`): damage from 外功 −8%; 道袍 Taoist Robe (`taoist`): damage from 内劲 −8% |
| 鞋履 Shoes | 草履 Straw Sandals (`straw`): cost of 轻功 −8%; 云靴 Cloud Boots (`cloud`): attack speed +3%; 铁底靴 Iron Soles (`iron_sole`): own posture +8% |
| 佩饰 Pendant | 清玉 Clear Jade (`clear_jade`): waits of 强 and 绝 −6%; 虎牙 Tiger Tooth (`tiger`): knockback +10%, damage +3%; 佛珠 Prayer Beads (`bead`): perfect dash window +12 ms; 暖玉 Warm Jade (`warm_jade`): 内息 +2 |

Grades: 凡品 Plain (0 traits), 良品 Good (1 trait), 珍品 Fine (2 traits), 绝品 Peerless (3 traits). Each grade adds 35% and each difficulty above the first adds 15% to the first number of a piece. A weapon piece works for both styles; it does not change the family.

| Trait | Range | Trait | Range |
| --- | --- | --- | --- |
| `keen` | Damage +4–9% | `breaker` | Posture damage +5–12% |
| `long` | Reach +4–9% | `hardy` | Health +5–12% |
| `stout` | Damage taken -3–8% | `calm` | Posture +6–14% |
| `deep` | 真气 returns 6–15% faster | `thrift` | 强 and 绝 wait 4–10% less |
| `light` | 轻功 costs 8–18% less | `swift` | Attacks are 2–5% faster |
| `ward` | Perfect dash window +10–28 ms | `slip` | Dodge window +15–40 ms |
| `feast` | +3–8 真气 for every kill | `juggler` | The bonus after a swap lasts 30–80% longer |
| `first` | 攻: damage +6–14% | `second` | 强: posture damage +18–35% |
| `third` | 强: 15–30% wider | `fourth` | 强: damage +12–25% |
| `last` | 绝: damage +12–25% | `thorn` | Perfect dashes take 15–35% more posture |
| `strong` | 力道 +2–5 | `nimble` | 身法 +2–5 |
| `sturdy` | 根骨 +2–5 | `breathing` | 内息 +2–5 |
| `bright` | 悟性 +2–5 | `plate` | Damage from 外功 -4–10% |
| `still` | Damage from 内劲 -4–10% |  |  |

### States and effects

| Effect | What it does | Who brings it today |
| --- | --- | --- |
| **heavy** | Throws the target into a longer stumble, ends a hold, shatters ice | Most last blows |
| **frost** (chill) | Each layer slows by 6%, at most 45%. Melts 4 s after the last layer | 寒潭心法, 变招 风雪 of 朔风刀法, 顿悟 寒意 |
| **frozen** | Cannot move. The next heavy hit frees it, with the shattering bonus of 寒潭心法 | Only 寒潭心法 |
| **tied** by threads | Cannot move | 牵丝针 |
| **held** at a pressure point | Cannot move | 听松扇法, 破阵枪法, some 变招, 顿悟 封脉, the hidden family after a perfect dash |
| **in the air** | Cannot act, cannot defend | 踏浪腿 |
| **wound** (bleed) | Loses that much health over some seconds, quicker at first. A deeper wound replaces a smaller one. It does not grow with levels and never kills by itself | 朔风刀法, 藏锋匕法, 赤曜诀, some 变招 |
| **pull** | Drags the target towards the hero in place of knocking it back | 裁云剑法, 扫叶棍法, 牵丝针, 归墟诀, some 变招, 顿悟 引潮 |
| **破 broken** | 2.7 s helpless, +50% damage, no ward, open for a finisher | Enough posture damage |
| **steady** | Small hits do not interrupt the move | 磐岳功, many moves |
| **shield** | Half the harm | 磐岳功 from level 7 |
| **slowed** | Moves at under half speed for 1.2 s | Milestone 凝光 |
| **lured** | Enemies strike at an image for 1.4 s, bosses half as long | Milestone 留影 |

Small hits do not end a hold, heavy ones do. Elites and bosses shake off part of every hold and of every layer of frost (45% to 82%, "resist" in the table of enemies). Enemies can hold, pull and wound heroes as well.

### Attack shapes

| Shape | What it is | Good for |
| --- | --- | --- |
| `arc` | A slice of a circle in front: reach and angle | Cuts |
| `capsule` | A narrow bar with round ends: length and half width | Thrusts, punches, one enemy |
| `line` | A strip with flat ends: length and width | Piercing a whole row, great cuts |
| `circle` | A circle around the hero, or set some metres `ahead` | Spins, slams, distant bursts |
| `throw` | Missiles that fly: how many, fan or ring, range, speed. Can go through, come back, or curve | Knives, needles, arrows, stones |
| `spirits` | Creatures of ink that fly from enemy to enemy. Each touches everybody once | Ultimates |

A blow reaches 1.7 m up or down, so somebody on a roof is out of reach. Missiles climb and fall towards their target.

### Enemies

| # | Enemy | Id | Rank | Health | Posture | Ward | Resist | Speed | Leaps after you | Fights with (style file) | 外功 / 内劲 | Where |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 刀手 Bladesman | `cutter` | ordinary | 52 | 45 | none | – | 3.2 m/s | yes | 刀 Sabre (`foe_sabre`) | 90 / 10 | 幽篁谷, 幽篁谷口, 竹海 |
| 2 | 枪卒 Spearman | `spearman` | ordinary | 66 | 60 | none | – | 2.9 m/s | no | 长兵器 Long weapon (`foe_spear`) | 80 / 20 | 幽篁谷, 云台寺, 幽篁谷口 |
| 3 | 弓手 Archer | `archer` | ordinary | 40 | 40 | none | – | 3.1 m/s | no, shoots from roofs | 暗器 Hidden weapon (`foe_bow`) | 60 / 40 | 幽篁谷, 云台寺, 竹海 |
| 4 | 武僧 Staff Monk | `novice` | ordinary | 74 | 64 | 罡 | – | 3.1 m/s | no | 长兵器 Long weapon (`foe_staff`) | 60 / 40 | 云台寺, 云台山脚 |
| 5 | 铁塔 Iron Tower | `brute` | elite | 900 | 300 | 甲 | 50% | 2.9 m/s | no | 刀 Sabre (`foe_brute`) | 90 / 10 | 幽篁谷, 竹海 |
| 6 | 夜行人 Night Walker | `nightwalker` | elite | 760 | 260 | none | 45% | 4.4 m/s | yes | 短兵器 Short weapon (`foe_night`) | 80 / 20 | 幽篁谷, 云台寺 |
| 7 | 金刚 Guardian | `guardian` | elite | 980 | 340 | 甲 | 50% | 3.1 m/s | yes | 拳脚 Fists (`foe_guardian`) | 70 / 30 | 云台寺 |
| 8 | 闻人先生 Master Wenren | `master_qingyan` | boss | 2300 | 470 | none | 75% | 3.5 m/s | yes | 短兵器 Short weapon (`master_qingyan`) | 80 / 20 | 青檐阁试炼 |
| 9 | 九姨 Aunt Jiu | `master_wudeng` | boss | 2300 | 470 | none | 75% | 3.5 m/s | yes | 短兵器 Short weapon (`master_wudeng`) | 40 / 60 | 无灯巷试炼 |
| 10 | 霍校尉 Captain Huo | `master_beishuo` | boss | 2300 | 470 | none | 75% | 3.5 m/s | yes | 长兵器 Long weapon (`master_beishuo`) | 80 / 20 | 北朔营试炼 |
| 11 | 沈宫主 Mistress Shen | `master_hanting` | boss | 2300 | 470 | none | 75% | 3.5 m/s | yes | 拳脚 Fists (`master_hanting`) | 50 / 50 | 寒汀宫试炼 |
| 12 | 石长老 Elder Shi | `master_zhenyue` | boss | 2600 | 470 | 甲 | 75% | 2.9 m/s | yes | 拳脚 Fists (`master_zhenyue`) | 60 / 40 | 镇岳门试炼 |
| 13 | 守灯人 Keeper of the Lamp | `keeper` | boss | 3400 | 560 | none | 80% | 3.1 m/s | yes | 剑 Sword (`keeper`) | 60 / 40 | 幽篁谷 |
| 14 | 空明方丈 Abbot Kongming | `abbot` | boss | 3900 | 640 | 罡, then 甲 | 82% | 2.9 m/s | yes | 长兵器 Long weapon (`abbot`) | 40 / 60 | 云台寺 |

The number in front is the order of difficulty, taken from the experience the game gives for them. The five masters are met at the end of the trial of their school. Nothing but a hold or a break interrupts an elite in the middle of an attack; outside of one, a heavy hit makes it stumble. A boss never stumbles from hits.

Health above is for the first difficulty and one player. The five difficulties add 0, 12, 36, 84 and 144% health, 0, 5, 15, 35 and 60% posture, and 0, 14, 42, 98 and 168% damage. Harder ones also let more enemies strike at once.

**Their attacks.** Damage is what a hero without protection loses at the first difficulty, of 200 health at level 1. The time is how long they show the attack before it lands. **Crimson** ones do not stumble when dashed.

| Enemy | Attacks |
| --- | --- |
| 刀手 | 劈: 12, 0.6 s; 撩: 11, 0.53 s |
| 枪卒 | 刺: 14, 0.63 s; 扫: 12, 0.71 s; 投石: 16 each, 1 stone, 14 m, 0.72 s, only when it cannot reach you |
| 弓手 | 射: 11 each, 1 arrow, 15 m, 0.89 s; 三连珠: 10 each, 3 arrows, fan 36°, 13 m, 0.89 s |
| 武僧 | 左扫: 12, 0.53 s; 右扫: 12, 0.39 s; 敲钟: 16, 0.66 s; 投石: 16 each, 1 stone, 14 m, 0.72 s, only when it cannot reach you |
| 铁塔 | 斜劈: 22, 0.59 s; 横斩: 22, 0.48 s; 开碑: 38, 1.18 s; 震地: 34, 1.09 s, **crimson**; 投石: 16 each, 1 stone, 14 m, 0.72 s, only when it cannot reach you |
| 夜行人 | 点刺: 12, 0.38 s; 反削: 12, 0.28 s; 双错: 24, 0.35 s; 贴影: 34, 0.81 s; 暗星: 9 each, 5 knives, fan 64°, 9 m, 0.56 s |
| 金刚 | 探手: 12, 0.39 s; 沉拳: 15, 0.3 s; 掀山: 22, 0.42 s; 开山门: 26, 0.64 s; 撞钟: 28, 0.67 s; 金刚落地: 38, 1.2 s; 撞钟: 34, 1.09 s, **crimson** |
| 闻人先生 | 拂面: 12, 0.46 s; 挑帘: 12, 0.3 s; 叩门: 20, 0.41 s; 叩门 (slow): 20, 0.69 s; 点穴: 16, 0.5 s, held at a pressure point; 合扇: 32, 0.56 s; 拂尘: 22, 0.42 s; 松涛: 44, 1.07 s, **crimson**, second phase |
| 九姨 | 点刺: 11, 0.45 s; 反削: 11, 0.29 s; 双错: 20, 0.4 s; 双错 (slow): 22, 0.68 s; 贴影: 30, 0.69 s; 露刃: 26, 0.39 s, wounds; 错身: 20, 0.33 s; 连环: 35, 0.52 s, wounds, second phase; 藏锋: 44, 0.96 s, **crimson**, wounds, second phase |
| 霍校尉 | 直刺: 14, 0.47 s; 连刺: 14, 0.31 s; 横扫: 20, 0.43 s; 横扫 (slow): 22, 0.71 s; 出阵: 28, 0.56 s; 拒马: 26, 0.54 s; 连营: 36, 0.59 s; 破阵: 48, 1.15 s, **crimson**, second phase |
| 沈宫主 | 踢水: 14, 0.46 s; 分流: 14, 0.31 s; 旋涡: 20, 0.41 s; 旋涡 (slow): 22, 0.69 s; 逐波: 30, 0.5 s; 回澜: 24, 0.47 s; 点水: 18, 0.47 s, thrown into the air; 千层浪: 34, 0.53 s, second phase; 踏浪登天: 44, 0.91 s, **crimson**, thrown into the air, second phase |
| 石长老 | 探手: 12, 0.46 s; 沉拳: 14, 0.3 s; 掀山: 20, 0.43 s; 掀山 (slow): 22, 0.71 s; 开山门: 26, 0.57 s; 撞钟: 28, 0.56 s; 崩石: 32, 0.82 s; 连岳: 34, 0.47 s, second phase; 山河倾: 48, 1.25 s, **crimson**, second phase |
| 守灯人 | 起灯: 15, 0.51 s; 落灯: 15, 0.35 s; 指月: 22, 0.44 s; 落灯 (slow): 15, 0.61 s; 挑灯: waits for a blow and answers with 灯焰 (32); 剪烛: 52, 0.51 s; 掩火: 30, 0.59 s; 灯花落: 40, 0.81 s; 长夜独明: 48, 1.49 s, **crimson**, second phase; 吹灯: 32, 0.97 s, **crimson**, second phase |
| 空明方丈 | 左扫: 14, 0.49 s; 右扫: 14, 0.34 s; 敲钟: 22, 0.48 s; 敲钟 (slow): 26, 0.78 s; 扫阶: 28, 0.64 s; 拨叶: 28, 0.53 s, pulls; 开山门: 26, 0.59 s; 落木: 38, 0.79 s; 晨钟: 36, 1.05 s, **crimson**; 旋风: 40, 0.65 s, second phase; 暮鼓: 60, 1 s, **crimson**, second phase; 满山秋: 52, 1.07 s, **crimson**, pulls, second phase |

**Second phase.** Masters change at 45% of their health, 守灯人 and 空明方丈 at 50%. They stand still for a moment and cannot be hurt, then move faster, rest less, and use their greater attacks. 空明方丈 also changes from 罡 to 甲.

Other files in `data/styles/` that no hero learns: `dummy_fist` and `dummy_sabre` (practice dummies), `foe_stone` (a thrown stone that several enemies share), and `air` (the two leap attacks, and the plain touches that 变招, 顿悟 and milestones use).

### Stones, medicine and meals

A weapon holds one stone, or two in the best grade. A stone is written like a 顿悟 and always acts while the weapon is worn.

| Kind | Name | What it does |
| --- | --- | --- |
| Stone | 寒玉 Frost Jade | 攻 leaves a little frost. |
| Stone | 磁石 Lodestone | 强 pulls enemies in. |
| Stone | 雷击石 Thunder Stone | The last touch of 绝 is followed by another. |
| Stone | 风眼石 Eye of the Wind | A dash strikes whoever you pass. |
| Stone | 回音石 Echo Stone | Changing the weapon strikes everybody near. |
| Stone | 陨星石 Fallen Star | Landing from 轻功 shakes everybody near. |
| Medicine | 金疮药 Wound Salve | Gives back 40% of your health. |
| Medicine | 清气散 Clear Breath Powder | Fills your 真气, and gives back a little health. |
| Medicine | 定神丸 Steady Mind Pill | Restores your posture, and 强 and 绝 are ready at once. |
| Meal | 雨前茶 Early Spring Tea | 真气 returns faster until your next journey ends. |
| Meal | 笋煨肉 Bamboo Shoot Stew | More health until your next journey ends. |
| Meal | 虎骨酒 Strong Wine | More damage, but you also take a little more, until your next journey ends. |

Three medicines can be taken on one journey, 8 s apart. One meal at a time lasts until the next journey ends.

## 5. Design toolbox

Everything in this part exists already. "Data" means: write it into a file in `data/`, no code.

### What a style file needs

One file `data/styles/<id>.json`. Easiest is to copy the closest style and change it.

| Field | Needed | Meaning |
| --- | --- | --- |
| `id`, `name`, `english`, `about` | yes | `id` is the file name and the first half of every move id |
| `family` | yes | One of the six families. Decides sound, pause on a hit, reward of a perfect dash, attribute, and the usual shares |
| `outer` | no | Own share of 外功, 0 to 1, if not that of the family |
| `might` | no | Strength factor, 0.6 to 1.6. Start at 1 |
| `stance` | yes | The idle animation |
| `weapon` | for weapons | `model` from the skeleton file, and `tip`: metres from the grip to the point |
| `brush` | no | How its ink looks: `split` (dry hairs), `wash` (thin ink), `bump` (cloudy edge), each 0 to 1 |
| `chain` | yes | Three move ids. Bots and tests use it; the game itself uses `arts` |
| `finisher` | yes | The move that ends a broken enemy, with `"finisher": true` |
| `moves` | yes | All moves, see below |
| `arts` | yes for heroes | What 攻, 强 and 绝 play from which tier on (0 to 3 for levels 1, 4, 7, 10). 强 has a list for `plain`, `dash` and `counter` (the answer) |
| `ways` | yes for heroes | Three pairs of 变招 |

`counter` and `school` in a style file are only notes. The answer comes from `arts`, and the school from `data/schools.json`.

### What a move needs

| Field | Meaning |
| --- | --- |
| `name`, `clip`, `clipFromMs`, `clipSpeed` | Name, animation, where in the animation to begin, how fast it plays |
| `lengthMs` | Whole length of the move |
| `hitWindowsMs` | One or more `[from, to]`. Each one can hit everybody once: three windows are three hits |
| `dodgeFromMs`, `cancelFromMs` | From when a dash, and from when the next attack, may cut it short |
| `shape` | One of the six shapes (part 4) |
| `damage`, `posture`, `knockback` | For each hit. Damage 1 is 20 health |
| `qi` | 0 for blows of 攻 (they return 真气), above 0 for all others |
| `dash` | `metres` forward, or below 0 for back, with `fromMs` and `toMs` |
| `strokes` | What the brush paints: when, `cut` or `thrust`, from which point (`weapon`, `hand.R`, `hand.L`, `foot.R`, `foot.L`), `width`, `life` |

**What a move can do besides.** All are data, and all can be mixed.

| Field | Effect | See it in |
| --- | --- | --- |
| `heavy` | A heavy hit | most styles |
| `final` | Other numbers for the last hit | 疏雨敲竹 |
| `pull`: metres | Drags towards the hero | 卷云归岫, 引丝 |
| `bleed` | A wound; 1 is 20 health | 折草, 露刃 |
| `hold`: `by` and `ms` | Holds the target: `point`, `thread`, `air` or `frost` | 点穴, 穿线, 点水. `frost` is used by no move yet |
| `heldBonus`, `airBonus` | More damage against held or frozen, or against airborne enemies | 收线, 千层浪 |
| `answer`: `ms` and `move` | Waits; a blow or missile in that time is turned away and answered with another move | 挑灯, 开扇 |
| `safeMs` | Nothing touches the hero in that time | 错身, 逐光 |
| `steady` | Small hits do not interrupt | 横舟 |
| `through` | Runs through enemies in place of stopping before them | 斜风入帘 |
| `turnMs` | Turns round at that moment, to strike from behind | 贴影 |
| `shock` | The ground shakes (only to be seen and felt) | 崩石 |
| `hitStopMs` | Own pause on a hit | 一刀断江 |
| `tall` | Metres up or down that it reaches, usually 1.7 | the leap attacks |
| `rain`, `glyph` | Falling ink (`rain` or `flakes`), and one great character on the ground, for high tiers | 满城风雨 |
| `wait`, `trackMs`, `unparryable` | For enemies: hold the pose before the blow, how long they turn after the hero, crimson | all enemies |

**What missiles and creatures can do.** `throw`: `count`, `spread` (360 is a ring), `range`, `speed`, `radius`, `returns`, `pierce`, `curve`, `model` (any weapon mesh, also `Arrow` and `Stone`). `spirits`: `count`, `range`, `speed`, `radius`, `model`. The only creature is the `Dragon`. At most 60 missiles and 8 creatures fly at once.

**Several stages.** 强 takes a list of moves that follow each other by themselves. A later stage begins when the one before reaches `cancelFromMs`. This is the way to build "hold, then punish" or "pull, then sweep".

### What a 变招 can do

Fields: `name`, `english`, `about`, `part` (`basic`, `strong`, `answer`, `ultimate`), optional `moves` to limit it to some, and any of these. 顿悟 understand the same words.

| Word | What it changes | Used by |
| --- | --- | --- |
| `damage` | Factor on damage | 斜雨, 连雨, 一灯 and 19 more |
| `posture` | Factor on posture damage | 云手, 断流, 沉刀 and 4 more |
| `knock` | Factor on knockback | 推山, 拒马, 松风 |
| `reach` | Factor on every size of the shape | 斜雨, 连雨, 层云 and 9 more |
| `wide` | Factor on the width of a narrow shape or strip | 斜雨 |
| `around` | A cut or thrust becomes a circle | 连雨, 灯影, 旋雪 and 1 more |
| `degrees` | Widens an arc to at least this angle | **nobody yet** |
| `count` | More missiles or creatures | 群龙, 散萤, 连针 |
| `pierce` | Missiles go through | 贯珠 |
| `again` | More touches on the same enemy after the last hit: `count`, `share` | 密雨, 断云, 逐浪 and 1 more |
| `splash` | Passes on to those beside the target: `radius`, `share` | 斜雨, 流云, 分灯 and 8 more |
| `same` | Stronger with each hit in a row on one enemy, five times at most | 滴水穿石, 逐风, 叠劲 and 2 more |
| `alone` | More if nobody else is within 4 m of the target | 断流, 踏燕, 穿云 |
| `crowd` | More with three or more enemies within 5 m | 横江, 叠浪, 松风 |
| `low` | More below 35% health | 一灯, 熄灯, 封喉 |
| `focus` | More on the enemy with the most health near, a quarter less on the others | every style, on 绝 |
| `bleed` | A wound | 灯会, 见血, 绞丝 |
| `chill` | Layers of frost | 风雪 |
| `pull` | Pulls, metres | 层云, 云海, 风卷 and 2 more |
| `hold` | Holds, ms. If the move holds already, the longer time counts | 云手, 点睛, 封脉 |
| `ready` | Each hit takes so many more seconds off 强 and 绝 | 不息, 穿花 |
| `linger` | A field after the move: `seconds`, `every`, `radius`, `share`, `follows` | all but 扫叶棍法, on 绝 |

Only for 顿悟: `strike` (a blow around the hero on a dash, a swap or a landing), `borrow`, `families`, `needs`, `most`.

### Example: a small style

退潮刀 "Ebb Sabre": gives ground and draws the enemy after it. One move in full, then the rest of the file.

```json
{
  "id": "tuichao",
  "name": "退潮刀",
  "english": "Ebb Sabre",
  "about": "Gives ground, and cuts whoever follows.",
  "family": "sabre",
  "outer": 0.7,
  "might": 1,
  "stance": "sabre_idle",
  "weapon": { "model": "Sabre", "tip": 1.04 },
  "brush": { "split": 0.2, "wash": 0.3, "bump": 0 },
  "chain": ["tuichao.a", "tuichao.b", "tuichao.a"],
  "counter": "tuichao.answer",
  "finisher": "tuichao.end",
  "moves": {
    "tuichao.ebb": {
      "name": "落潮", "clip": "wind_reap", "clipFromMs": 0, "clipSpeed": 1,
      "lengthMs": 620, "hitWindowsMs": [[105, 215]], "dodgeFromMs": 215, "cancelFromMs": 320,
      "shape": { "type": "arc", "radius": 3.2, "degrees": 220 },
      "damage": 1, "posture": 14, "qi": 10, "knockback": 0,
      "dash": { "metres": -2.4, "fromMs": 20, "toMs": 200 },
      "strokes": [{ "ms": [90, 230], "kind": "cut", "from": "weapon", "width": 1, "life": 0.6 }],
      "safeMs": [0, 200], "pull": 2
    }
  },
  "arts": {
    "chain": [{ "tier": 0, "moves": ["tuichao.a", "tuichao.b", "tuichao.a"] }],
    "strong": {
      "seconds": 7,
      "moves": [
        { "when": "plain", "tier": 0, "moves": ["tuichao.ebb"] },
        { "when": "plain", "tier": 2, "moves": ["tuichao.ebb", "tuichao.flood"] },
        { "when": "dash", "tier": 1, "moves": ["tuichao.flood"] },
        { "when": "counter", "tier": 0, "moves": ["tuichao.answer"] }
      ]
    },
    "ultimate": { "seconds": 50, "moves": [{ "tier": 0, "move": "tuichao.great" }] }
  },
  "ways": [
    [
      { "name": "深潮", "english": "Deep Ebb", "about": "强 pulls from further away.", "part": "strong", "pull": 3.5 },
      { "name": "漫潮", "english": "High Water", "about": "强 passes on to those beside the target.", "part": "strong", "splash": { "radius": 2.4, "share": 0.3 } }
    ]
  ]
}
```

The other six moves have the same fields. Their main numbers:

| Move | For | `clip`, from | `lengthMs` | `hitWindowsMs` | `dodge` / `cancelFromMs` | Shape | Damage / posture | Dash | Also |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `a` 退步 | 攻 1 and 3 | `wind_cut`, 0 | 480 | [[82, 145]] | 145 / 235 | arc in front, 2.6 m, 160° | 0.8 / 10 | -0.4 m | – |
| `b` 回潮 | 攻 2 | `wind_back`, 0 | 480 | [[78, 140]] | 140 / 230 | arc in front, 2.6 m, 160° | 0.8 / 10 | 0.8 m | – |
| `flood` 涨潮 | 强 after a dash, second stage from level 7 | `sabre_rise`, 0 | 780 | [[205, 285]] | 300 / 420 | straight strip, 4.2 × 1.8 m | 2 / 30 | 2.4 m | `heavy` |
| `answer` 逆潮 | answer | `wind_reap`, 62 | 520 | [[45, 125]] | 140 / 200 | arc in front, 2.8 m, 200° | 1.6 / 24 | 0.8 m | `heavy` |
| `great` 千里潮 | 绝 | `sabre_river`, 0 | 1620 | [[770, 880]] | 1000 / 1220 | circle of 5 m, set 1 m ahead | 5 / 90 | 1.2 m | `heavy`, `steady` |
| `end` 潮尽 | finisher | `sabre_leap`, 0 | 980 | [[355, 440]] | 500 / 660 | circle of 2 m, set 1.2 m ahead | 5 / 0 | 2.2 m | `heavy`, `finisher` |

The whole file, without `ways`, passes the data check of the game, and all its moves hit in a test run. With `ways` it needs all **three** pairs; one is shown here. It is an example and is not in the game.

### To bring a new style into the game

1. Write `data/styles/<id>.json`, then run `tools/format_data.gd`, which puts the file into the usual layout.
2. Add the id to `styles` in `data/progress.json`.
3. Add it to a school in `data/schools.json`. The first style in the list is the one a new pupil learns. Without a school it can only be learned from 秘籍 pages, and grows at half speed.
4. Add it to `pages` of a dungeon in `data/dungeons.json`, so its pages can be found.
5. Add the texts to `data/words.json`: English for the names of moves, Chinese for the English sentences.
6. New Chinese characters must go into the game font: `tools/make_font.py`.
7. Run `tools/test.sh`. One test counts all 变招 (78 today) and must be told the new number.
8. Measure with `tools/balance.gd` and `tools/heroes.py styles`, then set `might`.

### Limits

**The data check** (`scripts/core/data_check.gd`) refuses:

- a missing number, or one below 0, in the main fields of a move (`dash` may be below 0)
- a shape, weapon point or animation that does not exist, or a shape without its sizes
- hit windows that overlap or run backwards
- a `cancelFromMs` before `dodgeFromMs`, after the end, or before the last hit is over (a move that waits for a blow may)
- a `might` outside 0.6 to 1.6
- a 强 or 绝 without an entry for tier 0, or a `when` other than `plain`, `dash`, `counter`
- `ways` that are not none or three pairs, a `part` that does not exist, or a word that no 变招 knows
- a word that no move knows, also inside `hold`, `answer`, `final`, `rain` and `dash`. A new word has to be added to `MOVE` or `INSIDE` in that file

**The tests** also ask that: the first hit of 攻 lands within 0.1 s (0.13 s for a sabre); no move does more than 3 times or less than 0.3 times the usual rate for its button; a 变招 changes the measured damage by ×0.84 to ×1.75; and no two 变招 have the same name.

**In play:** friends in a party are told about at most 20 styles of a hero. There are 13 today.

### What needs code

| Wish | Why | Size (estimate) |
| --- | --- | --- |
| Frost, or another state, straight from a move | `chill` is only understood in 变招 and 顿悟, not in a move | very small |
| A field, trap or cloud left by a move of 强 | `linger` too is only for 变招 and 顿悟 | small |
| A leap attack of its own for each style | All share 回燕 and 落鹰 | small |
| Healing, a shield or a stronger self from a move | Moves only do something to targets | small to middle |
| A second 内功 with a rule that exists, other numbers | Data only, except one test that counts ten | none |
| A new rule for a 内功 | A small script in `scripts/neigong/` and one line in `InnerArt.RULES` | small |
| New rewards for a perfect dash, or a seventh family | Rewards are written in `hit_resolver.gd` and `fighter.gd`; a family needs sounds too | middle |
| Holding a button to charge | 强 and 绝 react to a press only | middle |
| Two stances, or points that a chain saves up | A style has no memory of its own | middle |
| A weapon in the left hand, such as twin sabres | Only the right hand holds something | middle, and animations |
| New creatures for `spirits` | A model of its own in `spirits.glb`; the code already takes the name | model only |
| Poison from a move, blindness, fear, silence | Poison exists, but only 沉疴诀 lays it | small for poison, middle for the others |
| Helpers that stay and fight, such as puppets | Creatures of ink fly once and vanish | large |
| A new weapon shape | A model in `people.glb`, made by `art/blender/`; the data takes its name | model only |

Two things to know when mixing. A move that comes from `answer` (灯焰, 天明, 还风) is not counted as 强 or 绝, so 变招, 顿悟 and equipment for those buttons do not touch it. And the kind of falling ink after 绝 is chosen by style id in `scripts/view/impact.gd`: a new style gets flakes until somebody adds it there.

### Animations

The skeleton file `assets/characters/people.glb` has 130 animations. Any style can use any of them, from any moment and at any speed: the strokes follow the weapon in the hand. In brackets: seconds.

| Group | Stance | Moves |
| --- | --- | --- |
| Sword | `sword_idle` | `sword_backcut` (0.5), `sword_dash_thrust` (0.5), `sword_drop` (0.5), `sword_flurry` (0.9), `sword_parry` (0.4), `sword_slash` (1.5), `sword_thrust` (0.5), `sword_triple_stab` (0.6), `sword_ultimate` (1.4) |
| Flowing sword | `cloud_idle` | `cloud_back` (0.6), `cloud_gather` (1), `cloud_layers` (1.1), `cloud_line` (0.6), `cloud_moon` (1.5), `cloud_open` (0.8), `cloud_sweep` (0.6), `cloud_turn` (0.7) |
| Lamp sword | `lamp_idle` | `lamp_cover` (0.8), `lamp_drop` (1.1), `lamp_fall` (0.5), `lamp_guard` (1.6), `lamp_night` (2.1), `lamp_parry` (0.4), `lamp_point` (0.6), `lamp_rise` (0.5), `lamp_snip` (0.7) |
| Sabre | `sabre_idle` | `sabre_back` (0.7), `sabre_boat` (1.1), `sabre_chop` (0.7), `sabre_leap` (1), `sabre_parry` (0.4), `sabre_rise` (0.8), `sabre_river` (1.6), `sabre_side` (0.7) |
| Running sabre | `wind_idle` | `wind_back` (0.5), `wind_cut` (0.5), `wind_reap` (0.6), `wind_rise` (0.8), `wind_roll` (1), `wind_sand` (0.9), `wind_snow` (1.8), `wind_turn` (0.6) |
| Fists | `fist_idle` | `fist_barrage` (0.8), `fist_cross` (1), `fist_jab` (0.8), `fist_open_gate` (0.6), `fist_parry` (0.4), `fist_ram` (0.6), `fist_slam` (0.7), `fist_ultimate` (1.4), `fist_uppercut` (0.5) |
| Kicks | `kick_idle` | `kick_chase` (0.7), `kick_front` (0.4), `kick_round` (0.5), `kick_side` (0.5), `kick_sky` (1.5), `kick_sweep` (0.7), `kick_touch` (0.6), `kick_waves` (1) |
| Spear | `spear_idle` | `spear_charge` (1.4), `spear_double` (0.6), `spear_flurry` (1.1), `spear_lift` (0.7), `spear_parry` (0.4), `spear_sweep` (0.6), `spear_thrust` (0.5), `spear_wall` (0.8) |
| Staff | `staff_idle` | `staff_autumn` (1.9), `staff_back` (0.6), `staff_fall` (1), `staff_guard` (0.4), `staff_part` (0.8), `staff_smash` (0.6), `staff_step` (0.7), `staff_swing` (0.6), `staff_whirl` (1.3) |
| Dagger | `dagger_idle` | `dagger_cross` (0.6), `dagger_flurry` (0.9), `dagger_hidden` (1.5), `dagger_parry` (0.3), `dagger_rush` (0.5), `dagger_slash` (0.4), `dagger_spin` (0.5), `dagger_stab` (0.3) |
| Fan | `fan_idle` | `fan_brush` (0.4), `fan_dust` (0.7), `fan_flick` (0.4), `fan_gale` (0.6), `fan_open` (0.8), `fan_pines` (1.5), `fan_point` (0.5), `fan_shut` (0.8) |
| Knives | `knife_idle` | `knife_fan` (0.6), `knife_hop` (0.6), `knife_low` (0.4), `knife_parry` (0.4), `knife_ring` (0.7), `knife_sky` (1.4), `knife_throw` (0.4) |
| Needles and threads | `needle_idle` | `needle_bind` (0.8), `needle_draw` (0.7), `needle_pull` (0.8), `needle_thousand` (1.6) |
| Bow | `bow_idle` | `bow_shoot` (1.4) |

For everybody: `air_cut` (0.4), `broken` (2.7), `death` (2.4), `dodge` (0.4), `hit` (0.3), `idle` (2.5), `land` (0.3), `leap` (0.9), `lob` (1.2), `plunge` (0.6), `run` (0.9), `stagger` (0.6).

**Free to use:** `dagger_parry`, `fist_parry`, `knife_parry`, `lamp_parry`, `sabre_parry`, `spear_parry`, `staff_guard`, `sword_parry`. These 8 short guards belonged to the old parry and no move plays them now. `bow_shoot` and `lob` are only used by enemies.

Weapon models: Sword, Sabre, Dao, Spear, Staff, Dagger, Fan, Knife, Needle, Bow, and Arrow and Stone for missiles.

## 6. Gaps and ideas

### Who has what

| Effect | In the moves of | Through a 变招 of |
| --- | --- | --- |
| Pull | 裁云剑法, 扫叶棍法, 牵丝针 | 层云 (裁云剑法), 云海 (裁云剑法), 风卷 (朔风刀法), 落叶 (扫叶棍法), 蛛网 (牵丝针) |
| Wound | 朔风刀法, 藏锋匕法 | 灯会 (孤灯剑法), 见血 (藏锋匕法), 绞丝 (牵丝针) |
| Hold or lift | 踏浪腿, 破阵枪法, 听松扇法, 牵丝针 | 云手 (裁云剑法), 点睛 (听松扇法), 封脉 (听松扇法) |
| More against held enemies | 听松扇法, 牵丝针 | – |
| More in the air | 踏浪腿 | – |
| Frost | **nobody** | 风雪 (朔风刀法) |
| Waits and answers | 孤灯剑法, 听松扇法 | – |
| Gets behind | 藏锋匕法 | – |
| Missiles | 流萤飞刀, 牵丝针 | – |
| Creatures of ink | 扫叶棍法 | 群龙 (扫叶棍法) |
| Ends wounded enemies | – | 一灯 (孤灯剑法), 熄灯 (孤灯剑法), 封喉 (藏锋匕法) |
| Hurries 强 and 绝 | – | 不息 (朔风刀法), 穿花 (藏锋匕法) |

By weapon family:

| Family | Styles | 内劲 from – to | Has | Lacks |
| --- | --- | --- | --- | --- |
| 剑 sword | 3 | 50 – 60% | Quick, wide, and waiting | Missiles, holds in its moves, wounds in its moves |
| 拳脚 fists | 2 | 20 – 40% | Close and heavy, juggling | Pull, waiting, wounds, 内劲 above 40% |
| 刀 sabre | 2 | 10% | Slow and heavy, running | 内劲, holds, waiting, pull in its moves |
| 长兵器 long | 2 | 20% | Rows, sweeps | 内劲, wounds, waiting, getting behind |
| 短兵器 short | 2 | 20 – 50% | Behind and bleeding, shield and hold | Pull, missiles of its own |
| 暗器 hidden | 2 | 40 – 70% | Returning knives, threads | Wounds in its moves, anything at close range |

### What nobody covers yet

- **内劲 with a heavy weapon.** Sabres and long weapons are 80 to 90% 外功. A hero who puts points into 内息 has no such weapon, and 力道 heroes are mostly weak against 甲.
- **Frost as a style.** 寒汀宫 teaches ice, but none of its styles chills or freezes. Only the 内功 does.
- **Fire as a style.** 北朔营 is the same with its 赤曜诀.
- **Giving ground.** Several styles have one move that steps back. None is built on it.
- **From the air.** Leaping into a crowd is part of the game, but no style is made for it.
- **A bow for heroes.** The model, the arrow, a stance and one animation exist, only enemies use them.
- **Waiting with a heavy weapon.** Both waiting styles have light weapons that grow with 身法.
- **Help for friends.** No style heals, shields or strengthens anybody in a party.
- **Schools of two.** 北朔营 and 镇岳门 have two styles, the others three.
- **Unused parts.** `hold` by `frost`, the 变招 word `degrees`, and the eight free guard animations.

### Ideas for new styles

**These are ideas, not plans.** The names are newly made up for this list. Search each one before a release. "Data" means it can be played with what exists; own animations would still make it look better.

| # | Style (idea) | How it would play | Building blocks | Needs |
| --- | --- | --- | --- | --- |
| 1 | **问脉手 Pulse Seeker** | Bare hands, 80% 内劲. Taps three points, then one palm that counts for all of them | fists, `outer` 0.2; `hold` by `point`; `heldBonus` on the last stage; fist and `fan_point` animations | Data |
| 2 | **退潮刀 Ebb Sabre** | Steps back with every other cut, drags the enemy after it, then one flood forward | `dash` below 0, `safeMs`, `pull`, a strip as second stage | Data. The example in part 5 is its beginning |
| 3 | **薄冰刀 Thin Ice Sabre** | Light cuts that freeze, then one blow that breaks the ice. For 寒汀宫 | `hold` by `frost` on a middle blow, `heldBonus` on the last; 变招 with `chill` and `splash` | Data for freezing. Frost that builds up in the moves needs very little code |
| 4 | **铁闩枪 Barred Gate Spear** | Plants the spear and lets them come. A spear that waits | `answer` on the first stage with `spear_parry`, a strip as reply, `knock`, `around` | Data |
| 5 | **坠星枪 Falling Star Spear** | Leaps out of 强 and lands on the crowd. For heroes who like 轻功 | `safeMs` in flight, far `dash`, `circle` set ahead, `shock`; `sabre_leap` and `staff_fall` animations | Data. An own attack out of 轻功 needs a little code |
| 6 | **归雁弓 Homing Goose Bow** | Shoots through a row from far away, hops back, and calls the arrows home | `throw` with `Arrow`, `pierce`, `returns`, a wide fan; `knife_hop` to get away | Data to try it, with `bow_shoot` begun late so that it is quick. Two or three new animations to be good |
| 7 | **听雪伞 Snow Umbrella** | An iron umbrella: open it as a shield, spin it to throw off snow, close it to thrust | `answer` (missiles too), circle with frost, `heldBonus`; fan animations | New weapon model. Otherwise data |
| 8 | **垂柳鞭 Willow Whip** | A soft whip. Long strips that wrap round one enemy and pull it into the others | `line`, `pull`, `hold` by `thread`, `again` | New model that bends, and new animations. The rules are data |
| 9 | **墨鹤笔 Ink Crane Brush** | A scholar's great brush. Paints strokes on the ground, and cranes rise out of them | `spirits` in small numbers, `glyph`, `linger` in 变招, mostly 内劲 | New brush and crane models. Fields left by 强 itself need little code |
| 10 | **并蒂刀 Twin-Stem Sabres** | Two short sabres. Every cut comes twice, and the pace grows on one enemy | many windows, `same`, `ready`, `bleed` | Code for a weapon in the left hand, and new animations |
| 11 | **无弦琴 Stringless Zither** | Rings of sound around the hero. Weak alone, strong in a party | wide `circle` and `arc`, `knock`, almost all 内劲 | New model and animations. Helping friends needs code |
| 12 | **沉钟锤 Sunken Bell Hammer** | A bell on a long shaft. Every blow shakes the ground and rolls on through the crowd | `circle` set ahead, `shock`, `posture`, `splash`, a field after 绝; staff and sabre animations | New weapon model. Otherwise data. For 镇岳门 |

**Where to start (suggestion):** 问脉手 and 铁闩枪. Both are data only, and each fills a real gap: 内劲 that grows with a heavy family, and waiting with a long weapon.
