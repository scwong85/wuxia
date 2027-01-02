# Wuxia action RPG: implementation plan

Dec 26, 2026

Build in ten milestones, starting with a browser performance test and then the battle engine. The first half of this plan says what to build and in what order. The second half defines the 内功, styles, schools and other content.

## The game

A fixed-camera action RPG in a grounded 武侠 world drawn in ink wash. You cut through crowds, then face bosses who fight like rival masters.

| Area | Decision |
| --- | --- |
| Fights | Hordes, plus duel-like bosses with a perfect dash and posture (架势) |
| Character | No classes; the equipped weapon decides which styles you can use |
| 内功 | Ten: five of the schools and five wandering ones; one active at a time, all can be mastered |
| Martial arts | Six weapon families with five styles each, 30 in all. Each has a basic attack, a strong attack and an ultimate that grow with mastery, and a small rule of its own (its signature) |
| Movement | Real 轻功 across rooftops, walls and water |
| Players | Solo, or online co-op for up to 4 |
| Platforms | Browser and PC, with Android later |
| Input | Mouse and keyboard, and controller; touch later |
| Assets | Free only; models and missing animation made in Blender |
| Order | Battle, progression, dungeons and schools first; story later |

## Technology

Use Godot 4.8 with typed GDScript. [Aurora Wood](https://github.com/scwong85/aurora-wood) already ships to browser, PC and Android from one Godot project, with four-player co-op. Its solutions save more work than three.js would.

Aurora Wood is a 2D game, so it does not prove that a 3D ink-wash crowd runs well in a browser. Milestone 0 tests that before anything else is built.

### What the browser version limits

Godot web builds use [WebGL 2 and the Compatibility renderer only](https://github.com/godotengine/godot-docs/blob/4.8/tutorials/export/exporting_for_web.rst). Use that renderer on every platform, so the game looks the same everywhere.

| Limit ([renderer table](https://github.com/godotengine/godot-docs/blob/4.8/tutorials/rendering/renderers.rst)) | What to do instead |
| --- | --- |
| No particle trails | Build brush strokes as ribbon meshes that follow the weapon |
| No normal buffer for screen outlines | Draw outlines with a slightly larger back-facing copy of each model |
| No compute shaders | Keep effects to meshes, particles and ordinary shaders |
| At most 8 decals on one mesh | Draw ink stains as pooled flat meshes |
| No C# on the web | Use GDScript throughout |
| Effects can stutter the first time they appear | Draw every effect once behind the loading screen |

### What to reuse from Aurora Wood

| Part | Where | Change needed |
| --- | --- | --- |
| Room codes and relay | `server/relay`, `scripts/net/party.gd` | New message list |
| Direct WebRTC lines with relay fallback | `scripts/net/direct_links.gd` | Little |
| Shared monsters with one owner | `scripts/net/shared_map.gd` | Adapt to 3D and faster melee |
| Keyboard, controller and touch actions | `scripts/core/settings.gd` | New action list |
| Saves with versions and backups | `SaveManager` | New save contents |
| Seeded dungeon runs | `DungeonRun` | Adapt to 3D rooms |
| Tests, bots and automatic builds | `tests`, `tools`, `.github` | New scenarios |
| Blender scripts | `art/render_scripts` | Export animated 3D models, not rendered pictures |

**Rules from day one**

- Keep combat rules free of nodes, so tests can run them without a screen.
- Check hits with simple arcs, capsules and lines, not physics overlaps. Aurora Wood already does this in 2D.
- Store styles, forms and 内功 as JSON, so new content rarely needs new code.
- Test the browser build at every milestone.

## Project structure

```text
data/
  weapons.json  neigong.json  schools.json  enemies.json  rooms.json
  styles/        one file per style, holding its moves and what the buttons do
scripts/
  core/          events, data loading, settings, saves
  rules/         damage, posture, qi, mastery (no nodes)
  combat/        fighter, form runner, hit checks, hit-stop
  neigong/       one small script per special rule
  enemies/       behaviour, attack turns, bosses
  movement/      running, dodge, 轻功
  net/           party, relay, direct links, shared arena
  dungeon/       run planner, rooms, doors, rewards
  view/          ink materials, strokes, splashes, camera, sound
  ui/
scenes/          arena, rooms, characters
art/blender/     scripts that build models and animation
tests/           unit, integration, co-op bots
tools/           test runner, performance scene, builds
```

`rules` never refers to `view` or `ui`. Combat sends events such as `hit_landed`; effects, sound and camera listen to them.

## Core systems

### Fighter

Players, elites and bosses share one `Fighter`, so any style can also be given to an enemy. Fodder use a lighter version.

| State | Can change to |
| --- | --- |
| Free | Everything |
| Attack | Next attack, dash or weapon swap, once the cancel time is reached |
| Dash | Attack near the end; the answer at once after a perfect dash |
| 轻功 | Air attack or landing |
| Hurt / broken | Free when finished; a broken fighter can receive a finisher |
| Down | Free when revived |

### What happens on a hit

1. The form runner opens the hit window and tests its shape against nearby fighters. Each target can be hit once per window.
2. The target checks its dash: perfect, ordinary or none.
3. The rules calculate damage and posture from the form, equipment and mastery.
4. The active 内功 applies its rule, such as frost or a pull.
5. The target takes the result and starts its reaction.
6. `hit_landed` is sent, and the view plays hit-stop, ink, camera and sound.

### Hit-stop

Each fighter has its own clock. Hit-stop sets that clock near zero for the listed time, then restores it. Never use Godot’s global `Engine.time_scale`, because it would slow the co-op game for everyone.

In a crowd one pause after the other looks like slow motion. So a blow on an ordinary enemy pauses for at most 110 ms unless it is a finisher, a hero who is struck for at most 70 ms, and a hero’s own pauses get shorter when many come in a row (`tires` in `FightClock.stop`). Bosses, elites and finishers keep their weight.

### Data files

A style names its weapon and rhythm:

```json
{
  "id": "tingyu",
  "name": "听雨剑法",
  "family": "sword",
  "school": "qingyan",
  "stance": "sword_light",
  "speed": 1.1,
  "stroke": "rain",
  "chain": ["tingyu.light1", "tingyu.light2", "tingyu.light3"],
  "forms": ["tingyu.1", "tingyu.2", "tingyu.3", "tingyu.4", "tingyu.5"]
}
```

A 内功 changes numbers and names one special rule:

```json
{
  "id": "hantan",
  "name": "寒潭心法",
  "ink": "#1F3F66",
  "modify": { "speed": 0.97, "posture": 0.95 },
  "rule": "frost_stacks",
  "ruleByTier": [{ "stacks": 5 }, { "stacks": 5, "slow": 0.3 }, { "stacks": 4 }, { "stacks": 4, "shatterArea": 2.0 }],
  "passive": { "dodgeWindowMs": 20 }
}
```

Rules may only act at five moments: form start, hit landed, hit taken, dash or answer, and kill. This keeps every 内功 compatible with every style.

### Default controls

| Action | Keyboard and mouse | Controller |
| --- | --- | --- |
| Move / aim | WASD / mouse | Left stick / right stick |
| Attack 攻 | Left click | X |
| Strong attack 强 | Right click | Y |
| Ultimate 绝 | Q | LT + RT |
| Dash 闪 | Space | B |
| 轻功 | Hold Shift | Hold A |
| Swap weapon 换 | Tab | RB |

## Implementation milestones

All work goes to the branch `test`. A pull request brings it to `main`, which publishes the website. Merge only when its automatic tests pass, the browser build works and you have checked the **Done when** line yourself.

### Milestone 0: browser proof

- [x] Create the Godot 4.8 project with the Compatibility renderer and threads off for web
- [x] Copy the test runner and automatic web build from Aurora Wood
- [x] Import one CC0 humanoid with idle, run and sword clips
- [x] Write a Blender script that adds one sword form to the same skeleton
- [x] Write the ink material: tone steps, paper grain and back-face outline
- [x] Build the ribbon stroke that follows a weapon tip
- [x] Add 30 animated enemies, a count slider and a frame-time display
- [x] Draw every effect once behind the loading screen

**Done when:** the scene holds 60 fps in your PC browser, the first hit does not stutter, and it runs on one Android phone.

### Milestone 1: combat arena

- [x] Input actions with a 150 ms buffer, for keyboard, mouse and controller
- [x] `Fighter` states, movement, dodge and soft aim
- [x] Form runner and data loading, with errors that name the broken file and field
- [x] Hit checks for arc, capsule, circle and line
- [x] Per-fighter hit-stop, knockback, flash, splash, camera kick and layered sound
- [x] Parry, posture and finisher against an attacking dummy
- [x] 听雨剑法 and 撼岳拳: a light chain and five forms each
- [x] Two weapon slots, with swap allowed at each form’s cancel time
- [x] Tuning panel that changes timing live and saves it back to JSON
- [x] Tests for hit windows, cancels, buffering, parry timing and swapping

**Done when:** you keep hitting dummies for 10 minutes because it feels good.

Decided while building:

- The tuning panel saves directly on PC. A browser cannot write files, so there it copies the JSON.
- `dodgeFromMs` is separate from, and earlier than, `cancelFromMs`.
- Forms store their 真气 cost, but nothing is charged until milestone 3.
- Move ids are the style and number, such as `tingyu.3`.
- A form holds a list of hit windows. Each window hits a target once.
- The hero carries 剑 and 拳脚.
- After the first play test, hit-stop became softer: it eases back to full speed, light hits only drag, and the early hits of a flurry do not stop anyone. Knockback starts at once. **Hit pause** in the arena compares soft, strong and off.
- 轻功 (Shift / A) stays unused until milestone 6.
- Characters and bamboo are coloured with muted mineral pigments inside ink outlines. A switch in the arena goes back to pure ink. Besides the hero and bandit there are a monk, a swordswoman and a heavy bandit, all built by `art/blender/build_characters.py`.

### Milestone 2: four-player co-op

- [x] Bring over the relay, room codes and direct links from Aurora Wood
- [x] Define messages: movement, form started, hit claim, hit result, enemy state, weapon swap, down and revive
- [x] Smooth other players’ movement and start their forms at the right moment
- [x] Show your own hits at once; let the room owner confirm damage
- [x] Hand enemies to another player when the owner leaves
- [x] Fade friends’ effects
- [x] Run four bots with delay and lost messages in the automatic tests

**Done when:** attacks feel instant to four players with 100 ms of simulated delay, and all four agree on which enemies are dead.

Decided while building:

- The game shares Aurora Wood's relay. The version text starts with `wuxia-`, so the two games never meet in a room.
- Direct WebRTC lines are on by default and can be switched off, because friends could find out each other's internet address.
- One game keeps the enemies (`SharedFight`). The attacker shows a hit at once and sends a claim, which the keeper settles once.
- A keeper that leaves is replaced at once, and one that is silent for 2.5 seconds, such as a hidden browser tab, is replaced too.
- A fallen hero is helped up in 3 seconds by a friend who stands close. When everybody is down, the fight starts again.

### Milestone 3: 内功 and mastery

- [x] 真气 cost, recovery and display
- [x] The five rule moments, then the five 内功
- [x] Ink colour and spread for each 内功
- [x] Four mastery tiers for styles and 内功, plus lasting passives
- [x] 裁云剑法, with its own stance and stroke
- [x] A test that runs every form with every 内功 and reports extreme damage

**Done when:** a friend can tell the two sword styles and the active 内功 apart by sight.

Decided while building:

- `Build` holds everything a fighter adds to a style (内功, mastery, passives, later equipment). `Power` carries it with each hit to the game that keeps the enemies.
- 真气: light hits give 5, a parry 12, and 5 return every second. Forms cost 10 to 20 and a 绝招 40.
- The style sets how the brush behaves (`brush` in its file), and the 内功 sets the colour and one of five ways to spread (`shaders/ribbon.gdshader`).
- `tools/balance.gd` prints what each form does with each 内功. A test fails when a form does more than 3 times or less than 0.3 times the usual for its price.
- 返璞归真 waits until the story, because it needs a scene of its own.

### Milestone 4: all six weapon families

- [x] 断江刀法, 破阵枪法 and 藏锋匕法
- [x] 流萤飞刀, with pooled projectiles that return
- [x] A parry animation and counter for each family
- [x] Swap attacks: the first hit after a swap gets a small bonus
- [x] Training screen listing every form and its controls

**Done when:** each family has a situation where you would choose it, and swapping between any two feels smooth.

Decided while building:

- A style names the weapon it holds, so two styles of a family can differ. The parry reward belongs to the family (`data/weapons.json`).
- Moves can carry more than a hit: `steady` (small hits do not stop it), `safeMs` (its own dodge), `turnMs` (ends behind the enemy), `pull`, `bleed` and `hold`.
- A swarm of knives spreads over a crowd: one target takes at most two on the way out and two on the way back.
- The first hit within 1.6 seconds of a swap does 30% more.
- `?scene=poses&clips=spear_sweep&weapon=Spear` shows any animation as a sheet of poses.

### Milestone 5: enemies and first boss

- [x] Three fodder types, with attack turns so only a few strike at once
- [x] Two elites with posture and one parryable special attack
- [x] Ink warnings for enemy attacks, always drawn on top
- [x] First boss, a master of 孤影剑法, with two phases
- [x] Enemy numbers and boss posture that scale from one to four players
- [x] A bot that fights each encounter and records its length

**Done when:** you lose to the boss, know why and want to retry.

Decided while building:

- Every place with fighting builds on `scripts/stage.gd`. Enemies are entries in `data/enemies.json`; `scripts/combat/mind.gd` decides what one does and `encounter.gd` lets waves in and hands out attack turns (two at once, one more for each friend).
- Warnings are painted on the ground in the exact shape of the attack. Amber can be parried; crimson with the seal 危 cannot.
- Small hits do not stop elites, and nothing but broken posture stops a boss. A finisher ends a phase of the boss, not the whole fight.
- The master raises his lamp (挑灯): hitting him then is answered. The player will learn the same form in 孤影剑法.
- With four players there are 2.5 times as many small enemies; elites and bosses have 3.1 times the health and 2.35 times the posture.
- After a defeat the game names the attack that ended it and what helps against it.
- `tools/trials.sh` lets the bot fight each encounter: 13 to 26 seconds for the small ones and 31 for the boss, attacking without a pause. Expect two or three times that by hand.

### Milestone 6: 轻功

- [x] Landing marker, leap and chained leaps
- [x] Water running, wall running and safe return points
- [x] Air attacks and landing attacks
- [x] Roof and tree fading
- [x] Enemy jump links, plus ranged behaviour for those that cannot follow
- [x] A small test village

**Done when:** you cross the village without touching the ground or fighting the camera.

Decided while building:

- Heights are plain numbers in `scripts/rules/terrain.gd`; layouts in `data/places` build both the picture and the ground one walks on. No physics engine is involved.
- Hold Shift or A for the marker, let go to leap. The marker snaps to the nearest spot that carries a person, up to 8.5 m away and 7 m up.
- Holding the button while running against a wall runs up it. Water is a hard border for everybody on foot, for dashes, lunges and knockback too: only a leap crosses it. Aimed at water, a leap goes on to the far bank. One that ends in water touches it for 0.45 s, in which the next leap can begin; otherwise the hero is back on the last dry place without harm.
- In the air, light attack cuts all around on the way up and dives as a heavy blow on the way down.
- Blows only touch people within 1.7 m of height. Arrows and knives climb towards their target and stop at walls.
- Bladesmen, the Night Walker and the Keeper leap after you. Spearmen and the Iron Tower pick up stones instead.
- Attacks and knockback never carry anybody over an edge or into water; walking and dodging carry over an edge, never into water.

### Milestone 7: dungeon loop

- [x] Seeded run planner with door choices
- [x] Ten bamboo valley rooms, covering all five room types
- [x] Equipment with traits, 秘籍 pages and separate loot per player
- [x] Rewards, inventory and equipment screens
- [x] Versioned saves with backup and export
- [x] A test that checks many seeds for dead ends

**Done when:** three runs in a row feel different and each improves your build.

Decided while building:

- The village from milestone 6 is home, where journeys start. Rooms and home are one scene, so a party travels together without loading anything.
- Nobody has to vote on a door: the first to stand in one leads the way. Whoever has not chosen a find yet gets the first one.
- A lone hero gets up once per journey. A party can always lift each other.
- Practice comes from hits that land, so a form is learned by fighting with its weapon. Defeat costs nothing that was found.
- Harder journeys first let more enemies strike at once and with shorter pauses, and only then add health.
- A save keeps the copy before it. A hero can leave as a file or as text, and saves from a newer version are left alone.

### Milestone 8: schools and full progression

- [x] Five schools: 拜师, 贡献, teachers and trial dungeons
- [x] Rival locks, leaving a school and 偷学 (since 0.19.0 a hero joins one school for good, and rivals only quarrel in the story)
- [x] Breakthroughs for higher mastery tiers
- [x] The six remaining styles, one at a time; 孤影剑法 reuses the first boss’s forms
- [x] Cliff monastery theme and a second boss
- [x] Balance report for every style with every 内功

**Done when:** two players reach clearly different builds after the same number of runs.

Decided while building:

- The masters of all five schools stand in the village. Go near one and press C.
- A trial is two rooms and a duel with the school's master, who fights with that school's own style. Each win is worth one breakthrough in an art of that school.
- A teacher also shows forms early for 贡献, and pages can be bought for silver, so nobody waits for luck.
- 踏浪腿 throws enemies into the air, where some kicks do more; 牵丝针 ties them up, and 收线 pulls 2.4 times as hard on whoever is tied.
- The fan's 开扇 waits for a blow or an arrow and answers it by itself.
- 流岚诀 was ahead of the other 内功 for every style, so its afterimage is weaker now. 朔风刀法 was too strong and 扫叶棍法 too weak at first.
- The bot wins four journeys in a row with each school it was given, and after four the heroes share neither style nor 内功. It attacks without a pause, so a person needs longer than its two to three minutes.

### Milestone 9: PC and Android

- [x] Windows download with display and control settings
- [x] Touch controls: stick, attack, form wheel, dodge, parry, 轻功 and swap
- [x] Lower-detail setting for phones
- [x] Android APK and save import
- [x] Credits and licence check for every asset

**Done when:** one hero can be exported from the browser and loaded on PC and Android.

Decided while building:

- Settings open with O, from the title or from the menu: full screen, v-sync, frame limit, detail, text size, sound and hit pause. Every key and controller button can be changed; two actions change places instead of sharing a key.
- On a phone the menu folds up, text is larger, and the forms' buttons show the first character of each form. Drawing a finger from 轻 aims the leap.
- Low detail draws 70% of the picture, without anti-aliasing, without the outline of houses and plants, without grass, and moves lesser enemies at 30 steps a second. Phones use it unless told otherwise.
- The build server builds and publishes only the browser version for now; `tools/package.sh` makes the Windows zip and the APK. The APK is signed with a test key; a shop needs one of its own.
- The build server took a hero out of the browser build as a file and had the PC game, the Windows download on a real Windows, and an Android emulator read it. The last two checks are switched off for now, with the downloads; `tools/android_check.sh` is still there. The hero must be the same to the letter. On Android it also played a fight.
- Credits are data, shown in the game with their licence texts. A test fails for any file in assets or addons without an entry.

### Milestone 10: attributes and two kinds of damage

**Status: all four steps are built in version 0.15.0 and wait for your play test.** The design is in "Progression" below. It comes before the world and more enemies, because the strength of enemies, equipment and areas depends on it. Each step can be played and merged by itself.

**Step 1: attributes**

- [x] `data/attributes.json` and `scripts/rules/attributes.gd`: five attributes, what a point gives, limits
- [x] Two points for each level, kept in the save; heroes from older versions get all their points at once
- [x] A page 属性 in the hero's book, made for a phone: spend, take back, and see what changes before confirming
- [x] Level and attributes can be set freely in the Training ground
- **Done when:** two heroes of the same level and style feel different to play.

**Step 2: 外功 and 内劲**

- [x] Every style says how its damage is shared and which attribute raises its 外功 (built with step 1, which needs it)
- [x] Enemies can resist one kind and be weak to the other, with a sign at their health bar
- [x] The two kinds travel with every hit in co-op
- **Done when:** changing the weapon for an armoured enemy is clearly better, and staying with the wrong one is still possible.

**Step 3: milestones of the attributes**

- [x] Three milestones for each attribute, each with an effect that can be seen
- **Done when:** you can tell from watching a fight what a hero has specialised in.

**Step 4: equipment and balance**

- [x] Equipment that gives attributes, and a comparison with what is worn
- [x] The bot fights with five typical heroes at levels 1, 10, 20 and 30, measured against the targets below; the five heroes are within about 1.25 times of each other against the boss, further apart in short fights (see "Measured balance")
- **Done when:** no attribute is a must and none is useless.

### Milestone 11: growing in a style and a 内功

**Status: built in version 0.12.0 and played: the pace of the levels, the chart and the duel for level 10 are approved. 密雨 and 斜雨 looked alike; since 0.12.3 one drums on a single enemy and the other falls as a wide curtain.** The design is in "Growth of styles and 内功" below.

- [x] Ten levels (重) in place of the bare four tiers; old saves keep exactly what they have
- [x] Practice for fighting well, a reserve in place of lost practice, and faster growth once one art is mastered
- [x] 变招: a choice of two at each 突破, for all 13 styles of that time (78 ways; 180 since version 0.19.0)
- [x] One choice for each 内功, and a passive that grows in three steps
- [x] The chart 经脉图 in the hero's book
- **Done when:** two heroes with the same mastered style can fight differently, and every session brings at least one new level.

### After milestone 9

Plan the story, towns and characters, using the finished combat and schools as the base.

More martial arts are planned here as well. Tried so far:

- 双龙出海, twin ink dragons, as another last form for 扫叶棍法. They leave the staff, part, hunt through everybody within 16 m and climb back around the hero. It is the staff's ultimate at the top tier, and one dragon the tier below (`move=saoye.dragons` lets it loose once in the Training ground). The move is `saoye.dragons`; its shape `spirits` names the creature, how many there are and how fast they fly, so another art can let loose another creature built in `art/blender/build_spirits.py`. The 内功 gives the colour.
- A simpler battle with six buttons: tried in the Training ground, approved, and since version 0.10 the only battle system. See "Six buttons" and "Perfect dash" below. It replaced the parry, the five form buttons and the 真气 cost of forms, which the notes of milestones 1 to 9 above still describe. Saves carry over: practice counts as before, and equipment that made forms cheaper or the parry easier now shortens waits and widens the perfect dash. Teachers sell lessons in place of forms. The strengths are first guesses, checked with a bot against the old system.

### What comes next (proposal, December 2026)

[docs/research-genre.md](docs/research-genre.md) compares the game with others. Fights and builds are its strength; what a fight is *about* is thin. Nine of its ten proposals need no world: goals of a room, traits of strong enemies, a first lesson that is played, rooms that take part, signs and joined arts in co-op, new kinds of 顿悟, vows, a gentler mode, learning from who beats you, own movements for the new styles. Nothing of it is decided.

### Slow phones

A frame longer than 0.1 s no longer slows the fight: it passes in several steps, up to 0.25 s (`Stage.STEP`, `Stage.HITCH`). What is held on the touch screen follows from the fingers alone, and the click that the engine makes of the first finger never counts as a held mouse button.

### Interface revamp (built, on `test`)

Wishes for the interface are collected in [docs/interface-revamp.md](docs/interface-revamp.md). It is built: five clear tabs, the bag with categories and sorting, a full size hero in the clothes they wear, hero creation, and one language at a time (Mandarin, or English by choice). Every text a player sees has both languages in `data/words.json`; the two never appear together. Playing alone, the fight waits while the settings are open; with friends in the room it goes on. The afterimage of 流岚诀 is a figure of mist beside the hero that repeats the stroke (`scripts/view/afterimage.gd`).

### Milestone 12: the script

The user's verdict on the first prologue (December 2026): the lessons are clear and there is not too much talking, but the storytelling is weak. Sentences are short and do not hang together, and the Mandarin reads like a machine translation.

- **Two scripts, not one and its translation.** The Chinese is written in Chinese, the way 金庸 tells a story; the English in English, the way Stephen King does. Events and choices are the same, sentences are not.
- **Read first, build later.** Each chapter begins as a text to read in `docs/script`, and goes into the game once the user has approved it.
- **First: the prologue,** [Chinese](docs/script/prologue.zh.md) and [English](docs/script/prologue.en.md), approved in its second version and **built into the game** (version 0.22.0). The user's notes on the way: the five offers were riddles and now say plainly what the school does, what it believes, how it fights and what its 内功 does; scenes now lead into each other. People may hint at what they hide, but whatever the player has to decide on is said plainly. The lines of the opening film are rewritten in the same voice. Next: all other talk in the world, and every new chapter.

What the new prologue script changed in the game:

- No fighting with the broom at the mill. The hero is empty-handed until the first weapon is borrowed at the Spring Trial; the lessons and the bout with 阿树 follow there.
- Two borrowed weapons can be carried at once, so changing between them is learned without the broom.
- Each master's weapon has its own passage on how it feels to a beginner, and each bout won has one too. (Until 0.24.0 every weapon felt familiar; playing showed that this gives the back story away. Now there is one small, deniable sign, and the hands remember only in the last fight.)
- **镇岳门 gets a weapon that can be seen: 铁护手 and 铁护腿,** iron gauntlets and leg guards. Both fist styles (撼岳拳, 抱石手) wear them, on both hands and both shins, in the hero, the school's pupils and 石长老. They are the school's weapon like sword or spear: lent at the Trial, shown in the hero menu, found and improved as gear, set with stones. "Bare hand" goes from the texts of the school. Built as one skinned model, `Guards` in `people.glb`, which bends with the limbs while the sleeves are tied under it; a dull clank (`contact_iron`) lies over the blow. 踏浪腿 wears it too; 扶醉拳 and 问脉手, which need open hands, do not. The strength of the styles stays as it is.
- **Five bouts, one with each master's weapon,** and nothing else in hand. No 内功 at the Trial.
- Longer speeches come page by page (`text` as a list; a page that begins with `~` is told, not spoken).
- `edition` in `opening`: whoever is in the middle of an older prologue starts the new one, with their experience kept.
- The errand up the creek comes after the trial, with borrowed weapons in hand.
- **After the user's first play test** (0.24.1): 阿树 was in the last fight, but began in front of the stage, pale like the chorus, and walked off into the crowd. Now 阿树 stands on the stage from the end of the first wave, never leaves it (`stage` of a band), keeps the usual clothes, and has a sign overhead that also points the way. The five masters stand before the stage, one line and one view for each; the book and the bowl can be seen (`carries`), and the stage has a creek behind it instead of a wall. On a controller A speaks, picks up and enters when something is near and no fight is on; Start only opens the book.
- The first playthrough took less than 10 minutes, not the planned half hour. To be measured again by playing; five bouts and more to read make it longer.

## Design reference

The sections below define the content and rules that the milestones build.

## Battle engine

Every attack is built from three layers: the form supplies the move, the style supplies its rhythm, and the active 内功 changes how it lands.

```json
{
  "id": "tingyu.3",
  "name": "斜风入帘",
  "clip": "sword_dash_thrust",
  "hitWindowMs": [120, 190],
  "cancelFromMs": 240,
  "shape": { "type": "capsule", "length": 3.2, "radius": 0.5 },
  "damage": 1.2,
  "posture": 10,
  "qi": 15,
  "hitStopMs": 50,
  "knockback": 1.0,
  "vfxByTier": ["rain_1", "rain_2", "rain_3", "rain_4"]
}
```

**Six buttons:** attack plays the style’s chain. The strong attack waits 6 to 8 seconds and the ultimate 45 to 55; every hit makes both waits shorter, and each weapon keeps its own. 真气 is only for 轻功. One press of the strong attack plays every stage that the tier of the style has opened; a dash cuts it short.

| Tier of the style | What it adds |
| --- | --- |
| 初窥门径 | A chain of three, a strong attack, an ultimate, and an answer after a perfect dash |
| 登堂入室 | Another strong attack right after a dash, and a wider ultimate |
| 炉火纯青 | A fourth blow, a longer strong attack, and an ultimate that fills the field |
| 登峰造极 | The full strong attack, a stronger answer, and the ultimate at its height |

The rules are in `scripts/rules/kit.gd`; each style says in `"arts"` which moves it uses.

**Weapon slots:** every character carries two weapons and can swap mid-combo, once a form reaches its cancel time. The combo continues with the new weapon’s style, and only the weapon in hand can use its attacks.

### 打击感 starting values

These are first guesses to tune by feel in the arena.

| Family | Hit-stop, light / heavy (ms) | Character of the hit |
| --- | --- | --- |
| 拳脚 | 30 / 80 | Fast chains; the enemy’s body snaps back |
| 刀 | 65 / 120 | Heavy chop with a long follow-through |
| 剑 | 40 / 85 | Clean cut; the ink line opens a moment later |
| 长兵器 | 70 / 130 | Wide reach; groups are thrown in the swing direction |
| 短兵器 | 30 / 80 | Rapid stabs with a sharp final hit |
| 暗器 | 15 / 60 | Almost no pause on throw; a crisp pop on impact |

Each hit plays together: hit-stop, white-ink flash, directional knockback, small camera kick, ink splash and three sound layers (swing, contact, body). Limit camera kick when many enemies are hit at once.

**Responsiveness**

- Buffer inputs for about 150 ms.
- Let dodge cancel most recovery frames.
- Turn attacks gently towards the nearest target in the aimed direction.
- Start light attacks within about 100 ms of the button press.

### Perfect dash

There is no parry. A blow that lands within 180 ms of the dash does no harm and makes the attacker stumble, and for 1.3 seconds the strong attack is a free answer. The timing is the same with every weapon; only the reward differs. The answer stays a press of its own, so that the player chooses between striking back and getting away.

| Family | Reward |
| --- | --- |
| 拳脚 | Redirects the attacker and opens a throw |
| 刀 | Heavy posture damage |
| 剑 | Instant thrust in reply |
| 长兵器 | Pushes back everyone in front |
| 短兵器 | Slips behind the attacker |
| 暗器 | Knocks projectiles back; melee attackers are pinned briefly |

孤影剑法 and 听松扇法 wait for the blow: their strong attack answers it by itself. Crimson attacks can be dashed past and answered, but the attacker does not stumble.

### Enemies

- **Fodder:** one or two hits, exaggerated reactions, and only a few attack at once.
- **Elites:** a posture bar and one attack worth learning.
- **Bosses:** weapon users with readable attacks and a phase change. Breaking posture opens a finisher.
- **Since 0.19.0, fifteen more:** seven animals with their own skeletons (`art/blender/build_beasts.py`: wolf, boar, python, leopard, tiger, moon bear, heron) and eight people of the road, among them a shield bearer, a drummer who strengthens friends and a healer. [docs/enemies-design.md](docs/enemies-design.md) lists them with fifteen further ideas.

## Five 内功

Each 内功 changes a few numbers, adds one rule and recolours the ink. The move stays recognisable but plays differently.

| 内功 | Nature | What it does to every form | Example: a sword thrust | Passive once mastered |
| --- | --- | --- | --- | --- |
| 赤曜诀 | 阳, fierce (vermilion) | More posture damage; every third hit bursts | The tip explodes behind the target | Posture damage +5% |
| 寒潭心法 | 阴, cold (deep blue) | Hits slow; five stacks freeze, and the next heavy hit shatters | Leaves a line of frost on the ground | Longer dodge window |
| 磐岳功 | Heavy, steady (ochre) | Slower attacks that small hits cannot interrupt; heavy hits send a shockwave | Becomes a slow lunge that pushes a crowd | Maximum posture +5% |
| 流岚诀 | Light, swift (pale green) | Earlier cancels, and an afterimage repeats part of each hit | Dash through, and the afterimage thrusts again | 轻功 costs less 真气 |
| 归墟诀 | Drawing inward (violet black) | Hits pull enemies closer; damage taken charges the next strong attack or ultimate | Drags the target onto the blade | Recover a little 真气 on kills |

- Only one 内功 is active, but every mastered one keeps its passive.
- Changing 内功 takes a moment outside combat, so it is a build choice and not another combo button.
- Mastery of a 内功 changes only its rule, never the moves; those belong to the style. Each tier is a milestone (`milestones` in `data/neigong.json`):

| 内功 | 登堂入室 | 炉火纯青 | 登峰造极 |
| --- | --- | --- | --- |
| 赤曜诀 | Bigger bursts | Bursts leave burning ink | A burst on what burns sets off another |
| 寒潭心法 | Ice holds longer | Shattering chills everybody near | Four layers freeze |
| 磐岳功 | A wider wave | A strong attack shields for a moment | Nothing interrupts the ultimate |
| 流岚诀 | A stronger afterimage | A perfect dash returns 真气 | Two afterimages |
| 归墟诀 | A stronger pull | Hits return 真气 | The ultimate lets go of nearly twice what is stored |

- Opposing natures and 走火入魔 can come later, once these are fun.

### Five wandering 内功

*Built in version 0.18.0. Numbers are first guesses, checked with the bot.*

The five above belong to an element and add something to every blow. These five have no element, so their ink is neutral, and they leave the moves alone: they work on the hero and on the course of the fight. No school teaches them. They are found or shown by somebody on the road.

| 内功 | What it is about | The player | 登堂入室 | 炉火纯青 | 登峰造极 | Passive once mastered |
| --- | --- | --- | --- | --- | --- | --- |
| 养息诀 Tended Breath | Lasting: every 5 s of a fight a breath returns 1.4% health and 8 真气 | stays unhurt between two breaths | Undisturbed breaths are 60% deeper | A perfect dash draws a breath; each shortens the waits | At full health a breath guards | 1% health every 10 s of a fight |
| 见隙诀 Seeing the Gap | 会心: 18% of blows do +60% | dashes perfectly, then strikes with the strongest move | After a perfect dash the next blow is 会心 | Up to 15% more 会心 while unhurt | 会心 +75%, and it shortens the waits | 会心 +4% |
| 回镜功 Returning Mirror | Turning harm back: losing 10% of health strikes back with 0.8 of a blow, and every 10 s a perfect dash raises a mirror that turns the next blow away by itself | stays close and lets the enemy come | More strikes back, the mirror holds 7 s | A turned blow hits everybody near | It turns two blows | A little harm strikes back |
| 沉疴诀 Slow Sickness | Attrition: up to 5 layers of poison | spreads blows over many, then calls the poison out | 8 layers, each makes the enemy's blows 2.5% weaker | 强 or 绝 calls out 5 layers or more at once | Poison passes on | +4% to the poisoned, bleeding, chilled or held |
| 饮锋诀 Drinking Edge | Momentum: each kill +6% damage and +2% 会心 for 12 s, up to 3 times; 破 counts twice | hurries from one enemy to the next | Up to 5 times | Blows return health | Fades layer by layer; a kill at the peak readies 强 | A kill returns 1.5% health |

- **会心** adds up from blow to blow, so the rate is exactly the promised one and long dry spells cannot happen. There is still no luck in avoidance.
- **Deeds in place of a master:** each asks for its own deed at a 突破 (breaths drawn, blows of 会心, blows turned, poisoned enemies felled, kills at the peak), or for 秘籍 pages. They grow at full speed.
- **Healing and breaths need a fight.** Four seconds after the last blow they stop, so waiting is never worth it. Poison and wounds never kill by themselves.
- **For now** they lie in the sample world: 养息诀 from the monk after the letter, 见隙诀 from the woodcutter, 饮锋诀 from the young bandit (or in the valley, if he was handed over), 沉疴诀 in the Bamboo Sea, 回镜功 on a rock at the foot of the mountain. They move once the world is designed. `learn:<id>` gives an art in a talk or task, `"art"` in the finds of an area, and `knows:<id>` asks for one.
- **Measured** against the boss at level 20 with one hero, 4 to 7 fights each: all ten 内功 need between 31 and 40 s. 回镜功 is the safest by far (92% health left) because the bot dashes well; watch it in play.

**What each of the ten asks of the player**

| | Rhythm | Best against | Weak when |
| --- | --- | --- | --- |
| 赤曜诀 | Many hits, count to three | Groups that stand close | Enemies stand apart |
| 寒潭心法 | Build up, then one heavy hit | One dangerous enemy | Slow weapons |
| 磐岳功 | Strike through the enemy's blow | Crowds of small hits | Fast duels |
| 流岚诀 | Never stop | Duels, long chains | Single heavy hits |
| 归墟诀 | Take a blow, give it back doubled | Scattered groups | You are never hit |
| 养息诀 | Clean play, long fights | Bosses, whole journeys | The fight is short |
| 见隙诀 | Dash, then the largest blow | Duels | You are hit often |
| 回镜功 | Let them come | Strong single attackers | Archers, crimson attacks |
| 沉疴诀 | Touch everybody, then finish at once | Crowds and long duels | Enemies fall at once |
| 饮锋诀 | From kill to kill | Waves | A lone boss that does not break |

## Martial styles and forms

**Built in version 0.19.0:** five styles for each weapon, 30 in all. [docs/styles-design.md](docs/styles-design.md) describes them, [docs/martial-arts-guide.md](docs/martial-arts-guide.md) has every move, [docs/builds.md](docs/builds.md) ranks builds, and [docs/story-beats.md](docs/story-beats.md) collects ways to find each art in the story.

- **Signature:** every style has one small rule that asks the player a question, such as "can you keep the rain falling?" for 听雨剑法. It shows beside 强 as dots or a ring. Rules live in `scripts/signatures/`, texts and numbers under `sign` in the file of the style.
- **相合, accord:** with one certain 内功 active, and both past their first 突破, the signature does something more (`accord` in the same file). Each 内功 has three such styles. The ring at 强 turns gold.
- **Learning:** a school teaches the two styles of its one weapon, 暗器 is taught by nobody, the other twenty are found. Without a teacher an art grows at full speed, and a 突破 asks for the deed of its signature or for 秘籍 pages.
- **Same weapon:** a hero may wear two styles of one weapon. The first style of a new weapon should come with a scene that puts the weapon into the hero's hand.

| Weapon | From the school | Found |
| --- | --- | --- |
| 剑 | 听雨剑法, 裁云剑法 | 孤影剑法, 行草剑法, 离手剑 |
| 刀 | 断江刀法, 薄冰刀法 | 朔风刀法, 退潮刀法, 孤注刀法 |
| 拳脚 | 撼岳拳, 抱石手 | 踏浪腿, 问脉手, 扶醉拳 |
| 长兵器 | 破阵枪法, 铁闩枪法 | 扫叶棍法, 坠星枪法, 立旗枪法 |
| 短兵器 | 藏锋匕法, 留影匕法 | 听松扇法, 并蒂刺, 系舟钩 |
| 暗器 | | 流萤飞刀, 牵丝针, 归雁弓, 落子手, 夜雾砂 |

The names are newly written and avoid the 金庸 techniques I know of. Search each one before any public release. The seventeen new styles use animations of the older ones; own animations can follow.

## Ink-wash look and effects

The world stays grounded because the effects are brushwork: a sword form leaves a huge ink stroke, not a laser beam. This lets 绝招 fill the screen without turning the game into 仙侠.

- **Surfaces:** shade in 3–4 ink tones with a paper grain that stays subtle in motion.
- **Outlines:** thick and thin like a brush, strongest on characters so they read from a distant camera.
- **留白:** distance fades to blank paper. This suits the style and reduces what must be drawn.
- **Colour:** keep the world nearly monochrome. Reserve strong colour for 内功, danger warnings and loot.
- **Trails:** ribbons with a dry-brush texture that break up at the end.
- **Impacts:** ink splashes that stain the ground, then fade.

**Effects by mastery**

| Tier | What the player sees |
| --- | --- |
| 初窥门径 | One thin stroke |
| 登堂入室 | Thicker stroke with splashes |
| 炉火纯青 | Layered strokes in the 内功 colour |
| 登峰造极 | Full brush painting around the character, with a calligraphy accent |
| 返璞归真 | Optional final form: one quiet stroke, a pause, then the whole scene splits |

Enemy attack warnings must always draw above player effects, especially in co-op.

The style decides the shape of the stroke, and the 内功 decides its colour and how it spreads. Thirteen stroke sets and five ink treatments then cover all 65 combinations.

## 轻功

Precise jumping is hard to judge from a fixed angle, so the game should help with landings.

- Hold the button to show a landing marker on valid ground, rooftops, branches or water.
- Release to leap; chain leaps while 真气 lasts.
- Leaping and running up walls drains 真气. A leap that falls short of the bank returns you to the nearest safe point, without death.
- Roofs and trees fade to an ink outline when they hide a character.

## Schools

Each school stands for one weapon. It teaches one 内功 and two styles. A hero joins one school at the start and stays; the arts of the others come later through the story.

| School | Character | Weapon | 内功 | Styles |
| --- | --- | --- | --- | --- |
| 青檐阁 | Elegant scholars | 剑 | 流岚诀 | 听雨剑法, 裁云剑法 |
| 寒汀宫 | Reclusive river sect | 刀 | 寒潭心法 | 断江刀法, 薄冰刀法 |
| 镇岳门 | Mountain monks and labourers | 拳脚 | 磐岳功 | 撼岳拳, 抱石手 |
| 北朔营 | Former frontier soldiers | 长兵器 | 赤曜诀 | 破阵枪法, 铁闩枪法 |
| 无灯巷 | Night-time informants | 短兵器 | 归墟诀 | 藏锋匕法, 留影匕法 |

- **拜师:** joining gives the first style and the 内功, cheaper training and the school's trial. It cannot be taken back.
- **贡献:** dungeon goals earn standing, which pays for styles, lessons and breakthroughs.
- **Arts of other schools:** 秘籍 pages found on journeys teach them, without joining. Later the story decides who shows them to whom.
- **Heroes from older saves** keep every art they know and every school they joined.
- **Co-op:** friends from all schools play together.

## Progression

| Layer | How it grows | What it gives |
| --- | --- | --- |
| Character level | Fighting | A little health and damage, and two attribute points (milestone 10) |
| Attributes | Spending points | The kind of fighter: see "Attributes" below |
| Style mastery | Using that style | Longer chains, more stages, greater ultimates |
| 内功 mastery | Fighting with it active | Its rule improves; its passive stays forever |
| 秘籍 | Dungeons, bosses, schools | New styles, 内功 and mastery breakthroughs |
| Equipment | Dungeons and bosses | Numbers and traits, such as a wider strong attack |

Higher mastery tiers need a breakthrough as well as practice: a 秘籍 page, a teacher or a duel. Repeating easy fights is then never the best route.

What each layer decides, so that they do not do each other's work: **style** the moves, **内功** the added effect, **attributes** the strengths of the body, **equipment** the fine tuning.

### Attributes

*Milestone 10, step 1 is built. All numbers are first guesses.*

A level gives two points, so a hero of level 30 has spent 58. One attribute takes at most 40, so everybody chooses at least two.

| Attribute | Each point gives | At 40 points |
| --- | --- | --- |
| **力道** Force | 外功 of heavy weapons +1%, posture damage +0.8% | +40%, +32% |
| **身法** Agility | 外功 of light weapons +1%, perfect dash window +0.75 ms, attack speed +0.2%, 轻功 cost −0.7% | +40%, 180 → 210 ms, +8%, −28% |
| **根骨** Constitution | Health +1.5%, own posture +1%, damage taken −0.3% | +60%, +40%, −12% |
| **内息** Breath | 内劲 +1%, most 真气 +1, 真气 recovery +1% | +40%, 100 → 140, +40% |
| **悟性** Insight | Waits of 强 and 绝 −0.4%, damage of 绝 +0.8% | −16%, +32% |

A level by itself gives damage +1% and health +2%, in place of +2%, +3.5% and 真气 recovery +1% up to version 0.10. The rest now comes from points.

**Rules**

- **No luck in avoidance.** No attribute, 内功 or equipment gives a chance to dodge. 身法 makes the perfect dash easier, and the player still has to do it. 破, the answer and the finisher are the critical hits everybody has. 会心 exists only through 见隙诀 and 饮锋诀, and its rate is kept exactly, without lucky or unlucky rows.
- **真气 stays only for 轻功.** 内息 lets a hero leap further and more often, and strengthens 内劲; no attack costs 真气.
- **Shares add up, they do not multiply.** Level, attributes and equipment go into the same sum (`Build.extra`), so no lucky combination runs away.
- **Limits for the whole hero,** whatever the source: perfect dash window 215 ms (an ordinary dash protects for 230 ms, and must stay different from a perfect one), waits −35%, attack speed +20%, damage taken −40%, 轻功 cost −50%.
- **Points can be taken back** in the village, free of charge while the game is being built. Later perhaps for silver.
- **Nobody has to choose.** A button "Suggested" spends the points to suit the weapons in hand.

Four heroes of level 30 without equipment, compared with version 0.10 (damage ×1.58, health ×2.02 for everybody):

| Hero | Points | Damage | Health | Also |
| --- | --- | --- | --- | --- |
| Heavy sabre | 力道 40, 根骨 18 | ×1.65 | ×1.85 | Posture damage +32% |
| Swift dagger | 身法 40, 悟性 18 | ×1.61 | ×1.58 | Window 210 ms, waits −7% |
| Silent needle | 内息 40, 身法 18 | ×1.62 | ×1.58 | 140 真气, 轻功 −13% |
| A bit of all, with a sword | 12 · 12 · 12 · 11 · 11 | ×1.40 | ×1.76 | Window 189 ms, waits −4% |

### Growth of styles and 内功

*Built with milestone 11. All numbers are first guesses.*

**Should there be a skill tree?** Not a large one. The arts grow by being used, and at a few moments the player chooses between two directions. On the screen it looks like a small tree; there are no points to spend in it.

| Way | For | Against |
| --- | --- | --- |
| Straight line, as today | Easy to understand | Everybody's 听雨剑法 ends the same |
| Large tree with points | Many builds | Hard to read on a phone, many tiny bonuses, 13 trees to balance, and a second kind of points beside the attributes |
| **Line with a few forks** | Each choice changes how a blow looks and works; three choices already give eight versions of a style | Every fork needs its own effect |

So there are two kinds of growth that feel different: **attributes are chosen** with points from levels, **arts are practised** by fighting with them.

**Ten levels (重)**

| Level | Tier | What it brings to a style | What it brings to a 内功 |
| --- | --- | --- | --- |
| 1 | 初窥门径 | 攻 of three blows, 强, 绝 and the answer | Its rule |
| 2, 3 | | Damage and posture damage +2.5% each | Its effect +2% each |
| **4** 突破 | 登堂入室 | 强 after a dash, wider 绝, **变招 for 强** | First milestone, a third of the passive |
| 5, 6 | | +2.5% each | +2% each |
| **7** 突破 | 炉火纯青 | Fourth blow, longer 强, great 绝, **变招 for 攻 or the answer** | Second milestone, **its one choice**, two thirds of the passive |
| 8, 9 | | +2.5% each | +2% each |
| **10** 突破 | 登峰造极 | Full 强, stronger answer, highest 绝, **变招 for 绝** | Third milestone, the whole passive |

Practice needed for each level: 0, 40, 80, 120, 210, 310, 420, 620, 850, 1100. Levels 4, 7 and 10 stand where the tiers are today, so nothing is lost or given away in old saves. A hero who already passed a 突破 may make its choice at once.

**变招: two ways for each 突破**

One way is for duels, the other for crowds or movement, so neither is simply better. The choice can be changed in the village, free of charge. Example, 听雨剑法:

| At | For duels | For crowds |
| --- | --- | --- |
| 4: 强 | 密雨: after the thrusts, five quick drops at one enemy | 斜雨: a wide curtain of rain that reaches further and passes on to those beside |
| 7: 攻 | 滴水穿石: each blow at the same enemy is stronger than the last | 连雨: the fourth blow sweeps all around |
| 10: 绝 | 倾盆: half as strong again on the strongest enemy, weaker on the others | 满城: the rain follows the hero for a few seconds |

They stand under `ways` in the file of each style, as changes to moves that exist. `scripts/rules/ways.gd` lists what a way can do, and `scripts/combat/way_art.gd` does it: more hits, another shape, passing on to neighbours, more against a lone or wounded enemy, and what goes on after 绝. That keeps 13 styles × 6 affordable, and new styles can begin without any.

**One choice for each 内功,** at level 7. It changes only the added effect, never the moves:

| 内功 | One way | The other way |
| --- | --- | --- |
| 赤曜诀 | 燎原: bursts are much wider | 焚心: fire burns deeper in one enemy |
| 寒潭心法 | 坚冰: ice holds longer | 碎玉: ice breaks sooner and harder |
| 磐岳功 | 地裂: the wave runs further | 不动: the shield lasts longer |
| 流岚诀 | 追影: the image strikes harder | 乘风: hits after a leap leave an image too |
| 归墟诀 | 吞海: pulls from further away | 反噬: harm taken is stored faster |
| 养息诀 | 养身: breaths return more health | 养气: more 真气 and shorter waits |
| 见隙诀 | 一线: rare and far stronger | 连隙: often and a little weaker |
| 回镜功 | 明鉴: far more harm strikes back | 静水: the mirror stays longer and answers harder |
| 沉疴诀 | 缠绵: lasts longer, weakens more | 骤发: strikes harder when called out |
| 饮锋诀 | 长锋: the edge stays longer | 嗜血: blows return more health |

Every learned 内功 keeps its passive, now a third of it at each 突破. Trying another 内功 is then never wasted.

**How practice is earned**

- Hits and kills as now, for the style in hand and the active 内功.
- Fighting well counts more: an answer after a perfect dash 3, a finisher 3, breaking a posture 2, a room without being hit 10.
- Fights far below the hero's level count half.
- Practice beyond a missing 突破 goes into a reserve of up to one level, in place of being lost. After the 突破 it counts at once.
- 触类旁通: once one style has reached level 10, all other styles grow 50% faster, so a second weapon does not mean starting over. The same for 内功.
- Lessons, 心得 rooms and the tea house stay.

**How a 突破 is reached**

| 突破 | Ways |
| --- | --- |
| Level 4 | A 秘籍 page, the teacher for 贡献, or a trial won |
| Level 7 | The same, but two pages |
| Level 10 | A duel with the school's master, using this art. An art without a teacher: its third deed, or four pages |

**How it is shown:** one chart for each art, 经脉图: ten points along a line through a painted figure, the three 突破 as large points where the line forks. A filled point is reached, a red one waits for a 突破. Touching a point tells what it brings, with a button that shows the move.

**Decided:** 变招 can be changed freely outside a fight. Level 10 always needs the duel, and four pages for who has no school to duel in.

**Pace so far:** a bot with a new hero reached level 6, 7, 8 and 9 in its first style after one, two, three and four runs through the bamboo forest.

### 外功 and 内劲

Every blow is partly 外功, the weapon, and partly 内劲, the inner force. The style decides the shares; the family decides which attribute raises its 外功.

| Family | 外功 / 内劲 | 外功 grows with | Styles that differ |
| --- | --- | --- | --- |
| 刀 | 90 / 10 | 力道 | |
| 长兵器 | 80 / 20 | 力道 | |
| 拳脚 | 60 / 40 | 力道 | 撼岳拳 80 / 20 |
| 剑 | 50 / 50 | 身法 | 孤影剑法 40 / 60 |
| 短兵器 | 80 / 20 | 身法 | 听松扇法 50 / 50 |
| 暗器 | 60 / 40 | 身法 | 牵丝针 30 / 70 |

- What a 内功 adds, such as a burst, a shattering or a shockwave, is all 内劲.
- An enemy can be **armoured (甲)**, which takes 30% off 外功, or **guarded (罡)**, which takes 30% off 内劲. Such an enemy takes 15% more from the other kind. Most enemies are neither.
- Nobody is immune, and posture damage is never resisted: breaking posture always works, and a broken enemy loses its protection until it recovers.
- A small seal beside the health bar shows it. First candidates: 铁塔 and 金刚 armoured, 武僧 and 空明方丈 guarded. A boss may change from one to the other with its phase.
- Later, not now: the natures 阴 and 阳 of the 内功 against each other.

### Milestones of the attributes

As with 内功, growth should be seen and not only counted. The third milestone needs most of a hero's points. First ideas:

| Attribute | 10 points | 20 points | 35 points |
| --- | --- | --- | --- |
| 力道 | A finisher also strikes everybody near | Enemies thrown into others knock them over | Breaking a posture sends out a shockwave |
| 身法 | The first blow after landing is a heavy one | A dash leaves an image that enemies strike at | A perfect dash slows everybody near for a second |
| 根骨 | A finisher gives back some health | Every 8 s one small hit does not interrupt | Once in each room, a deadly blow leaves 1 health |
| 内息 | 内劲 +10% while 真气 is above half | A swap lets off the effect of the 内功 | The last blow of 绝 carries that effect twice |
| 悟性 | A finisher makes 强 ready | The bonus after a swap counts for three hits | A perfect dash also readies the other weapon's 强 |

### Equipment

- Each piece can favour an attribute, such as +3 身法, up to +10 for one attribute from everything worn. These points count towards milestones and may pass the limit of 40.
- The present traits stay. A robe is the place for resisting what enemies do.
- Before wearing, the book shows what changes, in the words of the buttons: 强 +6%, health −20.

**Each style paints with its own hand** (version 0.24.0, packages 1 and 2 of [the effects review](docs/effects-review.md)):

- `paint` in a style's file says what falls (`falls`, one of `InkRain.KINDS`), what stays on the ground (`trace`, one of `InkMarks`), a fixed touch of colour (`touch`: only 孤注刀法, 藏锋匕法 red, 朔风刀法, 薄冰刀法 white) and, for some, `hit`, `quiet` and `cloud`.
- `brush` may name a `form` (see `RibbonPath.FORMS`), an `edge` colour, `late` or `echo`. A stroke with a `path` is drawn along a way of its own (`BrushPath`: a gate bar, a wave, a petal, the eight strokes of 永) in place of the weapon's.
- `InkLines` draws straight lines between two places or fighters: ropes, threads, beams, chalk. All pictures come from `art/make_marks.py`.
- The first blow of a style still starts within 100 ms (sabres 130). A style's own rhythm stretches what comes after the blow, and damage follows, so its strength stays.
- The web renderer keeps the numbers of small pictures as half floats. `InkPool` counts time from a start that moves along; do not hand it the bare clock of the game.
- After any change of a style run `tools/guide.py`.

**Own movements, visible mastery and choices, creatures and voices** (version 0.25.0, packages 3 to 5 of the review):

- No two styles share the movement of a 绝. The seventeen new ones, and nine first blows, are in `art/blender/ultimates.py`; each of their blows lands on a `hitWindowsMs` of the greatest form, so moving a hit means moving a key there too. Hits, damage and times did not change.
- `StylePicture` paints what mastery and choices add; it only shows, in every game of a party alike. Mastery 1 is the bare stroke, 4 brings the trace on the ground, 7 the second motif (`paint.second`), 10 the whole picture in 绝 with a small echo in the last blow of 攻 (`paint.full`). A 变招 has its picture in `show`. All three are recipes: *where* (`one`, `all`, `near`, `front`, `lane`, `feet`, `round`) and *what* (an upright picture, a trace, falling things, a line). See the head of `scripts/view/style_picture.gd`.
- `InkStands` holds the upright pictures (`assets/textures/stands.png`, from `art/make_marks.py`), all in one draw call. The larger, the paler, so that enemies can be seen through them.
- `Creatures` are for show: geese for 归雁弓, the great fish 鲲 for 踏浪腿 (`paint.creature`). The dragons of 扫叶棍法 strike and stay in `Spirits`. Not more than about eight kinds in all.
- Each style has a voice, `assets/sounds/style_<id>.wav`: soft under 攻, clear with 强 and 绝.

**Two weapons, and each decides its style** (version 0.23.0, asked for by the user):

- The equipped page has two places for weapons, one for each set (第一套, 第二套: weapon and style together, 换 changes between them). Every weapon is of one of the six kinds, and a set can only use styles of the kind it holds. **One weapon is enough for two styles of its kind** (version 0.23.1): a set without its own weapon shares that of the other, with all its numbers and stones. An empty set can also use 拳脚.
- A weapon without a learned style can be worn. The style page then says that no suitable style is known for it, and the hand is left out of the fight. If neither hand has a style, the hero cannot attack.
- A change of weapon puts the best known style of that kind into the hand. Changing hands moves weapon and style together. When a shared weapon is replaced by another kind, the other hand takes it over.
- Numbers, traits and stones of a weapon count only while its own hand is in use, so a second weapon does not double them.
- Learning a style also gives a 寻常 (simple) weapon of its kind if the hero has none, and so does selling the last one. It cannot be sold or taken apart, so nobody is stuck.
- 70% of found and sold weapons are of a kind the hero has learned; made weapons always are.
- Older saves: weapons without a kind get one the hero can use, and each style in a hand gets a weapon that suits it.
- The kind stands in `kinds` of `data/gear.json` and as `family` on the item. The look in the hand still comes from the style, so 扶醉拳 and 问脉手 show nothing.

**Chapter 3** (version 0.45.0, asked for by the user; all five steps of `docs/arc-1-chapter3-play.md`):

- Four new lands: the library at night, Paper Creek (`Sluices`: the water goes where you send it), the Book-Airing Cliff (`Winds`, `Glide`) and the roofs in the rain. Under the book tower lie the lower stacks (`LowerStacks`).
- **Four Roofs** (`FourRoofs`): who stands where comes from a fixed plan for each watch, so every game of a party sees the same. The tide only says which watch and who has been struck. The notice board offers the same piece again with `again`, in four different nights.
- **The man with the ruler** (`RulerFight`): `Fighter.cut` holds the moves that are cut out. Their buttons are blank paper, on the phone and on the screen. Never the plain attack or the dash.
- A place may say `aloft`: then whoever arrives is set down on the highest thing up to there, and not on the ground inside a house.
- Two named pieces with a rule of their own: the aunt's shoes and **Hush**: who is struck from behind can't call the others for four seconds.
- Meals may last longer than one journey (`lasts`).
- Answers of a scene may have an `if`, as those of people do.

**Portraits** (version 0.46.0, asked for by the user; `docs/portraits-plan.md`, prompts in `docs/portraits-prompts.md`):

- [x] 11 portraits with 6 expressions: nine people of the story, the player as a man or a woman. Shown only while that person really speaks, never on told pages.
- [x] A small face beside captions, with a switch in the settings. One Voice speaks with a face that has lost its colour.
- [x] All eleven sheets are cut and in the game (66 pictures). Silhouettes stay as the stand-in for anybody new.
- [x] Jiu's hood, the mender's cap and the aunt's kerchief also on their 3D figures.
- [x] A new hero is the man or the woman of the portraits; clothes, colour and name are free. Old heroes keep their face until they choose.
- [x] Five main people and 18 villagers look as the story describes them.

**The map of the world** (on `test`, asked for by the user):

- [x] It fills the page, and 13 places lie apart, each on the side to which its gate leads. River, hills and bamboo are drawn pale behind them.
- [x] An area with `on_map` has no place of its own (the library at night, the riverboat, the brickyard, the blue door, the cellar): one walks in by its door. Only places behind roads that are open now can be chosen, and nobody leaves a quest by the map (`World.open_from`). Places that no road joins (the first villages, in old saves) are on "The other map".
- [x] **Every new land needs a `map` spot of its own:** `tests/integration/test_world_map.gd` fails when two places touch, in either language.

**The Bamboo Sea** (on `test`, step 1 of `docs/arc-1-chapter4-play.md`):

- [x] **Thickets:** `Terrain.canes` is a grid with one stalk to a cell (about 8,000 in this land). A cell is a wall until its stalk is cut. `full` in the zone data makes a strip tight whatever the noise says.
- [x] **`Stalks`** (land rule, tide code 400000): what is cut falls the way it was struck and hurts whoever lies in its line. An old one that falls over a gully becomes a floor, and the crossing is part of the tide code, so a party shares it. Wasted ones grow again. At most 40 fall or lie at a time.
- [x] **`SitDuel`** and **`AnswerDuel`**: set pieces may answer to buttons that are pressed while the hero is kept still (`SetPiece.resisted`).
- [x] **Seven events**, each a set piece of its own; `SetPiece.stalk_fell` tells them what came down where.
- [x] `Shoots.hurt` is what a thing of the land does to an enemy: half for an elite, a fifth for a boss.

**Fine figures** (version 0.47.0, asked for by the user):

- [x] The man and the woman of the portraits as finely modelled figures on the hero page, the bag and the first page of the book (`FineHero`); in the world everybody keeps the light body. A tap comes close to the face.
- [x] All six cuts of clothes, all dyes and everything worn can be seen on them; weapons are held at rest. Heroes with a face of their own look as before.
- [x] To make them again: `python3 art/fine/sculpt.py <folder>`, `python art/blender/build_fine.py <folder> game`, `python3 art/fine/paint.py <folder>`. About 35,000 triangles, one of the two loaded at a time.

**The herd, the kennel and the net wives** (version 0.44.0, asked for by the user; the last events of `docs/arc-1-chapter2-play.md`):

- **New bodies:** Mastiff and Buffalo, built by `art/blender/build_beasts.py` like the other animals.
- **`Herd`** (White Reeds): seven buffalo that nobody can hurt. Noise makes them run in one of 32 directions, away from the hero; the direction is part of the tide code, so every game of a party sees the same run. Ordinary raiders fall at once, somebody big loses half.
- **`Kennel`** (Old Camp Valley): opened by a hero, the dogs are friends for 90 seconds and hold enemies (`be_held` with a thread); opened by their master's whistle, they are his second band.
- **`NetWives`** (The Landing): a net falls where it was thrown and catches whoever is there, thrower's sister included; three racks can be cut. Two sisters feel 45% of a blow while free, 220% in a net, and a net takes 40% of their posture.
- **Held heroes** (net, dog, web, chain) tear free: every press takes 230 ms from what holds them.
- `_keep_here()` of a set piece keeps a band on its ground, so that knockback never carries a fight away from what belongs to it.
- **Bean** cooks something else at every visit: `Story.visits` counts visits to the library, and the condition `guest:2/7` asks for the remainder.
- **Measured** with a bot of middling skill, at the level of each land: herd 13 s with the shout, 18 to over 60 s without; nets 12 to 24 s with them, 46 to over 60 s without; kennel about as long either way, but no health lost with the dogs, and 0.5 to 1.5 times all health without.

**The Army's Cellar, That Summer and Thirty-One Names** (version 0.43.0, asked for by the user; S7, S1 and S6 of `docs/arc-1-chapter2-play.md`):

- **The cellar** (`cellar`, an inside zone) has four rooms in a row. `CellarRoom` is what they share: a door that is a solid until the room is over, a tide code per room, rewards of the first time (`gives`) and of every later one (`again`). `RationScale` (sacks that must add up to nineteen), `RiceHeaps` (foes under the rice; a blow brings one out broken), `Millstone` (a roller that goes over heroes and foes alike), `GrainChutes` (a guard who feels 40% of a blow until a chute buries him). Rooms are set up again when the game is started again, like bands.
- **That Summer** counts flags that begin with `summer_`. The Lowest Water counts `low_asked_` now: its old prefix `asked_` also matched a flag of chapter 1, so its first step could pass by itself, and choosing chapter 2 again forgot that flag.
- **Thirty-One Names** is a riddle without a fight: `NamelessGrave` offers only the names that somebody has told the hero (`remembers_`).
- **Gifts:** the effect `gift:x` gives what `gifts` in `data/world.json` says, for good and once. The first is 10 真气.
- **The Shoes** make Ah Shu hit harder whenever he comes along as a companion. No quest of chapter 2 takes him along, so it is first felt in chapter 3.
- **Not built then:** the net wives, the kennel and the buffalo.

**The second half of chapter 2** (version 0.42.0, asked for by the user; steps 4 to 6 of `docs/arc-1-chapter2-play.md`):

- **Three Carts** (`Carts`): an escort on either of two roads, the reeds or the new land `ridge`, whose sides fall away (`abyss`). Who helps depends on earlier choices: Luo's wall of shields, his men at their gates, the people with the shovels. The whole state is one tide code, so it can be shared. Only enemies within 24 m of the carts stop them.
- **The Landing** (`landing`) has a river that comes and goes: `Tides`, switched on by `tides` in a zone (edges, refuges, boats with a low and a high place). A growing shape in `Terrain` has `within`, the cells that it may ever touch. At high water the bed is swift water, boats are floors, heroes are carried to a refuge for 6% of their health, and foes who fight there are swept away and count as beaten.
- **Events:** `StuckBoat`, `SwimChest`, `MudBell`, and `Echoes` for both the pool and the dry well: copies that do what the hero did some breaths ago and can only be hit by each other.
- **Quiet scenes that are played:** `RiverBreath` (hold and let go of attack with the river), `Crossing` (thirty-four men walk past, nothing can be fought), `ThreePoints` (close three points on a man who must not be hurt; teaches 问脉手). `keeps_still()` of a set piece keeps the hero in place.
- **Two endings:** what the hero tells the mender (`told_mender`) leads to `Visitors` (each finished sentence takes one of three memories, `saved_boots`, `saved_rope`, `saved_snow`) or to `GirlGuard` (the oar with 103 strokes).
- A step of a task can have `if`: it is passed over by whoever chose otherwise.
- Clothes with a dye of -1 are gray, and nobody can choose them: they belong to the men in gray.
- **Not built then:** the net wives, the kennel, the buffalo and the army's cellar.

**The Ones Who Were Taken** (version 0.41.0, asked for by the user): whoever loses some of the forty walkers can win them back. Feng asks for it, also when the quest was finished in an older version. In a hideout southeast of the ring (`takers`, fixed, there only as long as the quest runs) as many people as were lost, six at most, sit tied to a post (`Captives`). One cuts them loose one by one, before the fight or in the middle of it, and each freed walker knocks a raider over with a shovel now and then. It pays what the better ending of Next Town Over would have paid on top, and sets `column_all` for the three carts.

**After the first play of chapter 2** (version 0.40.2):

- The button "Notes" on the quest page never worked: a `Callable` of a page that nobody kept. The book keeps the page now, X switches between the two, and a test presses the buttons.
- Next Town Over explains itself: the aunt and the meeting say why a ring helps, the steps say what to do, and the sign stands over the raider to strike (打) and no longer over his victim (救). Whoever lost some of the forty hears it from Feng.
- `sterner` in a zone or a band makes its enemies as many levels stronger, and from 4 on one more strikes at once. White Reeds 4, Old Camp Valley 5, Big Luo 3, the raiders around the walkers 2. Measured with a bot of level 10 with grown arts: a group used to cost it about 10% of its health, now 20 to 30%.

**The map has a button** (version 0.40.1, asked for by the user): `map` is an action like the others, M and D-pad up, and both can be changed in the settings. Whoever had given that button away keeps it, and the map takes a free one. The small map shows which button it is.

**The Old Camp Valley** (version 0.40.0, asked for by the user; step 3 of `docs/arc-1-chapter2-play.md`):

- Land has heights now: solids of the kind `level` are terraces that carry everything on them (`Terrain.relief`), `stakes` are palisades that nobody leaps over. There are three ways to the last tent: the gate, the ledges of the western cliff, and the cook's hole in the fence.
- `Watch` is the rule of this land: bands with `eyes` see exactly what the wash of ink before them shows (`shaders/sight.gdshader`), up to the next wall or terrace edge. In it a hero is noticed little by little. After that there are 8 seconds until the gong, which calls the two nearest bands. The first blow on somebody who has noticed nobody does 2.4 times the damage. Who knows the password can say it.
- Bands can walk a `round`, stand at `places` and turn their heads. While they have noticed nobody they stand like people on a long watch, not like fighters.
- `LuoFight` (Unpaid): before each order a flag goes up. Whoever strikes the flag bearer in time turns the order round, and Luo stands open. Otherwise shields, arrows or a closing ring follow. The last flag lies in the grass for the hero to pick up. A bot of skill 0.7 at level 9 wins in 37 s with the flags, and falls when it only hits Luo.
- Events with rules of their own: `Overheard`, `LogRoll`, `Bouts`, `Paces`. All set pieces share one number for the party (`tide`), so each has its own range.
- A land has `known` kinds in `data/world.json`: half of what drops there is one of them, and kinds marked `local` drop nowhere else.

**Chapter 2 begins: the White Reeds** (version 0.39.0, asked for by the user; the plan is `docs/arc-1-chapter2-play.md`, this is its step 2):

- A land can have a rule of its own. Here it is `reeds` in `data/zones.json`: {apart, share, wide, trails}. `Zone` lays about 13,000 clumps on a grid and keeps roads, trails and pieces free. They are `Rushes`: one MultiMesh for each 20 m, drawn by `shaders/reeds.gdshader` (wind, and up to 12 places where they shake), without an outline.
- `Reeds` keeps the rule: whoever stands in cover (`Breakables.covers`, two clumps in a cell of 2 m), further than 4.6 m away and not about to strike, is not drawn and has no bar, sign or dot on the map, but the stalks shake. It works both ways: `Band` sees a covered hero from 55% of its sight. What is cut stays cut; only the last 700 stubs are kept.
- `March` (Next Town Over): forty people of whom only those near are drawn (26, or 14 with low detail). They follow a line that grows from post to post. Raiders go for four invisible companions in the line, and each that is worn down is one person dragged off. Striking the people does not help. Nobody can fail: at least 16 stay, and all forty give more. In a party the tide carries posts, losses and the end, and a friend turns a post by standing at it.
- Events with rules of their own, one class each: `Scarecrows`, `HideAndSeek`, `MatBeat`, `ReedFire`. What the hero can do with their hands there comes from `SetPiece.at_hand()` and is on the same button as talking, also in a fight. A zone's `always` are pieces that it is never without.
- A chapter can say what it takes for granted (`before`: tasks done, flags), so that one can begin with it. A zone has a `tier` to begin from (2 here).
- Bots of skill 0.3 to 0.6 at level 7 and 8 bring 36 to 38 of the forty home in two and a half minutes and never fall.
- The page of a chapter counted at most 0.05 s for each picture and stood for a minute on slow machines. That also stopped the website build of 0.38.0. It counts up to 0.25 s now.

**Fights with a trick show it, arts explain themselves, the story keeps notes** (version 0.38.0, asked for by the user):

- `LeadMark` is the one mark for whoever begins in a fight with One Voice: a gold band, a ring on the ground, a gold outline, everybody else pale. Off the screen a gold sign points there. Gold is used for nothing else in a fight, red stays "a blow is coming".
- The first time a trick comes, nobody else strikes. After two falls the right way is said in plain words (`SetPiece.trick`), before all other captions. Whoever hits the wrong one hears so.
- `ArtGuide` shows everything about one style or 内功: advice from `data/usage.json` (written by hand in both languages), its rule, each move with power, reach and waiting time from the data, the 变招 and the 相合. The page of the arts ("How to use") and the practice panel use the same. A new style needs an entry in `usage.json`; the data check says so.
- A new art gets a page of its own (`LearnedPanel`, on `test`): name, what it does, how it is used, and "Use it now" for a 内功. It waits until no fight or talk goes on. Until somebody has looked at the art it is `fresh`: a red number on the book and the word "New" beside it. Both are for what is learned while playing, not for what a chapter's start brings.
- With a controller the left stick also enters a column of text without a button and reads on in it (`PadFocus`): the page moves as long as no button near by is left in that direction. The right stick moves the column in which the focus is.
- How much of the script is told and not said, and how that changes: `docs/dialogue-pass.md`. Done so far: the prologue and Yan's map. `Acting` moves the people of a scene, the hero speaks with their own portrait, and what is read stands on paper (`TalkPanel.Kind`).
- `Notes` (札记) stand in the quest page: what the hero met on the main story that does not fit together, and the doubt it left. They are `notes` in `data/world.json` and follow from the flags of the story, so nothing more is saved.
- `ChapterCard` is the page between two chapters. A chapter has a `motto` (its epithet) and a `painting`; the effect `card:<chapter>` shows it, and a `go:` right after it happens behind the page. The next chapter needs only its entry and `card:two` in the scene that ends chapter 1.

**Scenes show whom they tell about, and calm people look calm** (version 0.37.1, asked for by the user):

- `art/blender/build_poses.py` makes `poses.glb`: twelve clips without a model for what people do when nobody fights (sit, eat, drink, write, sit on the floor, stand with folded arms, lower a weapon and so on). `Person.live(clip)` takes one up with all that belongs to it: a stool, chopsticks, a cup, and the weapon put away. "broken" is only for the beaten.
- In `data/world.json` a person's `clip` is how they stand in general and `ease` how they stand where a place says `stays`. `seat` says what they sit on: a stool, or "bricks".
- A scene waits, at most 90 frames, until the bands near what it shows have come (`Journey._still_come`). A band whose scene has yet to be told is there already and `waits`. While a scene stops the game, heroes and companions lower their weapons.
- A band can stand in line: `rows` is how many side by side, `head` where the first of them stands.

**Levels fit the large lands** (version 0.36.0, asked for by the user):

- `HeroRecord.xp_for`: 66 × (level − 1)^2.4 − 26, so that level 2 comes at 40, where the prologue needs it. Chapter 1 ends at level 7 on the roads and 9 with everything; Arc 1 at 13 to 15. Before the next chapter is built, add up its experience the same way.
- `HeroRecord.teaches`: enemies more than five levels below the hero give a fifth less for each further level, down to a tenth.
- Saves have version 2. Older ones are read with their level and share kept (`xp_from_before`); a game older than 0.36.0 refuses the new ones without touching them.
- Pages are only sold and found for arts that the hero knows (`within_reach`). Arts of other sects come from people and places.

**The best grade comes late** (version 0.35.1, asked for by the user):

- `chances` in `data/gear.json` holds the chance of 良品, 珍品 and 绝品 for each difficulty. Luck, as for a chest, makes the better grades likelier but opens none: 绝品 begins at difficulty 3.
- A chapter in `data/world.json` names the best grade that can be found in it (`finest`) and the highest difficulty that shops and smiths work for (`goods`), whatever the level of the hero. Chapter 1: 珍品 and 2. **Every new chapter needs both.**
- What chapter 1 holds, and its levels: [chapter 1 guide](docs/arc-1-chapter1-guide.md). The same for chapter 2, with what to look at when testing: [chapter 2 guide](docs/arc-1-chapter2-guide.md). More items, stones and named pieces for all arcs: [item plan](docs/items-plan.md), approved; steps 1 (levels) and 2 (stones) are built.
- Chapter 4, **step 1 of 5 built** (the Bamboo Sea, the man at the bridge, Lone Shadow, seven events), with what to look at when testing: [chapter 4 guide](docs/arc-1-chapter4-guide.md). The plan: [chapter 4 as a game](docs/arc-1-chapter4-play.md), with its script in [Chinese](docs/script/arc1-chapter4.zh.md) and [English](docs/script/arc1-chapter4.en.md). Next: the cutters' hill, Goose Fall, Uncle Qiao and Cricket, the night of the drums.
- Chapter 3, built, with what to look at when testing: [chapter 3 guide](docs/arc-1-chapter3-guide.md). The plan: [chapter 3 as a game](docs/arc-1-chapter3-play.md), with its script in Chinese and English. Two new lands (water that is steered, wind that carries), a night of rain on four roofs, and the answer to where the flood was.
- Chapter 2, built: [chapter 2 as a game](docs/arc-1-chapter2-play.md). Three lands with a rule and events of their own, five rules for fights with a trick, and the repairs to Aunt Jiu's mark and the Kiln Master in chapter 1.

Built: a piece can carry +2 to +5 of an attribute, up to 10 from everything worn, and these count for the milestones. 软甲 holds off 外功 and 道袍 内劲. The bag says when a change brings or costs a milestone.

### Targets for the balance

Measured with the bot, at the level that an area is meant for:

| Fight | Target |
| --- | --- |
| Ordinary enemy | 2 to 4 hits |
| Elite | 8 to 15 seconds |
| Boss | 35 to 50 seconds |
| Best against worst sensible hero | At most 25% apart in time |
| Right against wrong kind of damage | About 30% faster, never a must |

A difficulty should first add behaviour, then protection of one kind, and health last.

### How it is built

- `HeroRecord` keeps the points spent, and works out the free ones from the level. Old saves load as they are.
- `Attributes` turns points into the names that `Build.extra` already knows (`posture`, `perfectMs`, `speed`, `leapCost`, `life`, `mostPosture`, `harm`, `qiGain`, `wait`, `ultimate.damage`). New are only `outer`, `inner` and `mostQi`.
- `Power` carries the share of 内劲 beside the damage, and `Damage.health` asks the target for its protection. Hits sent to friends grow by one number, so all players need the same version, as now.
- Milestones of the attributes hook into the same five moments as the rules of the 内功.

### Open questions

1. Are five attributes right on a phone, or would three (力, 身, 气) be clearer?
2. May points be moved freely for good, or should a choice weigh something later?
3. Are 甲 and 罡 enough for now, or should 阴 and 阳 come with them?

### Measured balance

`tools/heroes.py` plays five typical heroes at levels 1, 10, 20 and 30 against bandits, an elite and a boss; `styles` and `inners` compare every style and every 内功. Each style has a `might` in its file (0.6 to 1.6) that evens out what those fights show. Against the boss at level 20 the fastest and slowest style took 23 and 84 s before any of this, and roughly 28 and 46 s after.

The five heroes against the boss, slowest divided by fastest (target 1.25), as measured in version 0.16.0 with 3 to 5 fights each: 1.25 at level 1, 1.22 at level 10, 1.27 at level 20 and 1.25 at level 30. It was up to 1.6 before. One fight varies by a few seconds, so these numbers are good to about 0.1.

Short fights still differ more: 1.4 to 2.8 against the elite and 1.7 to 2.3 against bandits, with only two fights each. The heavy sabre is slow against the armoured elite at low levels, and running from one enemy to the next counts for much. Weapons are meant to differ in a crowd, so this is left until enemies and styles are final. The bot plays hidden weapons badly, so 牵丝 may be stronger in good hands than it measures.

`tools/heroes.py insights` measures the 顿悟. Against the boss one alone changes the time by at most a sixth, and eight together shorten it by about a third, so stacking does not run away.

## Dungeons

A run is a random chain of handmade rooms from a shared seed, ending in a duel boss.

- **Rooms:** horde, elite, 轻功 crossing, treasure and rest. Every combat room uses height or water.
- **Choice:** after each room, pick between two doors that show their reward type.
- **Themes:** begin with a bamboo valley and a cliff monastery.
- **Difficulty:** higher tiers add enemy behaviour before adding health.

### 顿悟: choices that last one journey

Built as a framework, with fourteen samples. A room can offer three 顿悟; one is taken and stays until the journey ends. They change how a style behaves, whichever style is in hand.

- `data/epiphanies.json` writes each like a 变招 (the same effects, `Ways.EFFECTS`) for a `part`: `basic`, `strong`, `answer`, `ultimate`, `any`, or a moment that no style owns: `dash`, `swap`, `land`.
- `needs` asks for another one first, `families` limits it to some weapons, `borrow` lets the 强 of the other weapon follow, and `strike` makes a blow of a dash, a swap or a landing.
- `Epiphanies.join` adds them to the chosen 变招: factors multiply, amounts add up. `Build` carries them, so friends see them too.

## World

Built as a framework. The areas, people and tasks in it are placeholders. A first draft of the real world, with story and map, waits for review in [docs/world-design.md](docs/world-design.md). Three fresher worlds, found by mutation, stand beside it in [docs/research-world.md](docs/research-world.md). The user chose the third, 空座, with ideas of their own; the draft of the story is [docs/story-bible.md](docs/story-bible.md) (first arc, draft: [arc-1.md](docs/arc-1.md)).

- `data/world.json` holds everything. An area is a place from `data/places` with a spot on the map, `exits` to other areas (each with a way back) and `gates` where a journey begins. An exit can be closed until its `needs` hold.
- People stand in an area and `talk`: the first part whose `if` holds is spoken, with answers and what they bring (`then`).
- Tasks have steps with a goal: visit an area, talk to somebody, win a dungeon, defeat enemies, break or carry things, hand them over, lead somebody, or a flag. What a hero did before counts. One marked `story` is shown first.
- The words for conditions, effects and goals are listed at the top of `scripts/rules/story.gd`, and `DataCheck.world` finds mistakes in them.
- `Story` is saved with the hero: flags, areas seen, tasks under way and done. Old saves start with none.
- In a party the player who opened the room leads: whoever steps to an exit takes everybody along, by the leader's story. Conversations and tasks are each player's own. A guest's tasks count what happens in the room, also steps their own story has not reached yet; those are passed over when it gets there. A guest keeps their own place in the world (version 0.44.1) and goes back to it when the room ends. Who joins is chosen in the party panel; the code is put in on a number pad, because a phone's keyboard does not come up reliably in a browser.
- **Enemies that roam:** `bands` of an area (`scripts/combat/band.gd`). A band strolls around its spot, notices a hero in front of it from further away than behind it, follows for a few metres beyond its ground, then goes back and recovers. A beaten band pays each player its `gives` and then stays away until the game is started again; going to the main menu does not bring it back. This is kept for each hero and is not saved (`World.beat`). The boards only ask for as many bands as are left. `if` lets the story remove one. A hero who falls wakes up in the last peaceful area, and whoever struck them down has their bundle (see below). Practice, experience and tasks count as on a journey.
- **Shops:** `shop` of a person (`scripts/rules/shop.gd`): equipment, 秘籍 pages, things for tasks, buying what the hero does not need, and tempering, which raises a worn piece tier by tier as far as the hero's level goes. The goods suit the level and change after each journey. A piece costs six times what it sells for. Prices are samples and are balanced once the world is designed and there is more equipment.
- **Things:** `things` are carried for the story, given by people, bought, or picked up where an area has `finds`.
- **Leading somebody:** with the goal `lead:person:area` that person walks along (`scripts/combat/follower.gd`). Enemies attack them and their health shows; hurt too much, they go back to where they were met and can be fetched again. In a party only the player with the task sees them, and enemies do not go for them, though blows still hurt.
- **Choices that last:** answers set flags; `moves` lets a person live elsewhere afterwards, `here` and `if` make people, bands and finds come or go, and `endings` close a task in different ways. The young bandit in the valley is the sample: spared, he works at the teahouse and a band leaves the forest; handed over, the village pays.
- Alone, the world waits while the hero's book, a conversation or a shop is open.
- Bamboo, banners, lanterns, jars, crates and stone lamps break in every place, by any blow, missile or enemy (`data/breakables.json`). A task can count them (`broke:Bamboo:20`), and on a journey jars and crates sometimes hold silver. They stand again when the area is entered anew.
- Decided after play testing 0.15.0: journeys become dungeon runs that are entered at their gates. Starting them from the book as well is only for now and does not matter until the world is planned.
- The exits between areas are placeholders too. Their look and places change once the world is planned; what stays is that areas are joined by gates.
- Tested by the user: cutting bamboo and breaking small things is smooth on a computer (a phone has not been tried), and 顿悟 do change how a style is played, for example leaping into a crowd to strike it.

### Zones: large land from a seed

`data/zones.json` names the size, ridges, roads, fixed places and the pool of pieces of a zone; `Zone` (rules) fills in the rest from a seed, and the same seed always gives the same land, so friends only send the number. An area of the world has `zone` instead of `place`. `Roaming` runs it: enemies exist within 32 m of a hero and are taken away beyond 46 m, who has fallen stays away until the game is started anew, the map is uncovered on the way, and whoever falls gets up at the last mark. Enemies carry a number that all games of a party share. The first zone is the Dry Shallows (旱滩), a trial of size without a story; what was measured is in `docs/arc-1-map-size.md`.

- **Pieces** (`pieces` in `data/zones.json`) are what one finds: things that stand there, enemies, something to do (`act`: chest, rescue, blessing, wager, shop, plead) and `lines`. `open` spots take one from the `pool`; `scatter` spreads small ones as far from everything else as it can. `high` puts a chest on top of a rock, where only a leap gets to.
- **Bands by chance:** `hidden` lies in wait until a hero is that near, `flees` runs for that many seconds and is gone if nobody catches it. Neither counts among the enemies of the zone. The last 12 that do are marked on both maps.
- **Blessings** (`blessings`) add to `Build.extra` for a while, several at once.
- **Captions:** `FightHud.caption(who, text)` writes a line at the foot of the picture, one after the other, while the game goes on. In a zone each line comes once: `when` is near, fight, beaten or escaped, and a mark can have a `line`. The story uses this for whoever travels with the hero: talk on the way never stops the game, only a choice does.
- **Gains:** `FightHud.gain()` writes what was got at the top centre. The same thing adds up in one line.
- **A bridge the player has to use** (rule of the user for every zone): water that forces it carries `swift`. Nobody finds a foothold on it, so leaps cannot be chained across, and it is wider than one leap (at least 12 m, the leap is 8.5 m). Whoever has to be beaten first keeps the bridge shut: the piece names it in `opens`, and it is only there once the bands of the piece are beaten. That is kept for the hero (`flag:open_<piece>`), an exit on the far side can ask for the same flag, and `test_zone` tries to leap across everywhere.
- **Kinds of land:** `green` in a zone paints meadow and fields in place of sand; willows, banks of earth (`bank`), `field` and `meadow` in `paint`. The second zone is the Old Road (古道) with Willow Bend. Its story is written in `docs/script/arc1-old-road.*.md` and is in the game since version 0.32.0, up to the morning after the supper at Willow Bend.
- **The First Lesson** (version 0.33.0): whoever joins a sect at the end of the prologue knows its first style, but not its 内功. That comes at the start of the Old Road, in the task `first_lesson` (`docs/script/arc1-first-lesson.*.md`). A task with `lesson` shows its steps on a slip of paper and keeps enemies away; `shows` in a step lets the master do the strong move once; `learn:own` teaches the 内功 of the own sect.
- **Companions** (`scripts/combat/follower.gd`): alone with the hero, a master fights in rounds with a strong move in between, and steps in front of a hero below 40% health for 4 s, at most every 22 s. `gentle` of a person makes them weaker.
- **Chapters** (`chapters` in `data/world.json`, `scripts/rules/chapters.gd`): "Chapters" on the first screen always starts one from its beginning; "Continue" goes on. Level, arts, silver and bag stay. A new chapter needs its area, its tasks and things, and what the flags of its story begin with (`forgets`), and further `places` that count as not yet visited. The prologue is always played by a new hero in an empty place.
- **Quests**: `QuestList` draws the main story (主) and side quests (支) under the bars, with an arrow and metres; `QuestPage` in the book has all of them, and one can be followed. Can be switched off in the settings.
- **The library of Green Eaves** (version 0.34.0, area and zone `library`, about 190 × 150 m): the seat of the sword sect, on a pond, and the first large place without enemies. A bridge leads to the gate, the court with the bell and the great hall; around them lie the drill yard with its gate to the sect's trial, the copying hall and the book tower, the smithy, the doctor, the kitchen with a table for three hundred, the halls of the pupils, and a guest courtyard for each of the other four sects. It works: shop, smith, doctor, notice board, copyist who sells pages, lessons of the own master, trial.
- **A crowd** (`crowd` of an area, `scripts/view/crowd.gd`): people who only live there, drill, copy, sweep, walk. They exist within 25 m of the hero, at most 18 at once.
- **The ferry house** (`scripts/ferry_fight.gd`, the key `ice` of a piece): the voice stands on a boat no leap reaches. Three times Mistress Shen lays a road of ice, which holds for a few seconds: run out, strike, be back before it breaks. Whoever is still on it when it breaks is set back on the shore with some health lost. After the second time she needs somebody beside her. No single turn can take more than a third of his health. The ice holds 13 s. Once he is struck back there are 4 s to get off, and being late then costs nothing. The line at the top counts both.
- **Walls** (`Terrain.landing`, `bound`, `parts`): a leap goes over a wall if the arc can clear it, else it lands on top or ends in front; nobody leaps up through a roof from below. No blow and no aim gets through a wall, a house or a big rock, for heroes and enemies alike. Posts and trunks are in nobody's way, and the creatures of an ultimate fly over walls.
- **Side quests** `waiting` (the stranded ship, area and zone `ship`, entered through its hatch) and `kitchen` (boars, cress, and a very big boar that decides how the supper ends). Script of all of it: `docs/script/arc1-ferry-house.*.md`.
- **`inside`** in an area keeps it off the page of open lands; `back` of an area or of a line of a scene moves the camera back so many metres.
- **The west end of the Old Road is closed** by a bank of earth: the story comes from the prologue and does not go back to the village of the framework. Its east end leads to the library, and the library's north gate to the Dry Shallows. Since version 0.35.0 the road on the east shore leads on into the Tea Terraces, once the second lesson and the bout are done.
- **The second lesson** (version 0.35.0): after the ferry house the own master teaches the sect's second style (`learn:second`, tasks `second_lesson` and `bout`): change to it, its chain, its strong move, then a bout against a pupil of another sect in the front court.
- **Fights with a shape** (`play` of a piece, `scripts/set_piece.gd`): the base for fights that are more than their enemies. The keeper decides, and the one number `tide` tells every game of a party where the fight stands. A play can say what stands at the top (`status`), mark places (`signs`), move the camera back, choose whom an enemy goes for (`wanted`) and who else can be hurt (`in_the_way`). There are four kinds:
  - `leads` (`jumping_lead.gd`, the Three Star Inn): all speak as one, and one begins. Strike down whoever that is before it passes on, six times. After 1.8 s Aunt Jiu marks them with a chopstick.
  - `watch` (`village_watch.gd`, the Eastern Hamlet): four waves of wolves come at eleven people who only sit there. Elder Shi holds one end. Who was bitten is counted and decides the end of the task.
  - `kiln` (`kiln_fight.gd`, the Kiln Master): first a drum gives the beat and only a perfect dash on it opens him; then one of his men leads as at the inn; then Captain Huo falls silent, and a strong blow on his shield within 16 s brings him back; then he is alone.
  - `chase` (`roof_chase.gd`, the night watch): the man in gray keeps one roof ahead, for 150 s, with three Night Walkers in between. He gets away in any case; whoever was quick enough has his book.
- **The beat:** enemies with `chorus` strike together every 3.3 s. If one of them `drums`, the drum is heard 0.75 s before the blow, and the beat is steady. After it those with `opens` stand open for a moment.
- **Lands of the second half of chapter 1:** the Tea Terraces (`terraces`, 260 × 220 m, about 180 enemies, the inn in the middle), the Eastern Hamlet (`hamlet`, 100 × 80 m), the Clay Pits (`claypits`, 180 × 160 m, about 110) and the brickyard (`brickyard`, six yards; four of them are drawn from five kinds, each with its own drum). Later the brickyard is a dungeon too, entered from the Clay Pits. `roofs` is the library at night.
- **Two of three roads:** the ferry house and one of the other two places open the brickyard. After it no master goes out any more, and what was left open is settled by the pupils (`end:` of a task).
- **People who come with the story:** entries of a `crowd` with `if` come and go while the area is open.
- Scripts, taken from the texts of the game: `docs/script/arc1-second-lesson-and-inn.*.md`, `arc1-hamlet.*.md`, `arc1-brickyard-and-night.*.md`.
- **Story on the way** (`beats` of an area in `data/world.json`, run by `Roaming._tell_beats`): each comes once for a hero and is saved. It says when (`near`, `after`, `fight`, `beaten`, `stands`, `down`, `if`), who says what as captions (`say`, or `lines` with one version for each sect), and what follows (`then`, any effect of the story). A scene that stops the game is only for what the player has to see or choose.
- **A companion** (`company` of an area, `fights` of a person): walks beside the hero, helps lightly when the hero plays alone, is never a target and cannot be hurt. The own master walks the Old Road, and Shu with Captain Huo.
- **Enemies who talk first:** a band with `waits` attacks nobody until those conditions no longer hold, unless it is struck. `yields` makes them kneel instead of dying, `called` keeps them out of the count of the land.
- **Stones to read:** the act `read`; `once` is the flag that keeps it read. New effects: `gear:shoes` (a find of that kind), `choose:gear` (one good piece of three), `page:own` (for the art in the first hand). New condition: `member:any`.
- **The bundle:** whoever beats the hero takes the silver and materials found since the last safe place (a peaceful area, or a waking point that has been reached), never equipment or things of the story. The carrier has a seal 包 and is on both maps. Beaten by anybody, they give it back with a fifth more silver and 10 on top. A second defeat before that loses it. If the game was restarted meanwhile, it is simply handed back, because the enemies are others then. Not in dungeon runs, and enemies of a scene and thieves on the run take nothing.
- **A new level** restores all health and 真气 at once, in the middle of a fight too.
- **Planned:** entrances on the map into small dungeons for side tasks.

### Supplies, bounties, small map and music

Built in version 0.17.0. Numbers and texts are samples, like the rest of the content.

- **Pouch** (`scripts/rules/craft.gd`, `data/craft.json`): what is counted and not worn, on its own page of the bag. There are materials, medicine, meals and stones.
- **Materials** come from enemies (`drops` by rank), from bamboo, banners and crates (`yields` in `data/breakables.json`), from herbs by the road (`finds` with `stuff`; those with `grows` are back after each journey), from bands (`stuff:iron:2` as an effect) and from equipment that the smith takes apart. In a party everybody finds their own.
- **Medicine** has one button: E, LB, or 药 on a touch screen. Three can be taken on one journey, eight seconds apart (`remedies`). In the world the count begins anew in every peaceful area. Which one lies under the button is chosen in the pouch.
- **Meals** are eaten between journeys, one at a time, and last until the next journey ends.
- **Crafting:** a person makes the `crafts` of their shop out of materials and silver. The smith makes equipment and stones, the tea keeper medicine and meals. Made equipment costs more than it sells for (tested).
- **Stones in clothing** (`scripts/combat/stone_art.gd`): robes, shoes and pendants from 珍品 on hold one stone, and there each of the six does something else (`robe`, `shoes`, `jade` in `data/craft.json`). Three qualities: `frost`, `frost+`, `frost++`; radius, duration and counts stay the same, everything else grows by 40% each. Three alike are ground to the next quality; a chapter says how far (`stones` in `data/world.json`: 0 in the prologue and chapter 1). A smith only makes a kind that the hero has held (flag `known/frost`). Finds: the effect `stone:frost`, and `stone` of a zone for its furthest high chest. Bots at level 20: `tools/heroes.py stones`; full sets of stones, also clear ones, stay within 1.17 times the speed of the middle hero. The bots hardly leap, so the shoes are measured only in part.
- **Stones** sit in weapons: one in each, two in the best grade. They are written like a 顿悟 and run through the same code, so a stone changes how blows behave and new ones need only data. They can be taken out at no cost and come back when the weapon is sold.
- **Bounties** (`scripts/rules/bounties.gd`, `bounties` in `data/world.json`): boards in the village and at the teahouse show three notices, easy, usual and hard, made from the kinds in the data. Three can be under way at once. Goals are enemies, strong enemies, roaming bands, a dungeon, or materials to hand over. They are paid at any board, in silver and jade dust. New notices come after each journey and each payment.
- **Small map** (`scripts/ui/mini_map.gd`): ground, water and houses around the hero, with people, tasks, exits, gates, herbs, boards, friends and enemies. News, exits and gates stand at its edge when they are far away. A press on it, or M, opens the map page. It can be turned off.
- **Music** (`scripts/view/music.gd`, `assets/music`, made by `art/make_music.py`): `music` and `air` of an area or a dungeon name the piece and the sound of the place. A fight and a boss have pieces of their own, and everything fades over. It has its own volume. Since version 0.27.0 four stand-ins made from CC0 recordings play (`art/make_battle_music.py`, sources in `art/source/music`): `village` where it is peaceful, `road` elsewhere, `battle` (war drums and an erhu) in every fight, and a cut of the same players for the opening film. `battle_while` of an area holds conditions; while they are true the music of battle goes on between its fights, as on the last evening of the prologue. `Music.PIECES` says which file belongs to which name (`calm`, `road`, `fight`, `boss`), so the final music only needs new files and new lines there. It is made when the world is built and the scripts are final.

Still open: day and night, more boards and recipes once the world is planned.

## Story

**The story is decided in outline:** [docs/story-bible.md](docs/story-bible.md), with the answers of December 2026. The next chapters are planned one at a time.

**The prologue is built** (version 0.20.0): the task `spring` in `data/world.json`, from the well behind the mill to the choice of a school. A new hero starts in it; "Skip the prologue" on the last page of hero creation leads to the old choice of a school. What it added to the framework, for every later chapter:

- **Painted films** (version 0.21.0): `data/films.json` holds shots of painted layers with their moves, and `FilmPanel` plays them: ink that spreads, writes itself, sways, and passes at different depths. The effect `film:x` shows one; it can be skipped, and one that was broken off comes again. The opening, 53 seconds, is made by `tools/film`: `opening_cast.py` and `cast.gd` photograph the models of the game, `opening_paint.py` paints them over, `opening_cut.py` is the cut, `opening_music.py` cuts the battle music to its length, so that the turn and the black fall on its last beats.
- **Lessons:** the goal `do:strong:2` waits until something was done, and `{strong}` in a text becomes the button of this device. The step stands on a slip of paper at the top.
- **Scenes** (`scenes`): several speakers one after another, answers with a reply, a look of the camera. `scene:x` and `go:area` are effects; one that was not seen comes again after loading.
- **`lean:ask` and `lean:decide`** count 问 and 断, unseen.
- **`lend:style`** puts a borrowed weapon into the first hand and keeps the one before it in the second; without any the hero of the prologue is empty-handed; `join:school` takes a hero in.
- **Bands that the story calls,** `until` (a foe who is not beaten before the lesson is over), `wakes` (the hero remembers everything for some seconds).
- **One Voice in a fight:** `chorus` (all strike in one beat, so one dash answers all), `leads` (as long as this one stands the others get up again), `yields` (kneels in place of dying), `gentle` (hits less hard), `looks` (an ordinary face).
- **People** with an ordinary look, their own pose and `away` in each place, and a colour of light for an area.

An older draft, built on reflections in still water, is in [docs/world-design.md](docs/world-design.md). It grew out of an earlier idea: a forbidden 内功 absorbs the 功力 of anyone its user kills, and dungeon enemies are the people it has consumed.

## Co-op for up to 4

**Co-op and the story** (decided): as in Diablo. The host picks a chapter, everybody plays from there, and who has finished it plays along for the fight. Friends of a host in the prologue already join it like this; choosing a chapter comes with the first chapters.

Friends join with a room code, as in Aurora Wood. Traffic goes over direct WebRTC lines when possible and through the relay when not.

| Belongs to | What it decides |
| --- | --- |
| Each player’s machine | Own movement, forms, dodges, parries and hit-stop, so controls feel instant |
| Room owner | Enemy behaviour, health, posture and dungeon layout |
| Everyone, locally | Effects, sound and camera |

- When your attack lands, show the impact at once and let the owner confirm the damage.
- Hit-stop slows only the attacker and the struck enemy on the attacker’s screen. Never slow the whole game’s clock.
- The player being attacked decides whether their own dodge or parry worked.
- Friends’ effects draw smaller and fainter, so four 绝招 at once stay readable.
- Enemy numbers and boss posture grow with the party. Loot is separate for each player.
- If the owner leaves, another player takes over the enemies.
- Solo play uses the same rules with a local owner.

## Free assets and animation

Animation is the largest job: 65 forms cannot all have their own clip at first.

1. Start from [Universal Animation Library 1](https://quaternius.com/packs/universalanimationlibrary.html) and [2](https://quaternius.com/packs/universalanimationlibrary2.html). Both are CC0, and the second includes melee and armed combos. Only part of each pack is free.
2. Use one humanoid skeleton for every human character.
3. Give each style its own stance, rhythm and stroke, even where two styles share a clip.
4. Make the missing thrusts, spins and throws in Blender, starting with each 绝招. Scripts can set key poses, but the timing needs your eye.
5. Model characters, weapons and rooms in Blender with simple shapes. The ink shader supplies most of the detail.

Keep a credits file with the source and licence of every asset.

## Risks

| Risk | Response |
| --- | --- |
| 3D crowds run slowly in a browser | Milestone 0 tests this; use simpler models and fewer animation updates for fodder |
| Free and scripted animation looks stiff | Compare one of each in milestone 0; spend effort on key poses and timing |
| 65 forms feel alike | Give each style one clear purpose; cut a style that lacks one |
| Ink look hides the action | Reserve colour and the strongest outlines for characters and danger |
| Four players’ effects cover the screen | Fade friends’ effects; draw enemy warnings on top |

**If milestone 0 fails:** first reduce the crowd to 15–20 enemies. If 3D is still too slow in the browser, make PC the main version or return to three.js.

## Working with Claude Code

Export this document as Markdown and save it in the new repository as `PLAN.md`. Start a new session for each milestone.

### First prompt

```text
Read PLAN.md. Implement milestone 0 only, in Godot 4.8 with typed GDScript
and the Compatibility renderer.
Use scwong85/aurora-wood as reference for its layers, tests and web export.
Copy no game content.
Before coding, show me your file plan and any assets I need to download.
Tick each task in PLAN.md when it is finished and tested.
Stop when I can check "Done when" in a browser.
```

### Prompt for each later milestone

```text
Read PLAN.md and the current code. Implement milestone N only.
First list the files you will add or change, and anything in the plan
that no longer fits the code. Wait for my approval.
Put content in data files and keep scripts/rules free of nodes.
Add tests for each task, run all tests and make the web build.
Tick finished tasks in PLAN.md, then tell me how to check "Done when".
```
