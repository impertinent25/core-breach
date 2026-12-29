extends Node2D
## Trilhas do ataque. A camada de contato roda separadamente após dano confirmado.
const AuraFlor:=preload("res://scripts/aura_flor.gd")
const Finais62 := preload("res://scripts/finais62.gd")
const Poses62 := preload("res://scripts/poses62.gd")
var motif := ""
var sequence := 0
var card := -1
var path := PackedVector2Array()
var tail_tip := Vector2.ZERO

func _trace_tip() -> void:
	if motif.is_empty():return
	var tip := Poses62.tip(hero)
	if path.is_empty() or tip.distance_squared_to(path[-1])>.8:
		path.append(tip)
		if path.size()>5:path.remove_at(0)
	tail_tip=(tip-position)*Sheets.PX

func _weapon_arc() -> void:
	if motif.is_empty() or not Finais62.TINT.has(motif) or hit_at<0:return
	var u:=clampf((game.clock-start)/maxf(.001,until-start),0.,1.)
	var ink:Color=Finais62.TINT[motif]
	for i in range(1,path.size()):
		var a:=(path[i-1]-position)*Sheets.PX
		var b:=(path[i]-position)*Sheets.PX
		if a.distance_squared_to(b)>48*48:continue
		var w:=(2.+float(sequence)*.16)*(1.-u)*i/float(path.size())
		Finais62.stroke(self,[a,b],ink,w)
	if sequence>0:
		# Rastro de lâmina e faíscas, nunca o emblema de vitória por acertar o ar.
		Finais62.star(self,tail_tip,roundi((1.-u)*(2.+sequence*.19)),ink)
	else:
		var spread:=float(card-1)*.48
		var direction:=Vector2.from_angle(spread)*Vector2(side,1)
		Finais62.emblem(self,motif,tail_tip+direction*(8.+12.*u),u,.66)

var hero: Player
var game
var pulse := 0
var ready_at := 99
var hit_at := -1.0
var tag := ""
var start := -1.0
var until := 0.0
var row := ""
var side := 1
var desvio := Vector2.ZERO
var mergulho := false
var tick_phase := 0
var atlas: Texture2D
var frames := {}
var repeated := false
var finisher := false
var part := ""
var weapon := ""
var level := 0
var count := 0
const NAMES := {"pt":"patas","sb":"sombrinha","fc":"foice","cd":"corda","vr":"varinha","gt":"guitarra"}
## Nas poses novas o risco passa por trás do braço e termina no punho, e o arco do golpe final passa à frente do rosto.
const DESVIO := {"m1":Vector2(6,16),"m6":Vector2(4,8),"queda61":Vector2(12,4)}
## Na pose nova a voadora desce em diagonal: o risco gira junto, em radianos.
const MERGULHO := .5
const SUFFIX := {"pl":"land","pd":"drop","rh":"ride","sf":"shout","sp":"special"}

## Acima de todos. Só o risco das poses novas desce, para passar por trás do braço.
const Z := 452

static func install(g, world: Node2D, player: Player) -> void:
	var node = load("res://scripts/combo_fx.gd").new()
	node.game = g
	node.hero = player
	node.name = "ComboFX"
	node.z_index = Z
	node.scale = Vector2.ONE*Sheets.ART
	node.texture_filter = TEXTURE_FILTER_NEAREST
	world.add_child(node)
	player.attack_started.connect(node._attack)

func _attack(p: Actor) -> void:
	var m := p.move
	tag = ""
	until = 0.0
	visible = false
	z_index = Z
	if m.has("charged") or m.has("flor_item") or p.anim in ["raise","toss","inject"]:
		return
	tag = p.anim
	path.clear()
	sequence=int(m.get("serie",0))
	motif=str(m.get("arma_serie",""))
	if m.get("special",false) or m.get("onda",false):
		motif=hero.charge_kind()
		card=clampi(hero.special_card,0,2)
	if not Finais62.TINT.has(motif):motif=""
	ready_at = int(m.get("fire",m.get("from",99)))
	if ready_at==99:
		if m.has("cast"):
			ready_at = int(m.cast[0][0])
		elif m.has("burst"):
			ready_at = int(m.burst)
		elif tag=="howl":
			ready_at=1
	part = _style(p.anim,m)
	finisher = false
	tick_phase=0
	pulse=0
	hit_at=-1.0
	repeated=m.has("rehit") or m.has("special")

func _ready() -> void:
	visible = false
	atlas=load("res://assets/combo_v077/golpes.png")
	frames=JSON.parse_string(FileAccess.get_file_as_string("res://assets/combo_v077/golpes.json"))

func _style(anim: String,m: Dictionary) -> String:
	level=0
	if hero.is_flor():
		weapon=hero.sheet
		if m.has("flor_id"):
			level=clampi(hero.flor_chain-1,0,2)
			return m.fx
		if hero.flor_finish=="PRESA DE ESTRELA":return "star"
		if hero.flor_finish=="BOTE DA LUA":return "moon"
		if anim=="slam":return "land"
		if anim=="pounce":return "leap"
		level=clampi(hero.flor_chain-1,0,2)
		return anim
	var bits := anim.split("_")
	if bits.size()==2 and NAMES.has(bits[0]):
		weapon=NAMES[bits[0]]
		var id := str(bits[1])
		level = 2 if id.ends_with("3") or id.ends_with("4") else int(id.ends_with("2"))
		if SUFFIX.has(id):return SUFFIX[id]
		if m.get("around",false) and m.has("rehit"):
			return "spin"
		return id
	if anim in ["p1","p2","p3","p4"]:
		weapon="lapis"
		if m.has("fire"):return "shout"
		return {"p1":"thrust","p2":"x1","p3":"f1","p4":"spin"}[anim]
	if anim in ["w1","w2"]:
		weapon="agua"
		if anim=="w2":return "water_big"
		return "water_up" if m.get("up",false) else "water"
	if anim in ["s1","s2","s3","pound","pound_land","ride_hit","special"]:
		weapon="martelo"
		var keys := {"s3":"spin","pound":"drop","pound_land":"land","ride_hit":"ride"}
		return keys.get(anim,anim)
	weapon="mao"
	if anim.begins_with("m"):
		level=clampi(hero.at_m-1,0,3)
	return anim

func _emit(now: float,style: String) -> void:
	var novas:=is_same(hero._info,Player.Chutes.golpes)
	row=weapon+"_"+("m5" if novas and style=="m6" else style)   # o m6 novo é um gancho: usa o risco que sobe
	start=now
	hit_at=now
	until=now+(.2 if style in ["m1","m2","m5","m6","m7","bite","water"] else .27)
	side=hero.facing
	desvio=DESVIO.get(tag,Vector2.ZERO) if novas else Vector2.ZERO
	mergulho=novas and tag=="voadora"
	z_index=hero.z_index-1 if novas else Z
	tick_phase+=1
	count+=1
	visible=true

func _process(_dt: float) -> void:
	if is_instance_valid(hero) and hero.flor_livre and hero.dodge_t>0 and game.mode==2 and hero.visible:
		tag="dodge_flor"
		z_index=Z
		position=hero.position
		visible=true
		queue_redraw()
		return
	if tag=="dodge_flor":
		tag=""
		visible=false
	if tag.is_empty():
		return
	if not is_instance_valid(hero) or game.mode!=2 or hero.dead or hero.gone or not hero.visible or hero.charging or hero.state in [Actor.State.HURT,Actor.State.FLY,Actor.State.DOWN]:
		visible=false
		tag=""
		return
	var now: float = game.clock
	var m := hero.move
	if hero.state==Actor.State.ATTACK and hero.anim==tag and not m.has("charged"):
		var f := hero.frame_index()
		var active := f>=ready_at and f<=int(m.get("to",0))
		var delay := maxf(.13,float(m.get("rehit",.24)))
		# Secondary pulses only at a repeat window, cast or finisher.
		if not finisher and m.has("burst") and f>=int(m.burst):
			finisher=true
			_emit(now,"shout")
		elif not finisher and m.has("then") and f>=int(m.then[0]):
			finisher=true
			_emit(now,part if part!="spin" else "f4")
		elif hit_at<0 and f>=ready_at:
			_emit(now,part)
		elif repeated and active and not finisher and now-hit_at>=delay:
			_emit(now,part)
		if tag=="cd_f2" and m.has("cast") and pulse<m.cast.size():
			if f>=int(m.cast[pulse][0]):
				if pulse>0:_emit(now,part)
				pulse+=1
		position=hero.position-Sheets.snap(Vector2(0,hero.seat))
		_trace_tip()
	elif now>=until:
		tag=""
	visible=now<until and hit_at>=0
	if hero.flor_livre and m.get("duet",false) and hero.state==Actor.State.ATTACK and hero.state_t<0.13:
		visible=true
	if visible:queue_redraw()

func _draw() -> void:
	if visible and tag!="dodge_flor":_weapon_arc()
	if tag=="dodge_flor":
		AuraFlor.dodge(self,hero.dodge_dir,1.0-hero.dodge_t/Player.DODGE_T)
		return
	if hero.flor_livre and hero.move.get("duet",false) and hero.state==Actor.State.ATTACK:
		var hand:Vector2=(game.flor.position-hero.position)*Sheets.PX+Vector2(game.flor.facing*13,-36)
		AuraFlor.ribbon(self,hand,hero.state_t*8.0)
		if hit_at<0:return
	if visible and Player.Chutes.DATA.has(tag):
		var i := Player.Chutes.DATA.keys().find(tag)
		var phase := clampi(int(6.0*(game.clock-start)/maxf(.001,until-start)),0,5)
		var giro:=MERGULHO*side if mergulho else 0.
		draw_set_transform(Vector2(0,-22) if mergulho else Vector2.ZERO,giro,Vector2(side,1))
		draw_texture_rect_region(preload("res://assets/chutes_v077/tracos.png"),Rect2(Vector2(-64,-88)+desvio,Vector2(176,112)),Rect2(176*phase,112*i,176,112))
		return
	if not visible or not frames.has(row):
		return
	var k := clampi(int(6.0*(game.clock-start)/maxf(.001,until-start)),0,5)
	if weapon=="flor" and hero.flor_livre and hero.move.has("flor_id"):
		var phase:float=clampf((game.clock-start)/maxf(.001,until-start),0.0,1.0)
		AuraFlor.draw(self,hero.move.flor_id,hero.move,phase,side)
	var crop: Array=frames[row][k]
	var box := Rect2(crop[0],crop[1],crop[2],crop[3])
	var direction := -side if row.ends_with("_spin") and tick_phase%2==0 else side
	draw_set_transform(Vector2.ZERO,0,Vector2(direction,1))
	draw_texture_rect_region(atlas,Rect2(Vector2(crop[4],crop[5])+desvio,box.size),box)
	# Accent marks accumulate along the swing as a route advances.
	if level>0 and k<4:
		for j in level:
			var q := Vector2(16+4*j+2*k,-12-j*5) if weapon=="flor" else Vector2(17+6*j+2*k,-15-j*7)
			draw_rect(Rect2(q,Vector2(4,1)),Color("ffd47f"))
			draw_rect(Rect2(q+Vector2(1,-1),Vector2(1,3)),Color("fff8bf"))
