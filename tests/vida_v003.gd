extends SceneTree
var g
var sky
var vida
var prefix: String
func _init() -> void:
	Save.on = false
	run.call_deferred()

func shot(label: String, expected: int) -> void:
	g.hud.queue_redraw()
	print("FLOR_",label," ",vida.gesto," frame=",vida.frame)
	if vida.gesto != expected:
		push_error("Gesto errado em "+label)
		quit(1)
		return
	if DisplayServer.get_name()=="headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../provas_v003/"+prefix+"_"+label+".png")
	if not FileAccess.file_exists(path):
		assert(root.get_texture().get_image().save_png(path)==OK)

func advance(n: int) -> void:
	for i in n:
		g.clock += 0.05
		g._view_all()
		sky._process(0.05)

func run() -> void:
	prefix = OS.get_cmdline_user_args()[0].get_file()
	Save.data = Save.blank()
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g._begin_play()
	g.set_physics_process(false)
	g.hud.get_parent().get_child(1).enabled = false
	vida = g.flor.get_node("VidaFlor")
	for n in g.world.get_children():
		if n.has_method("_story"): sky=n
	var p = g.player
	var w = g.flor
	g.go_timer = 0
	g.banner_t = 0
	p.world_x = 149
	w.world_x = 110
	p.play("idle")
	w.play("idle")
	w.facing = 1
	g.stars.clear()
	advance(128)
	await shot("sono",5)
	g.add_star(59.0,24.0,30.0)
	g._sweep(g.stars,Vector2(13,12),7.0,17.0)
	advance(10)
	assert(sky.hint.x<0 and w.body.flip_h)
	await shot("farejo",3)
	g.stars[0].node.visible=false
	g.stars.clear()
	g.add_star(154.0,24.0,30.0,{"x":100.0,"top":10.0,"on":true})
	g.stars[0].plat.x = 298.0
	g._sweep(g.stars,Vector2(13,12),7.0,17.0)
	advance(34)
	print('FLOR_HINT ',sky.hint,' ',g.stars[0].node.visible,' ',w.position)
	assert(sky.hint.x>225 and not w.body.flip_h and not g.stars[0].node.visible)
	await shot("pista",4)
	g.stars.clear()
	g.coin_count += 1
	advance(7)
	await shot("cauda",1)
	var e = g._add_enemy("bocejo",226.0,24.0)
	e.winding = true
	advance(7)
	await shot("alerta",0)
	e.dead=true
	e.visible=false
	e = g._add_enemy("manivela",226.0,24.0)
	advance(9)
	await shot("susto",2)
	e.dead=true
	e.visible=false
	g.enemies.clear()
	advance(22)
	g.wave += 1
	advance(16)
	await shot("abraco",6)
	Outfit.set_all("flor",true)
	Outfit.apply(w)
	advance(2)
	await shot("neon",6)
	w.play("bite")
	advance(1)
	assert(not vida.visible and w.body.self_modulate.a==1.0)
	print("FLOR_OK")
	quit()
