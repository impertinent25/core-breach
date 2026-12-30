extends SceneTree
const X := [42,1103,2710,11115,11702,13748,14420,15550,17060,17715,18170]
var g
func _init() -> void:
	Save.on=false
	run.call_deferred()
func run() -> void:
	Save.data=Save.blank()
	var label := OS.get_cmdline_user_args()[0].get_file()
	var dir := ProjectSettings.globalize_path("res://../provas_v011/"+label)
	assert(not DirAccess.dir_exists_absolute(dir))
	assert(DirAccess.make_dir_recursive_absolute(dir)==OK)
	seed(22)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.hud.curtain=0
	g.locked=true
	for i in X.size():
		g.cam_x=float(X[i])
		g.zone=Stage.zone_of(g.cam_x)
		for a in [g.player,g.flor]:
			a.world_x=g.cam_x+(130 if a==g.player else 95)
			a.world_z=27
			a.sync_view()
		g.clock=3.15
		g._tick_scenery(0.0)
		g._update_camera(0.0)
		g.banner_t=0
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		assert(g.get_node("Atracoes").count>=2)
		var pic := root.get_texture().get_image()
		assert(pic.save_png(dir+"/%02d.png"%i)==OK)
	var v=g.get_node("Atracoes")
	assert(v.count>=2)
	Settings.still_camera=true
	g.clock=4.3
	await process_frame
	await process_frame
	var fixed: float = v.t
	g.clock=7.1
	await process_frame
	await process_frame
	assert(v.t==fixed and v.count>=2)
	Settings.still_camera=false
	g.clock=9.3
	g.rescued+=1
	await process_frame
	await process_frame
	assert(v.cheer==9.3)
	var original:float=v.t
	paused=true
	g.clock+=3
	await process_frame
	await process_frame
	assert(v.t==original)
	paused=false
	print("CENAS ",X.size()," pausa, sem tremor, festa OK")
	quit()
