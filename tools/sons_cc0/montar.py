"""Monta 24 opcoes (8 grupos x 3) so com fontes CC0. uso: montar.py raiz_fontes pasta_saida"""
import sys,subprocess,os,json,wave
import numpy as np
from scipy.signal import butter,sosfiltfilt,resample_poly
from fractions import Fraction
R,OUT=sys.argv[1:3]; SR=44100
C=R+"/cdogs-sdl-data/usr/share/games/cdogs-sdl/sounds/"; K=R+"/fastmotion-sfx-0.7.0/package/sounds/"; S=R+"/sonic-pi-samples/usr/share/sonic-pi/samples/"
usado={}; atual=[None]; cache={}
def ld(p):
    usado.setdefault(atual[0],set()).add(p.replace(R+"/",""))
    if p not in cache:
        b=subprocess.run(["ffmpeg","-v","error","-i",p,"-ac","1","-ar",str(SR),"-f","f32le","-"],capture_output=True,check=True).stdout
        x=np.frombuffer(b,np.float32).astype(float); th=np.abs(x).max()*0.02
        i=np.nonzero(np.abs(x)>th)[0]; cache[p]=x[max(0,i[0]-40):i[-1]+400]
    return cache[p].copy()
c=lambda n:ld(C+n); k=lambda n:ld(K+n+".flac"); s=lambda n:ld(S+n+".flac")
def n(x,a=1.): return x*a/(np.abs(x).max()+1e-9)
def v(x,r):  # r>1 mais agudo e curto
    f=Fraction(1/r).limit_denominator(60); return resample_poly(x,f.numerator,f.denominator)
def lp(x,f): return sosfiltfilt(butter(2,f,'low',fs=SR,output='sos'),x)
def hp(x,f): return sosfiltfilt(butter(2,f,'high',fs=SR,output='sos'),x)
def fade(x,a=.004,b=.04):
    x=x.copy(); i=min(int(a*SR),len(x)//2); j=min(int(b*SR),len(x)//2); x[:i]*=np.linspace(0,1,i); x[-j:]*=np.linspace(1,0,j)**1.5; return x
def cut(x,t,b=.06): return fade(x[:int(t*SR)],.003,b)
def mix(*p):  # (som, atraso s)
    L=max(len(x)+int(t*SR) for x,t in p); y=np.zeros(L)
    for x,t in p: i=int(t*SR); y[i:i+len(x)]+=x
    return y
def st(x,f):  # estica no tempo sem mudar o tom (overlap-add com busca de fase)
    W=1764;H=W//2;w=np.hanning(W);y=np.zeros(int(len(x)*f)+2*W);x=np.pad(x,(0,2*W));pos=0;prev=None
    while pos+W<len(y):
        a=int(pos/f)
        if a+W+441>=len(x): break
        if prev is not None and a>441:
            alvo=x[prev+H:prev+H+H]; q=[np.dot(alvo,x[a+d:a+d+H]) for d in range(-441,441,9)]; a+=int(np.argmax(q))*9-441
        y[pos:pos+W]+=x[a:a+W]*w; prev=a; pos+=H
    return y[:pos]
rng=np.random.default_rng(7)
def jato(d,f0,f1):  # jato de agua sintetico: ruido filtrado, so feito aqui
    m=int(d*SR); x=rng.standard_normal(m); a=lp(hp(x,f0),f1); e=np.minimum(1,np.arange(m)/(.02*SR))*np.linspace(1,0,m)**.8
    return n(a*e*(1+.35*np.sin(2*np.pi*23*np.arange(m)/SR)))
G=[]
def op(grupo,desc,teto,f):
    atual[0]=len(G)+1; vs=[n(hp(lp(fade(x),teto),50)) for x in f()]
    G.append(dict(n=atual[0],grupo=grupo,desc=desc,v=vs))
Z=lambda t,i:c(f"chars/{t}/zombie/{i}.ogg")
op("Zumbis","fofos, mais agudos",6000,lambda:[v(Z("alert",0),1.45),v(Z("alert",2),1.4),v(Z("die",0),1.5),v(Z("die",3),1.35)])
op("Zumbis","moles e sonolentos",3800,lambda:[st(v(Z("alert",1),1.15),1.25),st(v(Z("alert",3),1.1),1.25),v(Z("die",1),1.1),st(v(Z("die",4),1.12),1.2)])
op("Zumbis","bobalhões, com arroto e bolha",4500,lambda:[mix((n(v(s("misc_burp"),1.25)),0)),mix((n(v(Z("alert",4),1.25)),0),(n(k("pops/pop-large-bubble"),.6),.35)),mix((n(v(c("monster-2.ogg"),1.3)),0),(n(k("pops/pop-medium-bubble"),.5),.25)),mix((n(v(Z("die",2),1.2)),0),(n(v(s("misc_burp"),1.5),.6),.3))])
A=lambda t,i:c(f"chars/{t}/alien/{i}.ogg")
asa=lambda:mix(*[(lp(n(v(k("foley/foley-fabric-touch"),.9),.7-.1*i),1800),.11*i) for i in range(3)])
op("Morcegoma","criaturinha com bater de asas",6000,lambda:[mix((n(v(A("alert",0),1.4)),0),(asa(),.12)),mix((n(v(A("alert",1),1.5)),0),(asa(),.12)),mix((asa(),0),(n(v(A("die",2),1.5)),.25))])
op("Morcegoma","elástico de borracha",4500,lambda:[mix((n(k("bounce-spin-zoom/move-spring")),0),(n(v(c("chars/die/dog/1.ogg"),1.6),.5),.05)),mix((n(k("shape-changes/transform-stretch")),0),(n(c("bounce.wav"),.6),.3)),mix((n(k("bounce-spin-zoom/move-bounce")),0),(n(v(A("alert",0),1.2),.6),.1))])
op("Morcegoma","grasnado miúdo",5000,lambda:[mix((cut(v(s("misc_crow"),1.5),.45),0),(asa()*.6,.2)),mix((asa()*.8,0),(cut(v(s("misc_crow"),1.75),.35),.2)),v(A("die",1),1.6)])
D=lambda i:c(f"chars/alert/dog/{i}.ogg")
def uivo(r,f):
    x=st(v(c("chars/die/dog/1.ogg"),r),f); return fade(lp(x,2600),.12,.45)
op("Maria Flor","latido de cão pequeno",6500,lambda:[v(D(0),1.3),v(D(1),1.3),mix((n(v(D(2),1.35)),0),(n(v(D(3),1.35)),.22)),fade(v(c("chars/die/dog/1.ogg"),1.1),.02,.1)])
op("Maria Flor","filhotinha, mais aguda",6000,lambda:[v(D(2),1.65),mix((n(v(D(2),1.65)),0),(n(v(D(3),1.75)),.17),(n(v(D(2),1.6)),.34)),v(D(1),1.6),v(c("chars/die/dog/0.ogg"),1.5)])
op("Maria Flor","latido suave e uivo",4000,lambda:[lp(v(D(3),1.15),3000),uivo(.62,2.2),uivo(.75,2.6)])
H=lambda:c("hahaha.ogg")
op("Vilões","gargalhada grave",3500,lambda:[v(H(),.82),mix((n(v(H(),.72)),0),(n(v(H(),.88),.3),.03)),st(v(Z("alert",3),.72),1.1)])
op("Vilões","risada fina e travessa",5000,lambda:[v(H(),1.3),mix((n(v(H(),1.45)),0),(n(k("pops/pop-small-bubble"),.5),.55)),v(H(),1.15)])
op("Vilões","resmungo gordo",3000,lambda:[v(c("monster-2.ogg"),.75),v(s("misc_burp"),.75),mix((n(v(Z("alert",0),.75)),0),(n(v(s("misc_burp"),.85),.5),.5)),v(Z("die",4),.7)])
I=lambda x:k("impacts/impact-"+x)
op("Socos","almofada, bem fofo",2200,lambda:[mix((cut(n(I("medium-soft")),.25),0),(cut(n(k("foley/foley-fabric-touch"),.4),.12),0)),cut(v(I("medium-soft"),1.15),.22),mix((cut(n(I("light-soft")),.2),0),(cut(n(s("drum_bass_soft"),.6),.16),0)),mix((cut(n(I("deep-soft")),.35),0),(cut(n(I("medium-soft"),.6),.2),0))])
op("Socos","fliperama, mais peso",3200,lambda:[mix((cut(n(s("bd_fat")),.2),0),(cut(n(I("light-firm"),.5),.12),0)),mix((cut(n(s("bd_haus")),.2),0),(cut(n(I("medium-soft"),.6),.15),0)),mix((cut(n(s("drum_tom_lo_soft")),.25),0),(cut(n(I("light-firm"),.5),.12),.004)),mix((cut(n(I("heavy-soft")),.4),0),(cut(n(s("bd_boom"),.7),.35),0))])
op("Socos","tapa seco e curto",3000,lambda:[cut(s("perc_impact1"),.22),cut(v(s("perc_impact2"),1.1),.2),mix((cut(n(s("tabla_ghe1")),.16),0),(cut(n(I("light-soft"),.7),.14),0)),mix((cut(n(s("perc_impact1")),.3),0),(cut(n(I("deep-soft"),.8),.3),0))])
sw=lambda x,a=.5:(n(k(x),a),0)
op("Bastão de lápis","vento e madeira",4000,lambda:[mix(sw("swishes-and-zips/swish-soft"),(cut(n(s("elec_wood")),.12),.12)),mix(sw("swishes-and-zips/swish-medium"),(cut(n(v(s("elec_wood"),.85)),.14),.13)),mix(sw("whooshes/whoosh-fast-soft"),(cut(n(v(s("elec_wood"),.7)),.18),.16))])
op("Bastão de lápis","bambu oco",3500,lambda:[mix(sw("swishes-and-zips/swish-soft",.4),(cut(n(s("tabla_ghe4")),.18),.11)),mix(sw("swishes-and-zips/swish-soft",.4),(cut(n(s("tabla_tas1")),.15),.11)),mix(sw("whooshes/whoosh-fast-medium",.4),(cut(n(s("drum_tom_mid_soft")),.22),.15),(cut(n(s("elec_wood"),.5),.1),.15))])
op("Bastão de lápis","giro longo com batida",3200,lambda:[mix((n(k("swishes-and-zips/swish-soft"),.45),0),(n(k("swishes-and-zips/swish-soft"),.55),.13),(n(k("swishes-and-zips/swish-medium"),.6),.26),(cut(n(I("medium-soft")),.22),.38)),mix((n(k("whooshes/whoosh-medium-soft"),.6),0),(cut(n(v(s("elec_wood"),.75)),.16),.3),(cut(n(I("deep-soft"),.7),.3),.3)),mix((n(k("bounce-spin-zoom/move-spin"),.7),0),(cut(n(I("light-soft")),.2),.4))])
sp=lambda r=1.,a=.7:n(v(k("everyday-props/props-splash"),r),a)
op("Pistola de água","jatinho e respingo",5000,lambda:[mix((jato(.18,500,3500),0),(cut(sp(1.3),.3),.13)),mix((jato(.14,600,3800),0),(cut(sp(1.5,.6),.25),.1)),mix((jato(.32,450,3200),0),(cut(sp(1.1),.4),.24))])
op("Pistola de água","bolhas e gotas",4500,lambda:[mix((jato(.1,500,2500)*.5,0),(n(k("pops/pop-small-bubble")),.05),(n(k("everyday-props/props-drip"),.6),.14)),mix((n(k("pops/pop-medium-bubble")),0),(n(k("everyday-props/props-drip"),.6),.12)),mix((jato(.12,500,2500)*.5,0),(n(k("pops/pop-large-bubble")),.06),(cut(sp(1.4,.4),.3),.12))])
op("Pistola de água","jato forte com splash",4000,lambda:[mix((jato(.4,300,2600),0),(sp(.9,.9),.3)),mix((jato(.25,300,2400),0),(sp(1.,.9),.18)),mix((jato(.7,250,2400),0),(sp(.75,1.),.5),(cut(n(k("booms-and-bass/boom-hit-soft"),.6),.5),.5))])
op("Especial","brilho quente e boom",5000,lambda:[mix((n(k("risers-and-fallers/riser-1s-soft"),.6),0),(n(k("booms-and-bass/boom-hit-soft")),1.),(n(k("shimmers/shimmer-medium-soft"),.45),1.)),mix((n(k("reverse-whooshes/reverse-whoosh-medium-soft"),.6),0),(n(k("booms-and-bass/boom-hit-medium")),.6),(n(k("shimmers/shimmer-short-soft"),.4),.6))])
op("Especial","vento grande e trovão macio",3500,lambda:[mix((cut(n(s("ambi_swoosh"),.8),1.4,.3),0),(cut(n(s("misc_cineboom")),2.,.8),.8)),mix((cut(n(s("ambi_dark_woosh"),.8),1.2,.3),0),(cut(n(k("booms-and-bass/boom-drop-soft")),1.5,.5),.7))])
op("Especial","coro mágico",4500,lambda:[mix((cut(n(s("ambi_choir"),.8),1.5,.5),0),(n(k("booms-and-bass/boom-hit-soft")),.7),(n(k("shimmers/shimmer-short-sparkle"),.3),.7)),mix((cut(n(v(s("ambi_choir"),1.25),.8),1.3,.5),0),(n(k("booms-and-bass/bass-808-short")),.6),(n(k("shimmers/shimmer-medium-soft"),.4),.6))])
# volume: mesmo nivel percebido aproximado (RMS ponderado nos 50 ms mais fortes), pico max -6 dBFS
def rmsmax(x):
    y=hp(x,200)*.8+x*.2; w=int(.05*SR); p=np.convolve(y**2,np.ones(w)/w,'same'); return np.sqrt(p.max())
os.makedirs(OUT,exist_ok=True); man=[]
def wr(p,x):
    with wave.open(p,"wb") as f: f.setparams((1,2,SR,0,"NONE","")); f.writeframes((np.clip(x,-1,1)*32767).astype("<i2").tobytes())
tl=[];t=0;segs=[]
for g in G:
    y=np.zeros(int(.5*SR))
    for j,x in enumerate(g["v"]):
        x=x*min(.13/rmsmax(x),.5/np.abs(x).max()); wr(f"{OUT}/{g['n']:02d}_{j+1}.wav",x)
        X=np.abs(np.fft.rfft(x))**2; f=np.fft.rfftfreq(len(x),1/SR)
        g.setdefault("m",[]).append([round(len(x)/SR,2),round(20*np.log10(np.abs(x).max()),1),round(20*np.log10(rmsmax(x)),1),int((X*f).sum()/X.sum()),round(100*X[f>4000].sum()/X.sum(),1)])
        y=np.concatenate([y,x,np.zeros(int(.35*SR))])
    y=np.concatenate([y,np.zeros(int(.4*SR))]); tl.append([g["n"],g["grupo"],g["desc"],t,len(y)/SR]); t+=len(y)/SR; segs.append(y)
    print(g["n"],g["grupo"],g["desc"],g["m"]); del g["v"]
wr(OUT+"/_tudo.wav",np.concatenate(segs)); json.dump(dict(tl=tl,fontes={a:sorted(b) for a,b in usado.items()}),open(OUT+"/_info.json","w"),indent=1,ensure_ascii=False); print("total",round(t,1))
