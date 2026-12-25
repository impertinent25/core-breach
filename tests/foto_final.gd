extends SceneTree
## Fotos da cena final: xvfb-run godot --rendering-driver opengl3 -s tests/foto_final.gd -- --pasta=/tmp/fotos

func _init() -> void:
	Save.on = false          # o teste nunca mexe no jogo salvo de verdade
	_run.call_deferred()

func _run() -> void:
	var dir := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pasta="):
			dir = a.trim_prefix("--pasta=")
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.bot = func() -> Dictionary: return {"dir": Vector2.ZERO}
	game._begin_play()
	game._finish_stage()
	for t: float in [0.6, 2.6, 6.0, 9.6]:
		while game.mode_t < t:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/final_%02d.png" % [dir, int(t * 10.0)])
	print("FOTOS_OK")
	quit()
