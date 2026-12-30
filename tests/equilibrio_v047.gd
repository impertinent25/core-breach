extends "res://tests/forca_v008.gd"
## Exercita as mesmas ações de Player.tick em duas dificuldades e duas direções.
func combo(kind:String,side:int)->void:
	reset(kind)
	p.facing=side
	var clips:Array[String]=[]
	var last:=""
	for i in 108:
		p.tick(DT,{"dir":Vector2.ZERO,"attack":i%5==0})
		if p.anim!=last and p.state==Actor.State.ATTACK:
			clips.append(p.anim)
			last=p.anim
		g._tick_shots(DT)
	check(clips.size()>=2 and p.facing==side,"combo "+kind+" "+str(clips))
	reset(kind)
	p.facing=side
	p._launch()
	p.tick(DT,{"dir":Vector2.ZERO,"attack":true})
	check(p.state==Actor.State.ATTACK and p.move.get("air",false),"aéreo "+kind)
	reset(kind)
	p.facing=side
	var stock:=p.toy_uses
	press(60)
	release()
	check(p.move.get("charged","")==kind and p.facing==side,"carga "+kind)
	var cost:=stock-p.toy_uses
	check(cost==int(Player.is_weapon(kind)),"gasto "+kind)
	print("ARMA ",kind," leve=",Settings.relaxed," lado=",side," animações=",clips," força=",p.move.dmg," gasto=",cost)

func crowd(kind:String,side:int)->void:
	reset(kind)
	p.facing=side
	for i in 2:
		var e:Enemy=g._add_enemy("chiclete",p.world_x+side*(22+i*3),p.world_z)
		e.hp=50
	var stock:=p.toy_uses
	if kind=="lapis":
		p.start_move(Player.MOVES.p1)
		for e in g.enemies:g._player_hits(e)
	else:
		p.play("w2")
		g._on_toy("agua")
		for i in 12:g._tick_shots(DT)
	check(p.toy_uses==stock-1,"uma cobrança "+kind)
	for e in g.enemies:check(e.hp<50,"contato "+kind)
	g._store_forest_gear()
	p.bag.clear()
	g._restore_bag(Save.data.forest_run)
	check(p.toy==kind and p.toy_uses==stock-1 and p.durability()<1.0,"retomada "+kind)

func run()->void:
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	p=g.player
	for kind in Player.TOYS:
		Save.data.found.erase(kind)
		Colecao.collect(kind)
		for level in 4:
			for i in 4:check(not Colecao.collect(kind),"antes da quinta")
			check(Colecao.collect(kind) and Colecao.rank(kind)==level+1,"quinta")
		check(not Colecao.collect(kind) and Colecao.count(kind)==20,"limite")
	for easy in [false,true]:
		Settings.relaxed=easy
		for side in [-1,1]:
			for kind in Armas.ORDER+["lapis","agua"]:
				combo(kind,side)
			for kind in ["lapis","agua"]:
				crowd(kind,side)
	print("EQUILÍBRIO v047 ",checks," falhas=",failed)
	g.queue_free()
	await process_frame
	quit(int(failed>0))
