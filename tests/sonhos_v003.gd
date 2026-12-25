extends SceneTree
## Arquivo de teste isolado, sem tocar nos três espaços de jogo.
var g
func _init() -> void:
	Save.base = "user://qa_sonhos_" + str(Time.get_ticks_usec()) + "_"
	run.call_deferred()

func fresh() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame

func check_frame(id: int) -> void:
	assert(g.cinema.visible and g.cinema.shot == id)
	assert(g.cinema.sheet.get_size() == Vector2(3840,2160 if g.cinema.pages.size()==3 else 1620))
	var before: float = g.play_time
	var elapsed: float = g.mode_t
	for n in [45,132]:
		while g.cinema.cell < n:
			await physics_frame
		if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size():
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			assert(img.get_size() == Vector2i(480,270))
			var target := ProjectSettings.globalize_path("res://../provas_v022/"+OS.get_cmdline_user_args()[0]+"_%d_%d"%[id,n])
			assert(img.save_png(target+".png")==OK)
			img.resize(1920,1080,Image.INTERPOLATE_NEAREST)
			assert(img.save_png(target+"_hd.png")==OK)
	assert(g.play_time == before and g.mode_t == elapsed)
	if id == 0 or id == 2:
		var e := InputEventScreenTouch.new()
		e.position = Vector2(453,94)
		e.pressed = true
		root.push_input(e,true)
		e.pressed = false
		root.push_input(e,true)
	elif id == 1:
		g.using_pad = true
		var e := InputEventKey.new()
		e.keycode = KEY_J
		e.physical_keycode = KEY_J
		e.pressed = true
		root.push_input(e,true)
		e.pressed = false
		root.push_input(e,true)
	else:
		for i in 110:
			await physics_frame
	await physics_frame
	await physics_frame
	assert(not g.cinema.visible and not paused)
	if id == 1:
		assert(not g.using_pad and g.label("attack")=="J")
	g._film(id)
	assert(not g.cinema.visible)
	print("FILME_OK ", id)

func run() -> void:
	await fresh()
	g.start_from(0,false)
	await check_frame(0)
	assert(g.mode==1 and g.talk_i==0)
	g._begin_play()
	g.wave = 3
	g.cam_x = 1880
	g._tick_waves()
	await check_frame(1)
	g._set_mode(2)
	g.coracao.enter()
	g.coracao.t = 1.31
	g.coracao._grow(0.02)
	await check_frame(2)
	assert(g.player.is_loba() and g.coracao.step=="luta")
	g._finish_stage()
	await check_frame(3)
	assert(g.mode==4 and Save.data.run.is_empty())
	Save.data.run = {"at":0, "score":987, "lives":3, "hp":14, "meter":2, "coins":7, "stars":1, "continues":0, "best_hits":3, "rescued":2, "time":66.0, "bag":[{"kind":"lapis","uses":3}], "selected":0}
	var old := FileAccess.open(Save._path(Save.slot),FileAccess.WRITE)
	old.store_string(JSON.stringify(Save.data))
	old.close()
	g.queue_free()
	await process_frame
	await fresh()
	g.start_from(0,true)
	assert(not g.cinema.visible and g.score==987 and g.coin_count==7 and g.player.bag[0].uses==3)
	assert(Save.peek(Save.slot).run.films==1)
	print("SAVE_V002_OK")
	Save.erase(Save.slot)
	g.queue_free()
	await process_frame
	quit()
