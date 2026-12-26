"""丸いランプの形(前のランプ・後ろのランプで共通)。"""
import math

from mathutils import Vector

BLACK, SILVER, CLEAR, RED = 5, 6, 7, 8


def cell_uv(i):
    return (i % 4 + 0.5) / 4, 1 - (i // 4 + 0.5) / 4


def lathe(bm, uv, at, facing, profile, cell, sides=20):
    """profile = [(前への位置, 半径)...] を Y 軸のまわりに回す。裏から透けないよう、必ず閉じた形にする(軸で始まり軸で終わるか、最初と最後を同じ点にする)。facing = +1 前向き・-1 後ろ向き。"""
    rings = []
    for i, (y, r) in enumerate(profile):
        if i and i == len(profile) - 1 and (y, r) == profile[0]:
            rings.append(rings[0])
            continue
        if r < 1e-6:
            rings.append([bm.verts.new(at + Vector((0, facing * y, 0)))])
        else:
            rings.append([bm.verts.new(at + Vector((r * math.cos(2 * math.pi * k / sides), facing * y, r * math.sin(2 * math.pi * k / sides)))) for k in range(sides)])
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            n = (k + 1) % sides
            quad = [a[k % len(a)], a[n % len(a)], b[n % len(b)], b[k % len(b)]]
            f = bm.faces.new(list(dict.fromkeys(quad)))
            f.smooth = True
            for loop in f.loops:
                loop[uv].uv = cell_uv(cell)


def housing(bm, uv, at, facing, size=1.0):
    s = size
    lathe(bm, uv, at, facing, [(-0.075 * s, 0), (-0.070 * s, 0.018 * s), (-0.050 * s, 0.038 * s), (-0.020 * s, 0.050 * s), (0.006 * s, 0.054 * s), (0.006 * s, 0)], BLACK)
    lathe(bm, uv, at, facing, [(0.004 * s, 0.054 * s), (0.006 * s, 0.059 * s), (0.016 * s, 0.059 * s), (0.020 * s, 0.054 * s), (0.014 * s, 0.049 * s), (0.004 * s, 0.054 * s)], SILVER)


def lens(bm, uv, at, facing, cell, size=1.0, lift=0.0):
    s = size
    lathe(bm, uv, at, facing, [(0.012 * s + lift, 0), (0.012 * s + lift, 0.0505 * s), (0.020 * s + lift, 0.040 * s), (0.026 * s + lift, 0.022 * s), (0.028 * s + lift, 0)], cell)
