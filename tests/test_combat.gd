extends SceneTree
## Testes rápidos de regra: godot --headless -s tests/test_combat.gd

const DT := 1.0 / 60.0

var failed: int = 0
var game: Node
var isis: Player

func _init() -> void:
	Save.on = false          # o teste nunca mexe no jogo salvo de verdade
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
	isis.force_route = 0          # caminho fixo: o sorteio é conferido mais abaixo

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

	# Pulo duplo: um impulso a mais no ar, só uma vez, e vale de novo depois de pisar.
	var twice := 0.0
	step(1, {}, {"jump": true})
	step(16, {"jump_held": true})
	step(1, {"jump_held": true}, {"jump": true})
	check(isis.air_jumped and isis.vy > 150.0, "pular de novo no ar dá o pulo duplo")
	for i in 16:
		step(1, {"jump_held": true})
		twice = maxf(twice, isis.height)
	var third := isis.vy
	step(1, {"jump_held": true}, {"jump": true})
	check(isis.vy <= third, "não existe terceiro pulo")
	for i in 90:
		step(1, {"jump_held": true})
		twice = maxf(twice, isis.height)
	check(twice > top * 1.4, "o pulo duplo vai mais alto (%.0f contra %.0f)" % [twice, top])
	step(20)
	check(isis.height == 0.0 and not isis.air_jumped, "pisou: o pulo duplo volta")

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
	step(9)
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

	# Mochila: brinquedos acumulam e trocam pelos gatilhos.
	reset()
	isis.bag.clear()
	isis._sync_toy()
	isis.give_toy("bolhas")
	isis.give_toy("lapis")
	isis.give_toy("agua")
	check(isis.bag.size() == 3 and isis.toy == "agua", "a mochila guarda os três brinquedos")
	step(1, {}, {"toy_prev": true})
	check(isis.toy == "lapis", "o gatilho esquerdo volta para o brinquedo anterior")
	step(1, {}, {"toy_next": true})
	step(1, {}, {"toy_next": true})
	check(isis.toy == "", "a volta da mochila passa pelas mãos livres")
	step(1, {}, {"toy_next": true})
	check(isis.toy == "bolhas", "o gatilho direito dá a volta na mochila")
	isis.give_toy("bolhas")
	check(isis.bag.size() == 3 and isis.toy_uses == 6, "brinquedo repetido soma os usos")

	# Espada de lápis: três golpes emendados no botão do brinquedo.
	reset()
	isis.sel = 1
	isis._sync_toy()
	check(isis.toy == "lapis" and isis.armed() and isis.toy_uses == 36, "lápis na mão, inteiro")
	step(45, {}, {"attack": true})
	check(isis.toy_uses == 36, "golpe no vazio não gasta a espada")
	var wood: Enemy = game._add_enemy("algodao", 122.0, 20.0)
	wood.cooldown = 99.0
	var cuts: Array[String] = []
	for i in 80:
		step(1, {}, {"toy": i % 5 == 0})
		wood.world_x = isis.world_x + 40.0
		wood.height = 0.0
		if isis.state == Actor.State.ATTACK and (cuts.is_empty() or cuts[-1] != isis.anim):
			cuts.append(isis.anim)
	check(cuts.slice(0, 3) == ["p1", "p2", "p3"], "espada de lápis: " + " ".join(cuts))
	check(wood.hp < wood.max_hp and isis.toy_uses < 36, "a espada machuca e só gasta quando acerta (%d)" % isis.toy_uses)
	step(90)
	step(1, {}, {"attack": true})
	check(isis.anim == "p1", "com a espada na mão, o golpe médio é o corte")
	step(60)
	step(1, {}, {"strong": true})
	check(isis.anim == "p3", "e o golpe forte é o golpe de cima do bastão")
	step(60)
	isis.meter = Player.METER_MAX
	# O baralho sorteia três especiais. Aqui o teste exige o Rabisco Gigante.
	isis.special_deck.assign([2, 1, 0])
	var waves0: int = game.shots.size()
	step(1, {}, {"special": true})
	step(30)
	check(isis.meter == 0 and game.shots.size() > waves0, "especial da espada solta o Rabisco Gigante")
	isis.wear("lapis", 99)
	check(isis.toy != "lapis" and isis.bag.size() == 2, "espada gasta sai da mochila")

	# Pistola de água: o tiro molha quem está na frente.
	reset()
	isis.bag.clear()
	isis.give_toy("agua")
	var dry: Enemy = game._add_enemy("bocejo", 170.0, 20.0)
	dry.cooldown = 99.0
	step(1, {}, {"toy": true})
	step(40)
	check(dry.hp < dry.max_hp and isis.toy_uses == 47, "o esguicho acerta de longe e gasta um pouco do tanque")
	var bat2: Enemy = game._add_enemy("morcegoma", isis.world_x + 60.0, isis.world_z)
	bat2.fly_t = 0.0
	bat2.cooldown = 99.0
	step(30)
	var bat_hp := bat2.hp
	step(1, {}, {"strong": true})
	for i in 40:
		step(1)
		bat2.world_x = isis.world_x + 70.0
		bat2.world_z = isis.world_z
		dry.world_z = 51.0   # quem passeia no chão não pode tomar o tiro do voador
	check(bat2.hp < bat_hp, "o tiro para cima acerta o voador")

	# Combos sorteados: dois começos seguidos nunca usam o mesmo caminho.
	reset()
	isis.bag.clear()
	isis._sync_toy()
	isis.force_route = -1
	var same := 0
	var firsts := {}
	var before_m := -1
	for i in 40:
		isis.set_state(Actor.State.IDLE, "idle")
		isis.buf = ""
		step(1, {}, {"attack": true})
		firsts[isis.anim] = true
		if isis.last_m == before_m:
			same += 1
		before_m = isis.last_m
	check(same == 0 and firsts.size() >= 4, "cada combo começa diferente do anterior: %d começos" % firsts.size())
	isis.force_route = 0

	# Zumbi que joga de longe, e zumbis mais fortes nas áreas da frente.
	reset()
	var ice: Enemy = game._add_enemy("gelado", 190.0, 20.0)
	ice.has_token = true
	ice.cooldown = 0.0
	var shots := 0
	for i in 200:
		step(1)
		shots = maxi(shots, game.enemy_shots.size())
	check(shots > 0, "o gelado joga bola de sorvete de longe")
	game.wave = 5
	var late: Enemy = game._add_enemy("bocejo", 300.0, 20.0)
	game.wave = 99
	check(late.max_hp > Enemy.TYPES["bocejo"]["hp"], "zumbi da área 6 aguenta mais que o da área 1")

	# Uivo da Lua: com a tela cheia a Maria Flor atordoa o grupo sem derrotar ninguém.
	reset()
	for sh in game.enemy_shots:
		sh["node"].queue_free()
	game.enemy_shots.clear()
	var pack: Array[Enemy] = []
	for i in 6:
		var z: Enemy = game._add_enemy("bocejo", 110.0 + i * 12.0, 8.0 + i * 7.0)
		z.cooldown = 99.0
		pack.append(z)
	game.flor.moon_cd = 0.0
	var stunned := 0
	for i in 200:
		step(1)
		isis.invuln = 1.0
		var now := 0
		for z in pack:
			if z.state == Actor.State.STUN:
				now += 1
		stunned = maxi(stunned, now)
	var fallen := 0
	for z in pack:
		if z.dead:
			fallen += 1
	check(stunned >= 4 and fallen == 0 and game.flor.moon == 0, "Uivo da Lua atordoa %d e não derrota ninguém" % stunned)

	# Voador: fica fora do alcance do soco no chão, desce de tempos em tempos e, derrubado, volta a subir.
	reset()
	var bat: Enemy = game._add_enemy("morcegoma", isis.world_x + 26.0, isis.world_z)
	bat.fly_t = 0.0
	bat.cooldown = 99.0
	step(20)
	check(bat.height > 40.0, "voador começa no alto (%.0f)" % bat.height)
	var hp0 := bat.hp
	bat.world_x = isis.world_x + 22.0
	isis.facing = 1
	step(30, {}, {"attack": true})
	check(bat.hp == hp0, "soco no chão não alcança o voador no alto")
	var lowest := 99.0
	for i in 400:
		step(1)
		isis.invuln = 1.0
		lowest = minf(lowest, bat.height)
	check(lowest < 10.0, "voador desce até o alcance (%.0f)" % lowest)
	bat.take_hit(isis.world_x, 1, 60.0, 0.0)
	step(140)
	check(not bat.dead and bat.height > 5.0, "voador derrubado levanta voo de novo")
	# Capangas: o leque do Capitão Canudo solta três esguichos; Madame Reflexo troca de lado depois do golpe.
	reset()
	var cap: Enemy = game._add_enemy("canudo", isis.world_x + 100.0, isis.world_z)
	var shots0: int = game.enemy_shots.size()
	game._on_enemy_shot(cap)
	check(game.enemy_shots.size() == shots0 + 3, "Capitão Canudo solta três esguichos")
	reset()
	var mad: Enemy = game._add_enemy("reflexo", isis.world_x + 40.0, isis.world_z)
	mad.cooldown = 0.0
	var crossed := false
	for i in 400:
		step(1)
		isis.invuln = 1.0
		isis.hp = isis.max_hp
		if mad.world_x < isis.world_x:
			crossed = true
	check(crossed, "Madame Reflexo reaparece do outro lado")
	# Chefes: aguentam vários golpes em pé, têm três fases de vida e um especial com aviso no chão.
	reset()
	var chief: Enemy = game._add_enemy("manivela", isis.world_x + 30.0, isis.world_z)
	chief.cooldown = 99.0
	var stood := 0
	while stood < 40 and chief.state != Actor.State.FLY and chief.phase == 0:
		chief.take_hit(isis.world_x, 2, 80.0, 0.0)
		stood += 1
	check(stood >= 10 and chief.state == Actor.State.FLY, "chefe aguenta em pé uns três combos antes de cair (%d golpes)" % stood)
	check(chief.poise == Enemy.POISE, "depois de cair, o chefe recupera a resistência")
	step(200)
	var before_n: int = game.enemies.size()
	chief.hp = chief.max_hp * 2 / 3 + 2
	chief.take_hit(isis.world_x, 3, 0.0, 0.0)
	check(chief.phase == 1 and chief.phase_t > 0.0, "com dois terços da vida o chefe entra na fase 2")
	check(game.enemies.size() == before_n + 2, "e chama dois ajudantes")
	var hp_mid: int = chief.hp
	chief.take_hit(isis.world_x, 5, 0.0, 0.0)
	check(chief.hp == hp_mid, "durante a troca de fase o chefe não leva dano")
	step(120)
	chief.hp = chief.max_hp / 3 + 2
	chief.take_hit(isis.world_x, 3, 0.0, 0.0)
	check(chief.phase == 2 and game.event_on[0], "com um terço da vida vem a fase 3 e a arena muda")
	step(100)
	chief.special_cd = 0.0
	chief.cooldown = 99.0
	isis.world_x = chief.world_x - 120.0
	var cast := false
	for i in 200:
		step(1)
		if chief.casting > 0.0:
			cast = true
			break
	check(cast and game.hazards.size() >= 6, "especial da Dona Manivela marca o chão com avisos (%d)" % game.hazards.size())
	isis.hp = isis.max_hp
	isis.invuln = 0.0
	var hp_iso: int = isis.hp
	var tired := false
	for i in 260:
		step(1)
		if chief.state == Actor.State.STUN:
			tired = true
	check(tired, "depois do especial o chefe cansa e abre a guarda")
	check(game.hazards.is_empty(), "os avisos somem depois de cair")
	check(isis.hp >= hp_iso - 4, "parada no meio da roda, a Isis leva no máximo a última engrenagem (%d)" % (hp_iso - isis.hp))

	var climber: Enemy = game._add_enemy("gelado", isis.world_x + 60.0, 50.0)
	climber.height = 40.0
	climber.hop = Vector2(0.0, 90.0)
	step(12)
	check(climber.world_z <= Actor.Z_MAX, "quem cai de um degrau não sai da faixa do chão (%.0f)" % climber.world_z)

	print("TESTES_OK" if failed == 0 else "TESTES_FALHARAM: %d" % failed)
	game.queue_free()
	await process_frame
	quit(1 if failed > 0 else 0)
