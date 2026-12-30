extends SceneTree
## Fotos das fases dos chefes (especial com aviso no chão), da passagem entre áreas e dos golpes do bastão de lápis.
## xvfb-run godot --rendering-driver opengl3 -s tests/foto_chefe.gd -- --pasta=/tmp/fotos

var game: Node2D
var dir := "/tmp"

func _init() -> void:
	Save.on = false          # o teste nunca mexe no jogo salvo de verdade
	_run.call_deferred()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, name])

func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pasta="):
			dir = a.trim_prefix("--pasta=")
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.bot = func() -> Dictionary: return {"dir": Vector2.ZERO}
	game._begin_play()
	var p: Player = game.player
	# Golpes do bastão.
	p.give_toy("lapis")
	game.locked = true
	game.wave = 0
	game.group = 99
	game.cam_x = 40.0
	var dummy: Enemy = game._add_enemy("bocejo", p.world_x + 46.0, p.world_z)
	dummy.cooldown = 99.0
	for mv: String in ["p1", "p2", "p3", "p4"]:
		p.start_move(Player.MOVES[mv])
		for i in int(Player.MOVES[mv]["from"]) * 3 + 4:
			await physics_frame
		await _shot("lapis_" + mv)
		for i in 50:
			dummy.hp = dummy.max_hp
			await physics_frame
	dummy.queue_free()
	game.enemies.clear()
	# O Capitão Canudo briga no topo da torre da calda: quem o fotografa é foto_cenas.gd.
	var arenas := {"manivela": 1880.0, "reflexo": 13960.0, "barao": 17060.0}
	for kind: String in arenas:
		var x: float = arenas[kind]
		game.wave = 2
		game.locked = true
		game.group = 99
		game.cam_x = x
		if kind == "barao":
			game.torre.jump_to_roof()
		p.world_x = x + 120.0
		p.world_z = 26.0
		game.flor.world_x = x + 90.0
		var e: Enemy = game._add_enemy(kind, x + 250.0, 26.0)
		e.hp = e.max_hp / 3 - 2
		e.phase = 2
		e.special_cd = 0.0
		var t := 0
		var cast_at := -1
		while t < 60 * 9:
			p.hp = p.max_hp
			p.invuln = 1.0
			game.cam_x = x
			await physics_frame
			t += 1
			if e.casting > 0.0 and cast_at < 0:
				cast_at = t
			if cast_at > 0 and t == cast_at + 62:
				break
		await _shot("chefe_" + kind)
		game.wave = 3
		game.group = 0
		game.locked = false
		for k in game.enemies.duplicate():
			k.queue_free()
		game.enemies.clear()
	# Passagem da feira para os bastidores.
	game.locked = false
	for dx: float in [-200.0, -90.0]:
		var gx: float = float(Stage.ZONES[1][0]) + dx
		for i in 40:
			game.cam_x = gx
			p.world_x = gx + 150.0
			game.flor.world_x = gx + 120.0
			await physics_frame
		await _shot("passagem%d" % int(-dx))
	print("FOTOS_OK")
	quit()
