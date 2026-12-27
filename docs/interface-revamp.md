# Interface revamp

**Status: all seven steps and the two languages are built, on the branch `test`.** Add new wishes here.

What was decided: the worn robe shows, with a switch "Show my own clothes"; two bodies; the categories are weapon, robe, shoes and pendant; the look can be changed later, free, outside a fight.

## Wishes

- [x] **Show the category of every item**: weapon, clothes, shoes or relic. Today only the four worn places are named (兵器 Weapon, 衣袍 Robe, 鞋履 Shoes, 佩饰 Pendant); an item in the bag, or among finds, does not say where it belongs. `data/gear.json` already knows the place of each item (`slot`).
- [x] **Sorting**: let the player sort the bag.
- [x] **Tell the player clearly when attribute points can be allocated.**
- [x] **Hero creation** with a choice of gender, face, hair, clothes and colours.
- [x] **A better hero screen** with a full size hero in their clothes, and worn equipment visible on them if possible.
- [x] **Clearer tabs.** Now everything blends together.
- [x] **Clearer styles and 内功**: which ones are in use, and how far they are.

- [x] **One language at a time.** Everything is in Mandarin; English can be chosen instead. See "Language".
- [x] **Faces of many shapes.** Modelled heads in place of brush marks: four faces for each body, six eye shapes and six eye colours, open to everybody. No eye shape is drawn up at its outer end, and masters and enemies differ too.

## Language

- **Mandarin is the usual language.** English is chosen in 设置 → 画面与声音 → 语言, or on the title screen, and counts at once. The option `lang=en` starts the game in English.
- **The two never mix.** A name appears in one language only: 听雨剑法 or "Listening to Rain", never both. That goes for the letters on the touch buttons and the marks over enemies too (攻 or Atk, 破 or Break). Left as they are: names of keys and buttons (Esc, LB), names of other projects in the credits, and what players type themselves.
- **How it works**: every text is written once and is its own key. `data/words.json` holds its Mandarin and English; `scripts/core/words.gd` gives them to Godot, and labels change by themselves. A sentence with a number or a name in it is a pattern, `Words.say("Level %d") % level`, because the order of words differs. English texts that name our arts (真气, 变招) get the English words from the glossary in the same file.
- **For every new text**: add it to `data/words.json`, then run `tools/make_font.py` for new characters. `tests/integration/test_words.gd` opens every page in both languages and fails on a word of the other one.
- The names in the tables below are written in both languages only for the reader of this plan.

## Short answers

- **Can a hero be put together from parts?** Yes. Everybody in `people.glb` already shares one skeleton, and all clothes are made on the same body. For the mockup, a script in Godot mixed the hair of one person, the clothes of another and the beads of a third, painted them anew, and the parts fitted.
- **Can worn equipment be shown?** Yes, in all four places. Robes and beads can use shapes we have. Shoes and weapon add-ons need only paint at first. Two pendants need small new shapes.
- **What does it cost on the web?** Little. All people together are 1.5 MB of the 4.0 MB in `people.glb`; one hero is 0.2 MB. A first set of parts is about 0.3 to 0.4 MB before compression (an estimate). Paint costs nothing.

## Hero creation

### What the models allow today

| Part | Today | To build |
|---|---|---|
| Whole person | `Person.wear()` swaps one joined mesh: Hero, Lady or Monk. The skeleton and its movements stay | Parts instead of one mesh |
| Gender | None. Lady is the same body in other clothes | A second body on the same skeleton: narrower waist and neck, softer jaw. The shoulders stay where the skeleton has them |
| Face | Four brush marks: two brows, two eyes. `beard()` exists | Three or four sets of marks |
| Hair | Topknot, long hair with a pin, long white hair, shaved | Keep them as separate parts. All can take any hair colour |
| Clothes | Robe, sleeves, sash, collar and shoulder pieces are separate functions in `costume.py`, joined at the end | Keep them as separate parts |
| Colours | Painted into the corners of the mesh; there are no textures | Paint them again when the hero is dressed |
| 内功 colour | The hems of the robe take it (`UV.x`) | Nothing. Dyes must leave these places alone, or the fight loses a sign |

### How to build it

1. `build_characters.py` also exports named parts for heroes: bodies, hair, beards, faces and outfits. Enemies stay as they are.
2. A new `Outfit` puts the chosen parts into **one** mesh and paints it, only when something changes. One mesh keeps the cost of drawing as it is today, also with four players. (The mockup's script did this with `ArrayMesh`.)
3. Where a robe hides the body, the hidden part is cut away today. The cut must suit the shortest robe, or every outfit brings its own body part.

### First set of options

Gender 2, skin 3, face 3, hair 4, hair colour 3, beard 2, outfit 3, dye 5. Gender only proposes a starting set; every hair and outfit is open to all. No sliders: the camera is far away and the figures are ink drawings, so a few clear shapes tell more than fine changes.

### Saves and co-op

- **Save**: `record.look` is one number. Add a table `appearance` next to it with small numbers for each choice. Old saves turn look 0, 1 and 2 into Hero, Lady and Monk. The version can stay at 1, because an unknown entry is ignored by an older game.
- **Co-op**: `Party.introduce()` sends `look`. It must also send the appearance and the worn item and grade of each place, each checked and limited like `look` is now (`Party.tidy`), and again when a player changes clothes. Another version of the game still sees `look`.
- **Colours of players**: allies are told apart by their `own_tint`. Keep that on the hems, whatever the dye.

## Equipment on the hero

An item of the place 兵器 is an add-on (寒铁, 红缨, 旧磨石), not a weapon. The weapon in the hand comes from the style and must stay so.

| Place | Cheap way | Fuller way |
|---|---|---|
| 衣袍 Robe | Three existing shapes: 麻衣 = the hero's short robe in hemp colour, 夹棉袍 = the double robe with a shoulder piece (Keeper), 青衫 = the scholar's gown | Own shapes, such as quilting |
| 兵器 Weapon | Paint: 寒铁 a blue blade, 旧磨石 a bright edge, 红缨 a red tassel on weapons that have one | A tassel for all weapons |
| 鞋履 Shoes | Paint from the ankle down: straw, white and blue, or iron | Sandals, cloud toes, iron soles |
| 佩饰 Pendant | 佛珠: the beads of the monk | 清玉 a ring and 虎牙 a tooth at the sash |

**Grade** (凡品 to 绝品): the colour of hem, collar and sash on the robe. Do not add a glow for it; bright colours belong to 内功 and danger. Hems then no longer show the 内功, so keep the 内功 colour on the sleeve ends and the weapon trail.

From most to least effect for the work: robe, pendant (beads first), weapon paint, shoes. Shoes are hardly seen from the camera of the fight; they are for the hero screen.

A switch "Show my own clothes" lets players keep the look they made.

## What is wrong with the present screens

| Problem | Why | Proposal |
|---|---|---|
| Tabs blend in | A tab is a normal button. The open one differs only by 100% against 55% opacity, in paper colour on paper | A dark bar on top. The open tab has the colour of the page, larger letters and a red edge, so it never depends on colour alone |
| Everything looks alike | Panels, cards and buttons share one paper colour | Three clear levels: paper page, lighter card with a line, dark button. One main button for each place |
| Six tabs, much text | Journey, saving and heroes stand beside each other | Five: 人物 Hero, 武学 Arts, 行囊 Bag, 门派 School, 出行 Travel. Saving and settings move to the pause menu |
| Points are missed | Only a "•" after 属性 and a line for 6 seconds | See below |
| Styles and 内功 unclear | Same cards for used and unused arts, small buttons "First hand" and "Second hand" | Three large cards: first hand, second hand, 内功. Each shows ten steps, practice and the chosen 变招. Unused arts appear only after "Change" |
| Bag is a wall of text | No category, filter, order or comparison | Category sign and word on every item, filter with counts, sorting, "better" or "worse" than what is worn |
| No hero to see | The screens never show the hero | The hero stands at the left of Hero and Bag and changes at once |

### Points that wait

One rule everywhere: **a red mark with a number means that something waits for you**, and nothing else uses it.

1. When a level is reached, the finish of the journey says "2 attribute points to spend" with a button that leads there.
2. The button for the hero on the screen of the game carries the number until all points are spent.
3. The tab 人物 carries the number too, and the screen opens there.
4. On the page, the points are the first and strongest thing: a red block with the number and "Spend points".
5. Nothing interrupts a fight. The same rule serves a 变招 that waits, on the tab 武学.

### Controller, mouse and phone

- **Controller**: LB and RB change the tab, LT and RT the category, A chooses, Y sorts, X is the second action of the page, B goes back. The hints at the bottom always say so. Focus is a thick ring, different from "chosen" (filled).
- **Mouse**: a click on a place around the hero opens the bag with that category.
- **Phone on its side (1200x554)**: the same layout, no second one. Targets of at least 44 px, only lists scroll, the main button always stays on the screen. Controller hints are hidden while the player touches the screen.
- **1280x720 and 1920x1080**: the same layout. On the large screen letters grow; no extra content.

## What comparable games do

Taken from search results; the pages were not read in full, and nothing here was checked in the games.

- **Where Winds Meet** starts with gender and a preset, then lets the player refine face, hair and more; changes later are partly possible ([Allthings.how on presets](https://allthings.how/where-winds-meet-character-presets-and-smart-creation-tools-explained), [Sportskeeda on changing the look](https://widgets.sportskeeda.com/esports/where-winds-meet-how-change-appearance-gender)). We take: a good start first, details after, and a way to change the look later.
- **Diablo 4** got sorting and filters for its bags only after release, in season 2 ([Wowhead](https://www.wowhead.com/diablo-4/es/news/summary-of-ui-and-ux-improvements-coming-to-diablo-4-season-2-335393)), after players asked for them ([forum](https://us.forums.blizzard.com/en/d4/t/sort-and-filtering-recommendations/52249)). Its worn items can keep their own look or take another ([TechRadar](https://www.techradar.com/how-to/diablo-4-transmog-explained)). We take: sorting, and "Show my own clothes".
- **God of War**: a critique says that its weapon menu shows too many numbers at once ([Tampere University](https://www.tuni.fi/playlab/menu-madness-in-god-of-war)). We take: few numbers, details only for the chosen item.
- **Xbox accessibility guideline 113** asks for a focus that is always highly visible ([Microsoft](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/113)).
- **Godot**: the usual way for clothes is one file with all parts on the same skeleton ([forum](https://forum.godotengine.org/t/character-customization-in-godot-3d/59840)).
- Nothing useful was found on the menus of Hades, Genshin Impact, Diablo Immortal or Black Myth: Wukong.

## Order of work

Each step can be played by itself. All are built.

1. **Tabs, colours, points.** New bar, three levels of paper, the red number everywhere. No new models. Most relief for the least work.
2. **Bag.** Category, filter, sorting, comparison.
3. **Arts.** Three large cards and the choice behind "Change".
4. **Hero on the screen.** The present Hero, Lady or Monk stands on Hero and Bag.
5. **Parts.** Export the parts, `Outfit`, saves and co-op. Nobody looks different yet.
6. **Hero creation**, and a "Change look" button on the hero screen.
7. **Equipment on the hero**: robes and grade, beads, weapon, shoes, then the two new pendants.

## Questions, all answered as recommended

1. **Worn robe or own clothes?** Recommended: the worn robe shows, with a switch for the own clothes.
2. **One body or two?** Recommended: two on the same skeleton. Without the second body, gender is only hair, face and clothes.
3. **Names of the categories?** Recommended: keep Weapon, Robe, Shoes, Pendant, as they match the pictures. "Clothes" and "Relic" are as easy to use.
4. **Change the look later?** Recommended: yes, free, from the hero screen, outside a fight.
