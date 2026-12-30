"""Gera sprites originais em pixels inteiros, com Python 3 e NumPy.
python tools/estudio/energia_v009.py PASTA_NOVA [martelo foice agua ...]
Grade 4x2 de 352x144. Origem em (24,112), ou (176,112) nos golpes radiais.
"""
import sys,struct,zlib
from math import sin,cos,pi,tau,hypot
from pathlib import Path
import numpy as np

W,H=352,144
RADIAL={'foice','loba','guitarra'}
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
    X+=x+ox;Y+=y+112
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

def hammer(i):
    # Cisalhamento do solo e lâminas de fogo em planos sucessivos.
    x=(49,55,58,60,61,62,63,64)[i]
    e=(.37,.78,1,1.08,1.14,1.15,1.18,1.2)[i]
    h=(.72,1,.94,.68,.39,.22,.07,0)[i]
    for s in [-1,1]:
        width=(35 if s<0 else 51)*e
        if i<6:
            for c,t in [(2,1),(4,.78),(6,.45)]:
                poly(c,[(x,-8*t),(x+s*width*.35,-4*t),(x+s*width*1.14,-8*t),
                     (x+s*width*.56,1),(x+s*width*.73,3*t),(x+s*width*.14,5*t),(x,9*t)])
        # Rompimento em três níveis.
        for j in range(3):
            p=x+s*(j*(8 if s<0 else 14)*e+3)
            length=(56-j*11)*h*(1 if (j+s)%3 else .75)
            if s<0 and j>0:length*=.69
            if length<4: continue
            for c,m in [(2,1.10),(3,1),(4,.83),(5,.67),(6,.51),(7,.33)]:
                d=length*m
                w=(11-j)*m
                pts=[(-w,2),(-w*.48,-d*.6),(w*.08,-d*.35),
                     ((j*.33+.08)*d,-d),((j*.22+.24)*d,-d*.46),
                     ((j*.3+.52)*d,-d*.68),(w*1.1,-d*.1),(w,2)]
                poly(c,[(p+s*a,b) for a,b in pts])
        # Escombros quadrangulares, face quente voltada para cima.
        for j in range(5):
            t=(i+1)/8
            px=x+s*(j*10+sin(j*7+1)*5+20*t+8)
            if s<0 and px<24:continue
            py=-5-(40+19*cos(j*8+s))*4*t*(1-t)
            size=(1.1+(j%3))*min(1,(1-t)*4)
            if size>.3:
                chip(2,px,py,3*s,4,size+1)
                chip(5,px,py-1,3*s,4,size)
            if j%2:ray(5,px+s*5,py-9,6*(1-t))
    if i<4:ray(7,x,-12,20-4*i)
    if i>2:
        for j in range(10):
            xj=x+(j-5)*10+3*sin(j)
            if xj<23:continue
            chip(5 if j%2 else 4,xj,-10-(i-2)*(3+j%4),j%5-2,-4,2 if i<6 else 1)

def crescent(cx,cy,rx,ry,start,span,thick,hot=6):
    # Ponta em foice, dentes negativos e recortes que seguem a tangente.
    def point(t,z):
        u=start+t*span
        return (cx+(rx-z)*cos(u),cy+(ry-z)*sin(u))
    def band(c,a,b,s0,s1):
        ts=np.linspace(a,b,32)
        def edge(t,k):
            width=thick*(max(0,sin(t*pi))**.58)*(.35+1.18*t)
            return point(t,width*k)
        ribbon(c,[edge(t,s0) for t in ts],[edge(t,s1) for t in ts])
    band(2,0,1,0,1.18)
    band(4,.02,1,0,.95)
    band(5,.12,1,.03,.77)
    band(hot,.24,1,.03,.43)
    band(7,.55,.94,.05,.22)
    for t in (.22,.41,.61,.76):
        poly(0,[point(t-.14,thick*1.3),point(t+.06,thick*.53),point(t,thick*1.3)])
    for t,r in ((.35,-3),(.66,-4),(.24,thick*1.48)):
        a,b=point(t,r);c,d=point(t-.1,r)
        chip(5,a,b,a-c,b-d,1.4)

def scythe(i):
    start=(-1.3,-.92,-.28,.21,.81,1.44,2.02,2.48)[i]
    span=(1.35,2.27,2.74,2.64,2.28,1.68,.94,.42)[i]
    r=(66,92,109,114,115,116,116,117)[i]
    w=(7,12,16,13,11,7,4,2)[i]
    for s in (0,pi):
        crescent(0,-32,r,42,start+s,span,w)
        if i<6:crescent(0,-32,r-17,25,start+s-.4,span*.75,w*.43,5)
        for j in range(5):
            u=start+s+.32*j-i*.14
            x,y=(r+4+j)*cos(u),-32+(35+j)*sin(u)
            chip(5,x,y,-6*sin(u),3*cos(u),1+(j%2))
            if j==3:ray(6,x,y,7-i*.65)

def bead(x,y,r):
    for c,dy,k in [(2,0,1),(4,-.06,.9),(5,-.22,.72),(6,-.38,.47)]:
        poly(c,[(x+r*k*cos(j*tau/11),y+r*(dy+k*sin(j*tau/11))) for j in range(11)])
    if r>4:chip(7,x-r*.27,y-r*.4,2,-2,1.8)

def water(i):
    # Laços de espuma separados em gotas pelo movimento do jato.
    first=(25,26,25,25,37,81,126,165)[i]
    end=(98,168,215,228,230,231,230,231)[i]
    w=(6,10,11,9,8,5,2,1)[i]
    def wave(x):
        return -25+3*sin(x*.084-i*1.2)+2*sin(x*.135-i*1.4)
    for c,k,off in [(2,1,.2),(3,.96,0),(4,.83,-.09),(5,.52,-.27),(6,.31,-.33)]:
        ts=np.arange(first,end)
        def edge(x,m):
            t=(x-first)/(end-first)
            return x,wave(x)+w*(off+m*k*(.4+t*.56+.2*cos(x*.17-i)))
        ribbon(c,[edge(x,1) for x in ts],[edge(x,-1) for x in ts])
    for j in range(6):
        x=first+(end-first)*((j*.16+i*.07)%1)
        y=wave(x)
        if i<5:
            chip(7,x,y-w*.31,8,-1,1.4)
            chip(0,x,y+w*.75,-9,1,2)
    for j in range(11):
        t=(j*.137+.055*i)%1
        x=first+(end-first)*t
        y=wave(x)+(w+4+5*sin(j*5))*(-1 if j%2 else 1)
        bead(x,y,(2+(j%3))*min(1,(8-i)/3))
    if i<7:
        for j in range(8):
            r=(8-j%4)*(1-i*.09)
            u=j*tau/8
            x=end+(5+i*2)*cos(u)
            y=-24+(11+i*2)*sin(u)
            chip(4,end,-24,x-end,y+24,r*.6)
            bead(x,y,r*.75)
        bead(end,-24,12-i*1.5)
    if i<5:ray(7,end-4,-30,9-i)
    if i<6:
        flash(end,-26,26,i,9,1.09,.13)
        for j in range(4):
            bx=first+(end-first)*(.12+j*.19)
            for k in range(3):
                bead(bx+k*3,wave(bx)-w*.73-k,3-k*.6)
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

def flash(x,y,rad,i,n=11,stretch=1,phase=0):
    # Detached streaks, broken tails in the direction of travel.
    t=(i+1)/8
    for j in range(n):
        a=tau*j/n+phase+.17*cos(j*12)
        u,v=cos(a)*stretch,sin(a)
        r=rad*(.75+.2*((j*3)%5)/4)*(.66+t*.55)
        d=(.07+.032*(j%4))*rad*(1.3-t)
        p,q=x+r*u,y+r*v
        chip(3,p,q,u*d,v*d,2.7*(1-t)+.5)
        chip(5,p,q,u*d,v*d,1.8*(1-t)+.4)
        if j%3==0:
            chip(6,p+u*(d+4),q+v*(d+4),u*2,v*2,1)
        if j%4==1 and i<6: ray(6,p,q,5-i*.45)

def claw(i):
    # Separate palm rake marks on diagonal, staggered by two exposures.
    for j in range(3):
        t=max(0,i-j*.38)
        x=29+j*13+2*t
        y=-57+3*j
        d=min(1,t*.56+.24)
        h=(1-t/8)**.7
        def pt(u,k=0):
            return (x+26*u-11*sin(u*pi)+k,y+54*u)
        for c,k in ((2,1.35),(4,1.05),(5,.75),(6,.44),(7,.24)):
            ts=np.linspace(max(0,d-1.1*h),d,13)
            ribbon(c,[pt(u,10*k*h*(.19+sin(pi*u))) for u in ts],
                     [pt(u,-k*2*h) for u in ts])
        for k in (.31,.58):
            if d>k and t<5:
                poly(0,[pt(k,10),pt(k+.2,3),pt(k+.11,10)])
        a,b=pt(d)
        ray(7,a,b,max(2,9*h))
        for m in range(3):
            a,b=pt((m*.26+.15+t*.04)%1)
            chip(4+m,a-7-t*1.8,b,3,-6,h*2)
    flash(48,-32,37,i,8,.98,1)

def shield(i):
    # Lobes of an umbrella, ribs and tiny bat silhouettes lifting off the rim.
    x,y=32,-34
    radius=(33,53,66,71,74,78,80,81)[i]
    tall=(28,39,49,53,54,53,51,49)[i]
    wide=(.65,.96,1,1,.93,.88,.88,.88)[i]
    def edge(j,z):
        a=(j-2.5)*wide*.62
        return x+(radius-z)*cos(a),y+(tall-z)*sin(a)
    for j in range(5):
        w=(6,11,13,10,8,5,2,1)[i]
        for c,k in ((2,1.1),(3,.94),(4,.79),(5,.54),(6,.26)):
            if i>=6 and j%2==i%2:continue
            tt=np.linspace(j+.03*i,j+1-.03*i,10)
            ribbon(c,[edge(t,0) for t in tt],
                    [edge(t,k*w*(1+sin((t-j)*pi))) for t in tt])
        if i<5:
            a,b=edge(j,0)
            chip(5,(x+a)/2,(y+b)/2,(x-a)*.47,(y-b)*.47,1.8)
            ray(7,a,b,5)
        if i>2 and j<4:
            a,b=edge(j+.7,-i*2)
            e=2 if (i+j)%2 else -3
            poly(4,[(a-7,b+e),(a-3,b-1),(a,b),(a+3,b-1),(a+7,b+e),
                    (a+4,b+3),(a+2,b+2),(a,b+5),(a-2,b+2),(a-4,b+3)])
    if i<5:ray(6,x,y,11-i)

def rope(i):
    # A comet head travels outward and coils back to the hand.
    end=(103,150,170,165,140,100,76,50)[i]
    r=(9,14,19,22,18,13,8,5)[i]
    ts=np.linspace(0,1,86)
    def cord(t,k):
        x=25+(end-25)*t
        y=-34+(4+sin(i*.8)*3)*sin(2.35*tau*t-i*1.9)
        return x,y+k
    for c,z in ((2,5),(3,4),(5,2.7),(6,1.2)):
        ribbon(c,[cord(t,z*(.5+.6*t)) for t in ts],[cord(t,-z*.85) for t in ts])
    for j in range(8):
        a,b=cord((j*.13+i*.055)%1,0)
        chip(6,a,b+7,5,2,1)
    for j in range(2):
        crescent(end,-32,r+2,r*1.4,i*.8+pi*j,2.88,7)
    # The ghost follows the returning knot.
    if i<6:
        x,y=end+1,-35
        poly(5,[(x-12,y+9),(x-8,y-5),(x-4,y-10),(x+4,y-10),(x+9,y-5),
                (x+10,y+10),(x+5,y+6),(x,y+11),(x-5,y+6)])
        for s in (-1,1):chip(1,x+4*s,y,0,5,2.3)
        ray(7,x-4,y-7,4)
    flash(end,-32,30,i,7,.97,.31)

def magic(i):
    x,y=177,-36
    r=(10,23,34,32,24,17,10,4)[i]
    if i<4:
        for j in range(10):
            a=30+j*14
            chip(3+j%3,a,-32+4*sin(j*1.5+i),11,1,1.6)
            if j%3==1:ray(6,a,-25+5*cos(j),5)
    # Faceted five-point supernova. Outer fragments keep moving.
    def star(x,y,r,angle):
        for c,k in [(2,1.08),(4,1),(5,.82),(6,.64),(7,.43)]:
            ring=[]
            for j in range(10):
                a=angle+pi*.2*j
                d=r*k*(1 if j%2==0 else .47)
                ring.append((x+cos(a)*d,y+sin(a)*d))
            poly(c,ring)
    star(x,y,r,-pi/2+.09*i)
    for j in range(5):
        a=pi*.4*j-pi*.3+i*.11
        d=13+i*4.2
        star(x+cos(a)*d,y+sin(a)*d,(5+sin(j)*2)*(1.48-i*.13),a)
    flash(x,y,47,i,12,1.16)
    if 1<i<6:
        for j in range(3):crescent(x,y,41,31,i*.7+j*tau/3,1.35,4)

def music(i):
    # Jagged waveform hits both sides of the player. Syncopated eighth notes.
    d=(60,96,130,140,143,145,147,148)[i]
    h=(.49,.88,1,.97,.79,.51,.31,.15)[i]
    for s in (-1,1):
        y=-30
        for j in range(2):
            if i>4 and j==1: continue
            x=s*(d-j*24)
            a=(.8 if j==0 else .62)
            crescent(0,y,abs(x),42 if not j else 29,(pi if s<0 else 0)-a,2*a,14*h)
        path=[]
        for j,m in enumerate([0,.3,-.2,.9,-1.15,.7,-.38,-.29,.38,-.73,.3,0]):
            x=s*(28+(d-28)*j/11)
            path.append((x,y+m*h*(21+9*sin(i+j*2))))
        for c,z in [(2,5),(4,3),(6,1)]:
            ribbon(c,[(x,y-z) for x,y in path],[(x,y+z) for x,y in path])
        for j in range(3):
            x,y=s*(31+j*35+3*i),-30+(-1)**(j+i//5)*(12+i*4)
            if y>18:continue
            for c,z in [(2,1.18),(5,1)]:
                poly(c,[(x+aa*z,y+bb*z) for aa,bb in [(-6,0),(-2,-3),(2,-3),(2,-14),
                   (10,-11),(9,-8),(5,-9),(5,1),(1,5),(-5,4)]])
            chip(6,x-2,y,3,-1,1.5)
            if j==1:ray(7,x+8,y-10,6)
        flash(d*s,-30,30,i,6,.48)

def pencil(i):
    x=(76,110,132,135,138,140,142,145)[i]
    y=-25
    start=(14,18,21,25,49,68,92,125)[i]
    h=(8,14,18,14,11,8,5,3)[i]
    for s in (-1,1):
        for c,k in ((2,1.18),(3,1),(4,.81),(5,.54),(6,.32)):
            pts=[]
            for u,v in [(0,.1),(.28,.37),(.09,.72),(.44,.42),(.27,.98),(.82,.49),(.68,1),(1,0)]:
                pts.append((start+(x-start)*u,y+s*v*h*k))
            poly(c,pts+[(start,y)])
        for j in range(6):
            px=start+(x-start)*((j*.16+i*.07)%1)
            chip(5,px,y+s*(h+3*sin(j*11)+2),8,1,1.6)
    poly(7,[(start,y-1),(x-9,y-3),(x,y),(x-9,y+3),(start,y+1)])
    flash(x,y,29,i,8,1.1,.12)

def bite(i):
    # Two curved fangs converge on the axis, scattering small hearts.
    x,y=42+i*2,-23
    gap=(1,.87,.57,.22,.05,.19,.4,.69)[i]
    for s in (-1,1):
        for j in range(3):
            a=x+j*10
            b=y+s*(gap*17+3)
            for c,z in [(2,1.15),(4,.95),(5,.78),(6,.58)]:
                poly(c,[(a-23,b+s*7*z),(a-17,b+s*16*z),(a-5,b+s*18*z),
                   (a+6,b+s*10*z),(a+6,b-s*9*z),(a,b+s*3*z),(a-7,b+s*6*z)])
    for j in range(5):
        a,b=x-18+j*12,y-8-(3+j%4)*i
        if i>1:
            poly(5,[(a,b+5),(a-5,b),(a-4,b-3),(a-2,b-3),(a,b-1),
                    (a+2,b-3),(a+4,b-3),(a+5,b)])
    flash(x,y,30,i,8,1.35)

def aurora(i):
    # Polar curtains and small icy fragments, leaving the upper face unobscured.
    r=(78,128,154,159,161,161,161,161)[i]
    h=(.7,.93,1,.9,.64,.42,.23,.08)[i]
    for s in (-1,1):
        for j in range(13):
            x=s*(39+j*(r-39)/12)
            y=-25+23*sin(j*.32)
            d=-(28+26*sin(j*.51+i*.67)+12*cos(j*2))*h
            for c,z in [(2,1.15),(4,1),(5,.77),(6,.44)]:
                poly(c,[(x-s*13,y),(x-s*9,y+d*z*.68),(x,y+d*z),(x+s*3,y+d*z*.2),(x,y)])
            if j%3==1:ray(7,x,y+d-8,6*h)
        for j in range(2):
            crescent(0,-36,r-j*28,42-j*10,(pi if s<0 else 0)-.91,1.97,13*h)
        flash(s*(r-16),-40,29,i,6,.48,.11)

actions={'martelo':hammer,'foice':scythe,'agua':water,'patas':claw,'sombrinha':shield,'corda':rope,'varinha':magic,'guitarra':music,'lapis':pencil,'flor':bite,'loba':aurora}
dest=Path(sys.argv[1])
dest.mkdir(exist_ok=False,parents=True)
for key in sys.argv[2:] or actions:
    cols=np.array([[0,0,0,0]]+[[*bytes.fromhex(s),255] for s in palettes[key].split()],np.uint8)
    ox=176 if key in RADIAL else 24
    cells=[]
    for i in range(8):
        canvas=np.zeros((H,W),np.uint8)
        actions[key](i)
        used=canvas>0
        edge=np.zeros_like(used)
        for a in (-1,1):
            for b in (0,1):edge|=np.roll(used,a,b)
        canvas[edge&~used]=1
        y,x=np.where(canvas)
        assert 0<y.min() and y.max()<H-1 and 0<x.min() and x.max()<W-1,(key,i,x.min(),x.max(),y.min(),y.max())
        cells.append(cols[canvas])
    png(dest/(key+'.png'),np.vstack([np.hstack(cells[:4]),np.hstack(cells[4:])]))
    print('OK',key)

# Eight hand-light frames for each palette. A zigzag corona opens around
# the weapon tip and draws inward in two uneven waves. Native 48 px cells.
if len(sys.argv)==2:
    rows=[]
    for key in actions:
        cols=np.array([[0,0,0,0]]+[[*bytes.fromhex(s),255] for s in palettes[key].split()],np.uint8)
        cells=[]
        ox=24
        for i in range(8):
            canvas=np.zeros((H,W),np.uint8)
            for j in range(6):
                a=tau*j/6+.19*i+sin(2*j)*.34
                h=((i+j*3)%8)/8
                r=5+12*(1-h)
                x,y=r*cos(a),r*sin(a)
                chip(3,x,y,cos(a)*4,sin(a)*4,1.7)
                chip(6,x,y,cos(a)*3,sin(a)*3,1)
                if j%2==i%2:
                    a2=a+.29
                    poly(5,[(x,y),(x*.71,y*.71),(8*cos(a2),8*sin(a2)),(3*cos(a),3*sin(a))])
                if j==i%6:ray(7,x,y,4)
            ray(4,0,0,10)
            ray(7,0,0,6)
            cells.append(cols[canvas[88:136,:48]])
        rows.append(np.hstack(cells))
    png(dest/'preparo.png',np.vstack(rows))
