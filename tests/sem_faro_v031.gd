extends SceneTree
## --headless -s tests/sem_faro_v031.gd
## Com vídeo, informe pasta de saída em QA_SHOTS. QA_SAVE_JSON opcional é só leitura.
var g
var t
var checks:=0
var failures:=0
var graphical:=DisplayServer.get_name()!="headless"

func _init()->void:
	Save.base="user://qa_legado_%s_"%Time.get_ticks_usec()
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FALHA ",label)

func action(key:String)->void:
	var event:=InputEventAction.new()
	event.action=key
	event.pressed=true
	g.hud._input(event)

func shot(label:String)->void:
	if not graphical:return
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var folder:=OS.get_environment("QA_SHOTS")
	if folder!="":
		check(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK,label)
	for target in t.hot:
		check(target[1] not in ["porta_flor","trilha"],"atalho antigo "+label)

func run()->void:
	var legacy:Dictionary={"v":1,"places":10,"wallet":475,"best":55123,"weapon":"foice","weapons":["martelo","foice"],"outfit":"unicornio","outfits":["","unicornio"],"found":{"agua":7,"lapis":13},"flor_look":3,"scarf":2,"jobs_mask":1,"flor_doors":31,"flor_badges":29,"luzes":range(30),
		"run":{"at":1,"score":9830,"coins":36,"lives":3,"hp":15,"stars":30,"films":3,"selected":1,"bag":[{"kind":"lapis","uses":8},{"kind":"agua","uses":5}]}}
	var source:=OS.get_environment("QA_SAVE_JSON")
	if source!="":legacy=JSON.parse_string(FileAccess.get_file_as_string(source))
	var blank:=Save.blank()
	check(not blank.has("flor_doors") and not blank.has("flor_badges"),"perfil novo")
	Settings.load_all()
	var slot:=Settings.slot
	var file:=FileAccess.open(Save._path(slot),FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.hud.curtain=0
	t=g.hud.telas
	check(not ("trilhas" in g),"sem módulo extra")
	check(Save.data.places==10 and Save.data.wallet==475 and Save.data.best==55123,"progresso")
	check(Save.data.outfit=="unicornio" and Save.data.flor_look==3 and Save.data.scarf==2,"trajes")
	check(Save.data.weapon=="foice" and Save.data.found.agua==7 and Save.data.found.lapis==13,"armas")
	check(Save.data.jobs_mask==1 and Save.data.luzes.size()==30,"coleção")
	for screen in ["album","mapa"]:
		t.screen=screen
		t.map_i=1
		await shot(screen)
		for key in ["run","toy"]:
			action(key)
			if key=="toy" and screen=="mapa":
				check(t.screen=="bosque" and not g.bosque.active,"portal da nova aventura")
				action("strong")
			check(not paused and t.screen==screen and g.mode==g.Mode.TITLE,"atalho "+key+" "+screen)
		action("strong")
		check(t.screen=="","voltar "+screen)
	t.main_i=t.MAIN.find("JOGAR")
	action("attack")
	check(t.screen=="mapa" and t.map_i==1,"abrir parada salva")
	await shot("continuar")
	if graphical:
		var nodes:=[]
		for item in t.hot:
			if item[1]=="map":nodes.append(item[2])
		check(nodes.size()==10,"dez paradas")
	action("move_right")
	check(t.map_i==2,"direita")
	action("move_left")
	check(t.map_i==1,"esquerda")
	action("attack")
	check(g.mode==g.Mode.PLAY and g.point==1 and not paused,"continuar")
	check(g.star_count==4 and Stage.STAR_TOTAL==4,"apenas estrelas físicas no HUD")
	check(g.score==9830 and g.coin_count==36 and g.lives==3 and g.cinema.seen==3,"partida")
	check(g.player.sel==1 and g.player.toy=="agua" and g.player.toy_uses==5,"munição")
	g.hud.curtain=0
	g.banner_t=0
	g.go_timer=0
	g._update_camera(1.0/60)
	g._tick_scenery(1.0/60)
	g._view_all()
	await shot("partida")
	paused=true
	g.hud.open_menu()
	await shot("pausa")
	action("toy")
	check(paused and g.mode==g.Mode.PLAY,"pausa não abre minijogo")
	paused=false
	check(g.save_here(),"salvar")
	var saved:=Save.peek(slot)
	check(saved.run.at==1 and saved.run.score==9830 and saved.wallet==475,"regravação")
	check(saved.get("flor_doors")==31 and saved.get("flor_badges")==29,"legado preservado")
	check(saved.luzes.size()==30 and saved.run.stars==30,"estrelas preservadas")
	check(Save.peek((slot+1)%Save.SLOTS).is_empty(),"isolamento de slot")
	var partial:=legacy.duplicate(true)
	partial.luzes=[1,3,6,11,20]
	partial.run.stars=5
	Save.data=Save._clean(partial)
	g._recover_gear()
	check(g.star_count==2 and Save.data.luzes.size()==5,"só as duas estrelas de campanha")
	Save.on=false
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	print("LEGADO_V031 verificações=",checks," falhas=",failures)
	quit(int(failures>0))
