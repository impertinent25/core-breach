class_name Boss
extends Enemy
## Sorvetão: bate com o pegador, cospe um jato de sorvete numa faixa do chão,
## chama bolinhas vivas e para quando o cérebro congela.

signal call_scoops
signal beam(z: float, on: bool)
signal brain_freeze

const SMASH := {"anim": "attack", "from": 1, "to": 2, "reach": 64.0, "top": 66.0, "tall": 70.0, "dmg": 3, "knock": 170.0, "launch": true, "step": 40.0, "z_tol": 14.0, "sound": "explosao", "heavy": true}
const BEAM_Z_TOL := 7.0
const INFO := {"name": "SORVETÃO", "hp": 150, "speed": 30.0, "range": 52.0, "windup": 0.7, "cool": 1.0, "half": 26.0, "tall": 90.0, "score": 5000, "move": SMASH}

var plan: String = ""
var turns: int = 0
var beam_z: float = 0.0
var beam_on: bool = false
var second_beam: bool = false
var target_z: float = 0.0
var active: bool = false

func setup(_kind: String, x: float, z: float) -> void:
	kind = "sorvetao"
	info = INFO
	max_hp = info["hp"]
	speed = info["speed"]
	depth_speed = 26.0
	half_width = info["half"]
	body_height = info["tall"]
	facing = -1
	build("sorvetao", x, z)

func angry() -> bool:
	return hp * 2 <= max_hp

func take_hit(_from_x: float, damage: int, _knock: float, _launch: bool) -> void:
	# Pesado demais para voar. Com o cérebro congelado, leva dano dobrado.
	hp = maxi(hp - damage * (2 if state == State.STUN else 1), 0)
	flash = 0.09
	if hp <= 0:
		dead = true
		stop_beam()
		set_state(State.DOWN, "down")

func tick(delta: float, target: Player) -> void:
	if not active:
		anim_t += delta
		return
	target_z = target.world_z
	anim_t += delta
	state_t += delta
	flash = maxf(flash - delta, 0.0)
	cooldown = maxf(cooldown - delta, 0.0)
	if dead:
		return
	match plan:
		"smash":
			_do_smash(delta)
		"scan":
			_do_scan()
		"call":
			if state_t > 0.9:
				call_scoops.emit()
				_finish()
		"stun":
			if state_t > 2.6:
				turns = 0
				_finish()
		_:
			_choose(delta, target)
	clamp_depth()

func _choose(delta: float, target: Player) -> void:
	var dx := target.world_x - world_x
	var dz := target.world_z - world_z
	facing = 1 if dx > 0.0 else -1
	var near := absf(dx) < 62.0
	var dir := Vector2(0.0 if near else signf(dx), 0.0 if absf(dz) < 4.0 else signf(dz))
	var pace := 1.5 if angry() else 1.0
	world_x += dir.x * speed * pace * delta
	world_z += dir.y * depth_speed * pace * delta
	state = State.WALK if dir != Vector2.ZERO else State.IDLE
	play("walk" if dir != Vector2.ZERO else "idle")
	if cooldown > 0.0 or target.is_busy():
		return
	if turns >= 3:
		plan = "stun"
		set_state(State.STUN, "stun")
		brain_freeze.emit()
	elif near and absf(dz) < 10.0:
		plan = "smash"
		winding = true
		set_state(State.ATTACK, "windup")
	elif turns == 1:
		plan = "call"
		set_state(State.ATTACK, "print")
	elif not near or turns == 2:
		plan = "scan"
		second_beam = angry()
		_aim_beam()

func _do_smash(delta: float) -> void:
	if winding:
		if state_t > (0.5 if angry() else 0.7):
			winding = false
			start_move(SMASH)
		return
	if frame_index() <= int(move["to"]):
		world_x += facing * float(move["step"]) * delta
	if anim_done():
		_finish()

func _aim_beam() -> void:
	beam_z = target_z
	beam_on = false
	move = {}
	set_state(State.ATTACK, "scan_up")
	beam.emit(beam_z, false)

func _do_scan() -> void:
	if not beam_on:
		if state_t > (0.7 if angry() else 0.95):
			beam_on = true
			set_state(State.ATTACK, "scan")
			beam.emit(beam_z, true)
	elif state_t > 0.55:
		if second_beam:
			second_beam = false
			_aim_beam()
		else:
			_finish()

func stop_beam() -> void:
	beam_on = false
	beam.emit(-1.0, false)

func _finish() -> void:
	if plan == "scan":
		stop_beam()
	if plan != "stun":
		turns += 1
	plan = ""
	winding = false
	cooldown = 0.6 if angry() else 1.0
	set_state(State.IDLE, "idle")
