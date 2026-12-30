import bpy, math, os
from math import sin,cos,pi,sqrt
from pathlib import Path
root=Path(__file__).resolve().parents[2]
out=root/'tools/bosque_v033/render'
out.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.render.engine="CYCLES"
cam=bpy.data.cameras.new("Lua")
cam.type="ORTHO"
cam.clip_end=3000
s.camera=bpy.data.objects.new("Lua",cam)
s.collection.objects.link(s.camera)
s.render.dither_intensity=0.0
for o in list(s.objects):
 if o!=s.camera:bpy.data.objects.remove(o,do_unlink=True)
im=bpy.data.images.load(str(root/'assets/bosque_v032/atlas.png'))
im.colorspace_settings.name='Non-Color'
px=im.pixels[:]
def color(f,x,y):
 i=4*((895-y)*1024+72*f+x)
 return ''.join('%02x'%round(255*t) for t in px[i:i+3]) if px[i+3]>.5 else ''
def linear(h):
 a=int(h,16)/255
 return a/12.92 if a<.04045 else ((a+.055)/1.055)**2.4
mats={}
def mat(c):
 if c not in mats:
  m=bpy.data.materials.new('Algodao '+c)
  m.use_nodes=True
  nodes=m.node_tree.nodes
  e=nodes.new('ShaderNodeEmission')
  e.inputs[0].default_value=[linear(c[i:i+2]) for i in (0,2,4)]+[1]
  m.node_tree.links.new(e.outputs[0],nodes['Material Output'].inputs[0])
  mats[c]=m
 return mats[c]
for f in range(6):
 light,dark,edge=[('cdc8ec','8074a2','241637'),('8fe1d8','4384a8','27304e'),('f39dbb','a5548e','431a46')][f//2]
 verts=[];faces=[];colors=[]
 def face(v,c):
  i=len(verts);verts.extend(v);faces.append(tuple(range(i,i+len(v))));colors.append(c)
 for y in range(2,62):
  row=[color(f,x,y) for x in range(72)]
  if not any(row):continue
  radius=min(24,max(1,36-min(x for x in range(72) if row[x]),max(x for x in range(72) if row[x])-35))
  if 20<=y<=51:radius=17+int((y-20)*.18)
  if y>=52:radius=23
  if y>55:radius=max(4,23-(y-55)*5)
  depth=radius*.82
  def point(x,z=1):
   return (x,depth*sqrt(max(0,1-(x/radius)**2))*z)
  def strip(a,b,c):
   x,z=a;u,v=b
   face([(x,32-y,z),(x,31-y,z),(u,31-y,v),(u,32-y,v)],c)
  for x in range(-radius,radius):
   c=row[x+36]
   if not c and y>55: c=dark if y<58 else edge
   if not c and y<14:c=edge if y<10 else dark
   if abs(x+.5)>radius-3 and 18<=y<=52:c=light if x<0 else dark
   strip(point(x),point(x+1),c or dark)
   rear=light if x>-.22*radius+sin(y*.2)*2 and y<50 else dark
   if y<14:rear=c or dark
   if y in [13,14,51]:rear=dark
   if x in [-1,0] and y in range(17,49) and y%4<2:rear=edge
   if abs(x+9)+abs(y-42)<5:rear='fca943' if abs(x+9)+abs(y-42)<4 else edge
   if x in [-radius,radius-1]:rear=light if x<0 else dark
   if y>56:rear=edge
   strip(point(x+1,-1),point(x,-1),rear)
  for x in range(-30,30):
   if -radius<=x<radius:continue
   c=row[x+36]
   if c and 26<=y<=45:
    strip((x,3),(x+1,3),c)
    strip((x+1,-3),(x,-3),c)

 # Botões bordados em relevo, geometricamente destacados da cabeça.
 if f%2==0:
  for side in (-1,1):
   for j in range(-3,4):
    for i in range(-3,4):
     if i*i+j*j>9:continue
     x=side*6+i
     y=32+j
     z=16.0+sqrt(max(0,10-i*i-j*j))*.75
     c='fffaea' if j in [-2,-1] and i in [-1,0] else '18112e'
     face([(x,32-y,z),(x,31-y,z),(x+1,31-y,z),(x+1,32-y,z)],c)
     for dx in [0,1]:
      face([(x+dx,32-y,14),(x+dx,31-y,14),(x+dx,31-y,z),(x+dx,32-y,z)],'18112e')
 mesh=bpy.data.meshes.new('Costura %d'%f)
 mesh.from_pydata(verts,[],faces)
 palette=list(dict.fromkeys(colors))
 for c in palette:mesh.materials.append(mat(c))
 for poly,c in zip(mesh.polygons,colors):poly.material_index=palette.index(c)
 for col,deg in enumerate([-135,-65,-30,0,30,65,135,180]):
  o=bpy.data.objects.new('Retalho %d | %d graus'%(f,deg),mesh)
  s.collection.objects.link(o)
  o.location=(32+col*64,-32-f*64,0)
  # Contorno por projeção ortográfica em blocos de um pixel atrás de cada silhueta.
  theta=math.radians(deg)
  rows={}
  for v in verts:
   yy=round(v[1]);xx=v[0]*cos(theta)+v[2]*sin(theta)
   if yy not in rows:rows[yy]=[xx,xx]
   rows[yy]=[min(rows[yy][0],xx),max(rows[yy][1],xx)]
  vs=[];fs=[]
  for y,(lo,hi) in rows.items():
   l=round(lo)-1;r=round(hi)+1
   i=len(vs);vs.extend([(l,y-1,-28),(r,y-1,-28),(r,y+1,-28),(l,y+1,-28)]);fs.append((i,i+1,i+2,i+3))
  border=bpy.data.meshes.new('Linha')
  border.from_pydata(vs,[],fs);border.materials.append(mat(edge))
  line=bpy.data.objects.new('Linha %d %d'%(f,deg),border);s.collection.objects.link(line);line.location=o.location
  o.rotation_euler.y=math.radians(deg)
  if abs(deg)==65:
   # Perfil: um só olho com reflexo contido na pálpebra.
   o.data=mesh.copy()
   side=1 if deg>0 else -1
   m=o.data
   for c in [light,dark,'18112e','fffaea']:
    if c not in palette:
     m.materials.append(mat(c))
   for poly in m.polygons:
    x,y,z=poly.center
    if -4.1<=y<=4.1 and z>9 and abs(x)<11:
     poly.material_index=palette.index(light if x<0 else dark)
   vs=[];fs=[];mc=[]
   eye=['.dddd.','dwwddd','dwwddd','dddddd','dddddd','.dddd.'] if f%2==0 else ['......','......','dd..dd','.dddd.','......','......']
   for j,r in enumerate(eye):
    for i,ch in enumerate(r):
     if ch=='.':continue
     x=(9+i)*side;y=3-j
     k=len(vs);vs.extend([(x,y,24),(x+side,y,24),(x+side,y-1,24),(x,y-1,24)])
     fs.append((k,k+1,k+2,k+3));mc.append(int(ch=='w'))
   eye_mesh=bpy.data.meshes.new('Olho de perfil')
   eye_mesh.from_pydata(vs,[],fs)
   eye_mesh.materials.append(mat('18112e'));eye_mesh.materials.append(mat('fffaea'))
   for p,c in zip(eye_mesh.polygons,mc):p.material_index=c
   button=bpy.data.objects.new('Olho %d %d'%(f,deg),eye_mesh);s.collection.objects.link(button);button.location=o.location
  o['estilo']=f//2;o['sorriso']=bool(f%2)
bpy.data.images.remove(im)
s.camera.location=(256,-192,1500)
s.camera.data.ortho_scale=512
s.render.resolution_x=512;s.render.resolution_y=384;s.render.resolution_percentage=100
s.render.film_transparent=True
s.render.image_settings.file_format='PNG'
s.render.image_settings.color_mode='RGBA'
s.render.image_settings.color_depth='8'
s.cycles.samples=1;s.cycles.use_denoising=False
s.cycles.device='CPU'
s.cycles.filter_width=.01
s.view_settings.view_transform='Standard'
s.render.filepath='//Fantasmas.png'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Fantasmas.blend'),relative_remap=False)
bpy.ops.render.render(write_still=True)
