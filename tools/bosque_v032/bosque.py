"""Bosque dos Sonhos • Blender 5.3 -b --factory-startup -t 3 -P bosque.py -- pasta_nova
Um still ortográfico por prancha. A divisão dos volumes segue a luz da lua acima à esquerda.
Objetos separados e editáveis, em unidades de pixel, sem dependências externas.
"""
import bpy,sys,math,random
from pathlib import Path
from math import sin,cos,tau,pi,hypot
dst=Path(sys.argv[sys.argv.index("--")+1])
dst.mkdir(exist_ok=False,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.render.engine="CYCLES"
s.cycles.device="CPU"
s.cycles.samples=1
s.cycles.max_bounces=0
s.cycles.filter_width=.01
s.cycles.use_adaptive_sampling=False
s.cycles.use_denoising=False
s.view_settings.view_transform="Standard"
s.render.dither_intensity=0
s.render.film_transparent=True
W,H=1024,896
s.render.resolution_x=W
s.render.resolution_y=H
s.render.resolution_percentage=100
cam=bpy.data.cameras.new("Palco • atlas")
cam.type="ORTHO"
cam.ortho_scale=W
cam.clip_end=3000
s.camera=bpy.data.objects.new("Lua",cam)
s.collection.objects.link(s.camera)
s.camera.location=(W/2,-H/2,1500)
rng=random.Random(718)
# Cada forma tem linha de tinta, sombra, base e luz.
ink='180f31 211635 322141 42305a'
blue='15102e 24204a 35356d 60589a'
plum='1e1036 442254 763579 ab5694'
mist='26193e 4a3783 9263ba d39ad9'
mint='182247 266080 5ecec3 b9ffea'
teal='141e3c 19405a 217677 50b8a3'
rose='451837 9c2c5e e94e83 ffadc0'
ruby='301331 64183d a03258 e46c6e'
honey='4f2330 af5432 fca943 fff3a8'
light='83403a ee9545 ffd975 fffbc5'
cream='241637 8074a2 cdc8ec fffced'
chalk='191133 715685 cba1dd fbf0de'
silver='2b2549 56578a 9599cb e8e7f8'
wood='29142d 58213c 8c4555 d68062'
black='18112e'
white='fffaea'
mats={}
def material(col):
 if col not in mats:
  m=bpy.data.materials.new('#'+col)
  m.use_nodes=True
  m.node_tree.nodes.clear()
  em=m.node_tree.nodes.new("ShaderNodeEmission")
  rgb=[int(col[i:i+2],16)/255 for i in (0,2,4)]
  m.diffuse_color=tuple(c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4 for c in rgb)+(1,)
  em.inputs[0].default_value=m.diffuse_color
  m.node_tree.links.new(em.outputs[0],m.node_tree.nodes.new("ShaderNodeOutputMaterial").inputs[0])
  mats[col]=m
 return mats[col]
batches=[]
def begin(name,x,y):
 global vs,fs,cs,z
 vs=[];fs=[];cs=[];z=0
 batches.append((name,x,y,vs,fs,cs))
def poly(pts,pal):
 global z
 z+=1
 n=len(pts);j=len(vs)
 if len(pal)==6:
  vs.extend((x,-y,z) for x,y in pts);fs.append(tuple(reversed(range(j,j+n))));cs.append(pal);return
 colors=pal.split()
 ox=sum(x for x,y in pts)/n;oy=sum(y for x,y in pts)/n
 rx=max(1,max(abs(x-ox) for x,y in pts));ry=max(1,max(abs(y-oy) for x,y in pts))
 for dist,h in [(0,0),(1,.28),(3,.55)]:
  vs.extend((ox+(x-ox)*max(.5,1-dist/rx),-oy-(y-oy)*max(.5,1-dist/ry),z+h) for x,y in pts)
 vs.append((ox,-oy,z+.83))
 for i,(x,y) in enumerate(pts):
  m=(i+1)%n
  a,b=pts[m]
  l=-.52*(x+a-2*ox)/rx-(y+b-2*oy)/ry
  for k in (j,j+n):fs.append((k+i,k+m,k+m+n,k+i+n))
  fs.append((j+2*n+i,j+2*n+m,j+3*n));cs.extend((colors[0],colors[3 if l>1.2 else 2 if l>0 else 1],colors[2 if l>-.95 else 1]))
def oval(x,y,w,h,pal,n=18,rot=0):
 poly([(x+w*cos(t)*cos(rot)-h*sin(t)*sin(rot),y+w*cos(t)*sin(rot)+h*sin(t)*cos(rot)) for t in (i*tau/n for i in range(n))],pal)
def box(x,y,w,h,pal):
 poly([(x,y),(x+w,y),(x+w,y+h),(x,y+h)],pal)
def line(x,y,a,b,w,pal):
 length=max(.01,hypot(b-y,a-x))
 dx,dy=(b-y)*w/length/2,(x-a)*w/length/2
 poly([(x+dx,y+dy),(a+dx,b+dy),(a-dx,b-dy),(x-dx,y-dy)],pal)
def star(x,y,r,pal,n=5):
 poly([(x+cos(t)*r*k,y+sin(t)*r*k) for t,k in ((pi*i/n-pi/2,1 if i%2==0 else .50) for i in range(n*2))],pal)
def eye(x,y,r=1):
 oval(x,y,3*r,4.5*r,black)
 oval(x-.85*r,y-2*r,1.25*r,1.3*r,white)
 box(x,y+1.5*r,1.6*r,r,"745582")
def wink(x,y):
 line(x-4,y-1,x,y+1,2,black);line(x,y+1,x+4,y-1,2,black)
def ghost(k,pose):
 # três famílias de retalhos, com repouso e sorriso
 c=[cream,'27304e 4384a8 8fe1d8 dbffec','431a46 a5548e f39dbb ffe1c6'][k]
 patch=[rose,honey,mint][k]
 r=[19,16,22][k]
 y=[26,21,31][k]
 for d in [-1,1]:
  oval(36+d*r,39-pose*8,6,8,c,12,.65*d*(1 if pose else -1))
 top=[(36+r*cos(t),y+r*sin(t)) for t in (pi+i*pi/13 for i in range(14))]
 poly(top+[(36+r+3,49),(36+r+6,56),(36+r-2,55),(45,59-pose*3),(38,55),(31,61),(22,54+pose*3),(36-r-5,58),(36-r-3,48)],c)
 for i in range(7):box(19+i*5,50+(i%2),2,1,c.split()[1])
 box(44,46,8,8,patch)
 line(43,50,45,50,1,white);line(49,45,49,47,1,white)
 if k==0:
  for d in [-1,1]:oval(36+d*9,13,4.8,8,rose,9,d*.65)
  oval(36,14,4,4,honey)
 elif k==1:
  star(44,10,8,honey)
  oval(28,11,5,2,teal)
 else:
  box(20,11,24,8,blue);box(17,17,30,4,mist);box(20,13,24,2,"fbbe55")
 for d in [-1,1]:
  x=36+d*8
  if pose==1:wink(x,32)
  else:eye(x,32)
  oval(36+d*12,38,3.5,1.6,"f27e9a")
 if pose:oval(36,39,3,3,black);oval(36,40,2,1.2,"fa669e")
 else:oval(36,39,1.65,2.4,black)
for i in range(6):
 begin("Retalho %d"%i,i*72,0);ghost(i//2,i%2)
# Objetos pequenos de 64 por 72.
for i in range(9):
 begin("Relíquias %d"%i,432+i*64,0)
 if i<2:
  oval(32,15,8,10,honey);oval(32,15,5,7,ink)
  box(19,24,26,30,wood);box(22,26,20,27,light if i else blue)
  oval(32,43,7,10,white if i else mist)
  star(32,40,6,honey if i else blue)
  for x in [19,42]: box(x,25,3,30,honey)
  poly([(12,26),(25,13),(40,13),(52,26)],teal)
  box(14,24,36,5,honey);box(15,53,34,5,honey);oval(32,60,7,4,wood)
 elif i==2:
  for d in [-1,1]:oval(32+d*9,16,13,6,teal,12,d*-.52)
  oval(32,53,6,7,honey);oval(32,39,15,21,honey)
  poly([(19,33),(44,33),(51,52),(13,52)],honey)
  box(11,49,42,6,light);star(32,35,7,light)
 elif i==3:
  box(11,54,42,10,blue);box(15,50,34,8,honey)
  line(30,53,45,17,7,silver);oval(45,17,11,11,rose);oval(42,13,4,3,'ffdec6')
 elif i==4:
  oval(32,45,20,20,mint);box(22,16,20,19,mint);box(19,13,26,8,honey)
  oval(32,45,15,15,blue);star(32,45,12,mist);oval(20,32,3,5,white)
 elif i==5:
  box(10,12,44,48,chalk);box(14,16,36,33,blue);star(32,33,14,honey);box(26,9,12,9,rose)
 elif i==6:
  box(24,36,16,26,cream);oval(32,32,25,16,ruby);oval(32,26,21,12,rose)
  for x,y in [(18,27),(33,22),(42,32)]:oval(x,y,4,3,'ffcfac')
 elif i==7:
  for j in range(7):
   a=tau*j/7;oval(32+17*cos(a),36+16*sin(a),10,6,teal,9,a)
  star(32,36,16,light)
 else:
  for j in range(5):oval(12+j*10,36+(-1)**j*5,11,11,blue)
  for d in [-1,1]:line(32+d*11,30,32+d*4,34,3,"ffd276")
  line(28,39,36,39,2,rose)

# Segundo nível. Guarda-Chuva e objetos da mansão.
for pose in range(3):
 begin("Guarda-Chuva • "+["vigília","espirro","avesso"][pose],pose*192,72)
 for d in [-1,1]:
  x=96+d*(36-5*pose)
  line(96+d*17,85,x,112,10,wood)
  line(x,109,x-d*8,148,9,wood)
  line(x-d*5,135,x+d*3,126,4,wood)
  oval(x-d*7,146,9,5,honey)
  oval(x-d*9,151,15,8,ruby)
  oval(x-d*5,155,18,5,blue)
  line(96+36*d,86,96+58*d,112-18*pose,8,wood)
  line(96+56*d,111-18*pose,96+72*d,96-22*pose,6,wood)
  oval(96+71*d,97-22*pose,9,11,silver)
  for n in range(3):oval(96+(72+n*3)*d,91-22*pose+n*3,4,6,cream)
 oval(96,92,34,35,blue)
 for j in range(5):
  oval(68+j*14,108+sin(j*.85)*5,11,9,plum)
 star(96,110,12,honey)
 for d in [-1,1]:
  oval(96+d*15,99,14,7,ruby,12,d*-.5)
 oval(96,99,6,6,rose)
 if pose<2:
  q=pose*5
  box(92,10+q,8,20,honey)
  star(96,15+q,11,light)
  for j in range(5):
   x=96+(j-2)*30
   poly([(96,21+q),(x+16,68+q),(x+10,78+q),(x,81+q),(x-10,79+q),(x-17,68+q)],mist if j%2 else plum)
  oval(96,62+q,76,31,plum)
  for j in range(5):
   x=96+(j-2)*30
   poly([(96,19+q),(96+(x-96)*.64+12,30+q),(x+14,49+q),(x+17,72+q),(x+11,79+q),(x,82+q),(x-12,79+q),(x-17,72+q),(x-14,49+q),(96+(x-96)*.64-12,30+q)],mist if j%2 else blue)
   if j!=2:star(x,66+q,5,honey,4)
   oval(x-15,78+q,4,6,honey)
  oval(171,78+q,4,6,honey)
 else:
  for j in range(5):
   x=96+(j-2)*30
   poly([(96,72),(x+16,28-abs(j-2)*7),(x+5,39),(x-5,39),(x-16,28-abs(j-2)*7)],ruby if j%2 else mist)
   star(x,31-abs(j-2)*6,7,light,4)
  line(96,58,96,14,7,honey);star(96,15,12,light)
 oval(96,72+pose*3,34,22,blue)
 for d in [-1,1]:
  if pose==1:
   line(96+d*19,64+pose*3,96+d*8,70+pose*3,3,light)
   line(96+d*18,74+pose*3,96+d*8,70+pose*3,3,light)
  else:
   oval(96+d*13,70+pose*3,7,10,light)
   eye(96+d*13,70+pose*3,1.55)
  oval(96+d*21,81+pose*3,5,2,"d85480")
 oval(96,82+pose*3,6,2+pose*2,black)
 if pose:oval(96,84+pose*3,4,2,"ee719d")
for i in range(4):
 begin("Móveis %d"%i,576+i*112,72)
 if i==0:
  for x in [20,83]:box(x,146,9,12,honey)
  box(14,52,84,98,wood);oval(56,54,42,13,wood);box(8,54,96,8,honey)
  for x in [20,58]:
   box(x,65,34,79,ruby);box(x+5,70,24,69,wood)
   star(x+17,90,8,honey)
  for x in [49,63]:oval(x,111,4,5,honey)
 elif i==1:
  for x in [8,94]:box(x,78,10,79,wood);oval(x+5,76,8,8,honey)
  box(14,104,84,35,rose);oval(30,102,18,10,cream)
  box(42,95,50,44,mist)
  for j in range(3):star(52+15*j,116,6,light,4)
  box(8,135,96,10,wood)
 elif i==2:
  box(32,64,48,84,wood);box(26,145,60,12,honey);box(37,84,38,57,blue)
  box(54,90,4,32,honey);oval(56,123,10,10,honey)
  oval(56,58,36,36,wood);oval(56,58,31,31,honey);oval(56,58,26,26,chalk)
  for j in range(12):oval(56+21*cos(j*pi/6),58+21*sin(j*pi/6),2,2,black)
  line(56,58,42,49,3,blue);line(56,58,66,41,4,blue);oval(56,58,4,4,ruby)
  star(56,22,12,honey)
 else:
  for k in range(3):
   c=[blue,honey,mist][k];r=48-k*7
   oval(56,77,r,r,c);box(56-r,77,r*2,79,c)
  oval(56,77,30,34,ink);box(26,77,60,77,"201438")
  star(56,35,14,light)
  for j in range(3):
   for x in [15,97]:star(x,85+28*j,6,mint,4)
  box(4,150,104,10,honey)
# árvores modulares e mansão da colina
for k in range(3):
 begin("Amieiro %d"%k,k*180,248)
 c=[blue,plum,ink][k];leaf=[mist,teal,plum][k]
 for a in range(5):
  x=90+(-1)**a*(17+a*11)
  line(90,174,x,90+rng.randrange(55),13,c)
 for i in range(5):
  x=90+(-1)**i*(26+6*i)
  line(90,185-i*4,x,213,11,c)
 poly([(45,214),(69,189),(77,135),(67,60),(98,56),(106,140),(113,191),(136,216)],c)
 for j in range(6):
  x=77+rng.randrange(21)
  line(x,rng.randrange(110,150),x+3,186+rng.randrange(15),2,c.split()[1])
 for d in [-1,1]:
  line(90,149,90+54*d,94,15,c)
  line(90+53*d,94,90+71*d,69,7,c)
  line(90+39*d,107,90+35*d,67,8,c)
  for j in range(7):
   x=90+d*(35+j*6)
   line(x,77,x,92+rng.randrange(50),1,leaf.split()[1])
 for j in range(35):
  x=rng.randrange(25,155);y=rng.randrange(23,87)+int(abs(x-90)*.23)
  oval(x,y,rng.randrange(15,22),rng.randrange(11,20),leaf if j%4 else c,10)
 for j in range(70):
  x=rng.randrange(19,160);y=rng.randrange(27,85)
  line(x,y,x+4,y-2,2,leaf.split()[2+j%2])
 for j in range(7):
  x=90+(-1)**j*(20+j*9)
  oval(x,205+rng.randrange(9),7,11,teal,8,j*.85)
begin("Solar • casa das janelas",540,248)
for j in [0,2,1]:
 x=152+(j-1)*83
 y=93 if j!=1 else 61
 box(x-42,y,84,145-y+60,plum)
 poly([(x-55,y+10),(x-20,y-28),(x,y-52),(x+20,y-28),(x+55,y+10)],blue)
 box(x-52,y+4,104,7,honey);star(x,y-20,7,honey)
 for row in range(2):
  for d in [-1,1]:
   a=x+d*18;b=y+30+row*43
   oval(a,b,12,15,honey);box(a-12,b,24,19,light)
   box(a-2,b-12,4,31,blue);box(a-10,b,20,3,wood)
 box(x-43,194,86,10,wood)
oval(152,170,22,28,wood);box(130,170,44,34,wood);star(152,164,10,honey)
for j in range(4):box(124-j*5,196+5*j,56+10*j,6,blue)
begin("Janela da lua",844,248)
for j in range(3):
 r=69-6*j
 oval(90,84,r,r,[wood,honey,blue][j]);box(90-r,84,2*r,116,[wood,honey,blue][j])
oval(105,72,27,27,light);oval(115,65,25,24,"35356d")
for j in range(36):
 x,y=rng.randint(41,138),rng.randint(67,186)
 if y>=100 or x<79:star(x,y,2+j%3,'c4b8e4',4)
for x in [60,90,120]:box(x-2,47 if x!=90 else 29,5,152,wood)
box(29,88,122,5,wood);box(29,142,122,5,wood)
for d in [-1,1]:
 x=90+d*53
 poly([(x-32,27),(x+30,27),(x+d*12,142),(x+21,199),(x-19,199),(x+d*3,145)],ruby)
 box(x-11,138,24,8,honey)
box(13,197,154,9,honey)

for k in [0,1]:
 begin("Expresso dimensional %d"%k,320*k,472)
 box(19,120,282,25,wood)
 if not k:
  box(31,40,93,82,ruby);box(20,28,115,15,teal)
  box(42,55,63,58,blue);box(54,62,38,42,light);box(71,62,4,42,wood)
  oval(200,95,83,37,teal);box(118,66,137,59,teal)
  for x in [126,177,231]:box(x,64,7,64,honey)
  box(219,33,30,34,wood)
  poly([(208,16),(260,16),(247,39),(221,39)],ruby);box(209,15,50,6,honey)
  oval(272,87,17,24,honey);oval(277,86,11,17,light)
  star(201,92,16,honey);poly([(275,133),(313,169),(264,169)],ruby)
 else:
  box(17,30,284,109,teal)
  box(9,23,300,17,wood)
  for j in range(5):
   x=32+j*54
   box(x,50,42,60,honey);box(x+4,54,34,52,light);box(x+18,54,6,52,wood)
   star(x+21,123,7,honey)
 box(16,134,283,9,honey)
 for j in range(4):
  x=56+64*j
  for r,c in [(30,ink),(26,ruby),(20,blue),(12,honey)]:oval(x,148,r,r,c)
 line(54,148,249,148,7,silver)
 for j in range(4):oval(56+64*j,148,5,5,honey)
begin("Almofada dos sonâmbulos",640,472)
for j in range(6):
 x=20+j*20
 oval(x,41,14,14,chalk)
box(9,15,122,27,cream)
box(6,12,128,8,light)
for j in range(13):box(10+j*10,33,6,2,"8c5595")
for x in [12,128]:star(x,18,9,rose)
begin("Tapete voador",780,472)
box(8,18,124,29,ruby)
box(8,22,124,3,honey)
box(5,42,130,5,honey)
for j in range(7):star(17+18*j,33,6,light,4)
for x in [9,132]:box(x,17,3,35,honey)
begin("Fecho",920,472)
oval(52,37,18,22,honey);oval(52,37,10,14,ink)
box(29,34,46,30,light);oval(52,47,6,6,black);box(49,47,6,10,black)
for j in range(3):
 begin("Nuvem de seda %d"%j,640+j*128,552)
 for k in range(6):
  oval(20+17*k,61+rng.randint(-6,6),17,15,[mist,blue,teal][j])
 oval(63,47,30,24,[mist,blue,teal][j])
# Fachada e horizonte recortado em duas camadas, cada módulo com 512 px.
for i in [0,1]:
 begin("Horizonte %d"%i,i*512,656)
 for j in range(16):
  x=17+32*j
  y=rng.randrange(30,106)
  line(x,215,x+6,y,13,blue if i==0 else plum)
  for d in [-1,1]:
   line(x,y+65,x+12*d,y+13,7,blue)
  for k in range(5):oval(x+rng.randint(-4,4),y+rng.randrange(-12,30),10,15,blue if i==0 else plum,8)
  if j%3==0:star(x,172,4,honey,4)
for name,x,y,v,faces,cols in batches:
 mesh=bpy.data.meshes.new(name)
 mesh.from_pydata(v,[],faces)
 ids={}
 for f,col in zip(mesh.polygons,cols):
  if col not in ids:
   ids[col]=len(ids);mesh.materials.append(material(col))
  f.material_index=ids[col]
 mesh.update()
 ob=bpy.data.objects.new(name,mesh)
 s.collection.objects.link(ob);ob.location=(x,-y,0)
s.render.filepath="//Bosque.png"
bpy.ops.wm.save_as_mainfile(filepath=str(dst/"Bosque.blend"),compress=True)
s.render.filepath=str(dst/"Bosque.png")
bpy.ops.render.render(write_still=True)
print("BOSQUE_OK",len(batches),sum(len(b[3]) for b in batches))
