extends Node2D
## Flor acompanha o desfecho de uma sequência confirmada, sem bloquear Isis.
const CHANCE := 0.35
const REST := 8.0
const CONTACT := 0.20
const END := 0.56
const REACH := 122.0
const SHEET := preload("res://assets/parque_vivo/dupla.png")
const MASK := preload("res://assets/parque_vivo/dupla_pecas.png")

var rng := RandomNumberGenerator.new()
var game
var p: Player
var f: Companion
var target: Enemy
var sprite := Sprite2D.new()
var shadow: Sprite2D
var from := Vector3.ZERO
var goal := Vector3.ZERO
var tip := Vector3.ZERO
var active := false
var elapsed := 0.0
var rest := 0.0
var misses := 0
var chain := 0
var previous_hit := false
var considered := false
var facing := 1
var touched := false
var starts := 0
var joins := 0

func install(g) -> void:
	game = g
	p = g.player
	f = g.flor
	rng.randomize()
	name = "Dupla"
	visible = false
	sprite.centered = false
	sprite.offset = Vector2(-42,-59)
	sprite.texture = SHEET
	sprite.hframes = 4
	sprite.vframes = 3
	sprite.scale = Vector2.ONE * Sheets.ART
	sprite.texture_filter = TEXTURE_FILTER_NEAREST
	sprite.material = f.mat.duplicate()
	sprite.material.set_shader_parameter("parts",MASK)
	shadow = Sheets.sprite("shadow")
	add_child(shadow)
	add_child(sprite)
	g.world.add_child(self)

func _available() -> bool:
	return game.mode==2 and game.locked and not game.cinema.visible and p.visible and f.visible \
		and not p.dead and not p.gone and not p.riding and not p.is_flor() and not p.is_busy() \
		and f.moon==0 and f.state!=Actor.State.ATTACK and f.hunting==null and f.height<=0 \
		and not game.trilho.active and not game.achados.holds_flor() and not game.espelho.trapped

func _target_ok(e: Enemy) -> bool:
	return is_instance_valid(e) and e in game.enemies and e.in_view and not e.gone and not e.fake \
		and e.hp>0 and e.can_be_hit() and e.phase_t<=0 and not e.info.get("boss",false) \
		and not e.info.get("still",false) and e.state!=Actor.State.BUBBLE

func new_move() -> void:
	var m := p.move
	var regular: bool = not p.is_flor() and not p.riding and not p.armed() and not m.has("charged") \
		and not m.get("special",false) and not m.get("air",false) and p.height<=0 \
		and (p.anim in ["m1","m2","m3","m4","m5","m6","m7","rasteira","crescente","s1","s2","s3"] or (p.fancy() and p.anim.contains("_")))
	if not regular:
		reset_chain()
		if m.get("special",false):
			cancel()
		return
	chain = chain+1 if previous_hit else 1
	previous_hit = false

func reset_chain() -> void:
	chain = 0
	previous_hit = false
	considered = false

func cancel() -> void:
	reset_chain()
	if active:
		f.modulate.a = 1.0
	active = false
	visible = false
	target = null

func confirmed(e: Enemy) -> void:
	if chain==0 or previous_hit:
		return
	previous_hit = true
	if active or rest>0 or chain<2 or considered or (e.hp>4 and not p.move.get("next",{}).is_empty()):
		return
	if not _available() or not _target_ok(e):
		return
	if absf(f.world_x-p.world_x)>68 or absf(f.world_x-e.world_x)>86 or absf(f.world_z-e.world_z)>32:
		return
	if absf(e.ground-f.ground)>10 or absf(p.ground-f.ground)>10 or e.height>54:
		return
	considered = true
	if misses<2 and rng.randf()>=CHANCE:
		misses += 1
		return
	misses = 0
	starts += 1
	target = e
	from = Vector3(f.world_x,f.world_z,f.ground)
	facing = 1 if e.world_x>=f.world_x else -1
	goal = _aim()
	tip = from
	rest = REST
	elapsed = 0.0
	touched = false
	active = true
	visible = true
	f.modulate.a = 0.0
	sprite.flip_h = facing<0
	for param in ["neon","edge","glow","pulse","flash_color","light_tint"]:
		sprite.material.set_shader_parameter(param,f.mat.get_shader_parameter(param))
	_pose(0)

func _aim() -> Vector3:
	return Vector3(target.world_x-facing*12,target.world_z,target.ground+target.height+4)

func _pose(frame: int) -> void:
	sprite.frame = frame
	sprite.position = Sheets.snap(Vector2(tip.x,game._ground_y(tip.y,tip.z)))
	shadow.position = Sheets.snap(Vector2(tip.x,game._ground_y(tip.y,from.z)+2))
	shadow.modulate.a = clampf(0.9-(tip.z-from.z)*0.012,0.24,0.9)
	z_index = p.z_index-1 if elapsed>CONTACT+0.05 else maxi(p.z_index+1,int(Actor.FRONT_Y-tip.y*Actor.DEPTH)+2)

func _strike() -> void:
	if not _target_ok(target):
		return
	var diff := _aim()-tip
	if absf(diff.x)>15 or absf(diff.y)>10 or absf(diff.z)>14:
		return
	var hp := target.hp
	target.take_hit(tip.x,1,82,100)
	if target.hp<hp:
		joins += 1
		game._count_hit(target)
		game.itens_fx.dupla(target)
		# A ajuda da Flor não toma o controle de quem lidera.
		preload("res://scripts/resposta72.gd").contato(game,target,Vector2(tip.x,game._ground_y(tip.y,tip.z)),facing,2,"dupla")

func tick(dt: float) -> void:
	if game.get_tree().paused:
		return
	rest = maxf(0,rest-dt)
	if p.state!=Actor.State.ATTACK:
		reset_chain()
	if not active:
		return
	if not _available() or absf(p.world_x-from.x)>145:
		cancel()
		return
	elapsed += dt
	if elapsed>=END:
		cancel()
		return
	if not touched:
		if _target_ok(target):
			var next := _aim()
			if absf(next.x-from.x)<=REACH and absf(next.y-from.y)<=34 and absf(next.z-from.z)<60:
				goal = next
		var u := clampf((elapsed-0.04)/(CONTACT-0.04),0,1)
		tip = from.lerp(goal,u)
		tip.z += sin(u*PI)*(28 if Settings.still_camera else 43)
		_pose(mini(6,int(elapsed/CONTACT*6)))
		if elapsed+0.00001>=CONTACT:
			touched = true
			_pose(6)
			_strike()
		return
	var t := clampf((elapsed-CONTACT-0.05)/0.24,0,1)
	tip = goal.lerp(from,t)
	tip.z += sin(t*PI)*(24 if Settings.still_camera else 39)
	_pose(6+mini(5,int((elapsed-CONTACT)/0.06)))
