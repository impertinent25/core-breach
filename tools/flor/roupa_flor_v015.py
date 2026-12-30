"""Blender 5.3 -b --factory-startup -t 2 -P roupa_flor_v015.py -- destino [piloto|lote|cena]
Usa as poses de vida_r05 e dupla_v011 e a malha original de gen_dolls.
As cinco roupas preservam o rosto, as orelhas e os movimentos das pernas.
"""
import sys, types, zlib, struct, bpy
import numpy as np
from pathlib import Path

sys.dont_write_bytecode = True
tools = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(tools))
try:
    import PIL
except ImportError:
    # sheets32.strip devolve matrizes, sem usar a API de imagem do Pillow.
    sys.modules["PIL"] = types.SimpleNamespace(Image=None)
import sheets32 as sh, pixfin, gen_dolls as gd
from toon3d import T, S, R, Doll
from math import sin,cos,pi
from toon3d import unit
args=sys.argv[sys.argv.index('--')+1:]
job=Path(__import__('os').getenv("MARIA_FLOR_OUT",args[0]))
mode=args[1]
job.mkdir(parents=True,exist_ok=False)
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

def clip(**data):
    return [{k:v[i] if isinstance(v,list) else v for k,v in data.items()} for i in range(8)]
clips = {
    "Alerta":clip(ears=[41,20,-15,-9,7,-12,-8,0],head=[6,0,-10,-9,-6,-9,-7,-5],tail=[22,17,12,12,14,13,15,20],sq=[.06,0,-.05,-.03,0,-.02,-.02,0]),
    "Achado":clip(ears=[7,11,19,25,12,16,22,11],tail=[3,41,72,46,1,34,69,29],head=[-2,-7,-11,-6,1,-6,-10,-3],face="happy",sq=[.05,0,-.04,0,.05,0,-.04,0]),
    "Susto":clip(ears=[4,41,67,73,61,49,38,16],head=[0,7,-8,-16,-10,5,3,0],tail=[30,5,-21,-28,-15,2,8,19],off=[(0,0),(0,0),(-3,4),(-5,7),(-6,3),(-5,0),(-3,0),(0,0)],fl=[0,0,30,46,23,0,0,0],bl=[0,0,-21,-33,-24,0,0,0],sq=[0,.13,0,0,0,.12,.04,0]),
    "Farejar":clip(dx=[0,1,2,3,2,3,3,2],dz=[0,-3,-7,-10,-7,-10,-9,-5],head=[0,13,20,26,18,26,21,12],ears=14,tail=[30,34,39,49,55,49,44,40],yaw=10,sq=[0,.03,.06,.09,.07,.09,.08,.03]),
    "Indicar":clip(dx=[2,3,4,4,4,4,4,4],dz=[-4,-2,0,0,0,0,0,0],yaw=[12,20,28,28,28,28,28,28],head=[10,1,-8,-12,-8,-10,-9,-8],reach=[0,24,52,64,61,60,62,60],tail=[42,35,20,12,10,11,12,13]),
    "Sono":clip(curl=True,z=-5.6,dz=[-9,-9,-8.4,-8,-8,-8.5,-9,-9],head=5,ears=[54,55,53,53,52,53,58,56],tail=[-13,-12,-11,-10,-11,-12,-13,-13],face="howl",sq=[.08,.05,0,-.04,-.03,0,.05,.08]),
    "Abraço":clip(head=[-3,-9,-18,-23,-20,-17,-19,-20],dx=[1,2,3,4,4,4,4,4],dz=[0,1,2,2,1,1,2,2],yaw=8,ears=[16,28,42,51,44,38,42,44],reach=[0,40,90,126,125,119,121,124],tail=[20,43,64,47,26,44,57,39],face="happy",rot=[0,-4,-9,-12,-11,-10,-11,-11],z=[0,.6,1,1.5,1.4,1.3,1.4,1.4])
}
def seq(**data):
    return [{k:v[i] for k,v in data.items()} for i in range(12)]
poses=seq(
  head=[-3,9,4,-3,-6,-3,5,-13,-8,-2,5,-3],
  rot=[0,4,-20,-23,-11,-4,8,-8,7,14,4,0],
  sq=[0,.19,-.08,-.04,0,0,.04,-.05,.04,.02,.15,0],
  z=[0,-2,2,3,3,2,0,2,3,3,-2,0],
  fl=[0,8,45,77,94,109,86,52,69,28,3,0],
  bl=[0,-25,-30,-78,-99,-79,-65,-16,19,-14,-18,0],
  ears=[0,-13,19,36,55,57,48,20,4,22,38,7],
  tail=[35,63,22,0,-9,10,49,67,82,74,49,36],
  dx=[0,1,1,2,3,4,5,0,0,1,1,0],
  dz=[0,-1,0,0,-1,-3,-4,-2,0,0,-2,0],
  face=['on','on','on','on','on','bite','bite','on','on','on','happy','on'])

items=[
 ("piloto","#2383cd","#f28b28","#fbf0ba"),
 ("florista","#ef568a","#ffc233","#40ed9a"),
 ("bosque","#10876b","#a5eb3e","#ffcd47"),
 ("dragao","#8155ca","#3dd6ec","#ff6185"),
 ("estrela","#363388","#ffc534","#74ffea")]
standard_head,standard_leg,base=gd.at_head,gd.limb,gd.flor
def neck(d,p,tilt):
    x,y,z=p
    return standard_head(d,(x+pose.get('dx',0),y,z+pose.get('dz',0)),tilt,pose.get('yaw',0))
def leg(d,p,a,b,l,m,r,f):
    if pose.get("curl"):a,b=(66,62) if p[0]>0 else (-67,98)
    if p[1]<0 and p[0]>0 and "reach" in pose:a,b=pose["reach"],pose["reach"]*.75
    if dupla:
        u=pose['fl'] if p[0]>0 else pose['bl']
        a,b=u*(.80 if p[1]>0 else 1.05),u*.85
    foot=standard_leg(d,p,a,b,l,m,r,f)
    d.ell((foot[0]+1.2,p[1],foot[2]-.48),(4.17,3.64,3.14),C(1))
    d.ell((foot[0],p[1],foot[2]+1.84),(3.95,3.69,1.39),C(2))
    return foot
def C(k):
    return gd.mat(item[k],.65)
def build(d,p):
    global pose
    pose=p
    base(d,p)
    b=13+p.get('z',0)
    sit=4 if p.get('sit') else 0
    d.cap((-7,0,b-sit),(6,0,b+2),8.44,8.15,C(1))
    d.ell((1,0,b-1),(10,7.9,7.2),C(1))
    d.obj(unit('torus'),T(4,0,b+1)@R('Y',82)@S(8.4,8.4,7.5),C(2))
    d.ell((-2,-8,b+1),3.45,C(2))
    d.ell((-2,-10,b+1),2,C(3))
    v=3*sin(phase+p.get('tail',30)*.05)
    if style==1:
        d.ell((-8,-6,b+4-sit),(6,4,4.5),C(2))
        d.ell((-8,-9,b+3-sit),(4,2,3.5),C(1))
        d.ell((-8,-11,b+4-sit),1.7,C(3))
        d.chain([(-1,0,b+8),(-14,0,b+11-sit),(-22,0,b+11-sit+v)],[2,2.1,1.3],C(3))
    elif style==2:
        for j in range(9):
            t=j*2*pi/9
            d.ell((-9+v*.27,8.7*cos(t),b+8.5*sin(t)-sit),(6.2,3.2,3.65),C(1 if j%2 else 2))
        d.ell((-6,-10,b+2-sit),2.8,C(3))
    elif style==3:
        for j in range(4):
            d.ell((-12+j*3,-7,b+3+j*.9-sit),(4.5,2.6,3),C(2 if j%2 else 1))
        d.chain([(-6,0,b+5),(-13,0,b+13),(-15,0,b+16+v*.52)],[3,4,1],C(2))
    else:
        for s in [-1,1]:
            for j in range(3):
                x=-16-j*2
                z=b+9+j*3+v-sit
                d.cap((-2,6*s,b+4),(x,9*s,z),3,1.15,C(3 if j==1 else 2))
                if style==4:d.ell((x,9*s,z),1.85,C(1))
    with neck(d,(11,0,b+13),p.get('head',0)):
        if style==1:
            d.ell((0,0,7.4),(10.8,11.7,5.5),C(1))
            d.ell((9,0,7.1),(6.3,10.4,1.7),C(2))
            d.ell((9,-2,10),2.3,C(3))
        elif style==2:
            for j in range(6):
                t=j*pi/3
                d.ell((5,-9+3*cos(t),10+3*sin(t)),2.5,C(1))
            d.ell((7,-9,10),2.8,C(2))
        elif style==3:
            d.ell((1,0,8),(11,12,4),C(1))
            d.cap((-2,0,10),(-6,0,16),3.1,.8,C(2))
            d.ell((6,-6,11),(6,3,1.5),C(2))
        elif style==4:
            for s in [-1,1]:
                d.cap((0,6*s,9),(-4,7*s,16),3,.7,C(2))
            d.ell((7,0,9),(4.8,8,2.7),C(1))
            d.ell((10,-2,10),2.1,C(3))
        else:
            d.ell((2,0,9),(8,10,3),C(2))
            for y in [-6,0,6]:
                d.cap((4,y,9),(4,y,15-abs(y)*.3),2.5,.7,C(2))
            d.ell((7,0,11),2.35,C(3))
gd.at_head,gd.limb=neck,leg
gd.DOLLS['flor']=(build,)
normal=sh.quadros('flor')[0]
def sheet(frames,w,h,ox,oy,cols):
    out=[]
    for start in range(0,len(frames),cols):
        batch=frames[start:start+cols]
        a=sh.strip('flor',batch,w,h,ox,oy,False)[0]
        row=np.zeros((h,w*cols,4),np.uint8)
        row[:,:a.shape[1]]=a
        out.append(row)
    return np.vstack(out)
dupla=False
phase=0.0
previews=[]
for style,item in enumerate(items,1):
    if mode=="piloto":
        previews.append(sheet([normal[i] for i in (0,11,23,32,44)],66,60,32,50,5))
    if mode=="lote":
        dupla=False
        png(job/(item[0]+'.png'),sheet(normal,66,60,32,50,8))
        png(job/(item[0]+'_vida.png'),sheet(sum(clips.values(),[]),66,60,32,50,8))
        dupla=True
        png(job/(item[0]+'_dupla.png'),sheet(poses,84,72,42,59,4))
if previews:png(job/'preview.png',np.vstack(previews).repeat(3,0).repeat(3,1))

if mode=="cena":
    # Cinco vitrines em uma única cena com chaves reais de movimento.
    import toon3d
    from mathutils import Vector
    all_pieces=[]
    class Capture(Doll):
        def obj(self,mesh,mat,material):
            obj=super().obj(mesh,mat,material)
            all_pieces.append(obj)
            return obj
    def look(d,p):
        global style,item
        style=p['look']
        item=items[style-1]
        build(d,p)
    sh.Doll=Capture
    gd.DOLLS["flor"]=(look,)
    preview=[dict(p,look=i) for p in normal[8:16] for i in range(1,6)]
    sh.montar("flor",preview,66,32,50,False)
    sc=bpy.context.scene
    sc.frame_start,sc.frame_end,sc.render.fps=1,8,14
    sc.render.resolution_x,sc.render.resolution_y,sc.render.resolution_percentage=1320,240,100
    sc.render.engine="BLENDER_WORKBENCH"
    sc.render.film_transparent=True
    sc.display.shading.light="FLAT"
    sc.display.shading.color_type="MATERIAL"
    sc.view_settings.view_transform="Standard"
    sc.render.filepath="//revisao/Figurinos_"
    step=66*sh.Q*sh.U*5
    toon3d.camera(step/2,-30*sh.Q*sh.U,step)
    for i,k in enumerate(pixfin.ids):
        mat=bpy.data.materials.get("id%d"%(i+1))
        mat.diffuse_color=(*toon3d.lin(sh.real(k)),1)
    bpy.context.view_layer.update()
    matrices=[o.matrix_world.copy() for o in all_pieces]
    count=len(all_pieces)//8
    assert count*8==len(all_pieces)
    for frame in range(8):
        sc.frame_set(frame+1)
        for j,obj in enumerate(all_pieces[:count]):
            obj.rotation_mode="QUATERNION"
            v=matrices[frame*count+j]
            v.translation.x-=step*frame
            obj.matrix_world=v
            for key in ("location","rotation_quaternion","scale"):
                obj.keyframe_insert(key,frame=frame+1)
    bpy.data.batch_remove(all_pieces[count:])
    sc.frame_set(2)
    for area in bpy.context.screen.areas:
        if area.type=="VIEW_3D":
            area.spaces.active.region_3d.view_perspective="CAMERA"
            area.spaces.active.shading.light="FLAT"
            area.spaces.active.shading.color_type="MATERIAL"
    bpy.ops.wm.save_as_mainfile(filepath=str(job/"Figurinos.blend"),compress=True)
