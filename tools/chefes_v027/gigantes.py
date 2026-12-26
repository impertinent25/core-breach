"""Blender 5.3 -b --factory-startup -t 2 -P gigantes.py -- <pasta_nova> [--pilot].
Geometria em unidades de pixel. Origem de cada armação alinhada aos pés.
Cada coluna da folha é uma pose independente dos motores, cristais e cabos.
"""
from pathlib import Path
import sys,bpy,math,numpy as np,zlib,struct
from math import sin,cos,pi,tau
args=sys.argv[sys.argv.index("--")+1:]
out=Path(args[0])
out.mkdir(exist_ok=False,parents=True)
pilot="--pilot" in args
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.name="Parque dos gigantes"
s.render.engine="CYCLES"
s.cycles.samples=1
s.cycles.device="CPU"
s.cycles.use_denoising=False
s.cycles.use_adaptive_sampling=False
s.cycles.max_bounces=0
s.cycles.filter_width=.01
s.view_settings.view_transform="Standard"
s.render.film_transparent=True
s.render.dither_intensity=0
s.render.resolution_percentage=100
W,H=320,240
s.render.resolution_x=W
s.render.resolution_y=H*5
s.frame_start=1
s.frame_end=8
s.render.fps=9
c=bpy.data.cameras.new("Ortográfica")
c.type="ORTHO"
c.ortho_scale=H*5
cam=bpy.data.objects.new("Palco",c)
s.collection.objects.link(cam)
cam.location=(0,H*2.5,200)
s.camera=cam
gold="722935 d86a28 f9ae39 fff6b1"
red="4c183f a12043 ed4752 ffaa79"
brass="311934 733641 b77542 ffc572"
ink="190f31 2d214c 4b456e 7f7795"
blue="181941 2a4286 378fbd 91edf9"
mint="17345e 077780 22bda3 95ffe3"
ice="282e69 2e72bb 73e5f1 f9fffc"
violet="211039 542974 8550b5 f8a7f5"
pink="501c53 9c346d f6609e ffe0da"
cloud="271747 4b2c73 8553ab f89edd"
light="5d3572 b95599 ffa4b4 fff2d2"
mats={}
def mat(col):
    if col in mats:return mats[col]
    m=bpy.data.materials.new(col)
    m.use_nodes=True
    m.node_tree.nodes.clear()
    shader=m.node_tree.nodes.new("ShaderNodeEmission")
    rgb=[int(col[i:i+2],16)/255 for i in (0,2,4)]
    m.diffuse_color=tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in rgb)+(1,)
    shader.inputs[0].default_value=m.diffuse_color
    m.node_tree.links.new(shader.outputs[0],m.node_tree.nodes.new("ShaderNodeOutputMaterial").inputs[0])
    mats[col]=m
    return m
def item(title,x=0,y=0,z=0,shape=None,pal=None,parent=None,a=0,d=2):
    mesh=None
    if shape:
        mesh=bpy.data.meshes.new(title)
        n=len(shape)
        v=[(x*r,y*r,h*d) for r,h in [(1,0),(.86,.62),(.70,.84)] for x,y in shape]+[(0,0,d)]
        faces=[]
        ids=[]
        for i,(px,py) in enumerate(shape):
            j=(i+1)%n
            bright=((py+shape[j][1])-.65*(px+shape[j][0]))/max(1,math.hypot(px+shape[j][0],py+shape[j][1]))
            for k in [0,n]:
                faces.append((i+k,j+k,j+k+n,i+k+n))
            faces.append((i+2*n,j+2*n,3*n))
            ids.extend([0,3 if bright>.53 else (2 if bright>0 else 1),2 if bright>-.3 else 1])
        mesh.from_pydata(v,[],faces)
        for col in pal.split():mesh.materials.append(mat(col))
        for f,idx in zip(mesh.polygons,ids):f.material_index=idx
        mesh.update()
    o=bpy.data.objects.new(title,mesh)
    group.objects.link(o)
    o.parent=parent or base
    o.location=(x,y,z)
    o.rotation_euler.z=a
    return o
def disk(x,y,rx,ry,z,pal,parent=None,n=18,a=0):
    return item("Cabochon",x,y,z,[(rx*cos(i*tau/n),ry*sin(i*tau/n)) for i in range(n)],pal,parent,a)
def beam(x,y,w,h,z,pal,parent=None,a=0):
    return item("Longarina",x,y,z,[(-w,-h),(w,-h),(w,h),(-w,h)],pal,parent,a)
def star(x,y,r,z,pal,parent=None,n=5):
    return item("Estrela",x,y,z,[(cos(pi/2+i*pi/n)*r*k,sin(pi/2+i*pi/n)*r*k) for i,k in enumerate([1,.45]*n)],pal,parent)
def animate(o,tilt=0,bob=0,phase=0,turn=0,grow=0,xs=0):
    x,y,z=o.location
    a=o.rotation_euler.z
    for i in range(9):
        t=i*tau/8
        k=sin(t+phase)
        o.location=(x+xs*k,y+bob*k,z)
        o.rotation_euler.z=a+tilt*k+turn*t/tau
        o.scale=(1+grow*k,1+grow*k,1)
        for path in ("location","rotation_euler","scale"):
            o.keyframe_insert(data_path=path,frame=i+1)
def cog(x,y,r,z,n=12,parent=None,reverse=False):
    hub=item("Turbina",x,y,z,parent=parent)
    for i in range(n):
        a=i*tau/n
        beam(r*cos(a),r*sin(a),r*.12,r*.145,0,gold,hub,a)
    disk(0,0,r,r,2,brass,hub,32)
    disk(0,0,r*.91,r*.91,5,gold,hub,32)
    disk(0,0,r*.76,r*.76,8,ink,hub,32)
    for i in range(6):
        a=i*tau/6
        beam(r*.49*cos(a),r*.49*sin(a),r*.32,r*.075,11,brass,hub,a)
        disk(r*.84*cos(a),r*.84*sin(a),1.9,1.9,12,light,hub,8)
    disk(0,0,r*.44,r*.44,14,gold,hub,8)
    disk(0,0,r*.31,r*.31,17,red,hub,8)
    animate(hub,turn=tau/6*(-1 if reverse else 1))
for i,label in enumerate(["Manivela • Roda de bronze","Canudo • Kraken","Reflexo • Rosácea partida","Barão • Tempestade","Coração • Pinças"]):
    group=bpy.data.collections.new(label)
    s.collection.children.link(group)
    base=bpy.data.objects.new(label,None)
    group.objects.link(base)
    base.location=(0,H*(4-i)+(75 if i==3 else 16),0)
    if i==0:
        cog(-8,75,57,0,18)
        for sign in [-1,1]:
            arm=item("Excêntrico",sign*43,50,22)
            beam(sign*11,-6,19,8,0,red,arm,-sign*.5)
            cog(sign*20,-11,16,3,12,arm,sign<0)
            animate(arm,tilt=.22,phase=sign*pi/2)
        beam(0,126,30,6,24,red)
        for j in range(-2,3):
            y=132-abs(j)*4
            beam(j*11,y,5,6,26,gold,a=-.28*j)
            disk(j*11,y+5,4,4,29,light)
    elif i==1:
        for sign in [-1,1]:
            for arm in range(3):
                root=item("Sifão",sign*21,43+arm*7,arm*14)
                animate(root,tilt=.12,phase=sign+arm)
                for j in range(11):
                    t=j/10
                    x=sign*((53+18*(arm==1))*sin(t*pi*.61))
                    y=(arm-1)*47*t+7*sin(t*pi+arm)+19*t*t
                    rad=10-4*t
                    disk(x,y,rad,rad,j,blue if j%2 else mint,root)
                    disk(x-sign*3,y-3,3,3,j+3,light,root,8)
                disk(x,y,10,12,16,brass,root)
                disk(x,y,8,9,19,gold,root)
                disk(x,y,5,6,22,ink,root)
                disk(x-1,y+2,3,3,25,ice,root)
            beam(sign*31,92,7,27,-3,blue,a=-sign*.25)
            disk(sign*38,117,9,7,1,brass)
            disk(sign*38,119,7,5,4,ice)
            for j in range(3):
                bubble=disk(sign*(36+j*3),127+j*9,4-j,4-j,3,ice)
                animate(bubble,bob=3,phase=j,grow=.23)
    elif i==2:
        for j in range(-3,4):
            a=j*.44
            root=item("Vitral",0,38,10-abs(j)*2,a=a)
            animate(root,tilt=.06,phase=j*.64)
            length=109-abs(j)*12
            item("Moldura",0,0,0,[(-9,21),(-18,length*.68),(0,length),(18,length*.68),(9,21),(0,0)],violet,root)
            disk(0,length*.63,14,length*.33,3,ice,root,4)
            disk(0,length*.63,9,length*.26,6,blue,root,4)
            beam(-3,length*.69,1,length*.11,9,light,root,-.24)
            disk(0,length,4,6,8,gold,root,4)
            star(0,length*.43,6,9,pink,root,4)
        for sign in [-1,1]:
            shard=disk(sign*60,25,7,16,2,ice,n=4,a=sign*.62)
            animate(shard,tilt=.12,bob=5,phase=sign)
    elif i==3:
        for sign in [-1,1]:
            root=item("Nimbo",sign*41,0,0)
            animate(root,bob=4,xs=2,phase=sign)
            for j,(x,y,r) in enumerate([(18,9,21),(2,21,23),(-16,0,27),(23,-6,16),(0,-8,20)]):
                disk(sign*x,y,r,r*.85,j*3,cloud,root)
                disk(sign*x,y+3,r*.84,r*.65,j*3+2,pink if j%2 else light,root)
            bolt=item("Relâmpago",sign*10,-13,-4,[(-6,0),(6,0),(0,-14),(9,-11),(-9,-37),(-4,-19),(-12,-24)],gold,root)
            animate(bolt,grow=.12,phase=sign)
            star(sign*36,25,7,12,gold,root,4)
            for j in range(3):
                drop=disk(sign*(j*15-12),-31-j*8,2,4,2,ice,root,4)
                animate(drop,bob=6,phase=j*1.5)
        disk(0,0,45,17,22,cloud)
        disk(0,3,44,12,25,light)
    else:
        for sign in [-1,1]:
            root=item("Pinça articulada",sign*77,100,0)
            animate(root,tilt=sign*.13)
            beam(sign*20,16,9,33,1,ink,root,-sign*.75)
            cog(sign*41,40,17,3,12,root,sign>0)
            beam(sign*48,13,10,27,-2,brass,root,sign*.24)
            for j in range(4):beam(sign*(45+j*2),24-8*j,11,2,2,red,root,sign*.24)
            disk(sign*51,-13,14,10,5,gold,root)
            for direction in (-1,1):
                claw=item("Garra",sign*51+direction*5,-14,6,[(0,0),(direction*11,-6),(direction*12,-20),(direction*3,-31),(direction*4,-16),(-direction*4,-7)],red,root)
                animate(claw,tilt=direction*.21)
        star(0,194,16,1,gold)
s.frame_set(1)
s.render.filepath="//poses_"
if not pilot:bpy.ops.wm.save_as_mainfile(filepath=str(out/"Titãs.blend"),compress=True)
def chunk(t,data):
    return struct.pack(">I",len(data))+t+data+struct.pack(">I",zlib.crc32(t+data))
def save(path,pix):
    h,w,_=pix.shape
    raw=b"".join(b"\0"+r.tobytes() for r in pix)
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">2I5B",w,h,8,6,0,0,0))+chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b""))
frames=[]
for f in range(1,2 if pilot else 9):
    s.frame_set(f)
    path=out/("camera_%02d.png"%f)
    s.render.filepath=str(path)
    bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(str(path),check_existing=False)
    raw=np.array(im.pixels[:],np.float32).reshape(H*5,W,4)[::-1]
    bpy.data.images.remove(im)
    valid=raw[:,:,3]>.5
    lit=raw  # Leitura PNG já em sRGB no Blender 5.3
    pix=np.uint8(np.clip(lit*255+.5,0,255))
    pix[~valid]=0
    border=np.zeros_like(valid)
    for axis in (0,1):
        for side in (-1,1):border|=np.roll(valid,side,axis)
    pix[border & ~valid]=[27,13,44,255]
    frames.append(pix)
    if f==1:save(out/"piloto.png",pix)
    assert not np.any(valid.reshape(5,H,W)[:,[0,-1],:]) and not np.any(valid[:,[0,-1]])
if not pilot:save(out/"titas.png",np.concatenate(frames,axis=1))
print("TITAS_OK",len(s.objects),len(frames))
