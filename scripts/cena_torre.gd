class_name CenaTorre
extends RefCounted
## Cena 9, a torre: o elevador é uma balança de dois pratos, e cair com força em um joga quem está no outro para o
## alto. Cada andar que passa ao fundo traz outra turma. Lá em cima o próprio elevador vira a arena do Barão, com
## passarelas retráteis, a nuvem dele para estourar e a torre que inclina. Depois, a virada: as quatro peças
## se juntam e o parque inteiro acorda.

const X := Stage.TOWER
const FLOORS := 4
const TALL := 180.0
## Quanto o fundo desce até o topo da torre encostar no elevador.
const RISE := 666.0
const PIT := -60.0
const SWING := 12.0
## Peso de cada um na balança; quem não está na lista pesa 1.
const WEIGHT := {"algodao": 2.5, "chiclete": 2.5, "pipoca": 0.5, "bolinha": 0.5, "morcegoma": 0.0, "barao": 0.0}
## Turma de cada andar (cozinha, festa, relógio, algodão-doce): uma das três listas, sorteada a cada partida.
const CREWS := [
	[["gelado", "gelado", "bocejo"], ["gelado", "pipoca", "pipoca"], ["bocejo", "bocejo", "gelado"]],
	[["rodinha", "pirulito", "bocejo"], ["pipoca", "pipoca", "rodinha"], ["pirulito", "bocejo", "pipoca"]],
	[["chiclete", "pipoca"], ["bocejo", "chiclete"], ["chiclete", "rodinha"]],
	[["algodao", "morcegoma"], ["morcegoma", "morcegoma", "pirulito"], ["algodao", "gelado"]]]
## Passarelas do telhado (identificador físico legado: nuvem): [x na tela, altura do pé].
const PUFFS := [[14.0, 20.0], [120.0, 44.0], [226.0, 20.0]]
const CLOUD_HP := 4

var g: Node2D
var step: String = "espera"
var t: float = 0.0
var run: float = 0.0
var floors: Array[Sprite2D] = []
var trays: Array[Dictionary] = []
var cables: Array[Polygon2D] = []
var wheel: Sprite2D
var far_light: Polygon2D
var level: float = 0.0
var kick: float = 0.0
var crew: Array = []
var met: int = 0
var puffs: Array[Dictionary] = []
## Nuvem do Barão.
var ride: Sprite2D
var ride_hp: int = CLOUD_HP
var ride_t: float = 0.0
var last_hp: int = 0
## Inclinação do chão: quanto falta, para que lado e quanto já inclinou.
var lean: float = 0.0
var lean_to: float = 0.0
var lean_t: float = 5.0
var ball_t: float = 0.0
var balls: Array[Dictionary] = []
var over_t: float = 0.0
## Virada: peças, mapa do parque (dentro de uma janela que abre e fecha) e o banco de nuvens que passa na borda dela.
var pieces: Array[Sprite2D] = []
var map: Array[Sprite2D] = []
var lights: Array[Sprite2D] = []
var view: Control
var bank: Array[Sprite2D] = []
var beat: int = 0

func _init(game: Node2D) -> void:
	g = game
	for list: Array in CREWS:
		crew.append(list.pick_random())
	for i in FLOORS + 1:
		var s: Sprite2D = g._picture("topo" if i == FLOORS else "andar%d" % i, g.world)
		s.z_index = -10
		s.visible = false
		# As vigas laterais continuam para além da passarela. A área de luta não muda.
		s.texture_repeat=CanvasItem.TEXTURE_REPEAT_MIRROR
		s.region_enabled=true
		s.region_rect=Rect2(-32,0,544,310 if i==FLOORS else 270)
		s.offset.x=-32
		floors.append(s)
	far_light = Polygon2D.new()
	far_light.polygon = _disc(2.2, 2.2, 8)
	far_light.color = Color(1.0, 0.93, 0.65)
	floors[3].add_child(far_light)
	far_light.scale = Vector2(1.5, 1.5)
	for i in 2:
		var p := Terrain.add("prato", X + 2.0 + i * 158.0, 2.0, -12.0)
		p["on"] = false
		p["node"] = g._picture("prato%d" % i, g.world)
		preload("res://scripts/piso.gd").install(p,p.node,Vector2(6.,8.)*Sheets.ART)
		p["node"].visible = false
		p["node"].z_index = -7
		trays.append(p)
		for k in 2:
			var c := Polygon2D.new()
			c.color = Color("c88a3c") if k == 0 else Color("8a5a2c")
			c.z_index = -8
			c.visible = false
			g.world.add_child(c)
			cables.append(c)
	wheel = g._picture("eng_a", g.world)
	wheel.hframes = 8
	wheel.z_index = -8
	wheel.visible = false
	for i in PUFFS.size():
		var p := Terrain.add("nuvem", X + float(PUFFS[i][0]), 16.0, float(PUFFS[i][1]))
		p["on"] = false
		p["node"] = g._picture("passarela_v057", g.world)
		p["node"].hframes = 5
		preload("res://scripts/piso.gd").install(p,p.node,Vector2(1.0,4.0))
		p["node"].visible = false
		p["gone"] = 0.0
		p["lift"] = 0.0
		p["base"] = float(PUFFS[i][1])
		puffs.append(p)
	ride = g._picture("nuvem", g.world)
	ride.hframes = 5
	ride.visible = false
	view = Control.new()
	view.clip_contents = true
	view.visible = false
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(view)
	for i in 30:
		var c: Sprite2D = g._picture("nuvem", g)
		c.hframes = 5
		c.centered = true
		c.z_index = 945 + i / 10
		c.visible = false
		bank.append(c)

static func _disc(rx: float, ry: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for a in n:
		pts.append(Vector2(cos(a * TAU / n) * rx, sin(a * TAU / n) * ry))
	return pts

## A cena está mostrando a virada: ninguém joga enquanto isso.
func busy() -> bool:
	return step == "virada"

func riding() -> bool:
	return step == "sobe"

func floor_now() -> int:
	return clampi(met, 0, FLOORS)

func tick(delta: float) -> void:
	match step:
		"espera":
			if g.scene_done.has("trem") and g.cam_x >= X - 0.5:
				_board()
		"sobe":
			_rise(delta)
			_balance(delta)
		"topo":
			_balance(delta)
			_roof(delta)
		"virada":
			_turn(delta)
	_tilt(delta)

func _board() -> void:
	step = "sobe"
	t = 0.0
	g.go_timer = 0.0
	Terrain.base = PIT
	for p in trays:
		p["on"] = true
		p["node"].visible = true
	for c in cables:
		c.visible = true
	wheel.visible = true
	g.goal = {"set": "elevador"}
	_scroll()
	_place_trays()
	for i in 2:
		g.add_coins(X + 40.0 + i * 158.0, 30.0, 0.0, 4, 20.0, 18.0, trays[i])

# --- o elevador e a balança -----------------------------------------------------

func _rise(delta: float) -> void:
	t += delta
	var alive := 0
	for e: Enemy in g.enemies:
		if not e.dead:
			alive += 1
	if met < FLOORS and run >= met * TALL - 24.0 and (alive <= 1 or met == 0) and g.locked:
		_crowd()
	# Com muita gente a bordo ele sobe devagar; vazio, dispara para o próximo andar.
	var want := 0.0
	if g.locked:
		want = 15.0 if alive > 1 else 46.0
		if met < FLOORS and run > met * TALL + 10.0:
			want = 0.0
	speed = move_toward(speed, want, 40.0 * delta)
	run = minf(run + speed * delta, RISE)
	_scroll()
	if run >= RISE and met >= FLOORS:
		_dock()

var speed: float = 0.0

func _scroll() -> void:
	for i in floors.size():
		var y := run - i * TALL
		floors[i].visible = y > -TALL-24 and y < TALL
		floors[i].position = Sheets.snap(Vector2(X, y))
	far_light.position = Vector2(236.0 + sin(g.clock * 0.35) * 26.0, 96.0)
	far_light.modulate.a = 0.75 + 0.25 * sin(g.clock * 1.3)
	wheel.frame = posmod(int(run * 0.5 + level * 0.8), 8)
	wheel.position = Sheets.snap(Vector2(X + 160.0 - 58.0, -84.0))

func _crowd() -> void:
	var list: Array = crew[met]
	for i in list.size():
		var side := 1.0 if g.player.world_x < X + 160.0 else -1.0
		if i == list.size() - 1 and list.size() > 2:
			side = -side
		var x := X + 160.0 + side * (50.0 + i * 34.0)
		var e: Enemy = g._add_enemy(list[i], clampf(x, X + 20.0, X + 300.0), 10.0 + i * 15.0)
		e.ground = 0.0
		e.height = 130.0 + i * 40.0
		e.landed.connect(_on_drop)
	met += 1
	if met == 1:
		g._show_banner("PULE E BATA FORTE NA GANGORRA!")
	else:
		g._show_banner(["", "", "SALÃO DE FESTA", "CASA DO RELÓGIO", "OFICINA DO ALGODÃO"][met])
		for i in 2:
			if (met + i) % 2 == 0:
				g.add_coins(X + 40.0 + i * 158.0, 30.0, 0.0, 4, 20.0, 24.0, trays[i])
	if met == 3:
		g._add_item("maca", X + 200.0, 30.0, 120.0)

func side_of(a: Actor) -> int:
	return 0 if a.world_x < X + 160.0 else 1

func _weight(i: int) -> float:
	var w := 0.0
	for a: Actor in g.enemies + [g.player, g.flor]:
		if a.dead or a.gone or a.height > 0.0 or side_of(a) != i:
			continue
		w += float(WEIGHT.get(a.kind, 1.0)) if a is Enemy else (1.0 if a is Player else 0.5)
	return w

func _balance(delta: float) -> void:
	var want := 0.0
	if step == "sobe" and g.locked:
		want = clampf((_weight(0) - _weight(1)) * 4.0, -SWING, SWING)
	kick = move_toward(kick, 0.0, 34.0 * delta)
	level = move_toward(level, clampf(want + kick, -SWING - 4.0, SWING + 4.0), (90.0 if absf(kick) > 1.0 else 20.0) * delta)
	for i in 2:
		trays[i]["foot"] = -12.0 + (-level if i == 0 else level)
		trays[i]["top"] = float(trays[i]["foot"]) + 12.0
	_place_trays()

func _place_trays() -> void:
	for i in 2:
		var p := trays[i]
		p["node"].position = Sheets.snap(Vector2(float(p["x"]) - 6.0 * Sheets.ART, g._ground_y(2.0, p["foot"]) + (52.0 - 149.0) * Sheets.ART))
		for k in 2:
			var x: float = p["x"] + (14.0 if k == 0 else 142.0)
			var y: float = g._ground_y(50.0, p["top"])
			cables[i * 2 + k].polygon = PackedVector2Array([Vector2(x, -90.0), Vector2(x + 2.0, -90.0), Vector2(x + 2.0, y), Vector2(x, y)])

## Queda forte de um lado: o prato afunda e quem está no outro sai voando.
func slam(side: int, by_isis: bool) -> void:
	if step != "sobe":
		return
	kick = 26.0 if side == 0 else -26.0
	g.audio.sfx("gangorra", 0.04)
	var n := 0
	for e: Enemy in g.enemies:
		if e.dead or e.height > 2.0 or side_of(e) == side or e.info.get("fly", false):
			continue
		if by_isis:
			n += 1
			e.take_hit(e.world_x - (1.0 if side == 0 else -1.0), 3, 60.0, 330.0, "fly")
			g._count_hit(e)
	if n > 0:
		g._show_banner("GANGORRA!" if n == 1 else "GANGORRA DUPLA!" if n == 2 else "GANGORRA TRIPLA!")
		g.score += 200 * n
	if not by_isis and side_of(g.player) != side and g.player.height <= 0.0 and g.player.state in [Actor.State.IDLE, Actor.State.WALK]:
		# O grandão caiu do outro lado: agora é ela que sobe, sem se machucar.
		var p: Player = g.player
		p.squat_t = 0.0
		p.vy = 300.0
		p.height = 0.1
		p.jump_cut = true
		p.air_used = false
		p.set_state(Actor.State.JUMP, "jump")

func on_pound() -> void:
	slam(side_of(g.player), true)

func _on_drop(a: Actor) -> void:
	if a is Enemy and not a.dead and float(WEIGHT.get(a.kind, 1.0)) > 2.0:
		slam(side_of(a), false)

# --- topo: a arena do Barão ---------------------------------------------------------

func _dock() -> void:
	step = "topo"
	t = 0.0
	level = 0.0
	kick = 0.0
	# Sincronize a colisão com o piso plano, inclusive ao retomar no topo.
	_balance(0.0)
	g.goal = {}
	Terrain.base = 0.0
	for c in cables:
		c.visible = false
	wheel.visible = false
	for i in puffs.size():
		puffs[i]["on"] = true
		puffs[i]["node"].visible = true
	g.scene_done["elevador"] = true
	g.audio.sfx("pouso", 0.0)
	g.shake = 2.0
	g._show_banner("O TOPO DA TORRE!")
	g._add_item("agua", X + 60.0, 24.0, 150.0)
	g._add_item("maca", X + 262.0, 30.0, 170.0)

func _roof(delta: float) -> void:
	t += delta
	if t < 0.05:
		_scroll()
	for i in puffs.size():
		_puff(puffs[i], i, delta)
	_boss_cloud(delta)
	if g.wave > 10:
		over_t += delta
		lean_to = 0.0
		# O Barão curado se despede antes; o corpo dele não pode sobrar na sala da máquina.
		var clear: bool = g.enemies.is_empty() and g.cured.is_empty() or over_t > 5.0
		if over_t > 1.3 and clear and g.player.height <= 0.0 and not g.player.dead:
			_start_turn()

## Passarela: oscila, sobe ao ser atingida e recolhe com água, voltando pouco depois.
func _puff(p: Dictionary, i: int, delta: float) -> void:
	var n: Sprite2D = p["node"]
	p["gone"] = maxf(p["gone"] - delta, 0.0)
	p["lift"] = move_toward(p["lift"], 0.0, 7.0 * delta)
	var enter := 1.0 - smoothstep(0.0, 1.0, clampf(t / 1.2, 0.0, 1.0))
	p["foot"] = p["base"] + p["lift"] + sin(g.clock * 1.1 + i * 2.1) * 3.0 + enter * 120.0
	p["top"] = float(p["foot"]) + 14.0
	p["on"] = p["gone"] <= 0.0 and enter < 0.1
	n.visible = p["gone"] <= 0.0 or p["gone"] > 5.7
	n.frame = 4 if p["gone"] > 0.0 else (3 if g.player.plat == p and g.player.height <= 0.0 else [0, 1, 2, 1][int(g.clock * 3.0 + i) % 4])
	n.position = Sheets.snap(Vector2(float(p["x"]) - 2.0*Sheets.ART, g._ground_y(p.z+p.d,p.top) - 4.0))
	n.z_index = g._order(float(p["z"]) + 24.0) - 1
	var piso:=n.get_node("Piso")
	piso.visible=p.on
	piso.acender(g.restaurado(3))
	if not p.on:
		return
	if _wet(p.x+40.0,p.foot+8.0,36.0,16.0,p.z+p.d*0.5,p.d*0.5+3.0):
		p["gone"] = 6.0
		p.on=false
		n.frame=4
		n.get_node("Piso").visible=false
		g.audio.sfx("nuvem_puf")
		return
	var pl: Player = g.player
	if p["lift"] <= 0.0 and pl.attack_active() and pl.plat != p and pl.world_z>=p.z-3 and pl.world_z<=p.z+p.d+3 and pl.attack_box().intersects(Rect2(p["x"], -float(p["top"]) - 6.0, 80.0, 24.0)):
		p["lift"] = 14.0
		g.audio.sfx("nuvem_puf")

func _wet(x: float, h: float, rx: float, rh: float, z:float, rz:float) -> bool:
	for s: Dictionary in g.shots:
		if absf(float(s.z)-z)>rz:
			continue
		if (s.kind in ["agua","jato"] or (s.kind=="onda" and s.get("water",false))) and absf(float(s["x"]) - x) < rx and absf(float(s["g"]) + float(s["h"]) - h) < rh:
			return true
	return false

func _baron() -> Enemy:
	var b: Enemy = g.boss()
	return b if b != null and b.kind == "barao" else null

func _boss_cloud(delta: float) -> void:
	var b := _baron()
	if b == null or b.dead:
		if ride.visible:
			ride.visible = false
			g._strip("fx_boom", ride.position.x + 40.0, ride.position.y + 24.0, 500, 14.0)
		return
	ride_t = maxf(ride_t - delta, 0.0)
	if last_hp == 0:
		last_hp = b.hp
	if ride_hp <= 0:
		# Sem nuvem ele fica no chão; quando ela cresce de novo, ele volta a voar.
		ride.visible = ride_t < 0.0 or (ride_t > 7.3)
		ride.frame = 4
		if ride_t <= 0.0 and b.state in [Actor.State.IDLE, Actor.State.WALK]:
			ride_hp = CLOUD_HP + b.phase
			g.audio.sfx("nuvem_puf")
		last_hp = b.hp
	else:
		var hit := last_hp - b.hp
		last_hp = b.hp
		if hit > 0:
			ride_hp -= 2 if _wet(b.world_x, b.ground + b.height + 18.0, 60.0, 60.0,b.world_z,Actor.Z_TOL) else 1
			g.audio.sfx("nuvem_puf")
		ride.visible = true
		ride.frame = 3 if b.jolt > 0.0 else [0, 1, 2, 1][int(g.clock * 5.0) % 4]
		if ride_hp <= 0 and b.phase_t <= 0.0:
			_pop(b)
	var k := (0.62 + 0.38 * clampf(float(ride_hp) / CLOUD_HP, 0.0, 1.0)) * Sheets.ART
	ride.scale = Vector2(k, k)
	ride.position = Sheets.snap(Vector2(b.world_x - 62.0 * k, b.feet_y() - b.height - 34.0 * k))
	ride.z_index = b.z_index + 1

func _pop(b: Enemy) -> void:
	ride_t = 8.0
	b.grounded = 8.0
	b.winding = false
	b.casting = 0.0
	b.combo_left = 0
	b.vy = 0.0
	b.stun(3.0)
	b.height = maxf(b.height, 1.0)
	g._show_banner("CAIU! BATE AGORA!")
	g.audio.sfx("estouro", 0.0)
	g.shake = 2.0
	g._strip("fx_dust", b.world_x, b.feet_y() - 3.0, b.z_index + 1, 12.0)

# --- a torre inclina (também usada no coração da máquina) ------------------------------

func start_lean(side: float, much: float, secs: float) -> void:
	lean_to = side * much
	lean_t = secs
	ball_t = 1.3
	g.audio.sfx("torre_inclina", 0.03)

func _tilt(delta: float) -> void:
	var b := _baron()
	if step == "topo" and b != null and b.phase >= 1 and b.phase_t <= 0.0:
		lean_t -= delta
		if lean_t <= 0.0:
			if lean_to == 0.0:
				start_lean(1.0 if g.player.world_x < X + 160.0 else -1.0, 0.07 if b.phase == 1 else 0.1, 4.6)
				g._show_banner("A TORRE INCLINOU! SEGURA!")
			else:
				lean_to = 0.0
				lean_t = 5.0
	elif lean_to != 0.0:
		lean_t -= delta
		if lean_t <= 0.0 or (step == "topo" and b == null):
			lean_to = 0.0
	lean = move_toward(lean, lean_to, 0.085 * delta)
	if absf(lean) > 0.004:
		_slide(delta)
	# As balas rolam só na inclinação mais forte.
	if absf(lean_to) > 0.08 and lean_t > 0.8:
		ball_t -= delta
		if ball_t <= 0.0:
			ball_t = 1.35
			_roll()
	_tick_balls(delta)

func _slide(delta: float) -> void:
	var push := lean * 460.0 * delta
	var p: Player = g.player
	if p.height <= 0.0 and not p.gone:
		p.world_x += push
	for e: Enemy in g.enemies:
		if e.height <= 0.0 and not e.dead and not e.info.get("still", false):
			e.world_x += push

func _roll() -> void:
	var n: Sprite2D = g._picture("bala", g.world)
	n.hframes = 6
	n.scale *= 1.3
	var from: float = g.cam_x - 20.0 if lean > 0.0 else g.cam_x + Stage.VIEW_W + 20.0
	var sh := Sheets.sprite("shadow")
	g.world.add_child(sh)
	balls.append({"node": n, "shadow": sh, "x": from, "z": clampf(g.player.world_z + randf_range(-8.0, 8.0), 6.0, 46.0), "v": signf(lean) * 70.0, "hit": {}})
	g.audio.sfx("pouso")

func _tick_balls(delta: float) -> void:
	for b in balls.duplicate():
		b["v"] = move_toward(b["v"], signf(b["v"]) * 165.0, 120.0 * delta)
		b["x"] += b["v"] * delta
		var n: Sprite2D = b["node"]
		var y: float = g._ground_y(b["z"])
		n.frame = posmod(int(float(b["x"]) * 0.17), 6)
		n.position = Sheets.snap(Vector2(float(b["x"]) - 17.0, y - 32.0))
		n.z_index = g._order(b["z"])
		b["shadow"].position = Sheets.snap(Vector2(b["x"], y))
		b["shadow"].z_index = -4
		var p: Player = g.player
		var near: bool = absf(p.world_x - float(b["x"])) < 13.0 + p.half_width * 0.5 and absf(p.world_z - float(b["z"])) < 11.0
		var gone := false
		if near and p.ground + p.height < 22.0 and p.can_be_hit():
			g._hurt_player(float(b["x"]) - signf(b["v"]) * 10.0, {"dmg": 1, "knock": 110.0, "lift": 0.0, "sound": "marreta"})
			gone = true
		elif p.attack_active() and absf(p.world_z - float(b["z"])) < 14.0 and p.attack_box().intersects(Rect2(float(b["x"]) - 12.0, -28.0, 24.0, 28.0)):
			g.score += 100
			g.audio.sfx("quebra")
			gone = true
		for e: Enemy in g.enemies:
			if e.can_be_hit() and not e.info.get("boss", false) and e.height < 20.0 and not b["hit"].has(e) and absf(e.world_x - float(b["x"])) < 16.0 and absf(e.world_z - float(b["z"])) < 11.0:
				b["hit"][e] = true
				g._toy_hit(e, float(b["x"]) - signf(b["v"]) * 10.0, 4, 140.0, 190.0, "fly")
		if gone:
			g._stars(b["x"], y - 14.0, n.z_index, 5)
		if gone or b["x"] < g.cam_x - 50.0 or b["x"] > g.cam_x + Stage.VIEW_W + 50.0:
			n.queue_free()
			b["shadow"].queue_free()
			balls.erase(b)

func clear_balls() -> void:
	for b in balls:
		b["node"].queue_free()
		b["shadow"].queue_free()
	balls.clear()

# --- a virada: sem texto, sem corte ------------------------------------------------------

## Partes do parque que acendem, uma de cada vez: torre, carrossel, canos e espelhos (em pixels do mapa).
const ORGANS := [Rect2(204, 0, 72, 64), Rect2(196, 132, 88, 84), Rect2(56, 0, 90, 226), Rect2(140, 64, 200, 90)]
const ORGAN_T := [3.3, 3.85, 4.4, 4.95]

func _start_turn() -> void:
	g.duo.restore(g)
	step = "virada"
	for e in g.enemies:
		e.queue_free()
	for a in g.cured:
		a.queue_free()
	g.enemies.clear()
	g.cured.clear()
	t = 0.0
	beat = 0
	clear_balls()
	g.hazards_off()
	g.items_off()
	for i in 4:
		var s: Sprite2D = g._picture("quatro_pecas", g)
		s.hframes = 4
		s.frame = i
		s.centered = true
		s.z_index = 940
		pieces.append(s)
	for i in 2:
		var m: Sprite2D = g._picture("mapa%d" % i, view)
		m.centered = true
		m.z_index = 930 + i * 5
		m.visible = false
		map.append(m)
	for i in 5:
		var s: Sprite2D = g._picture("mapa1", view)
		s.centered = true
		s.region_enabled = true
		var r: Rect2 = ORGANS[mini(i, 3)] if i < 4 else Rect2(334, 0, 90, 226)
		s.region_rect = r
		s.offset = r.get_center() - Vector2(240, 135)
		s.z_index = 931
		s.modulate.a = 0.0
		s.visible = false
		lights.append(s)
	g.audio.sfx("fusao", 0.0)

func _turn(delta: float) -> void:
	t += delta
	g.idle_two(delta)
	# As peças dos quatro capangas sobem, giram e se encaixam.
	for i in pieces.size():
		var k := smoothstep(0.0, 1.0, clampf(t / 1.6, 0.0, 1.0))
		var a := i * TAU / 4.0 + t * t * 3.0
		var r := lerpf(120.0, 6.0, k)
		pieces[i].visible = t < 2.4
		pieces[i].position = Sheets.snap(Vector2(160.0 + cos(a) * r, 74.0 + sin(a) * r * 0.62 + (1.0 - k) * 40.0))
		pieces[i].scale = Vector2.ONE * Sheets.ART * (1.0 + 0.9 * sin(k * PI))
	if t > 1.6 and beat == 0:
		beat = 1
		g._strip("fx_howl", g.cam_x + 160.0, 74.0, 600, 12.0)
		g.audio.sfx("nuvem_puf")
	# Um banco de nuvens sobe pela tela: abaixo dele já aparece o parque visto de cima.
	sweep(clampf((t - 1.7) / 1.2, 0.0, 1.0), true)
	var zoom := lerpf(3.2, 1.0, smoothstep(0.0, 1.0, clampf((t - 2.2) / 1.8, 0.0, 1.0)))
	var from := Vector2(0.0, 112.0) * (zoom - 1.0) * Sheets.ART      # começa colado na torre, lá no alto do mapa
	for s: Sprite2D in map + lights:
		s.scale = Vector2.ONE * Sheets.ART * zoom / g.view_ratio
		s.position = Vector2(160.0,90.0+g.view_top*0.5) + from/g.view_ratio - view.position
	map[0].visible = true
	for i in lights.size():
		var at: float = ORGAN_T[i] if i < 4 else ORGAN_T[2]
		lights[i].visible = true
		lights[i].modulate.a = smoothstep(0.0, 1.0, clampf((t - at) / 0.4, 0.0, 1.0))
	map[1].visible = t > 5.35
	map[1].modulate.a = clampf((t - 5.35) / 0.3, 0.0, 1.0)
	if t > ORGAN_T[0] and beat == 1:
		beat = 2
		g.audio.sfx("acorda", 0.0)
	if t > 5.4 and beat == 2:
		beat = 3
		g.shake = 2.0
		g.audio.sfx("batida", 0.0)
	if t > 6.2:
		leave()

## O banco de nuvens vai de baixo (k = 0) até em cima (k = 1). Com "opening", o mapa fica do lado de baixo dele;
## sem isso, do lado de cima, e a sala da máquina aparece por baixo. Os dois lugares se veem ao mesmo tempo.
func sweep(k: float, opening: bool) -> void:
	var e := roundf(lerpf(225.0, -45.0, smoothstep(0.0, 1.0, k)) / Sheets.ART) * Sheets.ART
	var cut := clampf(e, g.view_top, 180.0)
	view.visible = k > 0.0 if opening else k < 1.0
	var shift := Vector2(g.view_left, cut if opening else g.view_top) - view.position
	for s: Sprite2D in map + lights:
		s.position -= shift
	view.position += shift
	view.size = Vector2(g.view_right-g.view_left, 180.0 - cut if opening else cut-g.view_top)
	for i in bank.size():
		var c := bank[i]
		var row := i / 10
		c.visible = k > 0.0 and k < 1.0
		c.position = Sheets.snap(Vector2(g.view_left + (i % 10) * 38.0/g.view_ratio - 12.0 + row * 13.0 + sin(g.clock * 1.5 + i) * 3.0, e + (row - 1) * 15.0 + sin(i * 2.4) * 4.0))

func leave() -> void:
	step = "fim"
	for s: Sprite2D in pieces:
		s.queue_free()
	pieces.clear()
	for p in trays + puffs:
		p["on"] = false
		p["node"].visible = false
	for s in floors:
		s.visible = false
	ride.visible = false
	Terrain.base = 0.0
	g.scene_done["virada"] = true
	g.coracao.enter()

## A sala da máquina já está toda à vista: o mapa pode sair.
func drop_map() -> void:
	sweep(1.0, false)
	for s: Sprite2D in map + lights:
		s.queue_free()
	map.clear()
	lights.clear()

## Os testes começam direto no topo.
func jump_to_roof() -> void:
	_board()
	met = FLOORS
	run = RISE
	_scroll()
	_balance(1.0)
	_dock()

func revive() -> void:
	if step == "sobe" or step == "topo":
		g.player.ground = 0.0
