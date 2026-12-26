extends "res://tests/test_playthrough.gd"
## A entrada é a do robô da campanha. Captura somente em perfil de QA.
## godot --write-movie ../qa_v005/amostra.avi --fixed-fps 30 --resolution 480x270 --windowed -s tests/filme_v005.gd
func _init() -> void:
	Save.on=false
	assert(OS.get_user_data_dir().replace("\\","/").to_lower().contains("/qa_v005/"),"Use um perfil QA com APPDATA em qa_v005")
	_run.call_deferred()

func _show_moves() -> Dictionary:
	var moves := _bot()
	if frame < 35:
		moves.dir=Vector2.ZERO
		moves.run=false
	elif frame<100:
		moves.dir=Vector2.RIGHT
		moves.run=frame>57
		moves.jump=frame==57
		moves.jump_held=frame>=57 and frame<83
		moves.attack=frame==88
	return moves

func _run() -> void:
	seed(11)
	Save.data=Save.blank()
	Save.data.outfits.append("unicornio")
	Save.data.outfit="unicornio"
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	assert(game.audio.music.stream.resource_path.ends_with("som_v005/menu.ogg"))
	print("MENU ",game.audio.music.stream.resource_path)
	var ui = game.hud.telas
	for i in 426:
		await physics_frame
		match i:
			85: ui.act(false,false,Vector2i.RIGHT)
			117: ui.act(true,false)
			288: ui.act(false,true)
			313: ui.act(false,false,Vector2i.LEFT)
			339: ui.act(true,false)
	assert(ui.screen=="mapa")
	ui.act(true,false)
	assert(game.cinema.visible)
	# Esperamos o filme de abertura para ouvir as três falas do portão.
	while game.cinema.visible:
		await physics_frame
	for line in 3:
		for i in 148:
			await physics_frame
		assert(game.talk_i==line)
		print("PORTAO ",game.talk[line][1]," ",game.audio.last_reply)
		game._tick_talk(0.0,true)
	game.bot=_show_moves
	game.hud.curtain=0.0
	assert(game.audio.current=="area1_carrossel")
	assert(game.audio.music.stream.resource_path.ends_with("som_v005/parque.ogg"))
	print("TRILHA ",game.audio.music.stream.resource_path)
	var actions: Dictionary={}
	for i in 900:
		await physics_frame
		frame+=1
		actions[game.player.anim]=true
		if i%120==0:
			print("QUADRO ", i, " ",game.player.anim," ",game.wave," ",game.audio.current)
	print("GAMEPLAY_OK ",actions.keys()," moedas ",game.coin_count," pontos ",game.score," efeitos ",game.audio.last_played.keys())
	quit()
