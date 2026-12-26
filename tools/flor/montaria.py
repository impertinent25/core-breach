"""Blender -b --factory-startup -t 3 -P tools/flor/montaria.py -- destino piloto|lote
A roupa é um passe com oclusão da cavaleira. O RGBA codifica a peça da loba no alfa.
"""
from pathlib import Path
import sys
sys.dont_write_bytecode=True
# Carrega a modelagem original em modo sem saída de folhas.
fn=Path(__file__).with_name("roupa_flor_v015.py")
argv=sys.argv[:]
sys.argv[sys.argv.index("--")+2]="somente_modelos"
exec(compile(fn.read_text(encoding="utf-8-sig"),str(fn),"exec"))
sys.argv=argv
import time
mode=argv[argv.index("--")+2]
gd.at_head,gd.limb=standard_head,standard_leg
def dressed(d,p):
    gd.at_head,gd.limb=neck,leg
    try:
        build(d,p)
    finally:
        gd.at_head,gd.limb=standard_head,standard_leg

# Somente as peças da Flor são etiquetadas no passe secundário.
sh.TAG={k:(v,n if k in sh.LOBA_FORA else 0) for k,(v,n) in sh.TAG.items()}
sh.LOBA_FORA=()
sh.PART["loba"]=sh.PART["flor"].copy()
frames=sh.quadros("loba")[0]
if mode=="piloto":
    frames=[frames[i] for i in (0,10,19,27,38,43)]
pixfin.SUB=2
for style,item in enumerate([("natural",)]+items):
    gd.flor=dressed if style else base
    if mode=="piloto" and style not in [1,4]:continue
    t0=time.monotonic()
    for col in item[1:]:
        sh.PART["loba"][col]=5
    atlas=np.zeros((168*((len(frames)+5)//6),216*6,4),np.uint8)
    for k in range(0,len(frames),6):
        aa,m=sh.strip("loba",frames[k:k+6],216,168,98,150,True)
        garment=m==5
        border=np.zeros_like(garment)
        for axis in [0,1]:
            for d in [-1,1]:border|=np.roll(garment,d,axis)
        # 0 = intacto. 1..4 seleciona neon. 5 = tecido. 6 = filete da peça.
        m[border & ~garment & (aa[:,:,3]>0) & (aa[:,:,:3].max(axis=2)<95)]=6
        a=aa.copy()
        a[m==0]=0
        a[:,:,3]=m*40
        atlas[k//6*168:k//6*168+168,:aa.shape[1]]=a
        if mode=="piloto":png(job/(item[0]+"_foto.png"),aa)
    print("MONTARIA",item[0],np.unique(atlas[:,:,3]),time.monotonic()-t0,flush=True)
    png(job/(item[0]+".png"),atlas)
