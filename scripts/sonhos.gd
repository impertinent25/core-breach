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

const FPS := 20
const FRAMES := 6*FPS
const REPLY := FRAMES/2
const PAGE := 64
const ATLAS := "res://assets/sonhos/filme_%d_%d.png"
# Câmera fixa: dois planos estáveis por fala, usando a mesma atuação.
const STILLS := [[12,46,74,103],[18,53,76,107],[11,42,72,104],[9,44,71,105]]
var seen := 0
var shot := -1
var time := 0.0
var skip := false
var cell := 0
var sheet: Texture2D
var pages: Array[Texture2D] = []
var shortcut: String = "J"
var use_pad := false
var film := Sprite2D.new()

func _ready() -> void:
	film.centered=false
	film.hframes=8
	film.show_behind_parent=true
	add_child(film)
	visible=false
	texture_filter=TEXTURE_FILTER_NEAREST
	visibility_changed.connect(_release_hidden)

func _release_hidden()->void:
	if not visible:
		film.texture=null
		sheet=null
		pages.clear()

# Pede só o filme seguinte antes do gatilho. O áudio e as marcas de
# progresso continuam sendo responsabilidade de show_once e Game._film.
var queued := -1
var waiting: Array[String] = []

func warm(id:int) -> void:
	if visible or (seen & (1 << id)) or id == queued:
		return
	discard()
	queued=id
	for i in 2:
		var path:=ATLAS%[id,i]
		if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path,"Texture2D")==OK:
			waiting.append(path)

func discard() -> void:
	for path in waiting:
		ResourceLoader.load_threaded_get(path)
	waiting.clear()
	queued=-1

func _exit_tree() -> void:
	discard()

func _prepare(id:int)->bool:
	if queued!=id:
		discard()
	# Carregar as duas metades antes de iniciar o relógio evita ler arquivos
	# na virada de página. No máximo 2 x 3840 x 2160 x RGBA8 durante o filme.
	pages.clear()
	for i in 2:
		var path:=ATLAS%[id,i]
		if not ResourceLoader.exists(path):
			break
		var tex:Texture2D
		if path in waiting:
			waiting.erase(path)
			tex=ResourceLoader.load_threaded_get(path) as Texture2D
		else:
			tex=load(path) as Texture2D
		if not tex or tex.get_size()!=Vector2(3840,2160):
			break
		pages.append(tex)
	discard()
	if pages.size()==2:
		film.vframes=8
		return true
	# Pacote incompleto ainda pode mostrar a cena anterior inteira.
	pages.clear()
	var previous:="res://assets/sonhos/sonho_%d.png"%id
	if ResourceLoader.exists(previous):
		var legacy:=load(previous) as Texture2D
		if legacy and legacy.get_size()==Vector2(3840,1620):
			pages.append(legacy)
			film.vframes=6
			return true
	return false

func _paint()->void:
	var frame:int=STILLS[shot][cell/(FRAMES/4)] if Settings.still_camera else cell
	if pages.size()==1:
		frame=frame*48/FRAMES
	var tile:=pages[frame/PAGE]
	if tile!=sheet:
		sheet=tile
		film.texture=sheet
	film.frame=frame%PAGE

func show_once(id: int) -> void:
	if visible or id<0 or id>=FALAS.size() or (seen & (1 << id)):
		return
	if not _prepare(id):
		return
	seen |= 1 << id
	time = 0.0
	shot = id
	skip = false
	cell = 0
	_paint()
	visible = true
	queue_redraw()

func tick(delta: float) -> void:
	if not visible:
		return
	time += delta
	# 60 Hz / 20 fps = três passos iguais, inclusive nas fronteiras exatas.
	var next := floori(time*FPS+0.000001)
	if skip or next>=FRAMES:
		hide()
	elif cell!=next:
		cell=next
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
	var line: Array = FALAS[shot][int(cell >= REPLY)]
	const BAND:=240
	draw_rect(Rect2(0,BAND,480,270-BAND),Moldura.NIGHT)
	draw_rect(Rect2(0,BAND,480,1),Hud.INK)
	draw_rect(Rect2(0,BAND,roundi(480.0*(cell+1)/FRAMES),1),Hud.GOLD)
	var name_text:="Maria Flor" if line[0]=="MARIA FLOR" else "Isis"
	var accent:=Hud.TEAL if line[0]=="MARIA FLOR" else Hud.GOLD
	# Mesmo eixo nas oito falas. O nome não cobre a ação e a caixa
	# permanece fora da base dos planos fechados da dupla.
	var left:=floori((480-76-PixelFont.width(line[1],2))*0.5)
	PixelFont.draw(self,Vector2(left+30-floori(PixelFont.width(name_text)/2.0),250),name_text,accent)
	draw_rect(Rect2(left+64,248,1,15),accent)
	draw_rect(Rect2(left+63,254,3,3),accent)
	PixelFont.draw(self,Vector2(left+76,244),line[1],Hud.CREAM,2)
	var w:=maxi(15,PixelFont.width(shortcut)+8)
	var tip:="Pular / Toque"
	Moldura.panel(self,Rect2(7,6,w+PixelFont.width(tip)+15,22),Moldura.NIGHT,Hud.GOLD)
	Moldura.key(self,Vector2(12,10),shortcut,use_pad)
	PixelFont.draw(self,Vector2(17+w,12),tip,Hud.CREAM)
