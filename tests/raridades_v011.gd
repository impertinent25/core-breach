extends SceneTree
## --script res://tests/raridades_v011.gd [-- <pasta nova em provas_v011>]
const Medal = preload("res://scripts/raridade_fx.gd")
const DT := 1.0/60.0
var g
var p: Player
var medals
var out := ""
var bad := 0
var trials := 0

func _init() -> void:
	Save.on = false
	run.call_deferred()

func check(ok:bool,what:String) -> void:
	if not ok:
		bad+=1
		print("FALHA ",what)

func snap(k:String) -> void:
	if out=="":
		return
	g._view_all()
	g.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	check(im.get_size()==Vector2i(480,270) and im.save_png(out.path_join(k+".png"))==OK,"captura "+k)

func step(i:int) -> void:
	g.clock+=DT
	p.tick(DT,{"dir":Vector2.ZERO,"toy":i==0})
	g._resolve_hits()
	g._tick_shots(DT)
	g._tick_fx(DT)
	g._view_all()

func reset(k:String,rank:int) -> void:
	for e in g.enemies:
		e.free()
	g.enemies.clear()
	for s in g.shots:
		s.node.queue_free()
		if s.has("shadow"):
			s.shadow.queue_free()
	g.shots.clear()
	g._tick_fx(3.0)
	g.itens_fx.reset()
	medals.advance(0,false)
	p.become("isis")
	p.bag.clear()
	p.sync_bag()
	Save.data.found[k]=1+rank*5
	p.give_toy(k)
	p.world_x=116
	p.world_z=25
	p.facing=1
	p.invuln=0
	p.hp=8
	p.meter=0
	g.banner_t=0
	g.last_enemy_t=0
	g.hits=0
	g.score=0

func trial(k:String,level:int) -> void:
	reset(k,level)
	var e: Enemy
	var support := k in ["escudo","suco"]
	if not support:
		var dx: float = {"lapis":43,"vacina":54,"pato":58,"ioio":105,"agua":104}.get(k,84)
		e=g._add_enemy("chiclete",p.world_x+dx,25)
		e.hp=80
		e.max_hp=80
		e.cooldown=10
	var confirmed := false
	var captured := false
	var stock := p.toy_uses
	for i in (356 if k=="giz" else 125):
		step(i)
		for m in medals.marks:
			check(m.kind==k and m.rank==level,"origem "+k+" "+str(level))
			check(m.reason==("uso" if support else "acerto"),"evento "+k)
			if m.age/m.life>=0.375 and not captured:
				captured=true
				await snap(k+"_"+str(level))
			confirmed=true
	check(confirmed and captured,"selo "+k+" "+str(level))
	check(stock-p.toy_uses==1,"gasto "+k)
	check(Colecao.rank(k)==level,"nível "+k)
	check(medals.marks.is_empty(),"término "+k)
	trials+=1

func run() -> void:
	if DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty():
		var tag := OS.get_cmdline_user_args()[0].get_file()
		out = ProjectSettings.globalize_path("res://../provas_v011/"+tag)
		if DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Save.data=Save.blank()
	seed(108)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.hud.curtain=0
	g.locked=true
	g.wave=99
	medals=g.itens_fx.rarity
	check(Medal.atlas()!=null and Medal.atlas().get_size()==Vector2(1280,1280),"atlas")
	p=g.player
	g.flor.world_x=71
	g.flor.world_z=26
	for prop in g.props:
		prop.node.queue_free()
	g.props.clear()
	for k in Player.TOYS:
		for rank in 5:
			await trial(k,rank)
		reset(k,4)
		if k not in ["escudo","suco"]:
			for i in 90:
				step(i)
				check(medals.marks.is_empty(),"sem alvo "+k)
		reset(k,3)
		Save.data.found[k]=20
		g._pick({"kind":k})
		check(medals.marks.size()==1 and medals.marks[0].rank==4 and medals.marks[0].reason=="subiu","subiu "+k)
		print(k," OK 0..4")
	reset("agua",4)
	var target:Enemy=g._add_enemy("chiclete",184,25)
	g.itens_fx.dupla(target)
	for i in 14:
		g._tick_fx(DT)
	check(medals.marks.size()==1 and medals.marks[0].reason=="dupla","dupla")
	await snap("dupla")
	medals.advance(0,false)
	check(not medals.visible,"fim de cena")
	g._set_mode(g.Mode.TITLE)
	g.hud.telas.screen="colecao"
	await snap("colecao")
	print("RARIDADES testes=",trials," erros=",bad)
	g.queue_free()
	await process_frame
	quit(bad)
