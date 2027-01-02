# Character portraits · plan

**Built in version 0.46.0, with the finished pictures of all eleven people.** What differs from the plan below:

- **Only while somebody really speaks** (decided by the user). On a told page there is no portrait, not even when it quotes somebody. So there is no `face` word.
- **The moods stand in one file of their own,** `data/portraits.json`: mood → the words it belongs to. What isn't listed is calm. Lines in the story data stay as they are. Words with a name that are really told ("…," said Mistress Shen) are listed there as `told`.
- **The player's portrait** appears only beside people who have one themselves, and keeps one calm face.
- **Somebody new:** put the sheet into `art/source/portraits/NAME.png`, run `godot --headless -s tools/cut_portraits.gd -- NAME`, then `godot --headless --import`, and set `compress/mode=1` and `mipmaps/generate=true` in the new `.import` files. Very broad people are made smaller, and somebody with loose hair goes into `LOOSE_HAIR` of the tool. The silhouettes, which stand in for a missing picture, come from `tools/make_shades.gd`.
- **3D figures:** Wenren, Jiu, Huo, the mender and the aunt are now put together like heroes (`figure` and `robe` in `data/world.json`). Jiu's hood and scarf, the mender's cap and the aunt's kerchief are parts of their own (`hat` in `data/looks.json`, `HATS` in `art/blender/heroes.py`); such a part brings the hair below it. 18 villagers got the body that the story says. The opening film still shows the five masters as they were.
- **Not done:** asking the phone for its notch. Faces keep 24 points from the edge.

The plan as it was agreed:

The image prompts are in [portraits-prompts.md](portraits-prompts.md). "Measured" means counted in the game data or read in the code on 1 January 2027. "Estimate" means calculated or judged. ✚ marks my own proposal.

## The plan in short

- **11 portraits:** 9 people of the story, and the player character as a man and as a woman.
- **6 expressions** for each: calm, warm, stern, worried, sad, startled. That is one sheet of 3 × 2 pictures per person, 66 pictures in all.
- **A 7th face costs no picture:** when One Voice speaks through somebody, the game takes the colour out of their calm face.
- **Speaker on the left,** overlapping the box. **The player character on the right,** only while you choose an answer.
- **Captions in play** get a small face, 64 points high. They still never stop the game.
- **Everybody else** keeps today's box without a picture.
- **First step for you:** answer the questions in section 7, then make one trial sheet: Master Wenren.

## 1. Who gets a portrait

Measured: 87 people of the story data speak in the prologue and chapters 1 to 3, with 853 different passages (a passage is one page in the box, or one caption). **The nine below have 452 of them, 53%.**

"Said" has the person's name on it. "Told" is a story page with their words inside it, such as *"All right," said your master.*

| Tier 1, must have | Passages | said / told | Pro. | Ch. 1 | Ch. 2 | Ch. 3 | Why |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Elder Shi** | 64 | 46 / 18 | 18 | 44 | 0 | 2 | One of the five masters |
| **Captain Huo** | 63 | 54 / 9 | 18 | 41 | 0 | 4 | Master |
| **Mistress Shen** | 59 | 49 / 10 | 16 | 39 | 1 | 3 | Master |
| **Aunt Jiu** | 57 | 45 / 12 | 15 | 37 | 1 | 4 | Master |
| **Master Wenren** | 53 | 46 / 7 | 18 | 27 | 0 | 8 | Master, and the heart of Arc 1 |
| **The book mender** | 52 | 17 / 35 | 13 | 15 | 6 | 18 | In every chapter |
| **Yan** | 37 | 15 / 22 | 0 | 22 | 10 | 5 | Drives the search; grows until chapter 6 |
| **Your aunt** | 37 | 22 / 15 | 15 | 4 | 16 | 2 | Your family |
| **Ah Shu** | 30 | 26 / 4 | 20 | 7 | 1 | 2 | Your friend; also 5 passages while One Voice has him |
| **The player character, man** | – | – | | | | | 122 places with answers to choose (measured) |
| **The player character, woman** | – | – | | | | | The same |

One player hears only part of a master's lines: many exist once for each sect. Scenes also hold 475 told passages without a name; 63 of them clearly quote one of these nine and no other main person. They can show a portrait too (section 2).

| Tier 2, later | Passages | When |
| --- | --- | --- |
| Su He | 19 | If you like the first 11. Chapter 2, and she can return in chapter 6 |
| Old Pole | 17 | The same |
| Big Luo | 16 | The same |
| Du Jian | 4, and 4 as the Man with the Ruler | When it is clear how much he does after chapter 3 |
| Gu Chi, the Keeper of the Stage | not written yet | Together with chapters 4 and 5 |

**Steward Luo (25) and Bean (21) speak more than these,** but the big scenes do not rest on them. I would leave them out. If you miss one of them while playing, a sheet can be added at any time.

**Recommendation: the 11 of tier 1 now.** Five masters need five faces, or the player will feel that some matter less.

**Everybody else: nothing.** The box looks as it does today and uses its full width. A general silhouette would put the same shadow on 78 people, and in this story a hidden face looks like a secret. Silhouettes are only the stand-in until your pictures arrive.

**Nothing may be given away.** No portrait hints at anything the player doesn't know yet. The man in gray on the roofs gets none. The mender looks simply kind.

## 2. The expressions

I read 100 passages chosen by chance from the main people. Eight were repeats. My judgement of the other 92:

| Cell | Name in the data | Used for | In the sample |
| --- | --- | --- | --- |
| 1 | `calm` | Explaining, listening, everyday talk. **The default** | 25 |
| 2 | `warm` | Kindness, jokes, pride, laughing | 21 |
| 3 | `stern` | Orders, warnings, anger, a fight | 12 |
| 4 | `worried` | Fear, doubt, hiding something | 13 |
| 5 | `sad` | Grief, tiredness, a memory that hurts | 14 |
| 6 | `startled` | Surprise, a sudden thought, shock | 7 |
| – | `taken` | One Voice speaks through them | 0, but the story needs it |

**Order on every sheet:** top row `calm`, `warm`, `stern`; bottom row `worried`, `sad`, `startled`.

**Why six.** Nothing in the sample needed a seventh. Separate faces for laughing and for shouting would help only Huo and Shi, and would need 22 more pictures. Six also fit a 3 × 2 sheet.

**Why `taken` needs no picture.** The story says that the face goes polite and empty. So the game shows `calm` with the colour gone, only ink. It works for every person and looks like nothing else in the game.

**In the data** a line gets one more word, and only if it isn't calm:

```
scene:    {"who": "yan", "mood": "startled", "text": "…"}
told:     {"who": "", "face": "m_shen", "mood": "stern",
           "text": "“Word for word,” said Mistress Shen."}
talk:     {"text": ["…", "~…"], "mood": ["warm", "sad"]}
caption:  ["m_huo", "Two abreast!", "stern"]
```

- `mood` stands once and counts for both languages.
- In a **talk with somebody**, their portrait stays on told pages as well. Otherwise the mender would show his face on only 17 of 52 pages. The name is left out there, as today.
- In a **scene**, a told line shows a face only if `face` says whose. If nobody in particular speaks, there is no portrait.
- An answer's reply can have a `mood` of its own.

**Tagging what exists:** when you have agreed, I will read the 452 passages and the 63 scene lines and set the moods. In the sample about a quarter were calm, so about three quarters need the word. A small tool then lists person, line and mood, so that you can check them in one go.

## 3. The screen

Sizes are in the game's own points: a PC has 1280 × 720. A long phone has about 1200 × 554, because text there is 1.3 times larger (measured in the settings).

### A talk that stops the game

PC and controller:

```
+------------------------------------------+
|                                          |
|        (the place and the speaker)       |
|   .------.                               |
|  (  face  )                              |
|  (        )-------------------------.    |
|  (  Yan   )  Yan                    |    |
|  (        )  Army? What army?       |    |
|  (        )                 [Go on] |    |
|   '------'--------------------------'    |
|                              A  Go on    |
+------------------------------------------+
```

Phone, with answers to choose:

```
+------------------------------------------+
|  .-----.                                 |
| ( face  )-----------------------. .---.  |
| ( aunt  ) Your aunt             |( you )  |
| (       ) Have you been         |(     ) |
| (       ) dreaming?             |(     ) |
| (       ) [Yes. The same one.]  |(     ) |
|  '-----'  [No.]                 | '---'  |
+------------------------------------------+
```

- **Left is always the person who speaks. Right is always you,** smaller, and only while there are answers. The faces look at each other. Pictures are never mirrored, because that would close the robe on the wrong side.
- **Your own face** is calm unless the line says otherwise (one more word, `"you": "worried"`). It doesn't change with the answer under your finger: that would hint at which answer is "right".
- **Box:** stays light paper, as in the rest of the game. Your example has a dark one. The portrait overlaps its left edge by about 50 points.
- **Sizes:** portrait 280 high on PC, 230 on a phone, yours 170. Never more than 42% of the screen's height.
- **Name and answers** stay where they are. Controller and touch work as today.
- **Little room** (old 16:9 phones, or very large text): first your own face goes, then the speaker's shrinks, then it goes. Text and answers come first.

**Is there room for the words?** Measured with the game's font at the usual size:

| Width for words | Chinese, 95% of passages | Longest | English, 95% | Longest |
| --- | --- | --- | --- | --- |
| 732, today | 3 lines | 5 | 5 lines | 8 |
| 560, with portrait (reckoned small) | 4 lines | 6 | 6 lines | 11 |
| 520, short phone | 4 lines | 6 | 7 lines | 11 |

Yes. Eleven lines are about 300 points (estimate) and still fit on a phone with one button. With more, the box scrolls as it does today.

### Captions that never stop the game

**Recommendation: yes, a small one,** only for the eleven, cut to the face.

```
  (stick)  .--. Huo  Two abreast!    (attack)
           '--' There's only two
                of us?
```

- 64 points high on PC, 56 on a phone, left of the dark strip and a part of it.
- On a long phone there are about 720 points between the thumbs. Strip and face need about 600 at most (both calculated from the code). On a short phone both are smaller, about 430 of 510 points. With very large touch buttons the face is left out.
- It doesn't rise into the button in the middle, the health bars or the warnings on the ground.
- It changes only with the next caption and never moves.
- A switch in the settings: **Faces beside captions: on / off.**

**Safe areas:** I found nothing in today's code that asks the phone for its notch. The new portrait will ask, and keep 24 points from the edge at least. To be checked on a real phone.

## 4. Engine work

### Files

| File | Change |
| --- | --- |
| `scripts/ui/portrait.gd` **new** | Finds, loads and draws one face. Stand-in and `taken` as well |
| `scripts/ui/talk_panel.gd` | Left and right face, new width |
| `scripts/ui/fight_hud.gd` | Small face in captions |
| `scripts/journey.gd`, `roaming.gd`, `set_piece.gd` and the set pieces | Hand on who speaks and the mood. 28 calls for captions, about 150 short calls that use them (measured). Without a mood they mean calm, so most stay as they are |
| `scripts/core/data_check.gd` | Knows the moods; a caption may have 2 or 3 parts |
| `data/world.json`, `data/zones.json` | `"portrait": "wenren"` on a person, then `mood` and `face` on lines |
| `title_panel.gd`, `look_page.gd`, `settings_panel.gd`, `data/words.json` | Choosing the hero, the switch |
| `data/credits.json` | An entry for the pictures. A test fails without it |
| `art/cut_portraits.py`, `art/draw_portrait_shades.py` **new** | Cut the sheets; draw the stand-ins |

Two entries of one person can share a portrait: the aunt of the prologue and the Tea Keeper, or Ah Shu and "Ah Shu?".

### Pictures

- **Your sheet:** `art/source/portraits/wenren.png`, 1536 × 1024 or larger, always 3:2. `art/` is not part of the download.
- **In the game:** `assets/portraits/wenren_calm.webp` and so on, 512 × 512 each. On a full HD screen the portrait is about 420 to 450 pixels high, so 512 is enough.

### Cutting a sheet

1. Divide by 3 and by 2. Each cell has an empty margin of 6% at the top and the sides.
2. Look for the head in each cell and move the cell so that all six sit in the same place. Warn if one needs more than 4%.
3. **Background:** the sheet has one flat paper colour. The tool removes it from the edges inwards and stops at the brush outline. So a white gown stays white. What is left at the edge is paper, which suits the style.
4. If an outline has gaps, we make that sheet again on flat pale blue, or close the gap by hand.
5. Save a contact sheet on light and dark ground to look at.

### Size on the phone

| | Calculation | Result |
| --- | --- | --- |
| Download, likely | 66 × 512 × 512 points × 0.08 bytes (average of our film pictures, measured) | **about 1.4 MB** |
| Download, bad case | the same × 0.15 bytes | **about 2.6 MB** |
| Web version today | compressed local build of 1 January, measured | 29 MB |
| Limit in our build check | | 50 MB |
| Memory for one face | 512 × 512 × 4 bytes | 1 MB |
| Memory, at most 12 faces kept | | **12 MB** |
| If all 66 stayed in memory | we don't do that | 66 MB |

The download sizes are an estimate until the first real sheet is cut.

**Loading:** our web version has no second thread. So the next line's face is loaded while you read the present one, and faces stay until 12 newer ones are there. Everything is in the game's one big file, so the installed version works offline.

### Until your pictures are here

- **Silhouettes in ink, made by a script from the game's own 3D figures,** so each is different: Jiu's hood, Shi's bald head and wide neck, Huo's helmet, Shen's high knot, Wenren's beard.
- **The expression shows in two ways:** the head moves a little (warm leans in, sad sinks, startled lifts) and one small brush mark stands beside it: a rising curve, two hard strokes, a wavy line, a falling stroke, three short rays. Calm has none.
- The marks go when the real picture arrives.

**If a picture is missing:** that mood → `calm` → silhouette → no portrait, and the words use the full width. The game never stops for it.

### Saves, friends, tests

- **Old saves** keep working. The portrait follows the man or woman that is already saved. Nothing new has to be stored for that.
- **Friends:** everybody sees talks on their own screen, so nothing new is sent. Their heroes look as they do today.
- **Tests:** every mood and face in the data exists; a missing picture falls back; the longest lines fit in both languages on 1280 × 720, 1200 × 554 and 985 × 554; no portrait over stick or buttons; the two languages never mix; old hero files open; no more than 12 faces in memory; pictures of both screens to look at.

## 5. One man, one woman: what happens to hero creation

**Today (measured):** man or woman, 5 skins, 4 faces each, 6 eye shapes, 6 eye colours, 5 hairs, 4 hair colours, 3 beards, 3 outfits, 7 colours, then a name. A painted portrait can't follow all that.

| Way | What the player does | Good | Bad |
| --- | --- | --- | --- |
| **A** | Picks the man or the woman, and a name. Body and face are fixed | Portrait and figure always match. Creation takes seconds | The editor for faces goes, and with it the choice of skin colour |
| **B** | Everything as today, and the portrait follows man or woman | Nothing is lost | A dark-skinned, shaved hero may get a pale portrait with a topknot |
| **C** | As today, and the portrait is a picture of their own 3D head | Always matches | No painted hero, no real expressions |

**I recommend A, with clothes and colour still free.** It is how I read your request. The 3D man and woman are made to look like their sheets.

- **The colour of the clothes** can differ from the portrait. That is normal when a hero changes robes, and only the collar shows.
- **Old heroes** keep their face. They get the portrait of their man or woman, and the book offers once: "Take the face of the portrait". Nobody is changed without being asked.
- **The code for the free editor stays,** switched off, because all villagers are made with it.
- **Names** stay free. The portraits have no name of their own.

**This one is your decision:** it takes something away that works today (question 2).

### Portraits and 3D figures don't match everywhere

I looked at the 3D heads. Things you should know:

| Who | 3D today | Text | In the prompt |
| --- | --- | --- | --- |
| Aunt Jiu | A cloth covers mouth and nose | – | ✚ Cloth pulled down, or nobody sees an expression |
| Captain Huo | Helmet, no beard | The Chinese script gives him a beard or moustache | ✚ No helmet, short beard |
| Master Wenren | Black hair and beard | In chapter 3 a pupil who missed twenty years is shocked by his hair | ✚ Mostly gray |
| Your aunt | The same body and purple robe as Mistress Shen | – | ✚ Village clothes of her own |
| The mender | A huge gourd on his back | Not mentioned | Left out |

I suggest fixing these five 3D figures in the same step.

**A mistake I found on the way:** some villagers get their looks by chance, and it goes wrong. **Su He and the Woman on the Boat are men with beards, and the Girl on the Pier has a long white beard.** The Half-Awake Man, one of the Four Husbands and two boys have a woman's body. This is a small repair that doesn't need the portraits.

## 6. Prompts

See [portraits-prompts.md](portraits-prompts.md): 11 prompts, each complete in itself, plus the trial and a checklist.

## 7. Steps and questions

| Step | What | Who |
| --- | --- | --- |
| 1 | Answers to the questions below | You |
| 2 | **Trial sheet: Master Wenren.** His white gown on light paper is the hardest to cut, and his beard shows at once if the face changes | You |
| 3 | The engine with silhouettes, the moods in the data, captions, tests. On `test` first | Claude |
| 4 | Cut the trial sheet, look at it on phone and PC, correct the prompts | Both |
| 5 | The other ten sheets, in the order Yan, the two heroes, the mender, Shi, Jiu, Huo, Shen, aunt, Shu | You |
| 6 | Cut and put them in; hero creation; the five 3D figures | Claude |
| 7 | You play prologue and chapter 1 and note wrong moods | You |

Steps 2 and 3 don't wait for each other.

**Questions**

1. **Are these 11 the right ones?** *I recommend yes; tier 2 after you have seen them in the game.*
2. **Does the free face editor go** when there is one man and one woman? *I recommend yes, with clothes and colour still free, and old heroes unchanged.*
3. **Small faces in captions too?** *I recommend yes, with a switch.*
4. **Light paper box, or dark as in your example?** *I recommend light: every other page of the game is paper.*
5. **Which tool will you use, and do its terms allow the pictures in a published game?** *The credits page must name the source. I can't check this without knowing the tool.*
