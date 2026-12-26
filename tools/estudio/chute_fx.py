"""python tools/estudio/chute_fx.py PASTA_NOVA. Trajetórias em pixels da bota."""
from pathlib import Path
import sys
import numpy as np
import combo_v010 as f

def frame(row,i):
    f.canvas=np.zeros((f.H,f.W),np.uint8)
    d=i*1.6
    t=[.38,.10,0,.30,.65,.89][i]
    r=[1.8,3.1,3.4,2.4,1.7,.9][i]
    if row==0:
        x,y=f.curve(4+d,-12,32,12,2.35-2*t,.12-i*.11,r)
        f.chip(6,27+d,-4,7+i,0,1)
    elif row==1:
        x,y=f.curve(11+d,-24,24,21,1.44-2*t,-.1-i*.30,r)
        f.chip(6,33+d,-25-i*4,3,-6,1)
    elif row==2:
        x,y=f.curve(9+d,-22,22,15,1.7-1.8*t,-.33-i*.21,r)
        f.curve(3+d,-23,30,18,-.94+t*.8,.47+i*.14,r*.66)
    else:
        x,y=40+d,-5+i
        f.stroke([(-5+9*i,-30),(13+5*i,-23),(23+4*i,-15),(x,y)],r)
        f.stroke([(9+5*i,-3),(22+4*i,-2),(x+2,y)],r*.57)
    f.ray(6,x,y,max(1,6-abs(i-2)*2))
    for j in range(4):
        f.chip([3,5,6,4][j],x+3+i+j,y+(j-1.5)*(2+i),r+1,(j-1.5)*.8,1)
    a=f.canvas[48:128,f.ox-16:f.ox+80]
    mask=a>0
    for k in (-1,1):
        for axis in (0,1):
            a[np.roll(mask,k,axis)&~mask]=1
    p=f.palettes[['mao','patas','foice','agua'][row]].split()
    return np.array([[0]*4]+[list(bytes.fromhex(q+'ff')) for q in p],np.uint8)[a]

if __name__=='__main__':
    folder=Path(sys.argv[1])
    folder.mkdir(exist_ok=False)
    f.png(folder/'tracos.png',np.vstack([np.hstack([frame(row,i) for i in range(6)]) for row in range(4)]))
