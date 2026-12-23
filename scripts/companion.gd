class_name Companion
extends Actor
## Maria Flor: segue a Isis sempre de perto, morde quem chega e uiva no especial.
## Nunca leva dano e nunca fica para trás.

const LEASH := 34.0
const REST := 3.2

var rest: float = 1.5
var bite_target: Enemy = null
var hunting: Enemy = null

func setup(x: float, z: float) -> void:
	half_width = 9.0
	speed = 96.0
	depth_speed = 60.0
	build("flor", x, z)

func howl(isis: Player) -> void:
	hunting = null
	world_x = isis.world_x - isis.facing * 20.0
	world_z = isis.world_z
	state = State.ATTACK
	state_t = 0.0
	play("howl", true)

func tick(delta: float, isis: Player, enemies: Array[Enemy]) -> void:
	anim_t += delta
	state_t += delta
	rest = maxf(rest - delta, 0.0)
	if state == State.ATTACK:
		if (anim == "bite" and anim_done()) or (anim == "howl" and state_t > 0.8):
			state = State.IDLE
		return
	if hunting and (not is_instance_valid(hunting) or hunting.is_busy() or absf(hunting.world_x - isis.world_x) > 100.0):
		hunting = null
	if hunting == null and rest <= 0.0:
		for e in enemies:
			if not e.is_busy() and e.height <= 0.0 and absf(e.world_x - isis.world_x) < 80.0:
				hunting = e
				break
	if hunting:
		facing = 1 if hunting.world_x > world_x else -1
		if _run_to(delta, hunting.world_x - facing * (hunting.half_width + 8.0), hunting.world_z, 1.4, 5.0):
			bite_target = hunting
			hunting = null
			rest = REST
			state = State.ATTACK
			play("bite", true)
	else:
		follow(delta, isis, false)

func follow(delta: float, isis: Player, animate: bool = true) -> void:
	if animate:
		anim_t += delta
	if anim == "happy" and animate:
		return
	var goal_x := isis.world_x - isis.facing * LEASH
	var far := absf(goal_x - world_x) + absf(isis.world_z + 6.0 - world_z)
	if far < 12.0 and anim == "idle":
		facing = 1 if isis.world_x > world_x else -1
		return
	if goal_x != world_x:
		facing = 1 if goal_x > world_x else -1
	# Quanto mais longe, mais rápido ela corre.
	if _run_to(delta, goal_x, minf(isis.world_z + 6.0, Z_MAX), 1.0 + far / 80.0, 4.0):
		facing = 1 if isis.world_x > world_x else -1
		play("idle")

## Corre até o ponto; devolve true ao chegar.
func _run_to(delta: float, x: float, z: float, pace: float, near: float) -> bool:
	world_x = move_toward(world_x, x, speed * pace * delta)
	world_z = move_toward(world_z, z, depth_speed * pace * delta)
	play("walk")
	return absf(world_x - x) + absf(world_z - z) < near
