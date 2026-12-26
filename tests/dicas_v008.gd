extends SceneTree
## Perfil de QA descartável, sem ler ou escrever partidas pessoais.

var game
var tips

func _init() -> void:
	if not OS.get_user_data_dir().replace("\\","/").to_lower().contains("/qa_v008/"):
		quit(2)
		return
	Save.on = false
	run.call_deferred()

func snap(id: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var path := OS.get_user_data_dir().path_join(id+".png")
		assert(root.get_texture().get_image().save_png(path)==OK)

func run() -> void:
	seed(12)
	Save.data = Save.blank()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	tips = game.hud.get_parent().get_child(2)
	assert(tips.COUNTERS.size()==5)
	game.hud.curtain = 0.0
	for sample in [false,true]:
		if sample:
			game.audio.extras.append("qa")
		game.hud.open_menu()
		paused = true
		game.hud.menu_i = game.hud._rows()-1
		game.hud._turn(-1)
		Settings.load_all()
		assert(not Settings.attack_tips)
		game.hud._menu_ok()
		Settings.load_all()
		assert(Settings.attack_tips)
		game.hud.queue_redraw()
		await process_frame
		await snap("opcoes"+str(sample))
		game.hud._close_menu()
	game.audio.extras.clear()
	game._begin_play()
	game.mode_t = 10.0
	game.wave = 99
	game.locked = true
	game.banner_t = 0.0
	game.player.world_x = 120.0
	game.player.world_z = 25
	game.player.sync_view()
	tips.set_process(false)
	for kind in tips.COUNTERS:
		var e = game._add_enemy(kind,205.0,25.0)
		e.sync_view()
		Settings.attack_tips = false
		tips._guide(.01)
		assert(not tips.readable)
		Settings.attack_tips = true
		tips._guide(.01)
		assert(tips.readable and tips.hint == kind)
		assert(PixelFont.width(kind.to_upper())+PixelFont.width(tips.COUNTERS[kind]) <= 135)
		tips.queue_redraw()
		game.hud.queue_redraw()
		await process_frame
		await snap(kind)
		game.player.height=93
		game.player.sync_view()
		tips._guide(.01)
		assert(not tips.readable)
		game.player.height=0
		game.player.sync_view()
		tips._guide(3.0)
		tips._guide(.1)
		assert(not tips.readable)
		game.enemies.erase(e)
		e.queue_free()
	print("DICAS_OK ",tips.shown.size())
	game.queue_free()
	await process_frame
	quit()
