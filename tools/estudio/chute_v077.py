"""python tools/estudio/chute_v077.py PASTA_NOVA. Rastros dos chutes no traço do combo_v077.
Uma linha por golpe de scripts/chutes.gd (DATA), seis quadros de 176 x 112, pé em (64, 88).
"""
from pathlib import Path
import sys
import numpy as np
sys.path.insert(0,str(Path(__file__).parent))
import combo_v077 as f

LADO,ALTO=64,88
CW,CH=176,112
CORES=('mao','patas','foice','agua','mao','martelo')

def frame(row,i):
    f.canvas=np.zeros((f.H,f.W),np.uint8)
    h=(.8,1,.9,.7,.48,.32)[i]
    if row==0:      # rasteira: varre rente ao chão
        x,y=f.curve(2,-9,54,13,2.7,-.05,6.4,i)
    elif row==1:    # crescente: sobe do joelho até acima da cabeça
        x,y=f.curve(4,-32,52,46,1.2,-1.2,8,i)
    elif row==2:    # tesoura: uma perna sobe, a outra desce
        f.curve(2,-30,42,26,-1.2,.75,3.6,i)
        x,y=f.curve(4,-28,54,30,1.35,-.35,6.6,i)
    elif row==3:    # voadora: risco cheio à frente da bota, fios acima e abaixo da perna
        for q,r in ((-13,2.6),(11,3)):
            f.stroke([(a,-18+q) for a in range(-14,62,3)],-r,i,(5,))
        x,y=f.stroke([(a,-18+4*f.sin(f.pi*(a-32)/66)) for a in range(32,98,3)],-8,i)
    elif row==4:    # joelhada: gancho curto para cima
        x,y=f.curve(0,-26,46,34,1.3,-.75,6.8,i)
    else:           # queda: o martelo de duas mãos vem de trás da cabeça até o chão
        x,y=f.curve(2,-36,58,42,-2.3,1.0,9,i)
        if 0<i<5:f.flakes(x,y,11+2.4*i,5)
    if i<4:f.ray(7,x,y,9*h)
    # O rosto fica livre, como no combo_v077.
    f.canvas[f.BASE-62:f.BASE-24,f.ox-17:f.ox+20]=0
    cheio=f.canvas>0
    borda=np.zeros_like(cheio)
    for k in (-1,1):
        for eixo in (0,1):borda|=np.roll(cheio,k,eixo)
    f.canvas[borda&~cheio]=1
    a=f.canvas[f.BASE-ALTO:f.BASE-ALTO+CH,f.ox-LADO:f.ox-LADO+CW]
    assert (a>0).sum()==(f.canvas>0).sum(),('fora da célula',row,i)
    cores=[[0]*4]+[[*bytes.fromhex(q),255] for q in f.palettes[CORES[row]].split()]
    return np.array(cores,np.uint8)[a]

if __name__=='__main__':
    pasta=Path(sys.argv[1])
    pasta.mkdir(exist_ok=False)
    f.png(pasta/'tracos.png',np.vstack([np.hstack([frame(r,i) for i in range(6)]) for r in range(6)]))
