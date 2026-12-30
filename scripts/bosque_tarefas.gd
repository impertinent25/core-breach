extends RefCounted
## Brincadeiras do caminho (v076). Cada capítulo do Bosque ganha três paradas
## com um jeito próprio de brincar, para o passeio não ser só luta e portal:
## Ponte: pular e pegar vaga-lumes. Lago: pular na flor que brilha.
## Mansão: bater no retrato que ri. Expresso: pular e puxar o apito.
## Festa: pular junto com o amigo tímido até ele entrar na fila.
## Quem demora ganha ajuda: a Flor corre até o lugar certo (show).
## A parada segura o caminho até ser resolvida, então ninguém precisa voltar.
const KINDS:=["vagalume","flor","retrato","apito","amigo"]
const SPOTS:=[[960.0,2290.0,3590.0],[720.0,1480.0,2540.0],[580.0,1588.0,2596.0],[620.0,1860.0,3540.0],[175.0,430.0,665.0]]
const HINTS:=["Pule e pegue os vaga-lumes!","Pule na flor que brilha!","Bata no retrato que ri!","Pule e puxe o apito!","Pule junto com o amigo!"]
const CHEERS:=[
	["Os vaga-lumes voltaram pra casa!","Olha! A lanterna acendeu!","Agora ninguém fica no escuro!"],
	["A flor abriu pra você!","Pula, pula! Que cheirinho bom!","O lago inteiro ficou florido!"],
	["Hihi! Era ele que ria!","Esse retrato faz cócegas!","Todo mundo riu junto!"],
	["Piuí! O vagão acordou!","Todo mundo na janela!","Próxima parada: a festa!"],
	["Vem! Tem bolo de luz!","Mais um amigo na fila!","Agora a festa está completa!"]]
## Cada parada pede um pouco mais que a anterior e nunca repete o desenho.
## Vaga-lumes: alturas de cada formação. Flores: ordem em que acendem.
## Retratos: onde está o que ri, que muda de lugar a cada acerto.
const SWARM:=[[28.0,36.0,44.0],[30.0,44.0,30.0,44.0],[26.0,38.0,46.0,38.0,26.0]]
const ORDER:=[[1,0,2],[2,0,1,0],[0,2,1,2,0]]
const LAUGH:=[[1,2],[2,0,1],[0,2,1]]
const GAP:=[0.0,46.0,36.0,30.0,0.0]
const REACH:=92.0
## Depois deste tempo sem acerto a Flor vai até o lugar certo e mostra.
const PATIENCE:=6.0

var spots:Array[Dictionary]=[]
var index:=0
var line:=[]
var _air:=false
var _swing:=false
var wrong:=0.0
var idle:=0.0
var show:=Vector2.INF
var _told:=false
## Surpresa do capítulo: toca uma vez, quando a terceira parada é resolvida.
const PARTY:=4.5
var party:=0.0

func setup(chapter:int)->void:
	spots.clear()
	line.clear()
	index=0
	_air=false
	_swing=false
	wrong=0.0
	idle=0.0
	show=Vector2.INF
	_told=false
	party=0.0
	for j in 3:
		var need:int=[SWARM[j].size(),ORDER[j].size(),LAUGH[j].size(),3,j+1][chapter]
		var bits:Array[bool]=[]
		bits.resize(maxi(need,3))
		spots.append({"kind":KINDS[chapter],"x":SPOTS[chapter][j],"n":j,"got":0,"need":need,"bits":bits,"done":false,"near":0.0,"flash":0.0,"miss":-1})

func done()->bool:
	return index>=spots.size()

func current()->Dictionary:
	return {} if done() else spots[index]

## Onde o caminho fica preso enquanto a parada não for resolvida.
func barrier()->float:
	return INF if done() else spots[index].x+(40.0 if spots[index].kind=="amigo" else 66.0)

## Perto da parada as sombras do trem dão sossego para a criança brincar.
func busy(p:Player)->bool:
	return not done() and absf(p.world_x-spots[index].x)<=REACH

func bit_x(s:Dictionary,i:int)->float:
	if s.kind=="vagalume":
		var count:int=SWARM[s.n].size()
		return s.x+(i-(count-1)*.5)*(92.0/count)
	return s.x+(i-1)*GAP[KINDS.find(s.kind)]

func firefly(s:Dictionary,i:int,age:float)->Vector2:
	return Vector2(bit_x(s,i)+4.0*sin(age*1.3+i*2.1+s.n),SWARM[s.n][i]+3.0*sin(age*2.2+i*1.7))

## Qual flor está acesa agora, ou qual retrato ri agora.
func lit(s:Dictionary)->int:
	var row:Array=LAUGH[s.n] if s.kind=="retrato" else ORDER[s.n]
	return row[mini(s.got,row.size()-1)]

## Lugar certo da vez, para a Flor mostrar e para o robô de teste.
func target(s:Dictionary,age:float)->float:
	match s.kind:
		"vagalume":return firefly(s,s.bits.find(false),age).x
		"flor","retrato":return bit_x(s,lit(s))
	return s.x

func step(b,p:Player,dt:float,fighting:=false)->void:
	for f in line:
		var want:float=p.world_x-p.facing*(22.0+18.0*f.i)
		f.x=lerpf(f.x,want,1.0-exp(-dt*(3.4-.5*f.i)))
	wrong=maxf(0.0,wrong-dt)
	party=maxf(0.0,party-dt)
	for s in spots:s.flash=maxf(0.0,s.flash-dt)
	show=Vector2.INF
	if done() or fighting:return
	var s:Dictionary=spots[index]
	var dx:float=p.world_x-s.x
	if absf(dx)>REACH+20:return
	if absf(dx)<=REACH:
		b.hint=HINTS[b.chapter]
		idle+=dt
		if idle>PATIENCE:
			show=Vector2(target(s,b.age),34.0)
			if not _told:
				_told=true
				b.say("Lume","Olha a Flor! Ela achou!",2.2)
	var up:float=p.height+p.ground
	var landed:=_air and p.height<=0.0
	if p.height>6.0:_air=true
	elif p.height<=0.0:_air=false
	# Qualquer golpe vale, também o jato e o arremesso, que não têm quadro de contato.
	var acting:=p.state==Actor.State.ATTACK
	var hit:=acting and not _swing
	_swing=acting
	match s.kind:
		"vagalume":
			for i in s.need:
				if s.bits[i]:continue
				var fly:=firefly(s,i,b.age)
				if absf(p.world_x-fly.x)<15.0 and absf(up+8.0-fly.y)<15.0:
					s.bits[i]=true
					_got(b,s,Vector2(fly.x,b.FLOOR-fly.y))
		"flor":
			if landed and absf(p.world_x-bit_x(s,lit(s)))<22.0:
				s.bits[lit(s)]=true
				_got(b,s,Vector2(p.world_x,b.FLOOR-8))
		"retrato":
			if hit:
				var at:float=p.world_x+p.facing*16.0
				var best:=-1
				for i in 3:
					if absf(at-bit_x(s,i))<19.0 and (best<0 or absf(at-bit_x(s,i))<absf(at-bit_x(s,best))):best=i
				if best==lit(s):
					_got(b,s,Vector2(bit_x(s,best),b.FLOOR-40))
				elif best>=0 and wrong<=0.0:
					wrong=1.2
					s.miss=best
					b.say("Retrato","Não fui eu! Hihi!",1.4)
					b.g.audio.sfx("vento")
		"apito":
			if p.height<=0.0:s.near=0.0
			if absf(dx)<24.0 and up>=22.0 and s.near==0.0:
				s.near=1.0
				s.bits[s.got]=true
				b.g.audio.sfx("apito",0.05,-7.0)
				_got(b,s,Vector2(s.x,b.FLOOR-46))
		"amigo":
			# O amigo pula e espera a criança pular junto.
			if landed and absf(dx)<46.0:
				_got(b,s,Vector2(s.x,b.FLOOR-24))
				if s.done:line.append({"x":s.x,"i":line.size(),"style":s.n})

func _got(b,s:Dictionary,at:Vector2)->void:
	s.got+=1
	s.flash=0.5
	b.g._stars(at.x,at.y,500,3)
	b.g.audio.sfx("moeda",0.08,b.g.COIN_DB)
	idle=0.0
	_told=false
	if s.got<s.need:return
	s.done=true
	index+=1
	if done():party=PARTY
	b.checkpoint=b.g.player.world_x
	b.g.audio.sfx("estrela")
	b.g._stars(s.x,b.FLOOR-30,500,7)
	b.say("Lume",CHEERS[b.chapter][s.n],2.6)
