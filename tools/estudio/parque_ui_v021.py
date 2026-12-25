"""Blender 5.3 -b --factory-startup -t 2 -P parque_ui_v021.py -- PASTA_NOVA
Composição 3D ortográfica de malhas coloridas para os menus do parque.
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
pal=[[r**2.4,g**2.4,b**2.4,1] for r,g,b,_ in setpalette("211631 562b61 b3634b ffad36 ffd267 ffffe2 ac215e ff5a84 17407e 2698ca 61fcf6 211b38 332547 422860 483383 62499e 87549e c77895 faaf87 464aa3 6378c9 90cff1 bbfafa 7e69c3 382659")]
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

# Selos com chanfro ortogonal para as áreas de foco.
def frame(c,w,h,r):
    x=w/2;y=h/2
    P(c,-x+r,y,x-r,y,x,y-r,x,-y+r,x-r,-y,-x+r,-y,-x,-y+r,-x,y-r)
grp=group("Fita de diálogo")
for s in [-1,1]:
    def wing(c,x,y):
        P(c,s*60,-y,s*x,-y,s*(x-4),0,s*x,y,s*60,y)
    wing(0,82,10);wing(2,81,9);wing(4,80,7)
    P(1,s*66,8,s*74,7,s*66,-8)
    spark(5,s*74,1,2)
for c,w,h in [(0,144,20),(4,142,19),(11,140,16)]:frame(c,w,h,2)
finish("Fita",82,-10)
for c,w,h in [(0,54,54),(3,52,52),(4,50,50),(11,48,48)]:frame(c,w,h,6)
for s in [-1,1]:
    for t in [-1,1]:
        O(2,s*23,t*23,2.7)
        O(5,s*23,t*23,1.6)
finish("Medalhão",195,-27)
grp=group("Bilhete da Lua Doce")
for c,w,h,d in [(0,130,94,12),(2,126,90,10),(4,126,88,11),(5,124,87,10),(3,122,84,9),(0,120,82,8),(6,118,80,7),(7,116,76,6)]:
    frame(c,w,h,d)
rect(6,-58,-25,116,12)
rect(6,-50,-36,100,14)
for s in [-1,1]:
    for y in [-1,1]:
        O(1,55*s,35*y,4)
        O(4,55*s,35*y+.5,3)
        O(5,55*s,35*y+1,1.5)
    for j in range(4):
        x=s*(17+j*10)
        y=14+4*sin(j*1.5)
        spark(3 if j%2 else 5,x,y,2+(j*3)%5)
        spark(5,x,y,1.6)
for c,r,y in [(1,25,10),(2,23,9),(4,23,12),(5,21,13),(3,19,12)]:
    O(c,0,y,r,n=44)
P(1,-6,24,14,11,-6,-2);P(5,-6,26,14,13,-6,0)
for s in [-1,1]:
    P(3,s*18,8,s*28,15,s*45,17,s*40,10,s*36,8,s*39,8,s*33,2,s*24,1)
    P(5,s*20,8,s*31,14,s*44,16,s*39,12,s*29,9)
    P(4,s*21,5,s*37,8,s*33,4,s*24,2)
finish("Jogar",65,-115)
grp=group("Emblemas")
for kind in range(5):
    if kind==0:
        frame(0,22,20,3);frame(6,20,18,2);rect(5,-7,-7,15,14);rect(2,-1,-7,2,14)
        for x in [-5,4]:spark(3,x,1,3)
    if kind==1:
        frame(0,22,14,2);frame(2,20,12,2);rect(4,-9,-4,18,3)
        for x in [-5,5]:
            rect(10,x-2,-4,4,10); O(5,x,6,2)
        heart(0,1,4)
    if kind==2:
        O(0,0,0,11);O(1,0,0,10);O(4,0,0,9);spark(2,0,0,8,5,.5);spark(5,0,1,6,5,.5)
    if kind==3:
        P(0,-11,1,-7,8,0,5,7,8,11,1,0,-9)
        heart(0,0,9)
    if kind==4:
        stone(0,0,8,9);spark(5,0,0,6)
    finish("Pino",12+24*kind,-189)
sc.frame_set(1)
sc.frame_set(1)

bpy.ops.wm.save_as_mainfile(filepath=str(out/'Parque_UI.blend'),compress=True)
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
    rgb=np.clip(pix[:,:,:3],0,1)
    rgba=np.zeros_like(pix,dtype=np.uint8)
    rgba[a,:3]=np.rint(rgb[a]*255)
    rgba[a,3]=255
    png(out/'fita.png',rgba[:20,:164])
    ring=rgba[:54,168:222].copy()
    ring[3:51,3:51]=0
    png(out/'medalhao.png',ring)
    png(out/'jogar.png',rgba[68:162,:130])
    png(out/'pinos.png',rgba[177:201,:120])
