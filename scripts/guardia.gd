extends Sprite2D
## Camada de atuação. A física e o relógio de combate continuam no Companion.
enum Gesto { ALERTA, ACHADO, SUSTO, FAREJO, PISTA, SONO, ABRACO }
const PECAS := preload("res://assets/sprites/flor_vida_pecas.png")
var g
var f
var danger := 0.0
var fright := 0.0
var delight := 0.0
var first := 0.0
var boss_id := 0
var coins := -1
var stars := -1
var sleeping := false
var target_x := 0.0
var wave := -1
var victory := 0.0
var clue_t := 0.0
var prior_hint := Vector2.ZERO
var gesto := -1
var deslocamento := Vector2.ZERO
var age := 0.0
var alert := false

func bind(game, flor) -> void:
	g = game
	f = flor
	name = "VidaFlor"
	centered = false
	texture = preload("res://assets/sprites/flor_vida.png")
	hframes = 8
	vframes = 7
	scale = Vector2.ONE * Sheets.ART
	visible = false
	material = f.mat.duplicate()
	material.set_shader_parameter("parts", PECAS)
	f.add_child(self)

func update_pose(dt: float, hint: Vector2, idle: float) -> void:
	var playing: bool = g.mode == 2
	sleeping = false
	if not playing:
		coins = -1
		wave = -1
		victory = 0.0
		if g.mode == 0:
			boss_id = 0
			danger = 0
			fright = 0
			delight = 0
			first = 0
		_restore()
		return
	if coins == -1:
		if g.cam_x < 50 and wave == -1:
			first = 2.1
	elif g.coin_count > coins or g.star_count > stars:
		delight = 1.0
	if wave >= 0 and g.wave > wave and not g.locked and g.wave not in [10,11] and g.wave < Stage.WAVES.size():
		victory = 2.5
	wave = g.wave
	coins = g.coin_count
	stars = g.star_count
	var boss = g.boss()
	if boss != null and boss.get_instance_id() != boss_id:
		boss_id = boss.get_instance_id()
		fright = 1.0
		target_x = boss.world_x
		victory = 0.0
	var threat := false
	for e in g.enemies:
		if not e.dead and (e.winding or e.casting > 0) and absf(e.world_x-g.player.world_x)<116:
			threat = true
			if fright <= 0:
				target_x = e.world_x
			break
	if threat and not alert:
		danger = 1.0
	alert = threat
	first = maxf(0,first-dt)
	danger = maxf(0,danger-dt)
	fright = maxf(0,fright-dt)
	victory = maxf(0,victory-dt)
	# Permite terminar um passo antes de comemorar.
	delight = maxf(0,delight-dt)
	if hint == Vector2.ZERO or prior_hint == Vector2.ZERO or prior_hint.dot(hint)<0:
		clue_t = 0
	else:
		clue_t += dt
	prior_hint = hint
	if f.seat>0 or f.height>0 or f.grow!=1.0 or not f.visible or not f.body.visible or g.player.is_flor() or g.player.riding or g.player.gone or g.player.dead or f.moon != 0:
		_restore()
		return
	if f.anim != "idle" and not (f.anim == "walk" and fright > 0):
		_restore()
		return
	var which := -1
	var left: bool = f.facing < 0
	if fright > 0:
		which = Gesto.SUSTO
		left = target_x < f.world_x
	elif danger > 0 or alert:
		which = Gesto.ALERTA
		left = target_x < f.world_x
	elif victory>0 and idle > 0.05 and f.position.distance_to(g.player.position)<54:
		which = Gesto.ABRACO
		left = g.player.world_x < f.world_x
	elif delight > 0:
		which = Gesto.ACHADO
	elif hint != Vector2.ZERO:
		which = Gesto.FAREJO if clue_t < 1.0 else Gesto.PISTA
		left = hint.x < 0
	elif idle>5.5:
		which = Gesto.SONO
	elif first > 1.1:
		which = Gesto.ACHADO
	if which < 0:
		_restore()
		return
	age = age+dt if gesto==which else 0.0
	gesto = which
	z_index = maxi(0, g.player.z_index-f.z_index+1) if gesto==Gesto.ABRACO else 0
	sleeping = gesto==Gesto.SONO
	visible = true
	f.body.self_modulate.a = 0
	flip_h = left
	f.body.flip_h = left
	for param in ["neon","edge","glow","pulse","flash","flash_color","light_tint"]:
		material.set_shader_parameter(param, f.mat.get_shader_parameter(param))
	var idx := int(age*(4 if sleeping else 8))
	deslocamento = Vector2.ZERO
	if gesto==Gesto.ABRACO:
		# Aproxima os desenhos sem empurrar a Isis ou deslocar colisões.
		var dest: Vector2 = g.player.position-f.position+Vector2(13 if left else -13,2)
		var u := smoothstep(0.0,0.38,age)*smoothstep(0.0,0.38,victory)
		deslocamento = Sheets.snap(dest*u)
		idx = clampi(roundi(u*minf(7.0,4.0+maxi(idx-4,0))),0,7)
		f.shadow.position = deslocamento
	if Settings.still_camera:
		idx = 4
	frame = gesto*8+(idx%8 if sleeping else mini(7,idx))
	position = Vector2(-34 if left else -32,-50)*Sheets.ART+deslocamento

func _restore() -> void:
	if visible:
		if gesto==Gesto.ABRACO:
			f.shadow.position = Sheets.snap(Vector2(0,f.height))
		f.body.self_modulate.a = 1
		f.body.flip_h = f.flipped()
	visible = false
	gesto = -1
	deslocamento = Vector2.ZERO
