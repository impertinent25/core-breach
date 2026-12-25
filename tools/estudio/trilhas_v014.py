"""Blender 5.3 -b --factory-startup -t 2 -P trilhas_v014.py -- PASTA_NOVA
Composição 3D ortográfica de malhas coloridas para as trilhas.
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
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.engine="CYCLES"
sc.cycles.samples=1
sc.cycles.use_denoising=False
sc.cycles.pixel_filter_type='BOX'
sc.render.film_transparent=True
sc.view_settings.view_transform="Standard"
sc.render.resolution_x=480
sc.render.resolution_y=416
sc.render.resolution_percentage=100
sc.render.fps=16
sc.frame_end=1
cam=bpy.data.cameras.new('Grade 1px')
cam.type='ORTHO'
cam.ortho_scale=max(480,sc.render.resolution_y)
sc.camera=bpy.data.objects.new("Ortogonal",cam)
sc.collection.objects.link(sc.camera)
sc.camera.location=(240,-sc.render.resolution_y/2,75)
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
    z=len(faces)*.009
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
vs=[];faces=[];colors=[]
def group(name):
    g=bpy.data.collections.new(name)
    sc.collection.children.link(g)
    return g
def setpalette(values):
    return [[*((v/255+.055)/1.055 for v in bytes.fromhex(h)),1] for h in values.split()]
pal=[[r**2.4,g**2.4,b**2.4,1] for r,g,b,_ in setpalette("211333 69304b be6538 ffaa34 ffe571 ffffe2 ac215e ff5a84 17407e 2698ca 61fcf6 150f35 21174b 322364 483383 62499e 87549e c77895 faaf87 464aa3 6378c9 90cff1 bbfafa 7e69c3 382659")]
def rect(c,x,y,w,h):
    P(c,x,y,x+w,y,x+w,y+h,x,y+h)
def stone(x,y,r,c=7):
    P(0,x-r-1,y,x,y-r-2,x+r+1,y,x,y+r+2)
    P(c,x-r,y,x,y-r,x+r,y,x,y+r)
    P(5,x-r*.7,y,x,y+r,x,y)
def heart(x,y,r):
    for s in [-1,1]:
        O(6,x+s*r*.45,y+r*.27,r*.54)
        O(7,x+s*r*.45,y+r*.42,r*.50)
    P(7,x-r,y+.2*r,x,y-r,x+r,y+.2*r)
    O(5,x-r*.45,y+r*.53,r*.18)
grp=group("Ponte e baú")
for j in [0,1]:
    rect(0,-15,1,30,14)
    rect(1,-13,2,26,12)
    rect(6,-10,4,20,9)
    rect(4,-15,12,30,3)
    for s in [-1,1]:
        rect(2,s*11-2,2,4,12)
        rect(3,s*11-2,5,3,9)
        rect(4,s*12-2,2,4,2)
    if j:
        rect(0,-14,15,28,12)
        rect(3,-13,16,26,10)
        rect(1,-11,16,22,9)
        for i in range(9):O(3+i%3,-11+2.7*i,15+2*sin(i),2.5)
        for x,y in [(-8,23),(6,21),(13,26)]:spark(5,x,y,4)
    else:
        for c,y in [(0,15),(3,14),(6,13)]:O(c,0,y,15-(c>0),8)
        for x in [-11,10]:rect(4,x-1,14,3,6)
        rect(4,-15,13,30,2)
        rect(5,-9,19,8,1)
    stone(0,12,5,9)
    finish("Cofre aberto" if j else "Cofre",18+36*j,-312)
rect(0,-31,1,62,12)
rect(8,-30,3,60,9)
rect(9,-30,9,60,3)
for x in range(-28,29,8):
    P(0,x-4,8,x,3,x+4,8,x,2)
    bar(10,x-3,9,x,6,.65)
rect(3,-32,12,64,3)
rect(5,-31,14,62,1)
for x in [-26,0,26]:stone(x,8,5)
finish("Ponte",126,-302)
grp=group("Mirante das trinta estrelas")
from random import Random
rng=Random(14)
rect(11,-3,-1,486,272)
for i,c in enumerate([12,13,14,15,16,17]):
    h=241-i*32
    rect(c,0,0,480,h)
    for x in range(0,480,4):
        rect(c,x,h,4,rng.randrange(1,7))
for i in range(360):
    x=rng.randrange(480);y=rng.randrange(97,265)
    if i%12==0:spark(21,x,y,2+i%4)
    else:rect(rng.choice([15,19,20,21]),x,y,1,1)
for i in range(36):
    x=rng.randrange(480);y=rng.randrange(83,187)
    for k in range(7):O(15,x+7*k,y,12,2+rng.random()*5)
for r,c in [(64,15),(56,20),(53,21),(50,22)]:
    O(c,240,185,r,n=64)
for x,y,r in [(212,203,6),(210,180,10),(222,193,4),(267,212,9),(259,222,4)]:
    O(21,x,y,r,n=13)
for i in range(30):
    u=tau*i/30
    x=240+68*cos(u);y=185+68*sin(u)
    spark(18 if i%3 else 5,x,y,2 if i%3 else 5)
for j in range(2):
    for x in range(-8,490,10):
        h=rng.randrange(70,132)-j*30
        c=13-j
        rect(c,x,0,12,h)
        if rng.random()<.5:
            P(c,x-2,h,x+6,h+24,x+14,h)
        for y in range(48,h-6,8):
            for k in [0,5]:
                if rng.random()<.28:rect(16 if j else 20,x+2+k,y,2,4)
for s in [-1,1]:
    for j in range(2):
        x=240+s*(199-j*59)
        y=132-j*35
        for q in [38,34,29]:
            for i in range(24):
                a=tau*i/24
                bar(14,x+q*cos(a),y+q*sin(a),x+q*cos(a+tau/24),y+q*sin(a+tau/24),1.3)
        for i in range(12):
            a=tau*i/12
            u=x+37*cos(a);v=y+37*sin(a)
            bar(14,x,y,u,v,.8)
            O(12,u,v,5)
            O(16,u,v+1,4,3)
            O(18,u,v,1.25)
        O(13,x,y,9);spark(17,x,y,6)
        for z in [-1,1]:bar(12,x,y,x+z*22,42,3)
    for x in range(0,151,9):
        h=74+8*sin(x*.09)+rng.randrange(-10,5)
        O(11,240+s*(x+115),h,16,12)
        O(14,240+s*(x+115),h+6,10,3)
for x in range(-4,488,16):
    rect(11,x,44,16,27)
    rect(23,x-1,68,18,4)
    rect(11,x+4,69,10,5)
    rect(18,x+6,71,6,2)
    O(13,x+8,57,6,9)
    spark(19,x+8,58,5)
rect(11,0,0,480,46)
for i in range(3):
    for x in range(-28,481,31):
        u=x+i%2*15
        rect(12,u,1+i*13,30,12)
        rect(14,u,11+i*13,29,2)
        rect(13,u,7+i*13,rng.randrange(5,26),3)
rect(14,0,37,480,9)
rect(23,0,43,480,3)
rect(18,0,45,480,1)
for x in range(1,480,16):
    rect(12,x,37,1,7)
    rect(19,x+2,41,8,1)
finish("Terraço das estrelas",0,-270)
sc.frame_set(2)

bpy.ops.wm.save_as_mainfile(filepath=str(out/'Mirante.blend'),compress=True)
frames=[]
for f in range(1):
    sc.frame_set(f+1)
    sc.render.filepath=str(out/f'{f}.png')
    bpy.ops.render.render(write_still=True)
    pic=bpy.data.images.load(sc.render.filepath)
    data=np.empty(480*416*4,np.float32)
    pic.pixels.foreach_get(data)
    pix=data.reshape(-1,480,4)[::-1]
    a=pix[:,:,3]>0.5
    rgb=np.clip(1.055*np.maximum(0,pix[:,:,:3])**(1/2.4)-.055,0,1)
    rgba=np.zeros_like(pix,dtype=np.uint8)
    rgba[a,:3]=np.rint(rgb[a]*255)
    rgba[a,3]=255
    mask=sum(np.roll(a,s,axis=j).astype(int) for j in [0,1] for s in [1,-1])
    rgba[:270,:,:3]=np.round(rgba[:270,:,:3]*np.array([.73,.68,.86]))
    if f==0:
        png(out/"secreto.png",rgba[:270])
        png(out/"bau.png",rgba[280:312,:72])
        png(out/"ponte.png",rgba[286:302,94:158])
