extends SceneTree
const R:=preload("res://scripts/resposta72.gd")
const DT:=1./60.
var errors:=0
var checks:=0

func _init()->void:
	preload("res://scripts/ensaio_v053.gd").isolate()
	run.call_deferred()

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("IMPACTO ",msg)

func sinais(g)->int:
	var n:=0
	for child in g.world.get_children():
		if child.get_script()==R.Efeito:n+=1
	return n

func run()->void:
	var levels:=[{"dmg":1},{"dmg":2},{"heavy":true},{"serie":10}]
	var last:=0.
	for i in 4:
		var m:Dictionary=levels[i]
		check(R.peso(m)==i+1,"peso por contato")
		check(R.duracao(m,false)>last,"duração progressiva")
		last=R.duracao(m,false)
	check(R.duracao({"heavy":true,"rehit":.3},false)==.025,"múltiplos contatos")
	check(R.duracao({"heavy":true},true)==.03,"especial")
	for power:float in [.1,.4,.75,1.]:
		check(is_equal_approx(R.duracao({"charged":"martelo","power":power},false),lerpf(.025,.083,power)),"forte")
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.wave=1
	g.locked=true
	g.group=99
	var p:Player=g.player
	p.world_x=165.
	p.world_z=26.
	for face:int in [-1,1]:
		p.facing=face
		g.hitstop=0.
		g.shake=0.
		var e:Enemy=g._add_enemy("algodao",p.world_x+face*24.,26.)
		var start:=e.hp
		var n:=sinais(g)
		p.start_move(p._named("m1").merged({"heavy":false,"dmg":1},true))
		check(g.hitstop==0. and e.hp==start,"a preparação não trava a cena")
		g._player_hits(e)
		var pause:float=g.hitstop
		var light:=e.jolt
		check(sinais(g)==n+1,"sinal de contato único")
		check(e.hp==start-1 and pause>0. and pause<.05,"leve")
		g._tick_play(DT,{"attack":true})
		check(p.buf=="attack","toque durante o contato")
		p.start_move(p._named("m1").merged({"heavy":true,"dmg":2},true))
		var b:Enemy=g._add_enemy("barao",p.world_x+face*32.,26.)
		b.phase_t=1.
		var blocked:=b.hp
		g.hitstop=0.
		g.shake=0.
		g._player_hits(b)
		check(b.hp==blocked and g.hitstop==0. and g.shake==0.,"chefe protegido")
		g._toy_hit(b,p.world_x,1,70.,0.,"")
		check(sinais(g)==n+1,"sem sinal de dano no escudo")
		check(b.hp==blocked and g.hitstop==0.,"projétil bloqueado")
		var heavy:Enemy=g._add_enemy("algodao",p.world_x+face*22.,26.)
		g._player_hits(heavy)
		var stop:float=g.hitstop
		check(stop>pause and heavy.jolt>light and heavy.hp==start-2,"forte")
		g._player_hits(b)
		check(g.hitstop==stop,"escudo vizinho não anula impacto")
		var other:Enemy=g._add_enemy("algodao",p.world_x+face*18.,26.)
		g._player_hits(other)
		check(g.hitstop==stop and other.hp==start-2,"dois alvos não somam pausa")
		b.phase_t=0.
		b.poise=8
		g._player_hits(b)
		check(b.hp==blocked-2 and b.poise==6,"resistência de chefe intacta")
	g.queue_free()
	await process_frame
	await process_frame
	print("IMPACTO72 ",checks," falhas ",errors)
	quit(int(errors>0))
