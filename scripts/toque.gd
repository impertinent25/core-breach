extends Node2D
## Interface de toque isolada. Coordenadas do próprio viewport, inclusive com barras laterais.
const PLAY := 2
const BUTTONS := {
	"attack": Vector3(399,228,28), "jump": Vector3(445,184,23),
	"dodge": Vector3(350,180,22), "special": Vector3(401,139,22),
	"strong": Vector3(331,231,18), "pause": Vector3(453,94,16),
	"toy_prev": Vector3(124,238,13), "toy": Vector3(162,235,16), "toy_next": Vector3(200,238,13)
}
const WHITE := Color("fffaf2")
const SHADE := Color("120e27cf")
const ACCENT := {"attack":Color("ffbc9f"), "dodge":Color("97ecff"), "special":Color("ffe08a"), "jump":Color("b5ffe7")}
var game
var fingers := {}
var active := {}
var enabled := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
var edges := Vector4.ZERO
var stick := -1
var direction := Vector2.ZERO
var previous_mode := -1

func _init(g) -> void:
	game = g
	process_mode = Node.PROCESS_MODE_ALWAYS
	g.set_meta("touch_ui",self)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_EXIT_TREE]:
		_clear()

func _clear() -> void:
	if active.has("strong") and is_instance_valid(game):
		game.cancel_strong()
	fingers.clear()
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
	_safe()
	if not fingers.is_empty():
		_sync()
	queue_redraw()

func _pad() -> Vector2:
	return Vector2(55+edges.x,213-edges.w)

func _center(a: String) -> Vector2:
	var b: Vector3 = BUTTONS[a]
	if a.begins_with("toy"):
		# Inventário abaixo da barra de itens, independente da posição da personagem.
		b.x += 98
		b.y = 65 if a!="toy" else 62
		if game.banner_t>0 or not game.goal.is_empty():
			b.y+=42
		return Vector2(b.x, maxf(edges.y+b.z,b.y))
	return Vector2(b.x + (edges.x if a.begins_with("toy") else -edges.z), maxf(edges.y+b.z,b.y - (0.0 if a=="pause" else edges.w)))

func _available(a: String) -> bool:
	if a.begins_with("toy") and game.player.is_flor():
		return false
	if a == "toy":
		return game.player.toy != "" or (game.player.fancy() and not game.player.is_flor())
	if a.begins_with("toy_"):
		return not game.player.bag.is_empty()
	return true

func _hit(p: Vector2) -> String:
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
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		enabled = not enabled
		_clear()
		visible = enabled and game.mode == PLAY and not get_tree().paused
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	if get_tree().paused or game.mode not in [1,2,4,5]:
		return
	enabled = true
	_safe()
	if event is InputEventScreenTouch and game.mode==PLAY and _hit(event.position)=="" and game.trilhas.faro.field(game,event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.canceled or not event.pressed:
			if event.canceled and fingers.has(event.index) and _hit(fingers[event.index]) == "strong":
				game.cancel_strong()
			fingers.erase(event.index)
		elif game.mode == PLAY and _hit(event.position) == "pause":
			_clear()
			get_tree().paused = true
			game.hud.open_menu()
			get_viewport().set_input_as_handled()
			return
		else:
			fingers[event.index] = event.position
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
		if stick == -1 and delta.length() <= 51:
			stick = id
		if id == stick:
			direction = delta.limit_length(27)
			if absf(delta.x) > 8:
				next["move_right" if delta.x > 0 else "move_left"] = true
			if absf(delta.y) > 8:
				next["move_down" if delta.y > 0 else "move_up"] = true
			if delta.length() > 29:
				next["run"] = true
		else:
			var action := _hit(p)
			if action != "" and action != "pause":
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

func _stroke(coords: Array, ink: Color, width: float) -> void:
	var line := PackedVector2Array()
	for i in range(0,coords.size(),2):
		line.append(Vector2(coords[i],coords[i+1]))
	draw_polyline(line,ink,width,true)
	for p in line:
		draw_circle(p,width*0.5,ink,true,-1,true)

func _icon(action: String, ink: Color, w: float) -> void:
	match action:
		"attack":
			_stroke([-6,3,5,-8,10,-9,9,-4,-2,7],ink,w)
			_stroke([-8,0,1,9],ink,w+0.5)
			_stroke([-4,5,-9,10],ink,w+0.7)
			_stroke([-1,2,5,-4],ink,0.95)
		"jump":
			_stroke([-8,-1,0,-9,8,-1],ink,w+0.7)
			_stroke([0,-7,0,5],ink,w+0.7)
			_stroke([-6,9,6,9],ink,w)
		"dodge":
			_stroke([0,-10,9,-6,8,2,5,7,0,10,-5,7,-8,2,-9,-6,0,-10],ink,w)
			_stroke([0,-5,0,5],ink,w)
		"special":
			_stroke([0,-11,3,-3,10,-2,4,2,6,10,0,6,-6,10,-4,2,-10,-2,-3,-3,0,-11],ink,w)
			_stroke([8,-10,8,-6],ink,w-0.5)
			_stroke([6,-8,10,-8],ink,w-0.5)
		"strong":
			_stroke([-9,9,2,-2],ink,w+1.5)
			_stroke([-5,-5,0,-10,10,0,5,5,-5,-5],ink,w+0.6)
		"pause":
			for x in [-4,4]:
				_stroke([x,-7,x,7],ink,w+2.0)
		"toy":
			_stroke([-8,1,8,1,8,9,-8,9,-8,1],ink,w)
			_stroke([-10,1,-10,-3,10,-3,10,1],ink,w)
			_stroke([0,8,0,-3,-6,-6,-5,-10,0,-6,5,-10,6,-6,0,-3],ink,w)
		"toy_next","toy_prev":
			var s := 1 if action == "toy_next" else -1
			_stroke([-3*s,-7,4*s,0,-3*s,7],ink,w+1.0)

func _button(a: String) -> void:
	var p := _center(a)
	var held := active.has(a)
	var r := float(BUTTONS[a].z) - (1.5 if held else 0.0)
	var accent: Color = ACCENT.get(a,WHITE)
	var ready: bool = a=="special" and game.player.meter >= game.player.METER_MAX
	draw_circle(p,r,Color("291c395e") if not held else Color(accent,0.56),true,-1,true)
	_ring(p,r,SHADE,2.7)
	_ring(p,r,accent if held or ready else Color(WHITE,0.74),1.25)
	if ACCENT.has(a):
		draw_arc(p,r-3.0,-2.54,-0.60,28,accent,1.6,true)
	if held or ready:
		_ring(p,r+3,Color(accent,0.85),1.4)
	var scale_icon := clampf(r/21.0,0.68,1.20)
	draw_set_transform(p+Vector2(0,1),0,Vector2.ONE*scale_icon)
	_icon(a,SHADE,3.8)
	draw_set_transform(p,0,Vector2.ONE*scale_icon)
	_icon(a,accent if ready else WHITE,2.1)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if not enabled or game.mode != PLAY or get_tree().paused:
		return
	var p := _pad()
	draw_circle(p,39,Color("21192f45"),true,-1,true)
	_ring(p,39,SHADE,2.4)
	_ring(p,39,Color("fff6ed99"),1.15)
	for i in 4:
		draw_set_transform(p,i*PI/2)
		_stroke([-4,-29,0,-33,4,-29],Color("fff7eead"),1.7)
	draw_set_transform(Vector2.ZERO)
	var knob := p+direction
	draw_circle(knob,16,Color("f7f8ff43") if stick==-1 else Color("a4eaff8c"),true,-1,true)
	_ring(knob,16,SHADE,2.6)
	_ring(knob,16,Color("ffffffcd"),1.3)
	for a: String in BUTTONS:
		if _available(a):
			_button(a)
