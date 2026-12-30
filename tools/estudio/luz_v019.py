"""Blender 5.3 -b --factory-startup -t 2 -P luz_v019.py -- PASTA_NOVA
Composição 3D ortográfica de malhas coloridas para o chão e as luzes dos quatro filmes.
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
sc.render.resolution_x=960
sc.render.resolution_y=540
sc.render.resolution_percentage=100
sc.render.fps=16
sc.frame_end=12
cam=bpy.data.cameras.new('Grade 1px')
cam.type='ORTHO'
cam.ortho_scale=max(960,sc.render.resolution_y)
sc.camera=bpy.data.objects.new("Ortogonal",cam)
sc.collection.objects.link(sc.camera)
sc.camera.location=(480,-sc.render.resolution_y/2,75)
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
from random import Random
rng=Random(19)
def keyed(ob,x,y,a,b,n,r=0):
    for f in range(12):
        t=tau*f/12+n
        ob.location=(x+a*sin(t),y+b*cos(t),38)
        k=.74+.23*cos(t)
        ob.scale=(k,k,1)
        ob.rotation_euler=(0,r*cos(t),r*sin(t))
        for key in ('location','scale','rotation_euler'):ob.keyframe_insert(key,frame=f+1)
tones=[
 '191132 1e153b 281d4f 302459 43326b 59437f 8873ae 83dcff fffbcc',
 '220f36 291339 311637 411b43 592349 81345f b65967 ff954f ffd385',
 '552237 68263d 77314d 85425a 94515f b06360 d78960 ffd36a ffffc7',
 '391b40 482347 56244d 662c57 7e3c5c 944465 d47871 ffa371 fff2a9']
for index,theme in enumerate(tones):
    grp=group(["Luar","Máquina","Fagulhas","Amanhecer"][index])
    pal=[[r**2.4,g**2.4,b**2.4,1] for r,g,b,_ in setpalette(theme)]
    x0=index%2*480
    y0=-270*(1+index//2)
    if index!=2:
        rect(1,0,0,480,95)
        for c,w,h in [(2,256,45),(3,217,39),(4,160,33),(5,122,20)]:
            O(c,240,64,min(w,238),h,n=52)
        for j in range(15):
            bar(1,240+(j-7)*30,95,240+(j-7)*33.7,15,.78)
        for j,y in enumerate([43,62,76,87]):
            rect(2,0,y-1,480,2)
            rect(5,0,y,480,1)
        for j in range(113):
            x=rng.randrange(19,448);y=rng.randrange(44,93)
            rect(4+j%3,x,y,2+j%5,1)
        rect(0,0,90,480,4)
        rect(6,0,91,480,1)
        for j in range(20):
            x=12+24*j
            P(5,x-8,93,x,89,x+8,93,x,90)
            rect(7,x-1,90,2,2)
        for s in [-1,1]:
            x=239+s*203
            for j in range(17):
                O(1,x+s*rng.randrange(-6,23),39+rng.randrange(9),9,14)
            for i in range(3):
                u=x+s*8*i
                bar(5,u,42,u+s*7,61-i*4,1.3)
                O(6,u+s*7,61-i*4,2.8)
        finish("Azulejos sob a luz",x0,y0)
    for j in range(23):
        x=rng.randrange(16,463);y=rng.randrange(99,246)
        if 105<x<365 and 104<y<195:y+=80
        if y>255:y=252
        r=rng.choice([1.5,1.8,2.2,3.5,4])
        spark(7,0,0,r)
        O(8,0,0,r*.4)
        ob=finish("Lume",x0+x,y0+y)
        keyed(ob,x0+x,y0+y,4+2*(j%3),6+j%5,j*.73,.62)
    for j in range(14):
        x=[54,115,360,425][j%4]+rng.randrange(-26,26)
        y0p=51+2*j
        P(6,-5,0,1,1,6,0,0,-1)
        rect(7,-1,0,2,1)
        ob=finish("Reflexo",x0+x,y0+y0p)
        keyed(ob,x0+x,y0+y0p,2,0,j,0)
sc.frame_set(4)

bpy.ops.wm.save_as_mainfile(filepath=str(out/'Luz.blend'),compress=True)
frames=[]
for f in range(12):
    sc.frame_set(f+1)
    sc.render.filepath=str(out/f'{f}.png')
    bpy.ops.render.render(write_still=True)
    pic=bpy.data.images.load(sc.render.filepath)
    data=np.empty(960*540*4,np.float32)
    pic.pixels.foreach_get(data)
    pix=data.reshape(-1,960,4)[::-1]
    a=pix[:,:,3]>0.5
    rgb=np.clip(1.055*np.maximum(0,pix[:,:,:3])**(1/2.4)-.055,0,1)
    rgba=np.zeros_like(pix,dtype=np.uint8)
    rgba[a,:3]=np.rint(rgb[a]*255)
    rgba[a,3]=255
    rgba[175:270,:480,3]=255
    rgba[175:270,480:,3]=255
    frames.append(rgba)
png(out/"luz.png",np.vstack([np.hstack(frames[i:i+4]) for i in range(0,12,4)]))
