extends Node2D
## O último nó do CanvasLayer recebe o toque antes dos controles de jogo.
## Não pausa SceneTree. O jogo mantém o modo e o callback da conversa.
const FALAS := [
	[["ISIS", "FLOR, MINHA PELÚCIA... FICA COMIGO?"],
	 ["MARIA FLOR", "AU! (SOU A GUARDIÃ DOS SEUS SONHOS!)"]],
	[["ISIS", "QUATRO SOMBRAS NO PARQUE..."],
	 ["MARIA FLOR", "GRRR! (A MÁQUINA PRENDEU OS QUATRO!)"]],
	[["ISIS", "ESSAS FRUTAS SÃO TODAS SUAS!"],
	 ["MARIA FLOR", "AUUU! (JUNTAS SOMOS GIGANTES!)"]],
	[["ISIS", "JÁ É DIA. TCHAU, PARQUE!"],
	 ["ISIS", "FLOR, AGORA EU CUIDO DE VOCÊ."]]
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

func _ready() -> void:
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
	visible = true
	queue_redraw()

func tick(delta: float) -> void:
	time += delta
	var next := int(time * FPS)
	if skip or next >= FRAMES:
		visible = false
		sheet = null
		queue_redraw()
	elif cell != next:
		cell = next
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
	var source := Rect2(cell%8*480, floori(cell/8.0)*270, 480, 270)
	draw_texture_rect_region(sheet, Rect2(0,0,480,270), source)
	var line: Array = FALAS[shot][int(cell >= 24)]
	draw_rect(Rect2(0,229,480,41), Moldura.NIGHT)
	draw_rect(Rect2(0,229,480,1), Hud.INK)
	draw_rect(Rect2(0,229,10*(cell+1),1), Hud.GOLD)
	PixelFont.centered(self,231,line[0],Hud.GOLD)
	PixelFont.centered(self,243,line[1],Hud.CREAM,2)
	Moldura.panel(self,Rect2(367,6,106,17),Moldura.NIGHT,Hud.GOLD)
	PixelFont.draw(self,Vector2(373,9),"PULAR  J / TOQUE",Hud.CREAM)
