extends SceneTree
## Execute em janela com -- prefixo. Dados na memória, sem alterar saves.
var g
func _init() -> void:
	Save.on = false
	run.call_deferred()

func shot(id: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://../provas_v004/"+OS.get_cmdline_user_args()[0]+"_"+id+".png")
	assert(im.save_png(path)==OK)
	print(id, " ", im.get_size())

func run() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.hud.curtain = 0.0
	await shot("menu")
	g.show_stage("roupas")
	g.hud.visible = false
	await shot("close")
	assert(g.player.mat.get_shader_parameter("close_grid") == Vector2(16,51))
	assert(g.flor.mat.get_shader_parameter("close_grid") == Vector2(8,8))
	Outfit.set_all("isis",true)
	Outfit.set_all("flor",true)
	g.dress()
	await shot("neon")
	g.player.wear_outfit("fada")
	g.player.sync_view()
	assert(g.player.mat.get_shader_parameter("close_grid") == Vector2(16,51))
	assert(g.player.mat.get_shader_parameter("close_color").resource_path.ends_with("/close/roupas/isis_fada.png"))
	assert(g.player.body.texture.resource_path.ends_with("isis_fada.png"))
	await shot("fada")
	Outfit.set_all("isis",false)
	Outfit.set_all("flor",false)
	g.player.wear_outfit("")
	g.dress()
	g.show_stage("jogo")
	g._begin_play()
	g.coracao.enter()
	g.flor.grow = 2.75
	g.flor.play("howl")
	g.flor.sync_view()
	g.player.world_x += 80
	g.player.sync_view()
	g._update_camera(0.0)
	await shot("gigante")
	g.flor.grow = 1.0
	g.flor.sync_view()
	g.player.become("loba")
	g.player.sync_view()
	g.flor.visible = false
	assert(g.player.mat.get_shader_parameter("close_grid") == Vector2(6,10))
	await shot("montaria")
	g.player.wear_outfit("fada")
	g.player.sync_view()
	assert(g.player.mat.get_shader_parameter("close_grid") == Vector2.ZERO)
	assert(g.player.body.texture.resource_path.ends_with("loba_fada.png"))
	await shot("fada_montada")
	g.player.wear_outfit("")
	g.player.become("isis")
	g.player.sync_view()
	await shot("normal")
	print("CLOSE_OK")
	g.queue_free()
	await process_frame
	quit()
