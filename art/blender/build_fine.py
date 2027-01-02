"""Puts the finely modelled heroes of art/fine/sculpt.py on the shared skeleton.

Usage: python art/blender/build_fine.py <folder with man.npz and woman.npz>   writes fine_man.glb and fine_woman.glb there,
and with "game" behind it the lighter pieces for the game: assets/characters/fine_heroes.glb.
Two sets of texture places: "Marks" as for everybody (accent, outline), and "Paint", the place in the painted atlas.
"""
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import costume as c  # noqa: E402
import heroes  # noqa: E402
import rig as r  # noqa: E402

SOURCE = HERE.parent / "source/ual1/AnimationLibrary_Godot_Standard.gltf"
OUT = Path(sys.argv[1])


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def borrow(points, body, groups, near=28):
    """Weights of the nearest points of the body, softened."""
    tree = __import__("mathutils").kdtree.KDTree(len(body))
    for i, p in enumerate(body):
        tree.insert(p, i)
    tree.balance()
    out = []
    for p in points:
        total, made = 0.0, {}
        for _, i, far in tree.find_n(p, near):
            k = 1.0 / (far + 0.035) ** 3
            total += k
            for name, amount in groups[i]:
                made[name] = made.get(name, 0.0) + amount * k
        out.append({n: a / total for n, a in made.items()})
    return out


def weights(kind, points, body, groups):
    if kind == "head":
        return [{"DEF-head": 1.0}] * len(points)
    if kind == "neck":
        k = smooth(1.53, 1.61, points[:, 2])
        return [{"DEF-head": a, "DEF-spine.003": 1 - a} for a in k]
    if kind == "waist":
        return [{"DEF-hips": 0.5, "DEF-spine.001": 0.5}] * len(points)
    if kind == "skirt":
        return [c.skirt_weights(Vector(p)) for p in points]
    if kind in ("fall", "ribbon"):
        low = (1.42, 1.64) if kind == "fall" else (1.0, 1.1)
        up, down = smooth(*low, points[:, 2]), smooth(1.30, 1.05, points[:, 2])
        return [{"DEF-head": a, "DEF-spine.003": (1 - a) * (1 - b), "DEF-spine.001": (1 - a) * b} for a, b in zip(up, down)]
    made = borrow(points, body, groups)
    for p, w in zip(points, made):  # nothing of the clothes follows the head or a hand
        for bone in [b for b in w if b.startswith(("DEF-head", "DEF-neck", "DEF-thigh", "DEF-hand"))]:
            to = "DEF-spine.003" if bone in ("DEF-head", "DEF-neck") else "DEF-hips" if "thigh" in bone else bone.replace("hand", "forearm")
            w[to] = w.get(to, 0.0) + w.pop(bone)
    return made


def person(name, rig, body, groups, ink, woman, limbs_too=True):
    data = np.load(OUT / f"{name}.npz")
    p, n, uv, role, line, soft, bones, faces = (data[k] for k in ("p", "n", "uv", "role", "line", "soft", "bones", "faces"))
    kinds = [str(k) for k in data["names"]]
    faces = [tuple(int(i) for i in dict.fromkeys(f)) for f in faces]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in p], [], faces)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    tones = np.array([heroes.ROLES[heroes.NAMES[i]] for i in role])
    made = [None] * len(p)
    for i, kind in enumerate(kinds):
        which = np.nonzero(bones == i)[0]
        for at, w in zip(which, weights(kind, p[which], body, groups)):
            made[at] = w

    # Hands, legs and shoes come from the mannequin.
    light = name.startswith("game")
    source = bpy.data.objects["Mannequin"]
    rest = source.copy()
    rest.data = source.data.copy()
    bpy.context.scene.collection.objects.link(rest)
    import bmesh
    cut = bmesh.new()
    cut.from_mesh(rest.data)
    bmesh.ops.delete(cut, geom=[f for f in cut.faces if not all(abs(v.co.x) > 0.60 or v.co.z < 0.80 for v in f.verts)], context="FACES")
    cut.to_mesh(rest.data)
    cut.free()
    limbs = rest.data
    for a in [a.name for a in limbs.color_attributes]:
        limbs.color_attributes.remove(limbs.color_attributes[a])
    for layer in list(limbs.uv_layers):
        limbs.uv_layers.remove(layer)
    if woman:
        for v in limbs.vertices:
            v.co = heroes.woman(v.co)
    for v in limbs.vertices:  # loose trousers over the boots
        if v.co.z < 0.80 and v.co.z > 0.24:
            mid = Vector((0.089 if v.co.x > 0 else -0.089, 0.030, v.co.z))
            v.co += (v.co - mid).normalized() * 0.010 * float(smooth(0.24, 0.29, v.co.z))
        elif v.co.z > 0.20 and v.co.z <= 0.24:
            v.co += Vector(((v.co.x - (0.089 if v.co.x > 0 else -0.089)) * 0.10, (v.co.y - 0.030) * 0.10, 0))
    def tone(q):
        if abs(q.x) > 0.55:
            return heroes.R.skin
        return heroes.R.sole if q.z < 0.022 else heroes.R.boot if q.z < 0.24 else heroes.R.legs

    for name_of, points, colour, marks, places, target in (("m", p, tones, np.stack([soft, 1 - line], -1), uv, mesh),):
        layer = target.color_attributes.new("Ink", "FLOAT_COLOR", "POINT")
        layer.data.foreach_set("color", np.c_[colour, np.ones(len(colour))].astype(np.float32).ravel())
        loops = np.zeros(len(target.loops), np.int32)
        target.loops.foreach_get("vertex_index", loops)
        target.uv_layers.new(name="Marks").data.foreach_set("uv", marks[loops].astype(np.float32).ravel())
        target.uv_layers.new(name="Paint").data.foreach_set("uv", np.c_[places[:, 0], 1 - places[:, 1]][loops].astype(np.float32).ravel())
        target.shade_smooth()
        target.normals_split_custom_set_from_vertices([tuple(v) for v in n])
    for i, w in enumerate(made):
        for bone, amount in w.items():
            if amount > 0.01:
                (obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)).add([i], amount, "REPLACE")
    layer = limbs.color_attributes.new("Ink", "FLOAT_COLOR", "POINT")
    for i, v in enumerate(limbs.vertices):
        layer.data[i].color = (*tone(v.co), 1.0)
    empty = (0.0005, 0.9995) if light else (1520 / 4096, 1 - 520 / 2048)  # a place of the atlas where nothing is painted
    for label, at in (("Marks", (0.0, 0.1)), ("Paint", empty)):
        lay = limbs.uv_layers.new(name=label)
        for loop in limbs.loops:
            lay.data[loop.index].uv = at
    limbs.shade_smooth()
    rest.modifiers.clear()
    bpy.ops.object.select_all(action="DESELECT")
    if not limbs_too:
        bpy.data.objects.remove(rest)
    for one in (rest, obj) if limbs_too else (obj,):
        one.data.materials.clear()
        one.data.materials.append(ink)
        one.select_set(True)
    bpy.context.view_layer.objects.active = obj
    if limbs_too:
        bpy.ops.object.join()
    obj.parent = rig
    obj.modifiers.new("Rig", "ARMATURE").object = rig
    bpy.ops.object.vertex_group_limit_total(limit=4)
    bpy.ops.object.vertex_group_normalize_all(lock_active=False)
    obj.name = obj.data.name = "Fine_" + (name[0] if not light else name.split("_")[1][0] + "_" + name.split("_")[2])
    obj.data.calc_loop_triangles()
    print(name, len(obj.data.vertices), "points", len(obj.data.loop_triangles), "triangles")
    return obj


def main():
    rig, body = r.load(SOURCE)
    clip = bpy.data.actions
    r.close_hands(rig, body, clip["Sword_Idle"])
    r.finish_skeleton(rig)
    r.keep_actions({"Idle_Loop", "Sword_Idle", "Jog_Fwd_Loop"})
    for old, new in (("Idle_Loop", "idle"), ("Sword_Idle", "sword_idle"), ("Jog_Fwd_Loop", "run")):
        clip[old].name = new
    names = {g.index: g.name for g in body.vertex_groups}
    groups = [[(names[g.group], g.weight) for g in v.groups if g.weight > 0] for v in body.data.vertices]
    ink = bpy.data.materials.new("Ink")
    if sys.argv[2:] == ["game"]:
        r.keep_actions({"idle"})
        for name in ("man", "woman"):
            points = [heroes.woman(v.co) if name == "woman" else tuple(v.co) for v in body.data.vertices]
            for part in ("Head", "Ties", "Wear", "Mid", "Long", "Short", "Apron", "Band"):
                person(f"game_{name}_{part}", rig, points, groups, ink, name == "woman", part == "Wear")
        bpy.data.objects.remove(body)
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.export_scene.gltf(filepath=str(HERE.parent.parent / "assets/characters/fine_heroes.glb"), export_format="GLB", use_selection=True, export_animations=False, export_yup=True, export_def_bones=False,
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_texcoords=True, export_materials="EXPORT")
        return
    for name in ("man", "woman"):
        points = [heroes.woman(v.co) if name == "woman" else tuple(v.co) for v in body.data.vertices]
        made = person(name, rig, points, groups, ink, name == "woman")
        bpy.ops.object.select_all(action="DESELECT")
        made.select_set(True)
        rig.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(OUT / f"fine_{name}.glb"), export_format="GLB", use_selection=True, export_animation_mode="ACTIONS", export_yup=True,
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True,
                                  export_optimize_animation_size=True, export_optimize_animation_keep_anim_armature=False, export_texcoords=True, export_materials="EXPORT", export_force_sampling=True)
        bpy.data.objects.remove(made)


main()
