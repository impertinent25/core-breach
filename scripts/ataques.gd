extends Node2D
## Um ataque pertence ao monstro. Sem temporizadores de cena ou projéteis órfãos.
## O relógio é o mesmo da IA, incluindo pausa, câmera lenta e interrupções.
signal released(sound: String)
const CUE := {"mordeficha":"vento", "pisca":"energia", "caramelo":"bolha",
	"rodaranha":"batida", "suspiro":"vento_forte"}
const TIMING := {
	"mordeficha": Vector3(0.65,0.32,0.48), "pisca": Vector3(0.75,0.32,0.56),
	"caramelo": Vector3(0.8,0.4,0.6), "rodaranha": Vector3(0.75,0.36,0.6),
	"suspiro": Vector3(0.9,0.4,0.65)
}
const PORT := {"mordeficha":Vector2(20,-24), "pisca":Vector2(2,-26),
	"caramelo":Vector2(31,-21), "rodaranha":Vector2.ZERO, "suspiro":Vector2(7,-28)}
const INK := Color("42243d")
const CREAM := Color("fff8db")
const TINT := {"mordeficha":Color("ff785b"), "pisca":Color("73eeff"),
	"caramelo":Color("ffae42"), "rodaranha":Color("ff688c"), "suspiro":Color("bba2ff")}
var atlas: Texture2D
var regular: Texture2D
var kind: String
var phase := 0
var part := 0.0
var duration: Vector3
var age := -1.0
var distance := 0.0
var side := 1
var guard_at := Vector2.ZERO
var deflected := false
var spent := false
var origin := 0.0
var points: Array[Vector3] = []
var radius := 0.0
var depth := 0.0

func setup(e: Enemy) -> void:
	kind = e.kind
	regular = e.body.texture
	var path := "res://assets/ataques/%s.png" % kind
	if ResourceLoader.exists(path):
		atlas = load(path)
	visible = false
	texture_filter = TEXTURE_FILTER_NEAREST
	scale = Vector2.ONE * Sheets.ART
	z_index = 52

func start(e: Enemy) -> void:
	duration = TIMING[kind]
	if Settings.relaxed:
		duration.x += 0.2
	side = e.facing
	origin = e.world_x
	distance = clampf((e.target_x-origin)*side, 12.0, 115.0)
	spent = false
	deflected = false
	phase = 0
	part = 0.0
	age = -1.0
	points.clear()

func advance(e: Enemy) -> void:
	var t := e.state_t - duration.x
	if t >= duration.y + duration.z:
		e.cooldown = e.after_attack(float(e.info.cool) * (1.35 if Settings.relaxed else randf_range(0.95,1.15)))
		e.set_state(Actor.State.IDLE,"idle")
		return
	phase = 0 if t < 0 else (1 if t < duration.y else 2)
	part = [e.state_t/duration.x, t/duration.y, (t-duration.y)/duration.z][phase]
	if phase == 1 and e.winding:
		e.winding = false
		e.play("attack",true)
	if kind == "mordeficha" and phase == 1:
		# Não atravessa a vítima nem corrige a mira quando ela muda de faixa.
		var step := clampf(distance-12.0,0,44)
		var goal := origin + side * step * smoothstep(0.0,0.64,part)
		e.world_x = clampf(goal,e.bound_l,e.bound_r)
	if age < 0.0 and t >= duration.y*0.25:
		released.emit(CUE[kind])
	age = t - duration.y*0.25
	points.clear()
	if age < 0.0 or spent:
		return
	var muzzle: Vector2 = PORT[kind] * Sheets.ART
	# Coordenadas relativas aos pés em x, profundidade e altura.
	match kind:
		"mordeficha":
			if phase == 1 and part < 0.8:
				add_point(e,muzzle.x,0,-muzzle.y,10,8)
		"pisca":
			if age < 0.65:
				add_point(e,muzzle.x+age*214,0,-muzzle.y,6,6)
		"caramelo":
			var u := minf(age/0.54,1.0)
			if age < 0.66:
				add_point(e,lerpf(muzzle.x,distance,u),0,lerpf(-muzzle.y,3,u)+128*u*(1-u),5 if u<1 else 9,7)
		"rodaranha":
			if age < 0.58:
				for sign_x in [-1,1]:
					add_point(e,sign_x*(5+age*157),0,4,5,10)
		"suspiro":
			if age < 0.81:
				for lane in [-1,0,1]:
					add_point(e,muzzle.x+age*158,lane*minf(23.0,age*37.0),-muzzle.y+2*sin(age*12+lane),4.5,5)

func add_point(e: Enemy,x: float,z: float,h: float,r: float,d: float) -> void:
	if e.world_z+z < Actor.Z_MIN or e.world_z+z > Actor.Z_MAX:
		return
	points.append(Vector3(x*side,z,h))
	radius = r
	depth = d

func touches(e: Enemy, p: Player) -> bool:
	if e.state != Actor.State.ATTACK or e.dead or e.gone or spent or not p.can_be_hit() or p.gone:
		return false
	for q in points:
		if absf(p.world_z-e.world_z-q.y)>depth+p.deep:
			continue
		var center := Vector2(e.world_x+q.x,-e.ground-e.height-q.z)
		var box := p.hurt_box()
		if center.distance_squared_to(center.clamp(box.position,box.end)) <= radius*radius:
			spent = true
			return true
	return false

## A mesma janela do escudo da varinha que intercepta as bolas de sorvete.
func guard(e: Enemy,p: Player) -> bool:
	if spent or e.state != Actor.State.ATTACK or kind not in ["pisca","caramelo","suspiro"]:
		return false
	for q in points:
		var ahead := (e.world_x+q.x-p.world_x)*p.facing
		if ahead > -6 and ahead < 62 and absf(e.world_z+q.y-p.world_z)<24:
			deflected = p.move.has("charged")
			guard_at = Vector2(e.world_x+q.x,e.feet_y()-q.y*Actor.DEPTH-e.height-q.z)
			spent = true
			return true
	return false

func restore(e: Enemy) -> void:
	if atlas != null and e.body.texture == atlas:
		e.body.frame = 0
		e.body.hframes = e._info.cols
		e.body.vframes = e._info.rows
		e.body.texture = regular

func sync(e: Enemy) -> void:
	visible = e.state == Actor.State.ATTACK and not e.dead and not e.gone
	if not visible:
		return
	position = Sheets.snap(Vector2(0,e.height))
	if atlas != null:
		e.body.frame = 0
		e.body.texture = atlas
		e.body.hframes = 4
		e.body.vframes = 3
		e.body.position = Vector2(-60 if side<0 else -52,-88)*Sheets.ART
		e.body.scale = scale
		e.body.frame = phase*4+clampi(int(part*4),0,3)
	queue_redraw()

func box(p: Vector2,w: int,h: int,c: Color) -> void:
	draw_rect(Rect2((p-Vector2(w,h)*0.5).round(),Vector2(w,h)),c)

func star(p: Vector2,c: Color,n:=7) -> void:
	box(p,n,1,c)
	box(p,1,n,c)
	box(p,3,3,CREAM)

func bead(p: Vector2,r: int,c: Color) -> void:
	box(p,2*r+2,2*r-4,INK)
	box(p,2*r-4,2*r+2,INK)
	box(p,2*r,2*r-6,c)
	box(p,2*r-6,2*r,c)
	box(p,2*r-3,2*r-3,c)
	box(p+Vector2(-2,-2),3,2,CREAM)

func _draw() -> void:
	var e: Enemy = get_parent()
	var c: Color = TINT[kind]
	var port: Vector2 = PORT[kind] * Vector2(side,1) - Vector2(0,e.height*Sheets.PX)
	var aim := Vector2(side*distance*Sheets.PX,0)
	if kind == "caramelo" and age < 0.54 and not spent:
		for i in 12:
			var a := TAU*i/12.0
			box(aim+Vector2(cos(a)*14,sin(a)*6),5,2,CREAM if i%3==0 else c)
		box(aim,9,2,INK)
		box(aim,2,6,INK)
		box(aim,7,1,c)
	if age < 0:
		var k := clampf((part if phase==0 else 1.0),0,1)
		match kind:
			"mordeficha":
				for i in 3:
					var p := Vector2(side*(29+i*13+floor(k*5)),0)
					for j in 4:
						box(p+Vector2(-side*j,0),3,j*2+2,c if i<=k*3 else INK)
			"pisca":
				for i in 7:
					box(port+Vector2(side*(26+i*20),0),7,1,Color(c,0.8))
				for i in 4:
					var a := i*PI/2+k*PI
					star(port+Vector2(cos(a),sin(a))*(18-k*10),c,5)
			"caramelo":
				for i in range(1,7):
					var u := i/7.0
					box(port.lerp(aim,u)-Vector2(0,192*u*(1-u)),3,3,c if u<k else INK)
			"rodaranha":
				for s in [-1,1]:
					for i in 4:
						box(Vector2(s*(24+i*10),1),7,2,c)
					star(Vector2(s*(37-12*k),-14+8*k),CREAM)
			"suspiro":
				for lane in [-1,0,1]:
					for i in range(1,6):
						var offset: float = lane*i*5.0
						if e.world_z+offset/Sheets.PX >= Actor.Z_MIN and e.world_z+offset/Sheets.PX <= Actor.Z_MAX:
							box(port+Vector2(side*(18+i*17),-offset),4,2,c)
				for i in 4:
					var angle := i*PI*0.5+k*2
					bead(port+Vector2(cos(angle),sin(angle))*(28-k*18),4,c)
	if deflected:
		return
	for q in points:
		var floor_at := Vector2(q.x,-q.y*Actor.DEPTH)*Sheets.PX
		var p := floor_at-Vector2(0,(e.height+q.z)*Sheets.PX)
		if kind != "mordeficha":
			box(floor_at,14,3,Color("32173199"))
		match kind:
			"mordeficha":
				for s in [-1,1]:
					star(p+Vector2(side*14,s*13),c)
			"pisca":
				for i in 4:
					box(p-Vector2(side*(11+i*6),0),6,9-i*2,c)
				bead(p,9,c)
				star(p,CREAM,13)
			"caramelo":
				if age<0.54:
					bead(p,8,c)
					box(p-Vector2(side*9,4-14*age),5,5,c)
				else:
					box(floor_at,28,6,INK)
					box(floor_at,26,4,c)
					for s in [-1,1]:
						bead(p+Vector2(11*s,-6),4,c)
			"rodaranha":
				for i in 5:
					var h := 4+3*(4-i)
					var at := floor_at-Vector2(signf(q.x)*i*4,h/2.0)
					box(at,5,h,INK)
					box(at,3,h-2,c)
					box(at-Vector2(0,h/2.0),3,2,CREAM)
			"suspiro":
				bead(p,7,c)
				box(p,7,7,Color("6b5dbe"))
				star(p-Vector2(3,3),CREAM,5)
