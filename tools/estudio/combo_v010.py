"""Maria Flor Adventures. Energia dos combos em pixels inteiros.
Uso: python tools/estudio/combo_v010.py PASTA_NOVA
O atlas e o índice de cortes são destinados a assets/combo_v010/.
Rotinas de raster e cores do energia_v009, novas trajetórias por tipo.
"""
import json
import sys,struct,zlib
from math import sin,cos,pi,tau,hypot
from pathlib import Path
import numpy as np

W,H=352,144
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
ox=140

def stroke(path,r,colors=(2,4,5,7)):
    # The silhouette follows the motion, not a circular glow.
    normals=[]
    for j,(x,y) in enumerate(path):
        a,b=path[max(0,j-1)]
        u,v=path[min(len(path)-1,j+1)]
        d=max(.01,hypot(u-a,v-b))
        t=j/(len(path)-1)
        w=r*(sin(pi*t)**.63)*(.62+.63*t)
        normals.append(((b-v)*w/d,(u-a)*w/d))
    for c,k in zip(colors,(1.18,1,.68,.26)):
        pa=[(x+dx*k,y+dy*k) for (x,y),(dx,dy) in zip(path,normals)]
        pb=[(x-dx*k*.7,y-dy*k*.7) for (x,y),(dx,dy) in zip(path,normals)]
        ribbon(c,pa,pb)

def curve(cx,cy,rx,ry,a,b,r,tilt=0):
    def pt(t,off=0):
        x=(rx+off)*cos(t)
        return cx+x,cy+(ry+off)*sin(t)+x*tilt
    stroke([pt(t) for t in np.linspace(a,b,26)],r)
    if r>3:
        stroke([pt(t,r+2) for t in np.linspace(.75*a+.25*b,.17*a+.83*b,13)],1.55,(3,4,5,6))
    return pt(b)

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

def atlas_art(m,weapon,i):
    h=(.72,1,.86,.62,.38,.25)[i]
    t=(.28,.58,.78,.88,.96,1)[i]
    u=i/5
    heavy=m.startswith('f')
    w=5.3 if heavy else 3.35
    # Attacks above the character always stay out of the face.
    if m in ('spin','ride','special'):
        radius={'special':82,'spin':64,'ride':69}[m]
        for j in range(2):
            a=.08+pi*j+.63*u
            x,y=curve(0,-24,radius*t,15+6*t,a,a+2.05,h*(4.9 if m=='special' else 3.9),-.05)
            ray(6,x,y,6*h)
            if m=='special':
                ray(6+j,x*.81,y-8,5*h)
                chip(5,-x*.86,y-5,6,1,1.4)
    elif m=='shout':
        for j in range(9):
            a=j*tau/9
            x,y=cos(a),sin(a)
            if abs(x)<.47 and y<0:continue
            d=18+t*34
            streak(x*d,-24+y*d*.7,x*15*h,y*11*h,4*h)
            if j%2 and i<5:ray(6,x*d*1.16,-24+y*d*.81,6*h)
        for s in (-1,1):glint(24*s,-54-u*21,8*h)
    elif m=='drop':
        for s in (-1,1):
            for j in range(2):
                x=s*(16+7*j)
                y=-12+16*t-j*11
                streak(x,y,2*s,(26-9*j)*(.55+h*.42),(4-j)*h)
                chip(6,x+s*3,y-22,0,5,1.5)
    elif m=='land':
        for s in (-1,1):
            for j in range(3):
                x=s*(9+t*(8+12*j))
                v=(19-j*4)*h
                for c,k in [(2,1.16),(4,1),(5,.77),(7,.46)]:
                    poly(c,[(x-7*s,2),(x+s*j*6*k,-v*k),(x+s*3,-v*k*.25),(x+s*14,-v*k*.52),(x+8*s,2)])
                chip(6,x+6*s,-v-5*u,3*s,-3,1.45)
            streak(s*(15+38*t),2,22*s*h,0,3*h)
    elif m in ('m1','m6','m7','dash','airkick'):
        y={'m1':-28,'m6':-27,'m7':-9,'dash':-9,'airkick':-14}[m]
        x=35+14*t+(6 if m=='airkick' else 0)
        for j in (-1,1):
            streak(x-9,y+j*5,12*h,-j*2,3.6*h)
        ray(6,x,y,5*h)
        if m in ('dash','airkick','m6'):
            for j in (0,1):chip(5,-23-i*3,y+j*6,-17,0,2*h)
    elif m in ('m2','m3','m5','s2'):
        up=m in ('m5','s2')
        x,y=curve(7,-27 if up else -19,33 if up else 34,41 if up else 22,
                  .88-1.1*u,.49-t*(2.02 if up else 1.68),h*(6 if m=='s2' else 4.2),-.09)
        if m=='m3': chip(5,23,-18,9,-3,2)
        ray(6,x,y,6*h)
        chip(5,32,y+4,4,-5,1.5)
    elif m in ('m4','s1'):
        x,y=curve(5,-18,41,32,-1.0+1.38*u,-.32+1.20*t,6.2*h)
        flakes(x,y,13+u*6,5)
        if i<4:ray(6,x,y,8*h)
    elif m=='thrust':
        x=55+34*t
        streak(x-13,-24,32*h,0,4*h)
        for j in (-1,1):chip(5,x-7,-24+6*j,12,0,1.5)
    elif m.startswith('water'):
        dy=-13 if m=='water_up' else 0
        x,y=31+20*t,-28+dy*t
        for j in (-1,0,1):
            chip(4,x,y+6*j*t,14*h,(dy+7*j)*.5*h,3*h)
            chip(6,x,y+6*j*t,9*h,(dy+7*j)*.32*h,1.5*h)
        flakes(x+6,y,13,6 if 'big' in m else 4)
    elif m=='bite':
        x=(59 if weapon=='loba' else 15)+14*t
        y=-38 if weapon=='loba' else -15
        for s in (-1,1):
            for j in (0,1):
                px=x+j*7
                py=y+s*(9*(1-t)+3)
                chip(4,px,py,5,-s*7*h,2.9*h)
                chip(6,px,py,3,-s*5*h,1.5*h)
    elif m in ('leap','moon','star','howl'):
        x=61 if weapon=='loba' else 20
        y=-45 if weapon=='loba' else -18
        if m=='howl':
            for j in range(2):
                curve(x,-56 if weapon=='loba' else -29,10+t*37-j*9,11+t*12-j*5,-1.09,.84,3.5*h)
        elif m=='moon':
            curve(x+4,y,29,22,-1.8+.87*u,-1.3+2.66*t,7*h)
            ray(6,x+30,y,6*h)
        elif m=='star':
            glint(x+18,y,14*h)
            flakes(x+18,y,18*t,6)
        else:
            for j in range(3):streak(-x*.82-j*6,y+6*j,16,3,2.8*h)
            curve(x,y,20,15,-1.2,-.58+t*1.67,3.8*h)
    elif weapon=='patas':
        for j in range(3):
            curve(21+6*j,-26,17,22,-1.34+u*.6,-.74+t*1.94,h*(2.7 if heavy else 2.1),.19)
    elif weapon=='lapis':
        x,y=curve(8,-17,50,23,-.63+u*.72,.18+.74*t,h*(5 if heavy else 3.5))
        streak(x-8,y,10*h,1,2*h)
    elif weapon=='sombrinha':
        for j in range(3 if heavy else 2):
            a=-1.07+j*.73
            curve(25,-21,22+t*22,28,a,a+.72,w*h)
            ray(6,25+cos(a)*(22+t*22),-21+sin(a)*28,h*4)
    elif weapon=='corda':
        y=-30 if m!='x2' else -50
        x=49+22*t
        stroke([(j,y+4*sin(j*.17-i*.85)) for j in range(27,int(x),2)],h*w*.78)
        ray(6,x,y,7*h)
        if heavy:flakes(x,y,15,4)
    elif weapon=='varinha':
        x=37 if not heavy else 31
        y=-27 if not heavy else -51
        if m in ('x2','x3','f2','f3'):x,y=21,-65
        if m=='f4':x,y=32,-43
        glint(x,y,(10 if heavy else 7)*h)
        flakes(x,y,8+11*t,7 if heavy else 5,.21*i)
    elif weapon=='guitarra':
        y=-26
        x=26+23*t
        stroke([(x-8,y),(x,y-2),(x+6,y-12*h),(x+10,y+12*h),(x+16,y-2),(x+24,y)],3.8*h)
        chip(5,x+5,y-17,4,-2,3*h)
        chip(6,x+8,y-21,0,-7,1.6*h)
    else:
        # Pencil and sickle carve a single pale edge in the attack direction.
        reverse=m in ('x2','f2')
        a=1 if reverse else -1
        x,y=curve(11,-21,54 if not heavy else 63,37,a*(1.4-.84*u),a*(.93-1.6*t),w*h)
        ray(6,x,y,5*h)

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
                if m in ('x2','x3','f2','f3','f4') and weapon!='varinha':
                    dy=-8 if m.endswith('2') else 4
                    canvas=np.roll(canvas,dy,0)
                if m in ('x3','f4'):
                    ray(6,46+2*i,-20-i,6-i)
                    chip(5,49+3*i,-9,4,2,2)
                # Break the back arc around the head and leave the target visible.
                if m in ('spin','special','ride'):
                    canvas[0:87,ox-16:ox+17]=0
                if m in ('m1','m6'):
                    canvas[:87,ox-20:ox+24]=0
                if m.startswith('water') or m in ('shout','s2','m5','m4','s1'):
                    canvas[45:90,ox-18:ox+20]=0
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
                parts.append((h,w,key,i,int(x)-ox,int(y)-112,colors[cut]))
    width=2048
    atlas=np.zeros((4096,width,4),np.uint8)
    x,y,band=1,1,0
    for h,w,k,i,dx,dy,pixels in sorted(parts,key=lambda a:-a[0]):
        if x+w>=width:x,y,band=1,y+band+2,0
        band=max(h,band)
        atlas[y:y+h,x:x+w]=pixels
        info[k][i]=[x,y,w,h,dx,dy]
        x+=w+2
    atlas=atlas[:y+band+1]
    print('COMBO',len(info),len(parts),atlas.shape)
    folder.mkdir(parents=True,exist_ok=False)
    png(folder/'golpes.png',atlas)
    (folder/'golpes.json').write_text(json.dumps(info,separators=(',',':')),encoding='utf8')

if __name__=='__main__':
    chips_to_png(Path(sys.argv[1]))
