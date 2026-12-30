"""Blender 5.3 -b --factory-startup -t 2 --python-exit-code 1 -P tools/parque/restaurar.py -- pasta_nova cavalos parede0 parede1 acucar sombra"""
import os, sys, struct, zlib, types
from pathlib import Path
import bpy
import numpy as np

args=sys.argv[sys.argv.index("--")+1:]
root=Path(args[0]).resolve()
for folder in ["passes","sprites","cenas"]:
    (root/folder).mkdir(exist_ok=True,parents=True)
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
try:
    import PIL
except ImportError:
    sys.modules["PIL"]=types.SimpleNamespace(Image=None)
import stage32 as st, px32 as px, pixfin as pf

def png(path,a):
    def chunk(t,d):
        return struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d))
    h,w,c=a.shape
    assert c==4 and set(np.unique(a[:,:,3]))<={0,255}
    raw=b"".join(b"\0"+row.tobytes() for row in a)
    with path.open("xb") as file:
        file.write(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">2I5B",w,h,8,6,0,0,0))+chunk(b"IDAT",zlib.compress(raw,6))+chunk(b"IEND",b""))

def tiled(w,h,cx,cz,width,sun,cover=.42):
    # Mesma câmera e redução por ID de render_r02. Limite de memória da máquina local.
    parts=[]
    for x in range(0,w,180):
        span=min(180,w-x)
        raw=pf.passes(span,h,cx+((x+span/2)/w-.5)*width,cz,width*span/w,
                      sun=sun,tmp=str(root/"passes"/name))
        parts.append(pf.reduce(*raw,cover=cover))
        del raw
        for obj in list(bpy.context.scene.objects):
            if obj.type=="CAMERA" or (obj.type=="LIGHT" and x+span<w):
                bpy.data.objects.remove(obj,do_unlink=True)
    bpy.context.scene.render.resolution_x=w*pf.SUB
    pf.t3.camera(cx,cz,width)
    return tuple(np.hstack(v) for v in zip(*parts))

px.passes=tiled
px.reduce=lambda *args,**kw:args
def cavalos(s):
    # Quatro pescoços sem molas, pernas completas e rédeas de ouro.
    for i,m in enumerate(("creme","ceu1","ouro","lilas")):
        x=(2*i+1)*54
        px.horse(s,x,54,m,0,-1,0)
        s.chain([(x-31,-9,80),(x-18,-12,61),(x-8,-13,62)],[1.5]*3,px.G("ouro"))
        s.ell((x,-15,54),3,px.G("ceu1"))
        s.ell((x,-3,84),(5,5,3),px.G("ouro"))

def parede(s):
    s.m=st.T(-index*st.DU,0,0)
    st.wall(s)
    # Sanefa de lona com viés dourado e borlas. Mantém o vão de cada cano.
    for j in range(57):
        x=j*40
        c=px.F("tinta" if j%2 else "creme")
        s.box(x,-40,176,40,6,12,c)
        s.ell((x+20,-40,176),(20,4,12),c)
        s.ell((x+20,-44,175),(5,2,5),px.G("ouro"))
    s.box(0,-48,184,2260,4,4,px.G("ouro"))

def piso():
    # Desativa a corrosão do metal, mantendo o mesmo gerador de rebites, juntas e faixas.
    noise=px.noise
    def limpo(h,w,size,seed):
        return np.full((h,w),.42) if seed in (31,32,33,8,9) else noise(h,w,size,seed)
    px.noise=limpo
    try:
        return px.floor32(st.TILE*st.TILES)[:,index*825:(index+1)*825]
    finally:
        px.noise=noise

def algodao(s):
    import fase32c as fc
    base=s.m.copy()
    fc.M_=lambda hexcolor:px.F(("lilas" if hexcolor=="#ff9cc8" else "longe2") if name=="sombra" else ("calda" if hexcolor=="#ff9cc8" else "creme"))
    for i in range(5):
        s.m=base@st.T((i+.5)*124*st.Q,0,0)
        fc.cloud(s,i)
        if i==4: continue
        q=(0,1.2,2.2,-6)[i]
        if name=="acucar":
            for j in range(12):
                x=j*9-51
                z=32+q+(j*7%17)-abs(x)*.16
                s.cap((x,-23,z),(x+(-1)**j*3,-23,z+3),1.8,1.8,px.G(("ouro","ceu1","verde","calda")[j%4]))
            for x in [-13,13]: s.ell((x,-24,25+q),3,px.F("preto"))
            s.chain([(-6,-24,23+q),(0,-24,20+q),(6,-24,23+q)],[1.5]*3,px.F("preto"))
        else:
            for side in [-1,1]:
                s.cap((side*8,-22,26+q),(side*18,-22,31+q),2,3,px.G("verde"))
            for x in [-45,-27,29,39]:
                s.ell((x,-19,20+q),(4,4,5+x%7),px.F("longe2"))

def scene():
    sc=bpy.context.scene
    sc.render.filepath=f"//../passes/{name}_preview.png"
    for i,key in enumerate(pf.ids):
        m=bpy.data.materials.get("id%d"%(i+1))
        if m:
            m.diffuse_color=(*((px.hexrgb(px.bk.N(key)[2])/255)**2.2),1)
    for area in bpy.context.screen.areas:
        if area.type=="VIEW_3D":
            area.spaces.active.region_3d.view_perspective="CAMERA"
            area.spaces.active.shading.color_type="MATERIAL"
            area.spaces.active.shading.light="FLAT"
    img=bpy.data.images.load(str(path))
    img.pack()
    for screen in bpy.data.screens:
        if screen.name.startswith("Rendering"):
            for area in screen.areas:
                if area.type=="IMAGE_EDITOR": area.spaces.active.image=img
    print("PARQUE",name,a.shape,len(sc.objects),flush=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(root/"cenas"/(name+".blend")))

for name in args[1:]:
    path=root/"sprites"/(name+".png")
    if path.exists() or (root/"cenas"/(name+".blend")).exists(): raise FileExistsError(path)
    if name=="cavalos":
        a=px.layer32(324,81,cavalos,54,4,rust=9,rough=.52,jump=.12)
    elif name in ["parede0","parede1"]:
        index=int(name[-1])
        st.SIGNS=((96,120,0,"CARROSSEL","tinta","ouro",2.6),(1500,112,0,"LUA DOCE","verde","ouro",2.2))
        a=px.layer32(825,270,parede,44,5+index,rust=9,rough=.52)
        a[168:]=piso()
    elif name in ["sombra","acucar"]:
        a=px.layer32(620,60,algodao,40,5,rust=9,rough=.5,jump=.12)
    else: raise ValueError(name)
    png(path,a)
    scene()
