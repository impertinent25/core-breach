"""blender -b --factory-startup -t 2 -P tools/flor/trajes.py -- DESTINO piloto01 fada
Para o lote use lote01 todas, ou uma sequência de identificadores após lote01.
A saída contém arquivos para assets/close/roupas. Não usa dados externos ao jogo.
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


import roupas, time
poses = sh.quadros("isis",["idle"])[0]
assert len(poses)==16
if names == ["todas"]:
    names = list(roupas.ROUPAS)
assert names and set(names).issubset(roupas.ROUPAS)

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
for name in names:
    begin = time.monotonic()
    sheet(name)
    print("TRAJE",name,round(time.monotonic()-begin,2),flush=True)
roupas.vestir(None)
