"""Processar as tomadas Sound locais de Maria Flor. Uso: python mix.py PASTA_DOS_ORIGINAIS
A pasta fornecida contém originais/<tomada>/*.wav. As cópias de trabalho vão para edicao.
"""
from analise import *
import subprocess
out=Path(__file__).resolve().parents[2]/"assets"/"som_v005"
out.mkdir(exist_ok=True,parents=True)
sr=48000
def write(p,a,rate=sr):
    if p.exists(): raise FileExistsError(p)
    with wave.open(str(p),"wb") as w:
        w.setnchannels(a.shape[1]);w.setframerate(rate);w.setsampwidth(2)
        w.writeframes(np.round(a*32767).clip(-32767,32767).astype("<i2").tobytes())
def gain(a,target=-18,peak=.75):
    a=a-a.mean(0)
    rms=np.sqrt(np.mean(a*a))
    x=a*(10**(target/20)/rms)
    if np.max(np.abs(x))>peak:
        # Joelho suave só no topo.
        x=np.sign(x)*np.where(abs(x)<peak*.72,abs(x),peak*(.72+.28*np.tanh((abs(x)/peak-.72)/.28)))
    return x
def master(k,x):
    p=base/"edicao"/(k+".wav")
    print(k,len(x)/sr,round(float(db(np.abs(x).max())),1),round(float(db(np.sqrt((x*x).mean()))),1),flush=True)
    write(p,x)
    subprocess.run(["ffmpeg","-v","error","-n","-i",str(p),"-c:a","libvorbis","-q:a","5",str((out.parents[2]/"provas_v005"/"Chefe.ogg") if k=="chefe" else out/(k+".ogg"))],check=True)
def splice(a,period,seconds=.22):
    n=round(period*sr)
    edge=round(seconds*sr)
    x=a[:n].copy()
    blend=(.5-.5*np.cos(np.linspace(0,np.pi,edge)))[:,None]
    x[:edge]=a[n:n+edge]*(1-blend)+x[:edge]*blend
    return x
def songs():
    for name,period in [("menu",40),("parque",45),("calda",42.85714),("espelhos",40),("achados",35.24),("trem",34.285714),("torre",43.63636),("chefe",40)]:
        raw=read(name)
        a=gain(splice(raw,period,.28 if name!="achados" else .83),-19.5 if name in ["achados","menu"] else -17.5)
        master(name,a)
        if name=="chefe":
            # Três camadas complementares, mesmo relógio. Corpo, ataque rítmico e brilho.
            # A soma recupera o arranjo completo sem duplicar a faixa nem empilhar músicas.
            low=np.zeros_like(a)
            for ch in range(2):
                f=np.fft.rfftfreq(len(a),1/sr)
                low[:,ch]=np.fft.irfft(np.fft.rfft(a[:,ch])/(1+(f/1550)**4))
            treble=(a-low)*.72
            rhythm=(low*.26+treble*.23)
            master("chefe_base",a-rhythm-treble)
            master("chefe_ritmo",rhythm)
            master("chefe_brilho",treble)
    win=gain(read("vitoria")[round(.08*sr):round(4.85*sr)],-18)
    win[-4800:]*=np.linspace(1,0,4800)[:,None]
    master("vitoria",win)
def clips():
    b=read("brinquedos").mean(1);e=read("estrelas").mean(1)
    def cut(a,start,end,speed=1):
        x=a[round(start*sr):round(end*sr)].copy()
        x=np.interp(np.arange(0,len(x),speed),np.arange(len(x)),x)
        x[:48]*=np.linspace(0,1,48)
        n=min(1800,len(x)//4)
        x[-n:]*=np.linspace(1,0,n)
        return x
    def mix(*layers):
        out=np.zeros(max(round(delay*sr)+len(x) for delay,x in layers))
        for delay,x in layers:
            start=round(delay*sr);out[start:start+len(x)]+=x
        return out
    def fx(name,x,peak=.7):
        x=gain(x[:,None],-13,peak)
        assert abs(x).max()>.15
        write(out/(name+".wav"),x)
        print(name,round(len(x)/sr,3),round(float(db(abs(x).max())),2))
    pop=cut(b,3.98,4.24)
    heavy=cut(b,5.985,6.44)
    ding=cut(b,7.99,8.74)
    flick=cut(b,11.992,12.17)
    twinkle=cut(e,5.99,6.89)
    magic=cut(e,8.00,9.51)
    fx("pulo",cut(b,.075,.754,1.42),.51)
    fx("pouso",mix((0,flick*.56),(.01,cut(b,9.992,10.19,.69))),.4)
    fx("vento",cut(b,2.068,2.33),.49)
    fx("vento_forte",cut(b,2.068,2.33,.68))
    fx("soco",mix((0,pop),(.018,heavy*.34)))
    fx("batida",mix((0,cut(b,5.985,6.36,1.38)),(.016,flick*.56)))
    fx("marreta",mix((0,heavy),(.02,cut(b,7.99,8.52,.71)*2)))
    fx("final",mix((0,cut(b,5.985,6.46,.78)),(.048,cut(b,3.99,4.19,.82)),(.01,flick)))
    fx("escudo",mix((0,ding*5),(.02,cut(e,2.41,2.76,.86)*.46)))
    fx("menu",cut(e,0,.16),.46)
    fx("pega",cut(e,1.985,2.76,1.27),.53)
    fx("moeda",cut(e,2.42,2.76,1.17),.45)
    fx("estrela",twinkle,.62)
    fx("magia",cut(e,8.00,8.72,1.51),.6)
    fx("magia_forte",mix((0,magic),(.69,twinkle*.45)))
    fx("energia",mix((0,cut(e,13,14.42,1.3)),(.23,twinkle*.38)),.6)
    fx("bolha",cut(e,8.975,9.435),.5)
    fx("cura",cut(e,12.992,14.5),.54)
    fx("fruta",cut(e,2.247,2.4,.87),.53)
    fx("mordida",mix((0,flick),(.03,pop*.65)))
if __name__=="__main__":
    clips()
    songs()
