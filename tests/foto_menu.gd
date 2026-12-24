extends SceneTree
## Fotos do menu principal e da tela de roupas, para conferir à mão.
## xvfb-run godot --rendering-driver opengl3 -s tests/foto_menu.gd -- --pasta=/tmp/fotos

func _init() -> void:
	_run.call_deferred()

func _shot(path: String) -> void:
	for i in 6:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func _run() -> void:
	var dir := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pasta="):
			dir = a.trim_prefix("--pasta=")
	var keep_outfit: Dictionary = Settings.outfit.duplicate(true)
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await _shot(dir + "/menu.png")
	game.hud.screen = "roupas"
	game.show_wardrobe(true)
	await _shot(dir + "/roupas_normal.png")
	Outfit.set_all("isis", true)
	Outfit.set_all("flor", true)
	game.dress()
	await _shot(dir + "/roupas_neon.png")
	Settings.light = 1
	Outfit.toggle("isis", 1)
	game.dress()
	game.hud.wear_i = 12
	await _shot(dir + "/roupas_mistura.png")
	game.hud.screen = "ajuda"
	game.show_wardrobe(false)
	await _shot(dir + "/ajuda.png")
	Settings.outfit = keep_outfit
	Settings.light = 0
	print("FOTOS_OK")
	quit()
