extends SceneTree
## Fotos dos pontos principais da fase, sem jogar: portão, feira, trocas de cenário, trilho, torre e balão.
## xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_cenas.gd -- --pasta=/tmp/fotos

var game: Node2D
var dir := "/tmp"

func _init() -> void:
	Save.on = false          # o teste nunca mexe no jogo salvo de verdade
	_run.call_deferred()

func _shot(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, nome])

func _wait(n: int) -> void:
	for i in n:
		game.player.hp = game.player.max_hp
		await physics_frame

func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pasta="):
			dir = a.trim_prefix("--pasta=")
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.bot = func() -> Dictionary: return {"dir": Vector2.ZERO}
	game._begin_play()
	game.wave = 99
	game.talked = ["lanterna", "estrela", "voo"]
	for t in game.tasks:
		t["done"] = true
	for x: float in [] if "--so-novas" in OS.get_cmdline_user_args() else [0.0, 420.0, 640.0, 860.0, 1190.0, 1450.0, 1700.0, 2050.0, 2240.0, 2500.0]:
		game.cam_x = x
		game.player.world_x = x + 110.0
		game.flor.world_x = x + 80.0
		await _wait(20)
		await _shot("a%05d" % int(x))
	# Trilho: monta e fotografa a cada dois segundos.
	game.wave = 4
	game.cam_x = Stage.RIDE_X - 170.0
	game.player.world_x = Stage.RIDE_X
	game.player.world_z = 26.0
	game.player.height = 0.0
	game.player.ground = 0.0
	var i := 0
	while not game.trilho.over and i < 30:
		await _wait(120)
		await _shot("b%02d" % i)
		i += 1
	# Torre: sobe de tampa em tampa.
	for k in game.poco.lids.size():
		var l: Dictionary = game.poco.lids[k]
		if k == game.poco.lids.size() - 1:
			for t in game.tasks:
				t["done"] = true
			await _wait(3)
		game.player.world_x = l["x"] + 30.0
		game.player.world_z = 34.0
		game.player.ground = l["top"]
		game.player.height = 0.0
		game.player.set_state(Actor.State.IDLE, "idle")
		await _wait(45)
		if k % 2 == 0:
			await _shot("c%02d" % k)
	game.player.world_x = CenaPoco.X + 260.0
	game.player.ground = Stage.SHAFT_TOP
	await _wait(60)
	await _shot("d0")
	for m in 40:
		if game.mode == 1:
			game.talk_next.call()
		await _wait(5)
	await _shot("d1")
	game.poco.tide()
	await _wait(150)
	await _shot("d2")
	for e in game.enemies:
		e.queue_free()
	game.enemies.clear()
	game.group = 9
	await _wait(200)
	game.player.world_x = CenaPoco.X + 430.0
	await _wait(60)
	await _shot("e0")
	game.player.world_x = game.poco.basket["x"] + 90.0
	for m in 21:
		await _wait(120)
		await _shot("f%02d" % m)
		for e in game.enemies:
			e.queue_free()
		game.enemies.clear()
	print("FOTOS_OK")
	quit()
