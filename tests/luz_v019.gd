extends SceneTree
func _init() -> void:
	run.call_deferred()
func run() -> void:
	var scene := preload("res://scripts/sonhos.gd").new()
	root.add_child(scene)
	var output := ""
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		output=ProjectSettings.globalize_path("res://../provas_v022/"+args[0].get_file())
		if DirAccess.dir_exists_absolute(output) or DirAccess.make_dir_recursive_absolute(output)!=OK:
			quit(1)
			return
	for i in 4:
		scene.show_once(i)
		for k in scene.FRAMES:
			assert(scene.visible and scene.cell==k)
			var f:int=scene.STILLS[i][k/45] if Settings.still_camera else k
			if scene.pages.size()==1:
				f=f*48/scene.FRAMES
			assert(scene.film.frame==f%64 and scene.film.texture==scene.pages[f/64])
			assert(PixelFont.width(scene.FALAS[i][int(k>=scene.REPLY)][1],2)<=478)
			if k in [25,65,105] and output!="":
				await process_frame
				await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image()
				assert(im.save_png(output.path_join("%02d_%02d.png"%[i,k]))==OK)
			scene.tick(1.0/scene.FPS)
		assert(not scene.visible and scene.film.texture==null)
	assert(scene.seen==15)
	print("LUZ_V019 4 filmes e 720 passos OK")
	quit()
