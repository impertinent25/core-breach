"""Recortar reações originais. Argumentos: pasta dos dois bancos e pasta das prévias."""
import sys, wave, subprocess
from pathlib import Path
import numpy as np
src, demo = map(Path,sys.argv[1:3])
out = Path(__file__).resolve().parents[2]/"assets"/"som_v005"
sr = 48000
def save(p,x):
    if p.exists(): raise FileExistsError(p)
    with wave.open(str(p),"wb") as w:
        w.setparams((1,2,sr,0,"NONE","not compressed"))
        w.writeframes((x*32767).round().astype("<i2").tobytes())
preview=[]
for name,slots in [
    ("isis",[(.075,.55),(2.04,2.53),(4.02,4.19),(6.04,6.79),(8.03,8.81)]),
    ("flor",[(0,.70),(2.04,2.63),(4.05,4.34),(6.11,6.77),(8.04,8.99)])]:
    with wave.open(str(next((src/name).glob("*.wav")))) as w:
        assert w.getframerate()==sr and w.getnchannels()==2
        bank=np.frombuffer(w.readframes(w.getnframes()),"<i2").astype(float).reshape(-1,2).mean(1)/32768
    for i,(a,b) in enumerate(slots):
        x=bank[round(a*sr):round(b*sr)].copy()
        if name=="isis" and i==2:
            x=np.r_[x,np.interp(np.arange(0,len(x),.82),np.arange(len(x)),x)*.73]
        x-=x.mean()
        x*=min(.72/np.max(np.abs(x)),.15/np.mean(x*x)**.5)
        x[:72]*=np.linspace(0,1,72)
        x[-960:]*=np.linspace(1,0,960)
        save(out/f"{name}_{i}.wav",x)
        print(name,i,len(x)/sr,round(20*np.log10(abs(x).max()),1))
        preview.extend((x,np.zeros(round(sr*.29))))
    preview.append(np.zeros(round(sr*.71)))
save(demo/"Vozes.wav",np.concatenate(preview[:-1]))
subprocess.run(["ffmpeg","-v","error","-n","-i",str(demo/"Vozes.wav"),"-codec:a","libmp3lame","-q:a","2",str(demo/"Vozes.mp3")],check=True)
