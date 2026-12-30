extends SceneTree
var g
var s
var bad:=0
var out:=""
func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,reason:String)->void:
	if not ok:
		print("FALHA ",reason)
		bad+=1

func send(e:InputEvent)->void:
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func key(k:Key)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	send(e)

func pad(k:JoyButton)->void:
	var e:=InputEventJoypadButton.new()
	e.button_index=k
	send(e)

func tap(pos:Vector2)->void:
	var e:=InputEventScreenTouch.new()
	e.position=pos
	send(e)

func snap(label:String)->void:
	await process_frame
	await process_frame
	if out!="":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(out.path_join(label+".png"))==OK,"captura")

# O tamanho lógico sozinho não detecta uma janela nativa presa em tela cheia.
func check_window(width:int)->void:
	var client:=DisplayServer.window_get_size(root.get_window_id())
	var expected:=Vector2i(width,width*9/16)
	check(root.mode==Window.MODE_WINDOWED and not root.borderless,"moldura")
	check(client==expected and root.size==client,"área cliente %s vs %s"%[client,expected])
	var rect:=Rect2i(DisplayServer.window_get_position_with_decorations(),DisplayServer.window_get_size_with_decorations())
	check(s.area().encloses(rect),"janela inteira na área útil")
	check((rect.get_center()-s.area().get_center()).length()<=2.0,"centralização")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		out=ProjectSettings.globalize_path("res://../provas_v023/"+args[0].get_file())
		if DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	s=g.video
	g.set_physics_process(false)
	await process_frame
	var gui:=DisplayServer.get_name()!="headless"
	var h:Hud=g.hud
	paused=true
	h.open_menu()
	h.menu_i=h._video_row()
	for dims in [Vector2i(1366,768),Vector2i(1920,1040),Vector2i(2560,1440),Vector2i(3840,2160)]:
		for w in s.sizes(dims):
			check(w<=dims.x-24 and w*9<=16*(dims.y-58),"limites")
	await snap("opcoes")
	key(KEY_ENTER)
	check(s.visible,"abrir")
	await snap("tela")
	pad(JOY_BUTTON_DPAD_DOWN)
	check(s.cursor==1,"controle")
	key(KEY_RIGHT)
	var chosen:int=s.width_px
	s.cursor=2
	key(KEY_LEFT)
	tap(s.rect(3).get_center())
	await snap("manter")
	check(s.timer>0 and not PixelFont.smooth,"confirmação")
	if gui:check(root.size.x==chosen,"resolução")
	key(KEY_ESCAPE)
	check(s.timer==0 and s.visible and PixelFont.smooth,"reverter")
	for w in s.sizes(s.area().size):
		s.full=false
		s.width_px=w
		s.apply()
		await snap("res%d"%w)
		if gui:
			var bounds:=Rect2i(root.position,root.size)
			print("JANELA ",bounds)
			check_window(w)
		s._process(13.0)
		check(s.timer==0,"reversão automática")
	s.full=false
	s.width_px=s.fit(960)
	s.apply()
	pad(JOY_BUTTON_A)
	check(not s.visible and not Settings.fullscreen,"gravar")
	Settings.window_width=0
	Settings.load_all()
	check(Settings.window_width==s.fit(960),"persistência")
	if gui:
		key(KEY_F11)
		await snap("cheia")
		check(s.is_full() and Settings.fullscreen,"atalho")
		key(KEY_F11)
		await snap("janela")
		check(not s.is_full() and root.size.x==s.fit(960),"retorno")
		check_window(s.fit(960))
		s.open()
		s.full=true
		s.apply()
		await snap("timeout_cheia")
		s._process(13.0)
		await snap("timeout_janela")
		check(not s.full and s.width_px==s.fit(960),"rótulo após timeout")
		check_window(s.fit(960))
		s.hide()
	g.audio.extras.append("teste")
	h.menu_i=h._video_row()
	h.queue_redraw()
	await snap("extras")
	h._close_menu()
	g._begin_play()
	paused=true
	h.open_menu()
	h.menu_i=h._video_row()
	await snap("pausa")
	pad(JOY_BUTTON_A)
	check(s.visible,"abrir pausa")
	tap(s.rect(4).get_center())
	check(not s.visible and paused,"voltar")
	paused=false
	g.queue_free()
	await process_frame
	await create_timer(0.3,true,false,true).timeout
	print("TELA erros=",bad)
	quit(int(bad>0))
