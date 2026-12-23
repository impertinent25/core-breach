class_name Actor
extends Node2D
## Base de quem luta: posição no chão (x, z), altura, animação, dano e queda.

enum State { IDLE, WALK, JUMP, ATTACK, HURT, FLY, DOWN, WAKE, STUN }

const Z_MIN := 2.0
const Z_MAX := 52.0
## z = 0 é a borda da frente da tela; z maior fica mais ao fundo.
const FRONT_Y := 174.0
const DEPTH := 0.92
const Z_TOL := 9.0
const GRAVITY := 620.0

signal landed(actor: Actor)
signal attack_started(actor: Actor)

var sheet: String = "isis"
var state: State = State.IDLE
var facing: int = 1
var world_x: float = 40.0
var world_z: float = 22.0
var height: float = 0.0
var vx: float = 0.0
var vy: float = 0.0
var hp: int = 12
var max_hp: int = 12
var speed: float = 80.0
var depth_speed: float = 54.0
var invuln: float = 0.0
var state_t: float = 0.0
var flash: float = 0.0
var dead: bool = false
var gone: bool = false
var half_width: float = 8.0
var body_height: float = 42.0

## Golpe em andamento; ver Player.MOVES e Enemy.TYPES para os campos.
var move: Dictionary = {}
var already_hit: Array = []

var anim: String = ""
var anim_t: float = 0.0
var body: Sprite2D
var shadow: Sprite2D
var mat: ShaderMaterial
var _info: Dictionary = {}

func build(p_sheet: String, x: float, z: float) -> void:
	sheet = p_sheet
	world_x = x
	world_z = z
	hp = max_hp
	_info = Sheets.meta(sheet)
	shadow = Sheets.sprite("shadow")
	shadow.scale = Vector2(half_width * 2.6 / 52.0, Sheets.ART)
	add_child(shadow)
	body = Sheets.sprite(sheet)
	body.centered = false
	mat = ShaderMaterial.new()
	mat.shader = preload("res://scripts/flash.gdshader")
	body.material = mat
	add_child(body)
	play("idle")
	sync_view()

# --- animação ----------------------------------------------------------

func play(p_anim: String, restart: bool = false) -> void:
	if anim == p_anim and not restart:
		return
	anim = p_anim
	anim_t = 0.0

func frame_index() -> int:
	var a: Dictionary = _info["anims"][anim]
	var i := int(anim_t * float(a["fps"]))
	var n := int(a["n"])
	return i % n if a["loop"] else mini(i, n - 1)

func anim_done() -> bool:
	var a: Dictionary = _info["anims"][anim]
	return not a["loop"] and anim_t * float(a["fps"]) >= float(a["n"])

func set_state(s: State, p_anim: String) -> void:
	state = s
	state_t = 0.0
	play(p_anim, true)

func sync_view() -> void:
	position = Vector2(roundf(world_x * 2.0), roundf((feet_y() - height) * 2.0)) * 0.5
	shadow.position = Vector2(0, roundf(height))
	shadow.modulate.a = clampf(1.0 - height / 90.0, 0.35, 1.0)
	# Quem está mais perto da câmera (pé mais baixo na tela) é desenhado por cima.
	z_index = int(feet_y())
	var a: Dictionary = _info["anims"][anim]
	body.frame = int(a["row"]) * int(_info["cols"]) + frame_index()
	body.flip_h = facing < 0
	var ox := float(_info["ox"])
	body.position = Vector2(-ox if facing > 0 else ox - float(_info["w"]), -float(_info["oy"])) * Sheets.ART
	mat.set_shader_parameter("flash", 0.5 if flash > 0.0 else 0.0)

# --- espaço ------------------------------------------------------------

func feet_y() -> float:
	return FRONT_Y - world_z * DEPTH

func hurt_box() -> Rect2:
	return Rect2(world_x - half_width, -height - body_height, half_width * 2.0, body_height)

## Caixa do golpe no plano x/altura; a profundidade é testada à parte.
func attack_box() -> Rect2:
	var reach := float(move.get("reach", 0.0))
	var x := world_x if facing > 0 else world_x - reach
	if move.get("around", false):
		return Rect2(world_x - reach, -height - 52.0, reach * 2.0, 60.0)
	return Rect2(x, -height - float(move.get("top", 40.0)), reach, float(move.get("tall", 34.0)))

func attack_active() -> bool:
	if state != State.ATTACK or move.is_empty() or anim != move["anim"]:
		return false
	var f := frame_index()
	return f >= int(move["from"]) and f <= int(move["to"])

func can_be_hit() -> bool:
	return not dead and invuln <= 0.0 and state != State.DOWN and state != State.WAKE

func is_busy() -> bool:
	return dead or state in [State.HURT, State.FLY, State.DOWN, State.WAKE, State.STUN]

# --- golpes e dano -----------------------------------------------------

func start_move(m: Dictionary) -> void:
	move = m
	already_hit.clear()
	set_state(State.ATTACK, m["anim"])
	attack_started.emit(self)

func take_hit(from_x: float, damage: int, knock: float, launch: bool) -> void:
	hp = maxi(hp - damage, 0)
	flash = 0.09
	var away := 1.0 if world_x >= from_x else -1.0
	facing = int(-away)
	if hp <= 0:
		dead = true
	if launch or dead or height > 0.0:
		vx = away * maxf(knock, 90.0)
		vy = 170.0
		height = maxf(height, 0.1)
		set_state(State.FLY, "fly")
	else:
		vx = away * knock
		set_state(State.HURT, "hurt")

## Avança os estados comuns. Devolve true quando o estado controla o corpo.
func tick_common(delta: float) -> bool:
	anim_t += delta
	state_t += delta
	invuln = maxf(invuln - delta, 0.0)
	flash = maxf(flash - delta, 0.0)
	match state:
		State.HURT:
			world_x += vx * delta
			vx = move_toward(vx, 0.0, 420.0 * delta)
			if state_t > 0.26:
				set_state(State.IDLE, "idle")
			return true
		State.FLY:
			world_x += vx * delta
			vy -= GRAVITY * delta
			height += vy * delta
			if height <= 0.0:
				height = 0.0
				if vy < -150.0:
					vy = -vy * 0.32
					vx *= 0.5
					height = 0.1
				else:
					vx = 0.0
					set_state(State.DOWN, "down")
				landed.emit(self)
			return true
		State.DOWN:
			if dead:
				if state_t > 0.45:
					gone = true
			elif state_t > 0.5:
				set_state(State.WAKE, "wake")
			return true
		State.WAKE:
			if state_t > 0.28:
				invuln = maxf(invuln, wake_invuln())
				set_state(State.IDLE, "idle")
			return true
	return false

func wake_invuln() -> float:
	return 0.25

func clamp_depth() -> void:
	world_z = clampf(world_z, Z_MIN, Z_MAX)
