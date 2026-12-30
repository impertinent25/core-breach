extends SceneTree
var g
var touch
var base := ""
var prefix := ""
func _init() -> void:
	Save.on = false
	run.call_deferred()

func push(i: int, p: Vector2, down := true) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = i
	ev.position = p
	ev.pressed = down
	root.push_input(ev,true)

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(1920,1080,Image.INTERPOLATE_NEAREST)
	var file := base+prefix+"_"+name+".png"
	assert(not FileAccess.file_exists(file))
	print(name, " ", image.save_png(file))

func run() -> void:
	prefix = OS.get_cmdline_user_args()[0]
	seed(11)
	base = ProjectSettings.globalize_path("res://../provas_v002/")
	Save.data = Save.blank()
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	g.start_from(1,false)
	touch = g.hud.get_parent().get_child(1)
	touch.enabled = true
	for frame in 180:
		await physics_frame
	await shot("toque")
	g.player.meter = Player.METER_MAX
	for i in 360:
		await physics_frame
		match i:
			12: push(0,touch._pad()+Vector2(22,0))
			28,48: push(1,touch._center("jump"))
			41,63: push(1,Vector2.ZERO,false)
			70: push(1,touch._center("attack"))
			83: push(1,Vector2.ZERO,false)
			94: push(0,Vector2.ZERO,false)
			117: push(1,touch._center("dodge"))
			130: push(1,Vector2.ZERO,false)
			162: push(1,touch._center("strong"))
			173: push(1,Vector2.ZERO,false)
			200: push(1,touch._center("special"))
			216: push(1,Vector2.ZERO,false)
			285: push(1,touch._center("attack"))
			298: push(1,Vector2.ZERO,false)
		if i%2 == 0:
			await RenderingServer.frame_post_draw
			var path := base+"frames/"+prefix+"_%03d.png"%(i/2)
			assert(not FileAccess.file_exists(path))
			root.get_texture().get_image().save_png(path)
		if i%10 == 0:
			print(i," ",g.mode," ",g.player.anim," ",touch.active.keys())
	touch._clear()
	paused = true
	g.hud.open_menu()
	g.hud.menu_i = 8
	g.hud._menu_ok()
	await process_frame
	await shot("salvar")
	paused = false
	print("DEMO_OK")
	quit()
