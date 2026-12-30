"""Blender em background. Rodar no diretório tools junto com os módulos originais.
blender -b --factory-startup -t 2 -P luta_v061.py -- SAIDA lote01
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
def p(lean,hip,la,ra,ll,rl,hair,turn,**kwargs):
    return dict(sh.an.ISIS,**dict(lean=lean,hip=hip,la=la,ra=ra,ll=ll,rl=rl,hair=hair,turn=turn,face="mad",**kwargs))
poses=[
 p(16,(-1,0),(38,104),(-62,14),(60,-52),(-15,-59),.35,-16),
 p(4,(3,1),(86,117),(-78,-6),(-17,-67),(70,-34),.55,0),
 p(-19,(10,3),(83,124),(-70,-5),(-28,-74),(123,13),1.1,17,legk=1.34,sway=9),
 p(-17,(11,2),(77,117),(-64,-12),(-36,-69),(120,8),.85,15,legk=1.28,sway=6),
 p(-4,(7,1),(96,142),(45,96),(-24,-47),(95,-4),.4,3),
 p(6,(3,0),(127,163),(97,134),(42,-14),(58,-22),-.2,-5),
 p(-8,(2,0),(148,178),(139,179),(48,-63),(65,-45),-.25,-11),
 p(7,(4,-1),(124,144),(133,156),(28,-27),(78,-15),.32,5),
 p(41,(9,-9),(42,59),(47,53),(-45,-73),(72,7),1.28,9,arm=1.46,arml=1.34,sq=.08),
 p(44,(10,-10),(37,51),(45,50),(-41,-66),(67,2),1.07,10,arm=1.42,arml=1.34,sq=.12),
 p(30,(7,-7),(26,54),(22,55),(-24,-55),(53,0),.62,6,sq=.07),
 p(13,(3,-3),(33,96),(12,85),(-18,-32),(27,0),.26,0)]
for look in names or ["classica",*sorted(roupas.ROUPAS)]:
    roupas.vestir(None if look=="classica" else look)
    sh.ANCHORS.clear()
    begin=time.monotonic()
    colors,parts=sh.strip("isis",poses,144,124,72,106,False)
    png(job/(look+".png"),np.vstack(np.split(colors,2,axis=1)))
    if look=="classica":
        (job/"anchors.json").write_text(json.dumps(sh.ANCHORS))
        mask=np.zeros((*parts.shape,4),np.uint8)
        mask[...,0]=parts*40
        mask[...,3]=255
        png(job/"pecas.png",np.vstack(np.split(mask,2,axis=1)))
    print("FIM",look,round(time.monotonic()-begin,2),flush=True)
