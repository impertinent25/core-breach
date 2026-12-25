extends SceneTree
## Mesmas poses no provador, no parque e na montaria. Requer prefixo novo.
var g
func _init() -> void:
	Save.on = false
	run.call_deferred()

func snap(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://../provas_v004/"+OS.get_cmdline_user_args()[0].get_file()+"_"+label+".png")
	assert(not FileAccess.file_exists(path))
	assert(im.get_size()==Vector2i(480,270))
	assert(im.save_png(path)==OK)

func run() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.hud.visible = false
	g.hud.curtain = 0.0
	g.show_stage("roupas")
	for scene in ["provador","normal","montaria"]:
		if scene=="normal":
			g.show_stage("jogo")
			g._begin_play()
		elif scene=="montaria":
			g.coracao.enter()
			g.player.world_x += 80
			g.player.become("loba")
			g.flor.visible = false
			g._update_camera(0.0)
		for id in Loja.ids():
			g.player.wear_outfit(id)
			g.player.play("idle",true)
			g.player.sync_view()
			await snap(scene+"_"+id)
	print("90_AMOSTRAS_OK")
	g.queue_free()
	await process_frame
	quit()
