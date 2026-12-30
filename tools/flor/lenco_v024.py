"""Blender 5.3 -b --factory-startup -P tools/flor/lenco_v024.py -- destino lote01
Uma passagem de tecido recortada por profundidade nas poses reais da Flor."""
import sys, os
from pathlib import Path
sys.dont_write_bytecode=True
argv=sys.argv[:]
dest=Path(argv[argv.index("--")+1])/argv[argv.index("--")+2]
os.environ["MARIA_FLOR_OUT"]=str(dest)
sys.argv[sys.argv.index("--")+2]="somente_modelos"
fn=Path(__file__).with_name("roupa_flor_v015.py")
exec(compile(fn.read_text(encoding="utf-8-sig"),str(fn),"exec"))
pixfin.SUB=2
sh.Q*=.5
palette=["#888588","#edeff2","#ffffff"]
sh.PART["flor"].update({k:7+i for i,k in enumerate(palette)})
def band(d,p):
    global pose
    pose=p
    base(d,p)
    b=13+p.get("z",0)
    dark,cloth,silk=[gd.mat(k,.65) for k in palette]
    # Bainha em meia-lua sob o focinho. O corpo, as patas e o focinho
    # participam da profundidade, mas não saem na passagem de tecido.
    d.obj(unit("torus"),T(8,0,b+4.7)@R("Y",35)@S(8.3,8.3,6.1),cloth)
    d.chain([(6,-8,b+3.2),(9,-7.7,b+1.95),(13,-5,b+1.0),(14,0,b+1.3)], [1.3,1.55,1.55,1.2],cloth)
    d.cap((9,-9,b+2.1),(12,-7,b+1.2),.39,.23,silk)
    v=sin(.07*p.get("tail",30)+.05*p.get("fl",0))*1.25
    d.chain([(6,-8.7,b+3),(3,-9,b+4.5+v*.4),(-1,-8.5,b+5.3+v)],[.9,1.55,.19],cloth)
    d.chain([(6,-9,b+3),(4,-9.5,b+1.4),(1,-9.5,b-.6+v*.55)],[1,1.53,.22],dark)
    d.ell((6,-9.5,b+3),(1.95,1.65,1.85),cloth)
    d.ell((6,-11,b+3.55),(.92,.6,.8),silk)
gd.DOLLS["flor"]=(band,)
for suffix,frames in [("",normal),("_vida",sum(clips.values(),[]))]:
    rows=[]
    for i in range(0,len(frames),8):
        rgba,part=sh.strip("flor",frames[i:i+8],132,120,64,100,False)
        if i==0 and not suffix:
            bpy.ops.wm.save_as_mainfile(filepath=str(job/"Lenco.blend"))
            png(job/"pose.png",rgba)
        a=np.zeros((120,132*8,4),np.uint8)
        fabric=part>=7
        inner=sum(np.roll(fabric.astype(int),(dy,dx),(0,1)) for dy,dx in [(1,0),(-1,0),(0,1),(0,-1)])
        rgba[~fabric]=0
        rgba[fabric,:3]=np.clip(rgba[fabric,:3].astype(float)*.62+94,0,255)
        rgba[fabric&(inner<4),:3]=rgba[fabric&(inner<4),:3]*.50
        a[:,:rgba.shape[1]]=rgba
        rows.append(a)
        print(suffix,i, fabric.sum(), flush=True)
        assert fabric.any()
    png(job/("lenco"+suffix+".png"),np.vstack(rows))
