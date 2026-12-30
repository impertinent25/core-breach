extends SceneTree
var g
var tag := "antes"
var target := 0.0
func _init() -> void:
	Save.on = false
	tag = OS.get_cmdline_user_args()[0]
	run.call_deferred()

func save_view(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://../provas_v002/"+tag+"_"+name)
	assert(not FileAccess.file_exists(path+".png"))
	image.save_png(path+".png")
	image.resize(1920,1080,Image.INTERPOLATE_NEAREST)
	image.save_png(path+"_1080.png")
	print(name," frame_clock=",g.clock," cam=",g.cam_x," left=",g.indoor_mat.get_shader_parameter("left_k")," right=",g.indoor_mat.get_shader_parameter("right_k")," xy=", g.player.world_x," ",g.player.world_z)

func run() -> void:
	for x in [960,800,1190]:
		seed(11)
		Save.data = Save.blank()
		g = load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		await physics_frame
		g.start_from(1,false)
		if x == 800:
			g.hud.curtain = 0.0
			g.banner_t = 0.0
		g.cam_x = float(x)
		g.player.world_x = float(x+100)
		g.flor.world_x = float(x+66)
		g.hud.get_parent().get_child(1).enabled = false
		for frame in 180:
			await physics_frame
			if frame == 10 and x == 800:
				await save_view("passagem")
		await save_view(str(x))
		if x == 960:
			g.hud.visible = false
			await save_view("limpo")
		g.queue_free()
		await process_frame
	quit()
