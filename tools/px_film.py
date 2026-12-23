"""Monta a cena dos bastidores em movimento. Uso: python3 px_backstage.py && python3 px_film.py"""
import pickle, subprocess
from px_test import *
import px_test
from px_backstage import *
gd.mat=px_test.flat; pixfin.finish.__globals__  # noqa
D=pickle.load(open("/tmp/bk.pkl","rb"))
FPS,DUR=20,9.0
def sheets():
    S={}
    for n,fn,use in(("isis",gd.isis_anims,("walk","jab","kick","slam","idle")),("flor",gd.flor_anims,("walk","bite","idle")),("bocejo",gd.zombie_anims,("walk","windup","hurt","fly","cured")),("rodinha",lambda:gd.zombie_anims(run=True),("walk","windup","hurt","fly","cured"))):
        A=fn(); im=np.array(doll(n,[A[k][2] for k in use])); w,h,ox,oy=[v//2 for v in gd.DOLLS[n][2:6]]
        S[n]={k:(A[k][0],A[k][1],[im[r*h:(r+1)*h,i*w:(i+1)*w] for i in range(len(A[k][2]))]) for r,k in enumerate(use)}; S[n]["o"]=(ox,oy,w)
    return S
S=sheets()
def spr(a,n,k,t,x,y,f=1,z=0):
    fps,loop,fr=S[n][k]; i=int(max(t,0)*fps); i=i%len(fr) if loop else min(i,len(fr)-1); ox,oy,w=S[n]["o"]; im=fr[i]
    if f<0: im=im[:,::-1]; ox=w-ox
    disc(a,x,y,11,"#06051a",3); put(a,im,x-ox,y-oy-z)
rnd=np.random.default_rng(9)
def backdrop(t):
    h,w=HH,W2; yy,xx=np.mgrid[0:h,0:w]; B=bay(h,w); v=(yy-18)/92*4.4+np.sin(xx*.05+t*1.4)*.35+np.sin(xx*.021-t*.9+yy*.05)*.5
    P=np.array([hexrgb(c) for c in("#07051a","#120728","#2a0a3c","#54104c","#8c1c48","#c43c30")]); return P[np.clip(np.floor(v+B),0,5).astype(int)].astype(np.uint8)
def dim(im,k):
    o=im.copy(); o[...,:3]=(o[...,:3]*np.array(k)).astype(np.uint8); return o
D["deep"]=dim(D["deep"],(1,1,1)); G1=[dim(g,(.62,.55,.62)) for g in D["g1"]]; G2=[dim(g,(.72,.66,.8)) for g in D["g2"]]; G3=[dim(g,(.85,.8,.85)) for g in D["g3"]]
HR=[dim(g,(.86,.84,.92)) for g in D["h"]]
def goo(a,w,cam,t):
    L=goo_top(w,t,5,21); yy,xx=np.mgrid[0:70,0:W2]; l=L[(xx+cam)%w]; m=(yy<l)&(yy>17); 
    ll=np.stack([np.roll(l,q,1) for q in(-1,1)]); up=(yy<l+1.2)&(yy>=17)|((yy<ll.max(0))&(yy>17)); a[:70][up]=(38,4,52)
    d=l-yy; B=bay(70,W2); tone=np.where(d<2.2,1,np.where((d>3)&(d+B*2<6)&((xx+cam)%7<3),3,2)); tone=np.where((yy<19)|((yy<24)&(B>.5)),1,tone); rt=np.roll(l,-3,1)<yy; tone=np.where(rt&(d>0)&(tone==2),1,tone); a[:70][m]=np.array(CAL)[tone[m]]
def fall(a,x,y0,y1,w,t):
    """Jorro de calda de um cano estourado."""
    r=np.random.default_rng(int(x)); 
    for y in range(int(y0),int(y1)):
        k=(y-y0)/(y1-y0); ww=w*(.8+.25*k)+sin(y*.3-t*14)*.8
        for q in range(int(-ww/2)-1,int(ww/2)+2):
            X=int(x0_(x,k)+q)
            if not 0<=X<W2: continue
            e=abs(q)>=ww/2; s=(q*5+int(y-t*110))%17
            a[y,X]=(38,4,52) if e else CAL[1 if q>ww*.25 else (3 if s<3 else 2)]
def x0_(x,k): return x+5*(k**.5)
def puddle(a,x,y,r,t,seed):
    if x<-60 or x>W2+60: return
    disc(a,x,y,r+1.5,"#260434",r*.27+1.5); disc(a,x,y,r,"#c01c78",r*.27); disc(a,x-1,y+.8,r-2,"#ff54a0",r*.27-1.4)
    q=np.random.default_rng(seed)
    for i in range(5):
        ph=(t*q.uniform(.4,.8)+q.random())%1; bx=x+q.uniform(-.7,.7)*r; by=y+q.uniform(-.1,.12)*r
        if ph<.75: R=1+ph*4; disc(a,bx,by-R*.6,R+1,"#8c1060"); disc(a,bx,by-R*.6,R,"#ff84bc"); disc(a,bx-R*.35,by-R,max(R*.3,.6),"#fff0f8")
        elif ph<.9:
            for s in(-1,1): disc(a,bx+s*4*(ph-.7)*8,by-5-(ph-.75)*20,.8,"#ffc0dc")
def star(a,x,y,r,rot):
    c=Image.new("L",(W2,HH)); from PIL import ImageDraw
    for col,k in(("#c0284c",1.25),("#ffc02c",1),("#ffffff",.55)):
        i=Image.new("L",(W2,HH)); ImageDraw.Draw(i).polygon([(x+cos(rot+j*pi/8)*(r*k if j%2==0 else r*k*.38),y+sin(rot+j*pi/8)*(r*k if j%2==0 else r*k*.38)) for j in range(16)],fill=255); a[np.array(i)>0]=hexrgb(col)
STEAM=[(118,96,0),(352,84,1.7),(300,30,3.1)]
def steam(a,x,y,t,ph,dx):
    u=(t+ph)%3.2
    if u>1.7: return
    for i in range(14):
        k=u*1.5-i*.085
        if 0<k<1:
            r=2+k*8; B=bay(HH,W2); yy,xx=np.ogrid[0:HH,0:W2]; X,Y=x+dx*k*34+sin(i*2.3)*4*k,y-k*20; m=(np.hypot(xx-X,yy-Y)<r)&(B>k*.95); a[m]=hexrgb("#e8dcff" if i%2 else "#a898e0")
JAB,KICK,SL=.18,.18,.36
def isis(t):
    # caminhada, combo, caminhada, combo
    for t0,x0,xe,hit in((0,56,158,2.1),(3.3,166,262,5.3),(6.6,270,330,99)):
        if t<t0: break
        cur=(t0,x0,xe,hit)
    t0,x0,xe,hit=cur; u=t-hit
    if u<0: return "walk",t-t0,x0+(xe-x0)*min((t-t0)/(min(hit,DUR+.6)-t0),1)
    if u<JAB: return "jab",u,xe+u*12
    if u<JAB+KICK: return "kick",u-JAB,xe+3
    return "slam" if u<.95 else "idle",u-JAB-KICK if u<.95 else u,xe+3+min((u-.36)*26,8)
def zed(a,cam,n,t,hx,hy,hit,sp):
    """Zumbi chega pela direita, apanha, voa e volta ao normal."""
    u=t-hit
    if u<-.35: spr(a,n,"walk",t,hx-cam+max(0,-.35-u)*sp,hy,-1)
    elif u<.06: spr(a,n,"windup",t,hx-cam,hy,-1)
    elif u<.50: spr(a,n,"hurt",(u-.06)%.2,hx-cam+u*10,hy,-1)
    else:
        v=u-.50; x=hx+5+min(v,.62)*105
        if v<.62: spr(a,n,"fly",v,x-cam,hy,-1,z=max(0,150*v-242*v*v))
        elif v<2.2: spr(a,n,"cured",v,x-cam,hy,-1)
def frame(t):
    pan=min(max(isis(t)[2]-130,0),PAN); cam=int(round(pan)); a=backdrop(t)
    hit=[(2.1,158,142),(5.3,262,150)]; sh=0
    for h,_,_ in hit:
        if 0<=t-h-.54<.2: sh=int(rnd.integers(-2,3))
    put(a,D["deep"],-cam*.25,0)
    g=lambda fr,s,ph=0:fr[int((t*s+ph))%len(fr)]
    put(a,g(G1,9),18-cam*.5,-2); put(a,g(G2[::-1],12.8,3),123-cam*.5,34); put(a,g(G3,18,2),196-cam*.5,12); put(a,g(G1[::-1],9,5),272-cam*.5,8); put(a,g(G2,12.8,1),228-cam*.5,64); put(a,g(G3[::-1],18),-14-cam*.5,60)
    # corrente dos cavalinhos
    for x in range(-12,W2+12,6):
        X=x-int(t*34+cam*.75)%6; Y=48+int(2*sin((X+cam*.75+t*34)*.04)); a[Y:Y+3,max(X,0):max(X+4,0)]=hexrgb("#141030"); a[Y,max(X,0):max(X+3,0)]=hexrgb("#a88040")
    for i in range(7):
        X=(i*88-t*34-cam*.75)%616-90; im=HR[i%4]; Y=50+7*sin(t*3.2+i*1.9)+(4*sin(t*23) if i%4==1 else 0)
        put(a,im,X,Y); 
    put(a,D["wall"],-cam+sh,0)
    for (lx,ly,ph) in((236,48,0),(350,63,2),(226,33,4)): pass
    fall(a,206-cam,58,118,9,t)                                    # cano estourado
    fall(a,418-cam,30,124,7,t+1)
    a[FL:]=D["floor"][:,cam:cam+W2,:3]
    fall(a,206-cam,112,121,9,t); puddle(a,212-cam,122,19,t,1); fall(a,418-cam,112,126,7,t+1); puddle(a,423-cam,127,17,t,2); puddle(a,96-cam,168,24,t,3); puddle(a,330-cam,171,28,t,4)
    goo(a,W2+PAN+60,cam,t)
    q=np.random.default_rng(12)
    for i in range(16):                                           # pingos do teto
        x=q.uniform(0,W2+PAN); p=(t*q.uniform(.35,.6)+q.random())%1; y1=q.uniform(118,176)
        if p<.55: y=26+(p/.55)**2*(y1-26); disc(a,x-cam,y,1.8,"#5c0848",2.6); disc(a,x-cam,y,1,"#ff54a0",1.8)
        elif p<.65: disc(a,x-cam,y1,(p-.5)*40,"#ff54a0",1.2)
    for x,y,ph in STEAM: steam(a,x-cam,y,t,ph,1 if x<300 else -1)
    for i in range(3):                                            # faíscas onde os dentes se encontram
        u=(t*.9+i*.37)%1; bx,by=[(128,52),(202,60),(276,70)][i]
        for k in range(9):
            w=q.uniform(-1,1); X=bx-cam*.5+w*30*u; Y=by-14*u*q.uniform(.3,1)+46*u*u
            if u<.7 and 0<=X<W2 and 0<=Y<HH: a[int(Y),int(X)]=hexrgb("#fff098" if u<.3 else "#ff8428")
    k,at,x=isis(t); L=[(142,lambda:zed(a,cam,"bocejo",t,182,142,2.1,42)),(152,lambda:zed(a,cam,"rodinha",t,287,152,5.3,95)),(147,lambda:spr(a,"isis",k,at,x-cam,147))]
    fx=x-34-(0 if k=="walk" else 0); L.append((157,lambda:spr(a,"flor","walk" if k=="walk" else "idle",t,fx-cam,157)))
    if t>6.2: L.append((134,lambda:spr(a,"bocejo","walk",t,395-(t-6.2)*22-cam,134,-1)))
    if t>7: L.append((166,lambda:spr(a,"rodinha","walk",t,440-(t-7)*50-cam,166,-1)))
    for _,f in sorted(L,key=lambda e:e[0]): f()
    for h,hx,_ in hit:
        for d,r in((.06,7),(.25,8),(.50,15)):
            u=t-h-d
            if 0<=u<.12: star(a,hx+30-cam,122+(6 if r>10 else 0),r+u*50,u*4)
        u=t-h-.5
        if 0<=u<.6:
            s=np.random.default_rng(int(h*10))
            for i in range(22):
                X=hx+30-cam+s.uniform(-70,70)*u; Y=124-s.uniform(10,80)*u+130*u*u
                if 0<=X<W2-1 and 0<=Y<HH-1: a[int(Y):int(Y)+2,int(X):int(X)+2]=hexrgb(("#ffd040","#e02048","#ffffff","#90e060")[i%4])
    # primeiro plano: canos escuros e correntes passando rápido
    for i,X in enumerate((40,330,560)):
        X=int(X-cam*1.7)
        if -20<X<W2:                                              # canos quebrados; nunca descem até os personagens
            e=(74,92,60)[i]
            for q in range(-1,14):
                if 0<=X+q<W2: z=e+(q*7%5)*2; a[:z,X+q]=(30,22,62) if q in(3,4) else (8,5,22); a[z-1:z+1,X+q]=(74,54,120)
            for y in range(14,e-8,30): a[y:y+7,max(X-3,0):max(X+16,0)]=(8,5,22); a[y+1,max(X-2,0):max(X+15,0)]=(44,34,84)
    return a
if __name__=="__main__":
    p=subprocess.Popen(["ffmpeg","-y","-loglevel","error","-f","rawvideo","-pix_fmt","rgb24","-s","320x180","-r",str(FPS),"-i","-","-vf","scale=1280:720:flags=neighbor","-c:v","libx264","-crf","14","-pix_fmt","yuv420p","-movflags","+faststart","/tmp/cena.mp4"],stdin=subprocess.PIPE)
    n=int(FPS*DUR); keep=[]
    for i in range(n):
        f=frame(i/FPS); p.stdin.write(f.tobytes())
        if i in(12,44,53,62,84,107,118,150,172): keep.append(f)
    p.stdin.close(); p.wait()
    import numpy as np
    s=np.vstack([np.hstack(keep[j:j+3]) for j in(0,3,6)]); Image.fromarray(s).resize((1920,1080),0).save("/tmp/f.png"); Image.fromarray(keep[2]).resize((1280,720),0).save("/tmp/f1.png")
