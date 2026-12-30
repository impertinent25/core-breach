"""Blender 5.3 -b --factory-startup -t 2 -P tools/flor/close_v024.py -- DESTINO previa|lote.
As mesmas malhas de roupa_flor_v015 em dobro, com máscaras independentes.
"""
import sys
from pathlib import Path
sys.dont_write_bytecode=True
fn=Path(__file__).with_name("roupa_flor_v015.py")
argv=sys.argv[:]
sys.argv[sys.argv.index("--")+2]="somente_modelos"
exec(compile(fn.read_text(encoding="utf-8-sig"),str(fn),"exec"))
sys.argv=argv
mode=argv[argv.index("--")+2]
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
    png(job/(item[0]+name[4:]+".png"),sheet)
    png(job/(item[0]+name[4:]+"_pecas.png"),mask)
    print("CLOSE",name,len(chosen),flush=True)

for style,item in enumerate(items,1):
    if mode=="previa":
        if style==4:
            a,m=sh.strip("flor",[normal[k] for k in [8,16,23,26,29]]+clips["Sono"][:1]+clips["Abraço"][-1:],132,120,64,100,False)
            png(job/"poses.png",a)
        continue
    sh.PART["flor"].update({item[1]:2,item[2]:4,item[3]:1})
    atlas("flor",normal,list(range(32)),4)
    atlas("flor_vida",sum(clips.values(),[]),list(range(56)),7)
