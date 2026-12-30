extends SceneTree
## Executar com --audio-driver Dummy --script tests/audio_v004.gd -- menu|pausa|janela|ciclos|liberar
## Antes, defina APPDATA em builds/qa_v004/audio_<rodada> (pasta de teste vazia).

func _init() -> void:
	var path := OS.get_user_data_dir().replace("\\","/").to_lower()
	if not path.contains("/qa_v004/audio_") or AudioServer.get_driver_name() != "Dummy":
		printerr("AUDIO_QA requer perfil isolado e driver Dummy")
		quit(2)
		return
	Save.base = "user://audio_qa"
	run.call_deferred()

func verify(ok: bool,label: String) -> void:
	if not ok:
		push_error("AUDIO_QA " + label)
		quit(3)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[0] if not args.is_empty() else "ciclos"
	verify(change_scene_to_file("res://scenes/main.tscn")==OK,"carregar")
	await scene_changed
	await create_timer(0.20).timeout
	var g = current_scene
	verify(g.audio.current=="tema_menu" and g.audio.music.playing,"tema inicial")
	print("AUDIO_QA inicio ",mode)
	if mode == "liberar":
		g.queue_free()
		await create_timer(0.30).timeout
		print("AUDIO_QA liberado")
		quit()
		return
	if mode in ["ciclos","pausa","janela"]:
		for i in (3 if mode=="ciclos" else 1):
			g.start_from(1,false)
			await process_frame
			verify(g.audio.current=="area1_carrossel","tema da parada")
			paused = true
			g.hud.open_menu()
			g.hud.menu_i = 8
			g.hud._menu_ok()
			verify(g.hud.save_result.begins_with("SALVO") and Save.peek(Save.slot)["places"]>=2,"salvar e reler")
			for level in [0,4]:
				Settings.sfx = level
				Settings.voice = level
				Settings.music = level
				g.audio.apply_volume()
				for name in ["Musica","Vozes","Efeitos"]:
					verify(AudioServer.is_bus_mute(AudioServer.get_bus_index(name))==(level==0),"canal "+name)
			g.audio.say("isis","pega")
			verify(g.audio.speakers["isis"].playing,"canal de voz")
			if mode == "pausa":
				print("AUDIO_QA sair da pausa")
				g.hud.menu_i = 10
				g.hud._menu_ok()
				return
			if mode == "janela":
				print("AUDIO_QA pedir fechamento")
				g.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
				return
			g.audio.play_music("area3_espelhos")
			g.audio.play_music("")
			await create_timer(1.85).timeout
			verify(not g.audio.music.playing and not g.audio.old.playing,"silêncio após duas trocas rápidas")
			if g.audio.music.playing or g.audio.old.playing:
				return
			g.audio.play_music("area1_carrossel")
			g.hud.menu_i = 9
			g.hud._menu_ok()
			await scene_changed
			g = current_scene
			verify(not paused and g.audio.current=="tema_menu" and g.audio.music.playing,"voltar ao menu")
			print("AUDIO_QA ciclo ",i+1)
	print("AUDIO_QA confirmar sair")
	g.hud.telas.ask = "sair"
	g.hud.telas._confirm()
