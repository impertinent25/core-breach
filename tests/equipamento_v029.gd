extends SceneTree
## Usar perfil APPDATA isolado. Com argumento de pasta, guarda a prova visual.
var g
var h
var p:Player
var touch
var folder:=""
func _init()->void:
	Save.on=false
	call_deferred("run")
func shot(label:String)->void:
	if folder=="" or DisplayServer.get_name()=="headless":return
	h.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	assert(im.save_png(folder.path_join(label+".png"))==OK)
	print(label," ",im.get_size())
func key(k:Key)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	h._input(e)
func run()->void:
	if OS.get_cmdline_user_args().size()>0:
		folder=OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.mode=2
	g.point=0
	g.hud.curtain=0
	g.banner_t=0
	p=g.player
	h=g.hud
	touch=g.get_meta("touch_ui")
	Save.data.weapons=["martelo","foice","patas"]
	p.give_toy("pato")
	p.give_toy("agua")
	p.give_toy("lapis")
	p.bag[1].uses=7
	p.bag[2].uses=4
	p.sel=0
	p.sync_bag()
	var bag:=p.bag.duplicate(true)
	key(KEY_R)
	assert(p.arsenal=="patas" and p.toy=="pato")
	key(KEY_T)
	assert(p.arsenal=="martelo" and p.toy=="pato")
	var pad:=InputEventJoypadButton.new()
	pad.button_index=JOY_BUTTON_LEFT_STICK
	pad.pressed=true
	h._input(pad)
	assert(p.arsenal=="patas")
	p.state=Actor.State.ATTACK
	p.move={"name":"test"}
	key(KEY_R)
	assert(h.gear.pending=="foice" and p.move.name=="test" and p.arsenal=="patas")
	p.state=Actor.State.IDLE
	h.gear.tick(h,0.02)
	assert(p.arsenal=="foice" and h.gear.pending=="")
	p.charging=true
	key(KEY_R)
	assert(p.arsenal=="foice" and not p.armed())
	p.charging=false
	h.gear.tick(h,0.02)
	assert(p.toy=="agua" and p.toy_uses==7)
	var ev:=InputEventScreenTouch.new()
	ev.position=touch._center("arsenal")
	ev.pressed=true
	touch._input(ev)
	assert(p.toy=="lapis" and p.toy_uses==4)
	ev.pressed=false
	touch._input(ev)
	key(KEY_R)
	assert(p.arsenal=="martelo" and not p.armed() and p.bag==bag)
	assert(Save.data.weapon=="martelo")
	h.gear.flash=0.0
	touch.enabled=false
	touch.visible=false
	g._tick_scenery(.016)
	g._view_all()
	g._update_camera(.016)
	Settings.wide_view=false
	g.refresh_framing()
	assert(g.scale==Vector2.ONE*Sheets.PX and g.position==Vector2.ZERO)
	await shot("normal")
	var anchor:Vector2=g.world.to_global(Vector2(330,150))
	key(KEY_B)
	assert(Settings.wide_view and g.scale.x<Sheets.PX and g.world.to_global(Vector2(330,150)).x<480 and anchor.x>=480)
	h.gear.flash=0
	await shot("ampla")
	Settings.wide_view=false
	Settings.load_all()
	assert(Settings.wide_view)
	var cfg:=ConfigFile.new()
	assert(cfg.load(Settings.PATH)==OK and cfg.get_value("video","ampla",false))
	key(KEY_R)
	await shot("arma")
	h.gear.flash=0
	paused=true
	h.open_menu()
	await shot("pausa")
	paused=false
	for x in [951.0,1550.0,3250.0,12400.0,Stage.WIDTH-320.0]:
		g.cam_x=x
		g.locked=true
		p.world_x=x+110
		g.flor.world_x=x+58
		g._tick_scenery(.016)
		g._view_all()
		g._update_camera(.016)
		await shot("campo%d"%int(x))
	if DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_FULLSCREEN
		await shot("cheia")
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1280,720)
		g.video.mobile=true
		Settings.mobile_integer=false
		g.video._mobile_apply()
		touch.enabled=true
		touch.visible=true
		await shot("toque")
	print("EQUIPAMENTO OK")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.5,true,false,true).timeout
	quit()
