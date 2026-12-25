extends SceneTree
var g
var touch
func _init() -> void:
	Save.on = false
	run.call_deferred()
func shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var prefix := OS.get_cmdline_user_args()[0]
	print(label,":",img.save_png(ProjectSettings.globalize_path("res://../provas_v002/"+prefix+"_"+label+".png")))
func run() -> void:
	Save.data = Save.blank()
	Save.data.wallet = 8000
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g._begin_play()
	g.set_physics_process(false)
	g.hud.get_parent().get_child(1).enabled = false
	var life
	for child in g.flor.get_children():
		if child.has_method("update_pose"): life = child
	assert(life!=null)
	var sky
	for n in g.world.get_children():
		if n.has_method("_story"): sky=n
	assert(sky!=null)
	var p = g.player
	var w = g.flor
	g.star_count = 2
	g.go_timer = 0
	p.world_x = 149
	w.world_x = 110
	p.play("idle")
	w.play("idle")
	w.facing = 1
	g._view_all()
	g.clock = 0.1
	sky._process(0.05)
	g.hud.queue_redraw()
	await shot("vida")
	g.clock = 6.5
	life.first = 0
	life.delight = 0
	sky.quiet = 6.5
	g.stars.clear()
	g._view_all()
	sky._process(0.05)
	assert(life.sleeping)
	await shot("sono")
	g.add_star(59.0,24.0,30.0)
	g._sweep(g.stars,Vector2(13,12),7.0,17.0)
	g.clock=6.65
	sky._process(0.05)
	assert(sky.hint.x<0 and w.body.flip_h and not life.sleeping)
	await shot("pista")
	for d in g.stars: d.node.visible=false
	g.stars.clear()
	var e = g._add_enemy("manivela",226.0,24.0)
	e.winding = true
	e.sync_view()
	g.clock = 7.0
	g._view_all()
	sky._process(0.05)
	assert(life.fright>0 and not life.sleeping)
	g.hud.queue_redraw()
	await shot("chefe")
	e.dead = true
	e.visible = false
	g.enemies.clear()
	e.queue_free()
	for item in ["vacina","lapis","escudo","suco"]:
		p.give_toy(item)
		p.sel = p.bag.size()-1
		p._sync_toy()
		print(item,p.toy)
		g.hud.queue_redraw()
		await shot(item)
	p.height = 65
	g.clock = 8
	g._update_camera(0.2)
	g._view_all()
	sky._process(0.05)
	g.hud.queue_redraw()
	await shot("salto")
	p.height = 0
	p.become("flor")
	w.visible = false
	p.buf = "attack"
	p._tick_flor(0.016,Vector2.RIGHT)
	assert(p.flor_chain==1)
	for i in 2:
		p.hold_frame(4)
		p.buf="attack"
		p._tick_flor(0.016,Vector2.RIGHT)
	assert(p.flor_finish=="PRESA DE ESTRELA")
	p.set_state(Actor.State.IDLE,"idle")
	p.buf="attack"
	p._tick_flor(0.016,Vector2.RIGHT)
	p.hold_frame(4)
	p.buf="strong"
	p._tick_flor(0.016,Vector2.RIGHT)
	assert(p.flor_finish=="BOTE DA LUA")
	p.sync_view()
	g.hud.queue_redraw()
	await shot("combo")
	p.become("isis")
	w.visible=true
	p.world_x = 149
	w.world_x = 110
	g.coracao.step="cresce"
	g.coracao.t=2.4
	w.grow=2.4
	w.play("howl")
	g.clock=9.0
	g._view_all()
	sky._process(0.05)
	g.hud.queue_redraw()
	await shot("gigante")
	g.coracao.step="espera"
	g.cam_x = Stage.RIDE_X-120
	g._update_camera(0)
	w.grow=1.0
	g.trilho._mount()
	g.banner_t=0
	for i in 3:
		p.world_z = [10.0,25.0,40.0][i]
		p.height = 42 if i==1 else 0
		p.play("ride_jump" if i==1 else "ride")
		g.trilho._sync_saddle(0.016)
		assert(w.world_z==p.world_z and w.height==p.height and w.seat==p.seat+9)
		g.clock+=0.2
		g._view_all()
		g.hud.queue_redraw()
		await shot("montaria%d"%i)
	g.trilho._arrive()
	assert(w.seat==0 and p.seat==0 and w.vy>0)
	print("TOQUE_OK MONTARIA_OK")
	g.banner_t=0
	g._finish_stage()
	g.mode_t=7.1
	g.hud.queue_redraw()
	await shot("abraco")
	print("TOQUE_OK ROTEIRO_COMBOS_OK")
	quit()
