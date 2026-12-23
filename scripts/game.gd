extends Node2D
## Fase 1, Parque Lua Doce: fluxo, ondas, colisões de golpe, câmera e efeitos.

enum Mode { TITLE, TALK, PLAY, ENDING, CLEAR, OVER }

const VIEW_W := Stage.VIEW_W
## Quantos zumbis atacam ao mesmo tempo no começo e do meio da fase em diante.
const ATTACKERS_EARLY := 2
const ATTACKERS_LATE := 3

var mode: Mode = Mode.TITLE
var player: Player
var flor: Companion
var boss: Boss
var enemies: Array[Enemy] = []
var props: Array[Dictionary] = []
var items: Array[Dictionary] = []
var fx: Array[Dictionary] = []

var cam_x: float = 0.0
var locked: bool = false
var wave: int = 0
var group: int = 0
var hitstop: float = 0.0
var shake: float = 0.0
var go_timer: float = 0.0
var mode_t: float = 0.0
var score: int = 0
var lives: int = 3
var continues: int = 0
var hits: int = 0
var best_hits: int = 0
var rescued: int = 0
var cured: Array[Actor] = []
var hits_timer: float = 0.0
var last_enemy: Actor = null
var last_enemy_t: float = 0.0
var respawn_t: float = 0.0
var play_time: float = 0.0
var talk: Array = []
var talk_i: int = 0
var talk_chars: float = 0.0
var talk_next: Callable
var talked: Array = []
## Os testes preenchem isto para jogar sem teclado: devolve {dir, jump, attack, special}.
var bot: Callable

var world: Node2D
var sky: Sprite2D
var far: Sprite2D
var front: Sprite2D
var beam_node: Polygon2D
var audio: GameAudio
var hud: Hud

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	audio = GameAudio.new()
	add_child(audio)
	scale = Vector2(2, 2)
	sky = _picture("ceu", self)
	sky.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sky.region_enabled = true
	sky.z_index = -30
	far = _picture("fundo", self)
	far.position.y = 5
	far.z_index = -20
	world = Node2D.new()
	add_child(world)
	for i in 4:
		var tile := _picture("pista%d" % i, world)
		tile.position.x = i * 800.0
		tile.z_index = -10
	beam_node = Polygon2D.new()
	beam_node.visible = false
	world.add_child(beam_node)
	front = _picture("frente", self)
	front.z_index = 900
	front.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	front.region_enabled = true
	front.position.y = 128
	hud = Hud.new()
	hud.game = self
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.scale = Vector2(2, 2)
	for p in Stage.PROPS:
		_add_prop(p[0], p[1], p[2])
	player = Player.new()
	player.setup(64.0, 24.0)
	player.landed.connect(_on_landed)
	player.attack_started.connect(_on_isis_attack)
	world.add_child(player)
	flor = Companion.new()
	flor.setup(34.0, 32.0)
	world.add_child(flor)
	audio.play_music("musica_fase")
	_update_camera(1.0)

func _picture(file: String, parent: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/stage/%s.png" % file)
	s.centered = false
	s.scale = Vector2(Sheets.ART, Sheets.ART)
	parent.add_child(s)
	return s

# --- laço principal ----------------------------------------------------

func _input_state() -> Dictionary:
	if bot.is_valid():
		return bot.call()
	return {
		"dir": Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_down", "move_up")).limit_length(1.0),
		"jump": Input.is_action_just_pressed("jump"),
		"attack": Input.is_action_just_pressed("attack"),
		"special": Input.is_action_just_pressed("special"),
	}

func _physics_process(delta: float) -> void:
	mode_t += delta
	var pad := _input_state()
	var confirm: bool = pad["attack"] or pad["jump"]
	match mode:
		Mode.TITLE:
			if confirm:
				_start_talk(Stage.INTRO, _begin_play)
		Mode.TALK:
			_tick_talk(delta, confirm)
			_idle_all(delta)
		Mode.PLAY:
			play_time += delta
			_tick_play(delta, pad)
		Mode.ENDING:
			_idle_all(delta)
			if fmod(mode_t, 0.16) < delta and mode_t < 1.8:
				_puff(boss.world_x + randf_range(-34, 34), boss.feet_y() - randf_range(4, 70), boss.z_index + 2, 5)
			if mode_t > 2.4:
				_start_talk(Stage.ENDING, _finish_stage)
		Mode.CLEAR:
			_idle_all(delta)
			if confirm and mode_t > 1.2:
				get_tree().reload_current_scene()
		Mode.OVER:
			if confirm and mode_t > 1.2:
				_continue_here()
	_tick_fx(delta)
	_tick_cured(delta)
	_update_camera(delta)
	hud.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and mode == Mode.PLAY:
		get_tree().paused = true
		hud.queue_redraw()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F11:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _set_mode(m: Mode) -> void:
	mode = m
	mode_t = 0.0

func _start_talk(lines: Array, then: Callable) -> void:
	talk = lines
	talk_i = 0
	talk_chars = 0.0
	talk_next = then
	_set_mode(Mode.TALK)

func _tick_talk(delta: float, confirm: bool) -> void:
	var size: int = str(talk[talk_i][2]).length()
	var before := int(talk_chars)
	talk_chars = minf(talk_chars + delta * 38.0, size)
	if int(talk_chars) > before and int(talk_chars) % 2 == 0:
		audio.sfx("fala", 0.2)
	if confirm:
		if talk_chars < size:
			talk_chars = size
		else:
			talk_i += 1
			talk_chars = 0.0
			if talk_i >= talk.size():
				talk_next.call()

func _begin_play() -> void:
	_set_mode(Mode.PLAY)
	go_timer = 2.0

func _idle_all(delta: float) -> void:
	player.anim_t += delta
	if mode == Mode.CLEAR:
		player.play("win")
		flor.play("happy")
	elif player.height <= 0.0 and not player.dead:
		player.play("idle")
	player.sync_view()
	flor.follow(delta, player)
	flor.sync_view()
	if boss:
		boss.anim_t += delta
		boss.flash = 0.0
		boss.sync_view()

func _tick_play(delta: float, pad: Dictionary) -> void:
	if hitstop > 0.0:
		hitstop -= delta
		# Não perde o botão apertado durante a pausa do impacto.
		if pad["attack"]:
			player.attack_buffer = 0.2
		return
	if player.gone:
		_tick_respawn(delta)
	else:
		if pad["jump"] and player.height <= 0.0 and player.state in [Actor.State.IDLE, Actor.State.WALK]:
			audio.sfx("pulo")
		player.tick(delta, pad["dir"], pad["jump"], pad["attack"], pad["special"])
		player.world_x = clampf(player.world_x, cam_x + 22.0, cam_x + VIEW_W - 22.0)
		if player.gone:
			respawn_t = 0.5
	flor.tick(delta, player, enemies)
	if flor.bite_target:
		_flor_bites(flor.bite_target)
	_assign_tokens()
	for e in enemies:
		e.tick(delta, player)
		if locked and e.state != Actor.State.WALK:
			e.world_x = clampf(e.world_x, cam_x + 14.0, cam_x + VIEW_W - 14.0)
	_separate(delta)
	if beam_node.visible and boss and boss.beam_on:
		_beam_hits()
	_resolve_hits()
	_tick_items(delta)
	_bury()
	_tick_waves()
	player.sync_view()
	flor.sync_view()
	for e in enemies:
		e.sync_view()
	_update_beam()
	hits_timer = maxf(hits_timer - delta, 0.0)
	if hits_timer <= 0.0:
		hits = 0
	last_enemy_t = maxf(last_enemy_t - delta, 0.0)
	go_timer = maxf(go_timer - delta, 0.0)

func _tick_respawn(delta: float) -> void:
	player.visible = false
	respawn_t -= delta
	if respawn_t > 0.0:
		return
	lives -= 1
	if lives <= 0:
		audio.play_music("")
		audio.sfx("derrota", 0.0)
		_set_mode(Mode.OVER)
		return
	_revive()

## Depois do descanso, a fase segue do mesmo ponto, com três vidas e metade dos pontos.
func _continue_here() -> void:
	lives = 3
	score /= 2
	continues += 1
	audio.play_music("musica_chefe" if boss else "musica_fase")
	_set_mode(Mode.PLAY)
	_revive()

func _revive() -> void:
	player.visible = true
	player.body.visible = true
	player.dead = false
	player.gone = false
	player.hp = player.max_hp
	player.meter = Player.METER_MAX
	player.world_z = 24.0
	player.height = 90.0
	player.vy = 0.0
	player.jump_speed = 0.0
	player.invuln = 2.5
	player.set_state(Actor.State.JUMP, "jump")
	for e in enemies:
		if not e is Boss and not e.dead:
			e.take_hit(player.world_x, 0, 160.0, true)

# --- ondas -------------------------------------------------------------

func _tick_waves() -> void:
	if not locked:
		if wave < Stage.WAVES.size() and cam_x >= float(Stage.WAVES[wave]["cam"]):
			var lines: Array = Stage.WAVES[wave].get("talk", [])
			if not lines.is_empty() and not wave in talked:
				talked.append(wave)
				_start_talk(lines, func() -> void: _set_mode(Mode.PLAY))
				return
			locked = true
			group = 0
			_spawn_group()
		elif wave == Stage.WAVES.size() and boss == null and cam_x >= Stage.BOSS_CAM - 1.0:
			locked = true
			_summon_boss()
		return
	if boss:
		return
	var groups: Array = Stage.WAVES[wave]["groups"]
	var alive := 0
	for e in enemies:
		if not e.dead:
			alive += 1
	if group < groups.size() and alive <= 1:
		_spawn_group()
	elif group >= groups.size() and enemies.is_empty():
		locked = false
		wave += 1
		go_timer = 2.6
		audio.sfx("vai", 0.0)

func _spawn_group() -> void:
	var list: Array = Stage.WAVES[wave]["groups"][group]
	for i in list.size():
		var side: String = list[i][1]
		var x := cam_x + VIEW_W + 18.0 + i * 14.0
		if side == "E":
			x = cam_x - 18.0 - i * 14.0
		elif side == "T":
			x = clampf(player.world_x + (i * 2 - 1) * 60.0, cam_x + 30.0, cam_x + VIEW_W - 30.0)
		var e := _add_enemy(list[i][0], x, list[i][2])
		if side == "T":
			e.height = 170.0 + i * 40.0
	group += 1

func _add_enemy(kind: String, x: float, z: float) -> Enemy:
	var e: Enemy = Boss.new() if kind == "sorvetao" else Enemy.new()
	e.setup(kind, x, z)
	e.landed.connect(_on_landed)
	world.add_child(e)
	enemies.append(e)
	return e

func _summon_boss() -> void:
	boss = _add_enemy("sorvetao", Stage.BOSS_CAM + 236.0, 26.0) as Boss
	boss.beam.connect(_on_beam)
	boss.call_scoops.connect(_on_scoops)
	boss.brain_freeze.connect(_on_freeze)
	player.set_state(Actor.State.IDLE, "idle")
	player.height = 0.0
	audio.play_music("musica_chefe")
	audio.sfx("alerta", 0.0)
	_start_talk(Stage.BOSS_TALK, func() -> void:
		boss.active = true
		_set_mode(Mode.PLAY))

func _on_beam(z: float, on: bool) -> void:
	beam_node.visible = z >= 0.0
	if on:
		audio.sfx("jato")
	elif z >= 0.0:
		audio.sfx("alerta", 0.0)

func _on_scoops() -> void:
	audio.sfx("invocar")
	var alive := enemies.size() - 1
	for i in mini(3 if boss.angry() else 2, 4 - alive):
		var e := _add_enemy("bolinha", clampf(boss.world_x + boss.facing * (46.0 + i * 16.0), cam_x + 14.0, cam_x + VIEW_W - 14.0), 8.0 + i * 17.0)
		e.height = 26.0
		e.vy = 120.0
		_stars(e.world_x, e.feet_y() - 20.0, e.z_index, 4)

func _on_freeze() -> void:
	audio.sfx("quebra")
	_stars(boss.world_x, boss.feet_y() - 80.0, boss.z_index, 14)

func _assign_tokens() -> void:
	var ready: Array[Enemy] = []
	for e in enemies:
		e.has_token = e.state == Actor.State.ATTACK
		if not e.is_busy() and not e is Boss:
			ready.append(e)
	ready.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return absf(a.world_x - player.world_x) + a.cooldown * 40.0 < absf(b.world_x - player.world_x) + b.cooldown * 40.0)
	for i in mini(ATTACKERS_LATE if wave >= 3 else ATTACKERS_EARLY, ready.size()):
		ready[i].has_token = true

func _separate(delta: float) -> void:
	for i in enemies.size():
		for j in range(i + 1, enemies.size()):
			var a := enemies[i]
			var b := enemies[j]
			if a is Boss or b is Boss or a.is_busy() or b.is_busy():
				continue
			if absf(a.world_x - b.world_x) < 16.0 and absf(a.world_z - b.world_z) < 7.0:
				var push := (1.0 if a.world_z >= b.world_z else -1.0) * 22.0 * delta
				a.world_z += push
				b.world_z -= push
				a.clamp_depth()
				b.clamp_depth()

# --- golpes ------------------------------------------------------------

func _touches(a: Actor, b: Actor) -> bool:
	if b in a.already_hit or not b.can_be_hit():
		return false
	var tol := float(a.move.get("z_tol", Actor.Z_TOL))
	if b is Boss:
		tol += 6.0
	return absf(a.world_z - b.world_z) <= tol and a.attack_box().intersects(b.hurt_box())

func _resolve_hits() -> void:
	if player.attack_active():
		for e in enemies:
			if _touches(player, e):
				_player_hits(e)
		_hit_props()
	for e in enemies:
		if e.attack_active() and _touches(e, player):
			e.already_hit.append(player)
			_hurt_player(e.world_x, e.move)

func _player_hits(e: Enemy) -> void:
	var m := player.move
	player.already_hit.append(e)
	e.take_hit(player.world_x, m["dmg"], m["knock"], m["launch"])
	hits += 1
	best_hits = maxi(best_hits, hits)
	hits_timer = 1.6
	last_enemy = e
	last_enemy_t = 2.5
	if player.anim != "spin":
		player.meter = mini(player.meter + 1, Player.METER_MAX)
	var x := (player.world_x + e.world_x) * 0.5 + player.facing * 8.0
	var y := e.feet_y() - e.height - e.body_height * 0.6
	_impact(x, y, e.z_index, m.get("heavy", false), m["sound"])
	_drops(x, y, e.z_index, 5 if m.get("heavy", false) else 2)
	if e.dead:
		score += e.score_value() + hits * 10
		if player.anim == "slam" and e.info.get("cures", false):
			_pop_arm(e)
		if e is Boss:
			_boss_down()

func _hurt_player(from_x: float, m: Dictionary) -> void:
	player.take_hit(from_x, m["dmg"], m["knock"], m["launch"])
	hits = 0
	_impact(player.world_x, player.feet_y() - player.height - 26.0, player.z_index, m.get("heavy", false), m["sound"])
	audio.sfx("dor")

func _beam_hits() -> void:
	if absf(player.world_z - boss.beam_z) > Boss.BEAM_Z_TOL or player.height > 24.0 or not player.can_be_hit():
		return
	if signf(player.world_x - boss.world_x) == float(boss.facing):
		_hurt_player(boss.world_x, {"dmg": 2, "knock": 120.0, "launch": true, "sound": "jato", "heavy": true})

func _update_beam() -> void:
	if not beam_node.visible or boss == null:
		return
	var y := Actor.FRONT_Y - boss.beam_z * Actor.DEPTH
	var x0 := boss.world_x + boss.facing * 14.0
	var x1 := cam_x + VIEW_W + 20.0 if boss.facing > 0 else cam_x - 20.0
	var r := Boss.BEAM_Z_TOL * Actor.DEPTH
	if boss.beam_on:
		var top := boss.feet_y() - 47.0
		beam_node.polygon = PackedVector2Array([Vector2(x0, top), Vector2(x0 + boss.facing * 26.0, y - r - 12.0), Vector2(x1, y - r - 10.0), Vector2(x1, y + r), Vector2(x0 + boss.facing * 20.0, y + r), Vector2(x0, top + 9.0)])
		beam_node.color = Color("ff9cc4") if int(boss.state_t * 30.0) % 2 == 0 else Color("ffd0e2")
		if int(boss.state_t * 60.0) % 3 == 0:
			_drops(randf_range(minf(x0, x1), maxf(x0, x1)), y - 6.0, int(y) + 2, 1)
		beam_node.z_index = int(y) - 1
	else:
		beam_node.polygon = PackedVector2Array([Vector2(x0, y - r), Vector2(x1, y - r), Vector2(x1, y + r), Vector2(x0, y + r)])
		beam_node.color = Color("e0544c", 0.55 if int(boss.state_t * 10.0) % 2 == 0 else 0.2)
		beam_node.z_index = 0

func _boss_down() -> void:
	beam_node.visible = false
	for e in enemies:
		if not e is Boss and not e.dead:
			e.take_hit(boss.world_x, 99, 140.0, true)
	audio.play_music("")
	hitstop = 0.35
	shake = 6.0
	_set_mode(Mode.ENDING)
	for e in enemies:
		if not e is Boss:
			_cure(e)
			e.queue_free()
	enemies = [boss]

func _finish_stage() -> void:
	score += lives * 1000
	audio.sfx("vitoria", 0.0)
	_set_mode(Mode.CLEAR)

func _impact(x: float, y: float, z: int, heavy: bool, sound: String) -> void:
	hitstop = 0.11 if heavy else 0.055
	shake = maxf(shake, 4.0 if heavy else 1.5)
	audio.sfx(sound)
	_strip("fx_hit", x, y, z + 2, 22.0)
	if heavy:
		_strip("fx_slam", x, y + 18.0, z + 1, 18.0)
	_stars(x, y, z, 5 if heavy else 2)

func _bury() -> void:
	var kept: Array[Enemy] = []
	for e in enemies:
		if e.gone:
			_cure(e)
			e.queue_free()
		else:
			kept.append(e)
	enemies = kept

func _on_isis_attack(a: Actor) -> void:
	audio.sfx(a.move["swing"])
	if a.anim == "spin":
		flor.howl(player)
		_strip("fx_howl", player.world_x, player.feet_y() - 14.0, player.z_index + 3, 13.0)

func _on_landed(a: Actor) -> void:
	audio.sfx("pouso")
	_strip("fx_dust", a.world_x, a.feet_y() - 3.0, a.z_index + 1, 14.0)

# --- caixas e itens ------------------------------------------------

func _add_prop(x: float, z: float, item: String) -> void:
	var s := Sheets.sprite("prop_caixa")
	var y := Actor.FRONT_Y - z * Actor.DEPTH
	s.position = Vector2(x, y - 10.0)
	s.z_index = int(y)
	world.add_child(s)
	props.append({"node": s, "x": x, "z": z, "hp": 2, "item": item})

func _hit_props() -> void:
	for p in props:
		if p["hp"] <= 0 or p in player.already_hit:
			continue
		var box := Rect2(float(p["x"]) - 10.0, -34.0, 20.0, 34.0)
		if absf(player.world_z - float(p["z"])) > 13.0 or not player.attack_box().intersects(box):
			continue
		player.already_hit.append(p)
		p["hp"] -= 2 if player.move.get("heavy", false) else 1
		var node: Sprite2D = p["node"]
		node.frame = 1 if p["hp"] > 0 else 2
		_impact(p["x"], node.position.y - 6.0, node.z_index, false, "quebra")
		if p["hp"] <= 0:
			score += 50
			_add_item(p["item"], p["x"], p["z"])

func _add_item(kind: String, x: float, z: float) -> void:
	var s := Sheets.sprite("item_" + kind)
	world.add_child(s)
	items.append({"node": s, "kind": kind, "x": x + 16.0, "z": maxf(z - 12.0, 2.0), "h": 24.0, "v": 120.0})

func _tick_items(delta: float) -> void:
	for it in items.duplicate():
		it["v"] -= 500.0 * delta
		it["h"] = maxf(it["h"] + it["v"] * delta, 0.0)
		var node: Sprite2D = it["node"]
		var y := Actor.FRONT_Y - float(it["z"]) * Actor.DEPTH
		node.position = Vector2(it["x"], roundf(y - 7.0 - float(it["h"])))
		node.z_index = int(y)
		var close: bool = absf(player.world_x - it["x"]) < 15.0 and absf(player.world_z - it["z"]) < 11.0
		if close and it["h"] <= 0.0 and player.height < 10.0 and not player.dead:
			if it["kind"] == "maca":
				player.hp = mini(player.hp + 6, player.max_hp)
			else:
				player.meter = Player.METER_MAX
			score += 200
			audio.sfx("pega", 0.0)
			node.queue_free()
			items.erase(it)

# --- efeitos -----------------------------------------------------------

func _add_fx(sheet: String, x: float, y: float, z: int, data: Dictionary) -> Dictionary:
	var s := Sheets.sprite(sheet)
	s.position = Vector2(roundf(x), roundf(y))
	s.z_index = z
	world.add_child(s)
	var f := {"node": s, "x": x, "y": y, "t": 0.0, "fps": 0.0, "life": 1.0, "vx": 0.0, "vy": 0.0, "g": 0.0}
	f.merge(data, true)
	fx.append(f)
	return f

func _strip(sheet: String, x: float, y: float, z: int, fps: float) -> void:
	_add_fx(sheet, x, y, z, {"fps": fps, "life": float(Sheets.meta(sheet)["cols"]) / fps})

func _drops(x: float, y: float, z: int, n: int) -> void:
	for i in n:
		_add_fx("fx_drop", x, y, z + 1, {"fps": 5.0, "life": randf_range(0.35, 0.6), "vx": randf_range(-80.0, 80.0), "vy": randf_range(-120.0, -20.0), "g": 420.0})

## O braço do zumbi sai voando e volta no lugar quando ele é curado.
func _pop_arm(e: Enemy) -> void:
	_add_fx("fx_braco", e.world_x, e.feet_y() - e.body_height * 0.7, e.z_index + 2, {"fps": 14.0, "life": 0.9, "vx": -e.facing * randf_range(50.0, 90.0), "vy": -190.0, "g": 460.0})

## Zumbi derrotado volta ao normal e comemora; bolinha de sorvete só derrete.
func _cure(e: Enemy) -> void:
	_puff(e.world_x, e.feet_y() - 16.0, e.z_index, 6)
	if not e.info.get("cures", false):
		return
	var happy := Actor.new()
	happy.half_width = e.half_width
	world.add_child(happy)
	happy.build(e.kind, e.world_x, e.world_z)
	happy.facing = 1 if player.world_x > e.world_x else -1
	happy.play("cured")
	cured.append(happy)
	rescued += 1
	_add_fx("fx_heart", e.world_x, e.feet_y() - e.body_height - 14.0, 500, {"fps": 5.0, "life": 1.3, "vy": -14.0})

func _tick_cured(delta: float) -> void:
	for a in cured.duplicate():
		a.anim_t += delta
		a.state_t += delta
		a.sync_view()
		if a.state_t > 1.5:
			_strip("fx_dust", a.world_x, a.feet_y() - 10.0, a.z_index + 1, 12.0)
			a.queue_free()
			cured.erase(a)

func _flor_bites(e: Enemy) -> void:
	flor.bite_target = null
	if not e.can_be_hit() or e is Boss and e.state != Actor.State.STUN:
		return
	e.take_hit(flor.world_x, 1, 60.0, false)
	last_enemy = e
	last_enemy_t = 2.0
	_strip("fx_hit", e.world_x, e.feet_y() - e.body_height * 0.4, e.z_index + 2, 26.0)
	audio.sfx("latido")
	if e.dead:
		score += e.score_value()
		if e is Boss:
			_boss_down()

func _stars(x: float, y: float, z: int, n: int) -> void:
	for i in n:
		_add_fx("fx_star", x, y, z + 1, {"fps": randf_range(8.0, 16.0), "life": randf_range(0.5, 1.0), "vx": randf_range(-90.0, 90.0), "vy": randf_range(-150.0, -40.0), "g": 260.0})

func _puff(x: float, y: float, z: int, stars: int) -> void:
	audio.sfx("cura", 0.1)
	_strip("fx_boom", x, y, z + 2, 14.0)
	_stars(x, y, z, stars)

func _tick_fx(delta: float) -> void:
	for f in fx.duplicate():
		f["t"] += delta
		var node: Sprite2D = f["node"]
		if f["t"] >= f["life"]:
			node.queue_free()
			fx.erase(f)
			continue
		f["vy"] += f["g"] * delta
		f["x"] += f["vx"] * delta
		f["y"] += f["vy"] * delta
		node.position = Vector2(roundf(f["x"]), roundf(f["y"]))
		node.frame = int(f["t"] * f["fps"]) % node.hframes

func _update_camera(delta: float) -> void:
	if not locked:
		var target := clampf(player.world_x - 130.0, 0.0, Stage.WIDTH - VIEW_W)
		if wave < Stage.WAVES.size():
			target = minf(target, float(Stage.WAVES[wave]["cam"]))
		# A câmera só avança, como nos fliperamas.
		if target > cam_x:
			cam_x = minf(lerpf(cam_x, target, minf(1.0, delta * 5.0)) + 4.0 * delta, target)
	shake = maxf(shake - delta * 14.0, 0.0)
	# O tremor nunca mostra a borda do cenário: só empurra para baixo e respeita as pontas da fase.
	var jolt := Vector2(roundf(randf_range(-shake, shake)), roundf(randf_range(0.0, shake)))
	world.position = Vector2(-roundf(cam_x * 2.0) * 0.5, 0) + jolt
	world.position.x = clampf(world.position.x, VIEW_W - Stage.WIDTH, 0.0)
	sky.region_rect = Rect2(roundf(cam_x * 0.1), 0, 660, 260)
	far.position.x = -roundf(cam_x * 0.29 * 2.0) * 0.5
	front.region_rect = Rect2(roundf(cam_x * 1.3 * 2.0), 0, 660, 110)
