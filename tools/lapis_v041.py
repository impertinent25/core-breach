"""Gera oito poses de p3 para cada traje, sem reconstruir as demais animações.
blender -b --factory-startup -t 2 -P tools/lapis_v041.py -- DIRETORIO piloto01 heroina
blender -b --factory-startup -t 2 -P tools/lapis_v041.py -- DIRETORIO lote01
Depois aplicar tools/encaixar_lapis.gd à pasta DIRETORIO/lote01.
"""
import sys, time, types, zlib, struct, bpy
import numpy as np
from pathlib import Path
sys.dont_write_bytecode = True
tools = Path(__file__).resolve().parent
sys.path.insert(0,str(tools))
try:
    import PIL
except ImportError:
    sys.modules["PIL"] = types.SimpleNamespace(Image=None)
import sheets32 as sh, pixfin, roupas

root, mode, *names = sys.argv[sys.argv.index("--")+1:]
if not mode.isalnum() or not mode.startswith(("piloto","lote")):
    raise ValueError("Use piloto01 ou lote01")
job = Path(root).resolve() / mode
job.mkdir(parents=True, exist_ok=False)
def png(path, a):
    def block(tag, d):
        return struct.pack(">I",len(d))+tag+d+struct.pack(">I",zlib.crc32(tag+d))
    h,w,c = a.shape
    raw = b"".join(b"\0"+row.tobytes() for row in a.astype(np.uint8))
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+block(b"IHDR",struct.pack(">2I5B",w,h,8,6 if c==4 else 2,0,0,0))+block(b"IDAT",zlib.compress(raw,6))+block(b"IEND",b""))

def render(*args):
    sc = bpy.context.scene
    sc.render.threads_mode, sc.render.threads = "FIXED", 2
    sc.cycles.device = "CPU"
    return pixfin.passes(*args, tmp=str(job / "pass"))

sh.passes = render
poses,meta = sh.quadros("isis")
assert meta["p3"]["seq"] == [208,209,210,211,212,213,214,215,207]
if mode.startswith("lote") and not names:
    names = ["rosa", *sorted(roupas.ROUPAS)]
for look in names or ["heroina"]:
    roupas.vestir(None if look=="rosa" else look)
    begin = time.monotonic()
    colors, parts = sh.strip("isis", poses[208:216], 176,124,72,106,False)
    png(job/(look+".png"),colors)
    if look=="rosa":
        mask = np.zeros((*parts.shape,4), np.uint8)
        mask[...,0] = parts*40
        mask[...,3] = 255
        png(job/"pecas.png",mask)
    print("FIM",look,round(time.monotonic()-begin,2),flush=True)
