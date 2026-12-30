"""Ataques da v008. Blender em segundo plano com -- v008 --atores=mordeficha,pisca
Aponte MARIA_FLOR_OUT a uma pasta nova. Sem --atores, gera os cinco.
A imagem final em renders/ usa o mesmo pivô, escala e paleta de render_r06.
"""
import os, sys
from pathlib import Path
from math import pi, sin, cos
import bpy
import numpy as np

sys.dont_write_bytecode=True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import render_r06 as base
from render_r06 import (R, S, T, sh, unit, mat, gold, cream, red, blue, dark,
                        mint, violet, green, wine, pink, orange, toon3d)
W, H, OX, OY = 112, 100, 52, 88
times = [(65,32,48),(75,32,56),(80,40,60),(75,36,60),(90,40,65)]
stages = ('Aviso','Ataque','Retorno')

def pose(d, p):
    i = p['i']
    row = i//4
    col = bpy.data.collections.new('%02d %s'%(i+1, stages[row]))
    bpy.context.scene.collection.children.link(col)
    d.col = col
    d.base = T(0,0,-row*H*sh.Q*sh.U) @ d.base
    d.m = R('Z',42)
    def ell(x,y,z,r,c,kind='sphere',rot=0):
        d.ell((x,y,z),r,mat(c),R('Y',rot),kind)
    def stick(a,b,r,c,end=None):
        d.cap(a,b,r,r if end is None else end,mat(c))
    def eye(x,y,z,r,blink=1):
        ell(x,y,z,(r,r*.6,r*blink),cream)
        ell(x+r*.27,y-r*.54,z,(r*.54,r*.2,r*.75*blink),dark)
        if blink>.5: ell(x+r*.11,y-r*.77,z+r*.34*blink,r*.21,cream)
    def at(*values):
        assert len(values)==12
        return values[i]
    if name == 'mordeficha':
        # The chest loads against its feet. The lid pivots about the rear hinge.
        x=at(0,-3,-7,-10, 2,10,11,7, 3,-1,-1,0)
        z=at(19,16,14,12, 21,25,19,13, 14,21,20,19)
        gap=at(11,16,21,25, 26,16,5,4, 5,9,12,11)
        for s in (-1,1):
            for v in (-1,1):
                foot=s*19+s*v+x*.3
                toe=4+at(0,0,0,0, 2,7,4,0, 0,0,0,0)*(1 if s<0 else .5)
                stick((x+s*15,v*10,z),(foot,v*10,toe),4,wine)
                ell(foot,v*10,toe,(7,6,4),gold,'box')
        d.m @= T(x,0,z)
        ell(0,0,0,(24,14,9),wine,'box')
        ell(0,0,7,(25,15,3),gold,'box')
        ell(0,-16,0,(6,3,6),gold,'box')
        ell(0,-19,0,(2,1,3),dark)
        ell(0,0,9+gap*.5,(23,13,gap*.5+1),dark,'box')
        ell(5,-14,10,(8,4,3),red)
        if gap>=16:
            # Brass coil on the hinge winds visibly as the chest crouches.
            for j in range(6):
                a=(-17+(-1)**j*3,-15,10+gap*j/6)
                b=(-17-(-1)**j*3,-15,10+gap*(j+1)/6)
                stick(a,b,1.35,gold)
        d.m @= T(0,0,gap+9) @ R('Y',at(0,-4,-8,-10, -11,3,5,0, 0,-2,1,0))
        for u in (-18,-9,0,9,18):ell(u,-15,0,(4,3,7),cream,'cone',180)
        ell(0,0,6,(24,15,9),orange,'box')
        ell(0,0,0,(25,16,2),gold,'box')
        for u in (-16,16):ell(u,-15,7,(3,2,8),gold,'box')
        for u in (-5,7):eye(u,-18,9,5.5,.3 if i in (6,7) else 1)

    elif name == 'pisca':
        # Fold the leading edge, climb and release the light through the iris.
        z=at(36,40,44,46, 42,33,27,30, 35,40,38,36)
        f=at(14,5,-11,-19, -7,18,26,14, -3,-9,4,13)
        spread=at(55,48,37,28, 41,62,57,49, 41,48,53,55)
        pulse=at(0,.23,.58,.85, 1,1,.76,.32, .2,.08,0,0)
        for s in (-1,1):
            def wing(x,h):
                return (s*x*spread/55,1,z+h)
            pts=[(s*8,1,z+5),wing(30,19+f*.3),wing(55,12+f),
                 wing(42,-11+f),wing(32,-3+f*.6),wing(22,-17+f*.4),(s*14,1,z-9)]
            mesh=toon3d.mesh_from('Asa',pts,[(0,1,2),(0,2,4),(2,3,4),(0,4,5),(0,5,6)],False)
            d.obj(mesh,base.st.Matrix.Identity(4),mat(violet))
            for j in (0,1): stick(pts[j],pts[j+1],2.4,blue)
            stick(pts[1],pts[4],1.35,red)
            ell(s*9,0,z+10,(6,5,17),violet,'cone',s*(20+pulse*17))
            ell(s*6,0,z-13,(3,3,7),gold,'sphere',s*f)
        ell(0,0,z,(17,12,18),blue)
        for x in (-4,7):ell(x,-11,z-9,(3,3,7+pulse*4),cream,'cone',180)
        if pulse<.1:
            eye(2,-11,z+2,12,.27 if i==9 else 1)
        else:
            r=12+4*pulse
            ell(2,-11,z+2,(r,7,r),cream)
            ell(3,-17,z+2,(r*.75,3,r*.8),gold if pulse>.55 else mint)
            ell(3,-20,z+2,(r*.46,2,r*.58),dark if i<4 else violet)
            for angle in (0,90):
                ell(3,-22,z+2,(2.5,1,2+8*pulse),cream,'sphere',angle)
    elif name == 'caramelo':
        tuck=at(0,.38,.8,1, .5,0,0,.1, .27,.12,0,0)
        spit=at(0,0,0,0, .33,1,.83,.41, .18,.09,.05,0)
        roll=at(0,.2,.52,.75, .32,-.54,-.66,-.4, -.18,.1,.07,0)
        x=21-17*tuck+14*spit
        z=17-5*tuck+9*spit
        ell(-1+4*spit,0,7,(34-5*tuck+7*spit,11,7),mint)
        if spit>.15:
            stick((x-13*spit,0,8),(x,0,z),9,green,11)
        ell(x,0,z,(13,10,15-3*tuck),green,'sphere',spit*24)
        for u in (-6,7):
            top=(x+u+3-9*tuck-6*spit,0,z+23-13*tuck+2*spit)
            stick((x+u,0,z+6),top,2.6,mint)
            eye(top[0],-1,top[2],6,.4 if i in (3,6) else 1)
        if spit>.16:
            ell(x+6,-8,z+2,(8,6,7),orange)
            ell(x+6,-12,z+2,(6,3,5),wine)
            ell(x+7,-14,z+2,(4,2,3),gold)
        else:
            ell(x+3,-9,z,(5,2,2+tuck*4),dark)
        sx=-11+5*tuck-3*spit
        ell(sx,0,29,(24,16,24),red)
        for k in range(34):
            a=k*.355+roll
            r=1+k*.61
            tip=(sx+r*cos(a),-16+r*r*.014,29+r*sin(a))
            if k: stick(prev,tip,2.7,cream)
            prev=tip
    elif name == 'rodaranha':
        # The wheel winds backwards while the first legs lift. All hit together.
        z=at(24,26,33,38, 31,14,15,18, 20,26,25,24)
        wind=at(0,-.21,-.5,-.84, -.63,.06,.44,.65, .81,.86,.82,.79)
        raised=at(0,.3,.73,1, .7,0,0,0, 0,0,0,0)
        spread=at(0,1,-3,-7, 5,17,16,14, 10,5,2,0)
        for s in (-1,1):
            for k in range(4):
                f=k*pi/2+s
                lift=raised*(1-k/3)
                knee=(s*(20+k*6+spread*.8+lift*14),k*4,z+6-k*2+cos(f)*5+lift*17)
                toe=(s*(18+k*8+sin(f)*5+spread+lift*41),k*4,3+lift*37)
                stick((0,0,z-5),knee,2.3,gold)
                stick(knee,toe,2.4,blue,1.2)
                ell(*knee,3,red)
                if k==0:ell(*toe,(4,4,3),gold)
        d.obj(unit('torus'),T(0,0,z+19)@R('X',90)@S(20,20,11),mat(blue))
        for k in range(8):
            a=k*pi/4+wind
            q=(20*cos(a),0,z+19+20*sin(a))
            stick((0,0,z+19),q,1.5,gold)
            ell(*q,4,[red,mint,gold,orange][k%4],'box')
        ell(0,-2,z+19,6,gold)
        ell(0,-6,z-4,(16,9,11),blue)
        for x in (-6,6):eye(x,-15,z-3,5,.32 if i==5 else 1)
    elif name == 'suspiro':
        z=at(48,51,54,56, 53,47,44,43, 46,49,50,48)
        air=at(0,.35,.72,1, 1,.57,.18,-.15, -.08,.07,.05,0)
        blow=at(0,0,0,0, .26,1,.95,.71, .45,.16,.02,0)
        for j in range(5):
            x=(j-2)*9
            v=(x,0,z)
            for k in range(1,6):
                wave=sin(j*.7+k+i*.56)*6
                q=(x*(1+air*k*.11)+wave-blow*k*5,j,z-k*(7+cos(j)*.7-blow*1.7))
                stick(v,q,3 if k<4 else 2,pink if j%2 else violet)
                v=q
            ell(*v,3.5,gold)
        for k in range(8):
            a=k*pi/4
            ell((20+air*9)*cos(a),0,z+(12+air*6)*sin(a),
                (13+air*3,11,12+air*3),red if k>4 else pink)
        ell(0,-5,z,(23+air*7,12,17+air*6),pink)
        for x in (-13,0,13):eye(x*(1+air*.24),-16,z+(6 if not x else 0),6 if x else 8,.3 if i in (6,7) else 1)
        if air>.1 or blow>.1:
            for s in (-1,1):
                ell(15*s,-12,z-8,(6+7*air,6,5+6*air),red)
            ell(2+7*blow,-18,z-9,(7,4,6),cream)
        ell(2+7*blow,-21,z-7-2*blow,(5,2,2+blow*3),wine)

def save(out, n):
    # Editable stop-motion. One collection per pose. Keys hold geometry over
    # the real gameplay interval. Full atlas remains packed in Rendering.
    sc = bpy.context.scene
    sc.render.fps=100
    sc.frame_start=1
    sc.frame_end=sum(times[n])
    sc.render.resolution_x//=4
    sc.render.resolution_y//=3
    sc.camera.data.ortho_scale/=4
    sc.camera.location.x/=4
    sc.camera.location.z/=3
    for idx,c in enumerate(sc.collection.children):
        if not c.name[:2].isdigit(): continue
        i=int(c.name[:2])-1
        row,j=divmod(i,4)
        t=1+sum(times[n][:row])+round(j*times[n][row]/4)
        end=1+sum(times[n][:row])+round((j+1)*times[n][row]/4)
        if j==0 or i==5:sc.timeline_markers.new('Emissão' if i==5 else stages[row],frame=t)
        for o in c.objects:
            o.location.x-=j*W*sh.Q*sh.U
            o.location.z+=row*H*sh.Q*sh.U
            for frame,hidden in ((0,True),(t,False),(end,True)):
                o.hide_render=o.hide_viewport=hidden
                o.keyframe_insert('hide_render',frame=frame)
                o.keyframe_insert('hide_viewport',frame=frame)
    sc.frame_set(1+times[n][0]+round(times[n][1]/4))
    base.save_scene(out)

def make():
    sh.gd.DOLLS[name]=(pose,)
    def mount(doll,poses,*args):
        # Assemble one orthographic shot of twelve independently modeled poses.
        base.pf.clear()
        for i in range(12):
            d=sh.Doll(T((i%4*W+OX)*sh.Q*sh.U,0,-OY*sh.Q*sh.U)
                      @ R("Z",-42) @ S(sh.U,sh.U,sh.U))
            pose(d,{'i':i})
        return []
    sh.montar=mount
    sheet,_=sh.strip(name,[{}]*4,W,H*3,OX,OY,False)
    frames=sheet.reshape(3,H,4,W,4).transpose(0,2,1,3,4).reshape(12,H,W,4)
    for i,a in enumerate(frames):
        y,x=np.where(a[:,:,3]>0)
        assert min(y.min(),x.min(),H-1-y.max(),W-1-x.max())>1,(name,i)
    assert len(set(f.tobytes() for f in frames))==12
    out=base.root/'renders'/(name+'.png')
    base.png(out,sheet)
    base.png(base.root/'previews'/(name+'.png'),sheet.repeat(3,0).repeat(3,1))
    save(out,n)
    print('READY',name,flush=True)

selection=next((a.split('=')[1].split(',') for a in sys.argv if a.startswith('--atores=')),base.roster)
for n,name in enumerate(base.roster):
    if name in selection:
        base.name=name
        make()
