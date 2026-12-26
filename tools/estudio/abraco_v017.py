"""Blender 5.3 -b --factory-startup -t 2 -P abraco_v017.py -- PASTA_NOVA
Composição 3D ortográfica de malhas coloridas para o especial de amizade.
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
sc.render.resolution_x=192
sc.render.resolution_y=144
sc.render.resolution_percentage=100
sc.render.fps=16
sc.frame_end=12
cam=bpy.data.cameras.new('Grade 1px')
cam.type='ORTHO'
cam.ortho_scale=max(192,sc.render.resolution_y)
sc.camera=bpy.data.objects.new("Ortogonal",cam)
sc.collection.objects.link(sc.camera)
sc.camera.location=(96,-sc.render.resolution_y/2,75)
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
grp=group("Laços de amizade")
for f in range(12):
    t=f/11
    k=min(1,(f+1)/6)
    for s in [-1,1]:
        col=7 if s<0 else 10
        pts=[]
        for n in range(61):
            u=n/60
            a=pi*(u*k+(1-k)*.12)
            x=s*(16*sin(a)**3*(4+.65*t)+(1-k)*33)
            y=(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))*3+9
            h=(1-t**4)*(.6+3*sin(pi*u)**.5)
            pts.append((x,y,h))
        for j in range(60):
            if f>7 and j%10<2*(f-7):continue
            x,y,w=pts[j]
            x1,y1,_=pts[j+1]
            if w<.02:continue
            bar(0,x,y,x1,y1,w+1)
            bar(col,x,y,x1,y1,w)
            bar(5,x,y,x1,y1,w*.44)
            if j%8==0:spark(4,x,y,w*1.8)
        for j in range(11):
            r=20+(j%3)*7+56*t
            a=(j+.2)*pi/11
            x=s*r*sin(a);y=.71*r*cos(a)
            d=5*(1-t*.83)
            spark(4 if j%2 else col,x,y,d)
            if 5<=f<10:bar(5,x*.88,y*.88,x,y,.8)
        for j in range(2):
            for i in range(26):
                u=i/26
                a=(u+f*.092)*pi
                def pt(b):
                    return (s*(49+8*j)*cos(b),s*13*sin(b)+6*sin(b*3)+28*t-24)
                bar(7 if j else 10,*pt(a),*pt(a+.13),max(.45,2*sin(u*pi))*(1-t*.86))
    ob=finish("Abraço %02d"%f,96,-72)
    for frame,state in [(1,True),(f+1,False),(f+2,True)]:
        ob.hide_render=state
        ob.hide_viewport=state
        for path in ['hide_render','hide_viewport']:ob.keyframe_insert(path,frame=frame)
sc.frame_set(7)

bpy.ops.wm.save_as_mainfile(filepath=str(out/'Abraco.blend'),compress=True)
frames=[]
for f in range(12):
    sc.frame_set(f+1)
    sc.render.filepath=str(out/f'{f}.png')
    bpy.ops.render.render(write_still=True)
    pic=bpy.data.images.load(sc.render.filepath)
    data=np.empty(192*144*4,np.float32)
    pic.pixels.foreach_get(data)
    pix=data.reshape(-1,192,4)[::-1]
    a=pix[:,:,3]>0.5
    rgb=np.clip(1.055*np.maximum(0,pix[:,:,:3])**(1/2.4)-.055,0,1)
    rgba=np.zeros_like(pix,dtype=np.uint8)
    rgba[a,:3]=np.rint(rgb[a]*255)
    rgba[a,3]=255
    frames.append(rgba)
png(out/'abraco.png',np.vstack([np.hstack(frames[i:i+4]) for i in (0,4,8)]))
