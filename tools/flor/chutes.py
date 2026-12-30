"""Blender 5.3 -b --factory-startup -t 2 -P tools/flor/chutes.py -- PASTA lote01
editor01 monta a cena animada em Blender. Opcional: listar as roupas desejadas após lote01. piloto01 gera só a clássica.
"""
import sys, types, zlib, struct, bpy
import numpy as np
from pathlib import Path
sys.dont_write_bytecode = True
tools = Path(__file__).resolve().parents[1]
sys.path.insert(0,str(tools))
try:
    import PIL
except ImportError:
    sys.modules["PIL"] = types.SimpleNamespace(Image=None)
import sheets32 as sh, pixfin, gen_dolls as gd
from toon3d import T, S, R, Doll
root, mode, *names = sys.argv[sys.argv.index("--")+1:]
if not mode.isalnum() or not mode.startswith(("editor","piloto","lote","close","retomar")):
    raise ValueError("Use piloto01, lote01, close01 ou retomar01")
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
    sc.render.threads_mode, sc.render.threads = "FIXED", 3
    sc.cycles.device = "CPU"
    return pixfin.passes(*args, tmp=str(job / "pass"))
sh.passes = render



import roupas,time

import json
from anims32 import ISIS, GUARD, tw
# Quadril, ombros, contra-rotação, pé de apoio, extensão da canela e arco do sapato.
actions = {
"rasteira": [
(dict(face="mad",lean=15,hip=(-3,-5),ll=(44,-33),rl=(9,-50),la=(22,120),ra=(70,116),turn=-21),1),
(dict(face="mad",lean=-13,hip=(0,-8),ll=(50,-68),rl=(83,-46),la=(-55,-28),ra=(63,110),hair=.6,turn=-8),1),
(dict(face="yell",lean=-35,hip=(9,-8),ll=(61,-54),rl=(82,70),legk=1.56,la=(-66,-3),ra=(46,115),hair=1.1,turn=27,sway=7),1),
(dict(face="mad",lean=-32,hip=(10,-7),ll=(63,-49),rl=(84,74),legk=1.55,la=(-56,-22),ra=(40,123),hair=.7,turn=39,sway=5),1),
(dict(face="mad",lean=-14,hip=(7,-5),ll=(44,-47),rl=(70,22),legk=1.14,la=(-30,1),ra=(18,90),hair=.3,turn=21),1),
(dict(GUARD,hip=(3,-2),ll=(20,-25),rl=(35,1)),1)],
"crescente":[
(dict(face="mad",lean=15,hip=(-2,-4),ll=(32,-31),rl=(19,-55),la=(55,128),ra=(-30,74),turn=-16),1),
(dict(face="mad",lean=-7,hip=(4,1),ll=(-6,-11),rl=(90,0),la=(35,103),ra=(-63,7),turn=4),1),
(dict(face="yell",lean=-29,head=8,hip=(10,2),ll=(-13,-14),rl=(109,123),legk=1.51,la=(56,112),ra=(-81,-32),turn=29,sway=10,hair=.9),1),
(dict(face="yell",lean=-32,head=12,hip=(10,2),ll=(-13,-17),rl=(121,136),legk=1.49,la=(55,118),ra=(-71,-25),turn=23,sway=9,hair=1.2),1),
(dict(face="mad",lean=-14,hip=(6,1),ll=(-8,-12),rl=(86,45),legk=1.17,la=(44,98),ra=(-48,25),hair=.4),1),
(dict(GUARD,hip=(3,0),rl=(42,-17)),1)],
"tesoura":[
(dict(face="mad",lean=12,hip=(-2,2),ll=(72,10),rl=(-5,-77),la=(45,126),ra=(-55,15),turn=-35),1),
(dict(face="mad",lean=-20,hip=(3,3),ll=(90,96),rl=(55,-65),la=(71,44),ra=(-83,6),turn=33,hair=.9),1),
(dict(face="yell",lean=-34,head=13,hip=(6,4),ll=(-64,-108),rl=(126,120),legk=1.7,la=(-80,-40),ra=(23,104),turn=2,hair=1.2,sway=10),1),
(dict(face="yell",lean=-33,head=10,hip=(7,4),ll=(-83,-115),rl=(109,107),legk=1.66,la=(-92,-35),ra=(36,106),turn=1,hair=1.1),1),
(dict(face="mad",lean=-18,hip=(4,3),ll=(-40,-74),rl=(92,28),la=(-63,-12),ra=(31,112),turn=16,hair=.7),1),
(dict(face="mad",hip=(1,2),ll=(12,-61),rl=(62,-41),la=(14,72),ra=(32,105),hair=.4),1)],
"voadora":[
(dict(face="mad",lean=4,hip=(1,3),ll=(75,-35),rl=(84,-52),la=(42,102),ra=(35,125),turn=-10),1),
(dict(face="mad",lean=-34,hip=(5,3),ll=(94,40),rl=(92,20),la=(-61,-24),ra=(-28,85),turn=8,hair=.9),1),
(dict(face="yell",lean=-58,head=24,hip=(11,1),ll=(91,87),rl=(66,62),legk=1.64,la=(-90,-75),ra=(-42,45),turn=20,hair=1.3,sway=9),1),
(dict(face="yell",lean=-54,head=22,hip=(12,1),ll=(88,82),rl=(64,61),legk=1.61,la=(-93,-64),ra=(-30,50),turn=26,hair=1.2,sway=8),1),
(dict(face="mad",lean=-43,head=17,hip=(9,2),ll=(80,37),rl=(73,62),legk=1.37,la=(-67,-30),ra=(12,91),turn=22,hair=.7),1),
(dict(face="mad",lean=-22,hip=(3,2),ll=(57,-51),rl=(76,31),la=(-41,-13),ra=(27,85),turn=11,hair=.5),1)]
}
poses=sum([tw(ISIS,keys) for keys in actions.values()],[])
w,h,x,y=144,124,72,106
def editor():
    """Monta o mesmo boneco em movimento. Os olhos 3D só entram no arquivo de edição."""
    import toon3d as toon
    pixfin.clear()
    gd.mat = toon.mat
    sc = bpy.context.scene
    sc.frame_start,sc.frame_end,sc.render.fps = 1,24,24
    sc.render.threads_mode,sc.render.threads = "FIXED",2
    sc.cycles.device = "CPU"
    sc.render.filepath = "//revisao/Passo_"
    toon.studio(840,620,samples=8,sun=2.2,fill=.68)
    toon.camera(0,1.3,5.0)
    def face(d,kind,r,mood,mouth=0):
        start = len(objects)
        gd.eyes(d,r,"on",az=27,el=-2,s=.81,iris="#93572e")
        for o in objects[start:]:
            o.name="Olhar"
            if mood=="blink":
                o.scale.z *= .07
        d.chain([(16.6,-3,-7.2),(16.7,-1,-8.1),(16.7,1,-8.1),(16.6,3,-7.2)],[.42,.6,.6,.42],gd.M(("#8e3143",.5)))
    gd.mark = face
    class Character(Doll):
        def obj(self,mesh,mat,material):
            obj = super().obj(mesh,mat,material)
            obj.name = mesh.name.split(".")[0]
            obj.rotation_mode = "QUATERNION"
            obj.matrix_world = self.base @ self.m @ mat
            objects.append(obj)
            return obj
    base = None
    for i,p in enumerate(poses):
        sc.frame_set(i+1)
        objects = []
        d = Character(R("Z",-42) @ S(.045,.045,.045))
        d.base_faces = []
        gd.isis(d,p)
        bpy.context.view_layer.update()
        if i%6==0:
            sc.timeline_markers.new(list(actions)[i//6].capitalize(),frame=i+1)
        for obj in objects:
            for frame,hidden in ((0,True),(i+1,False),(i+2,True)):
                obj.hide_render=hidden
                obj.hide_viewport=hidden
                obj.keyframe_insert("hide_render",frame=frame)
                obj.keyframe_insert("hide_viewport",frame=frame)
    for area in bpy.context.screen.areas:
        if area.type=="VIEW_3D":
            area.spaces.active.region_3d.view_perspective="CAMERA"
            area.spaces.active.shading.color_type="MATERIAL"
    sc.frame_set(21)
    bpy.ops.wm.save_as_mainfile(filepath=str(job/"Chutes.blend"),compress=True)
if mode.startswith("editor"):
    roupas.vestir(None)
    editor()
    names=[]
elif not names:names=["classica"]+([] if mode.startswith("piloto") else list(roupas.ROUPAS))
for name in names:
    begin=time.monotonic()
    roupas.vestir(None if name=="classica" else name)
    rgba=np.zeros((h*4,w*6,4),np.uint8)
    mask=np.zeros_like(rgba)
    mask[...,3]=255
    for k in range(4):
        a,m=sh.strip("isis",poses[6*k:6*k+6],w,h,x,y,False)
        rgba[k*h:(k+1)*h]=a
        mask[k*h:(k+1)*h,:,0]=m*40
        for i in range(6):
            alpha=a[:,i*w:(i+1)*w,3]
            if alpha[:,[0,-1]].any() or alpha[[0,-1],:].any() or not alpha.any():
                print('MARGEM',name,k,i,flush=True)
    png(job/(name+".png"),rgba)
    if name=="classica":
        png(job/"pecas.png",mask)
        info={"cols":6,"rows":4,"ox":x,"oy":y,"w":w,"h":h,"costas":sh.ANCHORS[-24:],"anims":{key:dict(start=6*j,n=6,loop=False,fps=24) for j,key in enumerate(actions)}}
        (job/"chutes.json").write_text(json.dumps(info),encoding="utf8")
    print("CHUTES",name,round(time.monotonic()-begin,2),flush=True)
roupas.vestir(None)
