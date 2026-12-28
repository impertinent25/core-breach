"""Blender em background. Rodar no diretÃ³rio tools junto com os mÃ³dulos originais.
blender -b --factory-startup -t 2 -P agua62.py -- SAIDA lote01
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
import json
def jet(angle,reach,lean,hip,ll,rl,hair,turn,sq=0.):
    return dict(sh.an.ISIS,tool="two",item="agua",tool_ang=angle,reach=reach,lean=lean,hip=hip,ll=ll,rl=rl,hair=hair,turn=turn,sq=sq,face="mad")
poses=[
 jet(77,21,19,(6,-8),(52,-13),(-33,-56),.9,8,.09),
 jet(74,24,25,(9,-7),(54,-8),(-38,-49),1.0,12,.1),
 jet(110,21,-15,(3,0),(38,5),(-32,-41),.6,8),
 jet(117,27,-18,(1,-2),(37,-13),(-34,-42),.82,9),
 jet(90,22,6,(5,1),(51,-42),(-44,-78),.65,16),
 jet(61,24,17,(6,2),(60,-43),(-49,-74),1.15,11),
 jet(97,25,10,(6,-2),(39,2),(-31,-52),.74,7),
 jet(87,28,22,(10,-4),(45,6),(-34,-53),1.,14,.04)]

for look in names or ["classica",*sorted(roupas.ROUPAS)]:
    roupas.vestir(None if look=="classica" else look)
    sh.ANCHORS.clear()
    begin=time.monotonic()
    colors,parts=sh.strip("isis",poses,176,124,72,106,False)
    png(job/(look+".png"),colors)
    if look=="classica":
        (job/"anchors.json").write_text(json.dumps(sh.ANCHORS))
        mask=np.zeros((*parts.shape,4),np.uint8)
        mask[...,0]=parts*40
        mask[...,3]=255
        png(job/"pecas.png",mask)
    print("FIM",look,round(time.monotonic()-begin,2),flush=True)
