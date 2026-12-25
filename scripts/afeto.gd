extends Node2D
## Desenhos determinísticos, sem alterar o relógio, colisões nem a sequência aleatória da partida.
var game
var girl
var wolf
var sign_layer: Node2D
var lit := 0
var since := -10.0
var quiet := 0.0
var previous := -1.0
var hint := Vector2.ZERO
const GOLD := Color("ffdb85")
const INK := Color("45213f")

static func install(g, world: Node2D, player: Node2D, flor: Node2D) -> void:
	var sky = load("res://scripts/afeto.gd").new()
	sky.game = g
	sky.girl = player
	sky.wolf = flor
	sky.z_index = -5
	world.add_child(sky)
	sky.sign_layer = Node2D.new()
	sky.sign_layer.z_index = 2
	flor.add_child(sky.sign_layer)
	sky.sign_layer.draw.connect(sky.draw_sign)

static func danger(mark: Node2D) -> void:
	# Quatro dentes e uma exclamação. Mantém o tamanho e o tempo do disco original.
	for side: int in [-1, 1]:
		for y: int in [-1, 1]:
			var tooth := Polygon2D.new()
			tooth.color = Color("ae294e")
			tooth.polygon = PackedVector2Array([Vector2(6*side,4*y),Vector2(14*side,2*y),Vector2(13*side,8*y)])
			mark.add_child(tooth)
	for box: Rect2 in [Rect2(-2,-7,4,9), Rect2(-2,3,4,4), Rect2(-1,-6,2,7), Rect2(-1,4,2,2)]:
		var piece := Polygon2D.new()
		piece.color = INK if box.size.x > 2 else Color("fffae6")
		piece.polygon = PackedVector2Array([box.position, Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
		mark.add_child(piece)

func _process(_delta: float) -> void:
	if not is_instance_valid(wolf) or not is_instance_valid(girl):
		return
	var t: float = game.clock
	if previous == t:
		return
	var dt := clampf(t-previous,0.0,0.1)
	previous = t
	if game.rescued > lit:
		lit = game.rescued
		since = t
	position = Vector2(game.cam_x, -game.cam_y)
	var resting: bool = wolf.anim == "idle" and girl.anim == "idle" and game.enemies.is_empty()
	quiet = quiet + dt if resting else 0.0
	hint = Vector2.ZERO
	var near := 96.0
	if resting and quiet > 0.6:
		for star: Dictionary in game.stars:
			var sprite: Node2D = star.node
			var target := sprite.position + Vector2(13,12)
			if sprite.visible and Rect2(position,Vector2(320,180)).has_point(target):
				var offset: Vector2 = target - wolf.position
				if offset.length() < near:
					near = offset.length()
					hint = offset
	sign_layer.queue_redraw()
	queue_redraw()

func draw_sign() -> void:
	if not wolf.body.visible or wolf.sheet != "flor":
		return
	var t: float = game.clock
	var p := Vector2(0,-28+roundf(sin(t*3.0)))
	if hint != Vector2.ZERO:
		# Pegadas douradas até a estrela visível mais próxima.
		for i in 3:
			var q := (p.lerp(hint,0.2+i*0.23) + Vector2(0,2 if i==1 else -2)).round()
			var ink := GOLD if int(t*4.0)%3 == i else Color("e19865")
			sign_layer.draw_rect(Rect2(q-Vector2(2,1),Vector2(5,3)),INK)
			sign_layer.draw_rect(Rect2(q-Vector2(1,0),Vector2(3,1)),ink)
			for j in 3:
				sign_layer.draw_rect(Rect2(q+Vector2(j*2-2,-3),Vector2.ONE),ink)
	elif quiet > 5.5:
		for i in 2:
			var phase := fmod(t*0.55+i*0.5,1.0)
			var q := (p + Vector2(4+phase*8,9-phase*14)).round()
			var c := Color(1,0.96,0.9,sin(phase*PI))
			for j in 5:
				sign_layer.draw_rect(Rect2(q+Vector2(4-j,j),Vector2.ONE),c)
			sign_layer.draw_rect(Rect2(q,Vector2(5,1)),c)
			sign_layer.draw_rect(Rect2(q+Vector2(0,4),Vector2(5,1)),c)
	elif (quiet > 1.4 and quiet < 4.0) or t-since < 1.6:
		p.y -= roundf(fmod(t,1.4)*4.0)
		for row in 5:
			var w := float([3,4,3,2,1][row])
			sign_layer.draw_rect(Rect2(p.x-w-1,p.y+row-1,w*2+2,3),INK)
		for row in 5:
			var w := float([3,4,3,2,1][row])
			sign_layer.draw_rect(Rect2(p.x-w,p.y+row,w*2,1),Color("ff8298"))
		sign_layer.draw_rect(Rect2(p.x-1,p.y,2,1),INK)
		sign_layer.draw_rect(Rect2(p.x-2,p.y+1,1,1),Color.WHITE)

func _draw() -> void:
	var t: float = game.clock
	var cam: float = game.cam_x
	# Guirlandas com paralaxe. Cada cura reacende uma lâmpada por arco.
	if game.place == 10 and game.manha != null and game.manha.on:
		_dawn(t)
	if game.place in [0,1,6]:
		var shift := fposmod(cam*0.56,96.0)
		for arc in range(-1,5):
			var last := Vector2(arc*96-shift,21)
			for k in range(1,9):
				var q := Vector2(arc*96-shift+k*12,21+sin(k*PI/8.0)*13).round()
				draw_line(last,q,Color("432a55aa"),1)
				last = q
				q.y += 2
				var energy := smoothstep(0.0,0.55,t-since) if k == lit else 1.0
				if k <= lit or game.place == 10:
					draw_rect(Rect2(q-Vector2(3,0),Vector2(7,1)),Color(1,0.75,0.35,0.5*energy))
					draw_rect(Rect2(q-Vector2(0,3),Vector2(1,7)),Color(1,0.75,0.35,0.5*energy))
					draw_rect(Rect2(q-Vector2.ONE,Vector2(2,3)),INK.lerp(GOLD,energy))
				else:
					draw_rect(Rect2(q-Vector2.ONE,Vector2(2,3)),Color("655279"))
	for i in 18:
		var x := fposmod(i*77.0-cam*(0.25 if i%2 else 0.72)+sin(t+i)*4,320.0)
		var y := 34+fposmod(i*31.0-t*(2+i%4),65.0)
		var a: float = 0.15+0.3*pow(sin(t*1.3+i),2)
		draw_rect(Rect2(roundf(x),roundf(y),1,1),Color(1,0.87,0.58,a))

## A estrela da mamãe une as duas trilhas de luz no portão final.
func _dawn(t: float) -> void:
	var star: Sprite2D = game.manha.star
	var amount := star.modulate.a if star.visible else 0.0
	for j in 21:
		var p := Vector2(fposmod(j*89.0-t*9.0+6.0*sin(t+j),320.0),fposmod(j*53.0+t*11.0,160.0)).round()
		draw_rect(Rect2(p,Vector2(3,1)),Color("ffd1bba0"))
		draw_rect(Rect2(p+Vector2(j%3,1),Vector2(1,1)),Color("ffeabfc0"))
	if amount < 0.05:
		return
	for side: int in [-1,1]:
		var origin: Vector2 = (wolf.position if side < 0 else girl.position) - position - Vector2(0,20)
		var dest := star.position+Vector2(0,6)
		for j in 18:
			var u := fposmod(t*0.38+j/18.0,1.0)
			var q := (origin.lerp(dest,u)+Vector2(side*29*sin(PI*u),-23*sin(PI*u))).round()
			var alpha := amount*sin(PI*u)
			draw_rect(Rect2(q-Vector2.ONE,Vector2(3,3)),Color(1,0.68,0.24,alpha*0.36))
			draw_rect(Rect2(q,Vector2.ONE),Color(1,0.99,0.75,alpha))
			if j%5 == 0:
				draw_rect(Rect2(q-Vector2(2,0),Vector2(5,1)),Color(1,0.95,0.75,alpha))
				draw_rect(Rect2(q-Vector2(0,2),Vector2(1,5)),Color(1,0.95,0.75,alpha))
