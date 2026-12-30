extends SceneTree
## Executar com --headless --audio-driver Dummy --script res://tests/ataques_v008.gd
var g
var failed := 0
var checked := 0
var life
var require_sheet := false
func _init() -> void:
	Save.on = false
	run.call_deferred()

func verify(ok: bool, msg: String) -> void:
	checked += 1
	if not ok:
		print("FALHOU ",msg)
		failed += 1

func run() -> void:
	Save.data = Save.blank()
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g._begin_play()
	g.set_physics_process(false)
	g.mode = 2
	for e in g.enemies:
		e.free()
	g.enemies.clear()
	for child in g.flor.get_children():
		if child.has_method("update_pose"):
			life = child
	g.flor.play("idle")
	g.flor.visible = true
	g.flor.height = 0
	require_sheet = "--art" in OS.get_cmdline_user_args()
	for k in Enemy.Pattern.TIMING:
		for light in [false,true]:
			Settings.relaxed = light
			for s in [-1,1]:
				for test in ["hit","avoid","cancel","off"]:
					trial(k,s,test)
				if k in ["pisca","caramelo","suspiro"]:
					trial(k,s,"shield")
		print("TESTADO ",k)
	print("VERIFICACOES=",checked," FALHAS=",failed)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)

func trial(k: String,s: int,test: String) -> void:
	var tag := k+" "+test+" "+str(s)
	var p: Player = g.player
	p.world_x = 160
	p.world_z = 26
	p.height = 0
	p.ground = 0
	p.set_state(Actor.State.IDLE,"idle")
	p.invuln = 0
	p.hp = p.max_hp
	p.facing = -s
	p.move = {}
	var x := p.world_x-s*float(Enemy.TYPES[k].range)
	var e: Enemy = g._add_enemy(k,x,26)
	e.ground = 0
	e.height = 5 if e.info.get("fly",false) else 0
	e.fly_t = 2.5
	e.has_token = true
	e.cooldown = 0
	e.tick(1.0/60.0,p)
	verify(e.winding and e.facing==s,tag+" aviso da IA")
	if require_sheet:
		verify(e.pattern.atlas != null and e.pattern.atlas.get_size()==Vector2(448,300),tag+" atlas")
	g._view_all()
	life.update_pose(0.016,Vector2.ZERO,0.2)
	verify(life.alert and life.gesto==0,tag+" orelhas")
	var frames := {}
	var seen := false
	var hp := p.hp
	var dt := 1.0/60.0
	for i in 175:
		if i==12 and test=="avoid":
			match k:
				"rodaranha": p.height = 14
				"suspiro": p.world_z += 10
				"caramelo": p.world_x += s*44
				_: p.world_z += 16
		if i==22 and test=="off":
			e.in_view = false
		if i==18 and test=="cancel":
			e.take_hit(p.world_x,99,0,0,"melt")
		e.tick(dt,p)
		e.sync_view()
		if e.state != Actor.State.ATTACK:
			break
		if e.body.texture == e.pattern.atlas:
			frames[e.body.frame] = true
		if e.winding:
			verify(e.pattern.points.is_empty(),tag+" dano antecipado")
		if test=="shield":
			p.move = {"anim":"idle","from":0,"to":30,"shield":true}
			p.set_state(Actor.State.ATTACK,"idle")
			g.magias.guard()
			p.set_state(Actor.State.IDLE,"idle")
		g._resolve_hits()
		if p.hp<hp:
			seen = true
			p.invuln = 0
			p.set_state(Actor.State.IDLE,"idle")
			p.height = 0
	if test=="shield":
		verify(e.pattern.spent,tag+" escudo")
	verify((test=="hit")==seen,tag+" colisão")
	verify(hp-p.hp==(1 if test=="hit" else 0),tag+" dano único")
	verify(not e.winding and not e.pattern.visible and e.state != Actor.State.ATTACK,tag+" saída")
	if test in ["hit","avoid"]:
		verify(e.cooldown>0,tag+" recuperação")
		if require_sheet:
			verify(frames.size()==12,tag+" quadros "+str(frames.size()))
	g.enemies.erase(e)
	e.free()
