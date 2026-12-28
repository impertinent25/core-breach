extends SceneTree

var g
var park
var errors := 0
var suffix := "a"
func _init() -> void:
	Save.on = false
	if OS.get_cmdline_user_args().size():
		suffix = OS.get_cmdline_user_args()[0]
	run.call_deferred()

func check(ok: bool,key: String) -> void:
	if not ok:
		errors += 1
		push_error("PARQUE falha " + key)

func snap(label: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	pic.resize(480,270,Image.INTERPOLATE_NEAREST)
	var path := ProjectSettings.globalize_path("res://../provas_v003/parque_"+label+"_"+suffix+".png")
	check(not FileAccess.file_exists(path) and pic.save_png(path)==OK,label)
	print("PARQUE ",label)

func run() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_physics_process(false)
	g.start_from(1,false)
	g.hud.visible = false
	park = g.get_node("ParqueVivo")
	check(park.walls.size()==2,"paredes")
	for case in [["carrossel",1103.0,0],["espelhos",13748.0,2],["algodao",17060.0,3],["festival",260.0,4]]:
		g.cam_x = case[1]
		g.zone = Stage.zone_of(g.cam_x)
		g.clock = 3.1
		if case[0]=="algodao":
			g.torre.jump_to_roof()
			g.torre.t = 2.0
			g.torre.tick(0.016)
			g.shake = 0.0
		for actor in [g.player,g.flor]:
			actor.world_x = g.cam_x+(75 if actor == g.player else 114)
			actor.world_z = 39
			actor.height = 0.0
			actor.ground = 0.0
			actor.sync_view()
		g._tick_scenery(0.0)
		for step in 3:
			var after := step == 1
			Save.data["restauros"] = 0
			if after:g.restaurar(case[2])
			Save.data["clears"] = int(after and case[0]=="festival")
			g._update_camera(0.0)
			await process_frame
			await process_frame
			if step < 2:
				await snap(case[0]+("_depois" if after else "_antes"))
			if case[0]=="carrossel":
				check((park.walls[0].texture == park.WALLS[0])==after,"troca parede")
				check((g.horses[0].texture==park.PONIES)==after,"cavalos")
				for i in 2:
					var body = [g.player,g.flor][i].body
					check(park.water[i].visible and park.water[i].texture == body.texture and park.water[i].frame == body.frame,"reflexo")
			if case[0]=="espelhos":
				check(park.restored==after,"espelhos")
			if case[0]=="algodao":
				check((g.torre.ride.texture==park.PUFF)==after,"montaria do Barão")
			if case[0]=="festival":
				check(park.carnival==after,"festa")
	print("PARQUE ERROS ",errors)
	g.queue_free()
	await process_frame
	quit(errors)
