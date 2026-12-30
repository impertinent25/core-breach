"""Maria Flor Adventures. Energia dos combos em pixels inteiros.
Uso: python tools/estudio/combo_v077.py PASTA_NOVA
O atlas e o índice de cortes são destinados a assets/combo_v077/.
Mesmas linhas, cores e formato do combo_v010. O traço agora é um arco grande,
em até três tons chapados, que abre rápido e se desfaz de trás para a frente.
"""
import json
import sys,struct,zlib
from math import sin,cos,pi,tau,hypot
from pathlib import Path
import numpy as np

W,H=384,176
BASE=136
# Trecho visível do arco em cada quadro: a ponta corre na frente e a cauda vem apagando.
PONTA=(.52,.9,1,1,1,1)
CAUDA=(0,0,.14,.42,.66,.84)
palettes={
 'martelo':'441735 802134 d84330 ff852f ffce48 fff4b0 fffff5',
 'agua':'231e59 423393 3669d6 189ef3 49e4ff bffff8 fffff4',
 'foice':'272045 3d347e 446eaf 23bdbe 67ffbc daffb5 fffff5',
}
def png(path,rgba):
    def chunk(k,b):
        return struct.pack('>I',len(b))+k+b+struct.pack('>I',zlib.crc32(k+b))
    h,w=rgba.shape[:2]
    data=b''.join(b'\0'+row.tobytes() for row in rgba)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>2I5B',w,h,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(data,9))+chunk(b'IEND',b''))

def poly(c,pts):
    q=np.rint(pts).astype(int)
    x,y=q.min(0); w,h=q.max(0)-[x,y]
    if w*h==0:return
    xx,yy=np.ogrid[y:y+h,x:x+w]
    mask=np.zeros((h,w),bool)
    a,b=q[-1]
    for j,k in q:
        if k!=b:
            mask^=((xx>=min(b,k))&(xx<max(b,k))&(yy<a+(xx-b)*(j-a)/(k-b)))
        a,b=j,k
    Y,X=np.where(mask)
    X+=x+ox;Y+=y+BASE
    keep=(X>=0)&(X<W)&(Y>=0)&(Y<H)
    canvas[Y[keep],X[keep]]=c

def ribbon(c,top,bot):
    poly(c,top+bot[::-1])

def chip(c,x,y,dx,dy,r):
    l=max(.1,hypot(dx,dy))
    a,b=-dy*r/l,dx*r/l
    poly(c,[(x-dx,y-dy),(x+a,y+b),(x+dx*.45,y+dy*.45),(x-a,y-b)])

def ray(c,x,y,r):
    if r<1:return
    poly(c,[(x,y-r),(x+r*.24,y-r*.24),(x+r*.77,y),(x+r*.19,y+r*.22),
            (x,y+r),(x-r*.19,y+r*.22),(x-r*.77,y),(x-r*.24,y-r*.24)])
    if r>5:chip(7,x,y,0,4,2)

palettes.update({
 'patas':'3a1445 6f286d b92983 f44b92 ff90cc ffe2c0 fffff2',
 'sombrinha':'241542 522577 792cba b452ed e497ff ffd4ee fffad4',
 'corda':'281857 424494 258bba 15ccbb 7ffced c4fff0 fffffa',
 'varinha':'511536 981e54 d9354b ff6b1c ffd33c fff4a8 fffff5',
 'guitarra':'351342 57136e b71374 f13492 ff83bc ffd173 fffff5',
 'lapis':'41103c 861530 ce323b f86220 ffb51f fff58c fffffa',
 'flor':'3e1441 861961 bc206c ed4480 ff95b1 ffdba8 fffff5',
 'loba':'241344 4b277f 5e56c8 6693ff 39e8f2 dbfcff ffffff'
})


palettes['mao']='421d39 913150 d54b4d f28451 ffb84d fff2b1 fffff5'
ox=160

def stroke(path,r,i,colors=(3,5,7)):
    # Cauda fina, barriga perto da ponta. Tons chapados: corpo, luz e fio claro.
    n=len(path)
    lo,hi=CAUDA[i]*(n-1),PONTA[i]*(n-1)
    r*=(.9,1.1,1,.85,.66,.5)[i]
    ts=np.linspace(lo,hi,30)
    xs=np.interp(ts,range(n),[p[0] for p in path])
    ys=np.interp(ts,range(n),[p[1] for p in path])
    k=np.linspace(0,1,30)
    w=r*1.5*k**.8*(1-k**5)**.6
    dx,dy=np.gradient(xs),np.gradient(ys)
    d=np.maximum(.01,np.hypot(dx,dy))
    nx,ny=-dy/d,dx/d
    # O lado de fora do arco é liso e o de dentro é que engorda.
    for c,q,cut in zip(colors,(1,.6,.24),(0,5,11)):
        m=slice(cut,None)
        fora=list(zip((xs-nx*w*.35)[m],(ys-ny*w*.35)[m]))
        dentro=list(zip((xs+nx*w*(q*1.35-.35))[m],(ys+ny*w*(q*1.35-.35))[m]))
        ribbon(c,fora,dentro)
    # Migalhas que a cauda deixa ao se desfazer.
    if i>=2:
        for j in range(3):
            t=lo-(j+1)*.055*(n-1)
            if t<0:continue
            x,y=np.interp(t,range(n),[p[0] for p in path]),np.interp(t,range(n),[p[1] for p in path])
            g=int(np.interp(t,ts,range(30)))
            chip(5 if j%2 else 3,x,y,dx[g]/d[g]*(5-j),dy[g]/d[g]*(5-j),1.7-.3*j)
    return xs[-1],ys[-1]

def curve(cx,cy,rx,ry,a,b,r,i,tilt=0):
    """Arco completo de a até b. O quadro i mostra só o trecho dele."""
    def pt(t):
        x=rx*cos(t)
        return cx+x,cy+ry*sin(t)+x*tilt
    # O corpo engorda para dentro também quando o golpe sobe.
    path=[pt(t) for t in np.linspace(a,b,48)]
    return stroke(path,r if b>a else -r,i)

def glint(x,y,r):
    for j in range(10):
        a=tau*j/10-pi/2
        b=a+pi/5
        d=r*(1 if j%2==0 else .45)
        e=r*(1 if j%2!=0 else .45)
        poly(5,[(x,y),(x+d*cos(a),y+d*sin(a)),(x+e*cos(b),y+e*sin(b))])
    ray(7,x,y,r*.67)

def streak(x,y,dx,dy,r):
    chip(3,x,y,dx,dy,r)
    chip(5,x,y-1,dx*.93,dy*.93,r*.7)
    if r>=3:chip(7,x,y-1,dx*.85,dy*.85,r*.3)

def flakes(x,y,r,n,angle=.1):
    for j in range(n):
        a=tau*j/n+.25*sin(j*2)+angle
        u,v=cos(a),sin(a)
        d=r*(.7+.35*((j+1)%3)/2)
        chip(5+j%2,x+d*u,y+d*v,4*u,4*v,1.4)

# Varredura dos golpes de arma: ângulo de saída e chegada (0 à frente, -pi/2 acima).
ARCO={'x1':(-1.95,.95),'x2':(1.15,-1.6),'x3':(-2.35,.55),
      'f1':(-2.45,1.05),'f2':(1.3,-2.05),'f3':(-2.1,1.25),'f4':(-2.75,.8)}

def atlas_art(m,weapon,i):
    h=(.8,1,.9,.7,.48,.32)[i]
    t=(.35,.7,.86,.94,.98,1)[i]
    u=i/5
    heavy=m.startswith('f')
    if m in ('spin','ride','special'):
        # Meias voltas que se perseguem em torno da cintura.
        rx={'special':92,'spin':74,'ride':78}[m]
        for j in range(2):
            a=.1+pi*j+.5*u
            x,y=curve(0,-25,rx,21,a,a+2.75,6.6 if m=='special' else 5.4,i,-.06)
            if i<4:ray(7,x,y,8*h)
    elif m=='shout':
        for j in range(9):
            a=j*tau/9
            x,y=cos(a),sin(a)
            if abs(x)<.47 and y<0:continue
            d=22+t*46
            streak(x*d,-24+y*d*.7,x*20*h,y*14*h,5*h)
        for s in (-1,1):glint(28*s,-54-u*18,10*h)
    elif m=='drop':
        for s in (-1,1):
            for j in range(2):
                x=s*(17+9*j)
                stroke([(x+s*q*.12,-100+22*j+q) for q in range(0,96-20*j,4)],(5-j)*s,i)
    elif m=='land':
        # Crista que corre para os dois lados e baixa.
        for s in (-1,1):
            for j in range(3):
                x=s*(9+t*(12+17*j))
                v=(30-j*6)*h
                for c,k in ((3,1.1),(5,.8),(7,.45)):
                    poly(c,[(x-9*s,2),(x+s*j*6*k,-v*k),(x+s*4,-v*k*.25),(x+s*19,-v*k*.52),(x+11*s,2)])
                if i<4:chip(5,x+8*s,-v-7*u,4*s,-4,2)
            stroke([(s*(12+q),1) for q in range(0,76,3)],-3*s,i)
    elif m in ('m1','m6','m7','dash','airkick'):
        # Um risco cheio que verga do ombro ao punho e outro fino por baixo.
        y={'m1':-29,'m6':-26,'m7':-8,'dash':-10,'airkick':-15}[m]
        alcance={'m1':68,'m6':78,'m7':72,'dash':80,'airkick':74}[m]
        ini=-34 if m in ('dash','airkick') else 12
        verga={'m1':-9,'m6':13,'m7':7}.get(m,5)
        s=1 if verga<0 else -1
        for j,(q,r) in enumerate(((0,7),(12,3.4))):
            fim=alcance-q
            x,yy=stroke([(a,y+s*q*.7+verga*sin(pi*(a-ini)/(fim-ini))) for a in range(ini,fim,3)],r*s,i)
            if j==0 and i<4:ray(7,x+4*u,yy,10*h)
    elif m in ('m2','m3','m5','s2'):
        up=m in ('m5','s2')
        x,y=curve(6,-36 if up else -26,56 if up else 60,54 if up else 38,
                  1.25,-1.62 if up else -1.02,{'s2':8.5,'m3':7}.get(m,5.8),i,-.05)
        if i<4:ray(7,x,y,8*h)
    elif m in ('m4','s1'):
        x,y=curve(4,-34,62,54 if m=='s1' else 42,-2.3,.92,9 if m=='s1' else 7.6,i)
        if 0<i<5:flakes(x,min(y,-6),12+u*12,5)
        if i<4:ray(7,x,min(y,-6),10*h)
    elif m=='thrust':
        stroke([(q,-24) for q in range(14,96,3)],-5.4,i)
        for j in (-1,1):stroke([(q,-24+8*j) for q in range(30,82,3)],-2.6,i,(5,))
        if 0<i<4:ray(7,94,-24,9*h)
    elif m.startswith('water'):
        dy=-13 if m=='water_up' else 0
        x,y=31+20*t,-28+dy*t
        for j in (-1,0,1):
            chip(4,x,y+6*j*t,16*h,(dy+7*j)*.5*h,3.6*h)
            chip(6,x,y+6*j*t,10*h,(dy+7*j)*.32*h,1.8*h)
        flakes(x+6,y,15,6 if 'big' in m else 4)
    elif m=='bite':
        # Duas arcadas que se fecham.
        k=1.5 if weapon=='loba' else 1
        x=52 if weapon=='loba' else 14
        y=-38 if weapon=='loba' else -15
        for s in (-1,1):
            curve(x,y+s*(9-7*t)*k,28*k,20*k,-2.5*s,-.25*s,4.8*k,i)
            if i<4:
                for j in (0,1):chip(7,x+(8+11*j)*k,y+s*(13-10*t)*k,1,-s*6*h*k,2.6*h*k)
    elif m in ('leap','moon','star','howl'):
        x=61 if weapon=='loba' else 20
        y=-45 if weapon=='loba' else -18
        if m=='howl':
            for j in range(3):
                q=(12+t*46-j*12)
                if q>6:curve(x,-56 if weapon=='loba' else -29,q,q*.72,-1.1,1.1,4.2*h,2 if i<4 else i)
        elif m=='moon':
            a,b=curve(x-8,y-10,54,44,-2.5,1.0,9,i)
            if i<4:ray(7,a,b,9*h)
        elif m=='star':
            curve(x-8,y-6,46,34,-2.3,.35,6.4,i)
            glint(x+34,y,17*h)
            flakes(x+34,y,24*t,6)
        else:
            curve(x-14,y+4,52,40,-2.55,.12,6.8,i)
            for j in range(2):stroke([(q-x,y+7*j) for q in range(-34,2,3)],-2.6,i,(5,))
    elif weapon=='varinha':
        a,b=ARCO[m]
        x,y=curve(4,-36,54,48,a,b,4.6 if not heavy else 6,i)
        glint(x,min(y,-10),(15 if heavy else 11)*h)
        flakes(x,min(y,-10),10+13*t,7 if heavy else 5,.21*i)
    elif weapon=='corda':
        # Chicotada: a onda anda até a ponta estalar.
        y=-30 if m!='x2' else -50
        fim=104 if heavy else 92
        x,y=stroke([(j,y+(9 if heavy else 7)*sin(j*.085-i*.5)*min(1,(j-20)/30)) for j in range(20,fim,2)],-(6 if heavy else 4.8),i)
        ray(7,x,y,11*h)
        if heavy:flakes(x,y,17,4)
    else:
        a,b=ARCO[m]
        rx,ry={'foice':(64,56),'guitarra':(56,46),'lapis':(66,42),'patas':(50,46),'sombrinha':(56,52)}[weapon]
        r={'foice':8,'guitarra':7,'lapis':5.4,'patas':3.6,'sombrinha':6}[weapon]*(1.25 if heavy else 1)
        for j in range({'patas':3,'sombrinha':2}.get(weapon,1)):
            x,y=curve(6,-34,rx-j*11,ry-j*10,a+.1*j,b-.12*j,r*(1-.12*j),i)
            if j==0 and i<4:ray(7,x,y,9*h)
        if weapon=='guitarra' and i<5:
            # As notas saltam da ponta.
            for j in range(2):
                chip(5,x+6+j*9,y-10-12*u-j*6,4,-2,3.4*h)
                chip(7,x+9+j*9,y-15-12*u-j*6,0,-7,1.8*h)

def chips_to_png(folder):
    global canvas
    variants={
        'mao':'m1 m2 m3 m4 m5 m6 m7 airkick dash',
        'martelo':'s1 s2 spin drop land ride special shout',
        'lapis':'thrust spin x1 f1 shout',
        'agua':'water water_up water_big',
        'flor':'bite leap moon star howl',
        'loba':'bite leap moon star howl land'}
    for weapon in ('patas','sombrinha','foice','corda','varinha','guitarra'):
        variants[weapon]='x1 x2 x3 f1 f2 f3 f4 spin drop land ride special shout'
    parts=[]
    info={}
    for weapon,styles in variants.items():
        colors=np.array([[0,0,0,0]]+[[*bytes.fromhex(s),255] for s in palettes[weapon].split()],np.uint8)
        for m in styles.split():
            key=weapon+'_'+m
            info[key]=[None]*6
            for i in range(6):
                canvas=np.zeros((H,W),np.uint8)
                atlas_art(m,weapon,i)
                # O rosto fica livre: nada passa na frente da cabeça da heroína.
                if weapon!='loba':
                    alto=-62 if weapon!='flor' else -44
                    canvas[BASE+alto:BASE-(24 if weapon!='flor' else 14),ox-17:ox+20]=0
                visible=canvas>0
                edge=np.zeros_like(visible)
                for s in (-1,1):
                    for axis in (0,1):edge|=np.roll(visible,s,axis)
                canvas[edge&~visible]=1
                yy,xx=np.where(canvas)
                assert len(xx),(key,i)
                x,y=xx.min(),yy.min()
                assert x>0 and y>0 and xx.max()<W-1 and yy.max()<H-1,(key,i,x,y,xx.max(),yy.max())
                cut=canvas[y:yy.max()+1,x:xx.max()+1]
                h,w=cut.shape
                parts.append((h,w,key,i,int(x)-ox,int(y)-BASE,colors[cut]))
    width=2048
    atlas=np.zeros((4096,width,4),np.uint8)
    x,y,band=1,1,0
    for h,w,k,i,dx,dy,pixels in sorted(parts,key=lambda a:-a[0]):
        if x+w>=width:x,y,band=1,y+band+1,0
        band=max(h,band)
        atlas[y:y+h,x:x+w]=pixels
        info[k][i]=[x,y,w,h,dx,dy]
        x+=w+1
    assert y+band+1<=2048,'GLES3 só garante textura de até 2048'
    atlas=atlas[:y+band+1]
    print('COMBO',len(info),len(parts),atlas.shape)
    folder.mkdir(parents=True,exist_ok=False)
    png(folder/'golpes.png',atlas)
    (folder/'golpes.json').write_text(json.dumps(info,separators=(',',':')),encoding='utf8')

if __name__=='__main__':
    chips_to_png(Path(sys.argv[1]))
