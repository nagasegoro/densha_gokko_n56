"""縄の色のマス(4x4)を作る。python -I -X utf8 tools/make_texture.py <出力フォルダ>"""
import struct
import sys
from pathlib import Path

from PIL import Image

NAME, CELL = "densha_gokko_n56_tex", 16
COLORS = [(206, 172, 116), (190, 152, 96), (218, 188, 136), (150, 112, 66), (196, 44, 40), (30, 30, 32),
          (196, 200, 206), (255, 250, 236), (190, 16, 14)]     # 縄 3 色・縄の端・赤い布・黒・銀・前のガラス・後ろのガラス


def cell_uv(i):
    return (i % 4 + 0.5) / 4, 1 - (i // 4 + 0.5) / 4


def write_dds(path, im):
    levels = [im]
    while levels[-1].width > 4:
        levels.append(levels[-1].resize((levels[-1].width // 2,) * 2, Image.BOX))
    data = b""
    for lv in levels:
        r, g, b, a = lv.convert("RGBA").split()
        data += Image.merge("RGBA", (b, g, r, a)).tobytes()
    head = b"DDS " + struct.pack("<7I", 124, 0x2100F, im.width, im.width, im.width * 4, 0, len(levels)) + bytes(44)
    head += struct.pack("<II4sIIIII", 32, 0x41, bytes(4), 32, 0xFF0000, 0xFF00, 0xFF, 0xFF000000) + struct.pack("<5I", 0x401008, 0, 0, 0, 0)
    assert len(head) == 128
    path.write_bytes(head + data)
    return len(levels)


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    tex = Image.new("RGB", (64, 64), COLORS[0])
    for n, c in enumerate(COLORS):
        tex.paste(Image.new("RGB", (CELL, CELL), c), (n % 4 * CELL, n // 4 * CELL))
    tex.save(out / f"{NAME}.png")
    write_dds(out / f"{NAME}.dds", tex)
