class_name CenaCoracao
extends RefCounted
## Cena 10, o coração da máquina: as frutas deixam a Maria Flor gigante, a Isis monta e as duas enfrentam a máquina.
## Cada ataque dela lembra um capanga: engrenagem, calda, espelho e torre torta. Vencer o ataque abre a porta do
## coração por um instante; fora disso a casca devolve os golpes. O fim pede os dois botões de golpe juntos.

const X := Stage.HEART
const BOSS := Vector2(Stage.HEART + 246.0, 30.0)
const WALL := 74.0
const ATTACKS := ["engrenagem", "calda", "espelho", "inclina"]
const CARDS := {"engrenagem": "PULE OU REBATA A ENGRENAGEM!", "calda": "CALDA SUBINDO! SUBA NA TAMPA!", "espelho": "VARIE OS GOLPES!", "inclina": "TUDO TORTO! PULE AS BALAS!"}
const SYRUP := 24.0

var g: Node2D
var step: String = "espera"
var t: float = 0.0
var boss: Enemy
var core: Sprite2D
var bag: Array = []
var act: String = ""
var act_t: float = 0.0
var known: Dictionary = {}
var gears: Array[Dictionary] = []
var gears_left: int = 0
var gear_t: float = 0.0
var lids: Array[Dictionary] = []
var syrup: Polygon2D
var foam: Line2D
var syrup_h: float = 0.0
var last_cat: String = ""
var varied: int = 0
var beat_t: float = 0.0
var pad: Dictionary = {}
var held: Dictionary = {"attack": -9.0, "strong": -9.0}
var clang_t: float = 0.0
var fed: int = 0
var opened: bool = false
var wave: Sprite2D
var wave_body: Polygon2D

func _init(game: Node2D) -> void:
	g = game
	# Sobra de parede e de chão para fora da tela: aparece quando tudo inclina.
	for r: Array in [[Rect2(0, 0, 825, 64), -42.67], [Rect2(0, 222, 825, 48), 180.0]]:
		var s: Sprite2D = g._picture("coracao", g.world)
		s.region_enabled = true
		s.region_rect = r[0]
		s.flip_v = true
		s.position = Sheets.snap(Vector2(17600.0, r[1]))
		s.z_index = -10
	for i in 2:
		var p: Dictionary = g.add_platform("tampa", X + 22.0 + i * 88.0, 10.0, -40.0)
		p["on"] = false
		p["node"].visible = false
		lids.append(p)
	syrup = Polygon2D.new()
	syrup.color = Color(1.0, 0.5, 0.72, 0.86)
	syrup.z_index = 200
	syrup.visible = false
	g.world.add_child(syrup)
	foam = Line2D.new()
	foam.width = 3.0
	foam.default_color = Color("ffe0ec")
	foam.z_index = 201
	foam.visible = false
	g.world.add_child(foam)

func busy() -> bool:
	return step in ["chega", "cresce", "onda"]

func active() -> bool:
	return step in ["luta", "final", "espirro"]

# Durante a entrada na sala da máquina, descompacta uma folha por vez.
# As texturas ficam vivas só até o primeiro quadro desenhado da montaria.
var mount_paths:Array[String]=[]
var mount_ready:Array[Texture2D]=[]
var mount_loading:=""

func _prepare_mount()->void:
	if DisplayServer.get_name()=="headless":return
	const Looks:=preload("res://scripts/figurino_flor.gd")
	var item:String=Looks.ITEMS[Looks.index()]
	var body:=Sheets.dress_path("loba",Sheets.dressed)
	if Sheets.dressed.is_empty() or not ResourceLoader.exists(body):
		body=Sheets.DIR+"loba.png"
	mount_paths.assign([body,Sheets.DIR+"loba_pecas.png",
		"res://assets/montaria/%s.png"%["natural" if item=="" else item]])
	if Sheets.dressed.is_empty():
		mount_paths.append("res://assets/close/loba.png")
		mount_paths.append("res://assets/close/loba_pecas.png")
	g.tree_exiting.connect(_release_mount,CONNECT_ONE_SHOT)
	_stream_mount()

func _stream_mount()->void:
	if not mount_loading.is_empty():
		if ResourceLoader.load_threaded_get_status(mount_loading)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		var tex:=ResourceLoader.load_threaded_get(mount_loading) as Texture2D
		if tex:mount_ready.append(tex)
		mount_loading=""
		return
	if not mount_paths.is_empty():
		var path:String=mount_paths.pop_front()
		if ResourceLoader.load_threaded_request(path,"Texture2D")==OK:
			mount_loading=path

func _release_mount()->void:
	if not mount_loading.is_empty():
		ResourceLoader.load_threaded_get(mount_loading)
		mount_loading=""
	mount_paths.clear()
	mount_ready.clear()

## Chega por trás da cortina de nuvens, que termina de abrir aqui dentro.
func enter() -> void:
	g.duo.restore(g)
	g.cinema.warm(2)
	_prepare_mount()
	step = "chega"
	t = 0.0
	g.cam_x = X
	g.cam_y = 0.0
	var p: Player = g.player
	for a: Actor in [p, g.flor]:
		a.plat = null
		a.ground = 0.0
		a.height = 0.0
		a.vy = 0.0
		a.facing = 1
	p.vel = Vector2.ZERO
	p.world_x = X + 74.0
	p.world_z = 22.0
	g.flor.world_x = X + 44.0
	g.flor.world_z = 32.0
	p.set_state(Actor.State.IDLE, "idle")
	boss = g._add_enemy("coracao", BOSS.x, BOSS.y)
	boss.ground = 0.0
	boss.height = 0.0
	boss.deep = 26.0
	boss.shut = true
	boss.facing = 1
	boss.state = Actor.State.STUN
	boss.play("sleep")
	core = g._picture("nucleo", boss)
	core.hframes = 4
	core.centered = true
	core.position = Vector2(0.0, -25.0)
	core.visible = false
	g._area_music()

func tick(delta: float) -> void:
	if not mount_loading.is_empty() or not mount_paths.is_empty():
		_stream_mount()
	elif step=="luta" and not mount_ready.is_empty():
		mount_ready.clear()
	t += delta
	clang_t = maxf(clang_t - delta, 0.0)
	match step:
		"chega":
			g.idle_two(delta)
			g.torre.sweep(clampf(t / 1.2, 0.0, 1.0), false)
			boss.tick(delta, g.player)
			if t > 1.0:
				boss.play("idle")
			if t > 1.5:
				g.torre.drop_map()
				step = "fala"
		"fala":
			# A conversa da onda abre sozinha; depois dela as frutas voam.
			if g.locked:
				step = "cresce"
				t = 0.0
		"cresce":
			_grow(delta)
		"luta":
			_fight(delta)
		"final":
			_finale(delta)
		"espirro":
			_sneeze(delta)
		"onda":
			_wave(delta)

# --- as frutas, a gigante e a montaria --------------------------------------------------

func _grow(delta: float) -> void:
	var p: Player = g.player
	var f: Companion = g.flor
	g.idle_two(delta)
	boss.tick(delta, p)
	if t < 1.5 and int(t * 9.0) >= fed:
		fed += 1
		var a := fed * 2.4
		g._add_fx("frutas", f.world_x + cos(a) * 90.0, f.feet_y() - 20.0 - absf(sin(a)) * 60.0, 480, {"frame": fed % 4, "life": 0.45, "vx": -cos(a) * 200.0, "vy": absf(sin(a)) * 130.0})
		if fed % 3 == 0:
			g.audio.sfx("fruta", 0.1, -4.0)
	if t > 1.3 and t - delta <= 1.3:
		g.audio.sfx("cresce", 0.0)
		g._film(2)
		if g.cinema.visible:
			# O último quadro já mostra a dupla montada. Retoma na luta.
			_mount()
			return
	f.play("howl" if t > 1.0 else "happy")
	# Cresce em três soluços, como massa de bolo, e não de uma vez.
	var k := clampf((t - 1.3) / 1.5, 0.0, 1.0)
	f.grow = lerpf(1.0, 2.75, (floorf(k * 3.0) + smoothstep(0.0, 0.6, fmod(k * 3.0, 1.0))) / 3.0) if k < 1.0 else 2.75
	if t > 2.8:
		# A Isis sobe num pulo só.
		var j := clampf((t - 2.8) / 0.55, 0.0, 1.0)
		p.play("jump")
		p.hold_frame(1 if j < 0.4 else 3)
		p.height = sin(j * PI * 0.75) * 74.0
		p.world_x = lerpf(X + 74.0, f.world_x, j)
	p.sync_view()
	f.sync_view()
	if t >= 3.35:
		_mount()

func _mount() -> void:
	var p: Player = g.player
	p.world_x = g.flor.world_x + 6.0
	p.world_z = 26.0
	p.height = 0.0
	p.vy = 0.0
	p.become("loba")
	p.hp = p.max_hp
	p.facing = 1
	g.flor.grow = 1.0
	g.flor.visible = false
	step = "luta"
	t = 0.0
	g.go_timer = 0.0
	act = "pausa"
	act_t = 1.2
	g.audio.sfx("uivo", 0.0)
	g._strip("fx_howl", p.world_x, p.feet_y() - 30.0, p.z_index + 3, 13.0)
	g._show_banner("ISIS E MARIA FLOR GIGANTE!")
	g.audio.play_boss()

# --- a luta --------------------------------------------------------------------------------

func _fight(delta: float) -> void:
	var p: Player = g.player
	g.flor.visible = false
	g.flor.world_x = p.world_x
	g.flor.world_z = p.world_z
	p.world_x = minf(p.world_x, BOSS.x - WALL)
	act_t -= delta
	_tick_gears(delta)
	_tick_syrup(delta)
	_tick_core(delta)
	if boss.hp <= 0:
		_start_finale()
		return
	if act == "aberta":
		boss.shut = false
		boss.play("open")
		if act_t <= 0.0:
			_close()
		return
	boss.shut = act != "espelho"
	match act:
		"pausa":
			boss.play("idle")
			if act_t <= 0.0 and not g.arena.try_core(boss):
				_next()
		"engrenagem":
			gear_t -= delta
			boss.play("attack" if gear_t > 0.9 or gear_t < 0.25 else "idle")
			if gears_left > 0 and gear_t <= 0.0:
				gears_left -= 1
				gear_t = 1.45 - 0.2 * boss.phase
				_spit()
			elif gears_left == 0 and gears.is_empty() and gear_t <= 0.0:
				_open(4.4)
		"calda":
			boss.play("attack" if act_t > 3.6 else "idle")
			if act_t <= 0.0:
				_open(4.6)
		"espelho":
			boss.play("mirror")
			if act_t <= 0.0:
				_open(2.6)
		"inclina":
			boss.play("attack" if fmod(t, 1.35) < 0.3 else "idle")
			if act_t <= 0.0:
				_open(4.4)

func _next() -> void:
	if bag.is_empty():
		bag = ATTACKS.duplicate()
		bag.shuffle()
		if bag[0] == act:
			bag.reverse()
	act = bag.pop_front()
	if not known.has(act):
		g._show_banner(CARDS[act])
	known[act] = true
	g.audio.sfx("batida", 0.0)
	match act:
		"engrenagem":
			gears_left = 2 + boss.phase
			gear_t = 1.0
			act_t = 99.0
		"calda":
			act_t = 5.6
			g.audio.sfx("calda_sobe", 0.0)
		"espelho":
			act_t = 9.0
			varied = 0
			last_cat = ""
			g.audio.sfx("vidro")
		"inclina":
			act_t = 6.0
			g.torre.start_lean(-1.0, 0.1, 5.4)

func open_circuit(seconds:float)->void:
	_open(seconds)
	boss.shut=false

func _open(secs: float) -> void:
	act = "aberta"
	act_t = secs
	gears_left = 0
	if not opened:
		opened = true
		g._show_banner("O CORAÇÃO ABRIU! BATE AGORA!")
	g.audio.sfx("energia", 0.0, -4.0)

func _close() -> void:
	act = "pausa"
	act_t = 0.9
	boss.shut = true
	g.audio.sfx("lata")

func _tick_core(delta: float) -> void:
	var on := act == "aberta" or step == "final"
	core.visible = on
	if not on:
		return
	beat_t += delta * (1.0 + 0.35 * boss.phase)
	if beat_t > 0.85:
		beat_t = 0.0
		g.audio.sfx("batida", 0.0, -5.0)
	core.frame = 2 if beat_t < 0.1 else (1 if beat_t < 0.2 else (3 if beat_t < 0.32 else 0))

## Casca fechada: aviso na primeira vez e um som de lata, sem castigo.
func on_clang() -> void:
	g.audio.sfx("lata")
	if clang_t <= 0.0:
		clang_t = 6.0
		if not opened and act != "espelho":
			g._show_banner("A CASCA É DURA! ESPERE ABRIR!")

## Golpe dado nela. No espelho, repetir volta para quem bateu; três golpes diferentes seguidos quebram o vidro.
func judge(e: Enemy, cat: String, dmg: int) -> int:
	if e != boss or act != "espelho" or step != "luta":
		return dmg
	if cat == last_cat:
		varied = 1
		g._show_banner("REPETIU! MUDE DE GOLPE")
		g.audio.sfx("lata")
		g.player.vx = -80.0
		g.player.jolt = 0.2
		return 0
	last_cat = cat
	varied += 1
	if varied >= 3:
		g.audio.sfx("vidro", 0.0)
		g._stars(BOSS.x - 40.0, 110.0, 400, 10)
		g._show_banner("VARIOU, QUEBROU! BATE AGORA!")
		_open(5.2)
	else:
		g._show_banner("%d DE 3 GOLPES DIFERENTES" % varied)
	return 1

func on_phase() -> void:
	# Mais brava: a porta bate, ela treme e a batida acelera.
	act = "pausa"
	act_t = 1.6
	boss.shut = true
	g.torre.lean_to = 0.0

# --- 1. engrenagem da Dona Manivela ---

func _spit() -> void:
	var n: Sprite2D = g._picture("eng_b", g.world)
	n.hframes = 8
	n.scale *= 0.42
	n.modulate = Color(1.5, 1.25, 0.8)
	var sh := Sheets.sprite("shadow")
	sh.scale = Vector2(1.3, 1.2) * Sheets.ART
	g.world.add_child(sh)
	gears.append({"node": n, "shadow": sh, "x": BOSS.x - 52.0, "z": g.player.world_z, "v": -(118.0 + 20.0 * boss.phase), "back": false})
	g.audio.sfx("vento_forte")

func _tick_gears(delta: float) -> void:
	var p: Player = g.player
	for q in gears.duplicate():
		q["x"] += q["v"] * delta
		var n: Sprite2D = q["node"]
		var y: float = g._ground_y(q["z"])
		n.frame = posmod(int(-float(q["x"]) * 0.2), 8)
		n.position = Sheets.snap(Vector2(float(q["x"]) - 18.0, y - 35.0))
		n.z_index = g._order(q["z"])
		q["shadow"].position = Sheets.snap(Vector2(q["x"], y))
		q["shadow"].z_index = -4
		var done: bool = q["x"] < g.cam_x - 30.0
		if not q["back"]:
			var near: bool = absf(float(q["z"]) - p.world_z) < 18.0
			if near and p.attack_active() and p.attack_box().intersects(Rect2(float(q["x"]) - 16.0, -36.0, 32.0, 36.0)):
				q["back"] = true
				q["v"] = 250.0
				g._impact(q["x"], y - 18.0, n.z_index, true, "marreta")
				g.score += 300
			elif near and absf(float(q["x"]) - p.world_x) < 24.0 and p.ground + p.height < 24.0 and p.can_be_hit():
				g._hurt_player(float(q["x"]) + 10.0, {"dmg": 2, "knock": 120.0, "lift": 0.0, "sound": "marreta"})
				done = true
		elif q["x"] > BOSS.x - 46.0:
			# Voltou para dentro dela: trava tudo e abre mais tempo.
			done = true
			g._impact(BOSS.x - 40.0, y - 24.0, 400, true, "desmonta")
			g._show_banner("TRAVOU! BATE!")
			boss.shut = false
			boss.take_hit(g.cam_x, 6, 0.0, 0.0)
			if act == "engrenagem":
				_open(5.6)
		if done:
			n.queue_free()
			q["shadow"].queue_free()
			gears.erase(q)

# --- 2. calda do Capitão Canudo ---

func _tick_syrup(delta: float) -> void:
	var up := act == "calda" and act_t < 4.2 and act_t > 0.9
	syrup_h = move_toward(syrup_h, SYRUP if up else 0.0, (15.0 if up else 34.0) * delta)
	for i in 2:
		var p := lids[i]
		var want := 21.0 if act == "calda" else -40.0
		p["foot"] = move_toward(p["foot"], want + sin(g.clock * 2.0 + i) * (1.5 if act == "calda" else 0.0), (46.0 if act == "calda" else 40.0) * delta)
		p["top"] = float(p["foot"]) + 9.0
		p["on"] = p["foot"] > -10.0
		p["node"].visible = p["foot"] > -9.0
		g.place_platform(p)
	syrup.visible = syrup_h > 0.5
	foam.visible = syrup.visible
	if not syrup.visible:
		return
	var pts := PackedVector2Array()
	for i in range(-2,23):
		pts.append(Vector2(g.cam_x + i * 16.0, 178.0 - syrup_h * 1.5 + sin(i * 0.8 + g.clock * 2.6) * 2.0))
	foam.points = pts
	pts.append(Vector2(g.cam_x + 352.0, 184.0))
	pts.append(Vector2(g.cam_x - 32.0, 184.0))
	syrup.polygon = pts
	var pl: Player = g.player
	if syrup_h > 14.0 and pl.ground + pl.height < 12.0 and pl.can_be_hit():
		g._hurt_player(pl.world_x + 1.0, {"dmg": 2, "knock": 0.0, "lift": 0.0, "sound": "gruda"})
		pl.invuln = 1.6

## O uivo das duas empurra a calda para baixo.
func on_howl() -> void:
	if act == "calda" and act_t > 1.0:
		act_t = 1.0
		g._show_banner("O UIVO BAIXOU A CALDA!")

# --- fim: os dois botões juntos ---------------------------------------------------------------

func _start_finale() -> void:
	step = "final"
	t = 0.0
	boss.hp = 1
	boss.shut = true
	boss.phase_t = 0.0
	boss.play("stun")
	act = ""
	for q in gears:
		q["node"].queue_free()
		q["shadow"].queue_free()
	gears.clear()
	g.torre.lean_to = 0.0
	g.torre.clear_balls()
	for e: Enemy in g.enemies:
		if e != boss and not e.dead:
			e.take_hit(BOSS.x, 99, 150.0, 200.0, "fly")
	g.audio.sfx("soluco", 0.0)

func _finale(delta: float) -> void:
	var p: Player = g.player
	p.world_x = minf(p.world_x, BOSS.x - WALL)
	_tick_syrup(delta)
	_tick_core(delta)
	if g.banner_t <= 0.1:
		g._show_banner("TOQUE NA ESPADA E NO MARTELO JUNTOS!" if g.hud.touch_hints() else "AS DUAS JUNTAS! %s + %s" % [g.label("attack"), g.label("strong")])
	for k: String in ["attack", "strong"]:
		if pad.get(k, false):
			held[k] = t
	var both := absf(float(held["attack"]) - float(held["strong"])) < 0.3 and float(held["attack"]) >= 0.0
	# Quem não consegue apertar os dois também ganha: depois de seis segundos, um golpe só resolve.
	var any := t > 6.0 and maxf(float(held["attack"]), float(held["strong"])) > 6.0
	if not both and not any or p.dead or p.gone:
		return
	g.restaurar(4)
	step = "espirro"
	t = 0.0
	p.invuln = 9.0
	p.world_x = maxf(p.world_x, BOSS.x - WALL - 26.0)
	p.facing = 1
	p.start_move(p._flor_move("pounce"))
	g.banner_t = 0.0
	core.visible = false

func _sneeze(delta: float) -> void:
	var p: Player = g.player
	p.world_x = minf(p.world_x, BOSS.x - WALL)
	_tick_syrup(delta)
	if t > 0.35 and beat_t >= 0.0:
		beat_t = -1.0
		g._impact(BOSS.x - 44.0, 116.0, 400, true, "final")
		g._strip("fx_howl", BOSS.x - 30.0, 110.0, 420, 12.0)
		g._stars(BOSS.x - 40.0, 100.0, 400, 12)
		g.hitstop = 0.16
		g.shake = 3.0
		g.audio.play_music("")
	if t > 0.9 and fed > 0:
		fed = 0
		g.audio.sfx("espirro", 0.0)
	# Puxa o ar, incha... e espirra: encolhe até caber embaixo de uma cadeira.
	if t < 1.75:
		boss.play("stun")
		boss.grow = 1.0 + 0.09 * smoothstep(0.9, 1.7, t)
	else:
		boss.play("stun")
		boss.grow = maxf(1.0 - (t - 1.75) * 1.5, 0.22)
		if fmod(t, 0.12) < delta and t < 2.4:
			g._add_fx("fx_confete", BOSS.x - 30.0, 100.0, 420, {"frame": randi() % 4, "life": 1.2, "vx": randf_range(-170.0, 20.0), "vy": randf_range(-150.0, -30.0), "g": 260.0})
	if t > 2.5:
		_start_wave()

# --- a onda de sorvete leva até o portão ----------------------------------------------------------

func _start_wave() -> void:
	step = "onda"
	t = 0.0
	boss.dead = true
	boss.gone = true
	g.score += boss.score_value()
	wave = g._picture("onda", g)
	wave.z_index = 947
	# O resto da onda é a mesma calda espelhada: emenda sem corte e enche a tela até a ponta.
	var tail := Sprite2D.new()
	tail.texture = wave.texture
	tail.centered = false
	tail.region_enabled = true
	tail.region_rect = Rect2(150, 0, 406, 270)
	tail.flip_h = true
	tail.position.x = 556.0
	wave.add_child(tail)
	wave_body = Polygon2D.new()
	wave_body.color = Color("f47cac")
	wave_body.z_index = 946
	g.add_child(wave_body)
	g.audio.sfx("onda_sorvete", 0.0)

func _wave(delta: float) -> void:
	var p: Player = g.player
	p.anim_t += delta
	p.play("happy")
	if g.scene_done.has("coracao"):
		p.play("idle")
		g.flor.anim_t += delta
		g.flor.play("happy")
		g.flor.sync_view()
	p.sync_view()
	# Entra pela direita, cobre tudo e, já no portão, escorre para baixo.
	var x := lerpf(g.view_right+10.0, g.view_left-118.0, smoothstep(0.0, 1.0, clampf(t / 2.0, 0.0, 1.0)))
	var y := 0.0
	if t > 2.3:
		if not g.scene_done.has("coracao"):
			_arrive()
		y = smoothstep(0.0, 1.0, clampf((t - 2.4) / 1.5, 0.0, 1.0)) * 215.0
	wave.scale.y=Sheets.ART/g.view_ratio
	wave.position = Sheets.snap(Vector2(x, g.view_top + y + sin(g.clock * 3.0) * 2.0))
	var side := maxf(x + 90.0, g.view_left)
	# Na hora em que tudo está coberto, a crista também: nada muda de lugar à vista de quem joga.
	var top:float = y + lerpf(60.0, -10.0, clampf((t - 1.3) / 0.7, 0.0, 1.0)) if t < 2.4 else y - 10.0 + 70.0 * clampf((t - 2.4) / 0.6, 0.0, 1.0)
	var pts := PackedVector2Array()
	for i in 21:
		pts.append(Vector2(lerpf(side, g.view_right, i / 20.0), g.view_top + top + sin(i * 0.7 + g.clock * 3.0) * 3.0))
	pts.append(Vector2(g.view_right, 200.0 + y))
	pts.append(Vector2(side, 200.0 + y))
	wave_body.polygon = pts
	if t > 4.0:
		wave.queue_free()
		wave_body.queue_free()
		step = "fim"

func _arrive() -> void:
	for p in lids:
		p["on"] = false
		p["node"].visible = false
	syrup.visible = false
	foam.visible = false
	g.torre.lean = 0.0
	g.torre.clear_balls()
	g.scene_done["coracao"] = true
	g.wave = Stage.WAVES.size() - 1
	g.locked = false
	g.manha.enter()

func revive() -> void:
	if step in ["luta", "final"]:
		g.player.world_x = X + 70.0
