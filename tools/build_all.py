"""絵 → 縄 → 土台の車 → stream/。python -I -X utf8 tools/build_all.py
要るもの: Blender 4.2 + Sollumz 2.9.x・Pillow・CodeWalker.Core で作った xml2bin 変換ツール(同梱していない)。
環境変数: DENSHA_BLENDER / DENSHA_XML2BIN"""
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORK, STREAM, NAME, TEX = ROOT / "work" / "build", ROOT / "stream", "densha_gokko_n56", "densha_gokko_n56_tex"
ROPES = ("densha_rope_front", "densha_rope_side", "densha_rope_back", "densha_tail_on", "densha_head_on")
BLENDER, EXE = os.environ.get("DENSHA_BLENDER", "blender"), os.environ.get("DENSHA_XML2BIN")
if not EXE:
    sys.exit("DENSHA_XML2BIN を設定してください / set DENSHA_XML2BIN")


def run(*cmd):
    if subprocess.run([str(c) for c in cmd]).returncode:
        sys.exit(f"失敗 / failed: {cmd[0]}")


run(sys.executable, "-I", "-X", "utf8", ROOT / "tools/make_texture.py", WORK)
for script, args in (("build_rope.py", (WORK, WORK)), ("build_vehicle.py", (WORK,))):
    run(BLENDER, "-b", "--python-exit-code", "1", "-P", ROOT / "tools" / script, "--", *args)
(WORK / NAME).mkdir(exist_ok=True)
shutil.copyfile(WORK / f"{TEX}.dds", WORK / NAME / f"{TEX}.dds")
(WORK / f"{NAME}.ytd.xml").write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<TextureDictionary>
 <Item>
  <Name>{TEX}</Name>
  <Unk32 value="128" />
  <Usage>DIFFUSE</Usage>
  <UsageFlags>X32, X64, X128, UNK24</UsageFlags>
  <ExtraFlags value="0" />
  <Width value="64" />
  <Height value="64" />
  <MipLevels value="5" />
  <Format>D3DFMT_A8R8G8B8</Format>
  <FileName>{TEX}.dds</FileName>
 </Item>
</TextureDictionary>
''', encoding="utf-8")


def archetype(name):
    xml = (WORK / f"{name}.ydr.xml").read_text(encoding="utf-8")
    vec = lambda tag, out: "<%s x=\"%s\" y=\"%s\" z=\"%s\" />" % (out, *re.search(rf'<{tag} x="([^"]+)" y="([^"]+)" z="([^"]+)"', xml).groups())  # noqa: E731
    radius = re.search(r'<BoundingSphereRadius value="([^"]+)"', xml).group(1)
    return f'''<Item type="CBaseArchetypeDef"><lodDist value="150" /><flags value="32" /><specialAttribute value="0" />{vec("BoundingBoxMin", "bbMin")}{vec("BoundingBoxMax", "bbMax")}{vec("BoundingSphereCenter", "bsCentre")}<bsRadius value="{radius}" /><hdTextureDist value="30" /><name>{name}</name><textureDictionary>{NAME}</textureDictionary><clipDictionary /><drawableDictionary /><physicsDictionary /><assetType>ASSET_TYPE_DRAWABLE</assetType><assetName>{name}</assetName><extensions /></Item>'''


(WORK / f"{NAME}.ytyp.xml").write_text(f'<?xml version="1.0" encoding="UTF-8"?>\n<CMapTypes><extensions /><archetypes>{"".join(map(archetype, ROPES))}</archetypes><name>{NAME}</name><dependencies /><compositeEntityTypes /></CMapTypes>\n', encoding="utf-8")
STREAM.mkdir(exist_ok=True)
for f in [f"{r}.ydr" for r in ROPES] + [f"{NAME}.yft", f"{NAME}.ytd", f"{NAME}.ytyp"]:
    run(EXE, "xml2bin", WORK / f"{f}.xml", STREAM / f)
print("OK", {p.name: p.stat().st_size for p in STREAM.iterdir()})
