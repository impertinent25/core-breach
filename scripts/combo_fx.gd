extends Node2D
## Trilhas do ataque. A camada de contato roda separadamente após dano confirmado.
const AuraFlor:=preload("res://scripts/aura_flor.gd")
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
const SUFFIX := {"pl":"land","pd":"drop","rh":"ride","sf":"shout","sp":"special"}

static func install(g, world: Node2D, player: Player) -> void:
	var node = load("res://scripts/combo_fx.gd").new()
	node.game = g
	node.hero = player
	node.name = "ComboFX"
	node.z_index = 452
	node.scale = Vector2.ONE*Sheets.ART
	node.texture_filter = TEXTURE_FILTER_NEAREST
	world.add_child(node)
	player.attack_started.connect(node._attack)

func _attack(p: Actor) -> void:
	var m := p.move
	tag = ""
	until = 0.0
	visible = false
	if m.has("charged") or m.has("flor_item") or p.anim in ["raise","toss","inject"]:
		return
	tag = p.anim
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
	atlas=load("res://assets/combo_v010/golpes.png")
	frames=JSON.parse_string(FileAccess.get_file_as_string("res://assets/combo_v010/golpes.json"))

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
	row=weapon+"_"+style
	start=now
	hit_at=now
	until=now+(.14 if style in ["m1","m2","m5","m6","m7","bite","water"] else .19)
	side=hero.facing
	tick_phase+=1
	count+=1
	visible=true

func _process(_dt: float) -> void:
	if is_instance_valid(hero) and hero.flor_livre and hero.dodge_t>0 and game.mode==2 and hero.visible:
		tag="dodge_flor"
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
		if tag=="cd_f2" and pulse<3:
			if f>=int(m.cast[pulse][0]):
				if pulse>0:_emit(now,part)
				pulse+=1
		position=hero.position-Sheets.snap(Vector2(0,hero.seat))
	elif now>=until:
		tag=""
	visible=now<until and hit_at>=0
	if hero.flor_livre and m.get("duet",false) and hero.state==Actor.State.ATTACK and hero.state_t<0.13:
		visible=true
	if visible:queue_redraw()

func _draw() -> void:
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
		draw_set_transform(Vector2.ZERO,0,Vector2(side,1))
		draw_texture_rect_region(preload("res://assets/chutes/tracos.png"),Rect2(-16,-64,96,80),Rect2(96*phase,80*i,96,80))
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
	draw_texture_rect_region(atlas,Rect2(Vector2(crop[4],crop[5]),box.size),box)
	# Accent marks accumulate along the swing as a route advances.
	if level>0 and k<4:
		for j in level:
			var q := Vector2(16+4*j+2*k,-12-j*5) if weapon=="flor" else Vector2(17+6*j+2*k,-15-j*7)
			draw_rect(Rect2(q,Vector2(4,1)),Color("ffd47f"))
			draw_rect(Rect2(q+Vector2(1,-1),Vector2(1,3)),Color("fff8bf"))
