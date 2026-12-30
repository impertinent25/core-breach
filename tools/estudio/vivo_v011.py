"""Parque vivo. Blender 5.3 -b --factory-startup -t 2 -P tools/estudio/vivo_v011.py -- v011
MARIA_FLOR_OUT aponta para pasta nova. Para o piloto, acrescente --atores=pipoca.
São doze poses modeladas por atração, em coleções animadas de recorte.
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
W, H, OX, OY = 80, 64, 40, 55
roster = ['pipoca','vagao','balao','espia','malabares','menta','caldeira','carteiro']
times = [(80,80,80)]*len(roster)
stages = ('Preparar','Ação','Retorno')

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

    t=2*pi*i/12
    z=sin(t)
    def box(x,y,h,w,l,r,c):
        ell(x,y,h,(w,l,r),c,'box')
    def dot(x,y,h,r,c):
        ell(x,y,h,(r,r*.45,r),c)
    def face(x,y,h,col,ear=0,look=0,big=1):
        for s in (-1,1):
            if ear==0:
                ell(x+7*s,y,h+7,4*big,col)
                dot(x+7*s,y-3,h+7,2*big,pink)
            elif ear==1:
                ell(x+5*s,y,h+9,(3.5,3,9),col,'sphere',s*18+look*3)
                ell(x+5*s,y-2,h+10,(1.7,2,6),pink,'sphere',s*18+look*3)
        ell(x,y,h,(10*big,7,9*big),col)
        for s in (-1,1):
            ell(x+4*s+look,y-7,h+1,(1.6,1,.7 if i==10 else 2.4),dark)
            dot(x+6*s,y-6,h-2,1.5,red)
        dot(x+look,y-7,h-2,2,dark)
    if name=='pipoca':
        # The bear tracks the kernel. It bounces once on his head before he eats it.
        box(-23,0,8,13,8,7,red)
        for j in (-1,0,1):box(-23+j*8,-9,8,2,1,6,cream)
        box(-23,0,16,15,10,2,gold)
        tilt=at(12,9,3,-8, -12,0,5,8, 9,11,12,12)
        stick((-22,0,15),(-20+tilt*.5,0,28+z*3),7,blue,6)
        ell(-20+tilt*.5,0,29+z*3,(9,7,4),mint)
        x=at(21,20,18,18, 20,22,24,27, 26,22,21,21)
        h=at(19,15,18,24, 21,17,14,23, 24,16,19,20)
        ell(x,0,h-10,(10,7,9),mint)
        face(x,0,h,orange,0,-1)
        for s in (-1,1):
            ell(x+6*s,0,4,(5,6,3),wine)
            ell(x+10*s,-3,h-6+5*z,4,orange)
        kx=at(-14,-15,-13,-5, 6,18,24,32, 35,24,20,21)
        kh=at(32,33,45,57, 62,53,33,43, 39,22,16,15)
        if i<10:
            for m in range(3):ell(kx+2.1*cos(m*2+t),-9,kh+2*sin(m*2+t),3,cream if m else gold)

    elif name=='vagao':
        # The front passenger laughs while the rear one ducks.
        for s in (-1,1):
            h=26+4*sin(t+s)
            face(s*12,0,h,cream if s<0 else mint,1 if s<0 else 0,1)
            stick((s*17,0,17),(s*25,-3,h+7*z),3,orange)
            ell(s*25,-3,h+7*z,4,gold)
            dot(s*17,0,5,6,dark)
            dot(s*17,-3,5,3,gold)
        box(0,0,14,26,10,7,red)
        box(0,0,20,28,11,2,gold)
        box(0,-10,14,24,1,2,cream)
        for s in (-1,0,1):dot(s*16,-12,14,3,gold)
        stick((-24,0,20),(-27,0,47),1.35,blue)
        box(-34,0,43+z,7,2,4,mint)
    elif name=='balao':
        # A wind-driven basket, a squeaking burner, and an inquisitive pilot.
        x=3*cos(t)
        for s in (-1,1):
            stick((s*8+x,0,10),(s*15,0,38),1.25,wine)
        face(x,0,13,cream,0,1)
        box(x,0,6,11,9,5,orange)
        box(x,0,10,13,9,1.7,gold)
        ell(0,0,30,(3,3,4+2*z),gold)
        for j in range(-2,3):
            ell(j*7,0,48-abs(j)*1.8,(7,11,16-abs(j)*1.7),red if j%2 else cream)
        ell(0,-7,47,(6,7,18),red)
        box(0,0,30,7,6,2,blue)
        dot(-3,-14,55+z,3,pink)
    elif name=='espia':
        # Two apparitions hiding behind a brass ledge, startled by the train.
        box(0,0,6,32,7,5,violet)
        box(0,-1,11,34,8,2,gold)
        for x in (-24,-12,0,12,24):dot(x,-8,6,2,orange)
        for s in (-1,1):
            j=(i+(1 if s>0 else 0))%12
            z=(9,13,22,30,30,29,32,35,39,24,15,11)[j]
            x=s*(13+2*sin(t*2+s))
            ell(x,0,z,(11,8,11),cream if s<0 else mint)
            box(x,1,z-4,10,6,6,cream if s<0 else mint)
            for k in (-1,1):
                ell(x+k*4+(2 if j<5 else -2),-7,z+1,(1.7,1.4,4 if j in (7,8) else 2.6),dark)
                ell(x+k*6,-8,13+max(0,z-32),3,cream)
            if j>=6:dot(x,-8,z-5,3,dark)
    elif name=='malabares':
        # A clown on a unicycle, one candy lands on the cap.
        x=6*sin(t)
        dot(x,0,8,8,blue)
        for s in (-1,1):
            dot(x+4*cos(t*2)*s,-4,8+4*sin(t*2)*s,2,gold)
        ell(x,0,20,(9,6,10),violet)
        face(x,0,32,cream,2)
        dot(x,-9,30,3,red)
        ell(x,0,44,(5,4,7),orange,'cone',-10*z)
        for s in (-1,1):
            p=(x+s*18,-3,25+s*7*z)
            stick((x,0,23),p,2.4,red)
            ell(*p,4,cream)
        for j in range(3):
            a=(i+4*j)%12/12
            flip=1 if j!=1 else -1
            ax=x+flip*(36*a-18)
            az=31+32*4*a*(1-a)
            ell(ax,-5,az,4.3,(mint,gold,pink)[j])
            dot(ax-1,-9,az+1,1.6,cream)
    elif name=='menta':
        # Pressure drives the pistons in opposite phase and releases steam.
        box(0,0,5,32,8,5,blue)
        box(0,-4,6,30,6,2,mint)
        for s in (-1,1):
            x=s*20
            h=29+10*z*s
            box(x,0,16,9,8,10,violet)
            box(x,0,24,11,9,2,gold)
            box(x,0,24+(h-24)*.5,4,6,max(2,abs(h-24)*.5),mint)
            box(x,0,h,10,10,3,red)
            for j in range(3):
                v=((i+6*(s>0)+j*2)%12)/12
                if v<.75:
                    ell(x+s*8*v,0,max(h,29)+6+22*v,(3+4*v,4,3+3*v),cream if j==0 else mint)
        dot(0,-11,17,12,dark)
        dot(0,-14,17,10,cream)
        stick((0,-20,15),(9*z,-20,19+6*cos(z)),1.6,red)
    elif name=='caldeira':
        # Candy emerges from an overheated pot. The little fish arcs back in.
        ell(0,0,12,(23,13,12),violet)
        ell(0,0,20,(25,14,5),gold)
        ell(0,-5,22,(21,12,4),mint)
        for x in (-10,10):dot(x,-12,11,4,orange)
        for j in range(4):
            u=((i+j*3)%12)/12
            ell(-16+j*10,-1,22+u*16,2+3*u,green)
        v=i/11
        h=17+37*4*v*(1-v)
        x=-17+34*v
        if 0<i<11:
            d.m @= T(x,0,h) @ R('Y',-57+114*v)
            ell(0,0,0,(12,7,8),orange)
            for s in (-1,1):
                ell(-11,0,s*4,(8,3,4),red,'sphere',s*38)
            eye(5,-6,1,3.3)
            ell(-2,-6,0,(5,2,3),gold)
    elif name=='carteiro':
        # A firefly postman pedals his little airship to the next stop.
        for s in (-1,1):
            a=s*(34+32*z)
            ell(s*12,4,20,(6,5,14),mint,'sphere',a)
        face(0,0,16,cream,0,1)
        box(0,0,24,9,7,3,blue)
        box(5,-4,22,7,6,1,blue)
        box(0,-6,8,14,5,7,cream)
        for s in (-1,1):
            stick((s*14,-12,15),(0,-12,6),1,red)
        dot(0,-13,6,2,gold)
        stick((0,0,26),(0,0,35),1.6,blue)
        ell(0,0,35,(max(1,abs(19*cos(t*2))),3,2),gold)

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
        if j==0 or i==5:sc.timeline_markers.new('Momento chave' if i==5 else stages[row],frame=t)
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
    assert len(set(f.tobytes() for f in frames))>=10
    out=base.root/'renders'/(name+'.png')
    base.png(out,sheet)
    base.png(base.root/'previews'/(name+'.png'),sheet.repeat(3,0).repeat(3,1))
    save(out,n)
    print('READY',name,flush=True)

selection=next((a.split('=')[1].split(',') for a in sys.argv if a.startswith('--atores=')),roster)
for n,name in enumerate(roster):
    if name in selection:
        base.name=name
        make()
