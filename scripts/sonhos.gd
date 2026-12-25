extends Node2D
## O último nó do CanvasLayer recebe o toque antes dos controles de jogo.
## Não pausa SceneTree. O jogo mantém o modo e o callback da conversa.
const FALAS := [
	[["ISIS", "Flor, fica até amanhecer?"],
	 ["MARIA FLOR", "Au! (Eu cuido de você.)"]],
	[["ISIS", "A máquina prendeu os quatro!"],
	 ["MARIA FLOR", "Grrr! (Vamos soltar todos!)"]],
	[["ISIS", "Eu divido com você, Flor!"],
	 ["MARIA FLOR", "Auuu! (Juntas somos gigantes!)"]],
	[["ISIS", "Amanheceu... Você ficou!"],
	 ["ISIS", "Agora eu cuido de você, Flor."]]
]
signal input_device(is_pad: bool)

const FPS := 8
const FRAMES := 48
var seen := 0
var shot := -1
var time := 0.0
var skip := false
var cell := 0
var sheet: Texture2D
var shortcut: String = "J"
var use_pad := false

var film := Sprite2D.new()
var grade := ShaderMaterial.new()

func _paint() -> void:
	var calm := Settings.still_camera
	var sec := float(cell)/47.0
	film.frame = cell
	grade.set_shader_parameter("shot",shot)
	grade.set_shader_parameter("phase",3 if calm else cell%12)
	grade.set_shader_parameter("ramp",0.55 if calm else smoothstep(0.28,0.84,sec))
	grade.set_shader_parameter("cut",1.0 if calm else 0.50+0.50*minf(smoothstep(0,0.08,sec),1.0-smoothstep(0.93,1.0,sec)))

func _ready() -> void:
	grade.shader=preload("res://scripts/luz.gdshader")
	grade.set_shader_parameter("film_light",preload("res://assets/sonhos/luz.png"))
	film.centered=false
	film.hframes=8
	film.vframes=6
	film.material=grade
	film.show_behind_parent=true
	add_child(film)
	visible = false
	texture_filter = TEXTURE_FILTER_NEAREST

func show_once(id: int) -> void:
	if visible or (seen & (1 << id)):
		return
	sheet = load("res://assets/sonhos/sonho_%d.png" % id)
	if sheet == null:
		return
	seen |= 1 << id
	time = 0.0
	shot = id
	skip = false
	cell = 0
	film.texture=sheet
	_paint()
	visible = true
	queue_redraw()

func tick(delta: float) -> void:
	time += delta
	var next := int(time * FPS)
	if skip or next >= FRAMES:
		visible = false
		sheet = null
		film.texture=null
		queue_redraw()
	elif cell != next:
		cell = next
		_paint()
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.keycode == KEY_F11:
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			skip = true
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			skip = true
	elif event.is_action_pressed("attack") or event.is_action_pressed("jump") or event.is_action_pressed("pause"):
		skip = true
		# Este evento é consumido aqui. A próxima dica precisa saber quem pulou.
		if event is InputEventKey or event is InputEventJoypadButton:
			input_device.emit(event is InputEventJoypadButton)
	get_viewport().set_input_as_handled()

func _draw() -> void:
	if sheet == null:
		return
	var line: Array = FALAS[shot][int(cell >= 24)]
	draw_rect(Rect2(0,229,480,41), Moldura.NIGHT)
	draw_rect(Rect2(0,229,480,1), Hud.INK)
	draw_rect(Rect2(0,229,10*(cell+1),1), Hud.GOLD)
	var name_text:="Maria Flor" if line[0]=="MARIA FLOR" else "Isis"
	var accent:=Hud.TEAL if line[0]=="MARIA FLOR" else Hud.GOLD
	var half:=ceili(PixelFont.width(name_text)/2.0)
	PixelFont.centered(self,232,name_text,accent)
	for side in [-1,1]:
		var p:=Vector2(240+side*(half+8),237)
		draw_rect(Rect2(p-Vector2(2,0),Vector2(5,1)),accent)
		draw_rect(Rect2(p-Vector2(0,2),Vector2(1,5)),accent)
	PixelFont.centered(self,243,line[1],Hud.CREAM,2)
	var w:=maxi(15,PixelFont.width(shortcut)+8)
	var tip:="Pular / Toque"
	var x:=470-w-PixelFont.width(tip)-12
	Moldura.panel(self,Rect2(x,6,473-x,22),Moldura.NIGHT,Hud.GOLD)
	Moldura.key(self,Vector2(x+5,10),shortcut,use_pad)
	PixelFont.draw(self,Vector2(x+10+w,12),tip,Hud.CREAM)
