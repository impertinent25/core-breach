extends SceneTree
## Janela 960×540 e 1920×1080. Eventos chegam ao Viewport sem usar o perfil de jogo.
var g
var t
var h
var errors:=0
var tests:=0

func _init()->void:
	Save.on=false
	Save.base="user://ensaio_navegacao_021_"
	run.call_deferred()

func check(valid:bool,where:String)->void:
	tests+=1
	if not valid:
		errors+=1
		print("FALHA ",where)

func settle()->void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw

func press(k:int,pad:=false)->void:
	for down in [true,false]:
		if pad:
			var b:=InputEventJoypadButton.new()
			b.button_index=k
			b.pressed=down
			root.push_input(b,true)
		else:
			var e:=InputEventKey.new()
			e.physical_keycode=k
			e.pressed=down
			root.push_input(e,true)

func click(at:Vector2,touch:bool)->void:
	for down in [true,false]:
		if touch:
			var e:=InputEventScreenTouch.new()
			e.position=at
			e.pressed=down
			root.push_input(e,true)
		else:
			var e:=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT
			e.position=at
			e.pressed=down
			root.push_input(e,true)

func hit(what:String,touch:bool,i:=-1)->void:
	for item in t.hot:
		if item[1]==what and (i<0 or item[2]==i):
			var r:Rect2=item[0]
			check(Rect2(0,0,480,270).encloses(r),what+" limites")
			click(r.get_center(),touch)
			return
	check(false,"sem botão "+what)

func run()->void:
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	var req:=Vector2i(960,540) if OS.get_cmdline_user_args().has("janela") else Vector2i(1920,1080)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(req)
	h=g.hud
	t=h.telas
	Save.data.places=10
	Save.data.luzes=range(30)
	await settle()
	print("JANELA ",DisplayServer.window_get_size()," tela=",root.get_visible_rect())
	check(DisplayServer.window_get_size()==req,"dimensões")
	for pad in [false,true]:
		t.main_i=1
		press(JOY_BUTTON_A if pad else KEY_ENTER,pad)
		await settle()
		check(t.screen=="mapa" and g.using_pad==pad,"mapa")
		press(JOY_BUTTON_DPAD_RIGHT if pad else KEY_RIGHT,pad)
		check(t.map_i==1,"mapa seleção")
		press(JOY_BUTTON_B if pad else KEY_ESCAPE,pad)
		press(JOY_BUTTON_RIGHT_SHOULDER if pad else KEY_I,pad)
		check(t.screen=="album","álbum")
		press(JOY_BUTTON_LEFT_SHOULDER if pad else KEY_SHIFT,pad)
		check(g.trilhas.active and g.trilhas.place==10,"mirante")
		press(JOY_BUTTON_B if pad else KEY_ESCAPE,pad)
		press(JOY_BUTTON_B if pad else KEY_ESCAPE,pad)
		press(JOY_BUTTON_LEFT_SHOULDER if pad else KEY_SHIFT,pad)
		check(g.missoes.opened,"missões")
		press(JOY_BUTTON_DPAD_DOWN if pad else KEY_DOWN,pad)
		check(g.missoes.page==2,"missão 3")
		press(JOY_BUTTON_B if pad else KEY_ESCAPE,pad)
		check(not g.missoes.opened and t.screen=="","sair")
		await settle()
	for touch in [false,true]:
		for i in 9:
			var screens:=["armas","mapa","roupas","salvos","ajuda","","","album","colecao"]
			hit("main" if i<7 else ("album" if i==7 else "colecao"),touch,i if i<7 else -1)
			await settle()
			check(t.screen==screens[i] and paused==(i==5) and (t.ask!="")==(i==6),"abrir "+str(i)+" toque="+str(touch))
			if paused:
				click(h.menu_hot[0][0].get_center(),touch)
			else:
				hit("back",touch)
			await settle()
			check(t.screen=="" and not paused and t.ask=="","voltar "+str(i))
		click(g.missoes.TOP.get_center(),touch)
		check(g.missoes.opened,"cartão")
		click(g.missoes.card(5).get_center(),touch)
		check(g.missoes.page==5,"seleção")
		click(g.missoes.EXIT.get_center(),touch)
		check(not g.missoes.opened,"saída")
		await settle()
	g._begin_play()
	g.mode=g.Mode.PLAY
	g.point=0
	g.cinema.hide()
	for touch in [false,true]:
		paused=true
		h.open_menu()
		await settle()
		click(g.trilhas.BADGE.get_center(),touch)
		check(g.trilhas.active,"trilha pausa")
		click(g.trilhas.PASS.get_center(),touch)
		check(not g.trilhas.active and paused,"voltar à pausa")
		click(g.missoes.SIDE.get_center(),touch)
		check(g.missoes.opened,"missões na pausa")
		click(g.missoes.EXIT.get_center(),touch)
		check(not g.missoes.opened,"sair das missões na pausa")
		click(h.menu_hot[0][0].get_center(),touch)
		check(not paused,"retomar")
	g.queue_free()
	await process_frame
	print("NAVEGAR verificações=",tests," falhas=",errors)
	quit(errors)
