"""Blender 5.3 -b --factory-startup -t 2 -P sinalizacao_v015.py -- PASTA_NOVA
Composição 3D ortográfica de malhas coloridas para a sinalização.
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
sc.frame_end=8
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
grp=group("Indicadores")
def ribbon(x,y,d=1):
    for c,w in [(0,3.6),(10,1.7)]:
        bar(c,x-3*d,y-4,x+d,y,w)
        bar(c,x+d,y,x-3*d,y+4,w)
for f in range(8):
    for j in range(2):
        rect(0,-15,-6,30,12)
        rect(8,-14,-4,28,8)
        rect(9,-11,4,22,1)
        for s in [-1,1]:
            O(3,s*13,0,1.3)
        for k in range(3):
            x=-7+7*k
            c=5 if int(f*3/8)==k else 10
            for a in [-1,1]:
                bar(c,x-2,3*a,x+1,0,1.33)
        o=finish("Setas",30+f*56,-26-j*44)
        if j:o.rotation_euler.z=pi/2
    # Impacto. A contagem mede o perigo real, não relógio de decoração.
    for s in [-1,1]:
        for j in range(3):
            y=-8+j*8
            x=s*(24 if j==1 else 22)
            for c,w in [(0,3),(6 if f<4 else 7,2),(3 if f<6 else 5,1)]:
                bar(c,x-3*s,y-3,x,y,w)
                bar(c,x,y,x-3*s,y+3,w)
    rect(0,-14,-15,28,6)
    for k in range(f+1):rect(5 if f>=6 else 3 if f>=4 else 7,-12+3*k,-14,2,3)
    if f>3:
        rect(0,-3,4,6,12)
        rect(5,-1,8,2,7)
        rect(5,-1,5,2,2)
    finish("Queda",30+56*f,-116)
    # Bordas de embarque e desembarque, sem ponte ilusória.
    for j in [0,1]:
        rect(0,-9,-16,18,32)
        rect(2 if not j else 8,-8,-15,16,30)
        for k in range(4):
            y=-12+7*k
            P((5 if k==int(f/2) else 4) if not j else 10,-7,y-2,7,y+3,7,y+6,-7,y+1)
        finish("Margem",30+56*f,-164-j*48)
    P(0,-14,-11,0,13,14,-11)
    P(3,-11,-9,0,10,11,-9)
    for q in [-1,1]:bar(0,q*4,0,0,4,1.55)
    rect(0,-1,-6,2,10)
    finish("Saltar",30+f*56,-260)
sc.frame_set(1)

bpy.ops.wm.save_as_mainfile(filepath=str(out/'Sinalizacao.blend'),compress=True)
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
    cells=np.stack([rgba[y-20:y+20,2:450] for j,y in enumerate([26,70,116,164,212,260])])
    png(out/"sinais.png",cells.reshape(-1,448,4))
