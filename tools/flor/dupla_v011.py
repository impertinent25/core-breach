"""Blender local --factory-startup -b -t 2 -P tools/flor/dupla_v011.py -- DESTINO nome"""
import sys, types, zlib, struct, bpy
import numpy as np
from pathlib import Path
sys.dont_write_bytecode = True
tools = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(tools))
sys.modules["PIL"] = types.SimpleNamespace(Image=None)
import sheets32 as sh, pixfin, gen_dolls as gd
from toon3d import T, S, R, Doll
root, mode = sys.argv[sys.argv.index("--")+1:]
assert mode.isalnum()
job=Path(root)/mode
job.mkdir(exist_ok=False,parents=True)
from math import sin,pi
def row(a):
    return sh.strip('flor',a,84,72,42,59,False)
# Flexão antecipada, patas lançadas juntas e recuo, sem deslocar a raiz no salto.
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
clips={'Dupla':poses}
base=gd.flor
leg0=gd.limb
head0=gd.at_head
def limb(d,p,a,b,l,m,r,f):
    u=current['fl'] if p[0]>0 else current['bl']
    return leg0(d,p,u*(.80 if p[1]>0 else 1.05),u*.85,l,m,r,f)
def neck(d,p,tilt):
    x,y,z=p
    return head0(d,(x+current['dx'],y,z+current['dz']),tilt)
def build(d,p):
    global current
    current=p
    base(d,p)
gd.at_head,gd.limb=neck,limb
gd.DOLLS['flor']=(build,)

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


colors,parts=zip(*(row(poses[i:i+4]) for i in range(0,12,4)))
atlas=np.vstack(colors)
mask=np.zeros_like(atlas)
mask[:,:,0]=np.vstack(parts)*40
mask[:,:,3]=255
for a in atlas.reshape(3,72,4,84,4).transpose(0,2,1,3,4).reshape(12,72,84,4):
    y,x=np.where(a[:,:,3])
    assert min(y.min(),x.min(),71-y.max(),83-x.max())>2
png(job/'dupla.png',atlas)
png(job/'dupla_pecas.png',mask)
png(job/'poses.png',atlas.repeat(3,0).repeat(3,1))
def save_edit():
    frames = [dict(p,face="on") for seq in clips.values() for p in seq]
    pieces = []
    class Capture(Doll):
        def obj(self,mesh,mat,material):
            o = super().obj(mesh,mat,material)
            pieces.append(o)
            return o
    sh.Doll = Capture
    sh.montar("flor",frames,84,42,59,False)
    sc = bpy.context.scene
    sc.frame_start,sc.frame_end,sc.render.fps = 1,len(frames),20
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 336,288,100
    sc.render.engine="BLENDER_WORKBENCH"
    sc.render.film_transparent=True
    sc.display.shading.light="FLAT"
    sc.display.shading.color_type="MATERIAL"
    sc.view_settings.view_transform="Standard"
    sc.render.filepath="//revisao/Flor_"
    import toon3d
    step = 84*sh.Q*sh.U
    toon3d.camera(step/2,-36*sh.Q*sh.U,step)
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
    sc.timeline_markers.new("Mordida",frame=7);sc.frame_set(7)
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_perspective = "CAMERA"
            area.spaces.active.shading.light = "FLAT"
            area.spaces.active.shading.color_type = "MATERIAL"
    bpy.ops.wm.save_as_mainfile(filepath=str(job/"Dupla_v011.blend"))

save_edit()
