extends SceneTree
## Godot --script tests/dicas_v025.gd -- [pasta nova de capturas]
var g
var h
var folder:=""
var failures:=0

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool, label:String)->void:
	if not ok:
		printerr("Falha ",label)
		failures+=1

func shot(tag:String)->void:
	h.queue_redraw()
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		if folder!="":
			check(root.get_texture().get_image().save_png(folder.path_join(tag+".png"))==OK,tag)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		folder=args[0]
		if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder)!=OK:
			quit(2)
			return
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	h=g.hud
	h.curtain=0
	var touch=g.get_meta("touch_ui")
	touch.enabled=false
	g.using_pad=false
	check(not h.touch_hints() and g.label("attack")=="J","teclado")
	h.telas.screen="ajuda"
	await shot("ajuda_pc")
	g.using_pad=true
	touch.enabled=true
	check(not h.touch_hints(),"controle")
	g.using_pad=false
	check(h.touch_hints(),"toque")
	await shot("ajuda")
	h.telas.screen=""
	await shot("menu")
	for i in [0,2,1]:
		h.telas.main_i=i
		h.telas.act(true,false)
		await shot(h.telas.screen)
		h.telas.act(false,true)
	paused=true
	h.open_menu()
	await shot("opcoes")
	if DisplayServer.get_name()!="headless" and Input.get_connected_joypads().is_empty():
		for entry in h.menu_hot:
			check(entry[1] not in [4,5],"atalhos de controle")
			check(entry[0].end.y<235,"opções dentro do quadro")
	paused=false
	g._begin_play()
	g._start_talk([[0,"ISIS","MARIA FLOR!"]],func():pass)
	g.talk_chars=999
	await shot("dialogo")
	g._film(0)
	check(g.cinema.shortcut.is_empty(),"atalho no cinema")
	g.cinema.tick(1.0)
	await shot("filme")
	g.cinema.discard()
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4,true,false,true).timeout
	print("DICAS_V025 falhas=",failures)
	quit(int(failures>0))
