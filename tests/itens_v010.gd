extends SceneTree
## Controles simulados, uso, durabilidade e contato. Opcional -- <pasta nova em provas_v010>.
var g
var p: Player
var out := ""
var issues := 0
const DT := 1.0/60.0

func _init() -> void:
	Save.on = false
	run.call_deferred()

func check(ok: bool,k: String) -> void:
	if not ok:
		print("FALHA ",k)
		issues+=1

func snap(k: String) -> void:
	if out=="":
		return
	g._view_all()
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img.get_size()==Vector2i(480,270) and img.save_png(out.path_join(k+".png"))==OK,k+" captura")

func create() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.hud.curtain = 0
	g.banner_t = 0
	g.locked = true
	g.wave = 99
	for b in g.props:
		b.node.queue_free()
	g.props.clear()
	p = g.player
	p.bag.clear()
	p.sync_bag()
	p.world_x = 118
	p.world_z = 25
	p.facing = 1
	p.invuln = 0
	p.hp = 7
	p.meter = 0
	g.flor.world_x = 73
	g.flor.world_z = 23
	g._view_all()

func frame(pad: Dictionary) -> void:
	pad["dir"] = Vector2.ZERO
	g.clock+=DT
	p.tick(DT,pad)
	g.magias.guard()
	g._resolve_hits()
	g._tick_shots(DT)
	g._tick_fx(DT)
	g._view_all()

func trial(k: String) -> void:
	create()
	p.give_toy(k)
	var stock := p.toy_uses
	var attack := k not in ["suco","escudo"]
	var e: Enemy
	if attack:
		var dx: float = {"lapis":39,"vacina":54,"pato":58,"ioio":109,"agua":104}.get(k,90)
		e=g._add_enemy("chiclete",p.world_x+dx,25)
		e.cooldown=20
		e.sync_view()
	var contact := false
	var active := false
	var pictured := false
	var shot := false
	for i in 245 if k in ["giz","escudo"] else 140:
		frame({"toy":i==0})
		if g.itens_fx.visible:
			active = true
		if not g.itens_fx.paths.is_empty():
			shot = true
		for ev in g.itens_fx.events:
			if ev.mode=="hit" and ev.kind==k:
				if not contact:
					await snap(k+"_impacto")
				contact = true
		if not pictured and i==int({"suco":20,"escudo":22,"giz":19,"pato":35,"ioio":12,"bolhas":21,"agua":12,"vacina":6,"lapis":5}[k]):
			await snap(k)
			pictured=true
		if k=="escudo" and i==32:
			check(g.itens_fx.shield>2 and not p.can_be_hit(),"proteção real")
	check(active,k+" ativado")
	check(p.toy_uses==stock-1,k+" gasto "+str(stock-p.toy_uses))
	if attack:
		check(contact,k+" contato")
	if k in ["agua","ioio","giz","bolhas","pato"]:
		check(shot,k+" trajetória")
	if k=="suco":
		check(p.hp>7 and p.meter>0,"cura efetiva")
	if k=="escudo":
		check(p.can_be_hit() and g.itens_fx.shield==0,"fim de proteção")
	check(g.itens_fx.events.is_empty() and g.itens_fx.paths.is_empty(),k+" limpeza")
	print(k," uso=",stock-p.toy_uses," trajeto=",shot," contato=",contact)
	g.queue_free()
	await process_frame

func run() -> void:
	if DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty():
		var tag := OS.get_cmdline_user_args()[0].get_file()
		out = ProjectSettings.globalize_path("res://../provas_v010/"+tag)
		if DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Save.data = Save.blank()
	seed(111)
	for k in Player.TOYS:
		await trial(k)
	create()
	for i in 35:
		frame({"toy":i==0})
		check(not g.itens_fx.visible and p.state!=Actor.State.ATTACK,"sem item")
	g.queue_free()
	await process_frame
	for spell in ["garras","lua","enxame","fantasmas","magia","bomba","show","roda","cara"]:
		create()
		var e: Enemy = g._add_enemy("chiclete",205,25)
		e.sync_view()
		g.magias.cast(spell)
		for i in 245:
			frame({})
			if i==(4 if spell=="magia" else 8):
				check(not g.itens_fx.paths.is_empty(),spell+" trajeto")
				await snap("magia_"+spell)
		check(g.itens_fx.paths.is_empty(),spell+" fim")
		g.queue_free()
		await process_frame
	print("ITENS_ERROS ",issues)
	quit(issues)
