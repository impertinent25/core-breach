"""Rodada 2, cartunesca: opcoes 25 a 48. Reaproveita as funcoes e o fim do montar.py (mesma pasta).
uso: montar2.py raiz_fontes pasta_saida. Instrumentos e vozes abaixo sao sintetizados aqui, sem gravacao."""
import os
M=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),"montar.py")).read()
exec(M[:M.index('Z=lambda t,i')].replace("len(G)+1","len(G)+25"))
Z=lambda t,i:c(f"chars/{t}/zombie/{i}.ogg"); D=lambda i:c(f"chars/alert/dog/{i}.ogg"); I=lambda x:k("impacts/impact-"+x)
T=lambda d:np.arange(int(d*SR))/SR
def cv(d,*p):  # curva por pontos (fracao, valor), interpolada em escala log
    x=np.linspace(0,1,int(d*SR)); return np.exp(np.interp(x,[a for a,_ in p],[np.log(b) for _,b in p]))
def env(d,a=.01,r=.08): return fade(np.ones(int(d*SR)),a,r)
def fo(f): return 2*np.pi*np.cumsum(f)/SR
def vox(f,F,tilt=1.,ar=0.):  # voz/instrumento: harmonicos pesados por formantes [(freq,largura,forca)]
    y=np.zeros(len(f)); ph=fo(f)
    for h in range(1,int(min(60,5000/f.min()))+1):
        hf=h*f; a=sum(g/(1+((hf-fc)/bw)**2) for fc,bw,g in F)*(hf<5000)/h**(tilt*.5); y+=a*np.sin(h*ph)
    return n(y)+ar*n(lp(rng.standard_normal(len(f)),2500))
UH=[(480,130,1),(1050,180,.5),(2400,300,.12)]; EH=[(560,130,1),(1650,220,.55),(2400,300,.2)]; OO=[(330,110,1),(780,150,.35)]; AH=[(700,160,1),(1150,200,.6),(2500,300,.12)]; NA=[(450,150,.7),(1100,250,1),(2100,350,.5)]
def boing(f0,d=.6,prof=.35,vel=11,bri=1.):  # mola: tom que balanca e cansa
    t=T(d); f=f0*(1+prof*np.exp(-3.5*t)*np.sin(2*np.pi*(vel+6*t)*t))*(1+.25*np.exp(-25*t)); e=np.exp(-4.2*t/d*.8)
    return fade(sum(np.sin(h*fo(f))*np.exp(-h*2.2*t)*bri**(h-1)/h for h in range(1,8))*e,.003,.08)
def berimb(f0,d=.55,vel=8):  # lamina elastica: nota fixa com boca abrindo e fechando
    t=T(d); f=np.full(len(t),float(f0)); m=700+500*np.sin(2*np.pi*vel*t+1)*np.exp(-2*t); return fade(vox(f,[(m,140,1),(f0*2,120,.4)])*np.exp(-4*t),.002,.08)
def apito(d,*p,vib=.0):  # flauta de embolo
    t=T(d); f=cv(d,*p)*(1+vib*np.sin(2*np.pi*6.5*t)); ph=fo(f); return (np.sin(ph)+.18*np.sin(2*ph)+.06*np.sin(3*ph)+.05*lp(rng.standard_normal(len(f)),3000))*env(d,.02,.06)
def bonk(f0,d=.16):
    t=T(d); f=f0*(1+.5*np.exp(-60*t)); return fade((np.sin(fo(f))*np.exp(-28*t)+.5*np.sin(1.62*fo(f))*np.exp(-45*t)),.001,.03)
def pof(d=.2,f0=95):
    t=T(d); return fade(np.sin(fo(f0*(1+1.5*np.exp(-45*t))))*np.exp(-18*t)+.35*n(lp(rng.standard_normal(len(t)),900))*np.exp(-30*t),.002,.04)
def buzina(f0,d=.2): return vox(cv(d,(0,f0*.92),(.15,f0),(.8,f0),(1,f0*.86)),[(600,180,1),(1300,260,.7),(2200,300,.2)],.6)*env(d,.012,.05)
def kazoo(d,*p):
    t=T(d); f=cv(d,*p)*(1+.012*np.sin(2*np.pi*6*t)); return np.tanh(1.8*vox(f,[(520,160,1),(1250,240,.8),(2300,350,.35)],.4))*env(d,.02,.05)
def fagote(d,f0,f1=None): return vox(cv(d,(0,f0*.96),(.1,f0),(1,f1 or f0)),[(480,130,1),(1150,200,.35)],.8)*env(d,.02,.06)
def pato(f0=620,d=.13,s=1.35): return vox(cv(d,(0,f0*.8),(.35,f0*s),(1,f0)),[(1100,350,1),(2200,500,.45)],.7)*env(d,.012,.04)
def balao(d,*p,trem=28,sp=.5):  # balao esvaziando, com beico batendo
    t=T(d); f=cv(d,*p)*(1+.05*np.sin(2*np.pi*7*t)); return vox(f,[(900,350,1),(1800,450,.4)],.7,.12)*(1-sp*(.5+.5*np.sign(np.sin(2*np.pi*trem*t*(1+.3*t))) ))*env(d,.02,.08)
suave=lambda x,f=3000:lp(x,f)
def bolha(f0,s=2.4,d=.09): t=T(d); return fade(np.sin(fo(f0*s**(t/d)))*np.sin(np.pi*np.minimum(1,t/d))**.6,.004,.02)
def glub(r=1.): return mix((bolha(210*r,2.3,.1),0),(bolha(290*r,2.2,.09)*.8,.12),(bolha(240*r,2.6,.08)*.6,.21))
def ploc(f0=420): return mix((bolha(f0,3.2,.045),0),(pof(.06,180)*.4,.01))
def soluco(f0): return mix((vox(cv(.1,(0,f0),(.7,f0*2.1),(1,f0*1.9)),UH)*env(.1,.008,.012),0),(.25*vox(cv(.12,(0,f0*.9),(1,f0*.7)),OO)*env(.12,.02,.07),.17))
def ble(f0,d=.55):  # lingua de fora
    t=T(d); return suave(vox(cv(d,(0,f0*1.15),(.25,f0),(1,f0*.72)),EH,.8,.04)*(1-.45*(t>.12)*(.5+.5*np.sin(2*np.pi*19*t)))*env(d,.03,.12),3500)
def boom(): return cut(n(k("booms-and-bass/boom-hit-soft")),.6,.3)
vup=lambda a,b,d=.13:(apito(d,(0,a),(1,b))*.45+.3*n(lp(rng.standard_normal(int(d*SR)),1800))*np.sin(np.pi*np.linspace(0,1,int(d*SR))))
def filho(f0,d=.12): return vox(cv(d,(0,f0*.8),(.25,f0*1.25),(1,f0*.7)),[(850,250,1),(1700,350,.5)],.8,.1)*env(d,.006,.05)
def rosna(f0,d=.6): t=T(d); return suave(vox(cv(d,(0,f0),(.5,f0*1.25),(1,f0*.95)),[(450,150,1),(950,200,.4)],.8,.1)*(.55+.45*np.sin(2*np.pi*27*t))*env(d,.06,.15),2500)
def uivo(d,*p): t=T(d); return suave(vox(cv(d,*p)*(1+.018*np.sin(2*np.pi*5.5*t)*np.minimum(1,t*2)),[(620,220,1),(1200,260,.18)],1.2,.03)*env(d,.08,.25),2600)
def ha(inst,notas,d,g): return mix(*[(inst(d,(0,f*1.08),(1,f*.92)),i*g) for i,f in enumerate(notas)])

op("Zumbis","blé, língua de fora",3800,lambda:[ble(190),ble(240,.45),ble(150,.7),mix((ble(210,.4),0),(ploc(380)*.7,.42))])
op("Zumbis","soluço, arroto e bolha",3800,lambda:[soluco(230),mix((n(v(s("misc_burp"),1.35)),0),(bolha(300)*.5,.36)),mix((soluco(190),0),(glub()*.6,.3)),mix((n(v(Z("alert",0),1.35)),0),(glub(1.2)*.6,.25))])
op("Zumbis","engoliu um pato de borracha",3500,lambda:[mix((pato(560),0),(pato(480,.1),.17)),mix((n(v(Z("die",0),1.2)),0),(pato(600,.12)*.7,.24)),mix((n(v(Z("alert",2),1.25)),0),(pato(500,.1)*.7,.25),(pato(420,.12)*.7,.38))])
op("Morcegoma","balão esvaziando",3300,lambda:[balao(.6,(0,620),(.3,820),(1,300)),balao(.45,(0,500),(.5,760),(1,560),trem=34),balao(1.,(0,850),(.4,600),(.6,720),(1,220),trem=24)])
op("Morcegoma","asas de borracha",3000,lambda:[mix(*[(boing(170+25*i,.2,.3,14)*(.9-.12*i),.11*i) for i in range(4)]),mix(*[(berimb(130,.2,12),.13*i) for i in range(3)]),mix(*[(boing(210-20*i,.18,.35,16),.1*i) for i in range(3)],(balao(.25,(0,600),(1,780),sp=.3)*.6,.32))])
op("Morcegoma","guincho bobo",3500,lambda:[vox(cv(.22,(0,520),(.4,900),(1,640)),NA)*env(.22,.02,.08),mix((vox(cv(.12,(0,600),(1,850)),NA)*env(.12,.01,.04),0),(vox(cv(.2,(0,850),(1,450)),NA)*env(.2,.01,.08),.15)),mix((apito(.3,(0,600),(.5,980),(1,520),vib=.05),0),(boing(160,.3)*.6,.22))])
op("Maria Flor","au-au de brinquedo",3500,lambda:[mix((filho(420),0),(filho(460,.1),.18)),filho(380,.15),mix((filho(500,.08),0),(filho(520,.08),.12),(filho(560,.09),.24)),mix((n(v(D(2),1.6)),0),(pato(620,.08)*.5,.13))])
op("Maria Flor","rosnado fofo",3200,lambda:[rosna(120),mix((rosna(140,.45),0),(filho(430)*.9,.45)),mix((rosna(105,.5),0),(n(v(D(3),1.6))*.9,.5))])
op("Maria Flor","uivo que escorrega",2800,lambda:[uivo(1.2,(0,300),(.25,620),(.6,600),(1,240)),uivo(1.5,(0,280),(.2,540),(.45,520),(.6,700),(1,300)),mix((filho(400)*.8,0),(uivo(1.1,(0,320),(.35,680),(1,220)),.22))])
op("Vilões","risada com kazoo",3300,lambda:[ha(kazoo,[330,294,262,220],.11,.15),ha(kazoo,[220,262,220,262,175],.09,.12),mix((kazoo(.35,(0,180),(.6,330),(1,320)),0),(ha(kazoo,[300,260,220],.1,.13),.4))])
op("Vilões","fagote resmungão",2500,lambda:[mix(*[(fagote(.14,f),.19*i) for i,f in enumerate([98,92.5,87.3,73.4])]),mix((fagote(.12,82),0),(fagote(.12,82),.17),(fagote(.4,110,65),.34)),mix((fagote(.12,130),0),(fagote(.12,98),.15),(boing(90,.45)*.7,.32))])
op("Vilões","ha-ha com mola",3500,lambda:[mix((ha(lambda d,*p:vox(cv(d,*p),AH)*env(d,.02,.05),[210,190,170],.12,.17),0),(boing(150,.5)*.8,.5)),mix((n(v(c("hahaha.ogg"),1.2)),0),(boing(200,.4)*.6,.5)),mix((ha(lambda d,*p:vox(cv(d,*p),OO)*env(d,.02,.05),[140,130,120],.14,.19),0),(berimb(98,.5)*.8,.55))])
op("Socos","bonk oco",2800,lambda:[bonk(420),bonk(330,.18),mix((bonk(520),0),(pof()*.7,0)),mix((bonk(260,.2),0),(bonk(390,.14)*.5,.07))])
op("Socos","pof de almofada com boing",2500,lambda:[pof(),mix((pof(.2,110),0),(boing(180,.35)*.5,.04)),mix((pof(.22,80),0),(boing(140,.45)*.6,.05)),mix((pof(.16,130),0),(berimb(120,.35)*.5,.04))])
op("Socos","buzina e apito de queda",3000,lambda:[mix((buzina(233,.12),0),(pof()*.8,0)),mix((buzina(196,.11),0),(buzina(262,.16),.13)),mix((pof(),0),(apito(.7,(0,1150),(1,260),vib=.02)*.6,.08),(bonk(240,.18)*.9,.8))])
op("Bastão de lápis","vup elástico",3200,lambda:[mix((vup(260,700),0),(bonk(480),.12)),mix((vup(320,850),0),(bonk(600,.12),.11)),mix((vup(220,560,.18),0),(boing(230,.35)*.7,.16))])
op("Bastão de lápis","estalo de madeira com mola",3000,lambda:[mix((n(v(s("elec_wood"),.9)),0),(boing(200,.3)*.45,.03)),mix((n(v(s("elec_wood"),.75)),0),(bonk(350)*.6,.01)),mix((n(s("elec_wood")),0),(n(v(s("elec_wood"),.8)),.09),(boing(170,.45)*.6,.2))])
op("Bastão de lápis","giro com apito e pancada",3000,lambda:[mix((vup(300,650),0),(vup(340,750),.13),(vup(380,850),.26),(bonk(380,.2),.4)),mix((apito(.45,(0,350),(1,900),vib=.04)*.5,0),(pof(),.45),(bonk(300,.18)*.7,.45)),mix(*[(boing(180+40*i,.14,.3,16)*.6,.11*i) for i in range(4)],(bonk(420),.46))])
op("Pistola de água","ploc e glub",2800,lambda:[ploc(),glub(),mix((ploc(360),0),(ploc(520)*.8,.1)),mix((glub(1.3),0),(ploc(600)*.7,.3))])
op("Pistola de água","esguicho de flor de palhaço",3500,lambda:[mix((jato(.2,400,2600),0),(apito(.18,(0,500),(1,900))*.3,0),(ploc(450)*.8,.2)),mix((pato(520,.08)*.6,0),(jato(.22,400,2600),.07)),mix((jato(.35,350,2400),0),(glub()*.8,.3))])
op("Pistola de água","canudinho no fim do copo",2800,lambda:[mix(*[(bolha(180+60*(i*7%5),2.1,.05)*(.6+.1*(i%4)),.045*i) for i in range(9)]),mix(*[(bolha(240+50*(i*5%4),2.2,.045)*.8,.04*i) for i in range(6)],(ploc(500),.27)),mix((jato(.25,300,1600)*.5,0),*[(bolha(200+45*(i*3%5),2.,.06)*.8,.05*i) for i in range(7)])])
op("Especial","subida cômica e estouro",3200,lambda:[mix((apito(1.,(0,260),(1,1300),vib=.02)*.6,0),(ploc(300),1.),(boom()*.9,1.02)),mix((balao(.9,(0,250),(1,800),sp=.35)*.7,0),(boom(),.95),(balao(.5,(0,800),(1,250))*.35,1.15))])
op("Especial","fanfarra de kazoo",3200,lambda:[mix(*[(kazoo(.12,(0,f),(1,f)),.14*i) for i,f in enumerate([196,247,294])],(kazoo(.4,(0,392),(1,392)),.42),(boom()*.8,.42)),mix(*[(kazoo(.1,(0,f),(1,f)),.11*i) for i,f in enumerate([220,277,330,440])],(boing(150,.6)*.7,.5),(pof(.25,80),.5))])
op("Especial","molas subindo e boom fofo",2800,lambda:[mix(*[(boing(130*1.18**i,.2,.3,14)*.6,.12*i) for i in range(7)],(boom(),.88),(boing(110,.7)*.5,.9)),mix((apito(.35,(0,300),(1,700))*.5,0),(apito(.45,(0,400),(1,1100))*.5,.38),(pof(.3,70),.86),(boom()*.9,.86))])
exec(M[M.index('# volume: mesmo'):])
