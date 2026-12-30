extends Node2D
## Interface de toque isolada. Coordenadas do próprio viewport, inclusive com barras laterais.
const PLAY := 2
# Os discos ocupam 72% do diâmetro original. A margem sensível de cada
# botão continua independente, inclusive no espaço entre dois ícones.
const SIZE := 0.72
const BUTTONS := {
	"attack": Vector3(431,234,27), "jump": Vector3(371,239,23),
	"dodge": Vector3(392,179,21), "special": Vector3(410,129,21),
	"strong": Vector3(451,175,22), "pause": Vector3(453,73,18),
	"arsenal": Vector3(402,78,19),
	"toy_prev": Vector3(319,145,17), "toy": Vector3(333,194,23), "toy_next": Vector3(362,133,17)
}
const WHITE := Color("fffaf2")
const SHADE := Color("120e27cf")
const ACCENT := {"attack":Color("ffbc9f"), "dodge":Color("97ecff"), "special":Color("ffe08a"), "jump":Color("b5ffe7")}
var game
var fingers := {}
var origin_action := {}
var active := {}
var enabled := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
var edges := Vector4.ZERO
var stick := -1
var direction := Vector2.ZERO
var previous_mode := -1
var _last_layout: Array=[]
var _last_transform:=Transform2D.IDENTITY
var _last_step:=-1
var _glass: Node2D

# Uma leitura compartilhada da tela, sem mipmaps. Só os discos recebem
# o efeito. Ícones e contornos são desenhados por cima, sem desfoque.
func _frosted_controls() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not _glass:
		var frost := ShaderMaterial.new()
		frost.shader = preload("res://scripts/vidro_toque.gdshader")
		_glass = Node2D.new()
		_glass.show_behind_parent = true
		add_child(_glass)
		for a in ["pad"] + BUTTONS.keys():
			var disk := ColorRect.new()
			disk.name = a
			disk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			disk.material = frost
			_glass.add_child(disk)
	for disk: ColorRect in _glass.get_children():
		var a := str(disk.name)
		var pad := a=="pad"
		disk.visible = pad or _available(a)
		if not disk.visible:
			continue
		var radius := (39.0 if pad else float(BUTTONS[a].z))*SIZE
		disk.size = Vector2.ONE*radius*2
		disk.position = (_pad() if pad else _center(a))-disk.size*0.5

func _init(g) -> void:
	game = g
	process_mode = Node.PROCESS_MODE_ALWAYS
	g.set_meta("touch_ui",self)

# Alguns teclados Android também anunciam uma interface de joystick.
# Controles sem mapeamento podem se confirmar pelo primeiro botão.
var mobile := OS.has_feature("mobile")
var pads := {}
var pad_active := false

func _ready() -> void:
	if mobile:
		_refresh_pads()

func _is_pad(label: String, known: bool) -> bool:
	var name_lower := label.to_lower()
	for token in ["keyboard","teclado","mouse","virtual","gpio-keys","fingerprint","touchscreen","sensor","tv remote"]:
		if token in name_lower:
			return false
	for token in ["gamepad","game pad","joystick","controller","dualshock","dualsense","xbox","joy-con","8bitdo"]:
		if token in name_lower:
			return true
	return known

func _refresh_pads() -> void:
	var found := {}
	for id in Input.get_connected_joypads():
		var label := Input.get_joy_name(id)
		if _is_pad(label,Input.is_joy_known(id)) or pads.get(id)==label:
			found[id] = label
	_replace_pads(found)

func pad_changed(id: int, connected: bool, label: String, known: bool, button := false) -> void:
	var found := pads.duplicate()
	if not connected:
		if found.erase(id) and not found.is_empty():
			game.cancel_strong()
	elif button or _is_pad(label,known):
		found[id] = label
	_replace_pads(found)

func _replace_pads(found: Dictionary) -> void:
	pads = found
	if pad_active == (not pads.is_empty()):
		return
	pad_active = not pads.is_empty()
	_clear()
	if not pad_active:
		game.cancel_strong()
	game.using_pad = pad_active
	enabled = not pad_active
	_last_layout.clear()
	_last_step = -1
	visible = enabled and game.mode == PLAY and not get_tree().paused and not game.bosque.ending
	game.hud.queue_redraw()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN] and mobile and is_inside_tree():
		_refresh_pads.call_deferred()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_EXIT_TREE]:
		_clear()

func _clear() -> void:
	if active.has("strong") and is_instance_valid(game):
		game.cancel_strong()
	fingers.clear()
	origin_action.clear()
	stick = -1
	direction = Vector2.ZERO
	for a in active:
		Input.action_release(a)
	active.clear()
	queue_redraw()

func _safe() -> void:
	if not OS.has_feature("mobile"):
		return
	var safe := DisplayServer.get_display_safe_area()
	if not safe.has_area():
		return
	var inv := get_viewport().get_screen_transform().affine_inverse()
	var begin := inv * Vector2(safe.position)
	var end := inv * Vector2(safe.end)
	edges = Vector4(maxf(0,begin.x),maxf(0,begin.y),maxf(0,480-end.x),maxf(0,270-end.y))

func _process(_dt: float) -> void:
	if game.bosque.ending:
		if visible:_clear()
		hide()
		return
	if not enabled:
		hide()
		return
	if previous_mode != game.mode:
		if previous_mode >= 0:
			_clear()
		previous_mode = game.mode
	visible = game.mode == PLAY and not get_tree().paused
	if get_tree().paused or game.mode not in [1,2,4,5]:
		if not fingers.is_empty() or not active.is_empty():
			_clear()
		return
	# Os eventos atualizam o dedo imediatamente. Entre eventos, só o
	# inventário, o especial e o enquadramento mudam o desenho.
	var step:=Engine.get_physics_frames()
	if _last_step==step:
		return
	_last_step=step
	var transform_now:=get_viewport().get_screen_transform()
	if transform_now!=_last_transform or step%60==0:
		_last_transform=transform_now
		_safe()
	if not visible:
		return
	var p:Player=game.player
	var layout:=[p.toy,p.toy_uses,p.is_flor(),p.arsenal,p.riding,p.bag.size(),Save.data.weapons.size(),p.bag.is_empty(),p.meter>=p.METER_MAX,edges,PixelFont.smooth,transform_now]
	if layout!=_last_layout:
		_last_layout=layout
		_frosted_controls()
		if not fingers.is_empty():
			_sync()
		queue_redraw()

func _pad() -> Vector2:
	return Vector2(46+edges.x,224-edges.w)

func _center(a: String) -> Vector2:
	var b: Vector3 = BUTTONS[a]
	return Vector2(b.x-edges.z,maxf(edges.y+b.z,b.y-(maxf(0.0,edges.w-14.0) if a=="pause" else edges.w)))

func _available(a: String) -> bool:
	if a=="arsenal":
		return game.hud.gear.allowed(game) and game.hud.gear.has_other(game.player)
	if a.begins_with("toy") and game.player.is_flor() and not game.player.flor_livre:
		return false
	if a == "toy":
		return game.player.toy != "" and not (game.player.flor_livre and game.player.armed())
	if a.begins_with("toy_"):
		return not game.player.bag.is_empty()
	return true

func _hit(p: Vector2) -> String:
	if pad_active:
		return ""
	var best := INF
	var found := ""
	for a: String in BUTTONS:
		if not _available(a):
			continue
		var distance := p.distance_to(_center(a))
		if distance < float(BUTTONS[a].z)+4.0 and distance < best:
			best = distance
			found = a
	return found

func _input(event: InputEvent) -> void:
	if mobile and event is InputEventJoypadButton and event.pressed and not pads.has(event.device):
		if event.device in Input.get_connected_joypads():
			pad_changed(event.device,true,Input.get_joy_name(event.device),false,true)
	if pad_active:
		return
	if game.bosque.ending:return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		enabled = not enabled
		_clear()
		visible = enabled and game.mode == PLAY and not get_tree().paused
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	if get_tree().paused or game.mode not in [1,2,4,5]:
		return
	enabled = true
	if event is InputEventScreenTouch and event.pressed:
		game.using_pad = false
	if event is InputEventScreenTouch and event.pressed:
		_safe()
	if event is InputEventScreenTouch and game.mode==PLAY and _hit(event.position)=="" and game.duo.input(game,event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.canceled or not event.pressed:
			if event.canceled and fingers.has(event.index) and _hit(fingers[event.index]) == "strong":
				game.cancel_strong()
			fingers.erase(event.index)
			origin_action.erase(event.index)
		elif game.mode==PLAY and _hit(event.position)=="arsenal":
			game.hud.gear.swap(game.hud,1)
			get_viewport().set_input_as_handled()
			return
		elif game.mode == PLAY and _hit(event.position) == "pause":
			_clear()
			get_tree().paused = true
			game.hud.open_menu()
			get_viewport().set_input_as_handled()
			return
		else:
			fingers[event.index] = event.position
			origin_action[event.index] = _hit(event.position) if game.mode == PLAY else ""
			if stick == -1 and game.mode == PLAY and event.position.distance_to(_pad()) <= 51:
				stick = event.index
	elif fingers.has(event.index):
		fingers[event.index] = event.position
	_sync()
	get_viewport().set_input_as_handled()

func _sync() -> void:
	var next := {}
	if not fingers.has(stick):
		stick = -1
	direction = Vector2.ZERO
	for id: int in fingers:
		var p: Vector2 = fingers[id]
		if game.mode != PLAY:
			next["attack"] = true
			continue
		var delta := p - _pad()
		if id == stick:
			direction = delta.limit_length(27)
			if absf(delta.x) > 8:
				next["move_right" if delta.x > 0 else "move_left"] = true
			if absf(delta.y) > 8:
				next["move_down" if delta.y > 0 else "move_up"] = true
			if delta.length() > 29:
				next["run"] = true
		else:
			# Entrar na mochila por arraste nunca gasta um item. Uma troca também
			# não pode usar o novo item antes que o dedo seja levantado.
			var first: String = origin_action.get(id,"")
			if first.is_empty():
				continue
			var action := _hit(p)
			if first.begins_with("toy"):
				if _available(first):
					next[first] = true
			elif action != "" and action not in ["pause","arsenal"] and not action.begins_with("toy"):
				next[action] = true
	for a in active:
		if not next.has(a):
			Input.action_release(a)
	for a in next:
		if not active.has(a):
			Input.action_press(a)
	active = next
	queue_redraw()

func _ring(p: Vector2, r: float, color: Color, width: float) -> void:
	draw_arc(p,r,0,TAU,64,color,width,true)

static func _stroke(canvas: CanvasItem, coords: Array, ink: Color, width: float) -> void:
	var line := PackedVector2Array()
	for i in range(0,coords.size(),2):
		line.append(Vector2(coords[i],coords[i+1]))
	canvas.draw_polyline(line,ink,width,true)
	for p in line:
		canvas.draw_circle(p,width*0.5,ink,true,-1,true)

static func icon(canvas: CanvasItem, action: String, ink: Color, w: float) -> void:
	match action:
		"attack":
			_stroke(canvas,[-6,3,5,-8,10,-9,9,-4,-2,7],ink,w)
			_stroke(canvas,[-8,0,1,9],ink,w+0.5)
			_stroke(canvas,[-4,5,-9,10],ink,w+0.7)
			_stroke(canvas,[-1,2,5,-4],ink,0.95)
		"jump":
			_stroke(canvas,[-8,-1,0,-9,8,-1],ink,w+0.7)
			_stroke(canvas,[0,-7,0,5],ink,w+0.7)
			_stroke(canvas,[-6,9,6,9],ink,w)
		"dodge":
			_stroke(canvas,[0,-10,9,-6,8,2,5,7,0,10,-5,7,-8,2,-9,-6,0,-10],ink,w)
			_stroke(canvas,[0,-5,0,5],ink,w)
		"special":
			_stroke(canvas,[0,-11,3,-3,10,-2,4,2,6,10,0,6,-6,10,-4,2,-10,-2,-3,-3,0,-11],ink,w)
			_stroke(canvas,[8,-10,8,-6],ink,w-0.5)
			_stroke(canvas,[6,-8,10,-8],ink,w-0.5)
		"strong":
			_stroke(canvas,[-9,9,2,-2],ink,w+1.5)
			_stroke(canvas,[-5,-5,0,-10,10,0,5,5,-5,-5],ink,w+0.6)
		"pause":
			for x in [-4,4]:
				_stroke(canvas,[x,-7,x,7],ink,w+2.0)
		"toy":
			_stroke(canvas,[-8,1,8,1,8,9,-8,9,-8,1],ink,w)
			_stroke(canvas,[-10,1,-10,-3,10,-3,10,1],ink,w)
			_stroke(canvas,[0,8,0,-3,-6,-6,-5,-10,0,-6,5,-10,6,-6,0,-3],ink,w)
		"toy_next","toy_prev":
			var s := 1 if action == "toy_next" else -1
			_stroke(canvas,[-3*s,-7,4*s,0,-3*s,7],ink,w+1.0)

func _button(a: String) -> void:
	var p := _center(a)
	var held := active.has(a)
	var r := float(BUTTONS[a].z)*SIZE - (0.9 if held else 0.0)
	var accent: Color = ACCENT.get(a,WHITE)
	if a == "toy":
		accent = Colecao.color(game.player.toy)
	var ready: bool = a=="special" and game.player.meter >= game.player.METER_MAX
	draw_circle(p,r,Color("21172f1e") if not held else Color(accent,0.56),true,-1,true)
	_ring(p,r,Color("100e2285" if held or ready else "100e2240"),2.1)
	_ring(p,r,accent if held or ready else Color(WHITE,0.44),1.0)
	if ACCENT.has(a) or a == "toy":
		draw_arc(p,r-2.5,-2.54,-0.60,28,accent if held or ready else Color(accent,0.6),1.25,true)
	if held or ready:
		_ring(p,r+2.2,Color(accent,0.76),1.1)
	if a=="arsenal":
		game.hud.gear.icon(self,game.hud,game.hud.gear.current(game.player),p,30)
		draw_arc(p,r+1,0.3,2.3,16,Color("ffe095"),1.5,true)
		var tip:=p+Vector2.from_angle(0.3)*(r+1)
		draw_colored_polygon(PackedVector2Array([tip+Vector2(1,-4),tip+Vector2(-4,1),tip+Vector2(2,3)]),Color("ffe095"))
		return
	if a == "toy":
		var player: Player = game.player
		draw_circle(p,r-2,Color("21193925"),true,-1,true)
		draw_set_transform(p-Vector2(0,3),0,Vector2.ONE*0.85)
		game.hud._item_icon(player.toy,Vector2.ZERO,false,self)
		draw_set_transform(Vector2.ZERO)
		var amount := str(player.toy_uses)
		var half := ceilf(PixelFont.width(amount)*0.5)
		var tag := p+Vector2(0,10)
		draw_rect(Rect2(tag-Vector2(half+4,6),Vector2(half*2+8,13)),SHADE)
		PixelFont.draw(self,tag-Vector2(half,5),amount,WHITE)
		return
	var scale_icon := clampf(r/19.5,0.65,1.1)
	draw_set_transform(p+Vector2(0,1),0,Vector2.ONE*scale_icon)
	icon(self,a,SHADE,3.8)
	draw_set_transform(p,0,Vector2.ONE*scale_icon)
	icon(self,a,accent if ready else WHITE,2.1)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if not enabled or game.mode != PLAY or get_tree().paused:
		return
	var p := _pad()
	draw_circle(p,39*SIZE,Color("21192f17"),true,-1,true)
	_ring(p,39*SIZE,Color("120e2750"),1.9)
	_ring(p,39*SIZE,Color("fff6ed63"),1.0)
	for i in 4:
		draw_set_transform(p,i*PI/2,Vector2.ONE*SIZE)
		_stroke(self,[-4,-29,0,-33,4,-29],Color("fff7eead"),1.7)
	draw_set_transform(Vector2.ZERO)
	var knob := p+direction*SIZE
	draw_circle(knob,16*SIZE,Color("f7f8ff17") if stick==-1 else Color("a4eaff8c"),true,-1,true)
	_ring(knob,16*SIZE,Color("120e2760") if stick==-1 else SHADE,1.9)
	_ring(knob,16*SIZE,Color("ffffff7a" if stick==-1 else "ffffffcd"),1.0)
	for a: String in BUTTONS:
		if _available(a):
			_button(a)
