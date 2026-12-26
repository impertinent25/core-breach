extends SceneTree
## Fotos de cada área com o evento de cenário ligado e com um capanga e um voador na tela.
## xvfb-run godot --rendering-driver opengl3 -s tests/foto_eventos.gd -- --pasta=/tmp/fotos

func _init() -> void:
	Save.on = false          # o teste nunca mexe no jogo salvo de verdade
	_run.call_deferred()

func _run() -> void:
	var dir := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pasta="):
			dir = a.trim_prefix("--pasta=")
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.bot = func() -> Dictionary: return {"dir": Vector2.ZERO}
	game._begin_play()
	# O topo da torre da calda (Capitão Canudo) tem cena própria e fica em foto_cenas.gd.
	var arenas := {0: 1880.0, 2: 13960.0, 3: 17060.0}
	for z: int in arenas:
		var x: float = arenas[z]
		game.wave = Stage.WAVES.size() - 1
		game.locked = true
		game.group = 99
		game.cam_x = x
		if z == 3:
			game.torre.jump_to_roof()
		game.player.world_x = x + 80.0
		game.flor.world_x = x + 50.0
		game.event_on[z] = true
		game._add_enemy(Stage.BOSSES[z], x + 230.0, 26.0)
		game._add_enemy("morcegoma", x + 170.0, 40.0)
		for i in 60 * 6:
			game.player.hp = game.player.max_hp
			game.cam_x = x
			await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/area%d.png" % [dir, z + 1])
		for e in game.enemies.duplicate():
			e.queue_free()
		game.enemies.clear()
	print("FOTOS_OK")
	quit()
