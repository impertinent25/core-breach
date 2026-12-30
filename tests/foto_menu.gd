extends SceneTree
## Fotos do menu principal, da loja e dos pontos de salvamento, para conferir à mão.
## xvfb-run godot --rendering-driver opengl3 -s tests/foto_menu.gd -- --pasta=/tmp/fotos [--pontos] [--armas] [--paineis]
## --paineis: painéis durante a fase, pausa, opções e fim de jogo.
## --pontos: começa a partida em cada ponto do mapa. --armas: vários quadros de cada combo na loja.

var dir := "/tmp"

func _init() -> void:
	Save.on = false          # o teste nunca mexe no jogo salvo de verdade
	_run.call_deferred()

func _shot(name: String, wait: int = 6) -> void:
	for i in wait:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, name])

func _open() -> Node2D:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	return game

func _press(game: Node2D, action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	game.hud.telas.input(e)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--pasta="):
			dir = a.trim_prefix("--pasta=")
	Save.data = Save.blank()
	Save.data["wallet"] = 135
	Save.data["places"] = 7
	Save.data["best"] = 48200
	Save.data["weapons"].append("foice")
	Save.data["weapon"] = "foice"
	Save.data["outfits"].append("gata")
	if "--pontos" in args:
		await _points()
	elif "--armas" in args:
		await _combos()
	elif "--paineis" in args:
		await _panels()
	else:
		await _menus()
	print("FOTOS_OK")
	quit()

func _menus() -> void:
	var game := _open()
	var t: Telas = game.hud.telas
	await _shot("menu")
	t.main_i = 1
	Save.data["run"] = {"at": 3}
	_press(game, "attack")
	await _shot("mapa")
	_press(game, "strong")
	t.main_i = 0
	_press(game, "attack")
	await _shot("armas", 70)
	_press(game, "move_right")
	_press(game, "attack")
	await _shot("armas_comprar")
	_press(game, "strong")
	_press(game, "strong")
	t.main_i = 2
	_press(game, "attack")
	await _shot("roupas", 20)
	_press(game, "toy_next")
	_press(game, "move_right")
	_press(game, "move_right")
	await _shot("roupas_sombrias", 20)
	_press(game, "attack")
	await _shot("roupas_vestida", 20)
	_press(game, "toy_next")
	await _shot("roupas_neon", 20)
	_press(game, "strong")
	Save.data["wallet"] = 500
	t.main_i = 2
	_press(game, "attack")
	_press(game, "move_right")
	_press(game, "attack")
	await _shot("roupas_comprar", 20)
	_press(game, "attack")
	await _shot("roupas_festa", 40)
	_press(game, "strong")
	t.main_i = 3
	_press(game, "attack")
	await _shot("salvos")
	_press(game, "strong")
	t.main_i = 4
	_press(game, "attack")
	await _shot("ajuda")

## Tiras com os quadros de cada golpe, tiradas da demonstração da loja.
func _combos() -> void:
	var game := _open()
	var t: Telas = game.hud.telas
	t.main_i = 0
	_press(game, "attack")
	for k in Armas.ORDER.size():
		t.arm_i = k
		t._restart_demo()
		var n := 0
		for i in 60 * 14:
			await physics_frame
			if i % 5 == 0 and game.player.state == Actor.State.ATTACK and n < 90:
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.crop(img.get_width() * 212 / 480, img.get_height())
				img.save_png("%s/%s_%02d_%s.png" % [dir, Armas.ORDER[k], n, game.player.anim])
				n += 1

func _points() -> void:
	for i in Caminho.LIST.size():
		var game := _open()
		Save.data["places"] = Caminho.LIST.size()
		await physics_frame
		game.start_from(i, false)
		# Sem o painel por cima, para virar quadrinho do mapa.
		game.hud.visible = false
		await _shot("mapa_%d" % i, 90)
		game.hud.visible = true
		await _shot("ponto_%d_a" % i)
		await _shot("ponto_%d_b" % i, 100)
		game.queue_free()
		await process_frame

func _panels() -> void:
	var game := _open()
	await _shot("p_nada")
	paused = true
	game.hud.open_menu()
	await _shot("p_opcoes")
	paused = false
	game.start_from(3, false)
	await _shot("p_fase", 90)
	game.player.meter = Player.METER_MAX
	game.earn(30)
	await _shot("p_especial", 30)
	paused = true
	game.hud.open_menu()
	await _shot("p_pausa")
	paused = false
	game.mode = game.Mode.OVER
	await _shot("p_fim")
	game.mode = game.Mode.CLEAR
	game.mode_t = 12.0
	await _shot("p_placar")
