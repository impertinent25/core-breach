extends Node2D
## Contato da carga no espaço do mundo em pixels nativos.
## Cada marca guarda a posição no instante do choque, nunca o inimigo.
const PALETTE = preload("res://scripts/carga_fx.gd").TINT
const DARK := Color("321731")
const BONE := Color("fff8d9")
const LIMIT := 16
const LIFE := 0.30
var marks: Array[Dictionary] = []

func _init() -> void:
	name = "ContatoCarga"
	scale = Vector2.ONE * Sheets.ART
	z_index = 465
	visible = false

func hit(p: Player, e: Enemy, previous: int) -> void:
	var overlap := p.attack_box().intersection(e.hurt_box())
	var side := 1 if e.world_x>p.world_x else -1
	var x := clampf(e.world_x-side*e.half_width*0.72,overlap.position.x,overlap.end.x)
	var level := -e.ground-e.height-e.body_height*0.50
	# O jato passa na altura da pistola, mesmo contra inimigos altos.
	if p.move.charged=="agua":
		level = -p.ground-p.height-17.0
	var y := clampf(level,overlap.position.y,overlap.end.y)
	var blocked := previous<=e.hp and not e.fake
	spawn(Vector2(x,e.depth_y()+y),side,p.move,blocked)

func spawn(at: Vector2,side: int,m: Dictionary,blocked: bool) -> void:
	if not m.has("charged"):
		return
	if marks.size()>=LIMIT:
		marks.pop_front()
	marks.append({"at":(at*Sheets.PX).round(), "dir":side, "kind":m.charged,
		"power":m.power, "guard":blocked, "age":0.0})
	visible = true
	queue_redraw()

func advance(dt: float,playing: bool) -> void:
	if marks.is_empty():
		return
	for i in range(marks.size()-1,-1,-1):
		marks[i].age += dt
		if not playing or marks[i].age>=LIFE:
			marks.remove_at(i)
	visible = not marks.is_empty()
	queue_redraw()

# Bordas em degraus e facetas de cor com alinhamento à grade de pixels.
func _tile(p: Vector2,w: int,h: int,c: Color) -> void:
	draw_rect(Rect2((p-Vector2(w,h)*0.5).round(),Vector2(w,h)),c)

func _streak(p: Vector2,q: Vector2,w: int,c: Color) -> void:
	var n := maxi(1,ceili(maxf(absf(q.x-p.x),absf(q.y-p.y))))
	for i in n+1:
		var size := maxi(1,roundi(w*(1.0-float(i)/n)))
		_tile(p.lerp(q,float(i)/n),size,size,c)

func _core(p: Vector2,d: float,c: Color,amp: float,t: float,blocked: bool) -> void:
	# Núcleo assimétrico. O aro frio com dois ricochetes indica bloqueio.
	if blocked:
		for j in 3:
			var ray := Vector2(d*(6+3*j),-12+10*j)
			var start := p+ray*(0.48+t*1.8)
			_streak(start,start+ray*0.6,4,DARK)
			_streak(start,start+ray*0.6,2,c)
			_tile(start,1,2,BONE)
		for i in 9:
			var offset := Vector2(d*(4-abs(i-4)),(i-4)*2)
			_tile(p+offset,5,3,DARK)
			_tile(p+offset,3,2,c if i%3 else BONE)
		for s in [-1,1]:
			var q := p+Vector2(-d*(5+t*42),s*8)
			_streak(q,p+Vector2(0,s*3),3,DARK)
			_streak(q,p+Vector2(0,s*3),2,BONE)
		return
	var spread := amp*(0.82-0.50*t)
	for edge in [true,false]:
		for v: Vector2 in [Vector2(14,-7),Vector2(3,-15),Vector2(-8,-7),
				Vector2(-10,3),Vector2(-2,11),Vector2(12,8),Vector2(7,0)]:
			var q := p+v*Vector2(d,1)*spread
			_streak(p,q,6 if edge else 4,DARK if edge else c)
	_tile(p,9,5,BONE)
	_tile(p,5,9,BONE)
	_tile(p+Vector2(d*3,-3),2,3,Color.WHITE)
	_tile(p+Vector2(-2,2),2,1,c)

func _chip(p: Vector2,d: float,c: Color,kind: String,i: int,t: float) -> void:
	var a := float(i%3)*0.56+0.28
	var v := Vector2(d*cos(a),-sin(a))
	if i>=3:
		v.x *= -1
	if i%3==0:
		v.y += 0.40
	var q := p+v*(8+t*(22+3*(i%3)))+Vector2(0,19*t*t-6*t)
	if t>0.76:
		_tile(q,2,1,c)
		return
	var shade := c.darkened(0.38)
	match kind:
		"agua","sombrinha":
			_tile(q,5,3,DARK)
			_tile(q,3,5,DARK)
			_tile(q,3,3,c)
			_tile(q+Vector2(-1,-1),2,1,BONE)
		"patas","flor","foice","lapis":
			_streak(q,q-v*8,4,DARK)
			_streak(q,q-v*7,2,c)
			_tile(q,1,1,BONE)
		"guitarra","loba","corda":
			var size := 3 if i%2==0 else 2
			_tile(q,5,4,DARK)
			_tile(q,size,2,c)
			_tile(q+Vector2(2,-2),1,5,BONE)
		_:
			_tile(q,5,5,DARK)
			_tile(q,3,3,shade)
			_tile(q+Vector2(0,-1),4,2,c)
			_tile(q+Vector2(-1,-1),2,1,BONE)

## Traços partidos em raios curtos. Os vazios deixam aparecer o alvo.
func _rays(p: Vector2,d: float,c: Color,amp: float,t: float) -> void:
	var crowded := marks.size()>1 or Settings.still_camera
	var n := 5 if crowded else 11
	var rim := c.darkened(0.36)
	for i in n:
		var a := i*TAU/n+0.18+0.12*sin(7*i)
		var v := Vector2(cos(a)*d,sin(a))
		var dist := (9+i%4+t*(23+5*(i%3)))*amp
		var length := (3+(i*7)%5)*(1-t)
		if crowded:
			dist *= 0.78
		var start := p+v*dist
		var end := start+v*length
		if t<0.49:
			_streak(start,end,3,rim)
			_streak(start,end,2,BONE if i%3==0 else c)
		if i%2==0:
			var tip := end+v*3.0
			_tile(tip,2,2,c)
			if not crowded and i%4==0 and t>=0.1:
				_tile(tip+v*3.0,1,1,BONE)
	if not crowded and t>=0.10 and t<0.49:
		var glint := p+Vector2(12*d,-12)*(amp+t)
		_tile(glint,7,1,Color("ffcf44"))
		_tile(glint,1,9,Color("ffcf44"))
		_tile(glint,3,3,BONE)

func _draw() -> void:
	for mark in marks:
		var p: Vector2 = mark.at
		var side: float = mark.dir
		var blocked: bool = mark.guard
		var tint: Color = Color("87dcff") if blocked else PALETTE[mark.kind]
		# Pares de quadros a 60 Hz. Não usa o gerador aleatório do combate.
		var t := floorf(mark.age*30)/9.0
		var amp := lerpf(0.68,1.0,mark.power)
		if not blocked and t<0.60:
			_rays(p,side,tint,amp,t)
		if t<0.4:
			_core(p,side,tint,amp,t,blocked)
		if blocked or t<0.3:
			continue
		var n := 3 if Settings.still_camera or marks.size()>3 else (5 if mark.power>=1.0 else 3)
		for i in n:
			_chip(p,side,tint,mark.kind,i,t)
