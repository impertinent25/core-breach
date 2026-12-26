extends SceneTree
var g
func _init() -> void:
	Save.on = false
	run.call_deferred()

func shot(file: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for n in 6:
		await physics_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(1920,1080,Image.INTERPOLATE_NEAREST)
	print(file, " ", img.save_png(ProjectSettings.globalize_path("res://../"+file+"_v004"+".png")))

func run() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var t: Telas = g.hud.telas
	await shot("menu")
	t.act(true,false)
	assert(t.screen == "mapa")
	await shot("inicio")
	t.act(false,false,Vector2i.RIGHT)
	t.act(true,false)
	assert(g.mode == 0)
	t.act(false,false,Vector2i.UP)
	assert(t.map_i == 8)
	t.act(false,false,Vector2i.LEFT)
	assert(t.map_i == 9)
	Save.data["places"] = 6
	t.map_i = 5
	await shot("mapa")
	Save.data["places"] = 10
	Save.data["clears"] = 1
	t.map_i = 9
	await shot("fim")
	t.act(false,true)
	t.act(false,false,Vector2i.ZERO,0,true)
	await shot("album")
	t.act(false,true)
	g.start_from(1,false)
	for i in 175:
		await physics_frame
	await shot("jogo")
	var touch = g.hud.get_parent().get_child(1)
	touch.enabled = true
	touch.fingers = {0:Vector2(92,219),1:Vector2(436,226),2:Vector2(388,226)}
	touch._sync()
	assert(Input.is_action_pressed("jump") and Input.is_action_pressed("attack") and Input.is_action_pressed("move_right"))
	await shot("toque")
	touch._clear()
	g.get_tree().paused = true
	g.hud.open_menu()
	await shot("opcoes")
	g.get_tree().paused = false
	touch._clear()
	assert(not Input.is_action_pressed("jump"))
	g.queue_free()
	await process_frame
	print("QA_MAPA_ALBUM_TOQUE_OK")
	quit()
