extends SceneTree
## --script res://tests/missoes_v018.gd [-- <nova pasta em provas_v020>]
var g
var m
var bad:=0
var out:=""

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,s:String)->void:
	if not ok:
		print("FALHA ",s)
		bad+=1

func key(action:String)->void:
	var ev:=InputEventAction.new()
	ev.action=action
	ev.pressed=true
	g.hud._input(ev)

func snap(tag:String)->void:
	if out=="":
		return
	g.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(tag+".png"))==OK,"snap")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		var tag:=args[0].get_file()
		out=ProjectSettings.globalize_path("res://../provas_v020/"+tag)
		if not tag.is_valid_filename() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.hud.curtain=0
	m=g.missoes
	check(m.complete()==0,"novo")
	await snap("menu")
	key("run")
	key("move_down")
	check(m.opened and m.page==2,"atalho")
	await snap("vazio")
	key("strong")
	check(not m.opened,"retorno")
	g._begin_play()
	g.wave=99
	g.locked=true
	g.point=8
	g.hitstop=0
	Save.base="user://v018_"+str(Time.get_ticks_usec())+"_"
	Save.on=true
	Save.data.places=9
	g._snapshot()
	var old:int=Save.data.wallet
	var enemy:Enemy=g._add_enemy("mordeficha",220,25)
	for j in 8:
		g._count_hit(enemy)
	enemy.cure_me=true
	for i in 6:
		g._farewell(enemy)
	m.audit(g,0.01)
	check(m.complete()==2 and Save.data.wallet-old==27,"cura e combo")
	Save.use(0)
	check(m.complete()==2 and Save.data.run.at==8,"salvar")
	paused=true
	g.hud.open_menu()
	await snap("pausa")
	key("run")
	check(m.opened,"aberto")
	await snap("parcial")
	key("pause")
	check(not m.opened and paused,"fechou")
	paused=false
	for kind in ["giz","pato","bolhas","escudo","suco"]:
		g._pick({"kind":kind})
	m.audit(g,0.01)
	check(m.complete()==3 and Save.data.wallet-old==42,"brinquedos")
	for i in 3:
		g.player.become("isis")
		g.player.meter=9
		g._pick({"kind":"fruta"})
		g._pick({"kind":"fruta"})
		g.player.tick(1.0/60,{"dir":Vector2.ZERO,"special":true})
	check(m.complete()==5 and Save.data.wallet-old==72,"frutas e especiais")
	var bonus:int=Save.data.wallet
	for id in [3,6,9]:
		g._collect_star(id)
	bonus=Save.data.wallet
	m.audit(g,0.01)
	check(m.complete()==6 and Save.data.wallet-bonus==20,"estrelas")
	Save.use(0)
	var bank:int=Save.data.wallet
	for i in 25:
		m.audit(g,0.1)
		m.special(i%3)
		m.report(i%6,100)
	check(Save.data.wallet==bank and m.complete()==6,"sem farm")
	g.hud.open_menu()
	paused=true
	key("run")
	await snap("completo")
	key("pause")
	paused=false
	Save.use(1)
	check(m.complete()==0,"espaço independente")
	Save.use(0)
	check(m.complete()==6 and Save.data.wallet==bank,"persistência")
	print("MISSOES_V018 6/6 +92 falhas=",bad)
	Save.on=false
	g.queue_free()
	await process_frame
	quit(int(bad>0))
