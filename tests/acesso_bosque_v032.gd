extends "res://tests/sem_faro_v031.gd"
## Percorre o menu pelos mesmos eventos do jogador e reabre o perfil em outra cena.
func mount():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.set_physics_process(false)
	g.hud.curtain=0
	t=g.hud.telas
	t.main_i=t.MAIN.find("JOGAR")
	action("attack")
	check(t.screen=="mapa","menu inicial")
	await shot("parque")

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

func tap(pos:Vector2):
	for down in [true,false]:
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
	await mount()
	var b=g.bosque
	var park:Dictionary=Save.data.run.duplicate(true)
	check(Save.data.bosque.aberto==1 and Save.data.bosque.at==0,"migração")
	key(KEY_I)
	check(t.screen=="bosque" and b.chosen==0,"atalho I")
	await shot("bosque")
	action("move_right")
	if b.chosen!=0:
		action("attack")
		check(not b.active,"capítulo bloqueado")
		action("move_left")
	check(b.chosen==0,"foco na ponte")
	action("strong")
	check(t.screen=="mapa","voltar ao mapa")
	await shot("mapa")
	controller(JOY_BUTTON_RIGHT_SHOULDER)
	check(t.screen=="bosque","RB")
	if graphical:
		action("strong")
		await shot("controle")
		tap(Vector2(410,16))
		check(t.screen=="bosque","toque no portal")
	await shot("portal")
	key(KEY_ENTER)
	check(b.active and b.chapter==0,"entrar na ponte")
	for frame in 75:g._physics_process(1.0/60)
	g.hud.curtain=0
	await shot("ponte")
	check(g.save_here() and Save.peek(slot).run==park,"gravação independente")
	paused=true
	g.hud.open_menu()
	await shot("pausa")
	g.hud.menu_i=g.hud.MENU.find("VOLTAR AO MENU")
	action("attack")
	for frame in 5:await process_frame
	g=current_scene
	check(g!=null and g.mode==g.Mode.TITLE and not paused,"pausa e retorno ao título")
	if g==null:
		quit(1)
		return
	g.set_physics_process(false)
	t=g.hud.telas
	t.main_i=t.MAIN.find("JOGAR")
	action("attack")
	action("toy")
	action("attack")
	check(g.bosque.active and g.bosque.chapter==0,"reiniciar capítulo")
	check(Save.data.run==park,"parque preservado")
	await leave()
	Save.data.bosque={"aberto":4,"at":3,"vitorias":0,"retratos":3}
	check(Save.store(),"gravar checkpoint")
	check(Save.peek((slot+1)%Save.SLOTS).is_empty(),"outro perfil")
	await mount()
	b=g.bosque
	action("toy")
	check(t.screen=="bosque" and b.chosen==3 and Save.data.bosque.retratos==3,"retomar seleção do trem")
	await shot("retomada")
	action("attack")
	check(b.active and b.chapter==3,"retomar trem")
	for frame in 75:g._physics_process(1.0/60)
	g.hud.curtain=0
	await shot("trem")
	check(Save.data.run==park and Save.data.wallet==481,"progresso do parque intacto")
	# Simula apenas o evento de conclusão. O trajeto jogável é coberto em bosque_v032.
	b._finish()
	check(b.chapter==4 and Save.peek(slot).bosque.aberto==5 and Save.data.wallet==516,"primeira vitória no trem")
	b.enter(3)
	b._finish()
	check(Save.data.wallet==516,"prêmio do trem não se repete")
	b._finish()
	check(b.ending and Save.data.wallet==551 and Save.peek(slot).bosque.vitorias==1,"primeiro final")
	b.enter(4)
	b._finish()
	check(Save.data.wallet==551 and Save.peek(slot).bosque.vitorias==2,"nova vitória sem duplicação")
	check(Save.peek(slot).run==park,"final preserva partida do parque")
	b.goodbye(2.0,{"attack":true})
	check(b.reunited and b.page==1,"sombra voltou à Flor e abriu a despedida")
	b.goodbye(0.2,{"jump":true})
	for frame in 5:await process_frame
	g=current_scene
	check(g!=null and g.mode==g.Mode.TITLE and not paused,"voltar após encerramento")
	if g==null:
		quit(1)
		return
	t=g.hud.telas
	g.set_physics_process(false)
	t.main_i=t.MAIN.find("JOGAR")
	action("attack")
	check(t.map_i==3,"posição do parque preservada")
	action("attack")
	check(g.mode==g.Mode.PLAY and g.score==6789 and g.point==3 and not g.bosque.active,"retomar parque")
	await leave()
	Save.on=false
	await create_timer(.3).timeout
	print("ACESSO verificações=",checks," falhas=",failures)
	quit(int(failures>0))

func leave():
	paused=false
	g.queue_free()
	await process_frame
	await process_frame
