extends SceneTree
## Controle e volume: godot --headless -s tests/test_controle.gd [-- --foto=arquivo.png]

var failed: int = 0

func _init() -> void:
	Save.on = false          # o teste nunca mexe no jogo salvo de verdade
	call_deferred("_run")

func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FALHA ", what)
	if not ok:
		failed += 1

func press(device: int, button: int, down: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = device
	ev.button_index = button
	ev.pressed = down
	Input.parse_input_event(ev)

func _run() -> void:
	var keep := [Settings.music, Settings.sfx, Settings.pad]
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	keep = [Settings.music, Settings.sfx, Settings.pad.duplicate()]
	Settings.pad = {}
	game._setup_input()

	# Qualquer controle vale, não só o primeiro que o sistema achou.
	press(3, JOY_BUTTON_A, true)
	await process_frame
	await process_frame
	check(Input.is_action_pressed("jump"), "botão A de um controle qualquer pula")
	check(game.using_pad and game.label("attack") == "X" and game.label("toy") == "RB", "dicas mudam para os botões do controle")
	press(3, JOY_BUTTON_A, false)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	key.keycode = KEY_J
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	await process_frame
	check(not game.using_pad and game.label("attack") == "J", "dicas voltam para o teclado")
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	var stick := InputEventJoypadMotion.new()
	stick.device = 1
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 0.9
	Input.parse_input_event(stick)
	await process_frame
	await process_frame
	check(Input.get_axis("move_left", "move_right") > 0.5, "analógico anda")
	stick = stick.duplicate()
	stick.axis_value = 0.0
	Input.parse_input_event(stick)
	press(0, JOY_BUTTON_DPAD_LEFT, true)
	await process_frame
	await process_frame
	check(Input.get_axis("move_left", "move_right") < -0.5, "direcional anda")
	press(0, JOY_BUTTON_DPAD_LEFT, false)

	# LB: um toque esquiva, segurar corre.
	press(0, JOY_BUTTON_LEFT_SHOULDER, true)
	await process_frame
	await process_frame
	check(Input.is_action_pressed("dodge") and Input.is_action_pressed("run"), "LB esquiva e, segurado, corre")
	press(0, JOY_BUTTON_LEFT_SHOULDER, false)
	await process_frame
	await process_frame
	check(not Input.is_action_pressed("run"), "soltar o LB para de correr")
	check(game.player.can_dodge(), "parada no chão dá para esquivar")
	game.player.start_dodge(Vector2.RIGHT)
	check(game.player.dodge_t > 0.0 and game.player.invuln > 0.0 and not game.player.can_dodge(), "a esquiva protege e tem descanso")

	# Botões trocados pelo jogador.
	Settings.pad = {"attack": 5}
	game._setup_input()
	press(0, 5, true)
	await process_frame
	await process_frame
	check(Input.is_action_pressed("attack") and game.label("attack") == "BOTÃO 5", "botão trocado funciona e aparece na dica")
	press(0, 5, false)
	Settings.pad = {}
	game._setup_input()

	# Pausa pelo controle abre o menu, e o volume muda e fica guardado.
	game.mode = 2
	press(0, JOY_BUTTON_START, true)
	await process_frame
	await process_frame
	press(0, JOY_BUTTON_START, false)
	check(paused, "Start pausa")
	Settings.music = 4
	press(0, JOY_BUTTON_DPAD_DOWN, true)
	await process_frame
	press(0, JOY_BUTTON_DPAD_DOWN, false)
	press(0, JOY_BUTTON_DPAD_RIGHT, true)
	await process_frame
	await process_frame
	press(0, JOY_BUTTON_DPAD_RIGHT, false)
	check(Settings.music == 5, "direcional muda o volume da música no menu")
	check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica")), Settings.db(5)+game.audio.dynamic_db+game.audio.MUSIC_UNDER_VOICE*game.audio.speech_mix), "o canal da música acompanha")
	check(Settings.db(0) < -60.0 and Settings.db(4) < Settings.db(10) and Settings.db(10) == 0.0, "escala de volume cresce até o máximo")
	check(AudioServer.get_bus_effect_count(0) > 0, "limitador no canal final")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--foto="):
			await process_frame
			await process_frame
			root.get_texture().get_image().save_png(a.trim_prefix("--foto="))
	press(0, JOY_BUTTON_START, true)
	await process_frame
	await process_frame
	press(0, JOY_BUTTON_START, false)
	check(not paused, "Start volta ao jogo")
	Settings.music = 9
	Settings.save()
	Settings.music = 1
	Settings.load_all()
	check(Settings.music == 9, "volume salvo e lido de novo")

	Settings.music = keep[0]
	Settings.sfx = keep[1]
	Settings.pad = keep[2]
	Settings.save()
	print("TESTES_OK" if failed == 0 else "TESTES_FALHARAM: %d" % failed)
	game.queue_free()
	await process_frame
	quit(1 if failed > 0 else 0)
