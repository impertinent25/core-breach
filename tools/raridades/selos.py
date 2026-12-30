"""Blender 5.3, Python integrado. As coordenadas do palco estão em pixels da câmera.
Executar blender -b --factory-startup -t 2 -P selos.py -- <pasta_nova> [--pilot].
Exporta .blend, imagens de câmera e a folha com margem transparente.
"""
from pathlib import Path
import bpy, math, sys, numpy as np, zlib, struct
from math import sin,cos,pi,tau
args=sys.argv[sys.argv.index("--")+1:]
OUT=Path(args[0]).resolve()
OUT.mkdir(parents=True,exist_ok=False)
pilot="--pilot" in args
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.name="Oficina de cristais"
scene.render.engine="CYCLES"
scene.cycles.device="CPU"
scene.cycles.samples=1
scene.cycles.use_denoising=False
scene.cycles.use_adaptive_sampling=False
scene.cycles.pixel_filter_type="BLACKMAN_HARRIS"
scene.cycles.filter_width=.02
scene.cycles.max_bounces=0
scene.render.film_transparent=True
scene.view_settings.view_transform="Standard"
scene.render.image_settings.file_format="PNG"
scene.render.image_settings.color_mode="RGBA"
scene.render.image_settings.color_depth="8"
scene.render.dither_intensity=0
scene.render.resolution_percentage=100
scene.render.resolution_x=640
scene.render.resolution_y=320
scene.render.fps=16
scene.frame_start=1
scene.frame_end=8
cd=bpy.data.cameras.new("Orto 1 unidade por pixel")
cd.type="ORTHO"
cd.ortho_scale=640
cam=bpy.data.objects.new("Câmera da folha",cd)
scene.collection.objects.link(cam)
cam.location=(320,160,125)
scene.camera=cam

def rgb(h):
    return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def linear(c):
    return c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4
def swatch(color):
    if color in mats:
        return mats[color]
    m=bpy.data.materials.new(color)
    m.use_nodes=True
    m.node_tree.nodes.clear()
    out=m.node_tree.nodes.new("ShaderNodeOutputMaterial")
    src=m.node_tree.nodes.new("ShaderNodeEmission")
    src.location=(-180,0)
    c=tuple(linear(i) for i in rgb(color))+(1,)
    m.diffuse_color=c
    src.inputs[0].default_value=c
    m.node_tree.links.new(src.outputs[0],out.inputs["Surface"])
    mats[color]=m
    return m
mats={}
PEARL=("744469","da8976","ffdda1","fff9e6")
JADE=("135163","0d9287","5ee78c","c5ffb8")
BLUE=("352565","1861b7","60caff","caffff")
PURPLE=("542466","aa42cb","e99bff","fff3ff")
GOLD=("9a3932","ed821f","ffd541","fff1ab")
ROSE=("942e66","dc4271","ff88ad","fff4d1")
ICE=("183b7b","127bb9","4cddfa","dcffed")
PAPER=("c15237","ff7449","ffb342","fff6cc")
RANKS=[PEARL,JADE,BLUE,PURPLE,GOLD]
cache={}
def geom(label,shape,band,depth):
    key=(tuple(shape),band,depth)
    if key in cache:
        return cache[key]
    n=len(shape)
    verts=[(x,y,0) for x,y in shape]+[(x*.72,y*.72,depth*.68) for x,y in shape]+[(0,0,depth)]
    faces=[tuple(reversed(range(n)))]
    ids=[0]
    for i,(x,y) in enumerate(shape):
        j=(i+1)%n
        faces.extend([(i,j,j+n,i+n),(i+n,j+n,n*2)])
        light=(y+shape[j][1])-(x+shape[j][0])*.65
        ids.extend([2 if light>0 else 0,3 if light>3 else (2 if light>0 else 1)])
    mesh=bpy.data.meshes.new(label)
    mesh.from_pydata(verts,[],faces)
    for color in band:
        mesh.materials.append(swatch(color))
    for f,i in zip(mesh.polygons,ids):
        f.material_index=i
    mesh.update()
    cache[key]=mesh
    return mesh
def obj(label,shape=None,band=None,parent=None,depth=1.8):
    ob=bpy.data.objects.new(label,geom(label,shape,band,depth) if shape else None)
    group.objects.link(ob)
    if parent:
        ob.parent=parent
    else:
        ob.empty_display_type='PLAIN_AXES'
    return ob
def ellipse(x,y,n=8):
    return [(cos(tau*i/n)*x,sin(tau*i/n)*y) for i in range(n)]
def star(r,points=4):
    return [(cos(pi*i/points+pi/2)*r*(1 if i%2==0 else .39),sin(pi*i/points+pi/2)*r*(1 if i%2==0 else .39)) for i in range(points*2)]
def key(ob,i,x,y,z,scale=1,rz=0,ry=0):
    ob.location=(x,y,z)
    ob.scale=(max(.001,scale),)*3
    ob.rotation_euler=(0,ry,rz)
    for channel in ("location","scale","rotation_euler"):
        ob.keyframe_insert(data_path=channel,frame=i+1)
def part(label,shape,band,at=(0,0,0),parent=None,depth=1.8):
    o=obj(label,shape,band,parent or core,depth)
    o.location=at
    return o
def box(x,y):
    return [(-x,-y),(x,-y),(x,y),(-x,y)]
def icon(k):
    if k=="escudo":
        part("Broquel",[(-7,5),(0,8),(7,5),(6,-3),(0,-9),(-6,-3)],JADE)
        part("Estrela",star(4.8),PEARL,(0,1,3))
    elif k=="suco":
        part("Frasco",ellipse(6,6),ROSE,(0,-2,0))
        part("Rolha",box(3,2),PAPER,(0,5,0))
        part("Fruta",star(4,5),GOLD,(0,-1,3))
    elif k=="bolhas":
        for x,y,r,z in [(-4,3,4,0),(4,4,3,1),(1,-3,5,2)]:
            part("Bolha",ellipse(r,r),ICE,(x,y,z))
            part("Reflexo",ellipse(1.3,1.3,5),PEARL,(x-1,y+1,z+2))
    elif k in ("giz","lapis"):
        giz=k=="giz"
        rod=obj("Pigmento",parent=core)
        rod.rotation_euler.z=-.58
        part("Corpo",box(3,6),ROSE if giz else GOLD,(0,-1,0),rod)
        part("Ponta",[(-3,-1),(3,-1),(0,5)],PAPER if not giz else ROSE,(0,5,0),rod)
        part("Cinta",box(3.3,1.7),JADE if giz else ROSE,(0,-3,2),rod)
    elif k=="pato":
        part("Corpo do pato",ellipse(7,4.6),GOLD,(0,-3,0))
        part("Cabeça",ellipse(4.8,5),GOLD,(-2,3,2))
        part("Bico",ellipse(3.5,2),PAPER,(-6.5,2,3.4))
        part("Olho",ellipse(1.1,1.1),("23122d",)*4,(-3,4,5))
    elif k=="ioio":
        part("Ioiô",ellipse(7.8,7.8,12),PAPER)
        part("Carretel",ellipse(5,5),PURPLE,(0,0,2))
        part("Pino",ellipse(2.6,2.6),GOLD,(0,0,4))
    elif k=="vacina":
        part("Dose",box(7,2.8),JADE)
        part("Cura",box(2.8,7),JADE,(0,0,.2))
        part("Coração",star(2.7),PEARL,(0,0,2))
    else:
        part("Gota",[(-6,-3),(-5,1),(0,9),(5,1),(6,-3),(4,-7),(0,-8),(-4,-7)],ICE)
        part("Luz de água",ellipse(1.7,2.8),PEARL,(-2,-1,2))
names=["escudo","suco","bolhas","giz","pato","ioio","vacina","lapis","agua"]
for level,pal in enumerate(RANKS):
    group=bpy.data.collections.new(["Comum","Incomum","Raro","Épico","Lendário"][level])
    scene.collection.children.link(group)
    for col,k in enumerate(names):
        anchor=obj(k)
        anchor.location=(32+64*col,288-level*64,0)
        core=obj("Selo "+k,parent=anchor)
        icon(k)
        for i,s in enumerate([.3,.70,1.04,1,.96,.74,.42,.12]):
            key(core,i,0,0,6,s*(.76+.09*level),.1*sin(i),.86*cos(i*.56)*(1-i/8))
        if level==1:
            for d in (-1,1):
                leaf=obj("Folha",[(-3,-4),(2,-3),(4,6),(-2,3)],JADE,anchor)
                for i,s in enumerate([.1,.4,.9,1,.94,.75,.5,.08]):
                    key(leaf,i,d*(6+1.65*i),i-3,1,s,-.9*d)
        if level==2:
            for j in range(3):
                o=obj("Agulha",[(-3,-4),(0,-7),(3,-4),(0,8)],BLUE,anchor)
                for i,s in enumerate([.1,.4,.93,1,1,.65,.32,.01]):
                    key(o,i,(j-1)*(6+i),5+i*1.5-(4 if j!=1 else 0),1,s,(1-j)*.76)
        if level==3:
            for d in (-1,1):
                for j in range(3):
                    o=obj("Pétala",[(-4,-2),(-1,-6),(3,-3),(2,6),(-2,4)],PURPLE,anchor)
                    for i,s in enumerate([.2,.6,.92,1,.92,.75,.5,.08]):
                        a=j*1.02+.28+i*.14+(pi if d<0 else 0)
                        key(o,i,cos(a)*(7+1.7*i),sin(a)*(8+1.6*i),1,s,a-.4)
        if level==4:
            for d in (-1,1):
                for j in range(3):
                    o=obj("Asa",[(-6,-2),(0,-3),(7,1),(9,4),(-4,2)],GOLD if j!=1 else PAPER,anchor)
                    for i,s in enumerate([.1,.5,.91,1,.94,1,.54,.12]):
                        key(o,i,(10+i*1.5-j*1.7)*d,4-j*5+sin(i*1.1)*2,1,s,(.35-j*.24)*d,pi if d<0 else 0)
            for j in range(3):
                o=obj("Coroa",[(-3,-4),(3,-4),(2,1),(0,5),(-2,1)],GOLD,anchor)
                for i,s in enumerate([.01,.22,.75,1,.95,1,.6,.05]):
                    key(o,i,(j-1)*6,10+i*.92+(2 if j==1 else 0),1,s,(1-j)*.38)
            band=obj("Diadema",box(8.5,1.5),GOLD,anchor)
            for i,s in enumerate([.01,.22,.75,1,.95,1,.6,.05]):
                key(band,i,0,8+i*.92,3,s)
            jewel=obj("Rubi",ellipse(2.4,2.4,5),ROSE,anchor)
            for i,s in enumerate([.01,.22,.75,1,.95,1,.6,.05]):
                key(jewel,i,0,10+i*.92,5,s)
        for j in range([2,4,5,7,10][level]):
            pin=obj("Faísca",star(3+level*.25) if j%2==0 else ellipse(1.7,3.2,4),pal,anchor)
            for i,s in enumerate([.45,.8,1,.9,.75,.6,.45,.3]):
                a=tau*j/[2,4,5,7,10][level]+.5+level*.16 + i*(.18 if level==3 else .033)
                radius=min(28,5+level*1.9+i*(1+level*.43)+(j%2)*2)
                key(pin,i,cos(a)*radius,sin(a)*radius,3,s*(1 if level else .62),a+i*.1)
group=bpy.data.collections.new("Pata e estrela")
scene.collection.children.link(group)
anchor=obj("Dupla")
anchor.location=(608,288,0)
core=obj("Pata",parent=anchor)
part("Almofada",ellipse(6,4.7),ROSE,(0,-3,0))
for j in range(3):
    part("Dedos",ellipse(2.6,3),ROSE,((j-1)*6,4+(1 if j==1 else 0),0))
twinkle=obj("Estrela da Isis",star(8,5),ICE,anchor)
for i in range(8):
    s=[.52,.79,.98,1,1.1,1,.6,.1][i]
    x=[-23,-11,0,7,8,9,13,18][i]
    key(core,i,x,-2,1,s,.3*cos(i))
    key(twinkle,i,-x,4,4,s,i*.29)
for j in range(8):
    pin=obj("Confete",star(3.2),ROSE if j%2 else ICE,anchor)
    for i in range(8):
        a=tau*j/8+.1*i
        key(pin,i,cos(a)*(7+i*3),sin(a)*(7+i*3),6,[.1,.2,.4,.9,1,.84,.45,.28][i],i*.2)

# Satélites para projéteis e para o refrão final da coroa.
for level in range(1,5):
    group=bpy.data.collections.new("Satélite %d"%level)
    scene.collection.children.link(group)
    anchor=obj("Pista",parent=None)
    anchor.location=(608,288-level*64,0)
    pal=RANKS[level]
    for j in range(level+2):
        shape=star(7.2 if level==4 else 5.5) if j==0 else ellipse(1.9,4.5,4)
        ob=obj("Estilhaço",shape,pal if j%2==0 or level<3 else (ROSE if level==3 else PAPER),anchor)
        for i in range(8):
            t=i/8
            if j==0:
                key(ob,i,6,0,2,.78+.22*cos(t*tau),t*tau)
            else:
                a=tau*j/(level+1)+t*tau
                r=9+3*sin(j+t*tau)
                key(ob,i,6+cos(a)*r,sin(a)*r,1,.85,a-pi/2)
    for j in range(level+2):
        gem=obj("Cauda cinética",ellipse(4-j*.4,2.0-j*.2,4),pal,anchor)
        for i in range(8):
            key(gem,i,-6-j*3.5,sin(i*0.785+j)*4,1,.8+.15*cos(i*.785+j),.3*sin(i*.785+j))

def chunk(t,data):
    return struct.pack(">I",len(data))+t+data+struct.pack(">I",zlib.crc32(t+data))
def save(path,pix):
    h,w,_=pix.shape
    raw=b"".join(b"\0"+r.tobytes() for r in pix)
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">2I5B",w,h,8,6,0,0,0))+chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b""))
scene.frame_set(4)
scene.render.filepath="//camera_"
if not pilot:
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"Oficina.blend"),compress=True)
atlas=np.zeros((1280,1280,4),dtype=np.uint8)
for f in ([4] if pilot else range(1,9)):
    scene.frame_set(f)
    path=OUT/("camera_%02d.png"%f)
    scene.render.filepath=str(path)
    bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(str(path),check_existing=False)
    raw=np.array(im.pixels[:],np.float32).reshape(320,640,4)[::-1]
    bpy.data.images.remove(im)
    valid=raw[:,:,3]>.5
    lit=np.where(raw<.0031308,12.92*raw,1.055*np.maximum(raw,0)**(1/2.4)-.055)
    pix=np.uint8(np.clip(lit*255+.5,0,255))
    pix[~valid]=0
    border=np.zeros_like(valid)
    for axis in (0,1):
        for side in (-1,1):
            border |= np.roll(valid,side,axis)
    pix[border & ~valid]=[54,25,58,255]
    if f==4:
        save(OUT/"piloto.png",pix)
    x,y=(f-1)%2*640,(f-1)//2*320
    atlas[y:y+320,x:x+640]=pix
if not pilot:
    save(OUT/"raridades.png",atlas)
print("OFICINA_OK",len(scene.objects),len(bpy.data.meshes))
