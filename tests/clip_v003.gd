extends SceneTree
## Captura opcional sem som. Requer uma pasta nova como único argumento.
func _init() -> void:
	Save.on = false
	run.call_deferred()

func run() -> void:
	var target := ProjectSettings.globalize_path("res://../provas_v022/"+OS.get_cmdline_user_args()[0])
	assert(not DirAccess.dir_exists_absolute(target))
	assert(DirAccess.make_dir_recursive_absolute(target)==OK)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var cinema := preload("res://scripts/sonhos.gd").new()
	layer.add_child(cinema)
	for i in 4:
		cinema.show_once(i)
		for j in cinema.FRAMES:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			assert(img.get_size()==Vector2i(480,270))
			assert(img.save_png(target+"/%04d.png"%(i*cinema.FRAMES+j))==OK)
			cinema.tick(1.0/cinema.FPS)
	print("CAPTURA_OK")
	quit()
