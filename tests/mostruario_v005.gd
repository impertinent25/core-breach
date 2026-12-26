extends SceneTree
## Capturas comparáveis com o mesmo relógio. Use -- antes ou -- depois.
var g
var prefix: String
func _init() -> void:
	Save.on = false
	run.call_deferred()

func snap(id: String) -> void:
	g.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	assert(im.get_size()==Vector2i(480,270))
	var path := ProjectSettings.globalize_path("res://../provas_v005/"+prefix+"_"+id)
	assert(not FileAccess.file_exists(path+".png"))
	assert(im.save_png(path+".png")==OK)
	im.resize(1920,1080,Image.INTERPOLATE_NEAREST)
	assert(im.save_png(path+"_hd.png")==OK)

func run() -> void:
	prefix = OS.get_cmdline_user_args()[0].get_file()
	seed(11)
	Save.data = Save.blank()
	Save.data.outfits.append("unicornio")
	Save.data.outfit = "unicornio"
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.hud.curtain = 0.0
	await snap("menu")
	g.hud.telas.main_i=2
	g.hud.telas.act(true,false)
	assert(g.hud.telas.screen=="roupas" and g.hud.telas.out_i==10)
	assert(Sheets.dressed=="unicornio")
	g.hud.visible=false
	await snap("parque")
	g.hud.visible=true
	await snap("provador")
	g.hud.telas.act(false,true)
	g._begin_play()
	g.hud.visible=false
	for pose in ["idle","jump","m1","s1"]:
		g.player.play(pose,true)
		g.player.hold_frame(2 if pose!="idle" else 0)
		g.player.sync_view()
		await snap(pose)
	g.coracao.enter()
	g.player.world_x += 80
	g.player.become("loba")
	g.player.sync_view()
	g.flor.visible = false
	g._update_camera(0.0)
	await snap("montaria")
	print("OITO_POSES_OK")
	g.queue_free()
	await process_frame
	quit()
