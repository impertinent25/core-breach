extends Node2D
## Efeitos em pixels nativos. Não altera câmera, colisões ou relógio de combate.
const INK := Color("301738")
const LIGHT := Color("fff7d7")
const GOLD := Color("ffd44d")
# Âncoras da arma em relação aos pés nas poses de preparo do atlas.
const FOCUS := {
	"martelo":Vector2(10,-69), "patas":Vector2(23,-42), "sombrinha":Vector2(30,-22),
	"foice":Vector2(5,-57), "corda":Vector2(-7,-34), "varinha":Vector2(15,-3),
	"guitarra":Vector2(6,-90), "lapis":Vector2(23,-67), "agua":Vector2(31,-25),
	"flor":Vector2(17,-17), "loba":Vector2(41,-59),
}
const TINT := {
	"martelo":Color("ff9e47"), "patas":Color("fc7ee4"), "sombrinha":Color("dd93ff"),
	"foice":Color("a4ffdf"), "corda":Color("9dfaff"), "varinha":Color("ffc850"),
	"guitarra":Color("ff76b7"), "lapis":Color("ffab59"), "agua":Color("58dcff"),
	"flor":Color("ff95bc"), "loba":Color("b4c2ff"),
}
var game
var actor: Player
var kind := ""
var energy := 0.0
var prepared := false
var fired := false
var impact := -1.0
var distance := 0.0
var facing := 1
var tone := GOLD
var active := false

static func install(g, world: Node2D, player: Player) -> void:
	var effect = load("res://scripts/carga_fx.gd").new()
	effect.name = "CargaFX"
	effect.scale = Vector2.ONE * Sheets.ART
	effect.z_index = 460
	effect.game = g
	effect.actor = player
	world.add_child(effect)

func _process(_delta: float) -> void:
	var p := actor
	if not is_instance_valid(p):
		visible = false
		return
	var now: float = game.clock
	var preparing := p.charging
	var strike := p.state == Actor.State.ATTACK and p.move.has("charged")
	if not preparing and not strike and not active:
		return
	if game.mode != 2 or p.dead or p.gone or not p.visible:
		_reset()
		return
	if preparing:
		kind = p.charge_kind()
		energy = clampf(p.charge,0,1)
		prepared = energy >= 0.12
		fired = false
		impact = -1.0
	elif strike:
		kind = str(p.move.charged)
		energy = float(p.move.get("power",1.0))
		prepared = false
		if not fired and p.frame_index() >= int(p.move.get("from",0)):
			distance = float(p.move.get("reach",48.0))*Sheets.PX
			fired = true
			impact = now
	elif not fired or now-impact>0.35:
		_reset()
		return
	if preparing or strike:
		position = p.position
		facing = p.facing
	active = true
	tone = TINT.get(kind,GOLD)
	visible = prepared or (fired and now-impact<0.35) or (strike and not fired)
	queue_redraw()

func _reset() -> void:
	visible = false
	prepared = false
	fired = false
	active = false
	impact = -1.0

func _box(c: Vector2, width: int, height: int, color: Color) -> void:
	draw_rect(Rect2((c-Vector2(width,height)*0.5).round(),Vector2(width,height)),color)

func _shine(c: Vector2, r: int, ink: Color) -> void:
	_box(c,3,3,ink)
	_box(c,1,2*r+1,ink)
	_box(c,2*r+1,1,ink)
	_box(c,1,1,Color(LIGHT,ink.a))

func _star(c: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var d := radius if i%2 == 0 else radius*0.49
		points.append((c+Vector2.from_angle(PI*i/5-PI/2)*d).round())
	draw_colored_polygon(points,color)

func _meter() -> void:
	var rise := 119.0 if kind == "guitarra" else 91.0
	if kind=="flor": rise=62
	if kind=="loba": rise=134
	var screen := (position+Vector2(-game.cam_x,game.cam_y))*Sheets.PX
	var c := Vector2(clampf(screen.x,29,451)-screen.x,-rise).round()
	# When close to the HUD, put it under the shadow.
	if screen.y+c.y < (95 if screen.x<102 or screen.x>295 else 51):
		c.y=14 if screen.y<238 else -67
	var ready := energy>=1.0
	var fill := GOLD if ready else tone.lightened(.1)
	_box(c,46,7,INK)
	_box(c,42,9,INK)
	_box(c,44,7,GOLD if energy>=1.0 else Color("dbafd5"))
	_box(c,42,5,INK)
	var size := 21 if ready else clampi(roundi(20.0*energy),4,20)
	for side: int in [-1,1]:
		var x := c.x - size if side<0 else c.x
		draw_rect(Rect2(x,c.y-2,size,5),fill)
		draw_rect(Rect2(x,c.y-2,size,1),LIGHT)
		for j in [11,16]:
			_box(c+Vector2(side*j,0),1,5,INK)
	if ready:
		_star(c,11,INK)
		_star(c,8,GOLD)
		_shine(c,3,LIGHT)
		for side: int in [-1,1]:
			_shine(c+Vector2(26*side,0),3,GOLD)
	else:
		_box(c,7,7,INK)
		_shine(c,2,LIGHT)

func _draw() -> void:
	if prepared:
		_meter()
	draw_set_transform(Vector2.ZERO,0.0,Vector2(facing,1))
	if not fired:
		var focus: Vector2 = FOCUS.get(kind,Vector2(10,-40))
		var tick := 0.0 if Settings.still_camera else float(game.clock)
		for i in 6:
			var u := fposmod(tick*1.8+i*0.39,1.0)
			var loc := focus+Vector2.from_angle(i*TAU/6+tick)*(6.0+u*15.0)
			_shine(loc.round(),2 if energy>.65 else 1,tone)
		_shine(focus,3+roundi(energy*3),GOLD if energy>=1.0 else tone)
	else:
		var elapsed: float = game.clock-impact
		_burst(clampf(elapsed/0.35,0,1))

func _stroke(points: PackedVector2Array, color: Color, width: float) -> void:
	draw_polyline(points,color,width,false)

func _arc(center: Vector2, axes: Vector2, a: float, b: float, width: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 23:
		points.append((center+axes*Vector2.from_angle(lerpf(a,b,i/22.0))).round())
	_stroke(points,color,width)

func _burst(u: float) -> void:
	var k := 1.0-(1.0-u)*(1.0-u)
	var fade := 1.0-smoothstep(.47,1.0,u)
	var a := Color(tone,fade)
	var b := Color(LIGHT,fade)
	var r := distance*(.36+.64*k)
	var w := 2.0+energy*2.0
	var p := Vector2(r,-32)
	match kind:
		"martelo":
			p=Vector2(distance*.55,-2)
			_arc(p,Vector2(r*.66,10*k+3),0,TAU,w,a)
			for j in range(-3,4):
				var q := p+Vector2(j*15*k,0)
				var h := (39.0-absf(j)*8)*(1.0-u)
				_stroke([q,q+Vector2(j*2,-h*.4),q+Vector2(j*4,-h)],a,4)
				_shine(q+Vector2(j*4,-h),3,b)
		"patas","flor":
			var y := -20 if kind=="flor" else -32
			for j in range(-1,2):
				var q := Vector2(r*.58+j*9,y)
				_arc(q,Vector2(27,28),-1.45+k*.5,1.15+k*.4,w,a)
				_arc(q,Vector2(29,28),-.92+k*.5,.93+k*.4,1,b)
		"sombrinha":
			p=Vector2(r*.44,-39)
			for j in 5:
				var t := j*.52-1.3
				_arc(p,Vector2(r*.53,47),t,t+.52,w,a)
				var q := p+Vector2.from_angle(t)*Vector2(r*.53,47)
				_stroke([p,q],b,1)
				_shine(q,3,a)
		"foice":
			for j: int in [0,1]:
				var t := j*PI+u*5
				_arc(Vector2(0,-32),Vector2(r,32),t,t+2.7,w,a)
				_arc(Vector2(0,-32),Vector2(r-3,29),t+1.5,t+2.7,2,b)
		"corda":
			p.x = distance*(1.0-.65*k)
			var points := PackedVector2Array()
			for j in 28:
				points.append(Vector2(18+(p.x-18)*j/27,-32+sin(j*.68+u*9)*6).round())
			_stroke(points,a,w)
			_stroke(points,b,1)
			_arc(p,Vector2(12,20),0,TAU,3,a)
		"varinha":
			p.x = distance
			_stroke([Vector2(18,-34),p],a,2)
			for j in 7:
				var q := p+Vector2.from_angle(TAU*j/7+u*.5)*(9+k*29)
				_star(q,7,a)
			_star(p,17-10*k,b)
		"guitarra","loba":
			p = Vector2(0,-48 if kind=="loba" else -32)
			for j: int in [0,1]:
				var axes := Vector2(r,20+k*20)*(1.0-j*.19)
				_arc(p,axes,0,TAU,2+j,b if j else a)
			for j in 6:
				var q := p+Vector2.from_angle(TAU*j/6+u*.4)*Vector2(r*.83,41)
				if kind=="guitarra":
					_box(q,7,5,a)
					_box(q+Vector2(3,-5),2,11,a)
					_box(q+Vector2(5,-10),5,2,b)
				else:
					_shine(q,5,a)
		"lapis":
			for j in range(-1,2):
				var y := -29+j*7
				_stroke([Vector2(22+12*k,y),Vector2(r-absf(j)*15,y)],b if j==0 else a,3)
			_stroke([p+Vector2(-19,-9),p+Vector2(0,3),p+Vector2(-19,15)],a,4)
		"agua":
			for j in 3:
				var points := PackedVector2Array()
				for step in 24:
					points.append(Vector2(22+(r-22)*step/23,-26+sin(step*.68-u*15+j)*4+j*3).round())
				_stroke(points,b if j==0 else a,2)
			for j in 8:
				_box(Vector2(r,-25)+Vector2.from_angle(TAU*j/8)*k*21,4,5,a)
