extends Node2D

const VIEW_W := 320.0
const LEVEL_W := 920.0
const LOCKS := [210.0, 520.0]

var player: Actor
var enemies: Array[Actor] = []
var cam_x: float = 0.0
var locked: bool = false
var lock_index: int = 0
var wave_alive: int = 0
var go_timer: float = 0.0
var hitstop: float = 0.0
var shake: float = 0.0
var cleared: bool = false
var token_enemy: Actor = null

var bg_far: Node2D
var bg_mid: Node2D
var actors_root: Node2D
var fx_root: Node2D
var hud: CanvasLayer
var hp_label: Label
var msg_label: Label
var go_sprite: Sprite2D
var sfx_player: AudioStreamPlayer
var music_player: AudioStreamPlayer

func _exit_tree() -> void:
	if music_player:
		music_player.stop()
	if sfx_player:
		sfx_player.stop()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actors_root = Node2D.new()
	fx_root = Node2D.new()
	add_child(actors_root)
	add_child(fx_root)
	_build_background()
	_build_hud()
	player = Actor.new()
	player.setup(Actor.Kind.PLAYER, 48.0, 22.0)
	actors_root.add_child(player)
	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	music_player = AudioStreamPlayer.new()
	music_player.stream = _music_loop()
	music_player.volume_db = -10.0
	add_child(music_player)
	music_player.play()
	_set_msg("RELAY DECK")

func _build_background() -> void:
	bg_far = Node2D.new()
	bg_mid = Node2D.new()
	add_child(bg_far)
	add_child(bg_mid)
	move_child(bg_far, 0)
	move_child(bg_mid, 1)
	var sky := ColorRect.new()
	sky.color = Color("1a1030")
	sky.size = Vector2(LEVEL_W + 320, 180)
	sky.position = Vector2(-40, 0)
	bg_far.add_child(sky)
	for i in 18:
		var star := ColorRect.new()
		star.color = Color("7af0e4") if i % 3 == 0 else Color("f0d36a")
		star.size = Vector2(1, 1)
		star.position = Vector2(i * 54.0, 10 + (i * 13) % 40)
		bg_far.add_child(star)
	for i in 10:
		var tower := ColorRect.new()
		tower.color = Color("2a1c48")
		tower.size = Vector2(28 + (i % 3) * 8, 50 + (i % 4) * 10)
		tower.position = Vector2(i * 96.0, 58)
		bg_mid.add_child(tower)
		var lamp := ColorRect.new()
		lamp.color = Color("d24b8a")
		lamp.size = Vector2(4, 4)
		lamp.position = tower.position + Vector2(8, 8)
		bg_mid.add_child(lamp)
	var floor_rect := ColorRect.new()
	floor_rect.color = Color("5a4036")
	floor_rect.size = Vector2(LEVEL_W + 40, 70)
	floor_rect.position = Vector2(-20, 110)
	add_child(floor_rect)
	move_child(floor_rect, 2)
	for i in 24:
		var seam := ColorRect.new()
		seam.color = Color("2a1e1c")
		seam.size = Vector2(LEVEL_W, 1)
		seam.position = Vector2(0, 116 + i * 2)
		add_child(seam)
		move_child(seam, 3)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	hp_label = Label.new()
	hp_label.position = Vector2(6, 4)
	hp_label.add_theme_color_override("font_color", Color("f4f7ff"))
	hp_label.add_theme_font_size_override("font_size", 8)
	hud.add_child(hp_label)
	msg_label = Label.new()
	msg_label.position = Vector2(6, 166)
	msg_label.add_theme_color_override("font_color", Color("7af0e4"))
	msg_label.add_theme_font_size_override("font_size", 8)
	hud.add_child(msg_label)
	go_sprite = Sprite2D.new()
	go_sprite.texture = Art.texture_from(Art.arrow())
	go_sprite.position = Vector2(292, 90)
	go_sprite.visible = false
	go_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hud.add_child(go_sprite)

func _physics_process(delta: float) -> void:
	if hitstop > 0.0:
		hitstop -= delta
		_update_camera(delta)
		_update_hud()
		return

	var move := Vector2.ZERO
	if Input.is_action_pressed("move_left"):
		move.x -= 1.0
	if Input.is_action_pressed("move_right"):
		move.x += 1.0
	if Input.is_action_pressed("move_up"):
		move.y += 1.0
	if Input.is_action_pressed("move_down"):
		move.y -= 1.0
	if move.length() > 1.0:
		move = move.normalized()

	var jump_pressed := Input.is_action_just_pressed("jump")
	var attack_pressed := Input.is_action_just_pressed("attack")
	if jump_pressed:
		_play(Sfx.jump())
	if attack_pressed:
		_play(Sfx.swing())

	player.tick(delta, move, jump_pressed, attack_pressed)
	player.world_x = clamp(player.world_x, cam_x + 12.0, min(cam_x + VIEW_W - 12.0, LEVEL_W - 12.0))

	_assign_token()
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.dead and not enemy.visible:
			continue
		_tick_enemy(enemy, delta)

	_resolve_hits()
	_cleanup_dead()
	_update_waves()
	_update_camera(delta)
	_update_fx(delta)
	_update_hud()

	if go_timer > 0.0:
		go_timer -= delta
		go_sprite.visible = int(go_timer * 8.0) % 2 == 0
		if go_timer <= 0.0:
			go_sprite.visible = false

func _tick_enemy(enemy: Actor, delta: float) -> void:
	if enemy.speed <= 0.0 or enemy.is_downed() or enemy.state == Actor.State.HURT:
		enemy.tick(delta, Vector2.ZERO, false, false)
		return
	var dx := player.world_x - enemy.world_x
	var dz := player.world_z - enemy.world_z
	var move := Vector2.ZERO
	var want_attack := false
	if enemy.has_token and not player.is_downed():
		if abs(dz) > 3.0:
			move.y = sign(dz)
		if abs(dx) > 18.0:
			move.x = sign(dx)
		elif abs(dz) <= Actor.Z_TOL and enemy.state != Actor.State.ATTACK:
			want_attack = enemy.anim_t > 0.35
			if want_attack:
				enemy.anim_t = 0.0
	else:
		# circle and wait
		move.x = sign(dx) * 0.35
		move.y = sin(enemy.anim_t * 2.0 + enemy.world_x) * 0.6
		if abs(dx) < 36.0:
			move.x = -sign(dx)
	if move.length() > 1.0:
		move = move.normalized()
	enemy.tick(delta, move, false, want_attack)
	enemy.world_x = clamp(enemy.world_x, 8.0, LEVEL_W - 8.0)

func _assign_token() -> void:
	var living: Array[Actor] = []
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead and not enemy.is_downed():
			living.append(enemy)
			enemy.has_token = false
	if living.is_empty():
		token_enemy = null
		return
	living.sort_custom(func(a: Actor, b: Actor) -> bool:
		return abs(a.world_x - player.world_x) < abs(b.world_x - player.world_x)
	)
	token_enemy = living[0]
	token_enemy.has_token = true

func _resolve_hits() -> void:
	if player.attack_active():
		var box := player.attack_box()
		for enemy in enemies:
			if not is_instance_valid(enemy) or not enemy.can_be_hit():
				continue
			if abs(player.world_z - enemy.world_z) > Actor.Z_TOL:
				continue
			if box.intersects(enemy.hurt_box()):
				player.hit_applied = true
				var finisher := player.attack_step >= 3
				enemy.take_hit(player.world_x, 1, 18.0 if finisher else 8.0, finisher)
				_impact(enemy.world_x, enemy.feet_y() - 18.0, finisher)
				break
	for enemy in enemies:
		if not is_instance_valid(enemy) or not enemy.attack_active():
			continue
		if not player.can_be_hit():
			continue
		if abs(player.world_z - enemy.world_z) > Actor.Z_TOL:
			continue
		if enemy.attack_box().intersects(player.hurt_box()):
			enemy.hit_applied = true
			player.take_hit(enemy.world_x, 1, 10.0, false)
			_impact(player.world_x, player.feet_y() - 18.0, false)
			_play(Sfx.hurt())

func _impact(x: float, y: float, heavy: bool) -> void:
	hitstop = 0.07 if heavy else 0.05
	shake = 3.0 if heavy else 1.6
	_play(Sfx.hit())
	var spark := Sprite2D.new()
	spark.texture = Art.texture_from(Art.spark(0))
	spark.position = Vector2(x, y)
	spark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spark.set_meta("life", 0.16)
	spark.set_meta("kind", "spark")
	fx_root.add_child(spark)
	var dust := Sprite2D.new()
	dust.texture = Art.texture_from(Art.dust(0))
	dust.position = Vector2(x, y + 16)
	dust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dust.set_meta("life", 0.22)
	dust.set_meta("kind", "dust")
	fx_root.add_child(dust)

func _update_fx(delta: float) -> void:
	for child in fx_root.get_children():
		var life: float = child.get_meta("life") - delta
		child.set_meta("life", life)
		if life <= 0.0:
			child.queue_free()
		elif child.get_meta("kind") == "spark":
			child.modulate.a = clamp(life / 0.16, 0.0, 1.0)
		else:
			child.position.y -= 8.0 * delta

func _cleanup_dead() -> void:
	var kept: Array[Actor] = []
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		if enemy.dead and not enemy.visible:
			enemy.queue_free()
			wave_alive = max(wave_alive - 1, 0)
		else:
			kept.append(enemy)
	enemies = kept

func _update_waves() -> void:
	if cleared:
		return
	if not locked and lock_index < LOCKS.size() and player.world_x >= LOCKS[lock_index]:
		locked = true
		cam_x = LOCKS[lock_index] - 40.0
		_spawn_wave(lock_index)
		_set_msg("WAVE %d" % (lock_index + 1))
	if locked and wave_alive <= 0:
		locked = false
		lock_index += 1
		go_timer = 1.6
		_play(Sfx.go())
		_set_msg("GO")
		if lock_index >= LOCKS.size():
			cleared = true
			_play(Sfx.clear())
			_set_msg("DECK CLEAR")

func _spawn_wave(index: int) -> void:
	var specs: Array = []
	if index == 0:
		specs = [
			[Actor.Kind.BRAWLER, cam_x + 280.0, 16.0],
			[Actor.Kind.BRAWLER, cam_x + 300.0, 32.0],
		]
	else:
		specs = [
			[Actor.Kind.BRAWLER, cam_x + 280.0, 14.0],
			[Actor.Kind.RUNNER, cam_x - 20.0, 28.0],
			[Actor.Kind.BRAWLER, cam_x + 300.0, 34.0],
		]
	wave_alive = specs.size()
	for spec in specs:
		var enemy := Actor.new()
		enemy.setup(spec[0], spec[1], spec[2])
		actors_root.add_child(enemy)
		enemies.append(enemy)

func _update_camera(delta: float) -> void:
	if not locked:
		var target := clampf(player.world_x - 110.0, 0.0, LEVEL_W - VIEW_W)
		cam_x = lerp(cam_x, target, min(1.0, delta * 6.0))
	var shake_x := 0.0
	var shake_y := 0.0
	if shake > 0.0:
		shake = max(shake - delta * 12.0, 0.0)
		shake_x = randf_range(-shake, shake)
		shake_y = randf_range(-shake, shake)
	position = Vector2(-cam_x + shake_x, shake_y)
	bg_far.position = Vector2(cam_x * 0.75, 0)
	bg_mid.position = Vector2(cam_x * 0.4, 0)

func _update_hud() -> void:
	hp_label.text = "NIA  %d/%d" % [max(player.hp, 0), player.max_hp]
	if player.hp <= 0 and player.dead:
		_set_msg("DOWN  -  R TO RETRY")
		if Input.is_physical_key_pressed(KEY_R):
			get_tree().reload_current_scene()

func _set_msg(text: String) -> void:
	msg_label.text = text

func _play(stream: AudioStreamWAV) -> void:
	sfx_player.stream = stream
	sfx_player.play()

func _music_loop() -> AudioStreamWAV:
	var rate := 22050
	var notes := [196.0, 233.0, 262.0, 311.0, 262.0, 233.0, 196.0, 175.0]
	var step := int(rate * 0.18)
	var data := PackedByteArray()
	data.resize(step * notes.size() * 2)
	var cursor := 0
	for note in notes:
		var freq: float = note
		for i in step:
			var t := float(i) / float(rate)
			var env := 0.7 if i < step - 400 else float(step - i) / 400.0
			var phase := fmod(t * freq, 1.0)
			var s := 0.55 if phase < 0.5 else -0.55
			var bass_phase := fmod(t * (freq * 0.5), 1.0)
			s += 0.25 if bass_phase < 0.5 else -0.25
			var sample := int(clampf(s * env * 0.18, -1.0, 1.0) * 32767.0)
			data[cursor] = sample & 0xFF
			data[cursor + 1] = (sample >> 8) & 0xFF
			cursor += 2
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = step * notes.size()
	stream.data = data
	return stream
