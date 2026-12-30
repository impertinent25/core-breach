extends SceneTree
var g
var t
var base: String
func _init() -> void:
	Save.on = false
	run.call_deferred()
func shot(tag: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	assert(not FileAccess.file_exists(base+tag+".png"))
	print(tag," ",img.save_png(base+tag+".png"))
	img.resize(1920,1080,Image.INTERPOLATE_NEAREST)
	img.save_png(base+tag+"_1080.png")

func run() -> void:
	base = ProjectSettings.globalize_path("res://../provas_v002/"+OS.get_cmdline_user_args()[0]+"_")
	Save.data = Save.blank()
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	t = g.hud.telas
	await shot("menu")
	t.act(true,false)
	await shot("mapa")
	t.act(false,true)
	for i in Player.TOYS.size():
		var kind: String = Player.TOYS.keys()[i]
		Save.data.found[kind] = 1+((i*3)%21)
	Save.data.places = 8
	Save.data.scarf = 2
	t.act(false,false,Vector2i.ZERO,1)
	await shot("colecao")
	t.act(false,true)
	g.start_from(1,false)
	g.hud.get_parent().get_child(1).enabled = true
	g.player.give_toy("suco")
	g.player.give_toy("escudo")
	for i in 180:
		await physics_frame
	await shot("itens")
	paused = true
	g.hud.open_menu()
	await shot("pausa")
	g.hud.menu_i = 8
	g.hud._menu_ok()
	await shot("salvar")
	quit()
