import sys,os,bpy,types,zlib,struct
import numpy as np
from pathlib import Path
project=Path(__file__).resolve().parents[2]
root=Path(os.environ['MARIA_FLOR_OUT']).resolve()
for folder in ['renders','passes','previews','cenas']:
 (root/folder).mkdir(parents=True,exist_ok=True)
sys.path.insert(0,str(project/'tools'))
# The called functions return NumPy arrays and never use Pillow.
try: import PIL
except ImportError:
 sys.modules['PIL']=types.SimpleNamespace(Image=None)
import stage32 as st,px32 as px,pixfin as pf
def png(path,a):
 def ch(t,d):return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
 h,w,c=a.shape
 raw=b''.join(b'\0'+row.tobytes() for row in a)
 path.write_bytes(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>2I5B',w,h,8,6 if c==4 else 2,0,0,0))+ch(b'IDAT',zlib.compress(raw,6))+ch(b'IEND',b''))
version=sys.argv[sys.argv.index('--')+1]
def render(*args,**kw):
 return pf.passes(*args,**kw,tmp=str(root/'passes'/f'{name}_{version}'))
def save_scene(out):
 sc=bpy.context.scene
 sc.render.filepath=f'//../passes/{name}_revisao.png'
 for m,key in zip([bpy.data.materials.get('id%d'%(i+1)) for i in range(len(pf.ids))],pf.ids):
  if m:
   if isinstance(key,tuple): c=px.hexrgb(px.bk.N(key)[2])
   else:c=px.hexrgb(key)
   m.diffuse_color=(*(np.array(c)/255)**2.2,1)
 for ar in bpy.context.screen.areas:
  if ar.type=='VIEW_3D':
   ar.spaces.active.region_3d.view_perspective='CAMERA'
   ar.spaces.active.shading.color_type='MATERIAL'
   ar.spaces.active.shading.light='FLAT'
 img=bpy.data.images.load(str(out));img.pack()
 for screen in bpy.data.screens:
  if screen.name.startswith('Rendering'):
   for ar in screen.areas:
    if ar.type=='IMAGE_EDITOR':ar.spaces.active.image=img
 print('MESHES',name,len([o for o in sc.objects if o.type=='MESH']),flush=True)
 bpy.ops.wm.save_as_mainfile(filepath=str(root/'cenas'/f'{name}_{version}.blend'))
import sheets32 as sh,gen_dolls as gd,json
from toon3d import T,R,S,unit
from math import sin,cos,pi
sh.passes=render

preview=[]
def mat(c):return gd.mat(c,.6)
from math import tau
import toon3d
gold='#ffc23d';cream='#fff3e8';red='#e86f95';blue='#4a5f9c';dark='#231632';mint='#44cbb6';violet='#8056be';green='#9fd08a';wine='#7a3d50';pink='#f7a3bd';orange='#e8804a'
roster=['mordeficha','pisca','caramelo','rodaranha','suspiro']
def model(d,p):
 anim,u=p['anim'],p['u']
 t=u*tau
 go=anim in ['walk','crun','dance']
 attack=sin(min(u*2,1)*pi) if anim=='attack' else 0
 duck=anim=='windup'
 hurt=anim in ['hurt','hurt2','fly','down','splat']
 scale=1-.6*u if anim=='melt' else .52 if anim=='down' else .8 if duck else 1
 d.m=R('Z',42)@T(attack*6,0,0)@R('Y',-12 if hurt else 3*sin(t) if go else 0)@S(1,1,scale)
 def ell(x,y,z,r,c,kind='sphere',rot=0):d.ell((x,y,z),r,mat(c),R('Y',rot),kind)
 def stick(x,y,r,c,end=None):d.cap(x,y,r,r if end is None else end,mat(c))
 def eye(x,y,z,r):
  ell(x,y,z,(r,r*.6,r if not hurt else r*.32),cream)
  if not hurt:
   ell(x+r*.27,y-r*.54,z,(r*.54,r*.2,r*.75),dark)
   ell(x+r*.11,y-r*.77,z+r*.34,r*.21,cream)
 if n==0:
  # Mouth-hinged ticket chest
  z=19+abs(sin(t))*(5 if go else 1)
  for u1 in (-1,1):
   for u2 in (-1,1):
    xx=u1*19+sin(t)*u1*u2*(7 if go else 1);zz=4+max(0,cos(t)*u1*u2)*6*go
    stick((u1*15,u2*10,z),(xx,u2*10,zz),4,wine)
    ell(xx,u2*10,zz,(7,6,4),gold,'box')
  ell(0,0,z,(24,14,9),wine,'box')
  ell(0,0,z+7,(25,15,3),gold,'box')
  gap=11+sin(t)*2+attack*14
  ell(0,0,z+9+gap/2,(23,13,gap/2+1),dark,'box')
  ell(5,-14,z+10,(8,4,3),red)
  for x in (-18,-9,0,9,18):
   ell(x,-15,z+gap+9,(4,3,7),cream,'cone',180)
  ell(0,0,z+gap+15,(24,15,9),orange,'box')
  ell(0,0,z+gap+9,(25,16,2),gold,'box')
  for x in (-16,16):ell(x,-15,z+gap+16,(3,2,8),gold,'box')
  for x in (-5,7):eye(x,-18,z+gap+18,5.5)
  ell(0,-16,z,(6,3,6),gold,'box')
  ell(0,-19,z,(2,1,3),dark)
 elif n==1:
  # Kite bat with an oversized iris
  z=36+sin(t)*5-attack*10
  for s in (-1,1):
   f=cos(t)*14
   pts=[(s*8,1,z+5),(s*30,1,z+19+f*.3),(s*55,1,z+12+f),(s*42,1,z-11+f),(s*32,1,z-3+f*.6),(s*22,1,z-17+f*.4),(s*14,1,z-9)]
   m=toon3d.mesh_from('asa',pts,[(0,1,2),(0,2,4),(2,3,4),(0,4,5),(0,5,6)],False)
   d.obj(m,st.Matrix.Identity(4),mat(violet))
   for j in [0,1]:stick(pts[j],pts[j+1],2.4,blue)
   stick(pts[1],pts[4],1.35,red)
   ell(s*9,0,z+10,(6,5,17),violet,'cone',s*20)
   ell(s*6,0,z-13,(3,3,7),gold)
  ell(0,0,z,(17,12,18),blue)
  eye(2,-11,z+2,12)
  for x in (-4,7):ell(x,-11,z-9,(3,3,7+attack*7),cream,'cone',180)
 elif n==2:
  # Rolling candy shell
  w=sin(t)*4
  ell(-1,0,7,(34+w,11,7),mint)
  ell(21+attack*12,0,17,(13,10,15),green)
  for x in (15,28):
   X=x+attack*12
   stick((X,0,23),(X+cos(t)*3,0,40+w),2.6,mint)
   eye(X+cos(t)*3,-1,40+w,6)
  ell(24+attack*12,-9,17,(5,2,2+attack*3),dark)
  ell(-11,0,29,(24,16,24),red)
  pts=[]
  for k in range(34):
   a=k*.355+(t if go else .3*sin(t));rr=1+k*.61
   pts.append((-11+rr*cos(a),-16+rr*rr*.014,29+rr*sin(a)))
  for j in range(len(pts)-1):stick(pts[j],pts[j+1],2.7,cream)
 elif n==3:
  # Wheel spider
  z=24+sin(t*2)*2
  for s in (-1,1):
   for k in range(4):
    f=t+k*pi/2+s
    m=(s*(20+k*6),k*4,z+6-k*2+cos(f)*5)
    stick((0,0,z-5),m,2.3,gold)
    stick(m,(s*(18+k*8+sin(f)*5)+attack*11,k*4,3+max(cos(f),0)*9*go),2.4,blue,1.2)
    ell(*m,3,red)
  d.obj(unit('torus'),T(0,0,z+19)@R('X',90)@S(20,20,11),mat(blue))
  for k in range(8):
   a=k*pi/4+(t if go else sin(t)*.15)
   q=(20*cos(a),0,z+19+20*sin(a))
   stick((0,0,z+19),q,1.5,gold)
   ell(*q,4,[red,mint,gold,orange][k%4],'box')
  ell(0,-2,z+19,6,gold)
  ell(0,-6,z-4,(16,9,11),blue)
  for x in (-6,6):eye(x,-15,z-3,5)
 elif n==4:
  # Floating cotton jelly
  z=48+sin(t)*4
  for j in range(5):
   x=(j-2)*9
   v=(x,0,z)
   for k in range(1,6):
    q=(x+sin(t+j*.7+k)*6+attack*k*4,j,z-k*(7+cos(j)*.7))
    stick(v,q,3 if k<4 else 2,pink if j%2 else violet)
    v=q
   ell(*v,3.5,gold)
  for k in range(8):
   a=k*pi/4
   ell(20*cos(a),0,z+12*sin(a),(13,11,12),red if k>4 else pink)
  ell(0,-5,z,(23,12,17),pink)
  for x in (-13,0,13):eye(x,-16,z+(6 if not x else 0),6 if x else 8)
  ell(2,-16,z-7,(5,2,2+attack*3),wine)
for n,name in enumerate(roster):
 if name not in sys.argv:continue
 gd.DOLLS[name]=(model,)
 a=sh.an.zumbi()
 frames=[];meta={}
 for anim,(fps,loop,poses) in a.items():
  meta[anim]=dict(start=len(frames),n=len(poses),fps=fps,loop=loop)
  frames.extend([dict(anim=anim,u=k/len(poses)) for k in range(len(poses))])
 idle,_=sh.strip(name,frames[:1],112,100,52,88,False)
 path=root/'renders'/f'{name}_{version}.png'
 png(path,idle)
 save_scene(path)
 preview.append(idle)
 if len(preview)==5:
  row=np.hstack([it[18:94,5:105] for it in preview]).repeat(3,0).repeat(3,1)
  png(root/'previews'/f'monstros_{version}.png',row)
  row[:,:,:3]=38
  png(root/'previews'/f'silhuetas_{version}.png',row)
 if 'proof' in sys.argv:continue
 sheet=np.zeros((100*((len(frames)+7)//8),896,4),np.uint8)
 for j in range(0,len(frames),8):
  part=frames[j:j+8]
  ar,_=sh.strip(name,part,112,100,52,88,False)
  sheet[j//8*100:j//8*100+100,:ar.shape[1]]=ar
 info=dict(cols=8,rows=len(sheet)//100,w=112,h=100,ox=52,oy=88,anims=meta,neck=26)
 png(root/'renders'/f'{name}.png',sheet)
 (root/'renders'/f'{name}.json').write_text(json.dumps(info),encoding='utf8')
 print('READY',name,len(frames),flush=True)

