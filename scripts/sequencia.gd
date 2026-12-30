extends RefCounted
## Sequência por contato. Um toque ocupa só uma vaga e um ataque só conta uma vez,
## mesmo quando a mesma área alcança mais de um inimigo.
const Impacto := preload("res://scripts/impacto61.gd")
const START := ["m1","m2","m6","m7","m3"]
const END := ["crescente","tesoura","joelho61","voadora","queda61"]
const WINDOW := 1.05
var index := 0
var hits := 0
var finals := 0
var remaining := 0.0
var token:=0
const Routes:=preload("res://scripts/rotas62.gd")
var weapon := ""
var first := 0

func clear() -> void:
	index=0
	hits=0
	remaining=0.0
	token+=1
	weapon=""

func begin(p: Player, kind:String="soco") -> void:
	clear()
	weapon=kind
	# Mantém as aberturas variadas. A volta percorre os cinco golpes sem repetir.
	if weapon=="soco":first=maxi(0,START.find(p.route_m.front()))
	_next(p)

func _next(p: Player) -> void:
	index+=1
	token+=1
	if weapon!="soco":
		var m:=Routes.strike(p,weapon,index)
		m.serie=index
		m.arma_serie=weapon
		if index==10 and p.height>0.:p.vy=minf(-92.,p.vy)
		p.buf=""
		p.start_move(m)
		remaining=WINDOW
		return
	var key:String=START[(first+index-1)%5] if index<=5 else END[index-6]
	var move:Dictionary=p._named(key).duplicate()
	move.serie=index
	move.arma_serie=weapon
	move.dmg=1 if index<10 else 3
	move.knock=35.0 if index<10 else 164.0
	move.lift=0.0 if index<6 else (220.0 if index==6 else 105.0)   # o alvo fica no ar até o próximo contato, agora mais longe
	move.step=34.0 if index<6 else (17.0 if index<10 else 0.0)
	move.z_tol=12.0
	if index>=7:
		move.top=38.
		move.tall=64.
		move.reach=maxf(40.,move.reach)
	if index==9:
		# Só o décimo é o pancadão: aqui a voadora responde como golpe médio.
		move.heavy=false
		move.sound="chute"
	if index==10 and p.height>0.0:p.vy=minf(-92.,p.vy)
	p.buf=""
	p.start_move(move)
	remaining=WINDOW

## O passo da série para antes de quem está na frente, sem atravessar.
func conter(g,antes:float)->void:
	var p:Player=g.player
	if index==0 or weapon!="soco" or p.state!=Actor.State.ATTACK:return
	# As poses novas esticam o braço e a perna: um passo a menos, e o alvo não some atrás dela.
	var perto:=26. if is_same(p._info,Player.Chutes.golpes) else 6.
	for e:Enemy in g.enemies:
		var folga:=(e.world_x-antes)*p.facing
		if e.dead or folga<=0. or absf(e.world_z-p.world_z)>12.:continue
		p.world_x=antes+p.facing*minf((p.world_x-antes)*p.facing,maxf(0.,folga-e.half_width-perto))

func confirm(g, e:Enemy, contact:Vector2) -> void:
	var p:Player=g.player
	if index==0 or hits>=index or p.move.get("serie",0)!=index:return
	hits=index
	remaining=WINDOW
	if index>=6 and index<10 and not e.info.get("boss",false) and not e.info.get("still",false) and e.state==Actor.State.FLY:
		# Mesma parábola do adversário sem reposicionar ninguém. Um novo toque
		# antes da aterrissagem permite acompanhar o próximo impulso.
		p.vy=e.vy
		p.vel.x=e.vx
		p.height=maxf(.1,p.height)
	if index==10:
		finals+=1
		if weapon=="soco":Impacto.burst(g,Vector2(e.world_x,contact.y),p.facing,weapon)   # no meio do inimigo, longe do rosto dela
		else:preload("res://scripts/finais62.gd").burst(g,contact,p.facing,weapon)

func tick(p:Player,dt:float,dir:Vector2)->bool:
	if index==0:return false
	remaining-=dt
	if remaining<=0.0 or p.riding or p.is_flor() or p.charging or p.charge_kind()!=("martelo" if weapon=="soco" else weapon) or p.dodge_t>0.:
		clear()
		return false
	var acting:=p.state==Actor.State.ATTACK
	if acting and not p.move.has("serie"):
		clear()
		return false
	var f:=p.frame_index()
	if index<10 and hits==index and p.buf=="attack" and (not acting or f>int(p.move.to)):
		p._face(dir)
		_next(p)
		return true
	if not acting or index<6 or weapon=="agua":return false
	if p.buf=="strong" or (p.buf=="jump" and index==6):
		clear()
		return false
	if p.height>0.:
		p.vy-=Actor.GRAVITY*dt
		p.height=maxf(0.,p.height+p.vy*dt)
		p.world_x+=p.vel.x*dt
		if p.height==0.:
			p.vy=0.
			p.vel=Vector2.ZERO
			p.landed.emit(p)
	if weapon=="soco" and f<=int(p.move.to):
		p.world_x+=p.facing*float(p.move.step)*p.arranque(dt)*dt
	if p.anim_done():
		if p.height>0.:p.set_state(Actor.State.JUMP,"jump")
		else:p.set_state(Actor.State.IDLE,"idle")
	return true
