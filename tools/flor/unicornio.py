"""Blender 5.3: blender -b --factory-startup -t 2 -P tools/flor/unicornio.py -- DESTINO piloto01
Com lote01 gera isis_unicornio.png e loba_unicornio.png para assets/sprites/roupas.
Para retomar a Isis, use retomar01 DIRETORIO_DAS_FILEIRAS. É possível listar
mais de um diretório se várias sessões tiverem sido necessárias.
Com close01 gera a textura e máscara para assets/close/roupas e a cena .blend.
Para a miniatura: godot --headless -s res://tools/flor/retrato.gd -- FOLHA NOVA_VITRINE.png
Use caminhos absolutos e uma pasta de saída nova. O nome do modo aceita sufixo numérico.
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
if not mode.isalnum() or not mode.startswith(("piloto","lote","close","retomar")):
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
    sc.render.threads_mode, sc.render.threads = "FIXED", 2
    sc.cycles.device = "CPU"
    return pixfin.passes(*args, tmp=str(job / "pass"))
sh.passes = render



import roupas,time
roupas.vestir("unicornio")

ps_isis,meta = sh.quadros("isis")
print("COUNT",len(ps_isis),flush=True)
if mode.startswith("piloto"):
    a,_ = sh.strip("isis",[ps_isis[k] for k in (0,21,46)],176,124,72,106,False)
    png(job/"nativo.png",a.repeat(2,axis=0).repeat(2,axis=1))
    a,_ = sh.strip("loba",sh.quadros("loba")[0][:1],216,168,98,150,True)
    png(job/"loba.png",a.repeat(2,axis=0).repeat(2,axis=1))

def original(who):
    _,_,w,h,x,y,cols,own = sh.SHEETS[who]
    poses,actions = sh.quadros(who)
    import json
    src = tools.parent/"assets"/"sprites"
    info = json.loads((src/(who+".json")).read_text(encoding="utf8"))
    assert actions == info["anims"] and cols == info["cols"]
    out = np.zeros((info["rows"]*h,cols*w,4),np.uint8)
    # Linhas salvas integralmente antes da próxima. Na retomada, usa as
    # linhas prontas sem alterar nenhum pixel e corta a memória de pico.
    for start in range(0,len(poses),cols):
        if mode.startswith("retomar"):
            import os
            if os.environ.get("UNICORNIO_LIMITE") and start//cols>=int(os.environ["UNICORNIO_LIMITE"]):
                return
            r = start//cols
            files = [Path(n)/(who+"_%03d.png"%r) for n in names]
            previous = next((f for f in files if f.is_file()),None)
            if previous:
                # O gravador png acima usa só um IDAT e linhas sem filtro.
                data = zlib.decompress(previous.read_bytes()[41:-16])
                row = np.frombuffer(data,dtype=np.uint8).reshape(h,-1)
                width = w*min(cols,len(poses)-start)
                assert not row[:,0].any()
                out[r*h:(r+1)*h,:width] = row[:,1:].reshape(h,width,4)
                continue
        # Mesmo passo de pixel em todo o jogo. Passes pequenos para as
        # fileiras de armas da segunda metade, como no lote da v005.
        small = who=="isis" and start>=384
        pixfin.SUB = 2 if small else 4
        begin = time.monotonic()
        take = poses[start:start+cols]
        colors = np.hstack([sh.strip(who,take[i:i+4],w,h,x,y,own)[0] for i in range(0,len(take),4)]) if small else sh.strip(who,take,w,h,x,y,own)[0]
        r = start//cols
        out[r*h:(r+1)*h,:len(take)*w] = colors
        print("UNICORNIO",who,r+1,info["rows"],round(time.monotonic()-begin,2),flush=True)
        png(job/(who+"_%03d.png"%r),colors)
    png(job/(who+"_unicornio.png"),out)

if mode.startswith("retomar"):
    original("isis")
if mode.startswith("lote"):
    original("loba")
    original("isis")
pixfin.SUB = 2
sh.Q *= .5
stamp,faces = sh.stamp,sh.faces
def stamp2(a,x,y,rows,pal):
    # Arredonda cantos de íris e bochechas pela vizinhança de cada ponto.
    u = np.array([list(r) for r in rows])
    grid = np.pad(u,1,constant_values=".")
    dst = u.repeat(2,0).repeat(2,1)
    for dy in (0,1):
        for dx in (0,1):
            v = grid[dy*2:dy*2+len(rows),1:-1]
            h = grid[1:-1,dx*2:dx*2+u.shape[1]]
            opposite_y = grid[2-dy*2:2-dy*2+len(rows),1:-1]
            opposite_x = grid[1:-1,2-dx*2:2-dx*2+u.shape[1]]
            mask = (h==v)&(v!=opposite_y)&(h!=opposite_x)
            dst[dy::2,dx::2][mask] = h[mask]
    stamp(a,x*2,y*2,dst.tolist(),pal)
def face2(a,F,look=None):
    sh.Q *= 2
    try:
        faces(a,F,look)
    finally:
        sh.Q *= .5
sh.faces,sh.stamp = face2,stamp2

def border(a):
    # Cobertura só nos degraus diagonais da silhueta. Cor interna intocada.
    solid = (a[...,3]>0).astype(np.int16)
    count = sum(np.roll(solid,(dy,dx),(0,1)) for dy,dx in [(1,0),(-1,0),(0,1),(0,-1)])
    a[(solid==1)&(count==2),3] = 210
    a[(solid==0)&(count==2)] = [14,6,26,60]



if mode.startswith("piloto"):
    a,_ = sh.strip("isis",ps_isis[:1],352,248,144,212,False)
    border(a)
    png(job/"hd.png",a.repeat(3,axis=0).repeat(3,axis=1))

poses = sh.quadros("isis",["idle"])[0]
assert len(poses)==16
def sheet(name):
    roupas.vestir(name)
    # O corpo fica centrado nesses 96 px. O espaço de armas à direita
    # volta após o render para conservar o pivô e todas as UVs originais.
    w,h,x,y = 192,232,96,212
    rgba = np.zeros((248*4,352*4,4),np.uint8)
    mask = np.zeros_like(rgba)
    mask[...,3] = 255
    for start in (0,8):
        colors,parts = sh.strip("isis",poses[start:start+8],w,h,x,y,False)
        border(colors)
        for i in range(8):
            row,col = divmod(start+i,4)
            region = np.s_[row*248:row*248+h,col*352+48:col*352+48+w]
            tile = colors[:,i*w:(i+1)*w]
            a = tile[...,3]
            if a[:,[0,-1]].any() or a[[0,-1],:].any() or not a.any():
                raise ValueError(f"Verificar enquadramento {name} {start+i}")
            rgba[region] = tile
            mask[region][...,0] = parts[:,i*w:(i+1)*w]*40
    png(job/("isis_"+name+".png"),rgba)
    png(job/("isis_"+name+"_pecas.png"),mask)

def editor():
    """Monta o mesmo boneco em movimento. Os olhos 3D só entram no arquivo de edição."""
    import toon3d as toon
    pixfin.clear()
    gd.mat = toon.mat
    sc = bpy.context.scene
    sc.frame_start,sc.frame_end,sc.render.fps = 1,16,9
    sc.render.threads_mode,sc.render.threads = "FIXED",2
    sc.cycles.device = "CPU"
    sc.render.filepath = "//revisao/Unicornio_"
    toon.studio(640,820,samples=8,sun=2.2,fill=.68)
    toon.camera(-.28,2.35,4.8)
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
    for i,p in enumerate(ps_isis[:16]):
        sc.frame_set(i+1)
        objects = []
        d = Character(R("Z",-42) @ S(.045,.045,.045))
        d.base_faces = []
        gd.isis(d,p)
        bpy.context.view_layer.update()
        if base is None:
            base = objects.copy()
        assert len(base)==len(objects)
        for o,q in zip(base,objects):
            o.matrix_world = q.matrix_world
            for k in ("location","rotation_quaternion","scale"):
                o.keyframe_insert(k,frame=i+1)
            if o.data.name.split(".")[0] in ("Cauda","Crina","Mecha","frill","babado"):
                if i==0:
                    o.shape_key_add(name="Repouso")
                else:
                    key = o.shape_key_add(name="Movimento %02d"%(i+1),from_mix=False)
                    for v,b in zip(key.data,q.data.vertices):
                        v.co = b.co
                    for f,x in ((i,0.0),(i+1,1.0),(i+2,0.0)):
                        key.value = x
                        key.keyframe_insert("value",frame=f)
        if i:
            bpy.data.batch_remove(objects)
    for o in base:
        m = o.material_slots[0].material
        node = next(n for n in m.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
        m.diffuse_color = node.inputs["Base Color"].default_value
        if o.name.startswith("Chifre"):
            node.inputs["Metallic"].default_value=.38
    sc.timeline_markers.new("Respiração",frame=1)
    sc.timeline_markers.new("Piscar",frame=14)
    sc.frame_set(1)
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_perspective="CAMERA"
            area.spaces.active.shading.light="STUDIO"
            area.spaces.active.shading.color_type="MATERIAL"
    bpy.ops.wm.save_as_mainfile(filepath=str(job/"Unicornio_v005.blend"))

if mode.startswith("close"):
    sheet("unicornio")
    editor()
