#!/usr/bin/env python3
"""Writes part 2 (styles) and the table of schools in docs/martial-arts-guide.md anew from the files in data/.
Usage: tools/guide.py        run it after any change of a style"""
import json, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
read = lambda p: json.load(open(f"{ROOT}/data/{p}.json"))
words, families, schools, inners = read("words"), read("weapons"), read("schools"), read("neigong")
inner = inners if isinstance(inners, dict) else {i["id"]: i for i in inners}
styles = [read("styles/" + i) for i in read("progress")["styles"]]
UNIT = 20  # health for damage 1
PART = {"basic": "攻", "strong": "强", "answer": "answer", "ultimate": "绝"}


def en(name):
    return words.get("en", {}).get(name, "")


def both(name):
    return f"{name} {en(name)}".strip()


def num(x, n=2):
    return f"{x:.{n}f}".rstrip("0").rstrip(".") if n else str(round(x))


def shape(m):
    s, t = m["shape"], m["shape"]["type"]
    if "throw" in m:
        t = m["throw"]
        return f"{t.get('count', 1)} thrown, {num(t['range'], 1)} m" + (", comes back" if t.get("returns") else "")
    r = num(s.get("radius", s.get("reach", s.get("length", 0))), 1)
    if t == "arc": return f"arc in front, {r} m, {round(s['degrees'])}°"
    if t == "capsule": return f"narrow line, {r} m" if "length" not in s else f"narrow line, {num(s['length'], 1)} m, {num(2 * s.get('radius', 0.5), 1)} m wide"
    if t == "circle":
        ahead = s.get("forward", s.get("ahead", s.get("offset", 0)))
        return f"circle of {r} m" + (f", {num(ahead, 1)} m ahead" if ahead else "")
    t = "strip" if t == "line" else t
    sizes = " × ".join(num(v, 1) for k, v in s.items() if k != "type" and isinstance(v, (int, float)) and v)
    return f"{t}, {sizes} m"


def hits(m):
    n, f = len(m["hitWindowsMs"]), m.get("final", {})
    d = [m["damage"]] * n; p = [m["posture"]] * n
    if f and n: d[-1] = f.get("damage", d[-1]); p[-1] = f.get("posture", p[-1])
    return n, sum(d), sum(p)


def also(m):
    out = []
    if m.get("heavy"): out.append("heavy")
    elif m.get("final", {}).get("heavy"): out.append("last hit heavy")
    d = m["dash"]["metres"]
    if abs(d) >= 1.5 or d < -0.3: out.append(f"{num(abs(d), 1)} m {'forward' if d > 0 else 'back'}")
    for k, t in {"through": "passes through enemies", "steady": "small hits do not stop you", "turnMs": "turns round behind them", "airBonus": "more in the air", "heldBonus": "more against held"}.items():
        if m.get(k): out.append(t)
    if m.get("pull"): out.append(f"pulls {num(m['pull'], 1)} m")
    if m.get("hold"): out.append(f"holds {num(m['hold']['ms'] / 1000, 1)} s")
    if m.get("bleed"): out.append("wound")
    if m.get("answer"): out.append("waits for a blow and answers it")
    return ", ".join(out) or "–"


def line(label, st, mid):
    m = st["moves"][mid]; k = st.get("might", 1)
    n, d, p = hits(m)
    return f"| {label} | {both(m['name'])} | {round(d * UNIT * k)}{f' in {n} hits' if n > 1 else ''} | {round(p * k)} | {shape(m)} | {num(m['cancelFromMs'] / 1000)} s | {also(m)} |"


def fix(text, numbers):
    """The numbers of a deed, written into its sentence."""
    return text % numbers if "%d" in text else text


def section(st):
    f, arts = families[st["family"]], st["arts"]
    where = next((s for s in schools.values() if st["id"] in s["styles"]), None)
    learned = f"taught by {where['name']} {where['english']} ({'first' if where['styles'][0] == st['id'] else 'second'})" if where else "found on the road"
    sg, ac = st["sign"], st["accord"]
    LV = ["", " (level 4)", " (level 7)", " (level 10)"]
    out = [f"### {st['name']} {st['english']} (`{st['id']}`)", "",
           f"{f['name']} {f['english']} · {learned} · grows with {f['grows']} and breath · 强 every {num(arts['strong']['seconds'])} s, 绝 every {num(arts['ultimate']['seconds'])} s", "",
           st["about"], "",
           f"- **Signature {sg['name']} {sg['english']}:** {sg['about']} *Its deed for a 突破 without a teacher: {fix(sg['deed']['text'], ' / '.join(map(str, sg['deed']['needs'])) if '%s' in sg['deed']['text'] else sg['deed']['needs'][0])}* (then {sg['deed']['needs'][1]}, then {sg['deed']['needs'][2]})",
           f"- **相合 with {inner[ac['inner']]['name']} {inner[ac['inner']]['english']}: {ac['name']} {ac['english']}.** {ac['about']}", "",
           "| Button | Move | Damage | Posture | Shape | Free after | Also |", "| --- | --- | --- | --- | --- | --- | --- |"]
    seen = set()
    for c in arts["chain"]:
        for i, m in enumerate(c["moves"]):
            if m not in seen: seen.add(m); out.append(line(f"攻 {i + 1}{LV[c['tier']]}", st, m))
    for m in arts.get("more", {}).get("basic", []): seen.add(m); out.append(line("攻, changed", st, m))
    for when, label in [("plain", "强"), ("dash", "强 after a dash"), ("counter", "answer")]:
        for c in arts["strong"]["moves"]:
            if c["when"] != when: continue
            for m in c["moves"]:
                if (when, m) not in seen: seen.add((when, m)); out.append(line(label + LV[c["tier"]], st, m))
    for m in arts.get("more", {}).get("strong", []): out.append(line("强, changed", st, m))
    for c in arts["ultimate"]["moves"]: out.append(line("绝" + LV[c["tier"]], st, c["move"]))
    out += [line("finisher", st, st["finisher"]), "", "| 变招 at | One way | The other way |", "| --- | --- | --- |"]
    for lv, pair in zip((4, 7, 10), st["ways"]):
        out.append(f"| Level {lv} | " + " | ".join(f"**{w['name']} {w['english']}** ({PART[w['part']]}). {w['about']}" for w in pair) + " |")
    return "\n".join(out) + "\n"


def main():
    path = f"{ROOT}/docs/martial-arts-guide.md"
    text = open(path).read()
    head = ["## 2. Styles", "", f"There are {len(styles)} styles a hero can learn, five for each weapon. This part is written by `tools/guide.py` from the files in `data/`.", "",
            "Every style has a **signature**, one small rule of its own that works from the first level, and one 内功 it is in accord with (**相合**): once both have passed their first 突破, the signature does more while that 内功 is active.", "",
            "| Style | Id | Weapon | Learned | 外功 / 内劲 | Factor | Signature | 相合 |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
    for st in styles:
        where = next((s for s in schools.values() if st["id"] in s["styles"]), None)
        o = round(st.get("outer", families[st["family"]]["outer"]) * 100)
        head.append(f"| {st['name']} {st['english']} | `{st['id']}` | {families[st['family']]['name']} | {where['name'] if where else 'found'} | {o} / {100 - o} | ×{num(st.get('might', 1))} | {st['sign']['name']} {st['sign']['english']} | {inner[st['accord']['inner']]['name']}: {st['accord']['name']} {st['accord']['english']} |")
    head += ["", "- **外功 / 内劲**: how much of each blow is outer and inner force. 甲 holds the outer part off, 罡 the inner part.",
             "- **Factor** (`might`): multiplies all damage and posture damage of the style. It evens the styles out and says nothing about how strong a style is.",
             "- **Damage** and **posture** below are for one enemy touched by every hit at the first level, with the factor. An ordinary enemy has 40 to 74 health and 40 to 64 posture.",
             "- **Free after** is the time until the next attack can start. **Changed** moves are played while the signature asks for them.", ""]
    body = "\n".join(head) + "\n" + "\n".join(section(s) for s in styles)
    text, n = re.subn(r"## 2\. Styles\n.*?(?=## 3\. 内功)", lambda _: body + "\n", text, flags=re.S)
    assert n == 1
    open(path, "w").write(text)
    print(len(styles), "styles written")


if __name__ == "__main__":
    main()
