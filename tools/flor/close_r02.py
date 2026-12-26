"""blender -b --factory-startup -t 2 -P tools/flor/close_r02.py -- DESTINO teste01
Troque teste01 por lote01 para todas as folhas de close. A saída é versionada.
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
root, mode = sys.argv[sys.argv.index("--")+1:]
if not mode.isalnum() or not mode.startswith(("teste","lote")):
    raise ValueError("Use teste01 ou lote01")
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


# Amostragem geométrica em 2x nativo, quatro subamostras por pixel.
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

def atlas(name,frames,chosen,rows):
    doll = "flor" if name=="flor_vida" else name
    _,_,w,h,x,y,_,own = sh.SHEETS[doll]
    w,h,x,y = [q*2 for q in (w,h,x,y)]
    test = mode.startswith("teste")
    if test: chosen,rows = chosen[:1],1
    cols = 1 if test else 8
    sheet = np.zeros((h*rows,w*cols,4),np.uint8)
    mask = np.zeros_like(sheet)
    mask[...,3] = 255
    for start in range(0,len(chosen),8):
        ids = chosen[start:start+8]
        colors,parts = sh.strip(doll,[frames[k] for k in ids],w,h,x,y,own)
        border(colors)
        for i,k in enumerate(ids):
            row,col = divmod(k if not test else 0,cols)
            region = np.s_[row*h:(row+1)*h,col*w:(col+1)*w]
            sheet[region] = colors[:,i*w:(i+1)*w]
            mask[region][...,0] = parts[:,i*w:(i+1)*w]*40
    png(job/(name+".png"),sheet)
    png(job/(name+"_pecas.png"),mask)
    print("CLOSE",name,len(chosen),flush=True)
atlas("isis",sh.quadros("isis")[0],list(range(51)),7)
atlas("flor",sh.quadros("flor")[0],list(range(32)),4)
atlas("loba",sh.quadros("loba")[0],list(range(56)),7)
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

atlas("flor_vida",[p for seq in clips.values() for p in seq],list(range(56)),7)
