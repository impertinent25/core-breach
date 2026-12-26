"""Blender 5.3 -b --factory-startup -t 2 -P despertar_v013.py -- NOVA_PASTA [piloto]
Copiar aura, estrela, lua e impacto para assets/despertar. O relógio do jogo
controla os 4 quadros de despertar e o ciclo de oito quadros por roupa.
Usa a biblioteca de motivos vetoriais do passos_v012 integrada neste arquivo.
"""
import bpy, os, sys, zlib, struct
import numpy as np
from math import sin,cos,tau,pi
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:]
out=Path(os.getenv("MARIA_FLOR_OUT",args[0])).resolve()
out.mkdir(parents=True,exist_ok=False)
pilot='piloto' in args
def png(path,rgba):
    def chunk(k,b):
        return struct.pack('>I',len(b))+k+b+struct.pack('>I',zlib.crc32(k+b))
    h,w=rgba.shape[:2]
    data=b''.join(b'\0'+row.tobytes() for row in rgba)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>2I5B',w,h,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(data,9))+chunk(b'IEND',b''))
# Tons: contorno, sombra, principal, reflexo, luz, detalhe
looks="""festa 48224c ae315b ff6798 ffc983 fff7ce 59dbf4
bailarina 6b2b69 c84d8a f68abe ffd0ec fff9f1 bfa6ff
joaninha 31173e 931e46 ff4245 ff9668 fff9b3 532451
borboleta 281755 3c44a4 368cfd 5fefff fffff2 ff80df
bombeira 542245 c73824 fc6923 ffcc48 fffacc 78dfff
doutora 4b2357 ad2965 ff4777 ffaaa7 ffffe4 5aefeb
elfa 153743 136756 4bce71 c1f764 fffbd0 ffdc72
pirata 322041 963d37 e6781b ffc444 fff1a5 833467
dinossaura 173848 23824d 54d954 ccfa4d fff8ce ff8252
fada 4b256b 852ba4 e464ff ffafeb ffffc4 5af4ef
sereia 23346b 105fa3 12bec7 80ffeb fffff1 ed87ec
unicornio 55277b aa65fd ff91ca ffd865 fffce5 7afcff
heroina 411850 b52159 fd393b ffab26 ffffbc 5fd3ff
cavaleira 25225a 525391 76a4df bce8ff fffffc ff995f
astronauta 30215b 3948af 328dff 6bfff4 fffbea ff944f
rainha 49244b c35e2b f8af28 ffe45c fffad6 ff5288
zumbizinha 323245 2a7859 88cb41 dbfc6b fffcdf fa82bc
abobora 472144 be3925 ff7917 ffcc2d fff6ac 8eed65
gata 311a52 662184 a652db ff86e3 fffbcf a8fd70
mumia 48304a 965443 d79a66 ffda9b fff7d0 69f9ef
esqueletinha 291955 5b53aa 9d95e0 e5edff fffff4 ff77bd
vodu 472245 9c4a58 ee8762 ffc875 fff5bf ff526e
aranha 301949 652884 a55ce7 e4abff fffff5 ff5987
vampirinha 321545 86154d e62e58 ff6f87 fff9db c08bff
diabinha 451745 a91d42 ff432e ff9c29 fff4a0 f861b1
lobisomem 27214a 455392 8b8ff2 ccdbff fffde6 ff829f
frankenstina 233143 137764 41e89d affc7e ffffcb b893ff
polvo 231950 5033ad 455ef2 42dff5 eaffff f28be4
medusa 203747 197350 56d955 bfff62 ffffcf ff8b48
noiva 2e2666 5559bd 85bbff a5fcff ffffff f590ff
ceifadora 301747 692897 a959e9 d49fff fffeeb 69f4ec""".splitlines()
look_id={line.split()[0]:i for i,line in enumerate(looks)}
if pilot: looks=[looks[i] for i in [0,11,14,22]]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.engine="CYCLES"
sc.cycles.samples=1
sc.cycles.use_denoising=False
sc.cycles.pixel_filter_type='BOX'
sc.render.film_transparent=True
sc.view_settings.view_transform="Standard"
sc.render.resolution_x=224
sc.render.resolution_y=84*len(looks)+72
sc.render.resolution_percentage=100
sc.render.fps=16
sc.frame_end=12
cam=bpy.data.cameras.new('Grade 1px')
cam.type='ORTHO'
cam.ortho_scale=max(224,sc.render.resolution_y)
sc.camera=bpy.data.objects.new("Ortogonal",cam)
sc.collection.objects.link(sc.camera)
sc.camera.location=(112,-sc.render.resolution_y/2,75)
ink=bpy.data.materials.new("Tinta")
ink.use_nodes=True
nodes=ink.node_tree.nodes
links=ink.node_tree.links
src=nodes.new("ShaderNodeAttribute")
src.attribute_name="Tom"
em=nodes.new("ShaderNodeEmission")
links.new(src.outputs[0],em.inputs[0])
links.new(em.outputs[0],nodes.get("Material Output").inputs[0])
sc.world=bpy.data.worlds.new('Vazio')
sc.world.color=(0,0,0)
def P(c,*xy):
    if len(xy)<6:return
    pos=len(vs)
    z=len(faces)*.026
    pts=list(zip(xy[::2],xy[1::2]))
    for x,y in pts:vs.append((x,y,z))
    faces.append(tuple(range(pos,len(vs))))
    colors.append(c)
def O(c,x,y,r,b=None,n=14):
    P(c,*[z for i in range(n) for z in (x+r*cos(tau*i/n),y+(b or r)*sin(tau*i/n))])
def spark(c,x,y,r,n=4,q=.37):
    P(c,*[z for i in range(n*2) for z in (x+r*sin(pi*i/n)*(q if i%2 else 1),y+r*cos(pi*i/n)*(q if i%2 else 1))])
def bar(c,x,y,a,b,r):
    t=r/((x-a)**2+(y-b)**2)**.5
    u,v=(b-y)*t,(x-a)*t
    P(c,x+u,y+v,a+u,b+v,a-u,b-v,x-u,y-v)
def finish(label,x,y):
    m=bpy.data.meshes.new(label)
    m.from_pydata(vs,[],faces)
    m.materials.append(ink)
    attr=m.color_attributes.new(name='Tom',type='FLOAT_COLOR',domain='CORNER')
    for f,c in zip(m.polygons,colors):
        for li in f.loop_indices:attr.data[li].color=pal[c]
    ob=bpy.data.objects.new(label,m)
    grp.objects.link(ob)
    ob.location=(x,y,0)
    vs.clear();faces.clear();colors.clear()
    return ob
def mark(i):
    # Insígnias de 18px, construídas com peças de cores sobrepostas
    if i==0:
        for h in [-1,1]:
            P(1,h*9,7,h*8,-5,0,-1,0,2)
            P(2,h*8,6,h*7,-2,0,1)
            bar(3,h*7,4,h*4,3,1)
        spark(4,0,1,5)
    elif i==11:
        spark(1,0,0,11,5,.53);spark(3,0,1,9,5,.51);spark(4,-1,2,5,5,.54)
    elif i==14:
        O(2,0,0,7);O(3,-1,1,5);O(4,-2,3,2)
        P(5,-11,-2,11,6,8,2,-8,-5)
        bar(4,-9,-3,-2,-1,.8)
    elif i==22:
        for a in range(6):
            x,y=cos(a*pi/3),sin(a*pi/3)
            bar(3,0,0,10*x,10*y,.67)
            bar(2,8*x,8*y,8*cos((a+1)*pi/3),8*sin((a+1)*pi/3),.85)
        O(5,0,0,3);O(4,0,1,1.5)
    elif i==1: # pluma
        P(1,-8,-8,-6,2,0,8,9,10,7,1,3,2,5,-1,1,-5,-3,-4,-3,-6)
        P(2,-7,-6,-5,2,1,7,8,9,3,1,1,2,0,-2)
        bar(4,-8,-9,5,6,.95)
    elif i==2:
        O(0,0,0,8);O(0,5,5,5)
        O(2,-1,-1,7);bar(0,-6,-6,4,4,1)
        for x,y in ((-4,1),(1,-4)):O(0,x,y,1.8)
        O(4,5,6,1.5)
    elif i==3:
        for s in [-1,1]:
            P(2,0,-1,s*4,6,s*10,9,s*9,2,s*6,-1,s*8,-4,s*4,-8,0,-4)
            O(3,s*6,3,2);O(5,s*4,-4,2)
        O(0,0,0,1.45,6)
    elif i==4:
        P(2,-1,11,-7,1,-7,-5,-3,-8,3,-8,7,-4,7,1,4,6,2,2)
        O(5,0,-2,5);O(4,-2,0,2)
    elif i==5:
        O(4,0,0,9)
        for a,b in [(6,2.25),(2.25,6)]:P(2,-a,-b,a,-b,a,b,-a,b)
    elif i==6:
        P(1,-8,-7,-7,2,-3,6,10,9,7,-2,2,-7)
        P(2,-7,-6,-6,1,-2,5,9,8)
        bar(3,-9,-8,6,5,1);bar(3,-2,-2,-3,3,.75)
    elif i==7:
        O(1,0,0,9);O(3,0,1,8);O(2,0,1,6)
        spark(4,0,1,5,4,.55);bar(4,-6,5,-2,7,.8)
    elif i==8:
        for s in [-1,0,1]:
            x=s*6; y=6-3*abs(s)
            P(5,x-2,y-3,x,y+4,x+2,y-3)
        P(2,-6,-8,-7,-2,-4,1,4,1,7,-2,6,-8,0,-6);O(3,-2,-2,2)
    elif i==9:
        for s in [-1,1]:
            O(5,s*5,4,4,6);O(2,s*5,-4,3)
        spark(4,0,0,9)
    elif i==10:
        P(2,-10,-7,-8,2,-4,6,0,7,4,6,8,2,9,-1,5,2,1,1,0,-2,5,-4,8,-2,7,-6)
        bar(3,-8,0,-4,5,1.4);O(4,2,7,2.5);O(5,8,6,1.7)
    elif i==12:
        P(3,-2,10,7,10,1,2,8,2,-6,-11,-2,-2,-8,-2)
        P(4,-1,9,4,9,-4,0)
    elif i==13:
        P(2,-8,7,0,10,8,7,7,-3,0,-10,-7,-3)
        P(1,-6,5,0,7,6,5,5,-2,0,-7,-5,-2)
        P(3,0,7,6,5,5,-2,0,-7);spark(4,0,1,5)
    elif i==15:
        P(2,-10,7,-5,2,0,10,5,2,10,7,7,-6,-7,-6)
        bar(3,-7,-4,7,-4,1.4);spark(5,0,0,4,4,.65);O(4,0,1,1)
    elif i==16:
        for x,y,r in [(3,3,6),(-5,-3,4),(6,-6,2)]:
            O(2,x,y,r);O(4,x-r*.35,y+r*.35,r*.32)
    elif i==17:
        bar(5,1,4,3,10,1.8)
        for s in [-1,1]:
            O(2,s*4,-1,5,7)
            P(0,s*2,0,s*6,3,s*6,-1)
        bar(1,-3,-4,3,-4,.95)
    elif i==18:
        P(0,-9,9,-3,5,3,5,9,9,8,-4,4,-7,-4,-7,-8,-4)
        for s in [-1,1]:
            O(5,s*4,0,2,1.7);P(2,s*7,6,s*4,4,s*7,3)
        O(3,0,-3,1.35)
    elif i==19:
        O(1,0,0,9);bar(3,-8,2,8,6,2.15);bar(4,-7,-5,7,-2,2)
        O(5,3,1,1.6);O(5,-3,0,1.6)
    elif i==20:
        bar(3,-5,-4,5,4,2.3)
        for s in [-1,1]:
            for x,y in [(4,6),(7,3)]:O(4,s*x,s*y,3)
    elif i==21:
        O(1,0,0,9);O(3,0,0,7)
        for s in [-1,1]:
            for t in [-1,1]:O(0,s*2.8,t*2.8,1.7)
            bar(5,s*3,-3,-s*3,3,1)
    elif i==23:
        for s in [-1,1]:
            P(0,0,-6,s*3,4,s*8,6,s*11,3,s*8,2,s*8,-2,s*5,-1,s*3,-4)
            P(2,s*2,-1,s*4,3,s*9,4,s*6,2,s*5,0)
        O(1,0,1,3,5)
        for s in [-1,1]:O(4,s*1.5,2,1)
    elif i==24:
        P(2,-8,7,-3,1,-3,11,4,4,4,0,8,5,8,-4,3,-9,-4,-9,-8,-4)
        P(3,-5,-3,0,4,1,-2,4,0,3,-7,-3,-7)
        O(4,0,-5,2)
    elif i==25:
        for s in [-1,0,1]:O(3,s*6,6-abs(s)*2,2.3,3.4)
        O(2,0,-4,6,4.6);O(4,-2,-3,2)
    elif i==26:
        bar(2,-6,-3,6,3,3)
        for s in [-1,1]:
            bar(3,s*4,6*s,s*8,0,1.8)
        bar(4,-2,-3,-4,2,.87);bar(4,2,-1,0,4,.87)
    elif i==27:
        O(2,0,2,8)
        for j in range(4):
            x=-6+j*4
            bar(2,x,0,x+sin(j*2)*2,-8+cos(j)*2,1.6)
        for s in [-1,1]:O(4,s*3,2,1.8,2.5)
        O(5,0,-2,1.6)
    elif i==28:
        P(2,-7,-9,-2,-5,3,-6,4,-3,-7,1,-7,7,-1,9,2,8,2,4,-3,5,-4,3,7,0,7,-6,2,-9)
        O(3,3,6,5,4);O(0,4,7,1.5);bar(5,7,5,11,4,.9)
    elif i==29:
        P(3,-7,3,-5,7,0,9,6,7,8,3,7,-5,3,-8,0,-4,-4,-8,-8,-5)
        for s in [-1,1]:O(1,s*3,2,1.5,2.2)
        O(5,-6,7,3);O(4,-6,7,1.3)
    elif i==30:
        P(2,1,10,-6,8,-9,3,-9,-4,-4,-8,3,-9,9,-4,3,-5,-2,-2,-3,4)
        bar(3,-8,3,-7,-4,1);spark(5,5,3,5)
def pose(label,x,y,f):
    ob=finish(label,x,y)
    for key,b in [(1,True),(f+1,False),(f+2,True)]:
        ob.hide_render=b;ob.hide_viewport=b
        for path in ('hide_render','hide_viewport'):ob.keyframe_insert(path,frame=key)
def color(hexes):
    def lin(a):return ((a/255+.055)/1.055)**2.4
    return [(*map(lin,bytes.fromhex(h)),1) for h in hexes]
def blade(c,x,y,dx,dy,w):
    k=w/max(.1,(dx*dx+dy*dy)**.5)
    a,b=dy*k,-dx*k
    P(c,x,y,x+dx*.52+a,y+dy*.52+b,x+dx,y+dy,x+dx*.35-a,y+dy*.35-b)
def stars(f):
    a=f*tau/8
    for j in range(-2,3):
        x=j*4
        blade(2 if j%2 else 5,x,0,sin(a+j)*5,27-abs(j)*3+4*sin(a+j),3.7)
    for j in range(4):
        spark(4,(-1 if j%2 else 1)*(14+3*sin(a)),19+11*cos(a+1.6*j),3)
    for c,r in [(1,16),(3,14),(4,10)]:
        P(c,*[v for j in range(10) for v in (sin(pi*j/5+sin(a)*.33)*r*(.56 if j%2 else 1),-cos(pi*j/5+sin(a)*.33)*r*(.56 if j%2 else 1))])
    spark(2,0,0,6)
def moon(f):
    a=f*tau/8
    # Onda de luar com silhueta lupina e duas orelhas ao vento.
    for j in range(6):
        h=-16+6*j
        blade(2 if j%2 else 5,13,h,-42+4*sin(a+j),sin(a+5*j)*6,3)
    for c,r in [(2,31),(3,29),(4,26)]:
        pts=[(r*cos(j*.13),r*sin(j*.13)) for j in range(-9,10)]
        pts+=[(r*cos(j*.13)-5*cos(j*.145),r*sin(j*.13)) for j in range(9,-10,-1)]
        P(c,*[v for xy in pts for v in xy])
    P(1,-20,14,-10,16,-13,26,1,17,6,21,9,11,15,5,23,3,21,-4,10,-7,15,-12,0,-11,-9,-20,-8,-10,-23,-13,-17,-3,-26,-3,-17,6,-23,8)
    P(3,-21,9,-9,11,-10,23,1,14,5,17,6,10,14,3,21,2,20,-2,7,-3,-8,-15,-4,-5,-17,-9,-13,1,-21,0,-11,7)
    P(2,-7,18,-1,13,-6,10)
    P(4,-17,0,0,7,10,1,19,-1,3,-2,-4,-7,-2,0)
    P(1,1,8,11,5,7,2,4,3);O(5,7,5,1.7);O(1,20,2,2.4)
    spark(4,-23,13+3*sin(a),5);spark(5,9,-18+3*cos(a),4)
def burst(f):
    t=f/7
    r=8+21*t
    for j in range(11):
        a=(j+.3)*pi/11
        x=cos(a)*r
        y=sin(a)*r*(1-.5*t*t)+1
        if f<6:
            blade(2+j%3,x*t,y*t,x*(1-t),y*(1-t),3.7*(1-t))
        spark(3+j%2,x,y,(1-.7*t)*(3+j%3))
    if f<6:spark(4,0,4,(1-t)*14,6)
vs=[];faces=[];colors=[]
grp=bpy.data.collections.new("Projéteis e impacto")
sc.collection.children.link(grp)
for ix,func in enumerate([stars,moon,burst]):
    pal=color(('251655 423697 426bf7 7bd9ff fffffd 55ffed' if ix==1 else '562049 9e2758 fc692f ffdb3c ffffe7 ff75a3').split())
    for f in range(8):
        func(f)
        pose(func.__name__,ix*72+36,-len(looks)*84-36,f)
def corona(i,f):
    # Arcos facetados, folhas, faíscas e penas. O centro fica livre.
    a=tau*(f-4)/8
    k=[.15,.49,.84,1.09][f] if f<4 else 1
    for s in [-1,1]:
        y0=16+2*sin(a+s)
        for j in range(3+i%3):
            t=j/(2+i%3)
            am=cos(a+.63*j)
            x=29+10*sin(t*pi)+am*2
            y=6+39*t+am*2
            if i in (1,3,6,9,11,18,23,29):
                x+=7*t
                y+=9*t
            if i in (4,8,16,17,20,24,26):x+=4*(-1)**j
            if i in (5,7,10,14,21,27):y+=5*sin(t*tau+a)
            if i in (0,5,11,15,21):x+=sin(t*pi)*3;y+=t*6
            if i in (12,13,22,25,30):y+=6*(1-t);x+=6*cos(5*t)
            if i in (18,23,24,27,28):x+=5*sin(9*t+a);y+=5*cos(6*t+a)
            x*=k*s;y*=k
            sx=s*(9+t*5)*k
            sy=(13+5*t)*k
            w=(3.6+1.9*sin(t*pi))*k
            c=[2,5,3][j%3]
            blade(1,sx,sy,x-sx,y-sy,w+1.3)
            blade(c,sx,sy+1,x-sx,y-sy,w)
            blade(4,sx,sy+2,(x-sx)*.8,(y-sy)*.87,w*.24)
            if i in (2,5,7,10,16,21,27):
                O(c,x,y,3*k);O(4,x-s,y+1,k)
            elif i in (1,3,6,9,11,18,23,29):
                blade(3,x*.79,y*.85,s*5,7,1.6*k)
            elif i in (4,8,12,17,20,24,26):
                blade(3,x*.8,y*.7,s*2,9+4*t,1.7*k)
        for j in range(4):
            t=((f+3*j+i)%8)/8
            x=s*(30+sin(t*6+j)*7+6*j%7)*k
            y=(5+55*t)*k
            spark(3+j%2,x,y,1+3*sin(t*pi))
        for j in range(3):
            x=s*(17+j*9)*k
            blade(4 if j==1 else 3,x,1,s*(10-j*2)*k,(j+1)*1.3,1.3)
        if f in (1,2,3):
            for j in range(5):
                b=j*pi/9
                blade(4,s*14,11,s*cos(b)*34*k,sin(b)*46*k,1.8 if f<3 else .7)
for row,look in enumerate(looks):
    name,*hexes=look.split()
    i=look_id[name]
    pal=color(hexes)
    grp=bpy.data.collections.new(name)
    sc.collection.children.link(grp)
    y=-row*84-73
    for f in range(12):
        corona(i,f)
        pose("Asas • "+name,56,y,f)
    for j in [-1,1]:
        mark(i)
        ob=finish('Brasão • '+name,168,y)
        for f in range(12):
            a=(f-4)*tau/8+j
            k=[.12,.38,.74,1.05][f] if f<4 else .86+.06*sin(a)
            x=35+4*sin(a)
            h=39+6*sin(a+1.5)
            ob.location=(168+j*x*min(1,k*1.4),y+h*min(1,k*1.4),5)
            ob.scale=(k,k,1)
            ob.rotation_euler=(.2*cos(a),.18*sin(a),sin(a)*.21)
            for path in ('location','scale','rotation_euler'):ob.keyframe_insert(path,frame=f+1)
sc.frame_set(7)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Despertar.blend'),compress=True)
frames=[]
for f in range(12):
    sc.frame_set(f+1)
    sc.render.filepath=str(out/f'{f}.png')
    bpy.ops.render.render(write_still=True)
    pic=bpy.data.images.load(sc.render.filepath)
    data=np.empty(224*(84*len(looks)+72)*4,np.float32)
    pic.pixels.foreach_get(data)
    pix=data.reshape(-1,224,4)[::-1]
    a=pix[:,:,3]>0.5
    rgb=np.clip(1.055*np.maximum(0,pix[:,:,:3])**(1/2.4)-.055,0,1)
    rgba=np.zeros_like(pix,dtype=np.uint8)
    rgba[a,:3]=np.rint(rgb[a]*255)
    rgba[a,3]=255
    mask=sum(np.roll(a,s,axis=j).astype(int) for j in [0,1] for s in [1,-1])
    for row,look in enumerate(looks):
        b=slice(row*84,row*84+84)
        rgba[b][(~a[b])&(mask[b]>0)]=[*bytes.fromhex(look.split()[1]),215]
    top=rgba[:-72,112:]
    base=rgba[:-72,:112].copy()
    base[top[:,:,3]>0]=top[top[:,:,3]>0]
    rgba[-72:][(~a[-72:])&(mask[-72:]>0)]=[39,22,75,222]
    frames.append((base.reshape(-1,84,112,4),rgba[-72:]))
def save(mode,cells):
    n,h,k,w,_=cells.shape
    png(out/(mode+'.png'),cells.reshape(-1,w*k,4))
    for i in range(n):
        assert not(cells[i,[0,-1],:,:,3].any() or cells[i,:,:,[0,-1],3].any()),(mode,i)
        assert len({cells[i,:,f].tobytes() for f in range(k)})==k
    print(mode,n,k,'sem cortes')
for j,name in enumerate(('estrela','lua','impacto')):
    save(name,np.stack([p[:,72*j:72*j+72] for _,p in frames[:8]],axis=1)[None])
save('aura',np.stack([p for p,_ in frames],axis=2))
