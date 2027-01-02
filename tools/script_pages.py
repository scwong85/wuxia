"""Writes the scenes and talk of a chapter as they are in the game to docs/script/<name>-played.<language>.md, for reading.

Usage: python3 tools/script_pages.py
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORLD = json.loads((ROOT / "data/world.json").read_text())
WORDS = json.loads((ROOT / "data/words.json").read_text())
HERE = {  # scenes in the order in which they come, and whom one can speak to
    "prologue": (["wake", "tag", "fair", "ring", "hold_tingyu", "hold_cangfeng", "hold_pozhen", "hold_duanjiang", "hold_hanyue", "warm_up", "bouts", "two", "won_qingyan", "won_wudeng",
                  "won_beishuo", "won_hanting", "won_zhenyue", "last", "errand", "creek", "play", "deeds", "stage", "after"], ["aunt", "shu", "headman", "player", "mender", "washer", "vagrant"]),
}
SAY = {
    "zh": dict(title="演出本", you="你", scenes="场景", talk="与人攀谈", intro="这是游戏里实际演出的台词，由 `tools/script_pages.py` 从数据写出，请勿手改。*斜体*是叙述，「▸」是你可以选的话，方框里是读到的字。", colon="："),
    "en": dict(title="as it is played", you="You", scenes="Scenes", talk="Talking to people", intro="These are the lines as they are in the game, written by `tools/script_pages.py`; do not edit them here. *Italics* are told, “▸” is an answer you can choose, and a frame is something you read.", colon=": "),
}
OPENING = ("task:spring", "flag:home", "flag:trial", "flag:dusk", "flag:calm", "flag:flood", "flag:tag", "flag:met_vagrant", "flag:errand", "flag:chorus", "flag:warm")


def say(text, language):
    return (WORDS["en"] if language == "en" else WORDS["zh"]).get(text, text)


def pages(text):
    return text if isinstance(text, list) else [text]


def line(who, text, language, mark=""):
    text = say(text, language)
    kind, text = (text[0], text[1:]) if text and text[0] in "~@=" else ("", text)
    if kind == "=":
        return f"{mark}`{text}`".replace("\n", " / ")
    if who == "" or kind == "~":
        return f"{mark}*{text}*"
    name = SAY[language]["you"] if who == "me" or kind == "@" else say(WORLD["people"][who]["name"] if language == "zh" else WORLD["people"][who].get("english", WORLD["people"][who]["name"]), language)
    return f"{mark}**{name}**{SAY[language]['colon']}{text}"


def part(who, one, language):
    made = [line(who, text, language) for text in pages(one["text"])]
    for answer in one.get("answers", []):
        made.append(f"> ▸ **{say(answer['text'], language)}**")
        made += [line(who, text, language, "> ") for text in pages(answer.get("reply", []))]
    return made


for name, (scenes, people) in HERE.items():
    for language, its in SAY.items():
        made = [f"# {name} · {its['title']}", its["intro"], f"## {its['scenes']}"]
        for scene in scenes:
            made.append(f"### `{scene}`")
            for one in WORLD["scenes"][scene]["lines"]:
                made += part(one["who"], one, language)
        made.append(f"## {its['talk']}")
        for who in people:
            made.append(f"### {line(who, '', language).strip('*：: ')}")
            for one in WORLD["people"][who]["talk"]:
                when = " ".join(one.get("if", []))
                if not one.get("if") or any(key in when for key in OPENING):
                    made += part(who, one, language) + ["---"]
        (ROOT / f"docs/script/{name}-played.{language}.md").write_text("\n\n".join(made) + "\n")
