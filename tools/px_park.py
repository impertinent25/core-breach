import sys, bpy
from pixfin import *
import pixfin, toon3d as t3, gen_park as gp, colorsys
from toon3d import *
H,FLOOR,W=180,112,3200
def flat(color,rough=.5,glow=0,*a,**k): return pixfin.flat_mat((color,glow>.9))
gp.mat=flat
gp.Set.lamp.__globals__["mat"]=flat
def shift(c,l,k,to=.76,s2=1.0):
    r,g,b=hexrgb(c)/255; h,l0,s=colorsys.rgb_to_hls(r,g,b); d=((to-h+.5)%1)-.5
    q=colorsys.hls_to_rgb((h+d*k)%1,min(l0*l,.97),min(max(s,.12)*s2,1)); return "#%02x%02x%02x"%tuple(int(v*255) for v in q)
RAMP={ # cores do parque à noite
"#fff6ea":("#2c1650","#7a5cb4","#c8a8e0","#fff0e8"),"#ffc23d":("#4a1440","#b0482c","#f09a28","#ffe070"),"#e23b4e":("#3c0834","#8c1450","#dc2c58","#ff7468"),
"#ff8fb8":("#4a0c48","#a02878","#f05898","#ffa4c0"),"#35b8a8":("#0c2048","#14606c","#18a890","#6cf0b8"),"#2c2f6e":("#120a30","#22185c","#38309c","#6858d8"),
"#a8683c":("#2c0c30","#6c2c3c","#a85438","#e89450"),"#5a3a6e":("#1c0c3c","#381860","#5a2888","#8444b4"),"#2a1d44":("#100620","#1c0c38","#2a1450","#3e2070"),
"#2f7a5c":("#04182c","#0c4448","#0c8c70","#38e8a0"),"#3a8f66":("#04182c","#0c4448","#109c74","#50f0a0"),
"#7a5cc4":("#180c44","#40249c","#7044d8","#a880ff"),"#5a3f9e":("#140a38","#301c7c","#4c30b0","#7858e0"),
"#1c1230":("#0a0418","#100824","#180c34","#281448"),"#1c1018":("#0a0414",)*4,"#d6ecff":("#203070","#3c68c0","#68b0f0","#d0f8ff"),
"#ffd0dc":("#4c1450","#a04090","#e080b0","#ffc0c8"),"#dfe6f5":("#241c58","#6464b0","#a4b0e8","#f0f8ff"),"#8a2f5e":("#30083c","#601450","#982868","#d04c80"),
}
rng=np.random.default_rng(3)
def cells(h,w,size,seed,sy=1.0):
    """Células irregulares: devolve distância à borda e número da célula."""
    r=np.random.default_rng(seed); gy,gx=int(h/size/sy)+3,int(w/size)+3
    px=(np.arange(gx)[None]-1+r.random((gy,gx)))*size; py=(np.arange(gy)[:,None]-1+r.random((gy,gx)))*size*sy
    yy,xx=np.mgrid[0:h,0:w]; cy,cx=(yy/size/sy).astype(int)+1,(xx/size).astype(int)+1
    d1=np.full((h,w),1e9); d2=d1.copy(); k=np.zeros((h,w),int); ox=np.zeros((h,w)); oy=ox.copy()
    for j in(-1,0,1):
        for i in(-1,0,1):
            a,b=np.clip(cy+j,0,gy-1),np.clip(cx+i,0,gx-1); X,Y=px[a,b],py[a,b]
            d=np.hypot(xx-X,(yy-Y)/sy); n=d<d1
            d2=np.where(n,d1,np.minimum(d2,d)); k=np.where(n,a*gx+b,k); ox=np.where(n,xx-X,ox); oy=np.where(n,yy-Y,oy); d1=np.where(n,d,d1)
    return d2-d1,k,ox,oy
def bay(h,w): return np.tile(BAYER,(h//4+1,w//4+1))[:h,:w]
def wobble(n,seed,amp):
    r=np.random.default_rng(seed); v=np.cumsum(r.integers(-1,2,n)); return np.clip(v-np.round(np.linspace(0,v[-1],n)),-amp,amp).astype(int)
def render_set(w,h,build,cx,cz):
    pixfin.clear(); s=gp.Set(); build(s)
    lamps=[(o.location.x,o.location.z) for o in bpy.data.objects if o.type=="LIGHT"]
    for o in [o for o in bpy.data.objects if o.type=="LIGHT"]: bpy.data.objects.remove(o)
    n,l,d=reduce(*passes(w,h,cx,cz,w*2*U,sun=(52,0,-34)),cover=.4)
    return n,l,d,lamps
def tones(num,lit,dep,cuts,x0=0):
    h,w=num.shape; yy,xx=np.mgrid[0:h,0:w]; X=xx+x0; B=bay(h,w)
    e,k,ox,oy=cells(h,w,7,11); L=lit+(B-.5)*.16
    for i,(c,g) in enumerate(ids):
        m=num==i+1
        if not m.any(): continue
        if c in("#2f7a5c","#3a8f66","#2c2a66","#2a4a5c"):              # folhagem em tufos
            v=lit*.75-.28*(oy/7)-.2*(ox/7)+.1; v=np.where(e<1.1,v-.42,v); L[m]=(v+(B-.5)*.22)[m]
        elif c in("#5a3f9e","#7a5cc4","#5a3a6e","#ffd0dc","#5c2a55"):   # tábuas gastas
            v=lit*.8+.12+(B-.5)*.3-.35*np.clip((yy-FLOOR+26)/30,0,1)
            j=(X+wobble(4000,7,1)[X])%10; v=np.where(j==0,-.5,v); v=np.where((j==1)&(lit>.2),v+.35,v)
            nick=((X//10*37+yy//3*11)%23==0)&(j>2)&(j<7); v=np.where(nick,v-.4,v); L[m]=v[m]
        elif c in("#e23b4e","#35b8a8","#ff8fb8","#ffc23d","#fff6ea","#7a5cc4"):   # balcões de ripas, com desgaste
            v=lit*.75+.16+(B-.5)*.34-.3*np.clip((yy-FLOOR+13)/14,0,1); j=X%13
            v=np.where(j==0,-.5,v); v=np.where(j==1,v+.3,v)
            chip=((X//13*29+yy//2*17)%31==0)&(j>3)&(j<8); v=np.where(chip,v-.45,v)
            b=m&(yy>FLOOR-21)&(yy<FLOOR); L[b]=v[b]
            fold=m&(yy<FLOOR-44)&(yy>30); L[fold]=(lit+(B-.5)*.3-.3*(((yy%16)/16)))[fold]
        elif c=="#a8683c":
            v=lit*.8+.1+(B-.5)*.2; v=np.where((yy+wobble(4000,5,1)[X])%4==0,v-.4,v); L[m]=v[m]
    t=1+(L>cuts[0]).astype(int)+(L>cuts[1]).astype(int); t[(L<-.3)]=0
    for i,(c,g) in enumerate(ids):
        if g: m=num==i+1; t[m]=np.where(lit[m]>.75,3,2)
    return t
def paint(num,t,dep,jump,ramps):
    h,w=num.shape; line=np.zeros((h,w),bool)
    for q in N4:
        nn=near(num,*q); line|=(nn>0)&(num>0)&(dep-near(dep,*q)>jump)
    t=np.where(line,0,t); tab=np.zeros((len(ids)+1,4,3))
    for i,k in enumerate(ids): tab[i+1]=[hexrgb(c) for c in ramps(k)]
    o=np.zeros((h,w,4),np.uint8); m=num>0; o[m,:3]=tab[num[m],t[m]]; o[m,3]=255
    e=np.any([near(m.astype(int),*q)>0 for q in N4],axis=0)&~m; o[e]=(16,8,34,255)
    return o
def ramps(k):
    c,g=k
    if g: return {"#ffe9a0":("#8a3a30","#ffb040","#ffe890","#fffce0"),"#ff8fb8":("#7a1450","#ff4c94","#ff9cc4","#fff0f8"),"#8fe8ff":("#1c3c90","#30b0f0","#90f4ff","#f0ffff"),"#fff0b8":("#8a3a30","#ffc050","#fff0a8","#ffffff")}.get(c) or (shift(c,.35,.2),shift(c,.7,.1),shift(c,1,0),shift(c,1.3,0))
    return RAMP.get(c) or (shift(c,.22,.5),shift(c,.45,.35,s2=.9),shift(c,.8,.12),shift(c,1.08,0))
STONE=[hexrgb(c) for c in("#160a36","#2a1660","#40268c","#5a3cb0","#7c5cd4","#a88cf0")]
def ground(w,h,x0):
    """Calçada de lajes, desenhada direto em pixels. Tudo depende de x no mundo, para os trechos emendarem."""
    a=np.zeros((h,w),int)+2; B=bay(h,w); yy,xx=np.mgrid[0:h,0:w]; X=xx+x0
    a[0]=0;a[1]=5;a[2]=4;a[3]=np.where((X[3]*7%19)<3,2,3);a[4]=1;a[5]=0
    y=6;r=0
    while y<h:
        rh=6+r*3; ln=np.random.default_rng(100+r); xs=[-40]
        while xs[-1]<3300: xs.append(xs[-1]+int(ln.integers(14+r*4,30+r*7)))
        slope=.35
        for q in range(len(xs)-1):
            if xs[q+1]<x0-60 or xs[q]>x0+w+60: continue
            sr=np.random.default_rng(1000*r+q); base=int(sr.choice([2,2,3,3,3])); 
            sx=(X-xs[q]-(yy-y)*-slope); ww=xs[q+1]-xs[q]; m=(yy>=y)&(yy<y+rh)&(sx>=0)&(sx<ww)
            v=base+((B-.5)*1.0-.55*(yy-y)/rh+.25*(1-sx/ww)); t=np.round(v).astype(int)
            t=np.where((yy==y+rh-1)|(sx<1),0,t); t=np.where((yy==y)&(sx>=1),base+2,t); t=np.where((sx>=1)&(sx<2)&(yy<y+rh-1),base+1,t)
            t=np.where((yy==y+rh-2),np.minimum(t,1),t)
            corner=(sx+(yy-y)<2.5)|((ww-sx)+(y+rh-1-yy)<3.0); t=np.where(corner,0,t)
            a[m]=t[m]
            if sr.random()<.55:                                   # rachadura em zigue-zague com fio de luz
                cx=xs[q]+int(sr.integers(4,max(5,ww-6))); cy=y+1
                for _ in range(int(sr.integers(rh//2,rh+5))):
                    px=cx-x0-int((cy-y)*slope)
                    if 0<=px<w-1 and y<cy<min(y+rh-1,h): a[cy,px]=0; a[cy,px+1]=min(base+1,5)
                    if sr.random()<.55: cy+=1
                    else: cx+=int(sr.choice([-1,1]))
            for _ in range(int(sr.integers(0,4))):
                px=xs[q]+int(sr.integers(4,max(5,ww-4)))-x0; py=y+int(sr.integers(2,max(3,rh-2)))
                if 0<=px<w-2 and py<min(h,y+rh-2): a[py,px:px+2]=1
        y+=rh;r+=1
    a=np.clip(a,0,5)
    o=np.zeros((h,w,4),np.uint8); o[...,:3]=np.array(STONE)[a]; o[...,3]=255
    conf=np.random.default_rng(5); C=["#ffd040","#ff5890","#40f0b0","#fff0e8"]
    for _ in range(420):                                          # confete, pipoca, papel
        px,py=int(conf.integers(3200))-x0,int(conf.integers(7,h-2)); c=hexrgb(C[int(conf.integers(4))]); kind=conf.random()
        if 1<=px<w-3:
            o[py,px,:3]=c; o[py+1,px,:3]=STONE[0]
            if kind<.4: o[py,px+1,:3]=c*.75; o[py+1,px+1,:3]=STONE[0]
    for px,py,r,c in((665,30,17,0),(1300,45,20,1),(1740,25,15,0),(2350,50,22,2),(2650,35,25,0),(2880,20,30,0),(2970,50,20,1),(3060,30,17,2)):
        P=[("#6a1058","#d83888","#ff78b0","#ffd0e0"),("#0c3c60","#14a098","#50e8b8","#d8fff0"),("#7a4060","#e0b088","#fff0c0","#ffffff")][c]
        d=np.minimum.reduce([np.hypot((X-px-r*dx)/(r*q),(yy-py-r*dy)/(r*q*.42)) for dx,dy,q in((0,0,1),(.85,.12,.5),(-.8,-.1,.55),(.15,-.28,.5),(-.3,.3,.5))])
        o[d<1.0+1.6/r,:3]=hexrgb(P[0]); 
        m=d<1; up=np.roll(m,1,0); t=np.where(d+(B-.5)*.3<.6,2,1); t=np.where(m&~up,3,t); 
        o[m,:3]=np.array([hexrgb(q) for q in P])[t[m]]
        g=np.hypot((X-px+r*.35)/(r*.22),(yy-py+r*.12)/(1.6))<1; o[g,:3]=hexrgb(P[3])
    return o
def tile(x0,w):
    """x0 e w em pixels finais."""
    X0=x0*2
    n,l,d,lamps=render_set(w,H,lambda s:gp.park(s,X0,X0+w*2),(X0+w)*U,(224-180)*U)
    t=tones(n,l,d,(.2,.78),x0); yy,xx=np.mgrid[0:H,0:w]; B=bay(H,w)
    for lx,lz in lamps:                                          # luz do poste em trama
        q=np.hypot(xx-(lx/U/2-x0),yy-(FLOOR-50)); t=np.where((t>0)&(q<46)&((1-q/46)*.9>B),np.minimum(t+1,3),t)
    o=paint(n,t,d,.3,ramps); g=ground(w,H-FLOOR,x0); o[FLOOR:]=g
    # sombra em trama no pé das barracas
    return Image.fromarray(o,"RGBA")
SKY=["#0c0630","#180a4c","#2c1070","#4c1890","#7c20a0","#b42c9c","#e84888","#ff8070"]
def sky(w=640,h=130):
    yy,xx=np.mgrid[0:h,0:w]; B=bay(h,w); v=(yy/h)**1.05*7.2+np.sin(xx*2*np.pi/w*3)*.18+np.sin(xx*2*np.pi/w*5+yy*.06)*.14
    k=np.clip(np.floor(v+B),0,7).astype(int); a=np.array([hexrgb(c) for c in SKY])[k]
    r=np.random.default_rng(2)
    for _ in range(150):
        x,y=int(r.integers(2,w-2)),int(r.integers(2,int(h*.6))); c=hexrgb(["#fff0e0","#a898ff","#ff9cd8"][int(r.integers(3))]); a[y,x]=c
        if r.random()<.14:
            for dx,dy in((1,0),(-1,0),(0,1),(0,-1)): a[y+dy,x+dx]=c*.6
    # nuvens de algodão: bolhas com aro claro e miolo em trama
    PAL=[hexrgb(c) for c in("#34107c","#6420a4","#a438b8","#f078c8","#ffd0dc")]
    for cx,cy,s,seed in((70,52,1.0,1),(250,74,1.3,2),(395,44,.8,3),(520,80,1.4,4)):
        q=np.random.default_rng(seed); bl=[(cx+(i-4)*11*s+q.integers(-3,4),cy-abs(4-abs(i-4))*3.2*s+q.integers(-2,3),(7+4-abs(i-4)*.9)*s) for i in range(9)]
        for x,y,r0 in sorted(bl,key=lambda b:b[1]):
            dd=np.hypot(xx-x,yy-y); m=(dd<r0)&(yy<cy+5*s); li=(-(xx-x)*.45-(yy-y)*.8)/r0+(B-.5)*.5
            t=np.where(li>.62,3,np.where(li>.05,2,1)); a[m]=np.array(PAL)[t[m]]
            rim=(dd<r0)&(dd>=r0-1.05)&(yy<cy+5*s); a[rim&(li>.15)]=PAL[4]; a[rim&(li<=.15)]=PAL[0]
    mx,my=470,28; dd=np.hypot(xx-mx,yy-my); gl=(dd<34)&(dd>=17)&((1-(dd-17)/17)*.7>B); a[gl]=a[gl]*.5+hexrgb("#ff9cb0")*.5
    m=dd<17; t=np.hypot(xx-mx+4,yy-my+3)/17+(B-.5)*.25; a[m]=np.array([hexrgb(c) for c in("#fffbe0","#ffe0a0","#ffac80")])[np.clip(((t-.55)*3.2).astype(int),0,2)][m]
    return Image.fromarray(a.astype(np.uint8))
FAR={"#4b3a8c":("#12083c","#1c1060","#341c8c","#5030b8"),"#5c479e":("#12083c","#281470","#4826a4","#7444d8"),"#2c2a66":("#080a30","#0c2050","#0c4c78","#1c8c94"),
"#a84a86":("#2c0850","#5c1074","#a02090","#e044a0"),"#3f7fa0":("#0c1454","#143c80","#1c70b0","#38b0dc"),"#a08cd0":("#200c5c","#4828a0","#7c54d0","#b48cf4"),"#d8688f":("#380854","#8c1c80","#dc3c94","#ff88a8")}
def far():
    w,h=1200,120; keep=[]
    src=gp.far.__code__
    cap={}
    def fake_render(p): raise StopIteration
    pixfin.clear(); old=(gp.reset,gp.studio,gp.render,gp.camera)
    gp.reset=lambda:None; gp.studio=lambda *a,**k:None; gp.camera=lambda *a:None; gp.render=fake_render
    try: gp.far()
    except StopIteration: pass
    gp.reset,gp.studio,gp.render,gp.camera=old
    n,l,d=reduce(*passes(w,h,w*U,110*U,w*2*U,sun=(52,0,-34)),cover=.4)
    t=tones(n,l,d,(.22,.72)); return Image.fromarray(paint(n,t,d,.25,lambda k:FAR.get(k[0]) or ramps(k)),"RGBA")
if __name__=="__main__":
    import time; t0=time.time()
    sky().save("/tmp/n_ceu.png"); far().save("/tmp/n_fundo.png"); print(time.time()-t0)
    tile(330,340).save("/tmp/n_p.png"); print(time.time()-t0)
