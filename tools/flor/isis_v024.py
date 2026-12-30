"""blender -b --factory-startup -t 2 -P tools/flor/isis_v024.py -- DESTINO lote01 todas
Gera a folha complementar dos filmes, com poses 16–27 e 44–50 em dobro.
Mesma referência do close de repouso, recortando o espaço das armas.
"""
from pathlib import Path
import sys
sys.dont_write_bytecode=True
script=Path(__file__).with_name("trajes.py")
exec(compile(script.read_text(encoding="utf-8-sig").split('poses = sh.quadros(')[0],str(script),'exec'))
import unicornio_v005
roupas.ROUPAS["unicornio"]=unicornio_v005.look
all_frames=sh.quadros("isis")[0]
ids=list(range(16,28))+list(range(44,51))
poses=[all_frames[i] for i in ids]
if names==["todas"]:
    names=list(roupas.ROUPAS)
for name in names:
    begin=time.monotonic()
    roupas.vestir(name)
    w,h,x,y=240,248,120,212
    rgba=np.zeros((h*4,w*5,4),np.uint8)
    for start in (0,7,14):
        frames=poses[start:start+7]
        colors,_=sh.strip("isis",frames,w,h,x,y,False)
        border(colors)
        for j in range(len(frames)):
            r,c=divmod(start+j,5)
            pix=colors[:,j*w:(j+1)*w]
            a=pix[...,3]
            assert a.any() and not a[:,[0,-1]].any() and not a[[0,-1],:].any(),(name,start+j)
            rgba[r*h:(r+1)*h,c*w:(c+1)*w]=pix
    png(job/("isis_"+name+".png"),rgba)
    print("POSES",name,round(time.monotonic()-begin,2),flush=True)
roupas.vestir(None)
