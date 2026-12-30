#!/usr/bin/env python3
"""Lets five typical heroes fight at levels 1, 10, 20 and 30 and prints how long they take, beside the targets in PLAN.md.
Usage: tools/heroes.py [repeats] [fight ...]
       tools/heroes.py styles [repeats] [fight]   every style in both hands, without a 内功
       tools/heroes.py inners [repeats] [fight]   every 内功 with the same sword; SOME=yangxi,jianxi for a few
       tools/heroes.py pairs [repeats] [fight]   every style with every 内功, 300 fights: some minutes
       tools/heroes.py accords [repeats] [fight]   every style with its own 内功, once with and once without what 相合 adds
       tools/heroes.py builds [repeats] [fight]   the builds of tools/builds.json, ranked; SOME= as above
       LEVEL=30 for another level, JOBS=2 for fewer at a time, OUT=file.json to keep the results
       tools/heroes.py insights [repeats] [fight]   every 顿悟 alone, and some that come together, with the same hero
       tools/heroes.py stones [repeats] [fight]   every stone alone in robe, shoes and pendant, and all four places filled"""
import json, os, re, subprocess, sys
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# name: styles, 内功, and how the points are spread
HEROES = {
    "sabre": ("duanjiang", "pozhen", "panyue", {"force": 0.69, "body": 0.31}),
    "dagger": ("cangfeng", "tingsong", "liulan", {"agility": 0.69, "insight": 0.31}),
    "needle": ("qiansi", "gudeng", "hantan", {"breath": 0.69, "agility": 0.31}),
    "fist": ("hanyue", "saoye", "guixu", {"body": 0.5, "force": 0.5}),
    "allround": ("tingyu", "duanjiang", "chiyao", {"force": 0.2, "agility": 0.2, "body": 0.2, "breath": 0.2, "insight": 0.2}),
}
# level: mastery, difficulty of the area, and what usual equipment adds
LEVELS = {
    1: (0, 1, ""),
    10: (1, 2, "damage:0.06,life:0.08,harm:-0.04"),
    20: (2, 4, "damage:0.11,life:0.14,harm:-0.07,posture:0.08"),
    30: (3, 5, "damage:0.18,life:0.22,harm:-0.1,posture:0.12,wait:-0.06"),
}
if "ONLY" in os.environ:  # ONLY=30 looks at one level
    LEVELS = {int(os.environ["ONLY"]): LEVELS[int(os.environ["ONLY"])]}
FIGHTS = {"bandits": "ordinary", "tower": "elite", "keeper": "boss"}


INNER_WAYS = {}
WAYS = {}  # hero: the 变招 of both styles, where they are not the first ones
PLAIN = set()  # heroes who go without what 相合 adds
BRINGS = {}  # hero: the 顿悟 it has
SET = {}  # hero: the stones in robe, shoes and pendant
STACKS = {"blows": "chain,chain2,whirl,cold", "strong": "spill,draw,embers,borrow", "moments": "trail,draw_new,meteor", "last": "storm,seal,embers", "eight": "chain,chain2,cold,spill,embers,borrow,trail,storm"}


def one(job):
    hero, level, fight, turn = job
    first, second, inner, share = HEROES[hero]
    tier, difficulty, extra = LEVELS[level]
    points = " ".join("%s=%d" % (k, round(v * 2 * (level - 1))) for k, v in share.items())
    first_ways, second_ways = WAYS.get(hero, ["0,0,0", "0,0,0"])
    more = "epiphanies=" + BRINGS[hero] if hero in BRINGS else ""
    line = f"scene=trial auto=1 quit=1 fight={fight} skill=0.8 difficulty={difficulty} level={level} tier={tier} inner={inner} ways1={first_ways} ways2={second_ways} inner_way={INNER_WAYS.get(hero, 0)} style1={first} style2={second} extra={extra} {points} {more} stones={SET.get(hero, '')}{' accord=0' if hero in PLAIN else ''}"
    done = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--fixed-fps", "60", "--quit-after", "9000", "--"] + line.split(),
                          cwd=ROOT, capture_output=True, text=True, timeout=110)
    for bad in sorted(set(re.findall(r"SCRIPT ERROR: .*\n.*", done.stdout + done.stderr))):
        print(job, bad)
    found = re.search(r"TRIAL_RESULT (\{.*\})", done.stdout)
    return job, json.loads(found.group(1)) if found else None


def compare(kind, repeats, fight):
    global HEROES
    if kind == "styles":
        names = json.load(open(f"{ROOT}/data/progress.json"))["styles"]
        families = json.load(open(f"{ROOT}/data/weapons.json"))
        families = families.get("families", families)
        names = [n for n in names if n in os.environ["SOME"].split(",")] if "SOME" in os.environ else names
        HEROES = {n: (n, n, "", {families[json.load(open(f"{ROOT}/data/styles/{n}.json"))["family"]]["grows"]: 0.4, "breath": 0.3, "body": 0.3}) for n in names}
    elif kind == "pairs":
        families = json.load(open(f"{ROOT}/data/weapons.json"))
        families = families.get("families", families)
        names = json.load(open(f"{ROOT}/data/progress.json"))["styles"]
        names = [n for n in names if n in os.environ["SOME"].split(",")] if "SOME" in os.environ else names
        HEROES = {}
        for n in names:
            grows = families[json.load(open(f"{ROOT}/data/styles/{n}.json"))["family"]]["grows"]
            for i in json.load(open(f"{ROOT}/data/neigong.json")):
                HEROES[n + "+" + i] = (n, n, i, {grows: 0.4, "breath": 0.3, "body": 0.3})
    elif kind == "accords":
        families = json.load(open(f"{ROOT}/data/weapons.json"))
        HEROES = {}
        for n in json.load(open(f"{ROOT}/data/progress.json"))["styles"]:
            if "SOME" in os.environ and n not in os.environ["SOME"].split(","):
                continue
            style = json.load(open(f"{ROOT}/data/styles/{n}.json"))
            for name in (n, n + "-"):
                HEROES[name] = (n, n, style["accord"]["inner"], {families[style["family"]]["grows"]: 0.4, "breath": 0.3, "body": 0.3})
            PLAIN.add(n + "-")
    elif kind == "builds":
        for n, b in json.load(open(f"{ROOT}/tools/builds.json")).items():
            if "SOME" not in os.environ or n in os.environ["SOME"].split(","):
                HEROES[n] = (*b["styles"], b["inner"], b["share"])
                WAYS[n] = b.get("ways", ["0,0,0", "0,0,0"])
                INNER_WAYS[n] = b.get("inner_way", 0)
        for n in [n for n in HEROES if n not in WAYS]:
            del HEROES[n]
    elif kind == "insights":
        BRINGS.update({n: n for n in json.load(open(f"{ROOT}/data/epiphanies.json"))}, **STACKS)
        HEROES = {n: (("tingyu", "duanjiang") if n != "scatter" else ("liuying", "tingyu")) + ("chiyao", {"force": 0.3, "agility": 0.2, "breath": 0.2, "body": 0.3}) for n in ["none"] + list(BRINGS)}
        HEROES["thrower"] = HEROES["scatter"]
    elif kind == "stones":
        stones = [n for n, one in json.load(open(f"{ROOT}/data/craft.json"))["supplies"].items() if one["kind"] == "stone"]
        SET.update({f"{slot}.{n}": f"{slot}:{n}" for slot in ("robe", "shoes", "jade") for n in stones})
        full = {"struck": "robe:echo,shoes:lode,jade:echo", "leaps": "robe:wind,shoes:thunder,jade:lode", "dashes": "robe:thunder,shoes:echo,jade:thunder"}
        SET.update(full, **{n + "++": ",".join(one + "++" for one in what.split(",")) for n, what in full.items()})
        BRINGS.update({"weapon": "thunder", **{n: "thunder" for n in full}, **{n + "++": "thunder++,echo++" for n in full}})
        names = ["none", "weapon"] + list(SET)
        names = [n for n in names if n in os.environ["SOME"].split(",")] if "SOME" in os.environ else names
        HEROES = {n: ("tingyu", "duanjiang", "chiyao", {"force": 0.3, "agility": 0.2, "breath": 0.2, "body": 0.3}) for n in names}
    else:
        names = [""] + list(json.load(open(f"{ROOT}/data/neigong.json")))
        names = [n for n in names if n in os.environ["SOME"].split(",")] if "SOME" in os.environ else names
        HEROES = {n or "none": ("tingyu", "duanjiang", n, {"force": 0.2, "agility": 0.2, "breath": 0.3, "body": 0.3}) for n in names}
    with ThreadPoolExecutor(int(os.environ.get("JOBS", 4))) as pool:
        got, left = defaultdict(list), defaultdict(list)
        for (hero, *_), r in pool.map(one, [(h, int(os.environ.get("LEVEL", 20)), fight, t) for h in HEROES for t in range(repeats)]):
            if r:
                got[hero].append(r["seconds"] if r["won"] else None)
                left[hero].append(r["health"])
    if "OUT" in os.environ:
        json.dump({h: {"seconds": v, "health": left[h]} for h, v in got.items()}, open(os.environ["OUT"], "w"))
    middle = {h: sorted(t for t in v if t) for h, v in got.items()}
    middle = {h: sum(t) / len(t) if t else 0.0 for h, t in middle.items()}
    usual = sorted(middle.values())[len(middle) // 2]
    for hero, times in got.items():
        print(f"  {hero:10} {middle[hero]:5.1f}s  x{middle[hero] / usual:.2f}   lost {times.count(None)}   health left {sum(left[hero]) / len(left[hero]):.0f}%   {times}")


def main():
    if len(sys.argv) > 1 and sys.argv[1] in ("styles", "inners", "insights", "stones", "pairs", "accords", "builds"):
        return compare(sys.argv[1], int((sys.argv + ["3"])[2]) if len(sys.argv) > 2 else 3, sys.argv[3] if len(sys.argv) > 3 else "keeper")
    repeats = int(sys.argv[1]) if len(sys.argv) > 1 else 2
    fights = sys.argv[2:] or list(FIGHTS)
    jobs = [(h, l, f, t) for f in fights for l in LEVELS for h in HEROES for t in range(repeats)]
    got = defaultdict(list)
    with ThreadPoolExecutor(int(os.environ.get("JOBS", 4))) as pool:
        for (hero, level, fight, _), result in pool.map(one, jobs):
            got[fight, level, hero].append(result)
    for fight in fights:
        print(f"\n{fight}: seconds, and hits for each enemy (health left in %, ! lost, ? no end)")
        for level in LEVELS:
            cells, times = [], []
            for hero in HEROES:
                results = [r for r in got[fight, level, hero] if r]
                if not results:
                    cells.append(f"{hero} ?")
                    continue
                seconds = sum(r["seconds"] for r in results) / len(results)
                hits = sum(r["hits"] for r in results) / len(results)
                times.append(seconds)
                count = {"bandits": 9}.get(fight, 1)
                lost = "!" * sum(not r["won"] for r in results)
                cells.append(f"{hero} {seconds:.0f}s {hits / count:.0f}h ({sum(r['health'] for r in results) / len(results):.0f}%){lost}")
            print(f"  level {level:2}: " + "  ".join(cells) + (f"   slowest/fastest {max(times) / min(times):.2f}" if times else ""))


main()
