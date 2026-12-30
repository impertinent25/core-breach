class_name CenaPoco
extends RefCounted
## Cena 4, a torre da calda: a sala enche e a Isis sobe de tampa em tampa, fecha três válvulas, enfrenta o
## Capitão Canudo no topo e vai embora de balão por cima do parque.

const X := 11000.0
const RISE := 34.0
## Altura do pé da primeira tampa. Não há tampa rente ao piso: a primeira fica bem no alto e se alcança com o pulo duplo.
const BASE := 75.0
## Tampas da subida: [x, tipo, vaivém]. A última só abre com as três válvulas fechadas.
const LIDS := [[226.0, ""], [322.0, ""], [230.0, "y"], [132.0, ""], [236.0, "x"], [322.0, ""], [226.0, ""], [130.0, ""], [212.0, "x"], [114.0, ""]]
const VALVES := [1, 3, 7]
const GUESTS := {2: ["morcegoma"], 5: ["morcegoma", "morcegoma"], 6: ["bolinha"], 8: ["morcegoma"]}
## Voo: quanto tempo leva e o que aparece em cada momento.
const FLIGHT := 28.0
const SKY := [[2.0, "moedas"], [4.0, "bando", 2], [9.0, "vento"], [10.0, "fogos"], [11.5, "fogos"], [13.0, "moedas"], [15.0, "bando", 3], [18.0, "fogos"], [19.5, "fogos"], [20.0, "vento"], [21.0, "estrela"], [24.0, "bando", 2]]

var g: Node2D
var lids: Array[Dictionary] = []
var level: float = -40.0
var climbing: bool = false
var at_top: bool = false
var calm: float = 0.0
var best: int = -1
var called: Dictionary = {}
## A calda em três pedaços: a superfície (atrás de quem está de pé), a espuma da beirada e a massa da frente.
var goo: Polygon2D
var foam: Polygon2D
var drops: Node2D
var pool: Polygon2D
var gate: Dictionary = {}
var roof: Dictionary = {}
var roof_note: float = 0.0
var tanks: Array[Dictionary] = []
var tide_t: float = -1.0
var basket: Dictionary = {}
var basket_back: Sprite2D
var basket_front: Sprite2D
var basket_ropes: Sprite2D
var flying: bool = false
var landed: bool = false
## Há quanto tempo o cesto chegou e ainda espera os morcegomas.
var wait_t: float = 0.0
var air_t: float = 0.0
var sky_i: int = 0
var gust: float = 0.0
var gust_dir: float = 1.0
var from_x: float = 0.0
var bub_t: float = 0.0

func _init(game: Node2D) -> void:
	g = game
	goo = Polygon2D.new()
	goo.color = Color(0.36, 0.78, 0.4, 0.86)
	goo.z_index = 300
	g.world.add_child(goo)
	foam = Polygon2D.new()
	foam.color = Color(0.78, 1.0, 0.62, 0.95)
	foam.z_index = 101
	g.world.add_child(foam)
	pool = Polygon2D.new()
	pool.color = Color(0.5, 0.88, 0.5)
	var brilho := ShaderMaterial.new()
	brilho.shader = preload("res://scripts/menta_v044.gdshader")
	pool.material = brilho
	goo.material = brilho
	pool.z_index = 100
	g.world.add_child(pool)
	drops = Node2D.new()
	drops.z_index = 102
	g.world.add_child(drops)
	drops.draw.connect(_sparkle)
	pool.visible = false
	goo.visible = false
	foam.visible = false

func start() -> void:
	climbing = true
	for i in LIDS.size():
		var l: Array = LIDS[i]
		var x := X + float(l[0])
		var p: Dictionary = g.add_platform("tampa" if l[1] == "" else "engrenagem", x, 22.0, BASE + RISE * i)
		if l[1] != "":
			g.set_mover(p, [l[1], 7.0 if l[1] == "x" else 5.0, 4.5])
		lids.append(p)
		if i < 2:
			# Sombra no piso embaixo das duas tampas mais baixas, mais fraca na segunda: mostra que elas estão no ar.
			var sh := Polygon2D.new()
			var rim := PackedVector2Array()
			for k in 20:
				rim.append(Vector2(cos(k * TAU / 20.0) * (24.0 - i * 5.0), sin(k * TAU / 20.0) * (5.0 - i)))
			sh.polygon = rim
			sh.color = Color(0.08, 0.04, 0.14, 0.45 - i * 0.15)
			# Bem embaixo do bico do funil, que é desenhado na linha da frente da tampa.
			sh.position = Sheets.snap(Vector2(x + float(p["w"]) * 0.5, g._ground_y(float(p["z"])) + 3.0))
			sh.z_index = -4
			g.world.add_child(sh)
		if i % 2 == 0:
			g.add_coins(x + 18.0, 38.0, float(p["top"]), 3, 18.0, 0.0)
	for i in VALVES:
		var p: Dictionary = lids[i]
		g.add_task("poco", "valvula", p["x"] + 37.0, 44.0, p["top"])
	g._add_item("maca", X + 358.0, 36.0, 0.0)
	g.items[-1]["g"] = BASE + RISE * 5.0 + 9.0
	g.add_star(X + 330.0, 38.0, BASE + RISE * 7.0 + 35.0)
	_show(lids[-1], false)
	# O piso do topo: arena do Capitão Canudo, com dois pudins de menta para fugir da calda.
	roof = g.add_platform("piso", X + 184.0, 2.0, Stage.SHAFT_TOP - 12.0)
	# Com o pulo duplo daria para chegar ao topo sem fechar as válvulas: até lá o piso não segura ninguém.
	roof["on"] = false
	gate = g.add_platform("piso2", X + 30.0, 2.0, Stage.SHAFT_TOP - 12.0)
	_show(gate, false)
	g.goal = {"set": "poco"}
	g.player.plat = null
	g._show_banner("A CALDA SOBE! PULE DUAS VEZES!")
	g.audio.play_music("area2_calda")

func _show(p: Dictionary, on: bool) -> void:
	p["on"] = on
	(p["node"] as Node2D).visible = on

func tick(delta: float) -> void:
	g.player.spring = 1.16 if climbing else 1.0
	if climbing:
		_tick_climb(delta)
	elif at_top:
		_tick_top(delta)
	if flying:
		_tick_flight(delta)
	elif not basket.is_empty() and not landed:
		_dock(delta)
	elif landed:
		_leave(delta)
	_draw_goo(delta)

# --- subida ------------------------------------------------------------

func _tick_climb(delta: float) -> void:
	var p: Player = g.player
	# Na torre a Isis fica na linha do meio das tampas: a profundidade não faz ninguém errar o pulo.
	if p.ground + p.height > 4.0:
		p.world_z = move_toward(p.world_z, clampf(p.world_z, 29.0, 39.0), 170.0 * delta)
	for i in lids.size():
		if p.plat == lids[i] and i > best:
			best = i
			for k in GUESTS:
				if best >= int(k) - 1 and not called.has(k):
					called[k] = true
					_guests(int(k))
	var closed: int = g.tasks_done("poco")
	roof_note = maxf(roof_note - delta, 0.0)
	if closed < VALVES.size() and roof_note <= 0.0 and p.ground + p.height > float(roof["top"]) - 6.0:
		roof_note = 4.0
		g._show_banner("FECHE AS 3 VÁLVULAS PRIMEIRO!")
	if closed >= VALVES.size() and not lids[-1]["on"]:
		roof["on"] = true
		_show(lids[-1], true)
		g._strip("fx_boom", lids[-1]["x"] + 37.0, 160.0 - 40.0 * Actor.DEPTH - lids[-1]["top"] + 8.0, 90, 14.0)
	# A calda sobe devagar, dá um respiro a cada válvula fechada e nunca cobre a válvula que ainda falta.
	calm = maxf(calm - delta, 0.0)
	if best >= 0 or g.player.state_t > 6.0:
		var cap := p.ground - 16.0
		for t in g.tasks:
			if t["set"] == "poco" and not t["done"]:
				cap = minf(cap, float(t["h"]) - 14.0)
		var pace := 7.0 if p.ground - level < 90.0 else 20.0
		if calm <= 0.0 and level < cap + 22.0:
			level += pace * delta
		level = minf(level, maxf(cap + 22.0, level - 30.0 * delta))
	_touch(delta)
	if p.plat != null and p.plat["kind"] == "piso" and p.height <= 0.0:
		climbing = false
		at_top = true
		_show(gate, true)
		gate["slide"] = 1.0
		g.goal = {}
		for spec: Array in [["pudim", 206.0], ["pudim", 366.0]]:
			tanks.append(g.add_platform(spec[0], X + float(spec[1]), 27.0, Stage.SHAFT_TOP))
		# Quem ficou para trás na subida não entra na briga do topo.
		for e in g.enemies:
			if not e.dead:
				e.take_hit(p.world_x, 99, 120.0, 160.0, "fly")
		g.scene_done["poco"] = true

func calm_down() -> void:
	calm = 5.0
	level -= 26.0

func _guests(i: int) -> void:
	var lid: Dictionary = lids[mini(i, lids.size() - 1)]
	var k := 0
	for kind: String in GUESTS[i]:
		var fly: bool = Enemy.TYPES[kind].get("fly", false)
		var e: Enemy = g._add_enemy(kind, g.cam_x + (Stage.VIEW_W + 14.0 if k % 2 == 0 else -14.0) if fly else lid["x"] + 40.0, 30.0 + k * 8.0)
		e.ground = lid["top"]
		if not fly:
			e.height = 60.0
		k += 1

## Quem encosta na calda pula de susto: a Isis perde um pouco de vida, os zumbis derretem.
func _touch(_delta: float) -> void:
	var p: Player = g.player
	if not p.dead and not p.gone and p.ground + p.height < level - 3.0 and p.vy <= 0.0:
		if p.can_be_hit():
			g._hurt_player(p.world_x + 1.0, {"dmg": 2, "knock": 0.0, "lift": 0.0, "sound": "gruda"})
		if not p.dead:
			p.height = maxf(level - p.ground, 0.1)
			p.vy = 350.0
			p.jump_cut = true
			p.air_used = false
			p.invuln = maxf(p.invuln, 1.0)
			p.set_state(Actor.State.JUMP, "jump")
			g._pop_bubbles(p.world_x, p.feet_y() - p.height, 302, 5)
	for e in g.enemies:
		if not e.dead and not e.info.get("fly", false) and not e.info.get("boss", false) and e.ground + e.height < level - 8.0:
			e.take_hit(e.world_x, 99, 0.0, 0.0, "melt")

# --- topo e chefe ------------------------------------------------------

func _tick_top(delta: float) -> void:
	if gate.get("slide", 0.0) > 0.0:
		# A passagem fecha: a tampa desliza até encostar no piso.
		gate["slide"] = maxf(gate["slide"] - delta * 0.9, 0.0)
		gate["x"] = lerpf(X + 112.0, X + 30.0, smoothstep(0.0, 1.0, gate["slide"]))
		g.place_platform(gate)
	var floor_h := Stage.SHAFT_TOP
	if tide_t >= 0.0:
		tide_t += delta
		var want := floor_h - 24.0
		if tide_t > 1.3 and tide_t < 4.0:
			want = floor_h + 15.0
		level = move_toward(level, want, (30.0 if tide_t < 4.0 else 40.0) * delta)
		if tide_t > 6.0:
			tide_t = -1.0
		if tide_t > 1.8:
			_touch_tide()
	else:
		level = move_toward(level, floor_h - 40.0, 16.0 * delta)

	# Quem escapa pela beirada volta para o piso.
	var p: Player = g.player
	if not p.gone and p.ground + p.height < floor_h - 40.0 and p.vy <= 0.0:
		p.world_x = clampf(p.world_x, X + 200.0, X + 420.0)
		p.ground = floor_h
		p.height = 60.0
		p.vy = 0.0
		p.set_state(Actor.State.JUMP, "jump")
	for e in g.enemies:
		if not e.dead and e.ground + e.height < floor_h - 60.0:
			e.world_x = X + 300.0
			e.clamp_depth()
			e.ground = floor_h
			e.height = 60.0
			e.vy = 0.0
			e.hop = Vector2.ZERO

## Maré: chamada pelo especial do Capitão Canudo. Os pudins ficam acima dela.
func tide() -> void:
	if tide_t < 0.0:
		tide_t = 0.0
		g.audio.sfx("derrete", 0.0)
		g._show_banner("A CALDA VAI SUBIR: PULA NO PUDIM!")

func _touch_tide() -> void:
	var p: Player = g.player
	if p.can_be_hit() and not p.dead and p.ground + p.height < level - 8.0:
		g._hurt_player(p.world_x - p.facing, {"dmg": 2, "knock": 60.0, "lift": 210.0, "sound": "gruda"})

# --- balão -------------------------------------------------------------

func call_basket() -> void:
	basket = g.add_platform("cesto", X + 470.0, 5.0, Stage.SHAFT_TOP - 9.0 + 120.0)
	(basket["node"] as Node2D).queue_free()
	basket_back = g._picture("cesto", g.world)
	basket_front = g._picture("cesto_frente", g.world)
	basket_ropes = g._picture("cesto_cordas", g.world)
	basket_ropes.draw.connect(_tie_ropes)
	basket["node"] = basket_back
	_place_basket()
	g._show_banner("UM BALÃO! PULA NO CESTO!")

## As duas cordas de cada lado chegam ao mesmo olhal de latão no tecido.
func _tie_ropes() -> void:
	var ink:=Color("301632")
	for side in [-1,1]:
		var knot:=Vector2(177+side*77,132)
		var tip:=knot+Vector2(-side*8,-21)
		basket_ropes.draw_line(knot,tip,ink,6)
		basket_ropes.draw_line(knot,tip,Color("f4d1e1"),3)
		for hook:Vector2 in [knot,tip]:
			basket_ropes.draw_rect(Rect2(hook-Vector2(4,3),Vector2(9,7)),ink)
			basket_ropes.draw_rect(Rect2(hook-Vector2(3,2),Vector2(7,5)),Color("d18336"))
			basket_ropes.draw_rect(Rect2(hook-Vector2(2,2),Vector2(4,2)),Color("ffe899"))

func _place_basket() -> void:
	var y: float = Actor.FRONT_Y - float(basket["z"]) * Actor.DEPTH - float(basket["top"])
	basket_back.position = Sheets.snap(Vector2(float(basket["x"]) - 13.0, y - 380.0 * Sheets.ART))
	basket_back.z_index = int(Actor.FRONT_Y - (float(basket["z"]) + float(basket["d"])) * Actor.DEPTH) - 2
	basket_front.position = Sheets.snap(Vector2(float(basket["x"]) - 13.0, y - 60.0 * Sheets.ART))
	basket_front.z_index = 172
	basket_ropes.position = basket_back.position
	basket_ropes.z_index = basket_back.z_index + 1

func _dock(delta: float) -> void:
	var old: float = basket["top"]
	basket["top"] = move_toward(old, Stage.SHAFT_TOP, 60.0 * delta)
	basket["x"] = move_toward(basket["x"], X + 448.0, 40.0 * delta)
	_place_basket()
	var p: Player = g.player
	if basket["top"] > Stage.SHAFT_TOP + 1.0:
		p.world_x = minf(p.world_x, X + 438.0)
	if p.plat == basket and p.height <= 0.0 and p.world_x > basket["x"] + 46.0:
		g.duo.restore(g)
		flying = true
		at_top = false
		air_t = 0.0
		from_x = basket["x"]
		Terrain.base = basket["top"]
		g.goal = {}
		g._show_banner("LÁ VAMOS NÓS!")
		g.audio.play_music("tema_menu")
		g.start_talk_once("voo", Stage.FLIGHT_TALK)

func _tick_flight(delta: float) -> void:
	air_t += delta
	var k := clampf(air_t / FLIGHT, 0.0, 1.0)
	var old_x: float = basket["x"]
	basket["x"] = lerpf(from_x, Stage.FLIGHT_END, smoothstep(0.0, 1.0, k))
	# Sobe um pouco, plana por cima das tendas e desce na frente da casa dos espelhos.
	var h := Stage.SHAFT_TOP + sin(minf(k * 3.0, 1.0) * PI * 0.5) * 46.0
	if k > 0.5:
		h = lerpf(h, 9.0, smoothstep(0.0, 1.0, (k - 0.5) / 0.5))
	h += sin(air_t * 1.1) * 4.0 * (1.0 - k)
	basket["top"] = h
	basket["dx"] = basket["x"] - old_x
	Terrain.base = h
	_place_basket()
	var p: Player = g.player
	g.cam_x = maxf(g.cam_x, float(basket["x"]) + 105.0 - Stage.VIEW_W * 0.5) if k > 0.02 else lerpf(g.cam_x, float(basket["x"]) - 55.0, minf(1.0, delta * 2.0))
	if gust > 0.0:
		gust -= delta
		if p.height > 0.0 or p.dodge_t <= 0.0:
			p.world_x += gust_dir * 34.0 * minf(gust, 1.0) * delta
		if g.fx.size() < 20:
			g._add_fx("fx_bolhinha", g.cam_x + (0.0 if gust_dir > 0.0 else Stage.VIEW_W), randf_range(10.0, 150.0) - g.cam_y, 700, {"life": 1.3, "vx": gust_dir * 260.0, "vy": randf_range(-10.0, 10.0)})
	for a: Actor in [p, g.flor]:
		a.world_x = clampf(a.world_x, basket["x"] + 8.0, basket["x"] + basket["w"] - 8.0)
		a.world_z = clampf(a.world_z, 7.0, 47.0)
	while sky_i < SKY.size() and air_t >= float(SKY[sky_i][0]):
		_sky(SKY[sky_i])
		sky_i += 1
	if k >= 1.0 and not g.enemies.is_empty():
		# O cesto só abre sem morcegoma por perto. Quem ficou longe volta para o alcance; quem demora foge, e ninguém fica preso.
		wait_t += delta
		for e: Enemy in g.enemies:
			e.world_x = clampf(e.world_x, basket["x"] - 14.0, basket["x"] + basket["w"] + 14.0)
			if wait_t > 7.0 and not e.gone:
				g._puff(e.world_x, e.feet_y() - 12.0, e.z_index, 3)
				e.dead = true
				e.gone = true
	if k >= 1.0 and g.enemies.is_empty():
		flying = false
		landed = true
		Terrain.base = 0.0
		basket["dx"] = 0.0
		g.audio.sfx("pouso")
		g.shake = 2.0
		g.go_timer = 2.6
		g.audio.play_music("area3_espelhos")

func _sky(s: Array) -> void:
	match s[1]:
		"moedas":
			g.add_coins(basket["x"] + 50.0 + float(sky_i % 3) * 20.0, 26.0, basket["top"], 6, 20.0, 34.0, basket)
		"estrela":
			g.add_star(basket["x"] + 120.0, 26.0, 40.0, basket)
		"bando":
			for i in int(s[2]):
				var e: Enemy = g._add_enemy("morcegoma", g.cam_x + (Stage.VIEW_W + 14.0 + i * 12.0 if i % 2 == 0 else -14.0), 14.0 + i * 13.0)
				e.ground = Terrain.base
		"fogos":
			# Fogos de festa ao longe: abrem devagar, em pontinhos, sem clarão.
			var c: Color = [Color(1.0, 0.7, 0.85), Color(0.7, 0.95, 1.0), Color(1.0, 0.9, 0.55), Color(0.75, 1.0, 0.8)][sky_i % 4]
			var at := Vector2(g.cam_x + randf_range(60.0, 260.0), randf_range(38.0, 62.0) - g.cam_y)
			g.audio.sfx("estouro", 0.1)
			for i in 20:
				var a := i * TAU / 20.0
				var f: Dictionary = g._add_fx("fx_confete", at.x, at.y, -44, {"frame": i % 4, "life": 1.8, "vx": cos(a) * (26.0 + i % 2 * 18.0), "vy": sin(a) * (26.0 + i % 2 * 18.0), "g": 14.0})
				f["node"].modulate = c
		"vento":
			gust = 3.6
			gust_dir = -gust_dir
			g.audio.sfx("vento_forte", 0.0)
			g._show_banner("VENTANIA: ANDA CONTRA O VENTO!")

func _leave(delta: float) -> void:
	if basket_back == null:
		return
	# Só vai embora quando ela já desceu.
	if g.player.plat != basket and g.player.world_x > basket["x"] + basket["w"] + 6.0:
		basket["on"] = false
	if not basket["on"]:
		basket["top"] += 46.0 * delta
		_place_basket()
		if basket["top"] > 420.0:
			basket_back.queue_free()
			basket_front.queue_free()
			basket_ropes.queue_free()
			basket_back = null

# --- a calda na tela ----------------------------------------------------

func _draw_goo(delta: float) -> void:
	var on: bool = (climbing or at_top) and not flying and not landed and level > -30.0 and g.cam_x < Stage.SHAFT_CAM + 200.0
	drops.visible = on
	if on:
		drops.queue_redraw()
	for n: Polygon2D in [goo, foam, pool]:
		n.visible = on
	if not on:
		return
	var back := Actor.FRONT_Y - Actor.Z_MAX * Actor.DEPTH - level
	var edge := Actor.FRONT_Y - Actor.Z_MIN * Actor.DEPTH - level
	_sheet(pool, back, edge + 6.0, 3.0, 0.8)
	_sheet(foam, back, back + 3.0, 3.0, 0.8)
	var limpa:bool=g.restaurado(1)
	foam.color = Color("dffffbe8") if limpa else Color(0.78,1.0,0.62,0.95)
	(pool.material as ShaderMaterial).set_shader_parameter("limpa",limpa)
	(pool.material as ShaderMaterial).set_shader_parameter("margem",back)
	(pool.material as ShaderMaterial).set_shader_parameter("tempo", 0.0 if Settings.still_camera else g.clock)
	_sheet(goo, edge, edge + 260.0, 3.4, 0.55)
	bub_t -= delta
	if bub_t <= 0.0 and g.fx.size() < 18:
		bub_t = 0.35
		g._add_fx("fx_bolhinha", g.cam_x + randf_range(20.0, 300.0), randf_range(back + 6.0, edge), 102, {"fps": 5.0, "life": 0.6, "vy": -14.0})

## Faixa horizontal com a borda de cima ondulada.
func _sheet(n: Polygon2D, top: float, bottom: float, amp: float, wave: float) -> void:
	var pts := PackedVector2Array()
	for i in 106:
		var x := X + 70.0 + i * 4.0
		pts.append(Sheets.snap(Vector2(x, top + _wave(x,amp,wave))))
	for i in range(105,-1,-1):
		var x := X + 70.0 + i * 4.0
		var dy := _wave(x,amp,wave) if n == foam else 0.0
		pts.append(Sheets.snap(Vector2(x,bottom+dy)))
	n.polygon = pts

func _wave(x: float, amp: float, wave: float) -> float:
	var t: float = g.clock
	return amp * (sin(x*wave*0.10+t*3.0)*0.67+sin(x*0.14-t*2.4)*0.36+sin(x*0.41+t*4.0)*0.15)

func _sparkle() -> void:
	var back := Actor.FRONT_Y - Actor.Z_MAX * Actor.DEPTH - level
	var t: float = g.clock
	# Dois filetes intermitentes escorrem junto aos canos laterais.
	for j in 2:
		var edge_x := X + (142.0 if j == 0 else 385.0)
		var end_y := back + _wave(edge_x,3.0,0.8)
		if g.restaurado(1):
			# Flange flutuante com trava de bronze, sem vazamento.
			var base:=Sheets.snap(Vector2(edge_x,end_y))
			for ring in [[8,7,"382442"],[7,6,"aa573d"],[6,5,"ffca76"],[5,4,"513052"]]:
				drops.draw_rect(Rect2(base-Vector2(ring[0],ring[1]*2),Vector2(2*ring[0],2*ring[1])),Color(ring[2]))
			for dx in [-6,5]:
				drops.draw_rect(Rect2(base+Vector2(dx,-9),Vector2(2,2)),Color("fff2b0"))
			drops.draw_rect(Rect2(base+Vector2(-1,-12),Vector2(2,8)),Color("cb7951"))
			drops.draw_rect(Rect2(base+Vector2(-4,-10),Vector2(8,2)),Color("fff393"))
			continue
		var length := 25.0 + 9.0*sin(t*2.5+j)
		for k in 5:
			var advance := fposmod(t*1.25+j*0.51+k*0.073,1.0)
			var h := 2.0+advance*4.5
			var dy := end_y-length*(1.0-advance*advance)-h
			var wet := Sheets.snap(Vector2(edge_x+sin(t*2.0+j),dy))
			drops.draw_rect(Rect2(wet,Vector2(3.33,h)),Color("65ce8e"))
			drops.draw_rect(Rect2(wet,Vector2(1.33,h)),Color("daffca"))
		var radius := fposmod(t*15.0+j*7.0,12.0)
		for side in [-1,1]:
			drops.draw_rect(Rect2(Sheets.snap(Vector2(edge_x+side*radius,end_y+4.0+radius*0.25)),Vector2(4.0,1.33)),Color("f4ffc7"))
	for j in 28:
		var x := X+90.0+fposmod(j*67.0+t*11.0,370.0)
		var y := back+6.0+(j%5)*6+_wave(x,2.4,0.8)
		drops.draw_rect(Rect2(Sheets.snap(Vector2(x,y)), Vector2(3+j%6,1.33)),Color("ddfff5a0") if g.restaurado(1) else Color("d5ffb3a8"))
	for j in 18:
		var f := fposmod(t*0.84+j*0.347,1.0)
		var x := X+90.0+fposmod(j*53.0,370.0)
		var y := back+_wave(x,3.0,0.8)
		var pos := Vector2(x+(f-0.5)*(10 if j%2 else -10),y-f*(1.0-f)*(21+j%5*6))
		drops.draw_rect(Rect2(Sheets.snap(pos),Vector2(2,2+absf(2*f-1)*2)), Color("bffff1"))
		if f > 0.76:
			for side in [-1,1]:
				drops.draw_rect(Rect2(Sheets.snap(Vector2(pos.x+side*(f-0.76)*21,y+2.0)),Vector2(3,1.33)),Color("efffcd"))

func revive() -> bool:
	var p: Player = g.player
	if climbing:
		level -= 40.0
		calm = 4.0
		var lid: Dictionary = lids[maxi(best, 0)]
		p.world_x = lid["x"] + lid["w"] * 0.5
		p.world_z = 36.0
		p.ground = lid["top"]
		return false
	if flying:
		p.world_x = basket["x"] + 100.0
		p.ground = basket["top"]
	elif at_top and g.cam_x < Stage.SHAFT_CAM + 100.0:
		p.world_x = X + 270.0
		p.ground = Stage.SHAFT_TOP
	return false
