"""Blender 5.3: blender -b --factory-startup -t 2 -P tools/flor/vida_r05.py -- DESTINO prova01
Use piloto01 para conferir a silhueta, prova01 para as folhas e cena01 para a cena.
Cada modo cria sua pasta sem substituir trabalhos anteriores. A cena é a base
geométrica dos movimentos. O rosto em pixels e a máscara são passes das folhas.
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
root, mode = sys.argv[sys.argv.index("--")+1:]
out = Path(root).resolve()
if not mode.isalnum() or not mode.startswith(("piloto","prova","cena")):
    raise ValueError("Escolha piloto, prova ou cena seguido do número da versão")
job = out / mode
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

def row(poses):
    return sh.strip("flor",poses,66,60,32,50,False)

def preview(a):
    png(job/"previa.png",a.repeat(4,0).repeat(4,1))

if mode.startswith("piloto"):
    preview(row([dict(ears=-8,head=-14,tail=46)])[0])

# Cabeça articulada no pescoço, patas dobradas sob o tórax no descanso.
standard_head, standard_leg = gd.at_head, gd.limb
def neck(d, pos, tilt):
    x,y,z = pos
    return standard_head(d, (x+pose.get("dx",0),y,z+pose.get("dz",0)), tilt, pose.get("yaw",0))
def leg(d,p,a,b,l,m,r,f):
    curl = pose.get("curl",0)
    if curl:
        a,b = (66,62) if p[0]>0 else (-67,98)
    if p[1]<0 and p[0]>0 and "reach" in pose:
        a,b = pose["reach"],pose["reach"]*.75
    return standard_leg(d,p,a,b,l,m,r,f)
standard_build = gd.flor
def build(d,p):
    global pose
    pose = p
    standard_build(d,p)
gd.at_head,gd.limb = neck,leg
gd.DOLLS["flor"] = (build,*gd.DOLLS["flor"][1:])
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
if mode.startswith("prova"):
    colors, parts = zip(*(row(ps) for ps in clips.values()))
    atlas = np.vstack(colors)
    mask = np.zeros_like(atlas)
    mask[:,:,0] = np.vstack(parts)*40
    mask[:,:,3] = 255
    png(job/"flor_vida.png",atlas)
    png(job/"flor_vida_pecas.png",mask)
    preview(atlas)

# Cena única, com controles separados por peça. As poses são avaliadas na
# malha original para conservar o enquadramento ortográfico dos sprites.
def save_edit():
    frames = [dict(p,face="on") for seq in clips.values() for p in seq]
    pieces = []
    class Capture(Doll):
        def obj(self,mesh,mat,material):
            o = super().obj(mesh,mat,material)
            pieces.append(o)
            return o
    sh.Doll = Capture
    sh.montar("flor",frames,66,32,50,False)
    sc = bpy.context.scene
    sc.frame_start,sc.frame_end,sc.render.fps = 1,len(frames),8
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 264,240,100
    sc.render.engine="BLENDER_WORKBENCH"
    sc.render.film_transparent=True
    sc.display.shading.light="FLAT"
    sc.display.shading.color_type="MATERIAL"
    sc.view_settings.view_transform="Standard"
    sc.render.filepath="//revisao/Flor_"
    import toon3d
    step = 66*sh.Q*sh.U
    toon3d.camera(step/2,-30*sh.Q*sh.U,step)
    assert len(pieces)%len(frames)==0
    count = len(pieces)//len(frames)
    for idx,name in enumerate(clips):
        sc.timeline_markers.new(name,frame=idx*8+1)
    for i,k in enumerate(pixfin.ids):
        mat = bpy.data.materials.get("id%d"%(i+1))
        mat.diffuse_color=(*toon3d.lin(sh.real(k)),1)
    for j,obj in enumerate(pieces[:count]):
        obj.name = ["Pata traseira distante" if j in range(6,9) else "Pata traseira" if j<12 else "Tronco" if j<14 else "Cauda" if j<17 else "Cabeça" if j<count-2 else "Coleira"][0] if j>=6 else ("Pata dianteira distante" if j<3 else "Pata dianteira")
        if j in (18,19,21,22):
            obj.name = "Orelha"
        obj.rotation_mode = "QUATERNION"
    bpy.context.view_layer.update()
    matrices = [o.matrix_world.copy() for o in pieces]
    for frame in range(len(frames)):
        sc.frame_set(frame+1)
        for j,obj in enumerate(pieces[:count]):
            mat = matrices[frame*count+j]
            mat.translation.x -= frame*step
            obj.matrix_world = mat
            for key in ("location","rotation_quaternion","scale"):
                obj.keyframe_insert(key,frame=frame+1)
    bpy.data.batch_remove(pieces[count:])
    sc.frame_set(3)
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_perspective = "CAMERA"
            area.spaces.active.shading.light = "FLAT"
            area.spaces.active.shading.color_type = "MATERIAL"
    bpy.ops.wm.save_as_mainfile(filepath=str(job/"Flor_v003.blend"))
if mode.startswith("cena"):
    save_edit()
