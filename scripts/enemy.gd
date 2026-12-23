class_name Enemy
extends Actor
## Zumbis comuns: cercam a Isis e atacam em turnos (ver Game._assign_tokens).

const TYPES := {
	"bocejo": {"name": "BOCEJO", "hp": 6, "speed": 36.0, "range": 26.0, "windup": 0.45, "cool": 1.1, "half": 9.0, "tall": 44.0, "score": 100, "cures": true,
		"move": {"anim": "attack", "from": 0, "to": 1, "reach": 34.0, "top": 38.0, "tall": 30.0, "dmg": 1, "knock": 70.0, "launch": false, "step": 50.0, "sound": "mordida"}},
	"rodinha": {"name": "RODINHA", "hp": 4, "speed": 84.0, "range": 38.0, "windup": 0.36, "cool": 1.4, "half": 8.0, "tall": 40.0, "score": 150, "cures": true,
		"move": {"anim": "attack", "from": 0, "to": 2, "reach": 32.0, "top": 34.0, "tall": 28.0, "dmg": 1, "knock": 90.0, "launch": false, "step": 130.0, "sound": "chute"}},
	"algodao": {"name": "ALGODÃO", "hp": 16, "speed": 27.0, "range": 44.0, "windup": 0.75, "cool": 1.6, "half": 14.0, "tall": 58.0, "score": 400, "armor": true, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 2, "reach": 56.0, "top": 44.0, "tall": 46.0, "dmg": 3, "knock": 160.0, "launch": true, "step": 20.0, "sound": "marreta", "heavy": true}},
	"bolinha": {"name": "BOLINHA", "hp": 2, "speed": 58.0, "range": 28.0, "windup": 0.36, "cool": 1.2, "half": 8.0, "tall": 20.0, "score": 80, "cures": false,
		"move": {"anim": "attack", "from": 0, "to": 1, "reach": 24.0, "top": 26.0, "tall": 24.0, "dmg": 1, "knock": 60.0, "launch": false, "step": 90.0, "sound": "mordida"}},
}

var kind: String = "bocejo"
var info: Dictionary = {}
var has_token: bool = false
var cooldown: float = 0.6
var winding: bool = false
var slot: float = 0.0
var wander: float = 0.0

func setup(p_kind: String, x: float, z: float) -> void:
	kind = p_kind
	info = TYPES[kind]
	max_hp = info["hp"]
	speed = info["speed"]
	depth_speed = speed * 0.7
	half_width = info["half"]
	body_height = info["tall"]
	facing = -1
	slot = randf_range(-1.0, 1.0)
	wander = randf() * TAU
	cooldown = randf_range(0.3, 1.0)
	build(kind, x, z)

func score_value() -> int:
	return info["score"]

func display_name() -> String:
	return info["name"]

func take_hit(from_x: float, damage: int, knock: float, launch: bool) -> void:
	# Blindado durante o preparo: golpe leve machuca, mas não interrompe.
	if info.get("armor", false) and winding and not launch and hp > damage:
		hp -= damage
		flash = 0.09
		return
	winding = false
	cooldown = maxf(cooldown, 0.45)
	super.take_hit(from_x, damage, knock, launch)

func tick(delta: float, target: Player) -> void:
	if height > 0.0 and state != State.FLY:
		_drop(delta)
		return
	if tick_common(delta):
		clamp_depth()
		return
	cooldown = maxf(cooldown - delta, 0.0)
	if state == State.ATTACK:
		_tick_attack(delta)
	else:
		_think(delta, target)
	clamp_depth()

func _drop(delta: float) -> void:
	anim_t += delta
	vy -= GRAVITY * delta
	height += vy * delta
	if height <= 0.0:
		height = 0.0
		vy = 0.0
		landed.emit(self)

func _tick_attack(delta: float) -> void:
	if winding:
		if state_t >= float(info["windup"]):
			winding = false
			start_move(info["move"])
		return
	if frame_index() <= int(move["to"]):
		world_x += facing * float(move["step"]) * delta
	if anim_done():
		cooldown = float(info["cool"]) * randf_range(0.8, 1.3)
		set_state(State.IDLE, "idle")

func begin_windup() -> void:
	winding = true
	move = {}
	set_state(State.ATTACK, "windup")

func _think(delta: float, target: Player) -> void:
	var dx := target.world_x - world_x
	var dz := target.world_z - world_z
	facing = 1 if dx > 0.0 else -1
	var reach := float(info["range"])
	var dir := Vector2.ZERO
	if has_token and not target.is_busy():
		if absf(dz) > 3.0:
			dir.y = signf(dz)
		if absf(dx) > reach:
			dir.x = signf(dx)
		elif absf(dx) < reach * 0.45:
			dir.x = -signf(dx)
		if absf(dx) <= reach + 4.0 and absf(dz) <= Z_TOL - 3.0 and cooldown <= 0.0:
			begin_windup()
			return
	else:
		# Espera a vez rondando a uma distância segura.
		wander += delta * 1.3
		var goal_x := target.world_x - signf(dx) * (62.0 + 22.0 * absf(slot))
		var goal_z := clampf(target.world_z + slot * 26.0 + sin(wander) * 8.0, Z_MIN, Z_MAX)
		var to := Vector2(goal_x - world_x, goal_z - world_z)
		if to.length() > 5.0:
			dir = to.normalized() * 0.75
	if dir.length() > 1.0:
		dir = dir.normalized()
	world_x += dir.x * speed * delta
	world_z += dir.y * depth_speed * delta
	if dir.length() > 0.1:
		state = State.WALK
		play("walk")
	else:
		state = State.IDLE
		play("idle")
