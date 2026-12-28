extends Node2D
## Efeitos em pixels nativos. Não altera câmera, colisões ou relógio de combate.
const Finais62 := preload("res://scripts/finais62.gd")
const Poses62 := preload("res://scripts/poses62.gd")
var spark := Vector2.ZERO
const INK := Color("301738")
const LIGHT := Color("fff7d7")
const GOLD := Color("ffd44d")
# Âncoras da arma em relação aos pés nas poses de preparo do atlas.
const FOCUS := {
	"martelo":Vector2(10,-69), "patas":Vector2(23,-42), "sombrinha":Vector2(30,-22),
	"foice":Vector2(5,-57), "corda":Vector2(-10,-33), "varinha":Vector2(15,-3),
	"guitarra":Vector2(6,-90), "lapis":Vector2(46,-65), "agua":Vector2(31,-25),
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
var facing := 1
var tone := GOLD
var active := false
var sheets := {}
const CELL := Vector2(352,144)
const AURA := ["martelo","foice","agua","patas","sombrinha","corda","varinha","guitarra","lapis","flor","loba"]
const RADIAL := ["foice","guitarra","loba"]

func _ready() -> void:
	texture_filter=TEXTURE_FILTER_NEAREST
	for key in AURA+["preparo"]:
		var path := "res://assets/carga_v009/%s.png"%key
		if ResourceLoader.exists(path):
			sheets[key]=load(path)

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
			fired = true
			impact = now
			if energy>=.85 and Finais62.TINT.has(kind):
				spark = (Poses62.tip(p)-p.position)*Sheets.PX*Vector2(p.facing,1)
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
	var screen := global_position
	var c := Vector2((clampf(screen.x,29,451)-screen.x)/game.view_ratio,-rise).round()
	# When close to the HUD, put it under the shadow.
	if screen.y+c.y*game.view_ratio < (95 if screen.x<102 or screen.x>295 else 51):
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
		if preload("res://scripts/poses62.gd").GRIPS.has(kind):
			focus=preload("res://scripts/poses62.gd").grip(kind,energy)
		var tick := 0.0 if Settings.still_camera else float(game.clock)
		var frame := floori(tick*19.0)%8
		var source := Rect2(48*frame,48*AURA.find(kind),48,48)
		# O punho da corda passa perto do rosto. Mantenha a descarga à esquerda.
		if kind=="corda":
			source.size.x=29
		var alpha := lerpf(.38,1.0,energy)
		if sheets.has("preparo"):
			draw_texture_rect_region(sheets.preparo,Rect2(focus-Vector2(24,24),source.size),source,Color(1,1,1,alpha))
		if energy>=1:
			_shine(focus,4,GOLD)
	else:
		var elapsed: float = game.clock-impact
		_burst(clampf(elapsed/0.35,0,1))

func _burst(u: float) -> void:
	if energy>=.85 and Finais62.TINT.has(kind):
		Finais62.emblem(self,kind,spark+Vector2(14.+30.*u,0),u,.82)
	if sheets.has(kind):
		var idx := mini(7,int(u*8.0))
		var source := Rect2(Vector2(idx%4,floori(idx/4.0))*CELL,CELL)
		var width := lerpf(.8,1.0,energy)
		var pivot := Vector2(176 if kind in RADIAL else 24,112)
		var dst := Rect2(-pivot*Vector2(width,1),CELL*Vector2(width,1))
		draw_texture_rect_region(sheets[kind],dst,source)
