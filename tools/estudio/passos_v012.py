"""Blender 5.3 -b --factory-startup -t 2 -P passos_v012.py -- NOVA_PASTA [piloto]
Uma régua de poses, 31 faixas independentes de efeitos, 8 chaves em cada canal.
A câmera usa 1 unidade por pixel. Copiar corrida.png e esquiva.png para assets/passos.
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
sc.render.resolution_x=352
sc.render.resolution_y=80*len(looks)
sc.render.resolution_percentage=100
sc.render.fps=22
sc.frame_end=8
cam=bpy.data.cameras.new('Grade 1px')
cam.type='ORTHO'
cam.ortho_scale=max(352,sc.render.resolution_y)
sc.camera=bpy.data.objects.new("Ortogonal",cam)
sc.collection.objects.link(sc.camera)
sc.camera.location=(176,-sc.render.resolution_y/2,75)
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
def stream(i,f,d):
    # Tempo e arcos independentes para cada família
    a=tau*f/8
    k=[.4,.74,1,1,1,.86,.60,.31][f] if d else .45+.07*sin(a*2)
    length=([29,47,61,68,72,74,77,78][f] if d else 33+3*sin(a*2))
    start=([3,4,6,9,12,19,34,55][f] if d else 4)
    for j,c in enumerate(map(int,patterns[i])):
        pts=[]
        g=j-(len(patterns[i])-1)/2
        for m in range(15):
            t=m/14
            x=start+(length-start)*(t+(.06*abs(g)+.027*sin(j+i+a))*(1-t))*(.96-.09*abs(g)+.04*sin(j*2+a*2))
            y=10+4*cos(a)*.5+7*t+g*7*(.4+t)
            if i in (2,3,9,18,23,29):
                y+=sin(5*t+a+j)*6+8*t*t
            elif i in (1,6,10,11,19,27,28):
                y+=sin(6*t-a+j*.45)*6+12*t*(1-t)
            elif i in (0,7,12,13,14,15,25,30):
                y+=14*t*t+cos(a+t*4)*2
            elif i in (4,8,16,17,20,21,22,24,26):
                y+=((m+j+f)%3-1)*t*7
            if i in (16,17,18,23,29): y+=g*sin(pi*t)*10+8*t
            if i in (14,26):y=(12+g*4*(.3+2*t)+t*sin(m+i+f)*3)*(1 if d else .97)
            if i in (1,6,10,19,21,27,28):y+=g*8*cos(7*t+a)
            if i in (3,8,13,25,30):y+=t*t*12
            r=(.4+(.95-t)*3.1+sin(t*pi)*1.5)*k
            if i in (14,4,24,26):r*=1+.39*sin(m*4+j+a*3)
            if i in (1,3,6,10,16,18,20,21,23,27,29):r*=.66+.64*sin(t*8+j+a)
            if m in (0,14):r=.08
            if i in (9,17,25,27,30) and 10<=m<=13:r*=max(.05,.76+.68*cos(j*3+m*2+a))
            if i in (5,7,12,13,15,20,21):r*=.75+.25*sin(m*1.5+a+g)
            pts.append((-x,max(5,y if d else y*.44),r))
        for layer,bias in ((1,-.75),(c,.1),(4,.52)):
            if not d and layer==1:continue
            if layer==4 and (g!=0 and i!=14):continue
            edge=[(x,y+r*(bias+1 if layer!=4 else bias)) for x,y,r in pts]
            edge.extend((x,y+r*(bias-.82 if layer!=4 else bias-.5)) for x,y,r in reversed(pts))
            P(layer,*[z for pair in edge for z in pair])
    for j in range(8 if d else 3):
        u=((f+3*j)%8)/8
        x=-(start+u*(length-start)*.97)
        y=(7+((sin(j*3.4+i)+1)*11+u*16)) if d else (2+((j*7+i)%10)+u*5)
        r=(.7+1.8*sin(u*pi))*k
        if j%3==1 and i in (2,4,10,16,17,21,27,28):
            O(2,x,y,r*1.65); O(4,x-.35*r,y+.45*r,.76*r)
        elif j%3==1 and i in (1,3,6,18,23,25,29):
            P(3,x-2*r,y+2*r,x-.2*r,y+1.5*r,x+1.5*r,y-r,x-r,y)
        elif j%3==1:spark(4,x,y,2.1*r)
        else:P(5 if j%2 else 3,x-1.8*r,y,x+.5*r,y+r,x+2*r,y,x,y-r)
patterns=['235','523','25','253','235','52','235','23','25','253','523','125','235','32','235','23','25','25','25','343','32','25','23','512','235','333','53','253','23','532','25']
vs=[];faces=[];colors=[]
for row,look in enumerate(looks):
    name,*hexes=look.split()
    i=look_id[name]
    def lin(a):return ((a/255+.055)/1.055)**2.4
    pal=[(*map(lin,bytes.fromhex(h)),1) for h in hexes]
    grp=bpy.data.collections.new(name)
    sc.collection.children.link(grp)
    for d in [0,1]:
        x=152 if d else 53
        y=-row*80-62 if d else -row*80-34
        label=('Esquiva' if d else 'Passo')+' • '+name
        for f in range(8):
            stream(i,f,d)
            ob=finish(label,x,y)
            for key,b in [(1,True),(f+1,False),(f+2,True)]:
                ob.hide_render=b;ob.hide_viewport=b
                for path in ('hide_render','hide_viewport'):ob.keyframe_insert(path,frame=key)
        for j in range(2 if d else 1):
            mark(i)
            ob=finish(label+' • símbolo',x,y)
            for f in range(8):
                u=(f+4*j)%8/8
                if d:
                    dx=[18,27,36,46,54,61,68,75][f]+(3-f)*j
                    h=23+13*sin(f*pi/10)+6*sin(f*.65+i) if not j else 9+4*sin(f*.64+i)
                    k=[.56,.9,1.13,1,.93,.84,.59,.29][f]*(.52 if j else 1)
                else:
                    dx=11+34*u
                    h=8+11*u+4*sin(pi*u)+2*sin(i*u)
                    k=.18+.46*sin(u*pi)
                ob.location=(176+x-dx,y+h,5)
                ob.scale=(k,k,1)
                ob.rotation_euler=(.16*cos(u*tau),.22*sin(u*tau),sin(tau*u+i)*.42)
                for path in ('location','scale','rotation_euler'):ob.keyframe_insert(path,frame=f+1)
sc.frame_set(3)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Passos.blend'),compress=True)
frames=[]
for f in range(8):
    sc.frame_set(f+1)
    sc.render.filepath=str(out/f'{f}.png')
    bpy.ops.render.render(write_still=True)
    pic=bpy.data.images.load(sc.render.filepath)
    data=np.empty(352*80*len(looks)*4,np.float32)
    pic.pixels.foreach_get(data)
    pix=data.reshape(-1,352,4)[::-1]
    a=pix[:,:,3]>0.5
    rgb=np.clip(1.055*np.maximum(0,pix[:,:,:3])**(1/2.4)-.055,0,1)
    rgba=np.zeros_like(pix,dtype=np.uint8)
    rgba[a,:3]=np.rint(rgb[a]*255)
    rgba[a,3]=255
    mask=sum(np.roll(a,s,axis=j).astype(int) for j in [0,1] for s in [1,-1])
    for row,look in enumerate(looks):
        b=slice(row*80,row*80+80)
        rgba[b][(~a[b])&(mask[b]>0)]=[*bytes.fromhex(look.split()[1]),215]
    top=rgba[:,176:]
    base=rgba[:,:176].copy()
    base[top[:,:,3]>0]=top[top[:,:,3]>0]
    frames.append(base.reshape(-1,80,176,4))
for mode,l,h,w in [('corrida',0,40,64),('esquiva',64,72,112)]:
    sheet=np.concatenate([pic[:,:h,l:l+w] for pic in frames],axis=2).reshape(-1,8*w,4)
    png(out/(mode+'.png'),sheet)
    cells=sheet.reshape(-1,h,8,w,4)
    assert np.all(cells[:,:,:,:,3].sum((1,3))>0)
    for i in range(len(cells)):
        assert not(cells[i,[0,-1],:,:,3].any() or cells[i,:,:,[0,-1],3].any()),(mode,i)
        assert len({cells[i,:,f].tobytes() for f in range(8)})==8
    print(mode,len(looks),'temas, sem cortes, quadros distintos')
