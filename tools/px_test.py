import sys
from pixfin import *
import pixfin, toon3d as t3, gen_dolls as gd, faces, colorsys
from toon3d import *
def flat(color,*a,**k): return pixfin.flat_mat(color)
gd.mat=flat
H=("#1c0c14","#3a1626","#6b2c26","#a4532e")
D=("#8a2450","#d9688e","#ff9fb8","#ffd0d4")
RAMP={
"#4a1c10":H,"#642a16":("#1c0c14","#4a1c28","#813a28","#b86a38"),
"#ffd3b4":("#8a3f3c","#d98a78","#ffc8a0","#ffe2c0"),
"#fff3e8":("#7a5478","#c9a4c4","#fff0e4","#ffffff"),
"#ffcfcf":D,"#ffa9b4":D,"#ffc4c4":D,"#f49fb4":("#7a1c4a","#b84478","#e87098","#ff9cb4"),"#ffbcc4":D,"#ffd3d2":("#a8386a","#ec86a6","#ffbccb","#ffe6e2"),
"#e86f95":("#5c1040","#a82460","#e84888","#ff84ac"),"#f7a3bd":("#6e1448","#c43a78","#ff6ca0","#ffa8c4"),
"#8d92a6":("#2a2848","#54587e","#8a92b4","#bcc6dc"),"#f3f1f5":("#4a4a70","#a0a4c4","#e8ecf4","#ffffff"),
"#9fd08a":("#1f4438","#4a8a4c","#8cc85a","#c4ec7c"),
}
def auto(c):
    r,g,b=[v/255 for v in hexrgb(c)]; h,l,s=colorsys.rgb_to_hls(r,g,b); 
    def mk(l2,to,k,s2):
        d=((to-h+.5)%1)-.5; q=colorsys.hls_to_rgb((h+d*k)%1,min(max(l2,0),1),min(s2,1)); return "#%02x%02x%02x"%tuple(int(v*255) for v in q)
    return (mk(l*.3,.75,.35,s*.9),mk(l*.62,.75,.22,s),mk(l*.95,h,0,min(1,s*1.1)),mk(l+(1-l)*.5,.14,.15,s))
def doll(n,anims):
    build,_,w,h,ox,oy,_=gd.DOLLS[n]; pixfin.clear()
    cols,rows=max(len(v) for v in anims),len(anims)
    F=[]
    for r,ps in enumerate(anims):
        for i,p in enumerate(ps):
            d=Doll(T((i*w+ox)*U,0,-(r*h+oy)*U)@R("Z",-42)@S(U,U,U)); d.base_faces=F; build(d,p)
    W,HH=cols*w//2,rows*h//2
    num,lit,dep=reduce(*passes(W,HH,W*U,-HH*U,W*2*U))
    a=finish(num,lit,dep,{k:RAMP.get(k) or auto(k) for k in ids},jump=.13)
    faces.draw(a,F,lambda p:(p.x/U/2,-p.z/U/2))
    return Image.fromarray(a,"RGBA")
if __name__=="__main__":
    import time; t=time.time()
    A=gd.isis_anims(); ims=[doll("isis",[A["idle"][2][:2]+A["walk"][2][:2],A["jab"][2][1:2]+A["slam"][2][1:4],A["hurt"][2][:1]+A["down"][2]+A["spin"][2][1:3]])]
    B=gd.flor_anims(); ims.append(doll("flor",[B["idle"][2][:2]+B["walk"][2][1:3]+B["howl"][2][:1]]))
    Z=gd.zombie_anims(); ims.append(doll("bocejo",[Z["idle"][2][:1]+Z["walk"][2][:1]+Z["windup"][2][:1]+Z["cured"][2][:1]+Z["hurt"][2][:1]]))
    print(time.time()-t)
    W=Image.new("RGBA",(max(i.width for i in ims),sum(i.height for i in ims)),(70,40,120,255)); y=0
    for i in ims: W.alpha_composite(i,(0,y)); y+=i.height
    W.resize((W.width*4,W.height*4),0).save("/tmp/px.png")
