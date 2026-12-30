class_name Companion
extends Actor
## A companheira mantém sua própria cadência. O percurso fornece o próximo apoio.
var guide := Vector2.INF

const REST := 3.2
## O Uivo da Lua só sai com a tela cheia e depois descansa um bom tempo.
const MOON_CROWD := 5
const MOON_REST := 27.0

var rest: float = 1.5
var bite_target: Enemy = null
var hunting: Enemy = null
## Especial próprio, automático: 0 parado, 1 aviso, 2 uivo, 3 corrida.
var moon: int = 0
var moon_cd: float = 14.0
var moon_seen: Array = []

signal moon_warn
signal moon_howl
signal moon_hit(e: Enemy)

func setup(x: float, z: float) -> void:
	half_width = 9.0
	speed = 96.0
	depth_speed = 60.0
	build("flor", x, z)

func howl(isis: Player) -> void:
	hunting = null
	facing = 1 if isis.world_x>world_x else -1
	state = State.ATTACK
	state_t = 0.0
	play("howl", true)

func partner(who:String)->void:
	var life:=get_node_or_null("VidaFlor")
	if life:
		life._restore()
	hunting=null
	bite_target=null
	sheet=who
	_info=Sheets.meta(who)
	body.texture=Sheets.texture("isis") if who=="isis" else preload("res://scripts/figurino_flor.gd").sheet("")
	body.frame=0
	body.hframes=int(_info.cols)
	body.vframes=int(_info.rows)
	Outfit.apply(self)
	set_state(State.IDLE,"jump" if height>0 else "idle")

func tick(delta: float, isis: Player, enemies: Array[Enemy]) -> void:
	if _movimento71!=null:_movimento71.tick(delta)
	if sheet=="isis":
		anim_t+=delta
		if isis.state==State.ATTACK and isis.move.get("duet",false) and isis.state_t<0.4:
			facing=1 if isis.world_x>world_x else -1
			play("toss" if has_anim("toss") else "idle")
		else:
			follow(delta,isis,false)
		return
	anim_t += delta
	state_t += delta
	moon_cd = maxf(moon_cd - delta, 0.0)
	# Conta quem está cercando a Isis: com mais zumbis ela descansa menos entre as mordidas.
	var crowd := 0
	for e in enemies:
		if not e.dead and absf(e.world_x - isis.world_x) < 150.0:
			crowd += 1
	rest = maxf(rest - delta * (1.0 + maxf(crowd - 2, 0) * 0.7), 0.0)
	if moon > 0:
		_tick_moon(delta, enemies)
		return
	grow = move_toward(grow, 1.0, delta * 2.0)
	if state == State.ATTACK and not anim in ["bite", "howl"]:
		# Uma cena trocou o gesto dela no meio da mordida: volta a seguir a Isis.
		state = State.IDLE
	if state == State.ATTACK:
		if (anim == "bite" and anim_done()) or (anim == "howl" and state_t > 0.8):
			state = State.IDLE
		return
	if crowd >= MOON_CROWD and moon_cd <= 0.0:
		hunting = null
		moon = 1
		state_t = 0.0
		play("happy", true)
		moon_warn.emit()
		return
	if hunting and (not is_instance_valid(hunting) or hunting.is_busy() or absf(hunting.world_x - isis.world_x) > 100.0):
		hunting = null
	if hunting == null and rest <= 0.0:
		# Primeiro quem está armando o bote na Isis; depois o mais perto dela.
		var best := INF
		for e in enemies:
			if e.is_busy() or e.height > 0.0 or absf(e.world_x - isis.world_x) > 90.0:
				continue
			var d := absf(e.world_x - isis.world_x) - (60.0 if e.winding or e.has_token else 0.0)
			if d < best:
				best = d
				hunting = e
	if hunting:
		facing = 1 if hunting.world_x > world_x else -1
		if _run_to(delta, hunting.world_x - facing * (hunting.half_width + 8.0), hunting.world_z, 1.4 + minf(crowd, 6) * 0.08, 5.0):
			bite_target = hunting
			hunting = null
			rest = REST
			state = State.ATTACK
			play("bite", true)
	else:
		follow(delta, isis, false)

## Uivo da Lua: avisa crescendo, uiva e atravessa o grupo correndo. Só ajuda: não derrota ninguém.
func _tick_moon(delta: float, enemies: Array[Enemy]) -> void:
	match moon:
		1:
			grow = move_toward(grow, 1.7, delta * 1.1)
			if state_t > 0.8:
				moon = 2
				state_t = 0.0
				play("howl", true)
				moon_howl.emit()
		2:
			if state_t > 0.75:
				moon = 3
				state_t = 0.0
				moon_seen.clear()
				# Corre para o lado onde há mais zumbis.
				var side := 0.0
				for e in enemies:
					if not e.dead:
						side += signf(e.world_x - world_x)
				facing = 1 if side >= 0.0 else -1
				play("walk", true)
		3:
			anim_rate = 1.6
			world_x += facing * 250.0 * delta
			for e in enemies:
				if not e in moon_seen and e.can_be_hit() and absf(e.world_x - world_x) < 16.0 + e.half_width:
					moon_seen.append(e)
					moon_hit.emit(e)
			if state_t > 0.9 or world_x < bound_l or world_x > bound_r:
				moon = 0
				moon_cd = MOON_REST
				rest = 1.0
				state = State.IDLE
				play("idle")

func follow(delta: float, isis: Player, animate: bool = true) -> void:
	if animate:
		anim_t += delta
	if anim == "happy" and animate:
		return
	# Nas conversas a dupla para onde estiver. Não andar para fora do apoio.
	if animate:
		if anim=="walk" and height<=0: play("idle")
		return
	if not guide.is_finite(): return
	var step := guide-Vector2(world_x,world_z)
	var far := step.length()
	if far<(2.0 if anim=="walk" else 8.0):
		if absf(isis.world_x-world_x)>5: facing = 1 if isis.world_x>world_x else -1
		play("idle")
		return
	if absf(step.x)>1.5: facing = 1 if step.x>0 else -1
	var pace := clampf(0.48+far/37.0,0.55,2.25)
	var before := Vector2(world_x,world_z)
	_run_to(delta,guide.x,guide.y,pace,0)
	# A passada acompanha o deslocamento real também nas diagonais.
	var rate := clampf(before.distance_to(Vector2(world_x,world_z))/maxf(delta*100,0.001),0.48,1.72)
	anim_t = maxf(0.0,anim_t+delta*(rate-1))

## Corre até o ponto; devolve true ao chegar.
func _run_to(delta: float, x: float, z: float, pace: float, near: float) -> bool:
	world_x = move_toward(world_x, x, speed * pace * delta)
	world_z = move_toward(world_z, z, depth_speed * pace * delta)
	play("walk")
	return absf(world_x - x) + absf(world_z - z) < near
