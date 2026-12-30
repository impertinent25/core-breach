extends SceneTree
var g
var tag: String
func _init() -> void:
	Save.on = false
	tag = OS.get_cmdline_user_args()[0]
	check.call_deferred()

func shot(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../provas_v002/"+tag+"_"+label+".png")
	assert(not FileAccess.file_exists(path))
	var image := root.get_texture().get_image()
	assert(image.save_png(path) == OK)
	print(label," ",image.get_size())

func check() -> void:
	for i in [1,3,4,8,0]:
		seed(671)
		Save.data = Save.blank()
		g = load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		await physics_frame
		g.start_from(i,false)
		g.hud.visible = false
		g.bot = func() -> Dictionary: return {"dir":Vector2.ZERO}
		for k in 15:
			await physics_frame
		g.set_physics_process(false)
		g._view_all()
		match i:
			1:
				await shot("antes")
				Save.data["places"] = 3
				await shot("depois")
				for k in 5:
					var e = g._add_enemy(["mordeficha","pisca","caramelo","rodaranha","suspiro"][k],g.cam_x+33+k*61,19 if k%2 else 38)
					e.play("idle",true)
					e.sync_view()
				g.player.visible = false
				g.flor.visible = false
				await shot("monstros")
			3:
				g.poco.level = 22.0
				g.poco._draw_goo(0.016)
				await shot("calda")
				g.clock += 0.42
				g.poco._draw_goo(0.016)
				await shot("onda")
			4:
				g.cam_x = 13330.0
				g.world.position = Vector2(-13330,0)
				g.player.world_x = 13460
				g.flor.world_x = 13418
				g.player.world_z = 14
				g.flor.world_z = 24
				g.player.play("walk",true)
				g.player.anim_t = 0.23
				Outfit.set_all("isis",true)
				Outfit.apply(g.player)
				g._view_all()
				g.espelho.draw()
				await shot("espelhos")
				var seen := 0
				for k in g.espelho.used:
					var m = g.espelho.pool[k]
					if m.material == g.espelho.stand_mat:
						seen += 1
						assert(m.frame == g.player.body.frame)
						assert(m.texture == g.player.body.texture)
				assert(seen == 3)
				g.player.facing *= -1
				g.player.anim_t += 0.16
				g._view_all()
				g.espelho.draw()
				await shot("virada")
				for k in g.espelho.used:
					var m = g.espelho.pool[k]
					if m.material == g.espelho.stand_mat:
						assert(m.frame == g.player.body.frame)
				print("REFLEXOS_OK")
			0:
				g.mode = 2
				Save.data["clears"] = 1
				await shot("festival")
			8:
				Save.data["places"] = 10
				await shot("algodao")
		g.queue_free()
		await process_frame
	print("MUNDO_OK")
	quit()
