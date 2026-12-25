extends SceneTree
var g
var touch
func _init() -> void:
	Save.on = false
	run.call_deferred()
func shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var prefix := OS.get_cmdline_user_args()[0]
	print(label,":",img.save_png(ProjectSettings.globalize_path("res://../provas_v002/"+prefix+"_"+label+".png")))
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
	touch = g.hud.get_parent().get_child(1)
	touch.enabled = true
	for i in 125:
		await physics_frame
	print("modo=",g.mode)
	assert(g.mode==2)
	await shot("repouso")
	finger(1,touch._pad())
	drag(1,touch._pad()+Vector2(87,-24))
	finger(2,touch._center("attack"))
	finger(3,touch._center("jump"))
	for a in ["run","move_right","move_up","attack","jump"]:
		assert(Input.is_action_pressed(a))
	await shot("pressionado")
	drag(2,touch._center("dodge"))
	assert(Input.is_action_pressed("dodge") and not Input.is_action_pressed("attack"))
	finger(1,Vector2.ZERO,false,true)
	assert(not Input.is_action_pressed("move_right") and Input.is_action_pressed("jump"))
	touch._clear()
	g.player.give_toy("pato")
	g.player.meter = 10
	await shot("itens")
	for a in ["toy","toy_prev","toy_next","strong","special","attack","dodge","jump"]:
		finger(0,touch._center(a))
		assert(Input.is_action_pressed(a))
		finger(0,Vector2.ZERO,false)
		assert(not Input.is_action_pressed(a))
	finger(3,touch._center("jump"))
	finger(1,touch._center("pause"))
	assert(paused and not Input.is_action_pressed("jump"))
	paused = false
	print("TOQUE_OK")
	quit()
