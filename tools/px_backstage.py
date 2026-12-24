"""Cena de teste: bastidores do carrossel. Camadas em pixel art, peças animadas e um trecho de luta."""
import sys, subprocess, pickle, os
import px_park as pk, pixfin, gen_park as gp
from px_park import *
from math import sin,cos,pi
W2,HH=320,180; PAN=104; FL=112
R2={
"aco":("#080a22","#18204c","#304484","#6088c0"),"ferro":("#070614","#141030","#282050","#48407c"),"ferrugem":("#1e0614","#5c1820","#a8401c","#ec8430"),
"latao":("#240a18","#74301c","#c87820","#ffd050"),"tinta":("#24041c","#600c34","#a81c40","#ec5048"),"amarelo":("#2c1014","#945014","#eca818","#fff070"),
"preto":("#05040e","#0c0a1c","#16122c","#241e44"),"longe":("#0a0620","#180a38","#2c1058","#4a1878"),"longe2":("#0a0620","#200a3c","#401060","#701c80"),
"calda":("#5c0848","#c01c78","#ff54a0","#ffc0dc"),"creme":("#60305c","#c08cb4","#fff0dc","#ffffff"),"ceu1":("#142060","#2858b0","#50a4f0","#b8f0ff"),
"ouro":("#5c1c1c","#b85c18","#ffb428","#fff098"),"lilas":("#24104c","#5c2ca4","#a060ec","#dcb0ff"),"olho":("#fff","#fff","#ffffff","#ffffff"),"pupila":("#c01030",)*4,
"cobre":("#1c0a2c","#5c2048","#b04858","#f49070"),"verde":("#081c28","#0c4448","#188c70","#60e0a0"),
}
R2["olho"]=("#ffffff",)*4
def F(n): return pixfin.flat_mat((n,False))
def G(n): return pixfin.flat_mat((n,True))
gp.M=lambda t:t if isinstance(t,bpy.types.Material) else pixfin.flat_mat(t) if isinstance(t,tuple) and len(t)==2 and isinstance(t[1],bool) else F(t)
def N(k): return R2.get(k[0]) or pk.ramps(k)
GEARS={}
def noise(h,w,size,seed):
    r=np.random.default_rng(seed); g=r.random((h//size+3,w//size+3)); yy,xx=np.mgrid[0:h,0:w]/size; y0,x0=yy.astype(int),xx.astype(int); fy,fx=yy-y0,xx-x0
    return (g[y0,x0]*(1-fx)+g[y0,x0+1]*fx)*(1-fy)+(g[y0+1,x0]*(1-fx)+g[y0+1,x0+1]*fx)*fy
def layer(w,h,build,cz,seed=1,rough=.2,jump=.22,cuts=(.24,.8),rust=.62,glow=(),light=(48,0,-36)):
    pixfin.clear(); s=gp.Set(); build(s); idr=pixfin.flat_mat(("ferrugem",False)); nr=ids.index(("ferrugem",False))+1
    n,l,d=reduce(*passes(w,h,w*U,cz*U,w*2*U,sun=light),cover=.42)
    B=bay(h,w); a=noise(h,w,9,seed)*.6+noise(h,w,3,seed+1)*.4
    for m in("aco","tinta","verde","latao"):                      # ferrugem come a tinta
        if (m,False) in ids: k=ids.index((m,False))+1; n=np.where((n==k)&(a+(B-.5)*.10>rust),nr,n)
    L=l+(B-.5)*rough-(a-.5)*.35
    yy,xx=np.mgrid[0:h,0:w]
    scr=(noise(h,w,5,seed+7)>.8)&((xx+yy*2)%7==0); L=np.where(scr,L-.4,L)
    for gx,gy,r in glow: q=np.hypot(xx-gx,yy-gy)/r; L=L+np.where((1-q)*.9>B,.45,0)*(q<1)
    t=1+(L>cuts[0]).astype(int)+(L>cuts[1]).astype(int)
    t=tidy(t,n,1)
    for i,(c,g) in enumerate(ids):
        if g: m=n==i+1; t[m]=np.where(l[m]>.7,3,2)
    return paint(n,t,d,jump,N)
def gear(s,x,z,r,teeth,spokes,a,m="latao",hub="aco",y=0,th=14):
    k=max(teeth,24)*2; tr=r*.10+3
    for rr,wd in((r-tr,1),):
        for i in range(48):
            a0=2*pi*i/48; a1=2*pi*(i+1)/48; ro,ri=r-tr,r*.74
            v=[(x+cos(q)*o,yy,z+sin(q)*o) for yy in(y-th/2,y+th/2) for o,q in((ri,a0),(ro,a0),(ro,a1),(ri,a1))]
            s.obj(mesh_from("g",v,[(0,1,2,3),(7,6,5,4),(1,5,6,2),(0,3,7,4)],False),Matrix.Identity(4),F(m))
    for i in range(teeth):
        q=a+2*pi*i/teeth; w=pi*r/teeth*.52
        s.obj(unit("box"),T(x,y,z)@R("Y",-np.degrees(q))@T(r-tr*.7,0,0)@S(tr*1.15,th/2,w),F(m))
    for i in range(spokes):
        q=a+2*pi*i/spokes
        s.obj(unit("box"),T(x,y,z)@R("Y",-np.degrees(q))@T(r*.44,1,0)@S(r*.36,th*.35,r*.085),F(m))
        s.ell((x+cos(q)*r*.84,y-th/2,z+sin(q)*r*.84),r*.035+1,F(hub))
    s.obj(unit("cyl"),T(x,y-th*.8,z)@R("X",-90)@S(r*.24,r*.24,th*1.3),F(hub)); s.obj(unit("cyl"),T(x,y-th*1.0,z)@R("X",-90)@S(r*.11,r*.11,4),F("ferrugem"))
def gear_frames(r,teeth,spokes,m,n=12,rust=.62):
    """Uma volta de dente a raio; devolve n quadros quadrados."""
    per=2*pi/spokes; c=int(r/2)+4; out=[]
    def b(s):
        for i in range(n): gear(s,(i*2+1)*c*2,c*2,r,teeth,spokes,-per*i/n,m)
    im=layer(c*2*n,c*2,b,c*2,seed=int(r),rust=9)
    # ferrugem presa ao cenário tremeria ao girar; por isso a engrenagem fica com desgaste só no desenho
    return [im[:,i*c*2:(i+1)*c*2] for i in range(n)]
def horse(s,x,z,m,cut=0,f=1,ang=0):
    """Cavalinho quebrado: mola no pescoço, olho arregalado, pernas faltando."""
    keep=s.m.copy(); s.m=s.m@T(x,0,z)@R("Y",ang)@S(f*1.0,1,1)
    c=F(m); s.cap((0,0,-30),(0,0,70),2.2,2.2,F("latao"))
    s.cap((-17,0,0),(14,0,2),13,12,c); s.ell((0,-3,10),(11,12,5),F("tinta")); s.ell((0,-12,0),(5,3,6),F("amarelo"))
    if cut==1:
        for i in range(7): s.ell((18+i*2.2,0,10+i*4.4),(6,6,1.5),F("aco"))
        hx,hz=36,46
    else: s.cap((16,0,6),(26,0,30),9,7,c); hx,hz=28,34
    s.cap((hx,0,hz),(hx+16,0,hz-8),8,6,c); s.obj(unit("cone"),T(hx-4,-3,hz+5)@S(3,3,9),c)
    for k in range(4): s.ell((hx-8-k*3,0,hz+6-k*8),(6,5,6),F("calda"))
    s.ell((hx+4,-8,hz+2),(4.6,2.5,4.8),G("olho")); s.ell((hx+5,-10.5,hz+1),1.9,G("pupila"))
    s.slab(hx+9,-8,hz-14,11,3,4,G("olho"))
    L=((-15,-26,-1),(-10,-24,.6),(11,-26,1),(16,-20,1.4))
    for i,(lx,lz,b) in enumerate(L):
        if cut==2 and i in(1,3) or cut==1 and i==0: s.ell((lx,-3,-13),(3.6,3.6,3),F("ferrugem")); continue
        s.cap((lx,-3+i%2*6,-8),(lx+b*6,-3+i%2*6,-20),4.4,3.6,c); s.cap((lx+b*6,-3+i%2*6,-20),(lx-b*2,-3+i%2*6,-32),3.4,3,c); s.ell((lx-b*2,-3+i%2*6,-34),(4,3.4,3),F("preto"))
    s.chain([(-28,0,4),(-38,0,8),(-42,0,-4),(-38,0,-16)],[5,5,4,2],F("calda")); s.m=keep
def horse_frames():
    out=[]; V=[("creme",0,0),("ceu1",1,-14),("ouro",2,16),("lilas",0,-24)]
    c=54
    def b(s):
        for i,(m,k,a) in enumerate(V): horse(s,(i*2+1)*c,c,m,k,-1,a)
    im=layer(c*4,c,b,c,seed=4,rust=9,rough=.1,jump=.16)
    return [im[:,i*c:(i+1)*c] for i in range(4)]
def deep(s):
    """Fundo da caverna de máquinas: tudo escuro, em silhueta com brasa atrás."""
    for x,z,r,t,k in((90,150,86,20,6),(330,70,70,18,5),(560,170,100,24,6),(760,60,66,16,5)): gear(s,x,z,r,t,k,.2,"longe2" if x%4 else "longe","longe",40)
    for x in range(-20,900,150):
        for q in(0,34): s.slab(x+q,10,-10,8,8,260,F("longe"))
        for i in range(7): s.cap((x+4,8,i*34),(x+38,8,(i+1)*34),2.4,2.4,F("longe")); s.cap((x+38,8,i*34),(x+4,8,(i+1)*34),2.4,2.4,F("longe"))
    for z in(30,120,196): s.slab(-20,4,z,960,8,9,F("longe2"))
    for i in range(12): s.box(30+i*78,0,60+(i*53%90),26,8,18+(i*7%14),F("longe2")); s.ell((38+i*78,-6,70+(i*53%90)),3,G("ouro" if i%3 else "calda"))
def wall(s):
    """Estrutura da frente: colunas, viga do teto, canos, painéis e placas penduradas."""
    TW=(W2+PAN)*2
    s.slab(-20,0,186,TW+60,30,60,F("ferro")); s.box(-20,-10,178,TW+60,16,12,F("aco"))
    for x in range(-10,TW+30,46): s.cap((x,-6,190),(x+23,-6,220),3.4,3.4,F("aco")); s.cap((x+23,-6,220),(x+46,-6,190),3.4,3.4,F("aco"))
    for x in range(0,TW+30,23): s.ell((x,-18,184),2.4,F("latao"))
    for x,m in((10,"aco"),(262,"tinta"),(500,"aco"),(742,"tinta")):                # colunas em H
        s.slab(x,-4,0,38,14,190,F(m)); s.slab(x+9,-7,0,20,4,190,F("ferro"))
        for z in range(8,190,20): s.ell((x+4,-6,z),2.2,F("latao")); s.ell((x+34,-6,z+4),2.2,F("latao"))
        s.box(x-8,-6,-2,54,24,16,F("ferro")); s.box(x-6,-6,166,50,24,16,F("ferro"))
        for i in range(4): s.obj(mesh_from("h",[(x+i*10-2,-19,1),(x+i*10+3,-19,1),(x+i*10+10,-19,12),(x+i*10+5,-19,12)],[(0,1,2,3)],False),Matrix.Identity(4),F("amarelo"))
    def pipe(P,r,m="cobre"):
        s.chain(P,[r]*len(P),F(m))
        for i in range(len(P)-1):
            a,b=np.array(P[i]),np.array(P[i+1]); ln=np.linalg.norm(b-a)
            for t in np.arange(20,ln-8,52):
                q=a+(b-a)*t/ln; hor=abs(b[0]-a[0])>abs(b[2]-a[2]); s.box(q[0]-(4 if hor else r+3),q[1]-1,q[2]-(r+3 if hor else 4),8 if hor else 2*r+6,2*r+4,2*r+6 if hor else 8,F("aco"))
        for p in P[1:-1]: s.ell(p,r*1.25,F(m))
    pipe([(-20,-14,160),(150,-14,160),(150,-14,128),(330,-14,128),(330,-14,240)],9); pipe([(400,-16,240),(400,-16,150),(560,-16,150),(560,-16,96),(700,-16,96),(700,-16,164),(900,-16,164)],10,"verde")
    pipe([(60,-10,200),(60,-10,60),(-20,-10,60)],6,"aco"); pipe([(620,-9,200),(620,-9,0)],7,"cobre"); pipe([(470,-9,190),(470,-9,30),(500,-9,30)],5,"latao")
    # mureta remendada, com painéis arrancados
    for i,x in enumerate(range(52,TW+40,53)):
        if i%5==3: continue
        k=(i*7)%5; keep=s.m.copy(); s.m=T(x,0,0)@R("Y",(-5,3,0,8,-2)[k]); h=(40,52,34,46,30)[k]
        s.slab(0,6,-4,48,5,h,F(("aco","tinta","ferro","aco","verde")[k])); s.slab(3,4,h-10,42,3,3,F("preto"))
        for q in(5,42): s.ell((q,3,h-16),2,F("latao")); s.ell((q,3,5),2,F("latao"))
        if k in(0,3):
            for q in range(4): s.slab(12,3,8+q*5,24,3,2.4,F("preto"))
        if k==1: s.ell((24,3,26),(12,3,12),F("latao")); s.ell((24,0,26),(9.5,2,9.5),G("creme")); s.cap((24,-2,26),(30,-2,32),1.2,1.2,G("pupila"))
        s.m=keep
    # placa pendurada por uma corrente só
    keep=s.m.copy(); s.m=T(96,-34,120)@R("Y",11); s.box(-8,4,-9,146,8,34,F("tinta")); s.sign(0,0,-3,"CARROSSEL",2.6,("ouro",False)); s.m=keep
    for i in range(8): s.ell((103,-30,150+i*6),(2.4,2,3.6),F("aco"))
    keep=s.m.copy(); s.m=T(566,-30,112)@R("Y",-7); s.box(-6,4,-7,96,8,28,F("amarelo")); s.sign(2,0,-3,"PERIGO!",2.2,("preto",False)); s.m=keep
    # cabos soltos
    for x0,z0,x1,z1,g in((40,186,210,178,40),(180,182,300,186,30),(420,186,620,182,54),(600,186,760,180,34),(300,184,470,186,24)):
        s.chain([(x0+(x1-x0)*t,-24,z0+(z1-z0)*t-g*4*t*(1-t)) for t in np.linspace(0,1,14)],[1.5]*14,F("preto"))
    for x,z in((232,150),(446,120),(700,134)): s.chain([(x,-22,190),(x+3,-22,z+24),(x-6,-22,z+10),(x+4,-22,z)],[1.6]*4,F("preto")); s.ell((x+4,-22,z-2),2.6,G("ouro"))
    # pedaço de toldo caído
    for i in range(6):
        a=30+i*16; v=[(400+i*20,-22,176-i*3),(420+i*20,-22,173-i*3),(424+i*21,-26,146-i*2-(i%2)*8),(404+i*21,-26,148-i*2-(i%3)*6)]
        s.obj(mesh_from("t",v,[(3,2,1,0)],False),Matrix.Identity(4),F("calda" if i%2 else "creme"))
def floor(w):
    h=HH-FL; o=np.zeros((h,w,4),np.uint8); yy,xx=np.mgrid[0:h,0:w]; B=bay(h,w)
    C=np.array([hexrgb(c) for c in("#080818","#141838","#1e2a54","#2c3e74","#46609c","#7ca0d0")]); RR=np.array([hexrgb(c) for c in("#12060f","#381020","#602020","#8c3820","#b85828","#e08c48")])
    t=np.full((h,w),2); y=9; r=0
    while y<h:
        rh=9+r*5; pw=46+r*8; sx=(xx+(yy-y)*.4+r*21); j=sx%pw; k=(sx//pw).astype(int); m=(yy>=y)&(yy<y+rh); v=2+((k*5+r*3)%3==0)*.6+(B-.5)*.8-.5*(yy-y)/rh
        q=np.round(v).astype(int); tread=((xx+(yy-y)*2)%8<2)&((yy-y)%4==1)&((k+r)%3!=1); q=np.where(tread,q+1,q); q=np.where(np.roll(tread,1,0)&~tread,q-1,q)
        q=np.where((yy==y)|(j<1),4,q); q=np.where((yy==y+rh-1)|(j>=pw-1),0,q)
        rv=((np.abs(j-4)<1)|(np.abs(j-pw+5)<1))&(((yy-y)==3)|((yy-y)==rh-4)); q=np.where(rv,5,q); q=np.where(np.roll(rv,1,0)&~rv,0,q); t[m]=q[m]; y+=rh; r+=1
    ns=noise(h,w,10,31)*.65+noise(h,w,3,32)*.35+(B-.5)*.12; ru=ns>.67; t=np.clip(t,0,5); o[...,:3]=np.where(ru[...,None],RR[t],C[t])
    r=np.random.default_rng(4)
    for _ in range(26):                                            # arranhões
        x,y=int(r.integers(0,w-14)),int(r.integers(10,h-2)); n=int(r.integers(4,13)); 
        for i in range(n): o[min(y+i//3,h-1),x+i,:3]=C[5 if i%4 else 4]; o[min(y+i//3+1,h-1),x+i,:3]=C[0]
    hz=((xx+yy)%12<6); E=np.where(hz[...,None],hexrgb("#e89c18"),hexrgb("#1c1024")); w0=noise(h,w,4,8)>.66; E=np.where(w0[...,None],hexrgb("#5c2420"),E)
    o[1:7,:,:3]=E[1:7]; o[0,:,:3]=C[0]; o[1,:,:3]=np.minimum(o[1,:,:3]*1.3+20,255); o[7]=(*C[0].astype(int),255); o[8,:,:3]=C[0]; o[...,3]=255
    return o
CAL=[hexrgb(c) for c in R2["calda"]]
def goo_top(w,t,seed=0,base=22):
    """Calda grudada na viga: contorno, brilho e pingos que descem devagar."""
    xx=np.arange(w); L=np.zeros(w); r=np.random.default_rng(seed)
    for i in range(int(w/11)):
        c=r.uniform(0,w); a=r.uniform(3,9); ln=r.choice([5,9,16,30],p=[.35,.35,.2,.1])*(1+.18*sin(t*2*pi/6*int(r.integers(1,3))+r.uniform(0,6))); L=np.maximum(L,ln*np.sqrt(np.clip(1-((xx-c)/a)**2,0,1)))
    return base+L
def put(a,im,x,y):
    x,y=int(round(x)),int(round(y)); h,w=im.shape[:2]; x0,y0,x1,y1=max(x,0),max(y,0),min(x+w,a.shape[1]),min(y+h,a.shape[0])
    if x1<=x0 or y1<=y0: return
    s=im[y0-y:y1-y,x0-x:x1-x]; m=s[...,3]>0; a[y0:y1,x0:x1][m]=s[m][:,:3]
def disc(a,x,y,r,c,ry=None):
    ry=ry or r; h,w=a.shape[:2]; yy,xx=np.ogrid[0:h,0:w]; m=((xx-x)/r)**2+((yy-y)/ry)**2<=1; a[m]=hexrgb(c)
if __name__=="__main__":
    D={"deep":layer(W2+40,HH,deep,(224-180),3,.4,rust=9,cuts=(.3,.9)),"wall":layer(W2+PAN,HH,wall,(224-180),5,.18,rust=.64,glow=[(118,48,40),(226,62,40),(352,56,40)]),"floor":floor(W2+PAN+60),
       "g1":gear_frames(108,24,6,"latao"),"g2":gear_frames(76,18,6,"tinta"),"g3":gear_frames(52,12,4,"cobre"),"h":horse_frames()}
    pickle.dump(D,open("/tmp/bk.pkl","wb"))
    W=np.zeros((HH,W2+PAN,3),np.uint8)+30; put(W,D["deep"],0,0); put(W,D["g1"][0],20,10); put(W,D["g2"][2],150,30); put(W,D["g3"][2],250,40)
    for i in range(4): put(W,D["h"][i],60+i*90,56)
    put(W,D["wall"],0,0); W[FL:]=D["floor"][:,:W2+PAN,:3]; Image.fromarray(W).resize((1696,720),0).save("/tmp/bk.png")
