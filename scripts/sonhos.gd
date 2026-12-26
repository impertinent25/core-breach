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

const FPS := 30
const FRAMES := 6*FPS
const REPLY := FRAMES/2
const PAGE := 64
const ATLAS := "res://assets/sonhos/v024/filme_%d_%d.png"
# Câmera fixa: dois planos estáveis por fala, usando a mesma atuação.
const STILLS := [[18,69,111,155],[27,79,114,160],[16,63,108,156],[14,66,106,158]]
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
var cast:=preload("res://scripts/elenco.gd").new()
var iris:=Polygon2D.new()
var rim:=PackedVector2Array()

func _ready() -> void:
	film.centered=false
	film.hframes=8
	film.material=ShaderMaterial.new()
	film.material.shader=preload("res://scripts/filme_palco.gdshader")
	iris.show_behind_parent=true
	add_child(iris)
	iris.add_child(film)
	iris.add_child(cast)
	visible=false
	texture_filter=TEXTURE_FILTER_NEAREST
	visibility_changed.connect(_release_hidden)

func _release_hidden()->void:
	if not visible:
		cast.clear()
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
	for i in 3:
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
	# Três páginas somente da cena atual. O segundo plano antecipa as leituras.
	pages.clear()
	for i in 3:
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
	if pages.size()==3 and cast.prepare() and cast.shots[id].size()==FRAMES:
		film.vframes=8
		return true
	pages.clear()
	return false

func _aperture()->void:
	rim.clear()
	var phase:=minf(time,6.0-time)
	if Settings.still_camera or phase>=0.38:
		iris.clip_children=CanvasItem.CLIP_CHILDREN_DISABLED
		iris.polygon=PackedVector2Array()
		return
	var radius:=lerpf(8,540,smoothstep(0.0,0.38,phase))
	for i in 10:
		var a:=-PI*0.5+i*TAU/10.0
		rim.append(Vector2(240,135)+Vector2.from_angle(a)*radius*(1.0 if i%2==0 else 0.54))
	iris.polygon=rim
	iris.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
	rim.append(rim[0])

func _paint()->void:
	var frame:int=STILLS[shot][cell/(FRAMES/4)] if Settings.still_camera else cell
	cast.display(shot,frame)
	var focus:=Vector2(240,122)
	var strength:float=[0.16,0.12,0.14,0.26][shot]
	if shot==1:
		# Acompanhar o despertar da máquina e depois abrir para os quatro.
		var wake:=smoothstep(60.0,112.0,float(frame))
		focus.y=lerpf(150.0,100.0,wake)
		strength+=0.10*sin(PI*wake)
	film.material.set_shader_parameter("focus",focus)
	film.material.set_shader_parameter("strength",strength)
	_aperture()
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
	# 60 Hz / 30 fps = dois passos iguais, inclusive nas fronteiras exatas.
	var next := floori(time*FPS+0.000001)
	if skip or next>=FRAMES:
		hide()
	elif cell!=next:
		cell=next
		_paint()
		queue_redraw()
	elif not Settings.still_camera:
		cast.between(shot,cell,clampf(time*FPS-cell,0.0,1.0))
		if not rim.is_empty():
			_aperture()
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
	if not rim.is_empty():
		draw_polyline(rim,Hud.INK,8.0)
		draw_polyline(rim,Hud.PINK,6.0)
		draw_polyline(rim,Hud.GOLD,3.0)
		draw_polyline(rim,Hud.CREAM,1.0)
		if time<0.22 or time>5.78:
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
	if shortcut.is_empty():
		var skip_text:="Toque para pular"
		Moldura.panel(self,Rect2(7,6,PixelFont.width(skip_text)+25,22),Moldura.NIGHT,Hud.GOLD)
		Moldura.sign(self,"seta",Vector2(17,17))
		PixelFont.draw(self,Vector2(27,12),skip_text,Hud.CREAM)
		return
	var w:=maxi(15,PixelFont.width(shortcut)+8)
	var tip:="Pular / Toque"
	Moldura.panel(self,Rect2(7,6,w+PixelFont.width(tip)+15,22),Moldura.NIGHT,Hud.GOLD)
	Moldura.key(self,Vector2(12,10),shortcut,use_pad)
	PixelFont.draw(self,Vector2(17+w,12),tip,Hud.CREAM)
