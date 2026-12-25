extends SceneTree
var g
var h
var out:String
func _init()->void:
	Save.on=false
	go.call_deferred()
func snap(tag:String)->void:
	h.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	print(tag," ",im.get_size())
	im.save_png(out.path_join(tag+"_real.png"))
	if im.get_width()==480:
		im.resize(1920,1080,Image.INTERPOLATE_NEAREST)
	im.save_png(out.path_join(tag+".png"))
func go()->void:
	seed(88)
	var args:=OS.get_cmdline_user_args()
	out=ProjectSettings.globalize_path("res://../provas_v023/"+args[0].get_file())
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		quit(1)
		return
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.get_meta("touch_ui").enabled=false
	g.using_pad=false
	if not args.has("antes"):
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size=Vector2i(1920,1080)
	h=g.hud
	h.curtain=0
	await process_frame
	await snap("menu")
	h.telas.screen="ajuda"
	await snap("ajuda")
	h.telas.screen=""
	g._begin_play()
	g.mode_t=11
	g.go_timer=0
	g.banner_t=0
	var p:Player=g.player
	p.wear_outfit("diabinha")
	g.point=1
	g.cam_x=1190
	g.wave=3
	g.clock=2.7
	for pair in [[p,1338],[g.flor,1314]]:
		var a:Actor=pair[0]
		a.world_x=pair[1]
		a.world_z=30
		a.ground=36
		a.plat=Terrain.plats[0]
		a.play("idle")
	g._tick_scenery(.016)
	g._update_camera(.016)
	g._view_all()
	g._start_talk(Stage.WAVES[2].talk,func():pass)
	g.talk_chars=999
	await snap("fala")
	g.talk_i=1
	await snap("flor")
	g._start_talk([[0,"ISIS","A ESTRELA DELA! É DO CHAVEIRO DA MAMÃE!"]],func():pass)
	g.talk_chars=999
	await snap("acentos")
	g._film(0)
	g.cinema.tick(.72)
	await snap("filme")
	g.queue_free()
	await process_frame
	quit()