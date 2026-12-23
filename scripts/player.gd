class_name Player
extends Actor
## Isis: soco, chute, marretada, voadora e o especial com o uivo da Maria Flor.

const MOVES := {
	"jab": {"anim": "jab", "from": 1, "to": 2, "reach": 36.0, "dmg": 1, "knock": 60.0, "launch": false, "step": 26.0, "sound": "soco", "swing": "vento"},
	"kick": {"anim": "kick", "from": 1, "to": 2, "reach": 36.0, "top": 34.0, "dmg": 1, "knock": 80.0, "launch": false, "step": 34.0, "sound": "chute", "swing": "vento"},
	"slam": {"anim": "slam", "from": 2, "to": 3, "reach": 48.0, "top": 54.0, "tall": 56.0, "dmg": 3, "knock": 150.0, "launch": true, "step": 46.0, "z_tol": 15.0, "sound": "marreta", "swing": "vento_forte", "heavy": true},
	"air": {"anim": "airkick", "from": 1, "to": 2, "reach": 34.0, "top": 34.0, "tall": 44.0, "dmg": 2, "knock": 130.0, "launch": true, "step": 0.0, "sound": "chute", "swing": "vento"},
	"spin": {"anim": "spin", "from": 0, "to": 7, "reach": 105.0, "around": true, "dmg": 4, "knock": 190.0, "launch": true, "step": 0.0, "z_tol": 60.0, "sound": "marreta", "swing": "uivo", "heavy": true},
}
const CHAIN := ["jab", "kick", "slam"]
const METER_MAX := 20

var meter: int = 0
var combo_step: int = 0
var combo_window: float = 0.0
var attack_buffer: float = 0.0
var jump_speed: float = 0.0
var hurt_chain: int = 0

func setup(x: float, z: float) -> void:
	max_hp = 16
	speed = 84.0
	build("isis", x, z)

func wake_invuln() -> float:
	return 1.1

func take_hit(from_x: float, damage: int, knock: float, launch: bool) -> void:
	hurt_chain += 1
	combo_step = 0
	# Depois de três golpes seguidos ela cai, para não ficar presa no canto.
	var fall := launch or hurt_chain >= 3
	if fall:
		hurt_chain = 0
	super.take_hit(from_x, damage, knock, fall)
	if not fall:
		invuln = 0.3

func tick(delta: float, dir: Vector2, jump: bool, attack: bool, special: bool) -> void:
	attack_buffer = 0.2 if attack else maxf(attack_buffer - delta, 0.0)
	combo_window = maxf(combo_window - delta, 0.0)
	if state_t > 1.0:
		hurt_chain = 0
	if tick_common(delta):
		clamp_depth()
		return
	if special and meter >= METER_MAX and height <= 0.0:
		meter = 0
		invuln = 0.6
		start_move(MOVES["spin"])

	match state:
		State.ATTACK:
			_tick_attack(delta, dir)
		State.JUMP:
			_tick_air(delta, dir)
		_:
			_tick_ground(delta, dir, jump)
	clamp_depth()

func _tick_ground(delta: float, dir: Vector2, jump: bool) -> void:
	if attack_buffer > 0.0:
		attack_buffer = 0.0
		_chain_attack(dir)
		return
	if jump:
		vy = 212.0
		height = 0.1
		jump_speed = dir.x * speed * 1.15
		set_state(State.JUMP, "jump")
		return
	if dir.length() > 0.1:
		world_x += dir.x * speed * delta
		world_z += dir.y * depth_speed * delta
		if absf(dir.x) > 0.1:
			facing = 1 if dir.x > 0.0 else -1
		state = State.WALK
		play("walk")
	else:
		state = State.IDLE
		play("idle")

func _chain_attack(dir: Vector2) -> void:
	if absf(dir.x) > 0.1:
		facing = 1 if dir.x > 0.0 else -1
	if combo_window <= 0.0:
		combo_step = 0
	start_move(MOVES[CHAIN[combo_step]])
	combo_step = (combo_step + 1) % CHAIN.size()

func _tick_attack(delta: float, dir: Vector2) -> void:
	if height > 0.0:
		_fall(delta, dir)
		return
	if anim == "spin":
		world_x += dir.x * speed * 0.8 * delta
		world_z += dir.y * depth_speed * 0.8 * delta
	elif frame_index() <= int(move["to"]):
		world_x += facing * float(move["step"]) * delta
	var can_cancel := frame_index() > int(move["to"]) and anim in ["jab", "kick"]
	if can_cancel and attack_buffer > 0.0:
		attack_buffer = 0.0
		combo_window = 0.1
		_chain_attack(dir)
	elif anim_done():
		combo_window = 0.3
		set_state(State.IDLE, "idle")

func _tick_air(delta: float, dir: Vector2) -> void:
	if attack_buffer > 0.0:
		attack_buffer = 0.0
		start_move(MOVES["air"])
	elif vy < 0.0:
		anim_t = maxf(anim_t, 0.11)
	else:
		anim_t = 0.0
	_fall(delta, dir)

func _fall(delta: float, dir: Vector2) -> void:
	jump_speed = move_toward(jump_speed, dir.x * speed, 160.0 * delta)
	world_x += jump_speed * delta
	world_z += dir.y * depth_speed * 0.5 * delta
	vy -= GRAVITY * delta
	height += vy * delta
	if height <= 0.0:
		height = 0.0
		vy = 0.0
		set_state(State.IDLE, "idle")
		landed.emit(self)
