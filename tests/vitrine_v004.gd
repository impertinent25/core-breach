extends SceneTree
func _init() -> void:
	Save.on = false
	run.call_deferred()
func run() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.show_stage("roupas")
	g.hud.telas.screen="roupas"
	g.hud.telas.out_i=8
	g.hud.curtain=0
	g.player.wear_outfit("fada")
	g.player.sync_view()
	var full := Rect2i()
	for dress in Loja.ids():
		var sheet := Sheets.dress_path("isis",dress)
		var img := (load(sheet) as Texture2D).get_image()
		var bounds := Rect2i()
		var detail_path := "res://assets/close/roupas/isis_%s.png" % dress
		if OS.get_cmdline_user_args()[0] == "depois":
			var detail := (load(detail_path) as Texture2D).get_image()
			for n in 16:
				var box := detail.get_region(Rect2i(n%4*352, floori(n/4.0)*248,352,248)).get_used_rect()
				var fit := Rect2((Vector2(box.position)*0.5 - Vector2(72,106))*g.player.grow+g.player.position*1.5,Vector2(box.size)*g.player.grow*0.5)
				assert(fit.has_area() and fit.position.x>=1 and fit.end.x<210 and fit.position.y>30 and fit.end.y<229,dress + str(fit))
		for n in 16:
			var r := img.get_region(Rect2i(n*176,0,176,124)).get_used_rect()
			bounds = bounds.merge(r) if bounds.has_area() else r
		full = full.merge(bounds) if full.has_area() else bounds
		if bounds.position.x <= 46:
			print(dress, " ", bounds)
	print("LIMITES ",full)
	for target in [g.player,g.flor]:
		var im: Image = target.body.texture.get_image()
		var rect: Rect2i = im.get_region(Rect2i(Vector2i.ZERO,Vector2i(int(target._info.w),int(target._info.h)))).get_used_rect()
		print(target.sheet, " ", rect, " origem ", target.position*1.5)
	await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("res://../provas_v004/"+OS.get_cmdline_user_args()[0].get_file()+"_vitrine.png")
	assert(not FileAccess.file_exists(file))
	assert(root.get_texture().get_image().save_png(file)==OK)
	print("VITRINE_OK")
	var started := DisplayServer.window_get_mode()
	print("INICIAL ", started)
	var windowed := started==DisplayServer.WINDOW_MODE_WINDOWED
	for fullscreen in [windowed,not windowed]:
		var key := InputEventKey.new()
		key.keycode = KEY_F11
		key.physical_keycode = KEY_F11
		key.pressed = true
		Input.parse_input_event(key)
		key = key.duplicate()
		key.pressed = false
		Input.parse_input_event(key)
		for k in 12:
			await process_frame
		var mode := DisplayServer.window_get_mode()
		print("F11 ",mode," esperado ",fullscreen," viewport ",root.get_texture().get_size())
		assert((mode in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN])==fullscreen)
		assert(root.get_texture().get_size()==Vector2(480,270))
	print("F11_OK")
	g.queue_free()
	await process_frame
	quit()
