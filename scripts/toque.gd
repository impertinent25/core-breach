extends Node2D
var game
var fingers := {}
var active := {}
var enabled := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
const BUTTONS := {
	"jump":[436,226,"PULO"], "attack":[388,226,"J"], "strong":[434,179,"K"],
	"special":[388,179,"L"], "toy":[342,226,"I"], "dodge":[342,179,"F"],
	"toy_next":[295,226,"E"], "pause":[444,92,"II"]}
var inset := Vector2.ZERO

func _init(g) -> void:
	game = g

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear()

func _clear() -> void:
	fingers.clear()
	for a in active:
		Input.action_release(a)
	active.clear()

func _process(_dt: float) -> void:
	if not enabled:
		return
	visible = game.mode in [1,2,4,5] and not get_tree().paused
	if not visible:
		if not fingers.is_empty():
			_clear()
		return
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var screen := DisplayServer.screen_get_size()
		var factor := minf(screen.x / 480.0, screen.y / 270.0)
		var border := (Vector2(screen) / factor - Vector2(480,270)) / 2.0
		inset = (Vector2(safe.position.max(screen-safe.end)) / factor - border).clamp(Vector2.ZERO,Vector2(30,18))
	queue_redraw()

func _center(a: String) -> Vector2:
	return Vector2(BUTTONS[a][0],BUTTONS[a][1]) - inset

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		enabled = not enabled
		_clear()
		visible = enabled
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	if get_tree().paused or game.mode not in [1,2,4,5]:
		return
	enabled = true
	if event is InputEventScreenTouch and not event.pressed:
		fingers.erase(event.index)
	else:
		fingers[event.index] = event.position
	_sync()
	get_viewport().set_input_as_handled()

func _sync() -> void:
	var next := {}
	for p: Vector2 in fingers.values():
		if game.mode != 2:
			next["attack"] = true
			continue
		var diff := p - Vector2(49+inset.x,219-inset.y)
		if diff.length() < 82:
			if absf(diff.x) > 10:
				next["move_right" if diff.x > 0 else "move_left"] = true
			if absf(diff.y) > 10:
				next["move_down" if diff.y > 0 else "move_up"] = true
			if diff.length() > 34:
				next["run"] = true
		for a in BUTTONS:
			if p.distance_to(_center(a)) < 23:
				if a == "pause":
					_clear()
					get_tree().paused = true
					game.hud.open_menu()
					return
				next[a] = true
	for a in active:
		if not next.has(a):
			Input.action_release(a)
	for a in next:
		if not active.has(a):
			Input.action_press(a)
	active = next

func _draw() -> void:
	if not enabled or game.mode != 2 or get_tree().paused:
		return
	var pad := Vector2(49+inset.x,219-inset.y)
	Moldura.panel(self,Rect2(pad-Vector2(33,33),Vector2(66,66)),Color("23193888"),Color("ffeac5bb"))
	var dir := Input.get_vector("move_left","move_right","move_up","move_down")
	Moldura.panel(self,Rect2((pad+dir*19).round()-Vector2(11,11),Vector2(22,22)),Color("88e7e4bc"),Hud.CREAM)
	for a in BUTTONS:
		var c := _center(a)
		Moldura.panel(self,Rect2(c-Vector2(19,19),Vector2(38,38)),Color("392145aa") if not active.has(a) else Color("9f436fcc"),Hud.GOLD if active.has(a) else Color("fff1c8af"))
		PixelFont.draw(self,c-Vector2(floorf(PixelFont.width(BUTTONS[a][2])*0.5),6),BUTTONS[a][2],Hud.CREAM)
