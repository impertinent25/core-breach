extends SceneTree
## Testes rápidos de regra: godot --headless -s tests/test_combat.gd

var failed: int = 0

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FALHA ", what)
	if not ok:
		failed += 1

func _run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	var isis: Player = game.player

	# Ordem de desenho: quem está na frente cobre quem está no fundo.
	var near: Enemy = game._add_enemy("bocejo", 100.0, 8.0)
	var far: Enemy = game._add_enemy("bocejo", 100.0, 44.0)
	near.sync_view()
	far.sync_view()
	check(near.feet_y() > far.feet_y() and near.z_index > far.z_index, "inimigo da frente e desenhado por cima")
	check(near.z_index < game.front.z_index, "primeiro plano cobre os atores")

	# Profundidade: o soco só pega quem está na mesma faixa.
	isis.world_x = 80.0
	isis.world_z = 8.0
	isis.facing = 1
	isis.start_move(Player.MOVES["jab"])
	isis.anim_t = 0.06
	game._resolve_hits()
	check(near.hp == near.max_hp - 1, "soco acerta na mesma profundidade")
	check(far.hp == far.max_hp, "soco nao acerta em outra profundidade")
	game._resolve_hits()
	check(near.hp == near.max_hp - 1, "um golpe acerta cada inimigo uma vez so")

	# Combo de três golpes com botão repetido.
	isis.set_state(Actor.State.IDLE, "idle")
	isis.combo_window = 0.0
	var seen: Array = []
	for i in 90:
		isis.tick(1.0 / 60.0, Vector2.ZERO, false, i % 6 == 0, false)
		if isis.state == Actor.State.ATTACK and not isis.anim in seen:
			seen.append(isis.anim)
	check(seen == ["jab", "kick", "slam"], "combo encadeia soco, chute e marreta: %s" % [seen])

	# O especial exige barra cheia e a esvazia.
	isis.set_state(Actor.State.IDLE, "idle")
	isis.meter = Player.METER_MAX - 1
	isis.tick(0.016, Vector2.ZERO, false, false, true)
	check(isis.anim != "spin", "especial nao sai com barra incompleta")
	isis.meter = Player.METER_MAX
	isis.tick(0.016, Vector2.ZERO, false, false, true)
	check(isis.anim == "spin" and isis.meter == 0, "especial sai e gasta a barra")

	# Item cura sem passar do máximo.
	isis.set_state(Actor.State.IDLE, "idle")
	isis.hp = isis.max_hp - 2
	game._add_item("maca", isis.world_x - 16.0, isis.world_z + 12.0)
	for i in 90:
		game._tick_items(1.0 / 60.0)
	check(isis.hp == isis.max_hp and game.items.is_empty(), "maca do amor cura ate o maximo")

	# Toda letra usada nos textos existe na fonte.
	PixelFont.width("A")
	var missing := ""
	for line in Stage.INTRO + Stage.BOSS_TALK + Stage.ENDING:
		for c in (str(line[1]) + str(line[2])).to_upper():
			if not PixelFont._pos.has(c):
				missing += c
	check(missing == "", "fonte cobre todas as falas " + missing)

	game.queue_free()
	await process_frame
	print("RESULTADO: ", "tudo certo" if failed == 0 else "%d falha(s)" % failed)
	quit(mini(failed, 1))
