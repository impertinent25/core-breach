class_name CenaTrilho
extends RefCounted
## Cena 3, o trilho desgovernado: a Isis monta num cavalinho solto, o parque passa correndo, tem falha no trilho,
## caixote na via, zumbi de patins e, no fim, o carrossel inteiro rolando atrás dela.

const SPEED := 208.0
const ACCEL := 90.0
## O que aparece no caminho: [distância, tipo, z ou lista]. As distâncias contam do lugar onde ela montou.
const SCRIPT := [
	[500, "moedas", 26.0, 6, 0.0], [820, "caixote", 14.0], [820, "caixote", 30.0], [980, "moedas", 44.0, 5, 0.0],
	[1150, "zumbis", ["D", "D"]], [1750, "falha"], [1700, "moedas", 26.0, 6, 34.0], [2100, "caixote", 26.0], [2100, "caixote", 42.0], [2250, "moedas", 12.0, 5, 0.0],
	[2500, "zumbis", ["E", "D"]], [3050, "falha"], [3000, "moedas", 26.0, 6, 34.0], [3420, "caixote", 10.0], [3420, "caixote", 42.0], [3420, "moedas", 26.0, 5, 0.0],
	[3560, "maca", 26.0], [3800, "voadores", 2], [4300, "falha"], [4450, "falha"], [4260, "moedas", 26.0, 5, 34.0], [4700, "estrela", 26.0],
	[5000, "carrossel"], [5400, "caixote", 14.0], [5400, "caixote", 30.0], [5760, "falha"], [5715, "moedas", 26.0, 6, 34.0], [6080, "caixote", 30.0], [6080, "caixote", 46.0],
	[6300, "moedas", 12.0, 6, 0.0], [6560, "falha"], [6800, "caixote", 10.0], [6800, "caixote", 26.0], [7150, "falha"], [7105, "moedas", 26.0, 6, 34.0], [7450, "caixote", 26.0]]

var g: Node2D
var active: bool = false
var over: bool = false
var v: float = 0.0
var start_x: float = 0.0
var next: int = 0
var horse: Sprite2D
var horse_x: float = Stage.RIDE_X
var horse_z: float = 26.0
var blocks: Array[Dictionary] = []
var wheel: Sprite2D
var wheel_x: float = -200.0
var wheel_on: bool = false
var hint_t: float = 0.0
var dust_t: float = 0.0

func _init(game: Node2D) -> void:
	g = game
	horse = g._picture("corcel", g.world)
	horse.hframes = 6
	_place_horse(0.0)

func _place_horse(up: float) -> void:
	var y := Actor.FRONT_Y - horse_z * Actor.DEPTH
	horse.position = Sheets.snap(Vector2(horse_x - 36.0, y - up - 54.0))
	horse.z_index = int(y)

func near() -> bool:
	return not active and not over

func tick(delta: float) -> void:
	if over:
		# Cumprida a corrida, o cavalinho segue sozinho e some na frente.
		if horse != null:
			horse_x += 170.0 * delta
			horse.frame = int(g.clock * 14.0) % 6
			_place_horse(0.0)
			if horse_x > g.cam_x + 420.0:
				horse.queue_free()
				horse = null
		return
	if not active:
		horse.frame = 0 if int(g.clock * 1.5) % 4 else 3
		if g.wave == 4 and absf(g.player.world_x - horse_x) < 20.0 and absf(g.player.world_z - horse_z) < 20.0 and not g.player.dead:
			_mount()
		return
	_tick_ride(delta)

func _mount() -> void:
	active = true
	var p: Player = g.player
	p.riding = true
	p.world_x = horse_x
	p.world_z = horse_z
	p.vel = Vector2.ZERO
	p.height = 0.0
	p.buf = ""
	p.set_state(Actor.State.IDLE, "ride")
	_sync_saddle(0.0)
	start_x = g.cam_x
	g._show_banner("SETA PARA PULAR, ESCUDO PARA DESVIAR!" if g.hud.touch_hints() else "SEGURA FIRME! %s PULA, %s DESVIA" % [g.label("jump"), g.label("dodge")])
	g.audio.sfx("vai", 0.0)
	g.audio.play_music("area1_carrossel")
	g.goal = {}

## Antes do passo dos atores: o mundo anda, e quem corre junto anda com ele.
func carry(delta: float) -> void:
	if not active:
		return
	var left: float = Stage.SHAFT_CAM - g.cam_x
	var want := SPEED
	if g.cam_x > Stage.RIDE_END:
		# O trilho acaba dentro da torre: freia até parar no lugar certo.
		want = clampf(left * 0.62, 26.0, SPEED)
	v = move_toward(v, want, (ACCEL if v < want else 260.0) * delta)
	var step := minf(v * delta, left)
	g.cam_x += step
	if not g.player.gone:
		g.player.world_x += step
	for e in g.enemies:
		if not e.dead:
			e.world_x += step
	if left <= 1.0:
		_arrive()

func _tick_ride(delta: float) -> void:
	var p: Player = g.player
	var run: float = g.cam_x - start_x
	while next < SCRIPT.size() and run + Stage.VIEW_W + 60.0 >= float(SCRIPT[next][0]):
		_put(SCRIPT[next])
		next += 1
	_sync_saddle(delta)
	dust_t -= delta
	if dust_t <= 0.0 and p.height <= 0.0 and v > 60.0:
		dust_t = 0.22
		g._add_fx("fx_dust", p.world_x - 22.0, p.feet_y() - 3.0, p.z_index - 2, {"fps": 12.0, "life": 0.35, "vx": -40.0})
	for b in blocks.duplicate():
		_tick_block(b)
	_tick_wheel(delta)

func _sync_saddle(delta: float) -> void:
	var p: Player = g.player
	# O cavalinho vai embaixo dela, com a Maria Flor na garupa.
	horse_x = p.world_x
	horse_z = p.world_z
	horse.visible = not p.gone
	horse.frame = int(g.clock * (8.0 + v * 0.05)) % 6 if p.height <= 0.0 else 1
	_place_horse(p.height)
	horse.z_index = int(p.depth_y()) - 1
	p.seat = 17.0 + (1.0 if horse.frame in [1, 2] else 0.0)
	var f: Companion = g.flor
	f.world_x = p.world_x - 21.0
	f.world_z = p.world_z
	f.height = p.height
	f.ground = p.ground
	f.seat = p.seat + 9.0
	f.vy = 0.0
	f.plat = null
	f.facing = 1
	f.play("idle")
	f.anim_t += delta

func _put(s: Array) -> void:
	var x: float = start_x + float(s[0]) + 124.0
	match s[1]:
		"moedas":
			g.add_coins(x, s[2], 0.0, s[3], 20.0, s[4])
		"estrela":
			g.add_star(x, s[2], 30.0)
		"maca":
			g._add_item("maca", x, s[2], 6.0)
		"caixote":
			var n: Sprite2D = g._picture("plat_caixote", g.world)
			var y := Actor.FRONT_Y - float(s[2]) * Actor.DEPTH
			n.position = Sheets.snap(Vector2(x - 24.0, y + 12.0 - n.texture.get_height() * Sheets.ART))
			n.z_index = int(y) + 1
			blocks.append({"node": n, "x": x, "z": float(s[2]) + 6.0, "kind": "caixote"})
		"falha":
			var n: Sprite2D = g._picture("falha", g.world)
			n.position = Sheets.snap(Vector2(x - 32.0, 180.0 - n.texture.get_height() * Sheets.ART))
			n.z_index = -5
			blocks.append({"node": n, "x": x, "z": 26.0, "kind": "falha"})
			g.audio.sfx("menu", 0.0)
			g._show_banner("FALHA NO TRILHO: PULA!")
		"zumbis":
			for i in (s[2] as Array).size():
				var side: String = s[2][i]
				var e: Enemy = g._add_enemy("rodinha", g.cam_x + (Stage.VIEW_W + 16.0 if side == "D" else -16.0), 14.0 + i * 24.0)
				e.hp = 3
		"voadores":
			for i in int(s[2]):
				g._add_enemy("morcegoma", g.cam_x + Stage.VIEW_W + 16.0 + i * 20.0, 16.0 + i * 20.0)
		"carrossel":
			wheel_on = true
			wheel = g._picture("rolando", g.world)
			wheel.hframes = 8
			wheel.z_index = 118
			wheel_x = -170.0
			g.audio.sfx("explosao", 0.0)
			g.shake = 3.0
			g._show_banner("O CARROSSEL SE SOLTOU! CORRE!")

func _tick_block(b: Dictionary) -> void:
	var p: Player = g.player
	var node: Sprite2D = b["node"]
	if b["x"] < g.cam_x - 60.0:
		node.queue_free()
		blocks.erase(b)
		return
	if not p.riding or p.dodge_t > 0.0 or not p.can_be_hit():
		return
	var hit := false
	if b["kind"] == "caixote":
		hit = absf(p.world_x + 8.0 - float(b["x"])) < 20.0 and absf(p.world_z - float(b["z"])) < 10.0 and p.height < 22.0
		if p.attack_active() and absf(p.world_x + 24.0 - float(b["x"])) < 34.0 and absf(p.world_z - float(b["z"])) < 14.0:
			hit = false
			_smash(b, 1)
			g.score += 50
			return
	else:
		hit = absf(p.world_x - float(b["x"])) < 20.0 and p.height < 6.0
	if hit:
		g._hurt_player(p.world_x + 10.0, {"dmg": 2, "knock": 60.0, "lift": 0.0, "sound": "quebra"})
		if b["kind"] == "caixote":
			_smash(b, 1)
		else:
			# Tropeça na falha, mas o cavalinho salta para o outro lado.
			p.vy = 190.0
			p.height = 0.2

func _smash(b: Dictionary, stars: int) -> void:
	var node: Sprite2D = b["node"]
	g._strip("fx_boom", b["x"], Actor.FRONT_Y - float(b["z"]) * Actor.DEPTH - 14.0, node.z_index + 2, 14.0)
	g._stars(b["x"], node.position.y + 20.0, node.z_index, stars * 3)
	g.audio.sfx("quebra")
	node.queue_free()
	blocks.erase(b)

func _tick_wheel(delta: float) -> void:
	if not wheel_on:
		return
	var p: Player = g.player
	# Chega perto em ondas: ela sempre tem para onde fugir, e o caminho da frente fica livre.
	var far_goal := -84.0 + sin(g.clock * 0.9) * 26.0
	if g.cam_x > Stage.RIDE_END - 260.0:
		far_goal = -260.0
	wheel_x = move_toward(wheel_x, far_goal, 60.0 * delta)
	wheel.frame = int(g.clock * 15.0) % 8
	wheel.position = Sheets.snap(Vector2(g.cam_x + wheel_x - 8.0, 168.0 - 144.0 + absf(sin(g.clock * 7.0)) * -3.0))
	if int(g.clock * 5.0) != int((g.clock - delta) * 5.0):
		g._add_fx("fx_dust", g.cam_x + wheel_x + 90.0, 164.0, 119, {"fps": 12.0, "life": 0.4, "vx": 60.0})
	if p.riding and p.world_x < g.cam_x + wheel_x + 128.0 and p.can_be_hit():
		g._hurt_player(p.world_x - 20.0, {"dmg": 2, "knock": 60.0, "lift": 0.0, "sound": "marreta", "heavy": true})
		p.vel.x = 200.0
	if g.cam_x > Stage.RIDE_END + 60.0:
		wheel_on = false
		wheel.queue_free()
		g.shake = 3.0
		g.audio.sfx("explosao", 0.0)
		for i in 8:
			g._add_fx("fx_confete", g.cam_x + 10.0 + i * 8.0, 60.0 + i * 8.0, 600, {"frame": i % 4, "life": 1.4, "vx": 60.0 + i * 12.0, "vy": -60.0, "g": 160.0})
		g._show_banner("ELE ENTALOU NA PORTA DA TORRE!")

func _arrive() -> void:
	active = false
	over = true
	var p: Player = g.player
	p.riding = false
	p.seat = 0.0
	g.flor.seat = 0.0
	g.flor.height = maxf(g.flor.height+26.0,0.1)
	g.flor.vy = 135.0
	g.flor.play("jump",true)
	p.vel = Vector2(60.0, 0.0)
	p.vy = 170.0
	p.height = maxf(p.height+17.0, 0.1)
	p.jump_cut = true
	p.set_state(Actor.State.JUMP, "jump")
	horse.visible = true
	for b in blocks:
		(b["node"] as Node).queue_free()
	blocks.clear()
	for e in g.enemies:
		if not e.dead:
			e.take_hit(p.world_x, 99, 160.0, 150.0, "fly")
	g.start_shaft()

## Depois de um descanso ela volta já montada.
func revive() -> bool:
	if not active:
		return false
	var p: Player = g.player
	p.riding = true
	p.world_x = g.cam_x + 170.0
	p.height = 60.0
	p.set_state(Actor.State.IDLE, "ride")
	return true
