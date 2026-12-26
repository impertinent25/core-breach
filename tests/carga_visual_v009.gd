extends SceneTree
## Capturas dirigidas sem inimigos, usando o relógio e as poses da carga real.
var game
var dest: String
var count := 0

func _init() -> void:
	Save.on = false
	run.call_deferred()

func capture(key: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	assert(im.get_size()==Vector2i(480,270))
	assert(im.save_png(dest.path_join(key+".png"))==OK)
	count+=1

func run() -> void:
	var tag := OS.get_cmdline_user_args()[0].get_file()
	dest = ProjectSettings.globalize_path("res://../provas_v009/"+tag)
	assert(not DirAccess.dir_exists_absolute(dest))
	assert(DirAccess.make_dir_recursive_absolute(dest)==OK)
	Save.data = Save.blank()
	seed(106)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game._begin_play()
	game.hud.curtain = 0
	game.banner_t = 0
	for prop in game.props:
		prop.node.queue_free()
	game.props.clear()
	game.flor.visible = false
	var hero: Player = game.player
	assert(game.world.has_node("CargaFX"))
	var fx = game.world.get_node("CargaFX")
	fx.set_process(false)
	for kind: String in preload("res://scripts/cargas.gd").DATA:
		hero.become(kind if kind in ["flor","loba"] else "isis")
		hero.equip(kind)
		if kind in ["agua","lapis"]:
			hero.give_toy(kind)
		hero.world_x=154
		hero.world_z=37
		hero.facing=1
		assert(hero.charge_kind()==kind)
		var hit := -1
		for i in 138:
			var pad := {"dir":Vector2.ZERO,"strong":i==0,"strong_held":i<60,"strong_released":i==60}
			game.clock+=1.0/60
			hero.tick(1.0/60,pad)
			hero.sync_view()
			fx._process(1.0/60)
			if i==29 or i==59:
				assert(fx.visible and fx.kind==kind and fx.prepared and (fx.energy==1)==(i==59))
				await capture(kind+("_cheia" if i==59 else "_meia"))
			if fx.fired and hit<0:
				assert(hero.frame_index()==hero.move["from"])
				hit=i
			if hit>=0 and i==hit+6:
				assert(fx.sheets.has(kind) and fx.sheets.has("preparo"))
				await capture(kind+"_golpe")
		print("CARGA_FX ",kind," ",hit)
		assert(hit>=60 and not fx.visible)
	print("FOTOS ",count)
	quit()
