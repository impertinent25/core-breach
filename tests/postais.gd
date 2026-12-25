extends SceneTree
func _init() -> void:
	Save.on = false
	run.call_deferred()
func run() -> void:
	for i in 10:
		var g = load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		await physics_frame
		g.start_from(i,false)
		g.hud.visible = false
		for j in 90:
			await physics_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		print(i, img.get_size(), img.save_png("res://assets/album_v001/%d.png"%i))
		g.queue_free()
		await process_frame
	quit()
