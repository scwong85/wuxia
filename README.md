# Wuxia

A fixed-camera 武侠 action RPG drawn in ink wash, for browser, PC and Android. Built with Godot 4.8 and typed GDScript.

[PLAN.md](PLAN.md) says what is being built and in what order. [CREDITS.md](CREDITS.md) lists every asset.

[Play it](https://scwong85.github.io/wuxia/) (the link shows what is on `main`). Make a hero, press C, and set out: seven rooms, a choice of doors after each, and a duel at the end.

The build server only builds the browser version, and only from `main`. Windows and Android are built on your own machine; neither is signed by a known publisher, so both systems ask before they start it.
A hero moves between them with C, **Save**: as a file, or as text to paste.

The browser version can be installed: press **Install** on the title screen (on an iPhone: Share, then Add to Home Screen). It then has its own icon and opens without a connection, except for playing together. A new version is fetched in the background and starts at the title screen, or the next time you open the game. Heroes belong to the browser that you installed it from.

| Action | Keyboard and mouse | Controller |
| --- | --- | --- |
| Run / aim | WASD / mouse | Left stick / right stick |
| Attack 攻 (hold it to go on with the chain), and finisher on a broken enemy (破) | Left click or J | X |
| Strong attack 强, and the answer after a perfect dash | Right click or K | Y |
| Ultimate 绝 | Q or L | LT + RT |
| Dash 闪; perfect just before a blow lands | Space | B |
| Swap weapon 换 | Tab | RB |
| 轻功: hold, aim, let go. Against a wall: run up it | Shift | A, when nobody and nothing to pick up is near |
| Next to somebody or something: speak, pick up, read, enter | C | A |
| The hero's book: journeys, attributes, arts, equipment, schools, save (in the training ground Start opens the menu) | C | Start |
| Map of the world (M again closes it, B on a controller) | M | D-pad up |
| Tuning panel (training ground) | T | – |
| Play together | P | – |
| Settings: main menu, display, sound, controls, credits | O | Back |
| Training screen: 内功, styles, their mastery, 变招, level, attributes and every attack | G | – |

In every panel a controller moves with the stick or the cross; A chooses, B goes back, LB and RB turn the pages and the right stick scrolls. The settings (O or Back) also lead to the main menu.

Keys and controller buttons can be changed in the settings. On a phone, buttons appear on the screen: a stick to run, 攻 attack, 强 strong attack, 绝 ultimate, 闪 dash, 换 swap, and 轻 to hold and draw towards where you want to land.

The tuning panel changes a move while you play. Run from the project folder (`godot`), **Save** writes `data/styles/*.json`. In a browser it is **Copy JSON** instead; paste the text over the file.

## Branches

Every change goes to `test` first, where the build server runs the tests. When it has been played there, a pull request brings it to `main`, and that builds and publishes the website.

## Building the Windows game yourself

Once: in Godot 4.8, **Editor > Manage Export Templates > Download and Install**. The templates must be of the same version as the editor. Then, in the project folder:

```powershell
git switch test
git pull
mkdir -Force build/windows
godot --headless --import
godot --headless --export-release Windows build/windows/Wuxia.exe
```

Or in the editor: **Project > Export > Windows > Export Project**. Keep the `.dll` that appears beside `Wuxia.exe`; it is for direct lines between friends. The options of the commands below work here too: `Wuxia.exe -- scene=arena tier=3`. The exe and `godot --path .` share the same saves and settings.

## Playing together

Press P, open a room and send friends the link or the six-digit code. Up to four can play. The first try may take a minute, because the free
server has to wake up. Everybody needs the same version of the game.

## Commands

| Command | What it does |
| --- | --- |
| `godot --headless --import` | Once after cloning, and after changing assets |
| `tools/test.sh [name]` | Runs the tests |
| `tools/web.sh serve` | Builds the browser version and offers it on `localhost:8060` |
| `node tools/web_check.mjs [--scene proof]` | Opens that build in Chromium and reports errors and frame times |
| `node tools/first_steps.mjs` | Makes a hero, joins a school and checks that there is somebody to fight (`--phone` with touch) |
| `node tools/pwa_test.mjs` | Checks that the browser version can be installed, opens offline and updates itself |
| `tools/package.sh windows android` | Builds both downloads. Android needs an SDK, see the file |
| `node tools/carry_test.mjs build/hero.json godot` | Takes a hero from the browser build to the PC game |
| `tools/coop_test.sh` | Four copies of the game fight over a slow, lossy line (first `npm ci` in `server/relay`) |
| `node tools/web_coop.mjs` | Two browsers fight in one room |
| `godot --headless --fixed-fps 60 -s tools/balance.gd -- short=1 tier=3` | What every style does with every 内功 |
| `tools/trials.sh 0.7 1` | The bot fights every encounter and prints how long it took |
| `tools/runs.sh "school=qingyan seed=7"` | The bot makes a new hero and plays a whole run |
| `godot --headless -s tools/check.gd` | Compiles every script |
| `godot --headless -s tools/format_data.gd` | Writes data files the way the game does |
| `tools/film.sh <folder> 120 auto=1` | Records the scene as pictures, without a screen |

Options go after `?` in the browser, or after `--` on the command line:

- `scene=arena&auto=1&attack=1&seconds=20` lets the arena fight by itself and prints what happened.
- `scene=village` opens the 轻功 village; with `auto=1` the hero crosses it alone.
- `scene=trial&fight=raid` starts one fight from `data/encounters.json`.
- `auto=1&dungeon=bamboo&seed=7` makes a new hero and lets it play a whole run. `dungeon=cliff` or `trial_qingyan`, `school=`, `tier=` and `runs=4` go with it.
- `scene=proof&count=30&test=20` opens the speed test from milestone 0.

## Where things are

| Folder | Holds |
| --- | --- |
| `data` | Every move and weapon. Mistakes are shown in the arena with file and field |
| `data/places` | Layouts of places: houses, water, plants |
| `scripts/rules` | Combat rules without any scene, so tests can run them alone |
| `scripts/combat` | `Fighter`, hits, soft aim, dummies. They send `Events` |
| `scripts/neigong` | One small script for the rule of each 内功; the numbers are in `data/neigong.json` |
| `scripts/net` | Rooms, relay, direct lines and `SharedFight`. `wire.gd` lists every message |
| `server/relay` | A copy of the relay server that this game shares with Aurora Wood |
| `scripts/view`, `scripts/ui` | Ink, camera, sound and screens. They listen to `Events` |

The Android file is signed with a test key whose password is public (`.github/android/test.keystore`), so that a new build installs over the last one. For a shop, sign with a key of your own: `ANDROID_KEY`, `ANDROID_KEY_USER` and `ANDROID_KEY_PASSWORD`.

## Making assets

Models, animation and textures come from scripts, which need `pip install bpy fonttools` (Python 3.13):

```bash
python art/blender/build_characters.py
python art/blender/build_poses.py
python art/blender/build_scenery.py
python art/blender/build_spirits.py
python art/make_textures.py
python art/make_sounds.py
python tools/make_font.py LXGWWenKai-Regular.ttf
node tools/make_icons.mjs
```
