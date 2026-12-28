"""Builds assets/characters/people.glb: one skeleton, its clips, and a mesh per kind of person.

Usage: python art/blender/build_characters.py   (needs `pip install bpy`, or run it with Blender's own Python)
"""
import sys
from pathlib import Path

import bpy
import bmesh  # only exists once bpy is loaded
from mathutils import Matrix

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import costume as c  # noqa: E402
import foes  # noqa: E402
import forms  # noqa: E402
import heads  # noqa: E402
import heroes  # noqa: E402
import rig as r  # noqa: E402
import ultimates  # noqa: E402

SOURCE = HERE.parent / "source/ual1/AnimationLibrary_Godot_Standard.gltf"
OUT = HERE.parents[1] / "assets/characters/people.glb"
CLIPS = {"Idle_Loop": "idle", "Sword_Idle": "sword_idle", "Jog_Fwd_Loop": "run", "Sword_Attack": "sword_slash",
         "Hit_Chest": "hit", "Death01": "death", "Punch_Jab": "fist_jab", "Punch_Cross": "fist_cross"}


def body_part(source, triangles, tone, robe_hem, off=None):
    """A lighter copy of the mannequin, painted: `tone(point)` gives the pigment.

    What the robe always hides is cut away, so a thigh cannot poke through the cloth; `off(point)` names more of it."""
    obj = source.copy()
    obj.data = source.data.copy()
    bpy.context.scene.collection.objects.link(obj)
    obj.data.calc_loop_triangles()
    shrink = obj.modifiers.new("less", "DECIMATE")
    shrink.ratio = triangles / len(obj.data.loop_triangles)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier="less")
    hidden = bmesh.new()
    hidden.from_mesh(obj.data)
    under = [f for f in hidden.faces if all(abs(v.co.x) < 0.3 and robe_hem + 0.16 < v.co.z < 1.10 for v in f.verts) or off and any(off(v.co) for v in f.verts)]
    bmesh.ops.delete(hidden, geom=under, context="FACES")
    hidden.to_mesh(obj.data)
    hidden.free()
    obj.data.shade_smooth()
    for name in [a.name for a in obj.data.color_attributes]:
        obj.data.color_attributes.remove(obj.data.color_attributes[name])
    for layer in list(obj.data.uv_layers):
        obj.data.uv_layers.remove(layer)
    c.paint(obj.data, [(tone(v.co), 0.0, 1.0) for v in obj.data.vertices])
    return obj


def dressed(coat, trousers, skin=c.SKIN, boots=c.INK, arms=None):
    def tone(p):
        if abs(p.x) > 0.70:
            return skin
        if arms and abs(p.x) > 0.24 and p.z > 1.2:
            return arms
        if p.z < 0.26:
            return boots
        return trousers if p.z < 0.95 else coat
    return tone


def person(name, rig, parts, material):
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
        part.data.materials.clear()
        part.data.materials.append(material)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = parts[0]
    obj.name = obj.data.name = name
    if name not in WEAPONS:
        obj.parent = rig
        obj.modifiers.new("Rig", "ARMATURE").object = rig
        bpy.ops.object.vertex_group_limit_total(limit=4)
        bpy.ops.object.vertex_group_normalize_all(lock_active=False)
    obj.data.calc_loop_triangles()
    print(f"{name}: {len(obj.data.loop_triangles)} triangles")
    return obj


def costume(build, rig, weapon=None):
    shape = c.Shape()
    build(shape)
    if weapon:
        held = c.Shape()
        weapon(held)
        grip = rig.data.bones[r.WEAPON].matrix_local
        base = len(shape.points)
        shape.points += [grip @ p for p in held.points]
        shape.open += [tuple(i + base for i in f) for f in held.open]
        shape.faces += [tuple(i + base for i in f) for f in held.faces]
        shape.weights += held.weights
        shape.paint += held.paint
    return shape.build("part")


def hero(s):
    c.neckband(s, c.MOON)
    c.robe(s, c.MOON, 0.42, 1.0, 18, hem=(c.INDIGO, 0.8))
    c.sleeves(s, c.MOON, 1.15, 12, trim=(c.MID, 1.0))
    c.collar(s, c.INDIGO, 0.8)
    c.sash(s, c.MID, 1.0, 18)


def bandit(s):
    c.neckband(s, c.UMBER)
    c.robe(s, c.UMBER, 0.62, 0.75, 10)
    c.sleeves(s, c.UMBER, 0.75, 7)
    c.sash(s, c.RUST, 0.0, 10)
    c.straw_hat(s)


def monk(s):
    c.neckband(s, c.OCHRE)
    c.robe(s, c.OCHRE, 0.40, 0.85, 14)
    c.sleeves(s, c.OCHRE, 1.0, 10)
    c.shoulder_cloth(s, c.RUST)
    c.sash(s, c.UMBER, 0.0, 12)
    c.beads(s, c.INK)


def lady(s):
    c.neckband(s, c.MAUVE)
    c.robe(s, c.MAUVE, 0.24, 1.15, 18, hem=(c.INDIGO, 0.0))
    c.robe(s, c.INDIGO, 0.70, 0.95, 18)
    c.sleeves(s, c.MAUVE, 1.5, 12, trim=(c.INDIGO, 0.0))
    c.collar(s, c.MOON)
    c.sash(s, c.GOLD, 0.0, 16)


def scholar(s):
    c.neckband(s, c.PAPER)
    c.robe(s, c.PAPER, 0.24, 1.1, 18, hem=(c.MOSS, 0.0))
    c.sleeves(s, c.PAPER, 1.45, 12, trim=(c.MOSS, 0.0))
    c.mantle(s, c.MOSS, 0.12, 1.0)
    c.collar(s, c.MOSS)
    c.sash(s, c.MOSS, 0.0, 16)


def brute(s):
    c.robe(s, c.MOSS, 0.66, 0.9, 12)
    c.mantle(s, c.UMBER, 0.22, 1.25)
    c.sash(s, c.RUST, 0.0, 12)
    c.head_scarf(s, c.RUST)


def soldier(s):
    c.robe(s, c.RUST, 0.60, 0.8, 10)
    c.sleeves(s, c.RUST, 0.7, 7)
    c.armour(s, c.DARK, c.MID)
    c.sash(s, c.UMBER, 0.0, 10)
    c.neckband(s, c.UMBER)
    c.helmet(s, c.DARK, c.RUST)


def archer(s):
    c.neckband(s, c.MOSS)
    c.robe(s, c.MOSS, 0.60, 0.75, 10)
    c.sleeves(s, c.TAN, 0.7, 7)
    c.sash(s, c.UMBER, 0.0, 10)
    c.mantle(s, c.STRAW, 0.10, 0.85)
    c.head_scarf(s, c.UMBER)
    s.tube([((-0.05 + d * 0.16, 0.19, 1.12 + d * 0.5), 0.055, 0.045) for d in (0, 1)], 7, "DEF-spine.003", c.UMBER)  # the quiver
    for i in range(3):
        s.tube([((0.10 + i * 0.03, 0.18 + i * 0.012, z), 0.012, 0.012) for z in (1.6, 1.78 - i * 0.03)], 4, "DEF-spine.003", c.PAPER, 0.0, 0.5)


def assassin(s):
    c.neckband(s, c.INK)
    c.robe(s, c.DARK, 0.68, 0.7, 14)
    c.sleeves(s, c.DARK, 0.62, 9)
    c.collar(s, c.MAUVE)
    c.sash(s, c.MAUVE, 0.0, 14)
    c.hood(s, c.DARK, c.MAUVE)


def lamp_keeper(s):
    """守灯人, master of 孤影剑法."""
    c.neckband(s, c.PAPER)
    c.robe(s, c.DARK, 0.20, 1.2, 20, hem=(c.GOLD, 0.0))
    c.robe(s, c.INK, 0.72, 0.95, 18)
    c.sleeves(s, c.DARK, 1.6, 12, trim=(c.GOLD, 0.0))
    c.mantle(s, c.INK, 0.14, 1.12)
    c.collar(s, c.PAPER)
    c.sash(s, c.GOLD, 0.0, 16)


def abbot(s):
    """The master of the cliff monastery."""
    c.neckband(s, c.RUST)
    c.robe(s, c.RUST, 0.30, 1.05, 18, hem=(c.GOLD, 0.0))
    c.sleeves(s, c.RUST, 1.3, 12, trim=(c.GOLD, 0.0))
    c.shoulder_cloth(s, c.GOLD)
    c.sash(s, c.GOLD, 0.0, 14)
    c.beads(s, c.INK)


# --- Heads: (face, eyes, skin, hair, "how the hair is worn", beard, simple)

def head(about):
    face, eyes, skin, hair, worn, beard, plain = about

    def make(s):
        one = heads.Head({**heads.FACES.get(face, {}), **OWN.get(face, {})})
        one.build(s, skin, plain=plain)
        lip = tuple(a * 0.5 + b * 0.5 for a, b in zip(skin, c.rgb("#b04a42")))
        brow = c.INK if hair == c.INK else tuple(v * 0.8 for v in hair)
        tones = {"white": c.rgb("#f7f2e8"), "iris": c.rgb("#33282a"), "ink": c.rgb("#2b2729"), "brow": brow, "lip": lip}
        (one.plain_marks if plain else one.marks)(s, tones)
        one.eyes(s, tones, eyes, plain)
        heads.neck(s, skin, 0.84 if face[0] == "w" else 1.15 if face == "brute" else 1.0)
        if worn:
            one.cap(s, hair)
        if worn == "knot":
            heroes.bun(s, tone=hair, band=c.MID)
            heroes.fall(s, [((0, 0.095, 1.74), 0.03, 0.02), ((0, 0.140, 1.62), 0.055, 0.028), ((0, 0.165, 1.45), 0.050, 0.026), ((0, 0.178, 1.24), 0.012, 0.010)], 8, hair)
        elif worn == "open":
            heroes.bun(s, tone=hair, band=c.GOLD)
            heroes.fall(s, [((0, 0.09, 1.76), 0.075, 0.03), ((0, 0.13, 1.60), 0.10, 0.035), ((0, 0.160, 1.40), 0.105, 0.03), ((0, 0.178, 1.18), 0.03, 0.012)], 9, hair)
        elif worn == "loops":
            c.long_hair(s)
        if beard:
            one.moustache(s, hair)
            one.goatee(s, hair, beard == "long")
    return make


# Faces that heroes cannot have.
OWN = {"old": {"cheek": 1.9, "jaw": 0.96, "ridge": 1.3, "brow": 0.0085, "brow_tilt": -0.003, "brow_arch": 0.004, "brow_high": 1.7290},
       "brute": {"wide": 1.06, "jaw": 1.22, "chin": 1.6, "ridge": 2.2, "nose": 1.3, "brow": 0.0105, "brow_tilt": 0.0045, "brow_arch": 0.0, "brow_high": 1.7270}}
HEADS = {
    "Hero": ("m0", "Almond", c.SKIN, c.INK, "knot", "", False),
    "Bandit": ("m1", "Hooded", c.TAN, c.INK, "", "", True),
    "Monk": ("m3", "Drooping", c.TAN, c.LIGHT, "", "short", False),
    "Lady": ("w1", "Large", c.SKIN, c.INK, "loops", "", False),
    "Scholar": ("m2", "Almond", c.SKIN, c.INK, "knot", "long", False),
    "Brute": ("brute", "Round", c.TAN, c.INK, "", "short", False),
    "Soldier": ("m1", "Deep", c.TAN, c.INK, "", "", True),
    "Archer": ("m2", "Round", c.TAN, c.INK, "", "", True),
    "Assassin": ("w3", "Round", c.SKIN, c.INK, "", "", True),
    "Keeper": ("old", "Drooping", c.SKIN, c.PAPER, "open", "long", False),
    "Abbot": ("old", "Hooded", c.TAN, c.PAPER, "", "long", False),
    **foes.HEADS,
}


# name: (body triangles, body paint, robe hem, clothes, weapon worn as part of the body)
PEOPLE = {
    "Hero": (2600, dressed(c.MOON, c.SLATE), 0.42, hero, None),
    "Bandit": (1100, dressed(c.UMBER, c.INK, c.TAN), 0.62, bandit, c.sabre),
    "Monk": (2100, dressed(c.OCHRE, c.UMBER, c.TAN, c.UMBER), 0.40, monk, None),
    "Lady": (2100, dressed(c.MAUVE, c.INDIGO, boots=c.INDIGO), 0.42, lady, None),
    "Scholar": (2100, dressed(c.PAPER, c.SLATE), 0.42, scholar, None),
    "Brute": (2000, dressed(c.MOSS, c.INK, c.TAN, arms=c.TAN), 0.66, brute, None),
    "Soldier": (1100, dressed(c.RUST, c.INK, c.TAN), 0.60, soldier, None),
    "Archer": (1100, dressed(c.MOSS, c.UMBER, c.TAN), 0.60, archer, None),
    "Assassin": (1700, dressed(c.DARK, c.INK, boots=c.INK), 0.68, assassin, None),
    "Keeper": (2100, dressed(c.DARK, c.INK), 0.42, lamp_keeper, None),
    "Abbot": (2100, dressed(c.RUST, c.UMBER, c.TAN), 0.40, abbot, None),
    **foes.people(dressed),
}


# Held in the right hand. The game picks one by the style's "weapon".
WEAPONS = {"Sword": c.sword, "Sabre": c.great_sabre, "Dao": c.sabre, "Spear": c.spear, "Staff": c.staff, "Dagger": c.dagger, "Fan": c.fan, "Knife": c.knife,
           "Needle": c.needle, "Bow": c.bow, "Arrow": c.arrow, "Stone": c.stone,
           "Thorn": c.thorn, "Hook": c.hook, "Banner": c.banner, "Purse": c.purse, **foes.WEAPONS}


def main():
    rig, body = r.load(SOURCE)
    clip = bpy.data.actions
    r.close_hands(rig, body, clip["Sword_Idle"])
    r.finish_skeleton(rig)
    r.keep_actions(CLIPS)
    forms.build(rig, clip["Sword_Idle"], clip["Idle_Loop"])
    foes.clips(rig, r.pose_at(rig, clip["Sword_Idle"], 0))
    ultimates.build(rig, r.pose_at(rig, clip["Sword_Idle"], 0), r.pose_at(rig, clip["Idle_Loop"], 0))
    for old, new in CLIPS.items():
        clip[old].name = new

    ink = bpy.data.materials.new("Ink")
    heroes.parts(body, body_part, lambda name, made: person(name, rig, made, ink), lambda make: costume(make, rig))
    for name, (triangles, paint, hem, clothes, weapon) in PEOPLE.items():
        person(name, rig, [body_part(body, triangles, paint, hem, lambda v: v.z > 1.575 and abs(v.x) < 0.2), costume(clothes, rig, weapon), costume(head(HEADS[name]), rig)], ink)
    person("Guards", rig, [costume(c.guards, rig)], ink)  # worn and not held, see Person.wield
    for name, build in WEAPONS.items():
        held = c.Shape()
        build(held)
        weapon = person(name, rig, [held.build("part")], ink)
        # glTF turns Blender's Z-up into Y-up; undo that here so the blade stays on +Y in the game.
        weapon.data.transform(Matrix.Rotation(1.5707963, 4, "X"))
        weapon.vertex_groups.clear()
    bpy.data.objects.remove(body)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT), export_format="GLB", export_animation_mode="ACTIONS", export_yup=True,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True,
        export_optimize_animation_size=True, export_optimize_animation_keep_anim_armature=False,
        export_texcoords=True, export_materials="EXPORT", export_force_sampling=True)
    print(f"{OUT.name}: {OUT.stat().st_size // 1024} KB, clips {sorted(a.name for a in clip)}")


main()
