extends SceneTree
var g
var touch
func _init() -> void:
	Save.on = false
	run.call_deferred()
func finger(id: int, p: Vector2, press: bool = true, cancel: bool = false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = p
	e.pressed = press
	e.canceled = cancel
	touch._input(e)
func drag(id: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = id
	e.position = p
	touch._input(e)
func run() -> void:
	Save.data = Save.blank()
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.start_from(1,false)
	touch = g.get_meta("touch_ui")
	touch.enabled = true
	for i in 125:
		await physics_frame
	print("modo=",g.mode)
	assert(g.mode==2)
	assert(not touch._available("toy"))
	assert(not touch._available("arsenal"))
	Save.data.weapons.append("patas")
	assert(touch._available("arsenal"))
	g.player.give_toy("pato")
	g.player.meter = 10
	var item: Vector2 = touch._center("toy")
	# Um toque mantido usa uma única carga, mesmo caminhando.
	await process_frame
	await physics_frame
	await physics_frame
	if DisplayServer.get_name() != "headless":
		g.video.mobile = true
		Settings.mobile_integer = false
		for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2400,1080),Vector2i(2772,1280)]:
			root.mode = Window.MODE_WINDOWED
			root.size = size
			for lite in [false,true]:
				Settings.mobile_lite = lite
				g.video._mobile_apply()
				await process_frame
				await process_frame
				await RenderingServer.frame_post_draw
				for action in touch.BUTTONS:
					var pt: Vector2 = touch._center(action)
					var rad: float = touch.BUTTONS[action].z + 4.0
					assert(pt.x-rad>=0 and pt.x+rad<=480 and pt.y-rad>=0 and pt.y+rad<=270)
					assert(touch._hit(pt)==action)
				print("TOQUE ",root.size," lite=",lite)
				if OS.get_cmdline_user_args().has("shots"):
					root.get_texture().get_image().save_png("user://toque_%d_%d.png"%[size.x,int(lite)])
	g.player.give_toy("escudo")
	var initial: int = g.player.toy_uses
	await process_frame
	finger(1, touch._pad()+Vector2(19,0))
	finger(2, item)
	for frame in 50:
		await physics_frame
	assert(g.player.toy == "escudo" and g.player.toy_uses == initial-1)
	finger(2, item, false)
	finger(1, Vector2.ZERO, false)
	finger(1,touch._pad())
	drag(1,touch._pad()+Vector2(87,-24))
	finger(2,touch._center("attack"))
	finger(3,touch._center("jump"))
	for a in ["run","move_right","move_up","attack","jump"]:
		assert(Input.is_action_pressed(a))
	assert(touch.stick == 1)
	drag(2,touch._center("dodge"))
	assert(Input.is_action_pressed("dodge") and not Input.is_action_pressed("attack"))
	finger(1,Vector2.ZERO,false,true)
	assert(not Input.is_action_pressed("move_right") and Input.is_action_pressed("jump"))
	touch._clear()
	g.banner_t = 2.0
	assert(touch._center("toy") == item)
	finger(7, touch._pad())
	drag(7, item)
	assert(not Input.is_action_pressed("toy") and Input.is_action_pressed("run"))
	finger(8, touch._center("toy_next"))
	drag(8, item)
	assert(Input.is_action_pressed("toy_next") and not Input.is_action_pressed("toy"))
	finger(8, item, false)
	finger(9, touch._center("attack"))
	drag(9, item)
	assert(not Input.is_action_pressed("toy"))
	finger(9, item, false)
	finger(10, Vector2(240,93))
	drag(10, item)
	assert(not Input.is_action_pressed("toy"))
	finger(10, item, false)
	finger(11, item)
	assert(Input.is_action_pressed("toy") and Input.is_action_pressed("move_right"))
	drag(11, touch._center("toy_prev"))
	assert(not Input.is_action_pressed("toy_prev") and Input.is_action_pressed("toy"))
	finger(11, item, false, true)
	assert(not Input.is_action_pressed("toy"))
	touch._clear()
	for a in touch.BUTTONS:
		for b in touch.BUTTONS:
			if a != b:
				assert(touch._center(a).distance_to(touch._center(b)) >= touch.BUTTONS[a].z + touch.BUTTONS[b].z + 8)
	for a in ["toy","toy_prev","toy_next","strong","special","attack","dodge","jump"]:
		finger(0,touch._center(a))
		assert(Input.is_action_pressed(a))
		finger(0,Vector2.ZERO,false)
		assert(not Input.is_action_pressed(a))
	finger(3,touch._center("jump"))
	finger(1,touch._center("pause"))
	assert(paused and not Input.is_action_pressed("jump"))
	paused = false
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.55,true,false,true).timeout
	print("TOQUE_V025_OK")
	quit()
