extends RefCounted
## Uma reação por fase. A mesma lista alimenta os avisos e as colisões.
## Mantemos as técnicas normais, as marés, as cópias e o final em dupla.
const TIMING := {"manivela":2.05, "canudo":2.45, "reflexo":2.55, "barao":2.45, "coracao":3.7}
const SOUND := {"manivela":"marreta","canudo":"esguicho","reflexo":"vidro","barao":"pouso","coracao":"batida"}
var g
var chief: Enemy
var kind:=""
var phase:=0
var state:="idle"
var time:=0.0
var duration:=0.0
var marks:Array[Dictionary]=[]
var hint:=""
var success:=false
var _hit:=false
var _left:=0.0
var _floor:=0.0
var _side:=1.0
var _order:=1
var _pressure:=0.0
var _warned:=false
var _valve_grace:=0.0
var _seen_id:=0
var _seen_phase:=-1
var _entry:=0.0
var _next_gear:=0.0
var _from:=0.0

func install(game)->void:
	g=game

func reset()->void:
	if is_instance_valid(chief):
		chief.exposed=false
		if kind=="coracao":
			if g.coracao.step=="luta" and g.coracao.act=="circuito":
				g.coracao.act="pausa"
				g.coracao.act_t=0.75
		elif not chief.dead and chief.phase_t<=0 and chief.casting>0 and state!="counter":
			chief.casting=0.0
			chief.special_cd=maxf(chief.special_cd,1.1)
			if chief.state==Actor.State.ATTACK:
				chief.set_state(Actor.State.IDLE,"idle")
	chief=null
	kind=""
	state="idle"
	hint=""
	marks.clear()
	time=0.0
	duration=0.0
	success=false
	_entry=0.0

func _set_state(next:String,seconds:float,tip:String)->void:
	state=next
	time=0.0
	duration=seconds
	hint=tip

func _mark(role:String,x:float,z:float,rx:float,rz:float,order:=0)->void:
	marks.append({"role":role,"x":x,"z":z,"rx":rx,"rz":rz,"ground":_floor,
		"done":false,"order":order,"progress":0.0})

func _fresh(e:Enemy)->bool:
	return _seen_id!=e.get_instance_id() or e.phase!=_seen_phase

# O coração pede o circuito antes da primeira técnica de cada barra.
func try_core(e:Enemy)->bool:
	return _fresh(e) and start(e)

func start(e:Enemy)->bool:
	if state!="idle" or not is_instance_valid(e) or e.dead or e.gone or e.fake or e.phase_t>0 or not TIMING.has(e.kind):
		return false
	if g.player.dead or g.player.gone or g.cinema.visible:
		return false
	if e.kind=="coracao":
		if g.coracao.step!="luta" or g.coracao.boss!=e:
			return false
	elif not g.locked:
		return false
	chief=e
	kind=e.kind
	phase=e.phase
	_seen_id=e.get_instance_id()
	_seen_phase=e.phase
	_hit=false
	_order=1
	_pressure=0.0
	_warned=false
	_valve_grace=0.0
	_entry=0.0
	_left=g.cam_x
	_floor=Stage.SHAFT_TOP if kind=="canudo" and g.poco.at_top else e.ground
	var p:Player=g.player
	var px:=clampf(p.world_x,_left+24,_left+296)
	var pz:=clampf(p.world_z,10,44)
	_side=1.0 if px<_left+160 else -1.0
	var towards:=px+_side*62
	var other:=41.0 if pz<27 else 12.0
	var tip:=""
	match kind:
		"manivela":
			# Um freio desliga inclusive a engrenagem de retorno da última fase.
			_from=_left+8 if e.world_x<px else _left+312
			_mark("danger",_left+160,pz,152,9)
			_mark("switch",px+_side*35,other,18,9)
			tip="Pise no pedal ou pule"
		"canudo":
			# Uma faixa baixa livre de pudins dá acesso à válvula.
			_mark("danger",px,27,14,25)
			_mark("danger",px+_side*120,27,14,25)
			if phase>0 and px-_side*69>_left+14 and px-_side*69<_left+306:
				_mark("danger",px-_side*69,27,14,25)
			_mark("switch",towards,13,19,10)
			tip="Fique na válvula até fechar"
		"reflexo":
			# Os espelhos falsos estilhaçam sem dano. A luz é a pista.
			_mark("danger",px,pz,30+phase*5,13)
			_mark("target",towards,other if phase==2 else pz,22,12)
			_mark("fake",px+_side*124,pz,20,11)
			if phase>0:
				# Não projetar a moldura falsa em cima da marca de impacto.
				var decoy:=px-_side*58
				if decoy<_left+20 or decoy>_left+300:
					decoy=px+_side*65
				_mark("fake",decoy,pz if phase==2 else other,19,10)
			tip="Bata no espelho de luz"
		"barao":
			_mark("danger",px,27,18,25)
			if phase>=1:
				_mark("danger",px+_side*124,27,15,25)
			_mark("target",towards,pz,24,16)
			tip="Pule junto à antena"
		"coracao":
			# A dupla só pode andar até o portão em X + 172.
			var first:=48.0 if phase!=1 else 134.0
			_mark("danger",_left+94,27,79,25)
			_mark("switch",_left+first,16 if phase<2 else 40,20,13,1)
			_mark("switch",_left+182-first,38 if phase<2 else 14,20,13,2)
			tip="Pise no botão aceso"
	# A última fase mantém pelo menos o mesmo tempo para cruzar a pista.
	var extra:=0.65 if Settings.relaxed else 0.0
	_set_state("warning",float(TIMING[kind])+extra,tip)
	if kind=="coracao":
		g.coracao.act="circuito"
		e.shut=true
		e.play("attack")
	else:
		e.winding=false
		e.walk_v=Vector2.ZERO
		e.move={}
		e.combo_left=0
		e.set_state(Actor.State.ATTACK,"windup")
		e.casting=duration+3.0
	g.audio.sfx("batida",0.0,-4.0)
	return true

func _consider(delta:float)->void:
	if not g.locked or g.cinema.visible or g.player.dead or g.player.gone:
		return
	var e:Enemy=g.boss()
	if e==null or e.kind=="coracao" or not _fresh(e) or e.phase_t>0 or e.casting>0:
		return
	if e.phase==1 and e.special_cd<=0.0:
		# O golpe clássico abre a fase intermediária. O desafio de arena
		# só começa depois da recuperação desse golpe.
		return
	# Quem chega pelo alto precisa pousar antes de iniciar um ataque parado.
	if e.height>float(e.info.get("hover",0.0))+4.0:
		return
	if e.world_x<g.cam_x+18 or e.world_x>g.cam_x+302:
		return
	_entry+=delta
	if e.state not in [Actor.State.IDLE,Actor.State.WALK] or g.player.is_busy():
		return
	if _entry<(0.45 if e.phase==0 else 0.0):
		return
	if e.kind=="canudo" and g.poco.tide_t>=0:
		return
	start(e)

func _inside(p:Player,m:Dictionary)->bool:
	return absf(p.world_x-m.x)<=m.rx and absf(p.world_z-m.z)<=m.rz

func _counter()->void:
	success=true
	var seconds:=2.4+(0.35 if Settings.relaxed else 0.0)
	if kind=="coracao":
		seconds+=1.65
		g.coracao.open_circuit(seconds)
	else:
		chief.casting=0.0
		chief.special_cd=seconds+1.35
		if kind=="barao":
			g.torre.ride_hp=0
			g.torre.ride_t=seconds+1.2
			chief.grounded=g.torre.ride_t
			chief.vy=0
		chief.stun(seconds)
	chief.exposed=true
	var opening:String={"manivela":"Freou! Ataque agora","canudo":"Sem pressão! Ataque","reflexo":"É a verdadeira! Bata","barao":"Ele desceu! Bata","coracao":"Núcleo aberto! Bata"}[kind]
	_set_state("counter",seconds,opening)
	g.audio.sfx("energia",0.0,-4.0)
	g._stars(chief.world_x,chief.feet_y()-chief.height-32,chief.z_index+3,7)

func _react(delta:float,pad:Dictionary)->void:
	var p:Player=g.player
	if p.is_busy():
		return
	if kind=="barao" and time<duration-(1.65 if Settings.relaxed else 1.35):
		marks[0].x=clampf(p.world_x,_left+18,_left+302)
	for m in marks:
		if m.role=="danger" or m.done:
			continue
		var near:=_inside(p,m)
		var standing:=near and p.height<=2 and absf(p.ground-_floor)<6
		match kind:
			"manivela":
				if not standing: continue
			"canudo":
				# Pequenas correções de direção não zeram a válvula no modo leve.
				_valve_grace=0.14 if standing and Settings.relaxed else maxf(0.0,_valve_grace-delta)
				var change:=delta if standing else (0.0 if _valve_grace>0 else -2.0*delta)
				_pressure=clampf(_pressure+change,0,0.32)
				m.progress=_pressure/0.32
				if _pressure<0.32: continue
			"reflexo":
				if not near or not (pad.get("attack",false) or pad.get("strong",false) or p.attack_active()):
					continue
				g.audio.sfx("vidro")
				if m.role=="fake":
					m.done=true
					hint="Procure o brilho e bata"
					continue
			"barao":
				if not near or p.height<12: continue
			"coracao":
				if not standing or m.order!=_order: continue
				if _order==1:
					_order=2
					m.done=true
					hint="Agora no outro!"
					g.audio.sfx("pega",0.0)
					continue
		m.done=true
		_counter()
		return

func _impact()->void:
	var p:Player=g.player
	if _hit or not p.can_be_hit():
		return
	var ceiling:=15.0 if kind in ["manivela","coracao"] else (32.0 if kind=="reflexo" else 100.0)
	if p.ground+p.height-_floor>ceiling:
		return
	for m in marks:
		if m.role!="danger" or not _inside(p,m):
			continue
		_hit=true
		g._hurt_player(chief.world_x,{"dmg":3 if phase==2 and not Settings.relaxed else 2,
			"knock":92.0,"lift":85.0,"sound":"marreta","heavy":true})
		return

func _release()->void:
	g.audio.sfx(SOUND[kind])
	if kind=="manivela":
		_next_gear=1.32-0.13*phase+(0.24 if Settings.relaxed else 0.0)
		_set_state("active",_next_gear*(2 if phase==2 else 1),"Pule ou saia da faixa")
		marks[0].x=_from
		marks[0].rx=13.0
	else:
		_set_state("active",0.36,"")
	if kind!="coracao":
		chief.play("attack")
	_impact()

func _finish()->void:
	if kind!="coracao":
		chief.casting=0.0
		chief.special_cd=1.6
		chief.cooldown=0.7
		chief.set_state(Actor.State.IDLE,"idle")
	reset()

func step(delta:float,pad:Dictionary)->void:
	if g.get_tree().paused:
		return
	if state=="idle":
		_consider(delta)
		return
	if not is_instance_valid(chief) or chief.dead or chief.gone or chief.hp<=0 or chief.phase!=phase or g.player.dead or g.player.gone or g.cinema.visible:
		reset()
		return
	if kind=="coracao":
		if g.coracao.step!="luta" or (state!="counter" and g.coracao.act!="circuito"):
			reset()
			return
	elif not g.locked or (state!="counter" and (chief.state!=Actor.State.ATTACK or chief.casting<=0)):
		reset()
		return
	time+=delta
	match state:
		"warning":
			_react(delta,pad)
			# Um único aviso final, distinto do impacto e da resposta bem-sucedida.
			if state=="warning" and not _warned and duration-time<=0.55 and time<duration:
				_warned=true
				g.audio.sfx("vento",0.0,-7.0)
			if state=="warning" and time>=duration:
				_release()
		"active":
			if kind=="manivela":
				var u:=clampf(time/_next_gear,0,2)
				marks[0].x=lerpf(_from,2*(_left+160)-_from,1-absf(1.0-u))
				_impact()
			if time>=duration:
				_finish()
		"counter":
			if time>=duration:
				reset()
