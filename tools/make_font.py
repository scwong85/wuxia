"""Cuts a font down to the characters the game uses, because browsers have no system font to fall back on.

Run it again after adding Chinese text to data/, scripts/ or scenes/; tests/unit/test_font.gd fails until you do.
Usage: python tools/make_font.py LXGWWenKai-Regular.ttf   (needs fonttools)
The licence reserves the original name for unmodified copies, so the cut font is called "Wuxia Kai".
"""
import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[1]
text = set(map(chr, [*range(0x20, 0x7F), *range(0xA0, 0x180)])) | set("·…—–×→“”‘’")
for folder, kinds in (("data", (".json",)), ("scripts", (".gd",)), ("scenes", (".tscn",))):
    for file in (ROOT / folder).rglob("*"):
        if file.suffix in kinds:
            text |= {c for c in file.read_text("utf-8") if ord(c) > 0x7F}
font = TTFont(sys.argv[1])
missing = [c for c in text if ord(c) not in font.getBestCmap()]
cutter = subset.Subsetter(subset.Options(layout_features=["kern", "liga"], hinting=False, name_IDs=["*"]))
cutter.populate(text="".join(text))
cutter.subset(font)
for record in font["name"].names:
    if record.nameID in (1, 3, 4, 16):
        record.string = "Wuxia Kai"
    elif record.nameID == 6:
        record.string = "WuxiaKai-Regular"
out = ROOT / "assets/fonts/wuxia_kai.ttf"
out.parent.mkdir(parents=True, exist_ok=True)
font.save(out)
print(f"{len(text)} characters, {out.stat().st_size // 1024} KB, not in the font: {missing}")
