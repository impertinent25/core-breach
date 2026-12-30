extends SceneTree
## Torre da calda: de qualquer tampa, em qualquer profundidade e com toque curto ou longo, o pulo pousa na próxima.
## godot --headless --fixed-fps 60 -s tests/test_torre.gd

var game: Node2D
var input := {"dir": Vector2.ZERO}

func _init() -> void:
	Save.on = false          # o teste nunca mexe no jogo salvo de verdade
	_run.call_deferred()

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.bot = func() -> Dictionary: return input
	game._begin_play()
	game.wave = 4
	game.trilho.over = true
	game.talked = ["lanterna", "estrela", "voo", 4]
	game.cam_x = CenaPoco.X
	game.start_shaft()
	for t in game.tasks:
		t["done"] = true
	for i in 3:
		await physics_frame
	var fails := 0
	# Peça de outra cena sem lugar marcado aparece no canto do portão, no começo da fase.
	for n in game.world.get_children():
		if n is Sprite2D and n.visible and n.position == Vector2.ZERO and not "parede" in n.texture.resource_path:
			fails += 1
			print("PERDIDA no portão: ", n.texture.resource_path)
	var lids: Array = game.poco.lids
	var p: Player = game.player
	# Uma peça maciça entre as duas (o pudim do Capitão Canudo) não pode prender a Maria Flor atrás dela.
	var pud: Dictionary = game.add_platform("pudim", CenaPoco.X + 200.0, 27.0, p.ground)
	p.world_x = pud["x"] + 90.0
	p.world_z = 38.0
	game.flor.world_x = pud["x"] - 14.0
	game.flor.world_z = 38.0
	game.flor.ground = p.ground
	game.flor.height = 0.0
	for i in 240:
		await physics_frame
	if absf(game.flor.world_x - p.world_x) > 45.0:
		fails += 1
		print("PRESA: a Maria Flor ficou atrás do pudim (x=%.0f, pudim de %.0f a %.0f)" % [game.flor.world_x, pud["x"], pud["x"] + 60.0])
	Terrain.plats.erase(pud)
	(pud["node"] as Node).queue_free()
	# Do piso até a primeira tampa, com o pulo duplo.
	if not await _first(p, lids[0]):
		fails += 1
		print("CAIU: do piso não alcança a primeira tampa com o pulo duplo")
	for k in lids.size() - 1:
		for z: float in [23.0, 38.0, 51.0]:
			for hold: int in [4, 14, 40]:
				if not await _jump(p, lids[k], lids[k + 1], z, hold):
					fails += 1
					print("CAIU: tampa %d para %d, z=%d, botão por %d quadros" % [k, k + 1, z, hold])
	# Uma cena que troca o gesto da Maria Flor no meio da mordida não pode deixá-la parada para trás.
	game.flor.state = Actor.State.ATTACK
	game.flor.play("happy")
	for i in 3:
		await physics_frame
	if game.flor.state == Actor.State.ATTACK:
		fails += 1
		print("PRESA: a Maria Flor não voltou a seguir a Isis")
	if not await _land(p):
		fails += 1
		print("PRESA: o balão chegou e o cesto não abriu")
	print("TORRE_OK" if fails == 0 else "TORRE_FALHOU %d" % fails)
	game.queue_free()
	await process_frame
	quit(mini(fails, 1))

## Um morcegoma que ninguém alcança não pode deixar a Isis presa no cesto para sempre.
func _land(p: Player) -> bool:
	game.poco.call_basket()
	var b: Dictionary = game.poco.basket
	input = {"dir": Vector2.ZERO}
	game.poco.climbing = false
	game.poco.sky_i = CenaPoco.SKY.size()
	game.poco.flying = true
	game.poco.from_x = b["x"]
	game.poco.air_t = CenaPoco.FLIGHT - 1.0
	p.plat = b
	p.ground = b["top"]
	var e: Enemy = game._add_enemy("morcegoma", game.cam_x - 60.0, 30.0)
	e.max_hp = 999
	e.hp = 999
	for f in 60 * 14:
		p.hp = p.max_hp
		await physics_frame
		if game.poco.landed:
			return game.enemies.is_empty()
	print("  k=%.2f espera=%.1f voando=%s no ar=%s modo=%d vidas=%d onda=%d conversas=%s" % [game.poco.air_t / CenaPoco.FLIGHT, game.poco.wait_t, game.poco.flying, p.gone, game.mode, game.lives, game.wave, game.talked])
	for q in game.enemies:
		print("  %s x=%.0f vida=%d morto=%s" % [q.kind, q.world_x, q.hp, q.dead])
	return false

func _jump(p: Player, a: Dictionary, b: Dictionary, z: float, hold: int) -> bool:
	for e in game.enemies:
		e.queue_free()
	game.enemies.clear()
	game.poco.level = -40.0
	p.hp = p.max_hp
	p.invuln = 9.0
	var side: float = signf(b["x"] - a["x"])
	var x := func() -> float: return a["x"] + (a["w"] - 6.0 if side > 0.0 else 6.0)
	p.world_x = x.call()
	p.world_z = minf(z, a["z"] + a["d"])
	p.plat = a
	p.ground = a["top"]
	p.height = 0.0
	p.vy = 0.0
	p.vel = Vector2.ZERO
	p.set_state(Actor.State.IDLE, "idle")
	input = {"dir": Vector2.ZERO}
	for i in 12:
		await physics_frame
	p.world_x = x.call()
	for f in 90:
		var far: float = b["x"] + b["w"] * 0.5 - p.world_x
		input = {"dir": Vector2(side if absf(far) > 8.0 else 0.0, 0.0), "jump": f == 2, "jump_held": f < hold}
		await physics_frame
		if game.mode == 1:
			game.talk_next.call()
		if p.plat != null and p.plat["top"] >= b["top"] and p.height <= 0.0:
			return true
	if OS.has_environment("DEPURA"):
		print("   parou x=%.0f z=%.0f chão=%.0f altura=%.0f %s modo=%d plat=%s alvo x=%.0f topo=%.0f on=%s cam=%.0f" % [p.world_x, p.world_z, p.ground, p.height, p.anim, game.mode, p.plat["kind"] if p.plat != null else "-", b["x"], b["top"], b["on"], game.cam_x])
	return false

func _first(p: Player, b: Dictionary) -> bool:
	game.poco.level = -40.0
	p.plat = null
	p.ground = 0.0
	p.height = 0.0
	p.vy = 0.0
	p.world_x = b["x"] - 20.0
	p.world_z = 36.0
	p.set_state(Actor.State.IDLE, "idle")
	input = {"dir": Vector2.ZERO}
	for i in 12:
		await physics_frame
	var again := -1
	for f in 120:
		if again < 0 and p.height > 20.0 and p.vy < 40.0:
			again = f
		input = {"dir": Vector2(1.0 if b["x"] + 30.0 > p.world_x else 0.0, 0.0), "jump": f == 2 or f == again, "jump_held": true}
		await physics_frame
		if game.mode == 1:
			game.talk_next.call()
		if p.plat == b and p.height <= 0.0:
			return true
	return false
