extends Node2D
var hero: Player
var game
var active := false
var kind := 0
var row := 0
var clock := 0.0

static func install(g, _world:Node2D, player: Player):
	var node = load("res://scripts/despertar.gd").new()
	node.game = g
	node.hero = player
	node.name = "Despertar"
	node.show_behind_parent = true
	node.scale = Vector2.ONE * Sheets.ART
	node.texture_filter = TEXTURE_FILTER_NEAREST
	player.add_child(node)
	node.hide()
	return node

const SHEET := preload("res://assets/despertar/aura.png")
const CARDS := [Color("ff79b7"),Color("ffcf54"),Color("72e6ff")]
const DYE := [Color("ff6798"),Color("f68abe"),Color("ff4245"),Color("368cfd"),Color("fc6923"),Color("ff4777"),Color("4bce71"),Color("e6781b"),Color("54d954"),Color("e464ff"),Color("12bec7"),Color("ff91ca"),Color("fd393b"),Color("76a4df"),Color("328dff"),Color("f8af28"),Color("88cb41"),Color("ff7917"),Color("a652db"),Color("d79a66"),Color("9d95e0"),Color("ee8762"),Color("a55ce7"),Color("e62e58"),Color("ff432e"),Color("8b8ff2"),Color("41e89d"),Color("455ef2"),Color("56d955"),Color("85bbff"),Color("a959e9")]
var light := -1
var weave := ShaderMaterial.new()
var frame := 0
var _wave := false
var _ink := Color.WHITE
var _fade := 0.0

func _ready() -> void:
	weave.shader = preload("res://scripts/despertar.gdshader")

func _begin() -> void:
	reset()
	active = true
	row = Loja.row(Sheets.dressed)
	kind = clampi(hero.special_card,0,2)
	_wave = hero.move.get("onda",false)
	light = game.traje_fx._light()
	_ink = Outfit.light() if light >= 0 else DYE[row]
	material = weave
	weave.set_shader_parameter("crest",CARDS[kind])
	weave.set_shader_parameter("neon",light>=0)
	if light >= 0:
		weave.set_shader_parameter("lamp",_ink)
	hero.mat.set_shader_parameter("wake_line",CARDS[kind])
	hero.mat.set_shader_parameter("wake_dye",_ink.lerp(CARDS[kind],0.32))
	show()

func step(delta:float) -> void:
	if get_tree().paused:
		return
	var channel:bool = hero.is_special() or (hero.state == Actor.State.ATTACK and hero.move.get("onda",false))
	if hero.sheet != "isis" or hero.hp <= 0 or hero.state not in [Actor.State.ATTACK,Actor.State.IDLE,Actor.State.WALK]:
		reset()
		return
	if channel and (not active or clampi(hero.special_card,0,2) != kind or _fade>0.0):
		_begin()
	if not active:
		return
	if not channel and not (_wave and clock < 0.60):
		_fade += delta
	if _fade >= 0.12 or row != Loja.row(Sheets.dressed):
		reset()
		return
	clock += delta
	var calm:bool = Settings.still_camera
	var tick := floori(clock*18.0)
	frame = 6 if calm else (tick if tick<4 else 4+(tick-4)%8)
	var power := clampf(clock*6.0,0.0,1.0)*(1.0-_fade/0.12)
	modulate.a = power*(0.51 if calm else 0.94)
	hero.mat.set_shader_parameter("wake",power)
	hero.mat.set_shader_parameter("wake_tick",0.0 if calm else float(tick))
	queue_redraw()

func reset() -> void:
	if active:
		hero.mat.set_shader_parameter("wake",0.0)
		hero.mat.set_shader_parameter("wake_tick",0.0)
	hide()
	material = null
	active = false
	clock = 0.0
	_fade = 0.0

func _draw() -> void:
	if not active:
		return
	draw_texture_rect_region(SHEET,Rect2(-56,-73,112,84),Rect2(112*frame,84*row,112,84))
	var h := 0 if Settings.still_camera else roundi(2*sin(clock*8))
	var color:Color = CARDS[kind]
	var ink := Color("382457")
	if frame<2:
		return
	for s:int in [-1,1]:
		var pos := Vector2(s*22,-62+h)
		draw_set_transform(pos,0,Vector2(s,1))
		if kind==1:
			# Duas estrelas cadentes.
			draw_colored_polygon(PackedVector2Array([Vector2(-3,-1),Vector2(11,-9),Vector2(2,3),Vector2(0,6)]),ink)
			draw_colored_polygon(PackedVector2Array([Vector2(-2,-1),Vector2(10,-8),Vector2(2,2),Vector2(0,5)]),color)
			draw_rect(Rect2(-5,-1,10,2),color)
			draw_rect(Rect2(-1,-4,2,8),color)
			draw_rect(Rect2(-2,-2,4,4),Color.WHITE)
		elif kind==2:
			draw_colored_polygon(PackedVector2Array([Vector2(-3,-9),Vector2(5,-6),Vector2(8,0),Vector2(5,6),Vector2(-3,9),Vector2(1,3),Vector2(2,0),Vector2(1,-3)]),ink)
			draw_colored_polygon(PackedVector2Array([Vector2(-1,-7),Vector2(4,-5),Vector2(7,0),Vector2(4,5),Vector2(-1,7),Vector2(3,0)]),color)
			draw_rect(Rect2(4,-2,2,4),Color.WHITE)
		else:
			# Pétalas em coração.
			draw_rect(Rect2(-5,-3,10,5),ink)
			draw_rect(Rect2(-4,-4,3,5),color)
			draw_rect(Rect2(1,-4,3,5),color)
			draw_rect(Rect2(-4,-2,8,4),color)
			draw_rect(Rect2(-2,2,4,2),color)
			draw_rect(Rect2(-1,4,2,1),color)
			draw_rect(Rect2(-3,-3,2,2),Color.WHITE)
