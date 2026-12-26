# Wuxia

A fixed-camera 武侠 action RPG drawn in ink wash, for browser and PC. Built with Godot 4.8 and typed GDScript.

[PLAN.md](PLAN.md) says what is being built and in what order. [CREDITS.md](CREDITS.md) lists every asset.

Now: **milestone 0**, a scene that shows whether an ink-wash crowd holds 60 fps in a browser.

| Action | Keyboard and mouse | Controller |
| --- | --- | --- |
| Run / aim | WASD / mouse | Left stick |
| Light attack | Left click or J | X |
| 斜风入帘 | R | RB |

## Commands

| Command | What it does |
| --- | --- |
| `godot --headless --import` | Once after cloning, and after changing assets |
| `tools/test.sh [name]` | Runs the tests |
| `tools/web.sh serve` | Builds the browser version and offers it on `localhost:8060` |
| `node tools/web_check.mjs` | Opens that build in Chromium and reports errors and frame times |
| `tools/film.sh <folder> 120 auto=1` | Records the scene as pictures, without a screen |

The scene takes `?auto=1&count=30&test=20` in the browser, or the same words after `--` on the command line.

## Making assets

Models, animation and textures come from scripts, which need `pip install bpy fonttools` (Python 3.13):

```bash
python art/blender/build_characters.py
python art/blender/build_scenery.py
python art/make_textures.py
python tools/make_font.py LXGWWenKai-Regular.ttf
```
