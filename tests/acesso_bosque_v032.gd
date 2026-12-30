extends "res://tests/sem_faro_v031.gd"
## Teclado e controle funcionam sem vídeo. Execute em janela para testar também toque e mouse.
func key(code:Key):
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.physical_keycode=code
		event.keycode=code
		event.pressed=down
		root.push_input(event,true)

func controller(button:JoyButton):
	var event:=InputEventJoypadButton.new()
	event.button_index=button
	event.pressed=true
	g.hud._input(event)

func tap(pos:Vector2,mouse:=false):
	for down in [true,false]:
		if mouse:
			var click:=InputEventMouseButton.new()
			click.button_index=MOUSE_BUTTON_LEFT
			click.position=pos
			click.pressed=down
			root.push_input(click,true)
		else:
			var event:=InputEventScreenTouch.new()
			event.position=pos
			event.pressed=down
			root.push_input(event,true)

func run():
	Settings.load_all()
	var slot:=Settings.slot
	var old:={"v":1,"places":7,"wallet":481,"found":{"lapis":5},"run":{"at":3,"lives":3,"hp":9,"score":6789}}
	var file:=FileAccess.open(Save._path(slot),FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.set_physics_process(false)
	g.hud.curtain=0
	t=g.hud.telas
	t.main_i=t.MAIN.find("JOGAR")
	action("attack")
	check(t.screen=="mapa" and t.map_i==3 and t.campaign_focus,"retomar parque")
	var b=g.bosque
	var park:Dictionary=Save.data.run.duplicate(true)
	check(Save.data.bosque.aberto==1 and Save.data.bosque.at==0,"migração")
	await shot("inicio")
	key(KEY_I)
	check(t.screen=="bosque" and b.chosen==0,"atalho I")
	await shot("bosque")
	action("move_right")
	check(b.chosen==1,"fase livre no lago")
	action("strong")
	check(t.screen=="mapa","voltar ao mapa")
	controller(JOY_BUTTON_RIGHT_SHOULDER)
	check(t.screen=="bosque","controle")
	await shot("controle")
	if graphical:
		tap(Vector2(160,16),true)
		check(t.screen=="mapa","aba por mouse")
		await shot("parque")
		for i in 10:
			tap(t.Travel.PARK[i],true)
			check(t.map_i==i and not g.visiting,"ponto do parque "+str(i))
		tap(Vector2(300,16))
		check(t.screen=="bosque","aba por toque")
		await shot("portal")
		for i in 5:
			tap(t.Travel.FOREST[i])
			check(b.chosen==i and not g.visiting,"ponto do bosque "+str(i))
		tap(t.Travel.FOREST[1])
		await shot("lago")
		tap(Vector2(400,248))
	else:key(KEY_ENTER)
	check(g.visiting and b.active and b.chapter==1,"fase inédita avulsa")
	for frame in 75:g._physics_process(1.0/60)
	g.hud.curtain=0
	await shot("visita")
	check(not g.save_here() and Save.peek(slot).run==park,"proteção do perfil")
	paused=true
	g.hud.open_menu()
	g.hud.menu_i=g.hud.MENU.find("SALVAR JOGO")
	action("attack")
	check(g.hud.save_result=="CAMPANHA PROTEGIDA","mensagem de proteção")
	await shot("pausa")
	g.hud.menu_i=g.hud.MENU.find("VOLTAR AO MENU")
	action("attack")
	for frame in 5:await process_frame
	g=current_scene
	check(g!=null and g.mode==g.Mode.TITLE and not paused,"voltar ao menu")
	if g==null:
		quit(1)
		return
	t=g.hud.telas
	g.set_physics_process(false)
	t.main_i=t.MAIN.find("JOGAR")
	action("attack")
	check(t.map_i==3 and t.campaign_focus,"ponto da história preservado")
	action("attack")
	check(g.mode==g.Mode.PLAY and g.score==6789 and g.point==3 and not g.bosque.active and not g.visiting,"continuar")
	g.queue_free()
	await process_frame
	await process_frame
	Save.on=false
	await create_timer(.3).timeout
	print("ACESSO verificações=",checks," falhas=",failures)
	quit(int(failures>0))
