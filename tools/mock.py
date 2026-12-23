from px_test import *
import px_test
def mock(x0=332,out="/tmp/mock.png"):
    s=Image.open("/tmp/n_ceu.png").convert("RGBA"); W=Image.new("RGBA",(320,180)); W.paste(s,(-140,0))
    W.alpha_composite(Image.open("/tmp/n_fundo.png"),(0,2),(60,0,380,118)); W.alpha_composite(Image.open("/tmp/n_p.png"),(0,0),(x0-330,0,x0-10,180))
    A=gd.isis_anims(); F=gd.flor_anims(); Z=gd.zombie_anims(); R=gd.zombie_anims(run=True)
    def one(n,p):
        w,h,ox,oy=gd.DOLLS[n][2:6]; return doll(n,[[p]]),ox//2,oy//2
    L=[("bocejo",Z["walk"][2][1],255,134,1),("rodinha",R["windup"][2][0],214,152,1),("flor",F["walk"][2][1],92,150,0),("isis",A["slam"][2][2],150,158,0),("bocejo",Z["idle"][2][0],40,140,0)]
    sh=np.zeros((180,320),bool); yy,xx=np.mgrid[0:180,0:320]
    a=np.array(W)
    for n,p,x,y,f in L:
        m=(np.hypot((xx-x)/13,(yy-y)/3.4)<1); a[m,:3]=(a[m,:3]*.0+np.array([14,6,38])).astype(np.uint8)
    W=Image.fromarray(a)
    for n,p,x,y,f in L:
        i,ox,oy=one(n,p)
        if f: i=i.transpose(0); ox=i.width-ox
        W.alpha_composite(i,(x-ox,y-oy))
    W.resize((1280,720),0).save(out)
mock()
