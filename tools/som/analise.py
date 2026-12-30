"""Análise de ataques e emendas sem mexer nos originais."""
import numpy as np,sys,wave
from pathlib import Path
base=Path(sys.argv[1])
def read(name):
    with wave.open(str(next((base/"originais"/name).glob("*.wav")))) as w:
        assert (w.getsampwidth(),w.getframerate(),w.getnchannels())==(2,48000,2)
        return np.frombuffer(w.readframes(w.getnframes()),"<i2").astype("f").reshape(-1,2)/32768
def db(a):return 20*np.log10(np.maximum(a,1e-7))
def scan(key):
    a=read(key)
    y=a.mean(1)
    print(key,len(y)/48000,np.round(db(np.abs(a).max()),1),np.round(db(np.mean(a*a)**.5),1))
    env=db(np.mean(y[:len(y)//480*480].reshape(-1,480)**2,1)**.5)
    if key in ("brinquedos","estrelas","vitoria"):
        for level in [-40,-54]:
            groups=np.split(np.where(env>level)[0],np.where(np.diff(np.where(env>level)[0])>7)[0]+1)
            print(level,' '.join('%0.2f-%0.2f'%(g[0]/100,g[-1]/100) for g in groups if len(g)))
        return
    # Comparar espectro em torno de possíveis pontos de repetição em janelas de 2 s.
    x=y[::4]
    frames=np.lib.stride_tricks.sliding_window_view(x,960)[::120]
    fft=np.abs(np.fft.rfft(frames*np.hanning(960),axis=1))
    edges=np.unique(np.geomspace(3,480,44).round().astype(int))
    feat=np.log1p(np.add.reduceat(fft,edges[:-1],axis=1))
    feat=(feat-feat.mean(0))/np.maximum(feat.std(0),.03)
    for start in [10,180,460]:
        n=160
        ref=feat[start:start+n]
        windows=np.lib.stride_tricks.sliding_window_view(feat,n,axis=0).transpose(0,2,1)
        scores=(windows**2).mean((1,2))-2*np.einsum('ijk,jk->i',windows,ref)/(n*ref.shape[1])+np.mean(ref**2)
        scores[:int(len(scores)*.6)]=1e6
        vals=[]
        for _ in range(3):
            ii=scores.argmin()
            vals.append('%0.2f -> %0.2f [%.2f]'%((start+60)/100,(ii+60)/100,scores[ii]))
            scores[ii-80:ii+80]=1e6
        print(*vals)
if __name__=="__main__":
    for p in sorted((base/"originais").iterdir()):scan(p.name)
