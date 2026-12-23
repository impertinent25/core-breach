extends SceneTree
## Testes rápidos de regra: godot --headless -s tests/test_combat.gd

const DT := 1.0 / 60.0

var failed: int = 0
var game: Node
var isis: Player

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FALHA ", what)
	if not ok:
		failed += 1

func pad(over: Dictionary = {}) -> Dictionary:
	var p := {"dir": Vector2.ZERO, "run": false, "jump": false, "jump_held": false, "attack": false, "strong": false, "toy": false, "special": false}
	p.merge(over, true)
	return p

## Avança o jogo n quadros com a mesma entrada; "once" vale só no primeiro quadro.
func step(n: int, hold: Dictionary = {}, once: Dictionary = {}) -> void:
	for i in n:
		var p := pad(hold)
		if i == 0:
			p.merge(once, true)
		game.hitstop = 0.0
		game._tick_play(DT, p)

func reset() -> void:
	for e in game.enemies:
		e.queue_free()
	game.enemies.clear()
	isis.set_state(Actor.State.IDLE, "idle")
	isis.world_x = 80.0
	isis.world_z = 20.0
	isis.height = 0.0
	isis.vel = Vector2.ZERO
	isis.running = false
	isis.had_dir = false
	isis.tap_t = 0.0
	isis.facing = 1
	isis.buf = ""
	isis.invuln = 0.0
	isis.hp = isis.max_hp

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.mode = 2
	game.wave = 99          # sem ondas: só o que o teste colocar
	isis = game.player

	# Ordem de desenho.
	var near: Enemy = game._add_enemy("bocejo", 200.0, 8.0)
	var far: Enemy = game._add_enemy("bocejo", 200.0, 44.0)
	near.sync_view()
	far.sync_view()
	check(near.feet_y() > far.feet_y() and near.z_index > far.z_index, "inimigo da frente é desenhado por cima")

	# Movimento: arranca e freia aos poucos, mas rápido.
	reset()
	step(2, {"dir": Vector2(1, 0)})
	check(isis.vel.x > 5.0 and isis.vel.x < Player.WALK, "andar começa com aceleração")
	step(12, {"dir": Vector2(1, 0)})
	check(is_equal_approx(isis.vel.x, Player.WALK), "chega à velocidade de andar em menos de um quarto de segundo")
	check(isis.anim == "walk", "animação de andar")
	step(3)
	check(isis.vel.x > 0.0 and isis.vel.x < Player.WALK, "freia aos poucos")
	step(10)
	check(isis.vel.x == 0.0 and isis.anim == "idle", "para e volta à pose parada")
	step(20, {"dir": Vector2(0, 1)})
	check(isis.world_z > 24.0, "anda para o fundo")
	step(20, {"dir": Vector2(-0.7, -0.7)})
	check(isis.facing == -1 and isis.vel.x < 0.0 and isis.vel.y < 0.0, "anda na diagonal e vira")

	# Correr com dois toques.
	reset()
	step(3, {"dir": Vector2(1, 0)})
	step(3)
	step(30, {"dir": Vector2(1, 0)})
	check(isis.running and isis.vel.x > 110.0 and isis.anim == "run", "dois toques para o lado: corre")
	step(1, {"dir": Vector2(1, 0)}, {"attack": true})
	check(isis.anim == "dash", "golpe correndo vira carrinho")

	# Pulo: segurar vai mais alto que tocar.
	reset()
	var top := 0.0
	step(1, {}, {"jump": true})
	for i in 70:
		step(1, {"jump_held": true})
		top = maxf(top, isis.height)
	check(top > 30.0 and isis.height == 0.0, "pulo cheio sobe e pousa (%.0f)" % top)
	var low := 0.0
	step(1, {}, {"jump": true})
	for i in 70:
		step(1)
		low = maxf(low, isis.height)
	check(low < top * 0.75 and low > 6.0, "toque curto dá pulo baixo (%.0f)" % low)
	step(1, {}, {"jump": true})
	step(12, {"jump_held": true})
	step(1, {"jump_held": true}, {"attack": true})
	check(isis.anim == "airkick", "chute no ar")
	step(60)
	step(1, {}, {"jump": true})
	step(14, {"jump_held": true})
	step(1, {"jump_held": true}, {"strong": true})
	check(isis.anim == "pound", "forte no ar: mergulho")
	step(40)
	check(isis.height == 0.0, "mergulho termina no chão")
	step(40)

	# Combo médio: quatro apertos seguidos encadeiam quatro golpes.
	reset()
	var dummy: Enemy = game._add_enemy("algodao", 108.0, 20.0)
	dummy.cooldown = 99.0
	var chain: Array = []
	for i in 80:
		step(1, {}, {"attack": i % 6 == 0})
		dummy.cooldown = 99.0
		dummy.world_x = isis.world_x + 26.0
		dummy.height = 0.0
		if isis.state == Actor.State.ATTACK and (chain.is_empty() or chain[-1] != isis.anim):
			chain.append(isis.anim)
	check(chain.slice(0, 4) == ["m1", "m2", "m3", "m4"], "combo médio: " + " ".join(chain))
	check(dummy.hp < dummy.max_hp, "o combo machuca")

	# Médio emendado no forte, e botão apertado cedo fica guardado.
	reset()
	game.enemies.erase(dummy)
	dummy.queue_free()
	step(1, {}, {"attack": true})
	step(1, {}, {"strong": true})
	step(20)
	check(isis.anim == "s2", "médio + forte: gancho para o alto (botão guardado)")
	step(60)
	check(isis.state == Actor.State.IDLE, "volta ao controle depois do golpe")

	# Profundidade: o golpe só pega quem está na mesma faixa.
	reset()
	near = game._add_enemy("bocejo", 104.0, 20.0)
	far = game._add_enemy("bocejo", 104.0, 46.0)
	near.cooldown = 99.0
	far.cooldown = 99.0
	step(1, {}, {"attack": true})
	step(5)
	check(near.hp == near.max_hp - 1, "soco acerta na mesma profundidade")
	check(far.hp == far.max_hp, "soco não acerta em outra profundidade")

	# Energia das frutas e especial.
	reset()
	isis.meter = Player.METER_MAX - 1
	step(1, {}, {"special": true})
	check(isis.anim != "special", "sem dez frutas não sai o especial")
	game._add_item("fruta", isis.world_x + 20.0, isis.world_z, 0.0)
	step(60)
	check(isis.meter == Player.METER_MAX, "a fruta vem até a Isis e enche a energia")
	near = game._add_enemy("bocejo", 120.0, 20.0)
	step(1, {}, {"special": true})
	check(isis.anim == "special" and isis.meter == 0, "com dez frutas sai o especial")
	step(120)
	check(near.dead, "o especial derrota o zumbi comum")

	# Vacina Maluca.
	reset()
	isis.give_toy("vacina")
	var sick: Enemy = game._add_enemy("bocejo", 118.0, 20.0)
	sick.cooldown = 99.0
	step(1, {}, {"toy": true})
	check(isis.anim == "inject" and isis.toy_uses == 2, "usa uma dose da vacina")
	step(30)
	check(sick.dead and sick.death in Enemy.DOSES and sick.bandage, "vacina cura com efeito sorteado: " + sick.death)
	var before: int = game.rescued
	step(400)
	check(game.rescued == before + 1 or sick.death in ["balloon", "shrink"], "depois da cena o visitante volta ao normal ou vai embora")

	# Bolhas prendem o zumbi no ar.
	reset()
	isis.give_toy("bolhas")
	var big: Enemy = game._add_enemy("algodao", 150.0, 20.0)
	big.cooldown = 99.0
	step(1, {}, {"toy": true})
	step(60)
	check(big.state == Actor.State.BUBBLE and big.height > 10.0, "bolha prende e levanta o zumbi")

	# A Isis cai depois de três golpes seguidos e levanta sem poder ser atingida.
	reset()
	for i in 3:
		isis.invuln = 0.0
		isis.take_hit(200.0, 1, 60.0, 0.0)
	check(isis.state == Actor.State.FLY, "três golpes seguidos derrubam a Isis")
	step(100)
	check(isis.state in [Actor.State.IDLE, Actor.State.WALK] and isis.invuln > 0.0, "levanta protegida")

	print("TESTES_OK" if failed == 0 else "TESTES_FALHARAM: %d" % failed)
	game.queue_free()
	await process_frame
	quit(1 if failed > 0 else 0)
