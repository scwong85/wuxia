# Builds

Twenty-four ways to put two styles, a 内功, attributes and 变招 together, measured with a computer player. The list is `tools/builds.json`; `tools/heroes.py builds` measures it.

## How to read the numbers

- One hero of level 20 with both styles and the 内功 at the second 突破, usual equipment and no 顿悟. Each build fought 5 times against the first boss at difficulty 4 and 5 times against the bandits of an ordinary room.
- **The computer player attacks steadily and dashes 80% of the blows. It does not plan.** It never waits for the right moment, picks no place to stand, and does not prepare one weapon for the other on purpose. Builds that ask for a plan (marked ●●●) are therefore stronger in good hands than here, and simple ones are shown at their best.
- With 5 fights, differences of less than about 15% mean nothing. Read the tiers, not the places.
- **Score:** 100 is the middle. Two parts are the time against the boss, one part the time against the crowd, and a little for the health that was left and for lost fights.

## The ranking

| | Build | Two styles | 内功 | Boss | Crowd | Health left | Score | Hard to play |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **S** | **流火** Flowing Fire | 流萤飞刀◎ + 薄冰刀法◎ | 赤曜诀 | 24 s | 12 s | 68% | 129 | ●●● |
| **S** | **连环** No End | 并蒂刺 + 系舟钩◎ | 饮锋诀 | 27 s | 12 s | 89% | 120 | ●●● |
| **A** | **同归** Together | 孤注刀法◎ + 扶醉拳◎ | 回镜功 | 27 s | 13 s | 82% | 116 | ●●● |
| **A** | **静写** Quiet Writing | 行草剑法◎ + 问脉手◎ | 养息诀 | 34 s | 9 s | 84% | 116 | ●● |
| **A** | **镇盘** Weight of the Board | 落子手◎ + 撼岳拳◎ | 磐岳功 | 32 s | 10 s | 90% | 115 | ●●● |
| **A** | **天罗** Net and Star | 牵丝针 + 坠星枪法 | 归墟诀 | 34 s | 10 s | 87% | 112 | ●●● |
| **A** | **踏雨** Treading Rain | 踏浪腿◎ + 听雨剑法◎ | 流岚诀 | 31 s | 11 s | 70% | 110 | ●● |
| **A** | **吐纳** Breathing the Mist | 夜雾砂◎ + 问脉手◎ | 养息诀 | 39 s | 9 s | 95% | 106 | ● |
| **A** | **病丝** Sick Thread | 牵丝针◎ + 裁云剑法◎ | 沉疴诀 | 35 s | 10 s | 72% | 105 | ●● |
| **A** | **吞潮** Swallowing Tide | 退潮刀法◎ + 藏锋匕法◎ | 归墟诀 | 35 s | 12 s | 87% | 105 | ●● |
| **B** | **冰河** Frozen River | 断江刀法◎ + 听松扇法◎ | 寒潭心法 | 30 s | 16 s | 81% | 103 | ●● |
| **B** | **火阵** Line of Fire | 破阵枪法◎ + 薄冰刀法◎ | 赤曜诀 | 31 s | 14 s | 67% | 102 | ●● |
| **B** | **血旗** Red Banner | 立旗枪法◎ + 朔风刀法◎ | 饮锋诀 | 33 s | 15 s | 90% | 101 | ● |
| **B** | **风回叶** The Wind Turns | 扫叶棍法◎ + 扶醉拳◎ | 回镜功 | 35 s | 13 s | 95% | 100 | ● |
| **B** | **同心** One Heart | 并蒂刺◎ + 孤灯剑法◎ | 见隙诀 | 33 s | 13 s | 70% | 99 | ●●● |
| **B** | **渡血** Ferry of Blood | 系舟钩◎ + 朔风刀法◎ | 饮锋诀 | 36 s (1 lost) | 11 s | 84% | 98 | ●● |
| **B** | **一隙** A Single Gap | 归雁弓◎ + 孤灯剑法◎ | 见隙诀 | 36 s | 13 s | 82% | 97 | ●● |
| **B** | **山门** Mountain Gate | 铁闩枪法◎ + 撼岳拳◎ | 磐岳功 | 28 s | 22 s | 90% | 97 | ● |
| **B** | **剑冢** Sword Grave | 离手剑◎ + 藏锋匕法◎ | 归墟诀 | 37 s | 13 s | 87% | 96 | ●●● |
| **B** | **夜雨** Night Rain | 听雨剑法◎ + 留影匕法◎ | 流岚诀 | 39 s (1 lost) | 9 s | 63% | 95 | ●● |
| **C** | **旗下箭** Arrows from the Banner | 立旗枪法 + 归雁弓◎ | 见隙诀 | 36 s | 18 s | 75% | 86 | ● |
| **C** | **掷病** Hurled Sickness | 抱石手◎ + 裁云剑法◎ | 沉疴诀 | 37 s | 17 s | 70% | 84 | ●● |
| **C** | **毒关** Poisoned Pass | 夜雾砂 + 铁闩枪法 | 沉疴诀 | 46 s (1 lost) | 11 s | 74% | 82 | ● |
| **C** | **霜星** Frost Star | 坠星枪法◎ + 断江刀法◎ | 寒潭心法 | 43 s (2 lost) | 13 s | 69% | 76 | ●● |

◎ this style is in accord (相合) with the 内功.

Against the boss the slowest build needs 2.0 times as long as the fastest, against the crowd 2.5 times. No build lost a fight against the crowd. Against the boss four of them lost one or two of their five fights, 霜星 the most. All of them can win both, so nobody can spoil a hero by choosing what they like.

## How each one plays

| Build | Attributes | 变招, the way at 突破 1 · 2 | In a fight |
| --- | --- | --- | --- |
| **流火** Flowing Fire | 悟性 40%, 内息 40%, 根骨 20% | 流萤飞刀: 聚萤 · 追星<br>薄冰刀法: 厚冰 · 呵气<br>赤曜诀: 焚心 | Catch the knives, burn from afar, step in only to break the ice. Fast and hard to reach |
| **连环** No End | 身法 50%, 力道 30%, 根骨 20% | 并蒂刺: 急管 · 连理<br>系舟钩: 倒刺 · 短缆<br>饮锋诀: 嗜血 | Two short weapons and no way between two enemies. No place to rest |
| **同归** Together | 根骨 50%, 力道 50% | 孤注刀法: 死地 · 快手<br>扶醉拳: 独酌 · 酒力<br>回镜功: 明鉴 | Pay with health, dash for a cup, give all of it back. A thin line to walk |
| **静写** Quiet Writing | 内息 50%, 悟性 30%, 根骨 20% | 行草剑法: 藏头 · 积墨<br>问脉手: 点死 · 寸进<br>养息诀: 养身 | Dash, cut, strong: a sign. Three points: a palm. Calm between them |
| **镇盘** Weight of the Board | 根骨 40%, 悟性 30%, 力道 30% | 落子手: 劫 · 厚势<br>撼岳拳: 寸劲 · 叠劲<br>磐岳功: 地裂 | Lay stones, walk them in with the fists, close the board |
| **天罗** Net and Star | 内息 40%, 力道 30%, 根骨 30% | 牵丝针: 绞丝 · 锁心<br>坠星枪法: 天火 · 望气<br>归墟诀: 吞海 | Tie, drag together, fall on them from above. No pair in accord |
| **踏雨** Treading Rain | 身法 50%, 内息 30%, 根骨 20% | 踏浪腿: 逐浪 · 踏燕<br>听雨剑法: 密雨 · 滴水穿石<br>流岚诀: 乘风 | Lift them with kicks, keep them up, let the rain fall on those below |
| **吐纳** Breathing the Mist | 内息 50%, 悟性 30%, 根骨 20% | 夜雾砂: 浓雾 · 细砂<br>问脉手: 点死 · 寸进<br>养息诀: 养身 | Stand in your own cloud and breathe; the palm waits for its three points |
| **病丝** Sick Thread | 内息 50%, 悟性 30%, 根骨 20% | 牵丝针: 绞丝 · 锁心<br>裁云剑法: 层云 · 流云<br>沉疴诀: 缠绵 | Tie them, sweep poison through all of them, pull the threads |
| **吞潮** Swallowing Tide | 力道 40%, 根骨 40%, 内息 20% | 退潮刀法: 暗流 · 漩涡<br>藏锋匕法: 掠影 · 封喉<br>归墟诀: 反噬 | Go back, pull them along, come in as a flood |
| **冰河** Frozen River | 力道 40%, 内息 40%, 根骨 20% | 断江刀法: 断流 · 沉刀<br>听松扇法: 点睛 · 封脉<br>寒潭心法: 碎玉 | The fan holds and chills, the sabre cuts into whatever they try. One blow, one ice |
| **火阵** Line of Fire | 力道 40%, 内息 40%, 根骨 20% | 破阵枪法: 穿云 · 点将<br>薄冰刀法: 厚冰 · 春汛<br>赤曜诀: 燎原 | The sabre gathers ice and scalds, the spear burns whole rows |
| **血旗** Red Banner | 力道 50%, 根骨 30%, 悟性 20% | 立旗枪法: 列阵 · 夺气<br>朔风刀法: 逐风 · 旋雪<br>饮锋诀: 长锋 | One banner, one place, everybody who falls there keeps it standing |
| **风回叶** The Wind Turns | 根骨 60%, 力道 40% | 扫叶棍法: 落叶 · 满地<br>扶醉拳: 千杯 · 乱步<br>回镜功: 明鉴 | Sway in the middle of them and let every blow sweep the others away |
| **同心** One Heart | 身法 50%, 悟性 30%, 根骨 20% | 并蒂刺: 相思 · 连理<br>孤灯剑法: 一灯 · 熄灯<br>见隙诀: 连隙 | Keep the beat; when it breaks, stand still for a second and strike once |
| **渡血** Ferry of Blood | 力道 40%, 身法 30%, 根骨 30% | 系舟钩: 收帆 · 短缆<br>朔风刀法: 逐风 · 不息<br>饮锋诀: 嗜血 | Hook the next one before the last one has fallen |
| **一隙** A Single Gap | 悟性 50%, 身法 30%, 根骨 20% | 归雁弓: 一箭 · 贯羽<br>孤灯剑法: 一灯 · 熄灯<br>见隙诀: 一线 | Far away until they come, then one still blow |
| **山门** Mountain Gate | 根骨 50%, 力道 50% | 铁闩枪法: 拒门 · 一夫<br>撼岳拳: 寸劲 · 叠劲<br>磐岳功: 不动 | Bar the way, stand behind it, and answer every blow with four of your own. Among the safest |
| **剑冢** Sword Grave | 身法 40%, 内息 30%, 根骨 30% | 离手剑: 钉影 · 双手<br>藏锋匕法: 见血 · 封喉<br>归墟诀: 反噬 | The sword stands in the ground and drags them together, the dagger is already behind them |
| **夜雨** Night Rain | 身法 50%, 内息 30%, 悟性 20% | 听雨剑法: 密雨 · 滴水穿石<br>留影匕法: 影刺 · 疾影<br>流岚诀: 追影 | Never stop with the sword until the rain is full, dash through, go back to the shadow with the other hand |
| **旗下箭** Arrows from the Banner | 悟性 50%, 力道 30%, 根骨 20% | 立旗枪法: 战鼓 · 夺气<br>归雁弓: 一箭 · 贯羽<br>见隙诀: 连隙 | Plant the banner, shoot from its edge |
| **掷病** Hurled Sickness | 内息 50%, 根骨 50% | 抱石手: 连珠 · 千斤<br>裁云剑法: 层云 · 流云<br>沉疴诀: 骤发 | Sweep poison, seize the sickest, hurl it into the rest |
| **毒关** Poisoned Pass | 内息 40%, 根骨 40%, 悟性 20% | 夜雾砂: 浓雾 · 铁砂<br>铁闩枪法: 拒门 · 长关<br>沉疴诀: 缠绵 | Fog in the pass and a bar in front of it. Slow, made for a party |
| **霜星** Frost Star | 力道 50%, 内息 30%, 根骨 20% | 坠星枪法: 连星 · 登高<br>断江刀法: 断流 · 沉刀<br>寒潭心法: 碎玉 | Leaps in, chills the whole landing, cuts the frozen ones |

## What to take for what

- **A boss:** 流火, 同归, 连环
- **A crowd:** 静写, 吐纳, 夜雨
- **Staying alive:** 吐纳, 风回叶, 山门
- **With friends:** 血旗 and 旗下箭 (the banner helps everybody), 山门 and 毒关 (hold the enemies where the others want them)

## What 相合 is worth

Each style was measured with the 内功 it is made for, once as it is and once with the effect of 相合 switched off (`tools/heroes.py accords`), three fights each against the boss.

- **On average the pair wins about 8% sooner** because of 相合 alone, on top of what the 内功 gives everybody. Single results swing by about 10%, so only the clear ones are named here.
- **Clearly stronger:** 冰火 (薄冰刀法), 同归 (孤注刀法), 血风 (朔风刀法), 病丝 (牵丝针), 火阵 (破阵枪法) and 镇盘 (落子手), 18 to 33%.
- **Shown as health, not as speed:** 血风, 瘴云, 同心, 镇盘, 吞潮 and 借力 also ended with about 30 to 60% more health left.
- **Not visible against one boss:** 御风 (踏浪腿) and 霜坠 (坠星枪法). The boss cannot be kept in the air, and 霜坠 chills whoever stands near. They are meant for crowds, which was not measured separately.
- Six pairs that had gained nothing (噬影, 霜坠, 御风, 渡血, 山鸣, 回春) got stronger numbers after this measurement. In a second look, again three fights each, only 山鸣 was clearly better, about 15% sooner. The other five stayed within chance, between 9% sooner and 6% later. 回春 was then lowered a little again, because single blows became too strong, and not measured once more.

## When each build is complete

Following the order in [story-beats.md](story-beats.md), without the arts a hero gets from their own school earlier.

| From | Builds |
| --- | --- |
| 溪山 | 一隙 |
| 双桥渡 | 连环, 吐纳, 病丝, 吞潮, 同心, 夜雨 |
| 云台 | 静写, 镇盘, 踏雨, 风回叶, 掷病 |
| 北境 | 流火, 同归, 天罗, 冰河, 火阵, 血旗, 渡血, 山门, 剑冢, 旗下箭, 毒关, 霜星 |
