class_name CenaTrem
extends RefCounted
## Cena 8, o trem fantasma: luta em vagões abertos, com vãos para pular e placas baixas. Soltar o engate manda a horda
## embora; a locomotiva acorda com fome e come o trem de trás para a frente, até a cabine que sobe para a torre.

const X := 14884.0
const STEP := 436.0
const LONG := 400.0
const WAGONS := 4
const CABIN := 16628.0
const CABIN_W := 170.0
const PIT := -70.0
## Quanto o cenário corre por segundo.
const SPEED := 300.0
const TAPE := ["tunel0", "tunel1", "tunel0", "bosque0", "bosque1", "tunel1", "bosque0", "tunel0"]
const FLOOR_PX := 168.0
## Quem espera nos dois primeiros vagões: uma das três listas, sorteada a cada partida.
const CREW := [[["bocejo", "rodinha", "pipoca"], ["gelado", "pirulito"]], [["pirulito", "bocejo"], ["morcegoma", "bocejo", "morcegoma"]], [["pipoca", "pipoca", "gelado"], ["rodinha", "bocejo", "rodinha"]]]
const HORDE := ["bocejo", "rodinha", "pirulito", "bocejo", "pipoca", "gelado"]
const HOOK := Vector2(15786.0, 40.0)

var g: Node2D
var opened: bool = false
var over: bool = false
var run: float = 0.0
var tape: Array[Sprite2D] = []
## Pilar na emenda entre túnel e parque.
var portal: Sprite2D
var ground: Sprite2D
var wagons: Array[Dictionary] = []
var cabin: Dictionary = {}
var cage: Sprite2D
var crew: Array = []
var met: int = 0
var horde: bool = false
var hooked: bool = false
var hook_t: float = 0.0
var loco: Sprite2D
var loco_x: float = -260.0
var chasing: bool = false
var signs: Array[Dictionary] = []
var sign_t: float = 3.0
var sign_n: int = 0
var lift: float = -1.0
var doors: Array[Sprite2D] = []

func _init(game: Node2D) -> void:
	g = game
	for i in 2:
		var s: Sprite2D = g._picture("tunel0", g)
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, 825, FLOOR_PX)
		s.z_index = -12
		s.visible = false
		g.extend_roof(s,34)
		tape.append(s)
	portal = g._picture("portal", g)
	portal.z_index = -10
	portal.visible = false
	ground = g._picture("trilho_chao", g)
	ground.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ground.region_enabled = true
	ground.z_index = -11
	ground.visible = false
	for i in WAGONS:
		wagons.append(_wagon("vagao", X + i * STEP))
	cabin = _wagon("cabine", CABIN)
	cage = g._picture("cabine", g.world)
	cage.z_index = 124
	_place_cage()          # já no lugar: solta em (0, 0) ela aparecia no portão, no começo da fase
	crew = CREW.pick_random()
	g.add_task("engate", "alavanca", HOOK.x, HOOK.y, 0.0)
	g.add_coins(X + 90.0, 14.0, 0.0, 5, 20.0, 0.0)
	g.add_coins(X + LONG - 10.0, 26.0, 0.0, 4, 18.0, 36.0)
	g.add_coins(X + STEP + LONG - 10.0, 26.0, 0.0, 4, 18.0, 36.0)
	g.add_coins(X + STEP * 3.0 - 46.0, 26.0, 0.0, 4, 18.0, 36.0)
	g.add_coins(X + STEP * 3.0 + 120.0, 12.0, 0.0, 6, 20.0, 0.0)
	g._add_prop(X + STEP * 2.0 + 330.0, 48.0, "maca")

func _wagon(kind: String, x: float) -> Dictionary:
	var p := Terrain.add(kind, x, 2.0, -12.0)
	p["node"] = g._picture("vagao" if kind == "vagao" else "cabine_piso", g.world)
	_place(p)
	return p

func _place(p: Dictionary) -> void:
	var n: Sprite2D = p["node"]
	n.position = Sheets.snap(Vector2(float(p["x"]) - 20.0 * Sheets.ART, g._ground_y(2.0, p["foot"]) + (52.0 - 149.0) * Sheets.ART))
	n.z_index = -5

## A parede do depósito vai cair: o cenário começa a correr e quem escorregar no vão cai no trilho.
func open() -> void:
	opened = true
	Terrain.add("chao", CenaAchados.X - 10.0, 2.0, -12.0)
	Terrain.base = PIT
	g.audio.play_music("musica_final")

func active() -> bool:
	return opened and not over

## Está em cima de um vão entre vagões?
func gap(x: float) -> bool:
	return Terrain.under(x, 26.0, 1.0) == null

func tick(delta: float) -> void:
	if not opened:
		return
	_scroll(delta)
	if over:
		_doors(delta)
		return
	if lift >= 0.0:
		_tick_lift(delta)
	else:
		_tick_wagons()
		_tick_hook(delta)
		_tick_signs(delta)
		_tick_loco(delta)
		_tick_cabin()
	_falls()
	_doors(delta)

func _scroll(delta: float) -> void:
	run += SPEED * delta * Sheets.PX
	var on: bool = g.cam_x < Stage.TOWER - 20.0
	ground.visible = on
	# A cabine pode abrir antes de a câmera atualizar os seus limites.
	var left:=-60.0
	ground.region_rect = Rect2(fposmod(run * 1.12+left,480.0),0,600,102)
	ground.position = Vector2(left*Sheets.ART, 112.0 + g.cam_y)
	var first := floori((run+left)/825.0)
	var a: String = TAPE[posmod(first,TAPE.size())]
	var b: String = TAPE[(first + 1) % TAPE.size()]
	portal.visible = on and a.left(5) != b.left(5)
	portal.position = Sheets.snap(Vector2(((first + 1) * 825.0 - run - 42.0) * Sheets.ART, g.cam_y))
	for i in 2:
		var s := tape[i]
		s.visible = on
		s.texture = load("res://assets/stage/%s.png" % TAPE[posmod(first+i,TAPE.size())])
		var cap:Sprite2D=s.get_node("Cornija")
		cap.texture=s.texture
		cap.visible=TAPE[posmod(first+i,TAPE.size())].begins_with("tunel")
		s.position = Sheets.snap(Vector2(((first + i) * 825.0 - run) * Sheets.ART, g.cam_y))

# --- vagões, horda e engate ------------------------------------------------

func _spawn(kind: String, x: float, z: float) -> Enemy:
	var e: Enemy = g._add_enemy(kind, x, z)
	e.ground = 0.0
	e.height = float(e.info.get("hover", 60.0))
	return e

func _tick_wagons() -> void:
	var p: Player = g.player
	if met < 2 and p.world_x > wagons[met]["x"] + 60.0:
		var k := 0
		for kind: String in crew[met]:
			_spawn(kind, minf(p.world_x + 90.0 + k * 40.0, float(wagons[met]["x"]) + LONG - 20.0 - k * 10.0), 12.0 + k * 14.0)
			k += 1
		met += 1
	if not horde and p.world_x > wagons[2]["x"] + 46.0:
		horde = true
		g.goal = {"set": "engate"}
		g._show_banner("VEM VINDO UMA HORDA! SOLTE O ENGATE!")
		for i in HORDE.size():
			var e := _spawn(HORDE[i], float(wagons[1]["x"]) + 230.0 - i * 26.0, 8.0 + (i * 17) % 40)
			e.height = 0.0
	# Cada um fica no seu vagão, a não ser quem é jogado longe.
	for e in g.enemies:
		if e.dead or e.info.get("fly", false) or e.height > 0.0 or e.state == Actor.State.FLY:
			continue
		for w in wagons:
			if e.world_x > w["x"] - 20.0 and e.world_x < w["x"] + LONG + 20.0:
				e.world_x = clampf(e.world_x, w["x"] + 6.0, w["x"] + LONG - 6.0)

func _tick_hook(delta: float) -> void:
	if not hooked:
		if g.tasks_done("engate") > 0:
			hooked = true
			g.audio.sfx("apito", 0.0)
			g._show_banner("TCHAU, HORDA!")
		return
	hook_t += delta
	for i in 2:
		var w := wagons[i]
		if not w["on"]:
			continue
		var old: float = w["x"]
		w["x"] -= minf(hook_t * 90.0, 170.0) * delta
		w["dx"] = w["x"] - old
		_place(w)
		if w["x"] + LONG < g.cam_x - 30.0:
			w["on"] = false
			w["dx"] = 0.0
	for e in g.enemies:
		if not e.dead and e.world_x < g.cam_x - 24.0:
			e.dead = true
			e.gone = true
			g.score += e.score_value()
	if hook_t > 2.6 and not chasing:
		chasing = true
		loco = g._picture("locomotiva", g.world)
		loco.hframes = 4
		loco.z_index = 119
		g.audio.sfx("apito", 0.0)
		g.shake = 2.0
		g._show_banner("A LOCOMOTIVA ACORDOU COM FOME! CORRE!")

func _falls() -> void:
	var p: Player = g.player
	if p.dead and not p.gone and p.ground + p.height < -40.0:
		p.gone = true            # caiu no vão sem vida: volta logo, sem deixar a tela vazia
		g.respawn_t = 0.3
	if not p.gone and p.ground + p.height < -26.0 and p.vy <= 0.0:
		# Tropeçou no vão: volta com um pulo para o vagão da frente.
		if p.can_be_hit():
			g._hurt_player(p.world_x + 1.0, {"dmg": 2, "knock": 0.0, "lift": 0.0, "sound": "quebra"})
		if not p.dead:
			var to := CABIN + 30.0
			for w in wagons:
				if w["on"] and w["x"] > p.world_x - 6.0:
					to = float(w["x"]) + 24.0
					break
			p.world_x = to
			p.ground = 0.0
			p.height = 6.0
			p.vy = 210.0
			p.jump_cut = true
			p.invuln = maxf(p.invuln, 1.2)
			p.set_state(Actor.State.JUMP, "jump")
	for e in g.enemies:
		if not e.dead and not e.info.get("fly", false) and e.ground + e.height < -30.0:
			e.take_hit(e.world_x + 1.0, 99, 180.0, 240.0, "fly")
			g.score += 100

# --- placas baixas -----------------------------------------------------------

func _tick_signs(delta: float) -> void:
	sign_t -= delta
	if sign_t <= 0.0 and g.cam_x > X - 60.0 and g.cam_x < CABIN - 420.0:
		sign_t = randf_range(4.2, 5.4)
		var n: Sprite2D = g._picture("placa", g.world)
		var sh := Sheets.sprite("shadow")
		sh.scale = Vector2(1.6, 1.4) * Sheets.ART
		g.world.add_child(sh)
		signs.append({"node": n, "shadow": sh, "x": g.cam_x + Stage.VIEW_W + 60.0, "z": 13.0 if randf() < 0.5 else 39.0, "hit": {}})
		g.audio.sfx("menu", 0.0)
		if sign_n < 2:
			g._show_banner("PLACA BAIXA: TROQUE DE FAIXA!")
		sign_n += 1
	for s in signs.duplicate():
		s["x"] -= 165.0 * delta
		var n: Sprite2D = s["node"]
		var y: float = g._ground_y(s["z"])
		n.position = Sheets.snap(Vector2(float(s["x"]) - 26.0, y - 130.0 * Sheets.ART))
		n.z_index = g._order(s["z"]) + 1
		s["shadow"].position = Sheets.snap(Vector2(s["x"], y))
		s["shadow"].z_index = -4
		var p: Player = g.player
		if absf(p.world_x - float(s["x"])) < 15.0 and absf(p.world_z - float(s["z"])) < 12.0 and p.can_be_hit() and p.dodge_t <= 0.0:
			g._hurt_player(float(s["x"]) + 10.0, {"dmg": 1, "knock": 110.0, "lift": 0.0, "sound": "marreta"})
		for e in g.enemies:
			if e.can_be_hit() and not s["hit"].has(e) and absf(e.world_x - float(s["x"])) < 14.0 and absf(e.world_z - float(s["z"])) < 12.0:
				s["hit"][e] = true
				g._toy_hit(e, float(s["x"]) + 10.0, 6, 200.0, 150.0, "splat")
		if s["x"] < g.cam_x - 50.0:
			n.queue_free()
			s["shadow"].queue_free()
			signs.erase(s)

# --- locomotiva comilona -------------------------------------------------------

func _tick_loco(delta: float) -> void:
	if not chasing:
		return
	# Vem em ondas, comendo o trem: chega perto, mastiga e recua um pouco.
	var bite := sin(g.clock * 5.0)
	loco_x = move_toward(loco_x, -92.0 + sin(g.clock * 0.8) * 16.0, 70.0 * delta)
	loco.frame = 3 if bite > 0.4 else (2 if bite > -0.4 else 1)
	_place_loco()
	if int(g.clock * 2.5) != int((g.clock - delta) * 2.5):
		g.audio.sfx("mordida")
		g._add_fx("fx_confete", g.cam_x + loco_x + 134.0, 140.0, 300, {"frame": randi() % 4, "life": 0.8, "vx": randf_range(20.0, 80.0), "vy": -90.0, "g": 300.0})
	var mouth: float = g.cam_x + loco_x + 128.0
	var p: Player = g.player
	if p.world_x < mouth and p.can_be_hit():
		g._hurt_player(p.world_x - 20.0, {"dmg": 2, "knock": 190.0, "lift": 120.0, "sound": "mordida", "heavy": true})
	for e in g.enemies:
		if e.can_be_hit() and e.world_x < mouth - 6.0:
			e.take_hit(e.world_x - 20.0, 99, 160.0, 200.0, "shrink")

func _place_loco() -> void:
	loco.position = Sheets.snap(Vector2(g.cam_x + loco_x, 179.0 - 140.0 + absf(sin(g.clock * 9.0)) * -2.0))

# --- a cabine sobe para a torre ---------------------------------------------------

func _tick_cabin() -> void:
	_place_cage()
	var p: Player = g.player
	if p.plat == cabin and p.height <= 0.0 and p.world_x > CABIN + 46.0 and not p.dead:
		lift = 0.0
		g._show_banner("SEGURA! VAMOS SUBIR!")
		g.audio.sfx("energia", 0.0)
		for e in g.enemies:
			if not e.dead:
				e.take_hit(p.world_x, 99, 180.0, 200.0, "fly")

func _place_cage() -> void:
	cage.position = Sheets.snap(Vector2(CABIN + CABIN_W * 0.5 - 88.0, g._ground_y(50.0, cabin["top"]) - 330.0 * Sheets.ART))

func _tick_lift(delta: float) -> void:
	lift += delta
	var rise := maxf(lift - 0.5, 0.0)
	cabin["foot"] = -12.0 + minf(rise * rise * 26.0, 200.0)
	cabin["top"] = float(cabin["foot"]) + 12.0
	_place(cabin)
	_place_cage()
	for a: Actor in [g.player, g.flor]:
		a.world_x = clampf(a.world_x, CABIN + 12.0, CABIN + CABIN_W - 12.0)
		a.plat = cabin
		if a == g.flor:
			a.ground = cabin["top"]
			a.height = 0.0
			a.vy = 0.0
	g.cam_x = lerpf(g.cam_x, CABIN + CABIN_W * 0.5 - 160.0, minf(1.0, delta * 3.0))
	if loco != null:
		# Ela pula, morde o vento e fica com cara de quem perdeu a sobremesa.
		loco_x = move_toward(loco_x, -84.0, 60.0 * delta)
		loco.frame = 3 if lift < 1.2 else 1
		_place_loco()
		loco.position.y -= sin(clampf(lift / 1.1, 0.0, 1.0) * PI) * 26.0
	if lift > 2.5 and doors.is_empty():
		for i in 2:
			var d: Sprite2D = g._picture("porta", g)
			d.flip_h = i == 1
			d.z_index = 950
			doors.append(d)
		g.audio.sfx("pouso")
	if lift > 3.4:
		_arrive()

## Meia porta de cada lado: fecham na subida e abrem já dentro da torre.
func _doors(delta: float) -> void:
	if doors.is_empty():
		return
	if over:
		lift -= delta * 1.1
	var k := smoothstep(0.0, 1.0, clampf(lift - 2.5, 0.0, 0.8) / 0.8)
	for i in 2:
		doors[i].scale=Vector2.ONE*Sheets.ART/g.view_ratio
		doors[i].position=Vector2(g.view_left+(160.0/g.view_ratio)*(k-1.0 if i==0 else 2.0-k),g.view_top)
	if over and lift < 2.5:
		for d in doors:
			d.queue_free()
		doors.clear()

func _arrive() -> void:
	over = true
	lift = 3.4
	Terrain.base = 0.0
	for w in wagons + [cabin]:
		w["on"] = false
		(w["node"] as Node2D).visible = false
	cage.visible = false
	if loco != null:
		loco.queue_free()
		loco = null
	for s in signs:
		s["node"].queue_free()
		s["shadow"].queue_free()
	signs.clear()
	for s in tape:
		s.visible = false
	ground.visible = false
	portal.visible = false
	for e in g.enemies:
		e.dead = true
		e.gone = true
	g.cam_x = Stage.TOWER
	g.cam_y = 0.0
	var p: Player = g.player
	for a: Actor in [p, g.flor]:
		a.plat = null
		a.ground = 0.0
		a.height = 0.0
		a.vy = 0.0
	p.vel = Vector2.ZERO
	p.world_x = Stage.TOWER + 120.0
	g.flor.world_x = Stage.TOWER + 92.0
	g.scene_done["trem"] = true
	g._area_music()
	g.go_timer = 2.6

# --- câmera e volta depois do descanso ----------------------------------------------

func camera(target: float, delta: float) -> float:
	if lift >= 0.0:
		return g.cam_x
	if not hooked:
		target = minf(target, float(wagons[2]["x"]) - 120.0)
	elif hook_t < 2.6:
		target = minf(target, float(wagons[2]["x"]) - 60.0)
	if chasing:
		target = maxf(target, g.cam_x + 44.0 * delta)
	return minf(target, CABIN + CABIN_W * 0.5 - 160.0)

func revive() -> void:
	var p: Player = g.player
	p.ground = 0.0
	p.world_x = clampf(p.world_x, g.cam_x + 60.0, g.cam_x + 260.0)
	for i in 6:
		if gap(p.world_x):
			p.world_x += 14.0
