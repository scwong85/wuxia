# Less telling, more talking: what it would take

Asked for after play: never mix narration and speech on one page, because then no portrait can be shown; and go through the whole script, so that
people say and do things in place of being told about. This page is the check, and the order of the work.

**Done:** the acting, Yan's map, and the prologue with the people in it: 115 pages in its scenes, 4 of them told (62 of 98 before). To be judged in play before the other chapters.
The lines as they are played: `docs/script/prologue-played.zh.md` and `.en.md`, written by `python3 tools/script_pages.py`.

## What is there now

Pages of the scenes, counted by `data/world.json` (answers' replies included):

| Chapter | Pages | Only a person speaks (portrait) | Speech and narration mixed | Only narration | Share of the Chinese text that is narration |
|---|---|---|---|---|---|
| Prologue | 98 | 36 | 10 | 52 | 64 % |
| 1 | 213 | 13 | 113 | 87 | 67 % |
| 2 | 73 | 22 | 17 | 34 | 69 % |
| 3 | 268 | 28 | 86 | 154 | 70 % |
| 4, step 1 | 8 | 0 | 3 | 5 | 88 % |
| **All** | **660** | **99** | **229** | **332** | **68 %** |

Outside the scenes, when you walk up to people and speak to them, 353 more lines are told and not said, and 249 of them hold speech.

So a portrait can be shown on 99 of 660 pages of the scenes. About 560 of these pages and about 350 lines of talk need work, in both languages:
roughly 48,000 Chinese characters are read through, and most of them are rewritten or go.

## The rule

1. A page is either somebody speaking, with the name and the portrait, or narration. Never both.
2. "She said", "he told you" and the like go. The name over the box says it.
3. What a person does is shown by the figure: it turns, walks, points, sits down, stops. If the game cannot show it, the person speaks of it, or it goes.
4. The hero speaks too, with their own name and portrait.
5. Writing that is read (a map, a letter, a stone) gets a page of paper of its own, not a sentence about it.
6. Narration stays where nobody could say it: the first look at a place, a blow of the story, the last line of a chapter. At most two pages in a row,
   and about one page in six.
7. What a clue of the mystery needs is never lost. Every note under 札记 must still have its line.
8. As before: Chinese and English are each written for themselves, and tell the same events.

## How a page is written

- `who` of a line in a scene is a person, `"me"` for the hero (portrait on the right), or `""` for what is told.
- In the talk of people and in replies the first letter tells it: `~` told, `@` the hero says it, `=` it is read from paper.
- `acts` of a line: `{"who", "clip", "to", "face"}`, see `scripts/view/acting.gd`. Gestures: tell, point, give, wave, nod, bow. Without `acts` whoever speaks turns to the hero and moves a hand. Afterwards everybody goes back.
- `tests/integration/test_acting.gd` has the list of scenes that are done and holds them to the rules.

## What the game needed first

- A line of a scene can say what people do: a gesture, a turn towards somebody, a few steps. Gestures that exist: talk, wave, write, eat, sit, sweep, bow,
  arms folded. Missing ones that the script asks for often: point, give, kneel, look away.
- People who only appear in one scene need a name over the box, and a place to stand. Where there is no portrait, there is none.
- The page of paper for things that are read.

## A scene as a sample: Yan and the map (chapter 3, 砚秋的地图)

Now: 10 pages, 0 with a portrait. After: 9 pages, all of them with a portrait.

| What is seen | Chinese | English |
|---|---|---|
| Yan kneels over the map, looks up, waves you over | **砚秋**：你来看。方圆百里，有名字的桥三十七座。 | **Yan**: Come look at this. There are thirty-seven bridges within a day's walk that somebody bothered to give a name to. |
| She points, one after another, and stops | **砚秋**：木桥不算，浮桥不算，发大水冲掉的……也不算。 | **Yan**: Forget the wooden ones. Forget the ones on boats. Forget the ones that got washed out in the— Just forget those. |
| The camera goes to the map | **砚秋**：剩下石头的，七座。六座有人走。只有这一座，在竹海当中，没有路通过去。 | **Yan**: That leaves seven stone ones, and people use six of them. And then there's this one, right in the middle of the Bamboo Sea. There's no road to it. |
| | **你**：没有路，造桥做什么？ | **You**: Who builds a bridge with no road to it? |
| | **砚秋**：从前有路。后来没有人走，竹子长满了。 | **Yan**: Nobody does. There was a road. People quit using it, and nobody can tell me why. |
| | **你**：你不一起去？ | **You**: You're not coming? |
| She looks at the shelves | **砚秋**：我走不开。底下几万册烂书，总要有人一页一页去翻。 | **Yan**: I can't. There's twenty thousand books turning to soup under this house, and somebody's got to go through them. |
| | **砚秋**：你替我看一看，桥上可还留下什么。一块碑也好，一个字也好。 | **Yan**: So you look for me, okay? A stone with writing on it. One word. Anything. |
| She folds the paper with the line and a half and puts it away | **砚秋**：他总不会还在那里罢。 | **Yan**: He wouldn't still be there. Would he? |

## Order of work

1. What the game needs, and this one scene with it, to be judged while playing.
2. The prologue (62 pages).
3. Chapter 1 (200 pages). The most mixed pages of all are here.
4. Chapter 2 and the first step of chapter 4 (59 pages).
5. Chapter 3 (240 pages).
6. The 353 lines of people whom you speak to, and the texts in `docs/script` to match.

The moods of the portraits hang on the words of a line, so each part also gets its moods anew. Chapters that are not built yet are written this way from the start.
