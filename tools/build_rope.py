"""縄の部品 3 つを作る(Blender + Sollumz)。blender -b -P tools/build_rope.py -- <絵のフォルダ> <出力フォルダ>
densha_rope_front = 前の丸みとランプ / densha_head_on = 前のランプが点いたときに重ねるガラス / densha_rope_side = 1 人分のまっすぐな左右 / densha_rope_back = 後ろの丸み・結び目・赤いランプ / densha_tail_on = 赤いランプが点いたときに重ねるガラス
原点 = つなぎ目の真ん中(縄の高さ)。前 = +Y。side は原点から後ろへ STEP の長さ。"""
import importlib
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lamp  # noqa: E402
from lamp import cell_uv  # noqa: E402


TEX, OUT = (Path(p).resolve() for p in sys.argv[sys.argv.index("--") + 1:][:2])
OUT.mkdir(parents=True, exist_ok=True)
STEP, HALF, NOSE = 0.85, 0.36, 0.50          # 1 人分の長さ・縄の半分の幅・丸みの長さ(config.lua の Spacing と同じにする)
PITCH = STEP / 8                             # ねじり 1 回の長さ
STRAND, TWIST, SAG = 0.0100, 0.0105, 0.028   # 細い縄の太さ・ねじりの半径・たるみ
bpy.ops.wm.read_homefile(use_empty=True)


class Mesh:
    def __init__(self):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def tube(self, points, radius, color, sides=5):
        rings = []
        for i, p in enumerate(points):
            t = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
            a = t.cross(Vector((0, 0, 1)))
            a = a.normalized() if a.length > 1e-4 else Vector((1, 0, 0))
            b = a.cross(t)
            r = radius(i / (len(points) - 1)) if callable(radius) else radius
            rings.append([self.bm.verts.new(p + r * (math.cos(2 * math.pi * k / sides) * a + math.sin(2 * math.pi * k / sides) * b)) for k in range(sides)])
        faces = [self.bm.faces.new((x[k], x[(k + 1) % sides], y[(k + 1) % sides], y[k])) for x, y in zip(rings, rings[1:]) for k in range(sides)]
        faces += [self.bm.faces.new(rings[0][::-1]), self.bm.faces.new(rings[-1])]
        for f in faces:
            f.smooth = True
            for loop in f.loops:
                loop[self.uv].uv = cell_uv(color)

    def rope(self, path, phase=0.0):
        """path(s) = 位置。3 本の細い縄をねじる。長さはねじりの整数倍にそろえ、部品のつなぎ目を合わせる。"""
        n = 400
        dense = [path(i / n) for i in range(n + 1)]
        dist = [0.0]
        for p, q in zip(dense, dense[1:]):
            dist.append(dist[-1] + (q - p).length)
        turns = max(1, round(dist[-1] / PITCH))
        steps, j, core = turns * 6, 0, []
        for i in range(steps + 1):
            d = dist[-1] * i / steps
            while j < n - 1 and dist[j + 1] < d:
                j += 1
            core.append(dense[j].lerp(dense[j + 1], (d - dist[j]) / max(1e-9, dist[j + 1] - dist[j])))
        for s in range(3):
            pts = []
            for i, p in enumerate(core):
                t = (core[min(i + 1, steps)] - core[max(i - 1, 0)]).normalized()
                a = t.cross(Vector((0, 0, 1))).normalized()
                b = a.cross(t)
                ang = 2 * math.pi * (i / 6 + s / 3) + phase
                pts.append(p + TWIST * (math.cos(ang) * a + math.sin(ang) * b))
            self.tube(pts, STRAND, s)

    def check(self, name):
        """離れた部品ごとに、閉じていて、面が外を向いているかを数える。"""
        left, parts, opened, inward = set(self.bm.faces), 0, 0, 0
        while left:
            stack, part = [left.pop()], []
            while stack:
                f = stack.pop()
                part.append(f)
                for e in f.edges:
                    for g in e.link_faces:
                        if g in left:
                            left.discard(g)
                            stack.append(g)
            mid = sum((f.calc_center_median() for f in part), Vector()) / len(part)
            parts += 1
            opened += any(len(e.link_faces) != 2 for f in part for e in f.edges)
            inward += sum((f.verts[0].co - mid).dot((f.verts[1].co - mid).cross(f.verts[2].co - mid)) for f in part) <= 0
        print("CHECK", name, f"parts={parts} open={opened} inward={inward}", "OK" if not opened and not inward else "NG")

    def done(self, name):
        bmesh.ops.recalc_face_normals(self.bm, faces=list(self.bm.faces))
        bmesh.ops.triangulate(self.bm, faces=list(self.bm.faces))
        self.check(name)
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        return me


def arc(sign):
    def path(s):
        a = math.pi * s
        x, y = -HALF * math.cos(a), NOSE * math.sin(a)
        return Vector((x, sign * y, -0.03 * math.sin(a) ** 2))
    return path


front = Mesh()
front.rope(arc(1))
NOSE_LAMP = Vector((0, NOSE + 0.045, -0.03 + 0.055))
lamp.housing(front.bm, front.uv, NOSE_LAMP, 1)
lamp.lathe(front.bm, front.uv, NOSE_LAMP + Vector((0, -0.045, -0.052)), 1, [(-0.022, 0), (-0.022, 0.026), (0.022, 0.026), (0.022, 0)], lamp.BLACK, 12)
lamp.lens(front.bm, front.uv, NOSE_LAMP, 1, lamp.CLEAR)
beam = Mesh()
lamp.lens(beam.bm, beam.uv, NOSE_LAMP, 1, lamp.CLEAR, 1.0, 0.0015)
side = Mesh()
for sx in (-1, 1):
    side.rope(lambda s, sx=sx: Vector((sx * HALF, -STEP * s, -SAG * math.sin(math.pi * s) ** 2)))
back = Mesh()
back.rope(arc(-1))
k = Vector((0, -NOSE, -0.03))
back.tube([k + Vector((x, 0, 0)) for x in (-0.034, -0.026, -0.012, 0.012, 0.026, 0.034)], lambda t: 0.018 + 0.016 * math.sin(math.pi * t), 1, 10)
for sx in (-1, 1):
    tail = [k + Vector((sx * (0.012 + 0.05 * t), -0.018 - 0.02 * math.sin(math.pi * t), -0.17 * t)) for t in (0, 0.15, 0.3, 0.5, 0.7, 0.85, 1)]
    back.tube(tail, lambda t: 0.0135 + (0.007 * max(0, t - 0.8) / 0.2), 0, 7)
    back.tube([tail[5], tail[5] + Vector((sx * 0.004, 0, -0.014))], 0.0185, 4, 8)
LAMP = k + Vector((0, -0.045, 0.062))
lamp.housing(back.bm, back.uv, LAMP, -1, 0.8)
lamp.lens(back.bm, back.uv, LAMP, -1, lamp.RED, 0.8)
back.tube([k, k + Vector((0, -0.012, 0.03)), LAMP + Vector((0, 0.02, -0.03))], 0.007, lamp.BLACK, 6)
glow = Mesh()
lamp.lens(glow.bm, glow.uv, LAMP, -1, lamp.RED, 0.8, 0.0015)
meshes = {"densha_rope_front": front.done("f"), "densha_rope_side": side.done("s"), "densha_rope_back": back.done("b"), "densha_tail_on": glow.done("t"), "densha_head_on": beam.done("h")}

SZ = next(k for k in bpy.context.preferences.addons.keys() if k.endswith("sollumz"))
mod = lambda p: importlib.import_module(SZ + "." + p)  # noqa: E731
img = bpy.data.images.load(str(TEX / "densha_gokko_n56_tex.png"))
es = bpy.context.preferences.addons[SZ].preferences.export_settings
es.target_versions, es.target_formats, es.limit_to_selected = {"GEN8"}, {"CWXML"}, True
drawables = []
for name, me in meshes.items():
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    mat = mod("ydr.shader_materials").create_shader("emissive.sps" if name.endswith("_on") else "default.sps")
    me.materials.append(mat)
    mod("ydr.operators.materials").post_create_shader_update_object(ob, mat)
    mat.node_tree.nodes["DiffuseSampler"].image = img
    for node in mat.node_tree.nodes:
        if hasattr(node, "texture_properties"):
            node.texture_properties.embedded = False
    if "emissiveMultiplier" in mat.node_tree.nodes:
        mat.node_tree.nodes["emissiveMultiplier"].set("X", 6.0)
    for attr in me.color_attributes:
        for d in attr.data:
            d.color = (1, 1, 1, 1)
    print("TRI", name, len(me.polygons))
    d = mod("tools.drawablehelper").convert_obj_to_drawable(ob)
    d.name = name
    drawables.append(d)
for d in drawables:
    bpy.ops.object.select_all(action="DESELECT")
    d.select_set(True)
    bpy.context.view_layer.objects.active = d
    print("EXPORT", d.name, bpy.ops.sollumz.export_assets(directory=str(OUT)))

# 確認の絵: 3 人分につないだ形
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.display.shading.light, sc.display.shading.color_type = "STUDIO", "TEXTURE"
sc.display.shading.show_cavity = sc.display.shading.show_backface_culling = True
sc.world = bpy.data.worlds.new("w")
sc.world.color = (0.9, 0.92, 0.95)
drawables[2].location.y = drawables[3].location.y = -2 * STEP
for c in list(drawables[1].children):
    e = c.copy()
    e.parent = None
    e.location.y = -STEP
    sc.collection.objects.link(e)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.type = "ORTHO"
for view, loc, look, size in (("top", (0, -0.85, 4), (0, -0.85, 0), 3.2), ("angle", (2.4, -3.6, 1.8), (0, -0.85, 0), 2.9), ("knot", (0.5, -3.2, 0.35), (0, -2.2, -0.06), 0.6),
                             ("head_front", (0.5, 1.5, 0.35), (0, 0.5, 0), 0.4), ("head_back", (0.35, -0.5, 0.6), (0, 0.5, 0), 0.4), ("tail_inside", (0.35, -1.2, 0.5), (0, -2.22, 0), 0.4)):
    cam.location = loc
    cam.rotation_euler = (Vector(look) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    cam.data.ortho_scale = size
    sc.render.resolution_x, sc.render.resolution_y = 900, 700
    sc.render.filepath = str(OUT / f"look_{view}.png")
    bpy.ops.render.render(write_still=True)
