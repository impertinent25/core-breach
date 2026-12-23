"""Amostra de estilo 32 bits: 480x270, seis tons por material, trama, desgaste e contorno."""
import pickle
import px_test, faces
from px_test import gd, RAMP as CH, auto
import px_backstage as bk
from px_backstage import *
gd.mat=px_test.flat
K=1.5; Q=2/K; W3,H3,F3=480,270,168
def mix(a,b,t): return a*(1-t)+b*t
def six(r):
    l,s,b,h=[hexrgb(c) for c in r]; return np.array([l*.85,mix(l,s,.55),s,mix(s,b,.55),b,mix(b,h,.55),h])
def crop(im,w): return im[:,:w]
def shade6(v,n,rough,clean=None):
    """v de 0 a 1 vira 6 faixas; a trama só aparece perto da troca de faixa."""
    h,w=n.shape; B=bay(h,w); x=np.clip(v,0,.999)*6; f=x-np.floor(x); amp=rough if np.isscalar(rough) else rough
    t=np.floor(x+(B-.5)*amp).astype(int)
    return np.clip(t,0,5)+1
def compose(n,t,d,jump,ramp,ink=(10,6,24)):
    h,w=n.shape; line=np.zeros((h,w),bool)
    for q in N4: line|=(near(n,*q)>0)&(n>0)&(d-near(d,*q)>jump)
    t=np.where(line,0,t); tab=np.zeros((len(ids)+1,7,3))
    for i,k in enumerate(ids): tab[i+1]=six(ramp(k))
    o=np.zeros((h,w,4),np.uint8); m=n>0; o[m,:3]=np.clip(tab[n[m],t[m]],0,255); o[m,3]=255
    # fio de luz logo abaixo do contorno, no topo das peças
    e=np.any([near(m.astype(int),*q)>0 for q in N4],axis=0)&~m; o[e]=(*ink,255); return o
def stretch(h,w,sy,sx,seed):
    r=np.random.default_rng(seed); g=r.random((h//sy+3,w//sx+3)); yy,xx=np.mgrid[0:h,0:w]; return g[yy//sy,xx//sx]
def layer32(w,h,build,cz,seed=1,rust=.62,rough=.9,jump=.16,dimk=1.0,light=(50,0,-36)):
    pixfin.clear(); s=gp.Set(); build(s); pixfin.flat_mat(("ferrugem",False)); nr=ids.index(("ferrugem",False))+1
    n,l,d=reduce(*passes(w,h,w*Q/2*U,cz*U,w*Q*U,sun=light),cover=.42); B=bay(h,w)
    a=noise(h,w,14,seed)*.5+noise(h,w,5,seed+1)*.32+noise(h,w,2,seed+2)*.18; g=noise(h,w,4,seed+4)
    met=np.zeros((h,w),bool)
    for m in("aco","tinta","verde","latao","ferro","cobre"):
        if (m,False) in ids: met|=n==ids.index((m,False))+1
    ru=met&(a+(B-.5)*.08>rust); core=ru&(a>rust+.05); n=np.where(ru,nr,n)
    yy,xx=np.mgrid[0:h,0:w]; v=.16+l*.66+(g-.5)*.22-(a-.5)*.3
    edge=ru&~np.roll(ru,1,0); v=np.where(edge,v+.28,v); v=np.where(core,v-.16,v)          # lasca de tinta com borda clara
    low=met&~ru&np.roll(ru,-1,0); v=np.where(low,v-.25,v)
    drip=met&(stretch(h,w,26,1,seed+9)>.93); v=np.where(drip,v-.17,v)                      # escorrido
    scr=met&(noise(h,w,8,seed+7)>.74)&((xx+yy*2)%11==0); v=np.where(scr,v+.3,v); v=np.where(np.roll(scr,1,0)&met,v-.2,v)
    t=shade6(v,n,rough); t=tidy(t,n,1)
    for i,(c,gl) in enumerate(ids):
        if gl: m=n==i+1; t[m]=np.where(l[m]>.7,6,5)
    return compose(n,t,d,jump,bk.N)
P=dict(faces.PAL); P.update({"e":"#3a1420","o":"#c4553e","q":"#ffb59c","j":"#f2a04a","u":"#e8d8e8","x":"#d4a0a8"})
KO3=["k...k",".k.k.","..k..",".k.k.","k...k"]
E1=[".lllll.","lllllll","luhhkpw",".whkkpw",".wpkkbw",".wbjjbw","..wwww."]; E2=["llll.","lllll","hhkpw","hkkpw","pkkbw","bjjbw",".www."]
BK={"isis":{"on":(E1,E2,["d...d",".rrr."]),"yell":(["ll.....",".llll..","llllll.","luhkkpl",".whkkpw",".wbjjbw","..wwww."],["...ll",".llll","lllll","hkkpw","pkkbw","bjjb.",".ww.."],[".ddddd.","dwwwwwd","ddrrrdd",".dtttd.","..ddd.."])},
"zumbi":{"sleepy":(["zzzzzzz","zzzzzzz","kkkkkkk","uwwppww",".uwppw.","..uww.."],["zzzzz","kkkkk","uwppw",".wpp.",".uw.."],["dddddddd","ddwddwdd",".rrrrrr."]),
"mad":(["kk.....","kkkk...","uwkkkk.","uwwmmkk","uwwmmww",".uwwww.","..uuu.."],["...kk","kkkkk","uwmmw","uwmmw",".uww."],["dwdddwd","ddddddd","ddrrrdd","dwrtrwd",".ddddd."]),"ko":(KO3,KO3,[".ddd.","dtttd"])},
"flor":{"on":([".kkk.","khhkk","khkkk","kkkkk",".kkk."],[".kk.","khkk","kkkk",".kk."],[]),"bite":([".kkk.","khhkk","khkkk","kkkkk",".kkk."],[".kk.","khkk","kkkk",".kk."],[])}}
def face32(a,F):
    for kind,mood,_,pts in F:
        art=BK[kind].get(mood) or BK[kind].get("on") or BK[kind].get("sleepy")
        for i,rows in enumerate(art):
            p,nn=pts[i]
            if not rows or nn.y>(-.12 if i!=1 else .25): continue
            x,y=p.x/U/Q,-p.z/U/Q; w=len(rows[0]); x0,y0=int(round(x-w/2)),int(round(y-len(rows)/2)); stamp(a,x0,y0,rows,P)
            if kind=="isis":
                if i==0: stamp(a,x0-1,y0+len(rows)+1,["c.c.","qcqc",".c.."],P); stamp(a,x0+8,y0+7,["s.","oo"],P)
                if i<2 and mood!="yell": stamp(a,x0+1,y0-3,["eeee"],P)
def char32(n,p):
    build,_,w,h,ox,oy,_=gd.DOLLS[n]; pixfin.clear(); F=[]
    W,HH=round(w/Q),round(h/Q); d=Doll(T(ox*U,0,-oy*U)@R("Z",-42)@S(U,U,U)); d.base_faces=F; build(d,p)
    nu,l,de=reduce(*passes(W,HH,W*Q/2*U,-HH*Q/2*U,W*Q*U)); g=noise(HH,W,3,5); v=.2+l*.74
    yy,xx=np.mgrid[0:HH,0:W]; r=np.full((HH,W),.5)
    for i,k in enumerate(ids):
        m=nu==i+1
        if k in("#4a1c10","#642a16"):                             # mechas do cabelo
            st=stretch(HH,W,9,1,3); st=np.roll(st,1,0)*.5+st*.5; v[m]=(v*.86+.02+(st-.5)*.5)[m]; r[m]=.2
        elif k in("#8d92a6","#f3f1f5"): v[m]=(v+(g-.5)*.34-.03*((xx+yy*2)%5==0))[m]; r[m]=.3     # pelo
        elif k in("#ffd3b4",): v[m]=(v+.08)[m]; r[m]=.35
        elif k=="#9fd08a": v[m]=(v+np.where(noise(HH,W,5,8)>.68,-.17,.02))[m]; r[m]=.5       # pele manchada
        else: v[m]=(v+(g-.5)*.16)[m]; r[m]=.7
    t=tidy(shade6(v,nu,r),nu,2); a=compose(nu,t,de,.10,lambda k:CH.get(k) or auto(k),(14,6,26)); face32(a,F); return a,round(ox/Q),round(oy/Q)
def floor32(w):
    h=H3-F3; o=np.zeros((h,w,4),np.uint8); yy,xx=np.mgrid[0:h,0:w]; B=bay(h,w)
    C=np.array([hexrgb(c) for c in("#070716","#0f1230","#171e44","#20295a","#2a3870","#3a4c8a","#5870ac","#94b0dc")]); RR=np.array([hexrgb(c) for c in("#10050f","#26091a","#431420","#5e1f22","#7a3022","#9c4826","#c8702e","#f0a850")])
    t=np.full((h,w),3); y=13; r=0; g=noise(h,w,5,3)
    while y<h:
        rh=13+r*7; pw=68+r*12; sx=xx+(yy-y)*.4+r*31; j=sx%pw; k=(sx//pw).astype(int); m=(yy>=y)&(yy<y+rh); v=3.2+((k*5+r*3)%3==0)*.8+(B-.5)*.9-1.1*(yy-y)/rh+(g-.5)*1.5
        q=np.round(v).astype(int); a,b=(xx+(yy-y)*2)%12,(yy-y)%6; tr=(((a<3)&(b==1))|((a>=6)&(a<8)&(b==4)))&((k+r)%3!=1); q=np.where(tr,q+2,q); q=np.where(np.roll(tr,1,0)&~tr,q-2,q)
        q=np.where((yy==y)|(j<1),6,q); q=np.where(yy==y+1,q+1,q); q=np.where((yy==y+rh-1)|(j>=pw-1),0,q); q=np.where((yy==y+rh-2)|((j>=pw-2)&(j<pw-1)),1,q)
        rv=((np.abs(j-6)<1.1)|(np.abs(j-pw+7)<1.1))&(((yy-y)//2==2)|((yy-y)//2==(rh-6)//2)); q=np.where(rv,6,q); q=np.where(np.roll(rv,1,0)&~rv,0,q); t[m]=q[m]; y+=rh; r+=1
    ns=noise(h,w,16,31)*.5+noise(h,w,6,32)*.3+noise(h,w,2,33)*.2+(B-.5)*.08; ru=ns>.645; t=np.where(ru&~np.roll(ru,1,0),t+2,t); t=np.where(~ru&np.roll(ru,1,0),t-1,t); t=np.clip(t,0,7); o[...,:3]=np.where(ru[...,None],RR[t],C[t]); R_=np.random.default_rng(4)
    for _ in range(40):
        x,y=int(R_.integers(0,w-22)),int(R_.integers(15,h-6)); s=int(R_.choice([2,3,4]))
        for i in range(int(R_.integers(6,20))): o[y+i//s,x+i,:3]=C[7 if i%5==2 else 6]; o[y+i//s+1,x+i,:3]=C[0]
    z=((xx+yy)%18<9); wn=noise(h,w,6,8)*.6+noise(h,w,2,9)*.4; E=np.where(z[...,None],hexrgb("#e09018"),hexrgb("#1a0e24")); E=np.where(((z)&(yy<4))[...,None],hexrgb("#ffc848"),E); E=np.where(((z)&(yy>8))[...,None],hexrgb("#a05818"),E); E=np.where(((wn>.62))[...,None],hexrgb("#54201e"),E); E=np.where(((wn>.7))[...,None],hexrgb("#341020"),E)
    o[1:11,:,:3]=E[1:11]; o[0,:,:3]=C[0]; o[11:13,:,:3]=C[0]; o[...,3]=255; return o
GO=np.array([hexrgb(c) for c in("#30062c","#701050","#ac1870","#e03490","#ff5cac","#ff94c8","#ffe0f0")])
def goo32(a,L,y0):
    h,w=a.shape[:2]; yy,xx=np.mgrid[0:h,0:w]; m=(yy<L[None])&(yy>=y0); e=np.zeros_like(m)
    for q in N4: e|=near(m.astype(int),*q)>0
    a[e&~m&(yy>=y0-1)]=GO[0]; B=bay(h,w); dd=L[None]-yy; dl=np.zeros((h,w)); dr=np.zeros((h,w)); 
    for s in range(1,9): dl+=(np.roll(L,s)[None]>yy); dr+=(np.roll(L,-s)[None]>yy)
    lit=(dr-dl)/8*.9+np.clip((yy-y0)/22,0,1)*.25-np.where(yy<y0+4,.25,0)+(B-.5)*.22; t=np.clip(np.floor(3.6+lit*3),1,5).astype(int); t=np.where(dd<2.5,2,t); t=np.where((dl<=5)&(dl>=3)&(dr>5)&(dd>5)&(dd<13)&(xx%3>0),5,t); a[m]=GO[t[m]]
def pud32(a,x,y,r,seed):
    h,w=a.shape[:2]; yy,xx=np.mgrid[0:h,0:w]; B=bay(h,w); q=np.random.default_rng(seed); th=np.arctan2((yy-y)*3.6,xx-x); rr=r*(1+.05*np.cos(th*3+seed)+.03*np.cos(th*5)); d=np.hypot(xx-x,(yy-y)*3.6)/rr
    a[d<1+2.2/r]=GO[0]; m=d<1; t=np.clip(np.floor(4.4-d*1.6+(B-.5)*.9),2,4).astype(int); t=np.where((d>.86)&(yy<y-3),5,t); t=np.where((d>.88)&(yy>y),1,t); a[m]=GO[t[m]]
    for _ in range(5):
        bx,by,R=x+q.uniform(-.6,.6)*r,y+q.uniform(-.1,.12)*r,q.uniform(2.5,7); e=np.hypot(xx-bx,yy-by+R*.6); a[e<R+1]=GO[1]; m=e<R; a[m]=GO[np.where((xx-bx+yy-by+R*.6+(B-.5)*3)[m]<-R*.2,5,4)]; a[np.hypot(xx-bx+R*.4,yy-by+R)<max(R*.26,.8)]=GO[6]
def fall32(a,x,y0,y1,w):
    r=np.random.default_rng(int(x)); st=r.integers(0,30,64)
    for y in range(y0,y1):
        k=(y-y0)/(y1-y0); ww=w*(.8+.3*k)+sin(y*.22)*1.1; cx=x+7*k**.5
        for q in range(int(-ww/2)-1,int(ww/2)+2):
            X=int(cx+q); e=abs(q)>=ww/2; s=(y+st[q%64])%24
            if 0<=X<a.shape[1]: a[y,X]=GO[0] if e else GO[2 if q>ww*.32 else 3 if q>ww*.15 else 5 if s<9 and q%2==0 else 4]
    pud=None
def gear32(r,t,s,m,a):
    c=int(r/Q)+6; return layer32(c*2,c*2,lambda S_:gear(S_,c*Q,c*Q,r,t,s,a,m),c*Q,seed=int(r),rust=.68)
def horses32():
    V=[("creme",0,0),("ceu1",1,-14),("ouro",2,16),("lilas",0,-24)]; c=81
    im=layer32(c*4,c,lambda s:[horse(s,(i*2+1)*54,54,m,k,-1,a) for i,(m,k,a) in enumerate(V)],54,seed=4,rust=9,rough=.7,jump=.12); return [im[:,i*c:(i+1)*c] for i in range(4)]
def dm(i,k): o=i.copy(); o[...,:3]=o[...,:3]*np.array(k); return o
def blit(a,im,x,y): put(a,im,x,y)
if __name__=="__main__":
    yy,xx=np.mgrid[0:H3,0:W3]; B=bay(H3,W3); v=(yy-27)/138*7+np.sin(xx*.034)*.5+np.sin(xx*.014+yy*.035)*.8
    PP=np.array([hexrgb(c) for c in("#06040f","#0e061e","#1c082e","#320a3e","#520f48","#7c1846","#ac2a3c","#e05a34")]); a=PP[np.clip(np.floor(v+B),0,7).astype(int)].astype(np.uint8)
    cam=46
    put(a,layer32(W3+30,H3,deep,44,3,rust=9),-6,0)
    G=gear32
    for im,x,y in((dm(G(108,24,6,"latao",.12),(.66,.58,.66)),16-cam*.5,-2),(dm(G(76,18,6,"tinta",.3),(.76,.68,.82)),123-cam*.5,34),(dm(G(52,12,4,"cobre",.2),(.85,.8,.85)),196-cam*.5,12),(dm(G(108,24,6,"latao",.4),(.66,.58,.66)),272-cam*.5,8),(dm(G(76,18,6,"tinta",.1),(.76,.68,.82)),228-cam*.5,64)): put(a,im,x*K-2,y*K-2)
    for x in range(0,W3,8): a[70:74,x:x+6]=hexrgb("#120e2a"); a[70,x:x+5]=hexrgb("#b88c44"); a[72,x+1:x+4]=hexrgb("#5c3c28")
    H_=horses32()
    for i,(x,y) in enumerate(((-22,50),(74,54),(166,44),(244,53))): put(a,dm(H_[(3,0,2,1)[i]],(.9,.88,.94)),x*K,y*K)
    put(a,layer32(636,H3,wall,44,5,rust=.62),-cam*K,0)
    fall32(a,int((206-cam)*K),63,172,14); fl=floor32(700); a[F3:]=fl[:,int(cam*K):int(cam*K)+W3,:3]; fall32(a,int((206-cam)*K),168,182,14); pud32(a,(212-cam)*K,122*K,29,1); pud32(a,(96-cam)*K,168*K,36,3); pud32(a,(330-cam)*K,171*K,42,4)
    GT=goo_top(700,1.0,5,0); GT[455:545]=np.minimum(GT[455:545],7); GT[70:215]=np.minimum(GT[70:215],12); LL=(GT*1.55+33)[int(cam*K):int(cam*K)+W3]; goo32(a,np.interp(np.arange(W3),np.arange(W3),LL),26)
    Z=gd.zombie_anims(); A=gd.isis_anims(); Fl=gd.flor_anims()
    for n,p,x,y,f in(("bocejo",Z["windup"][2][0],192,142,-1),("isis",A["slam"][2][2],134,147,1),("flor",Fl["idle"][2][1],82,157,1)):
        im,ox,oy=char32(n,p); X,Y=x*K,y*K
        if f<0: im=im[:,::-1]; ox=im.shape[1]-ox
        disc(a,X,Y,17,"#06051a",4.5); put(a,im,X-ox,Y-oy)
    I=Image.fromarray(a); I.save("/tmp/s32.png"); I.resize((1920,1080),0).save("/tmp/s32b.png")
