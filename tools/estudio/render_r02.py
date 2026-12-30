import sys,os,bpy,types,zlib,struct
import numpy as np
from pathlib import Path
project=Path(__file__).resolve().parents[2]
root=Path(os.environ['MARIA_FLOR_OUT']).resolve()
for folder in ['renders','passes','previews','cenas','sprites']:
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
for name in sys.argv[sys.argv.index('--')+2:]:
 if name in ['isis','flor']:
  import sheets32 as sh
  sh.reduce=pf.reduce
  sh.passes=render
  doll,anim,cw,ch,ox,oy,cols,own=sh.SHEETS[name]
  poses=anim()['idle'][2][:1]
  a,part=sh.strip(doll,poses,cw,ch,ox,oy,own)
  path=root/'renders'/f'{name}_{version}.png'
  png(path,a)
  png(root/'previews'/path.name,a.repeat(6,0).repeat(6,1))
  save_scene(path)
  continue
 i=int(name[-1]) if name!='fundo' else None
 def build(s):
  s.m=st.T(-i*st.DU,0,0)
  st.wall(s)
 def gen(rough):
  if i==None:return px.layer32(1350,270,st.deep2,44,3,rust=9,rough=rough)
  return px.dm(px.layer32(st.TILE,270,build,44,5+i,rust=.7,rough=rough),(.9,.88,.97))
 cache=[]
 def render_once(w,h,cx,cz,width,sun,cover=.42):
  if not cache:
   parts=[]
   for start in range(0,w,180):
    span=min(180,w-start)
    vals=pf.reduce(*render(span,h,cx+((start+span/2)/w-.5)*width,cz,width*span/w,sun=sun),cover=cover)
    parts.append(vals)
    for ob in list(bpy.context.scene.objects):
     if ob.type in ('CAMERA','LIGHT'):bpy.data.objects.remove(ob,do_unlink=True)
   cache.append(tuple(np.hstack(v) for v in zip(*parts)))
  return tuple(v.copy() for v in cache[0])
 px.passes=render_once
 px.reduce=lambda *args,**kw:args
 original=np.fromfile(root/'passes'/f'{name}.rgba',np.uint8).reshape(270,-1,4)
 A=gen(.9)
 B=gen(.68)
 C=gen(.48)
 # Use only original opaque 3D pixels. Protect hand-drawn syrup, floor and collision silhouettes.
 mask=(original[:,:,3]==255)&(A[:,:,3]==255)&(original==A).all(2)
 mask[168:]=False
 print(name,'MATCH',mask.sum(),(original[:168,:,3]==255).sum(),flush=True)
 def tune(img,k):
  out=original.copy()
  x=img[...,:3].astype(float)
  lum=x@np.array([.2126,.7152,.0722])
  j=mask&(x.max(2)>34)
  out[j,:3]=np.rint(x*(1-k)+lum[...,None]*k)[j].astype(np.uint8)
  return out
 results=[original,tune(B,.065),tune(C,.11)]
 for key,a in zip('ABC',results):
  path=root/'renders'/f'{name}_{version}_{key}.png'
  png(path,a)
  print(key,'pixels',np.any(a!=original,axis=2).sum(),flush=True)
 png(root/'previews'/f'{name}_{version}.png',np.vstack([a[:168,:480,:] for a in results]).repeat(2,0).repeat(2,1))
 png(root/'renders'/f'{name}_{version}_base.png',A)
 bpy.context.scene.render.resolution_x=A.shape[1]*4
 pf.t3.camera(A.shape[1]*st.Q/2*st.U,44*st.U,A.shape[1]*st.Q*st.U)
 save_scene(root/'renders'/f'{name}_{version}_B.png')

