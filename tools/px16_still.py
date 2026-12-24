"""A mesma cena da amostra 32 bits, na versão 320x180."""
from px_film import *
cam=46; a=backdrop(0); put(a,D["deep"],-6,0)
for im,x,y in((G1[1],16-cam*.5,-2),(G2[2],123-cam*.5,34),(G3[2],196-cam*.5,12),(G1[4],272-cam*.5,8),(G2[1],228-cam*.5,64)): put(a,im,x,y)
for X in range(0,W2,6): a[47:50,X:X+4]=hexrgb("#141030"); a[47,X:X+3]=hexrgb("#a88040")
for i,(x,y) in enumerate(((-22,50),(74,54),(166,44),(244,53))): put(a,HR[(3,0,2,1)[i]],x,y)
put(a,D["wall"],-cam,0); fall(a,206-cam,42,118,9,0); a[FL:]=D["floor"][:,cam:cam+W2,:3]; fall(a,206-cam,112,121,9,0); puddle(a,212-cam,122,19,1,1); puddle(a,96-cam,168,24,1,3); puddle(a,330-cam,171,28,1,4)
_g=goo_top
def goo_top(w,t,seed=0,base=22):
    L=_g(w,1.0,seed,0); L[int(455/1.5):int(545/1.5)]=np.minimum(L[int(455/1.5):int(545/1.5)],6); return L+22
goo(a,W2+PAN+60,cam,1.0)
S["isis"]["slam"]=S["isis"]["slam"]; spr(a,"bocejo","windup",0,192,142,-1); spr(a,"isis","slam",2.1/17,134,147); spr(a,"flor","idle",1/7,82,157)
A=Image.fromarray(a); B=Image.open("/tmp/s32.png").convert("RGB"); A.resize((1280,720),0).save("/tmp/s16b.png")
from pixel import text_mask
W=Image.new("RGB",(1980,1330),(18,12,32)); W.paste(A.resize((960,540),0),(20,70)); W.paste(B.resize((960,540),0),(1000,70))
# recortes no mesmo tamanho de cena
W.paste(A.crop((62,95,222,175)).resize((960,480),0),(20,690)); W.paste(B.crop((93,143,333,263)).resize((960,480),0),(1000,690))
def txt(s,x,y,k,c):
    m=np.kron(text_mask(s),np.ones((k,k),bool)); i=np.array(W); i[y:y+m.shape[0],x:x+m.shape[1]][m]=c; W.paste(Image.fromarray(i))
txt("16 BITS",20,18,4,(255,214,102)); txt("32 BITS",1000,18,4,(255,214,102)); txt("DE PERTO",20,638,4,(255,243,209)); txt("DE PERTO",1000,638,4,(255,243,209))
W=W.crop((0,0,1980,1190)); W.save("/tmp/lado.png")
