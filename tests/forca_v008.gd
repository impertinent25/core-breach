extends SceneTree
## Ataques carregados, custo e interrupção. Sem gravação, entrada simulada em Player.tick.
var g
var p: Player
var checks := 0
var failed := 0
var swings := 0
const DT := 1.0/60.0

func _init() -> void:
	Save.on = false
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FALHA ",what)

func reset(k: String) -> void:
	for e in g.enemies:
		e.free()
	g.enemies.clear()
	p.become(k if k in ["flor","loba"] else "isis")
	p.bag.clear()
	p.sync_bag()
	p.equip(k)
	if k in ["lapis","agua"]:
		p.give_toy(k)
	p.meter = 8
	p.facing = 1
	p.world_x = 110
	p.world_z = 28
	p.height = 0
	p.ground = 0
	p.hp = p.max_hp
	p.invuln = 0
	p.dodge_t = 0
	p.squat_t = 0
	p.buf_t = 0
	p.riding = false
	swings = 0
	check(k==p.charge_kind(),"id "+k)

func press(n: int) -> void:
	for i in n:
		p.tick(DT,{"dir":Vector2.ZERO, "strong":i==0, "strong_held":true})
		p.sync_view()

func release() -> void:
	p.tick(DT,{"dir":Vector2.ZERO,"strong_released":true})

func trial(k: String,n: int) -> int:
	reset(k)
	var uses := p.toy_uses
	var a: Enemy = g._add_enemy("chiclete",140,28)
	var b: Enemy = g._add_enemy("chiclete",150,28)
	var c: Enemy = g._add_enemy("manivela",135,28)
	c.phase_t = 1.5
	press(n)
	check(swings==0 and p.toy_uses==uses and not p.attack_active(),"sem custo antecipado "+k)
	check(p.charging and is_equal_approx(p.charge,minf(n*DT,1.0)),"energia "+k)
	check(p.frame_index()==Player.Cargas.DATA[k].pose,"pose "+k)
	release()
	check(not p.charging and swings==1 and p.state==Actor.State.ATTACK,"soltou "+k)
	if n<14:
		check(not p.move.has("charged"),"toque "+k)
		return 0
	check(p.move.get("charged","")==k,"carga "+k)
	var dmg: int = p.move.dmg
	for i in 70:
		g._resolve_hits()
		p.tick(DT,{"dir":Vector2.ZERO})
		p.sync_view()
	check(a.max_hp-a.hp==dmg and b.max_hp-b.hp==dmg,"dano único "+k+" "+str([dmg,a.max_hp-a.hp,b.max_hp-b.hp]))
	check(c.hp==c.max_hp,"invulnerabilidade "+k)
	check(p.meter==8 and p.toy_uses==maxi(uses-1,0),"recursos "+k+" "+str(p.toy_uses))
	check(swings==1 and p.state==Actor.State.IDLE,"fim "+k)
	return dmg

func run() -> void:
	Save.data = Save.blank()
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_physics_process(false)
	g._begin_play()
	p = g.player
	p.attack_started.connect(func(_a: Actor): swings+=1)
	for k in Player.Cargas.DATA:
		trial(k,5)
		var partial := trial(k,30)
		var full := trial(k,90)
		check(full>partial and full>=12,"potência "+k)
		print(k," meia=",partial," cheia=",full)
	for k in ["lapis","agua"]:
		for how in ["cancel","switch","hit","pause","drop","outfit","dodge"]:
			reset(k)
			var total := p.toy_uses
			press(66)
			match how:
				"cancel": p.tick(DT,{"dir":Vector2.ZERO,"strong_cancel":true})
				"switch": p.cycle_toy(1)
				"hit": p.take_hit(30,1,10,0)
				"pause": p.cancel_charge()
				"drop": p.height = 12
				"outfit": p.equip("foice")
				"dodge": p.tick(DT,{"dir":Vector2.ZERO,"dodge":true})
			release()
			check(not p.charging and swings==0 and p.bag[0].uses==total,how+" "+k)
		reset(k)
		p.bag[0].uses = 1
		p.sync_bag()
		press(60)
		release()
		check(p.bag.is_empty() and swings==1 and p.move.charged==k,"último uso "+k)
	for k in ["flor","loba"]:
		reset(k)
		p.tick(DT,{"dir":Vector2.ZERO,"attack":true})
		for i in 25:
			p.tick(DT,{"dir":Vector2.ZERO,"strong":i==8,"strong_held":i>=8})
		check(p.flor_finish=="BOTE DA LUA" and not p.charging,"combo JK "+k)
	reset("martelo")
	p.give_toy("vacina")
	var total := p.toy_uses
	press(60)
	release()
	check(p.toy_uses==total and p.move.charged=="martelo","consumível preservado")
	print("CARGAS checks=",checks," falhas=",failed)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)
