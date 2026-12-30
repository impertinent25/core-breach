extends Node2D
## Sinais de uso, trajetórias e contato. As marcas são desenhadas em pixels
## nativos a partir dos eventos do jogo. Não há relógio ou sorteio de combate aqui.
const INK := Color("33203f")
const LIGHT := Color("fff9df")
const COLORS := {
	"bolhas":Color("8cecff"), "giz":Color("ff81b4"), "pato":Color("ffe250"),
	"ioio":Color("ff734f"), "vacina":Color("95f898"), "suco":Color("ff7480"),
	"escudo":Color("58fbd7"), "lapis":Color("ffb052"), "agua":Color("59dbff"),
	"jato":Color("49dfff"), "onda_agua":Color("63edff"), "onda_lapis":Color("ffc35a"),
	"fx_garra":Color("ff6fb4"), "fx_morcego":Color("cb86ff"), "fx_fantasma":Color("89ffe5"),
	"fx_lua":Color("9bffdf"), "fx_cara":Color("ff934d"), "fx_abobrinha":Color("ffb842"),
	"fx_abobora":Color("ff952f"), "fx_acorde":Color("ff6dba"), "fx_nota":Color("ffa7dc"),
	"maca":Color("9cf477"), "fruta":Color("f8b7ff"), "moeda":Color("ffda55"),
	"martelo":Color("ffac50"), "flor":Color("ff9ebe"), "loba":Color("bdadff"),
	"corda":Color("98ecff"), "varinha":Color("ffaa48"), "guitarra":Color("fa73cd"),
	"patas":Color("ff8ece"), "foice":Color("71ffdf"), "sombrinha":Color("b998ff"),
	"defesa":Color("9edaff")
}
const RAIN := [Color("ff698d"),Color("ffe273"),Color("50eabd"),Color("ab99ff")]
var events: Array[Dictionary] = []
var rarity := preload("res://scripts/raridade_fx.gd").new()
var shield := 0.0
var game
var hero: Player
var face := Rect2()
var paths: Array[Dictionary] = []

func install(g,layer: Node2D,p: Player) -> void:
	game = g
	hero = p
	name = "ItensFX"
	scale = Vector2.ONE*Sheets.ART
	z_index = 184
	visible = false
	layer.add_child(self)
	rarity.install(g,layer)

func reset() -> void:
	events.clear()
	paths.clear()
	shield = 0.0
	visible = false

func emit_at(kind: String,at: Vector2,mode: String,dir := 1,heavy := false) -> void:
	if game.mode != game.Mode.PLAY:
		return
	if events.size() >= 24:
		events.pop_front()
	events.append({"kind":kind, "mode":mode, "dir":dir, "at":(at*Sheets.PX).round(),
		"age":0.0,"life":0.58 if mode=="cura" else (0.22 if mode=="hit" else 0.34),"heavy":heavy})

func dupla(e: Enemy) -> void:
	rarity.dupla(e)

func use(kind: String) -> void:
	if kind in ["escudo","suco"]:
		rarity.activate(kind)
	var at := Vector2(hero.world_x,hero.feet_y()-hero.height)
	if kind=="escudo":
		shield = hero.invuln
	if kind in ["suco","maca"]:
		emit_at(kind,at,"cura")
	elif kind not in ["agua","onda_agua","onda_lapis"]:
		emit_at(kind,at+Vector2(14*hero.facing,-20),"cast",hero.facing)

func pickup(kind: String,at: Vector2) -> void:
	if kind=="maca":
		use(kind)
	else:
		emit_at(kind,at,"take")

func combo_kind() -> String:
	if hero.is_flor():
		return hero.sheet
	if hero.anim in ["p1","p2","p3","p4"]:
		return "lapis"
	return hero.arsenal

func contact(e: Enemy,kind: String,from_x: float,success: bool,heavy:=false,bonus:=false,contact_at:=Vector2.INF) -> void:
	if success and not bonus:
		rarity.contact(e,kind)
	var side := 1 if e.world_x>from_x else -1
	var up := e.body_height*0.49
	if kind in ["agua","jato","ioio","giz","pato"]:
		up = minf(up,20)
	var p := Vector2(e.world_x-side*e.half_width*0.67,e.feet_y()-e.height-up)
	if contact_at.is_finite():
		p=contact_at
	emit_at(kind if success else "defesa",p,"hit",side,heavy)

func intercept(pos: Vector2) -> void:
	if not hero.move.has("charged"):
		emit_at("defesa",pos,"hit",-hero.facing)

func trace(s: Dictionary) -> void:
	var node: Sprite2D = s.node
	var route: Array = s.path_fx
	var p := (node.position*Sheets.PX).round()
	if route.is_empty() or route[-1]!=p:
		route.append(p)
		if route.size()>8:
			route.pop_front()

func advance(dt: float,playing: bool) -> void:
	rarity.advance(dt,playing)
	if not playing:
		if visible or shield>0 or not events.is_empty():
			reset()
		return
	paths.clear()
	for shot in game.shots:
		if shot.has("path_fx") and not shot.path_fx.is_empty() and paths.size()<20:
			paths.append(shot)
	for i in range(events.size()-1,-1,-1):
		events[i].age += dt
		if events[i].age>=events[i].life:
			events.remove_at(i)
	if hero.dead or hero.gone:
		shield=0.0
	else:
		shield = minf(shield,hero.invuln)
	visible = not paths.is_empty() or not events.is_empty() or shield>0
	if visible:
		queue_redraw()

func tile(p: Vector2,w: int,h: int,c: Color) -> void:
	if not face.has_point(p):
		draw_rect(Rect2((p-Vector2(w,h)*0.5).round(),Vector2(w,h)),c)

func line(a: Vector2,b: Vector2,c: Color,width:=1) -> void:
	if face.has_point(a) or face.has_point(b):
		return
	draw_line(a.round()+Vector2(0.5,0.5),b.round()+Vector2(0.5,0.5),c,width,false)

func spark(p: Vector2,c: Color,n:=7) -> void:
	tile(p,n,1,c)
	tile(p,1,n,c)
	tile(p,3,3,LIGHT)

func cross(p: Vector2,c: Color) -> void:
	for k in [0,1]:
		var w := 5 if k==0 else 3
		var ink := INK if k==0 else c
		tile(p,w,w+6,ink)
		tile(p,w+6,w,ink)
	tile(p-Vector2(1,2),1,4,LIGHT)

func bead(p: Vector2,c: Color,big:=false) -> void:
	var w := 6 if big else 3
	tile(p,w+2,w,INK)
	tile(p,w,w+2,INK)
	tile(p,w,w,c.darkened(.25))
	tile(p-Vector2(1,1),w-1,w-1,c)
	tile(p-Vector2(1,1),2,1,LIGHT)

func arc(p: Vector2,r: Vector2,a: float,b: float,c: Color,w:=2) -> void:
	var n := clampi(ceili(absf(b-a)*r.x*0.22),4,18)
	var last := p+Vector2.from_angle(a)*r
	for j in range(1,n+1):
		var q := p+Vector2.from_angle(lerpf(a,b,float(j)/n))*r
		line(last,q,c,w)
		last = q

func _guard() -> void:
	var p := (hero.position*Sheets.PX).round()-Vector2(0,32)
	var r := Vector2(35,40)
	var t := 0.0 if Settings.still_camera else float(game.clock)
	var remaining := clampf(shield/0.55,0.0,1.0)
	for i in 6:
		var a := TAU*i/6+0.2*sin(t*3)
		var b := a+0.91*remaining
		arc(p,r,a,b,Color("254477"),4)
		arc(p,r,a,b,COLORS.escudo,2)
		arc(p,r-Vector2(3,3),a,a+0.35*remaining,Color("affff4"),1)
		var pearl := p+Vector2.from_angle(a)*r
		if i%2==0:
			spark(pearl,LIGHT if shield>0.55 else COLORS.escudo,7)
		else:
			tile(pearl,3,3,LIGHT)
	var tier := Colecao.rank("escudo")
	for d: int in [-1,1]:
		var orb := p+Vector2(d*34,16*sin(2*t+d))
		bead(orb-Vector2(0,12),COLORS.escudo)
		bead(orb+Vector2(0,10),Color("92cbff"))
		rarity.satellite(self,orb,tier,floori(t*15)+d,25+tier*4,d<0)
	var count := clampi(ceili(shield*2),1,9)
	for i in count:
		tile(p+Vector2(i*4-(count-1)*2,38),3,2,LIGHT)

func _heal(p: Vector2,k: String,u: float) -> void:
	var c: Color = COLORS[k]
	for i in 5:
		var t := (u-i*0.08)*1.55
		if t<0 or t>1:
			continue
		var side := 1 if i%2==0 else -1
		var at := p+Vector2(side*(22+sin(PI*t)*13),-7-t*61)
		if i%2==0:
			cross(at,c)
		else:
			spark(at,Color("ffe355"),11)
		tile(at+Vector2(3*side,6),2,2,c)
		tile(at+Vector2(-2*side,10),2,1,LIGHT)
	if u<0.52:
		for d in [-1,1]:
			arc(p,Vector2(24+u*25,5+u*6),PI*(d+1)*0.5,PI*(d+1)*0.5+2.4,c)

func _contact(ev: Dictionary,u: float,c: Color) -> void:
	var p: Vector2 = ev.at
	var k: String = ev.kind
	var d: float = ev.dir
	var power := 1.18 if ev.heavy else 0.90
	var count := 4 if events.size()>4 else 7
	if k=="defesa":
		arc(p,Vector2(7,12),-1.4,1.4,INK,4)
		arc(p,Vector2(7,12),-1.4,1.4,c,2)
	if u<0.55:
		for i in count:
			var v := Vector2.from_angle(i*TAU/count-0.38)*Vector2(d,1)
			var q := p+v*(7+(i*3)%5)*power
			line(p,q,INK,4)
			line(p,q,c,2)
		spark(p,LIGHT,9)
	for i in count:
		var v := Vector2.from_angle(i*TAU/count-0.45)*Vector2(d,1)
		var at := p+v*(8+u*(14+i%3*5))*power+Vector2(0,12*u*(u-0.44))
		if u>0.78:
			tile(at,2,2,c)
		elif k in ["bolhas","agua","jato","onda_agua","pato","escudo"]:
			bead(at,c)
		elif k in ["giz","lapis","onda_lapis"]:
			line(at,at-v*5,RAIN[i%4] if k=="giz" else c,3)
			tile(at,2,2,LIGHT)
		elif k=="vacina":
			if i%3==0:
				cross(at,c)
			else:
				spark(at,RAIN[i%4],5)
		elif k in ["ioio","corda","guitarra","fx_acorde","fx_nota"]:
			arc(p,Vector2(1,0.8)*at.distance_to(p),v.angle(),v.angle()+0.41,c,2)
		else:
			line(at,at+v*5,c,2)
			tile(at+v*7,2,1,LIGHT)

func _path(s: Dictionary) -> void:
	rarity.trail(self,s,face)
	var trail: Array = s.path_fx
	var p: Vector2 = trail[-1]
	var t: float = s.t
	var k: String = s.style_fx
	var c: Color = COLORS.get(k,LIGHT)
	var n := trail.size()
	var age := floori(t*24)
	var d := -1 if s.vx<0 else 1
	match k:
		"agua","jato","onda_agua":
			var w := 7 if k=="agua" else (10 if k=="jato" else 14)
			for i in range(1,n):
				var f := float(i)/n
				var size := maxi(1,roundi(w*f))
				var shift := Vector2(0,2*sin(i*1.3+t*25))
				var a: Vector2 = trail[i-1]+shift
				var b: Vector2 = trail[i]
				line(a,b,Color("3546a4"),size+3)
				line(a,b,c,size+1)
				line(a-Vector2(0,size*0.25),b-Vector2(0,size*0.25),LIGHT,1)
				if (i+age)%3==0:
					bead(a+Vector2(0,(1 if i%2==0 else -1)*(w+2)),c)
			tile(p,12,7,INK)
			tile(p,9,10,INK)
			tile(p,10,6,Color("2b9add"))
			tile(p,7,8,c)
			tile(p+Vector2(-d,-2),5,2,LIGHT)
			tile(p+Vector2(4*d,1),2,3,LIGHT)
			if k!="agua":
				arc(p,Vector2(d*10,12),-1.25,1.25,LIGHT,2)
		"bolhas":
			arc(p,Vector2(9,9),3.22,4.85,c,2)
			arc(p,Vector2(9,9),0.2,1.95,Color("ff99cf"),2)
			spark(p+Vector2(-5,-6),LIGHT,5)
			if n>=4:
				bead(trail[1]+Vector2(-d*4,sin(t*14)*6),c)
		"giz","onda_lapis":
			var ground := Vector2(0,17 if k=="giz" else 0)
			for j in 4:
				for i in range(1,n):
					var y := 3*j-3+sin(t*22+i*0.7+j)*2
					var a: Vector2 = trail[i-1]+ground+Vector2(0,y)
					var b: Vector2 = trail[i]+ground+Vector2(0,y+1)
					line(a,b,RAIN[j],3)
					if (i+j+age)%4==0:
						tile(a-Vector2(0,4),2,1,LIGHT)
			if k=="giz":
				for j in 3:
					var dot: Vector2 = trail[0]+ground+Vector2(-d*(8+j*5),-4+sin(t*20+j)*4)
					tile(dot,4,2,RAIN[(j+age)%4])
			if n>=3:
				spark(trail[0]+ground+Vector2(-d*6,-7),RAIN[age%4],5)
		"ioio":
			for i in range(1,n):
				var v := Vector2(0,sin(i+t*18)*6)
				line(trail[i-1]+v,trail[i],INK,4)
				line(trail[i-1]+v,trail[i],c,2)
				if i%2==0:
					tile(trail[i]-v,3,1,LIGHT)
			for i in 2:
				var a := t*19+PI*i
				arc(p,Vector2(11,11),a,a+2,INK,3)
				arc(p,Vector2(11,11),a,a+2,Color("ffce5c"),2)
				spark(p+Vector2.from_angle(a)*11,LIGHT,5)
		"pato":
			var base := Vector2(s.x,game._ground_y(s.z,s.g))*Sheets.PX
			if not s.landed:
				for i in 6:
					var a := i*TAU/6
					arc(base,Vector2(34,9),a,a+0.66,c,2)
				for i in 4:
					var dir := 1 if i%2==0 else -1
					var at := p+Vector2(dir*(22+i*2),-8+sin(t*20+i)*6)
					line(at,at-Vector2(0,12+i*3),c,2)
					tile(at,2,4,LIGHT)
			elif t<0.38:
				var u := t/0.38
				for i in 12:
					var a := TAU*i/12
					var at := base+Vector2.from_angle(a)*Vector2(54,20)*(u+0.26)
					at.y -= 26*sin(PI*u)
					bead(at,c if i%2 else COLORS.agua)
					tile(at+Vector2(0,5),1,3,LIGHT)
		_:
			# Cada eco segue amostras do projétil real, inclusive em órbitas e perseguições.
			var many := paths.size()>5
			for i in range(1,n):
				var a: Vector2 = trail[i-1]
				var b: Vector2 = trail[i]
				var v := (b-a).normalized().orthogonal()
				var size := 1 if many or i<3 else 3
				if k in ["fx_acorde","fx_nota"]:
					a += v*4*sin(i*1.4+t*28)
					b += v*4*sin((i+1)*1.4+t*28)
				line(a,b,c.darkened(0.36),size+1)
				line(a,b,c,1)
				if (i+age)%4==0 and not many:
					spark(a+v*(5 if i%2 else -6),c,5)
			if n>4:
				if k in ["fx_lua","fx_garra"]:
					arc(p,Vector2(15*d,16),-1,1,LIGHT,2)
				elif k in ["fx_abobora","fx_abobrinha","fx_cara"]:
					bead(trail[0]+Vector2(0,-6),Color("ff723f"))
				elif k in ["fx_fantasma","fx_morcego"]:
					tile(trail[0]+Vector2(-3,2),4,2,c)

func _draw() -> void:
	if not visible or not is_instance_valid(hero):
		return
	face = Rect2(hero.position*Sheets.PX-Vector2(17,66),Vector2(34,28)) if not hero.is_flor() else Rect2()
	for s in paths:
		_path(s)
	if shield>0 and hero.visible:
		_guard()
	for ev in events:
		var u: float = ev.age/ev.life
		var c: Color = COLORS.get(ev.kind,LIGHT)
		var p: Vector2 = ev.at
		match ev.mode:
			"cura":
				_heal(p,ev.kind,u)
			"hit":
				_contact(ev,u,c)
			"cast":
				for i in 5:
					var a := (i-2)*0.67
					var v := Vector2.from_angle(a)*Vector2(ev.dir,1)
					var at := p+v*(5+u*18)
					if u<0.65:
						line(at,at+v*5,c,2)
					tile(at,2,2,LIGHT)
				if ev.kind=="vacina" and u<0.64:
					cross(p+Vector2(ev.dir*20,-4),c)
			"take":
				for i in 3:
					var at := p+Vector2((i-1)*(4+u*12),-u*24-5*(i%2))
					if u<0.58:
						spark(at,c,5)
					else:
						tile(at,2,1,c)
