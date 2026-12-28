extends SceneTree
var g
var t
func _init() -> void:
	Save.on = false
	run.call_deferred()

func click_at(pos: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = pos
	e.pressed = true
	root.push_input(e,true)
	e.pressed = false
	root.push_input(e,true)

func hit(kind: String, index := -1) -> void:
	for item in t.hot:
		if item[1] == kind and (index < 0 or index == item[2]):
			click_at(item[0].get_center())
			return
	print("MISSING ",kind," ",index," ",t.screen)

func wait_view() -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw

func run() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	t = g.hud.telas
	await wait_view()
	for repeat in 2:
		for i in [0,1,2,3,4,5,6,7,8]:
			print("main ",i)
			hit("main",i) if i < 7 else hit("album" if i == 7 else "colecao")
			await wait_view()
			print("screen ",t.screen," ask ",t.ask," paused ",paused)
			if paused:
				click_at(g.hud.menu_hot[0][0].get_center())
			else:
				hit("back")
			await wait_view()
			if t.screen != "" or t.ask != "" or paused:
				print("FAIL ",i)
				quit(1)
				return
	hit("main",1)
	await wait_view()
	hit("map",0)
	await wait_view()
	hit("ok")
	await wait_view()
	assert(g.mode != 0)
	if g.cinema.visible:
		click_at(Vector2(421,15))
		await wait_view()
		assert(not g.cinema.visible)
	g._begin_play()
	paused = true
	g.hud.open_menu()
	g.hud.menu_more = true      # salvar fica atrás de "Mais opções"
	await wait_view()
	for spot in g.hud.menu_hot:
		if g.hud.MENU[spot[1]] == "SALVAR JOGO":
			click_at(spot[0].get_center())
			break
	await wait_view()
	assert(g.hud.save_result.begins_with("SALVO"))
	for spot in g.hud.menu_hot:
		if g.hud.MENU[spot[1]] == "VOLTAR AO MENU":
			click_at(spot[0].get_center())
			break
	await wait_view()
	assert(current_scene != null and current_scene.mode == 0)
	print("MENU_OK")
	quit()
