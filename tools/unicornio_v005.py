"""Isis • Unicórnio da Aurora. Geometria local do traje para o boneco original."""
from roupas import *
import sheets32 as sh

def look():
    pearl = ("#f6f2ff",.45)
    rose = ("#ff86bb",.5)
    lilac = ("#ab83ee",.5)
    blue = ("#69dae3",.5)
    sun = ("#ffbf43",.36)
    gleam = ("#fff5b0",.35)
    silk = ("#ffcee6",.6)
    previous = {}
    for material, ramp in [
        (pearl,("#694982","#c3b2e9","#fff5fe","#ffffff")),
        (rose,("#892765","#e24f98","#ff92bf","#ffdae0")),
        (silk,("#9b598f","#e78fca","#ffd6e8","#fffafb")),
        (lilac,("#4d308c","#9264d5","#c49af8","#f4d7ff")),
        (blue,("#335293","#51aecd","#84edf3","#d7fffb")),
        (sun,("#a4451b","#e28028","#ffca50","#fff495")),
        (gleam,("#d98d33","#ffce68","#fff7c1","#fffffe"))]:
        previous[material[0]] = sh.CH.get(material[0])
        sh.CH[material[0]] = ramp

    def restore():
        for key,value in previous.items():
            if value is None:
                sh.CH.pop(key,None)
            else:
                sh.CH[key] = value

    def tuft(d,points,radii,mat,name):
        # Mechas contínuas, afiladas nas pontas, acompanhando a curva.
        spine = list(map(Vector,points))
        rings = []
        for i,(p,r) in enumerate(zip(spine,radii)):
            z = (spine[min(i+1,len(spine)-1)]-spine[max(i-1,0)]).normalized()
            x = z.cross(Vector((0,1,0))).normalized()
            y = z.cross(x)
            rings.append([p+r*(x*cos(j*pi/7)+y*sin(j*pi/7)) for j in range(14)])
        d.obj(grid_mesh(name,rings),I,M(mat))

    def hd(d,g):
        # Orelhas de potro em concha, voltadas à câmera.
        for s in (-1,1):
            root = T(0,16*s,12) @ R("X",-21*s) @ R("Z",-10*s)
            for inner in (0,1):
                rows = []
                for z,rad in [(0,2),(4,5.1),(8,5.3),(13,3.7),(17,1.6),(18,.05)]:
                    rows.append([(rad*.63*cos(a),rad*sin(a),z) for a in np.arange(18)*pi/9])
                mount = root @ (T(2.25,0,3.6) @ S(.55,.63,.69) if inner else I)
                d.obj(grid_mesh("Concha" if inner else "Orelha",rows),mount,M(rose if inner else pearl))
        # Coroa com chifre torcido de seção variável e faixa de luz helicoidal.
        horn = T(9,-1,17.8) @ R("Y",16)
        rings = []
        for i in range(49):
            t = i/48
            ring = []
            for j in range(20):
                a = j*pi/10
                r = (4.5*(1-t)+.12)*(1+.12*cos(a-5.5*pi*t))
                ring.append((r*cos(a),r*sin(a),t*22))
            rings.append(ring)
        d.obj(grid_mesh("Chifre",rings),horn,M(sun))
        spirals = []
        for i in range(61):
            t = .03+i/64
            a = 5.5*pi*t
            r = 4.65*(1-t)+.05
            spirals.append([((r+cos(b)*.84)*cos(a),(r+cos(b)*.84)*sin(a),22*t+sin(b)*1.18) for b in np.arange(10)*pi/5])
        d.obj(grid_mesh("Espiral de luz",spirals),horn,M(gleam))
        d.obj(unit("torus"),horn @ S(4.5,4.5,5),M(sun))
        # Mechas na franja e na crina, sem cobrir o rosto.
        h = g["hair"]
        for i,col in enumerate((rose,lilac,blue)):
            shift = -i*3
            tuft(d,[(9,-2,18),(7,-8,20+shift*.42),(3,-15,17+shift*.7),(-2,-20,12+shift),(-6-h*4,-21,5+shift),(-11-h*8,-22,shift-2),(-16-h*9,-18,shift-4)], [1.6,3.4,4,4.5,4,2.8,.1], col,"Crina")
        for i,col in enumerate((blue,lilac,rose)):
            tuft(d,[(-7,-12,15),(-12,-16-i*2,12),(-16,-18-i*2,4),(-17-h*5,-19-i*2,-6),(-12-h*7,-20-i*2,-16),(-11-h*10,-19-i*2,-17),(-16-h*11,-17-i*2,-20)], [1,4,5.2,5.3,4,2.5,.12],col,"Mecha")
        star(d,(11,-20,12.4),6.5,sun,R("Z",65))
        ball(d,(12,-22,12.7),1.9,gleam)
        ball(d,(10,-3,18.5),2.4,rose)

    def skirt_tail(d,g):
        # Cauda em S com atraso nas pontas ao girar e correr.
        for i,col in enumerate((rose,lilac,blue)):
            u = i-1
            pts,rs = [],[]
            for j in range(15):
                t = j/14
                wave = sin(g["phase"]-2.5*t)*2.4+g["sway"]*.55
                x = -7-33*t-3*sin(t*pi*2)-g["hair"]*t*6
                y = -4-6*t+u*1.8
                z = 3+8*sin(2*pi*t)-6*t-u*(4.3*sin(t*pi)+2)+wave*t+g["hair"]*10*t*t
                pts.append((x,y,z))
                rs.append(.15+3.8*sin(t*pi)**.65)
            tuft(d,pts,rs,col,"Cauda")
        for i,(r,z,col) in enumerate(((19.5,-10,lilac),(18.8,-7.0,silk),(17,-3.5,pearl),(14,-1.3,pearl))):
            d.frill(6.7,z,6.4,r,M(col),8,.1,g["phase"]+i*1.4,g["sway"])
        ball(d,(0,0,6),(8,8.2,2.8),lilac)
        star(d,(10,0,3.7),5.4,sun,R("Z",55))
        ball(d,(11,-.5,3.9),1.6,gleam)
    def ch(d,g):
        ball(d,(4,0,-4),(4.3,6.2,5.8),silk)
        ball(d,(8,-1,-4.1),2.5,blue)
    def leg(d,l):
        ball(d,(0,0,2),(4.4,4,4.4),lilac)
        torus(d,(0,0,5),(4,4,4.7),pearl)
        ball(d,(2,0,-2.4),(6.3,4.3,1.8),sun)
    return dict(top=pearl,sleeve=[pearl,rose],collar=pearl,tights=pearl,shoe=lilac,shoe_w=gleam,
                _restore_ramps=restore,style="curto",cap=True,locks=True,skirt=skirt_tail,chest=ch,head=hd,leg=leg)
