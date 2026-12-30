"""土台の車(見えない)を作る(Blender + Sollumz)。blender -b -P tools/build_vehicle.py -- <出力フォルダ>
見た目は体の中に隠れる 4 mm の点だけ(ゲームの中で車を非表示にすると、運転手と縄まで消えるので、隠さない)。タイヤも 6 mm の棒(物理の大きさは当たり判定の円盤で決まる)。原点 = 地面から 0.60 m。"""
import importlib
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

OUT = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
OUT.mkdir(parents=True, exist_ok=True)
NAME, TEX = "densha_gokko_n56", "densha_gokko_n56_tex"
GROUND, R, W = -0.60, 0.25, 0.14
SEAT = (0.0, 0.0, 0.40)                       # 席の骨(実機で測って合わせる)
WHEELS = {"wheel_lf": (-0.42, 0.50), "wheel_lr": (-0.42, -0.60), "wheel_rf": (0.42, 0.50), "wheel_rr": (0.42, -0.60)}
SZ = next(k for k in bpy.context.preferences.addons.keys() if k.endswith("sollumz"))
mod = lambda p: importlib.import_module(SZ + "." + p)  # noqa: E731
SollumType, LODLevel = mod("sollumz_properties").SollumType, mod("lods").LODLevel
LODS = (LODLevel.HIGH, LODLevel.MEDIUM, LODLevel.LOW, LODLevel.VERYLOW)
bh, dh, colmats = mod("tools.blenderhelper"), mod("tools.drawablehelper"), mod("ybn.collision_materials")
shader_mod, mat_mod = mod("ydr.shader_materials"), mod("ydr.operators.materials")
try:
    create_disc = mod("tools.boundhelper").create_disc
except (ImportError, AttributeError):
    create_disc = mod("tools.meshhelper").create_disc
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)


def material(key, shader, tex):
    m = shader_mod.create_shader(shader)
    m.name = f"{NAME}_{key}"
    for n in m.node_tree.nodes:
        if hasattr(n, "texture_properties"):
            n.texture_properties.embedded = False
    for sampler, t in tex.items():
        img = bpy.data.images.get(t) or bpy.data.images.new(t, 4, 4)
        img.filepath = f"{t}.dds"
        m.node_tree.nodes[sampler].image = img
    return m


BODY = material("body", "vehicle_interior2.sps", {"DiffuseSampler": TEX, "SpecSampler": "vehicle_generic_smallspecmap"})
TIRE = material("tire", "vehicle_tire.sps", {"DiffuseSampler": TEX, "DirtSampler": TEX, "BumpSampler": "blank_normal", "SpecSampler": TEX})
CM = {n: colmats.create_collision_material_from_index({m.name: i for i, m in enumerate(colmats.collisionmats)}[n]) for n in ("CAR_METAL", "PHYS_CAR_VOID", "DEFAULT")}


def boxes(name, items, mats, render=False):
    bm = bmesh.new()
    for i, (x0, x1, y0, y1, z0, z1, *_) in enumerate(items):
        n = len(bm.faces)
        bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)) @ Matrix.Diagonal((x1 - x0, y1 - y0, z1 - z0, 1)))
        bm.faces.ensure_lookup_table()
        for f in bm.faces[n:]:
            f.material_index = items[i][6] if len(items[i]) > 6 else 0
    if render:
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    if render:
        for k in range(3):
            for d in me.uv_layers.new(name=f"UVMap {k}").data:
                d.uv = (0.375, 0.625)
        ca = me.color_attributes.new(name="Color 1", type="BYTE_COLOR", domain="CORNER")
        for d in ca.data:
            d.color = (1, 1, 1, 1)
    return me


BONES = [("chassis", None, (0, 0, 0), True), ("bodyshell", "chassis", (0, 0, 0), False), ("seat_dside_f", "chassis", SEAT, False), ("engine", "chassis", (0, 0, 0), False),
         ("petroltank", "chassis", (0, 0, 0), False), ("overheat", "chassis", (0, 0, 0), False), ("exhaust", "chassis", (0, -0.2, -0.3), False), ("steeringwheel", "chassis", (0, 0.3, 0.3), False),
         ("chassis_dummy", "chassis", (0, 0, 0), True)] + [(n, "chassis", (x, y, GROUND + R), True) for n, (x, y) in WHEELS.items()]
arm = bpy.data.armatures.new(f"{NAME}.skel")
frag = bh.create_blender_object(SollumType.FRAGMENT, NAME, arm)
bpy.context.view_layer.objects.active = frag
bpy.ops.object.mode_set(mode="EDIT")
for n, parent, pos, _ in BONES:
    b = arm.edit_bones.new(n)
    b.head, b.tail, b.roll = pos, (pos[0], pos[1] + 0.05, pos[2]), 0
    if parent:
        b.parent = arm.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT")
for n, _, _, phys in BONES:
    arm.bones[n].sollumz_use_physics = phys
    dh.set_recommended_bone_properties(arm.bones[n])
draw = bh.create_empty_object(SollumType.DRAWABLE, f"{NAME}.mesh")
comp = bh.create_empty_object(SollumType.BOUND_COMPOSITE, f"{NAME}.col")
draw.parent = comp.parent = frag


def add_model(name, me, bone, wheel=False):
    ob = bh.create_blender_object(SollumType.DRAWABLE_MODEL, name, me)
    for lv in LODS:
        ob.sz_lods.get_lod(lv).mesh = me
    ob.sz_lods.active_lod_level = LODLevel.HIGH
    ob.parent = draw
    for m in me.materials:
        mat_mod.post_create_shader_update_object(ob, m)
    if wheel:
        ob.sollumz_is_physics_child_mesh = True
        bh.add_child_of_bone_constraint(ob, frag, bone)
    else:
        ob.vertex_groups.new(name=bone).add(list(range(len(me.vertices))), 1.0, "REPLACE")
        bh.add_armature_modifier(ob, frag)


add_model("chassis", boxes("chassis", [(-0.002, 0.002, -0.002, 0.002, 0.398, 0.402)], [BODY], True), "chassis")
add_model("wheel_lf.child", boxes("wheel_lf.child", [(-0.003, 0.003, -0.003, 0.003, -0.003, 0.003)], [TIRE], True), "wheel_lf", True)

POS = {n: Vector(q) for n, _, q, _ in BONES}


def bound(bone, me, mass, kind):
    ob = bh.create_blender_object(kind, bone + ".col", me)
    ob.parent = comp
    bh.add_child_of_bone_constraint(ob, frag, bone)
    ob.child_properties.mass = mass
    return ob


bound("chassis", boxes("chassis.col", [(-0.30, 0.30, -0.45, 0.35, -0.36, -0.14, 0), (-0.24, 0.24, -0.22, 0.22, -0.14, 1.10, 1)], [CM["CAR_METAL"], CM["PHYS_CAR_VOID"]]), 250.0, SollumType.BOUND_GEOMETRY)
bound("chassis_dummy", boxes("chassis_dummy.col", [(-0.30, 0.30, -0.45, 0.35, -0.36, -0.14)], [CM["CAR_METAL"]]), 400.0, SollumType.BOUND_BOX)
for w in WHEELS:
    me = bpy.data.meshes.new(w + ".col")
    me.materials.append(CM["DEFAULT"])
    create_disc(bound(w, me, 14.0, SollumType.BOUND_DISC).data, radius=R, length=W)

es = bpy.context.preferences.addons[SZ].preferences.export_settings
es.target_versions, es.target_formats, es.limit_to_selected, es.exclude_skeleton = {"GEN8"}, {"CWXML"}, True, False
bpy.ops.object.select_all(action="DESELECT")
frag.select_set(True)
bpy.context.view_layer.objects.active = frag
print("EXPORT", bpy.ops.sollumz.export_assets(directory=str(OUT)))
