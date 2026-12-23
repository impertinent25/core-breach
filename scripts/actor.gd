class_name Actor
extends Node2D

enum Kind { PLAYER, BRAWLER, RUNNER }
enum State { IDLE, WALK, JUMP, ATTACK, HURT, DOWN, WAKE }

const Z_MIN := 6.0
const Z_MAX := 42.0
const GROUND := 156.0
const DEPTH := 0.78
const Z_TOL := 9.0
const GRAVITY := 480.0

var kind: Kind = Kind.PLAYER
var state: State = State.IDLE
var facing: int = 1
var world_x: float = 40.0
var world_z: float = 22.0
var height: float = 0.0
var vy: float = 0.0
var hp: int = 8
var max_hp: int = 8
var invuln: float = 0.0
var state_t: float = 0.0
var attack_step: int = 0
var combo_queued: bool = false
var hit_applied: bool = false
var anim_t: float = 0.0
var dead: bool = false
var has_token: bool = false
var speed: float = 62.0
var depth_speed: float = 42.0

var body: Sprite2D
var shadow: Sprite2D
var frames: Dictionary = {}

func setup(p_kind: Kind, x: float, z: float) -> void:
	kind = p_kind
	world_x = x
	world_z = z
	if kind == Kind.PLAYER:
		max_hp = 8
		speed = 68.0
	elif kind == Kind.BRAWLER:
		max_hp = 4
		speed = 34.0
		facing = -1
	else:
		max_hp = 2
		speed = 58.0
		facing = -1
	hp = max_hp
	shadow = Sprite2D.new()
	shadow.texture = Art.texture_from(Art.shadow())
	shadow.centered = true
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(shadow)
	body = Sprite2D.new()
	body.centered = true
	body.offset = Vector2(0, -20)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(body)
	_cache_frames()
	_sync_view()

func _cache_frames() -> void:
	var poses := ["idle", "walk", "attack", "hurt", "jump", "down"]
	for pose in poses:
		var list: Array = []
		var count := 4 if pose == "walk" else 2
		for i in count:
			if kind == Kind.PLAYER:
				list.append(Art.texture_from(Art.hero_frame(pose, i)))
			else:
				var label := "brawler" if kind == Kind.BRAWLER else "runner"
				list.append(Art.texture_from(Art.enemy_frame(label, pose, i)))
		frames[pose] = list

func feet_y() -> float:
	return GROUND - world_z * DEPTH

func is_downed() -> bool:
	return state == State.DOWN or state == State.WAKE or dead

func can_be_hit() -> bool:
	return invuln <= 0.0 and not dead and state != State.DOWN and state != State.WAKE

func hurt_box() -> Rect2:
	var fy := feet_y() - height
	return Rect2(world_x - 7.0, fy - 36.0, 14.0, 36.0)

func attack_box() -> Rect2:
	var reach := 16.0 if attack_step < 3 else 20.0
	var fy := feet_y() - height
	var x := world_x + (4.0 if facing > 0 else -4.0 - reach)
	return Rect2(x, fy - 28.0, reach, 18.0)

func attack_active() -> bool:
	if state != State.ATTACK or hit_applied:
		return false
	var start := 0.07
	var finish := 0.16 if attack_step < 3 else 0.2
	return state_t >= start and state_t <= finish

func request_attack() -> void:
	if state == State.ATTACK and attack_step < 3 and state_t > 0.12:
		combo_queued = true
		return
	if state == State.IDLE or state == State.WALK or state == State.JUMP:
		_begin_attack(1)

func _begin_attack(step: int) -> void:
	state = State.ATTACK
	attack_step = step
	state_t = 0.0
	hit_applied = false
	combo_queued = false

func take_hit(from_x: float, damage: int, knock: float, launch: bool) -> void:
	if not can_be_hit():
		return
	hp -= damage
	facing = -1 if from_x > world_x else 1
	invuln = 0.18
	if hp <= 0 or launch:
		state = State.DOWN
		state_t = 0.0
		height = 0.0
		vy = 0.0
		world_x += knock * (-facing)
		if hp <= 0:
			dead = true
	else:
		state = State.HURT
		state_t = 0.0
		world_x += knock * 0.45 * (-facing)

func tick(delta: float, move: Vector2, jump_pressed: bool, attack_pressed: bool) -> void:
	if dead and state != State.DOWN:
		return
	anim_t += delta
	invuln = max(invuln - delta, 0.0)
	state_t += delta

	if state == State.DOWN:
		height = 0.0
		if state_t > 0.7:
			if dead:
				visible = false
			elif kind == Kind.PLAYER:
				state = State.WAKE
				state_t = 0.0
				invuln = 0.7
			else:
				state = State.WAKE
				state_t = 0.0
				invuln = 0.45
		_sync_view()
		return

	if state == State.WAKE:
		if state_t > 0.28:
			state = State.IDLE
		_sync_view()
		return

	if state == State.HURT:
		if state_t > 0.22:
			state = State.IDLE
		_apply_air(delta)
		_sync_view()
		return

	if attack_pressed:
		request_attack()

	if state == State.ATTACK:
		var dur := 0.26 if attack_step < 3 else 0.34
		if combo_queued and state_t >= dur - 0.08 and attack_step < 3:
			_begin_attack(attack_step + 1)
		elif state_t >= dur:
			state = State.IDLE
			attack_step = 0
		_apply_air(delta)
		_sync_view()
		return

	if jump_pressed and height <= 0.0 and state != State.JUMP:
		vy = 150.0
		state = State.JUMP
		height = 0.1

	var moving := move.length() > 0.1
	if height <= 0.0:
		if moving:
			state = State.WALK
			world_x += move.x * speed * delta
			world_z = clamp(world_z + move.y * depth_speed * delta, Z_MIN, Z_MAX)
			if abs(move.x) > 0.1:
				facing = 1 if move.x > 0.0 else -1
		else:
			state = State.IDLE
	else:
		world_x += move.x * speed * 0.7 * delta
		world_z = clamp(world_z + move.y * depth_speed * 0.5 * delta, Z_MIN, Z_MAX)
		if abs(move.x) > 0.1:
			facing = 1 if move.x > 0.0 else -1

	_apply_air(delta)
	world_z = clamp(world_z, Z_MIN, Z_MAX)
	_sync_view()

func _apply_air(delta: float) -> void:
	if height > 0.0 or vy > 0.0:
		vy -= GRAVITY * delta
		height += vy * delta
		if height <= 0.0:
			height = 0.0
			vy = 0.0
			if state == State.JUMP:
				state = State.IDLE

func _sync_view() -> void:
	var fy := feet_y()
	position = Vector2(world_x, fy - height)
	shadow.position = Vector2(0, height)
	shadow.modulate.a = 0.7 if height < 2.0 else 0.35
	z_index = int(world_z)
	var pose := "idle"
	match state:
		State.WALK:
			pose = "walk"
		State.ATTACK:
			pose = "attack"
		State.HURT:
			pose = "hurt"
		State.JUMP:
			pose = "jump"
		State.DOWN, State.WAKE:
			pose = "down"
	var list: Array = frames.get(pose, frames["idle"])
	var idx := int(anim_t * 8.0) % list.size()
	body.texture = list[idx]
	body.flip_h = facing < 0
	if invuln > 0.0 and int(anim_t * 20.0) % 2 == 0:
		body.modulate = Color(1, 1, 1, 0.45)
	else:
		body.modulate = Color.WHITE
