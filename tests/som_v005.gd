extends SceneTree
## Rodar fora do perfil real com --audio-driver Dummy --script tests/som_v005.gd
var a: GameAudio
var failures := 0

func _init() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		quit(2)
		return
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error("SONS_FALHA " + label)
		failures += 1

func run() -> void:
	a = GameAudio.new()
	root.add_child(a)
	await process_frame
	# Conferir antes de stream() aquecer o cache por conta própria.
	var prepared := []
	if OS.has_feature("windows"):
		for key in a.BOSS_LAYERS:
			var layer = a.cache.get(key)
			check(layer is AudioStreamOggVorbis,"camada pronta na abertura " + key)
			prepared.append(layer)
	for key in a.TRACKS:
		var track := a.stream(key)
		check(track is AudioStreamOggVorbis and track.resource_path.begins_with(a.STUDIO),key)
		if track != null:
			check(track.get_length()>4.0,key)
	for key in a.CLIPS:
		var clip := a.pick(key)
		check(clip is AudioStreamWAV and clip.get_length()>0.09 and clip.resource_path.begins_with(a.STUDIO),key)
		a.sfx(key)
	print("SONS_ATIVOS ",a.TRACKS.size()," ",a.CLIPS.size())
	a.play_music("tema_menu")
	a.music.seek(a.music.stream.get_length()-0.15)
	await create_timer(0.45).timeout
	check(a.music.playing and a.music.stream.loop,"loop do menu")
	a.play_music("area1_carrossel")
	check(a.old.playing and a.music.playing,"sobreposição")
	await create_timer(1.03).timeout
	check(not a.old.playing and a.music.playing,"transição completa")
	a.play_boss()
	var boss := a.music.stream as AudioStreamSynchronized
	check(boss != null and boss.stream_count == 3,"três camadas")
	for i in 3:
		if not prepared.is_empty():
			check(boss.get_sync_stream(i) == prepared[i],"reutilizou a camada preparada")
		check(is_equal_approx(boss.get_sync_stream(i).get_length(),40.0),"duração de camada")
		check(boss.get_sync_stream(i).loop,"camada em loop")
	a.boss_phase(1)
	a.boss_phase(2)
	await create_timer(2.18).timeout
	for i in 3:
		if not prepared.is_empty():
			check(boss.get_sync_stream(i) == prepared[i],"reutilizou a camada preparada")
		check(absf(boss.get_sync_stream_volume(i))<0.02,"fase do chefe")
	for volume in [0,4]:
		Settings.music=volume
		Settings.sfx=volume
		Settings.voice=volume
		a.apply_volume()
		for bus in ["Musica","Vozes","Efeitos"]:
			check(AudioServer.is_bus_mute(AudioServer.get_bus_index(bus))==(volume==0),bus)
	a.victory()
	check(a.current=="vitoria" and not a.music.stream.loop,"vitória única")
	a.music.seek(a.music.stream.get_length()-0.24)
	await create_timer(0.91).timeout
	check(a.current=="tema_menu" and a.music.playing,"retorno ao tema")
	a.play_music("area3_espelhos")
	a.play_music("")
	await create_timer(1.03).timeout
	check(not a.old.playing and not a.music.playing,"silêncio")
	a.queue_free()
	await create_timer(.25).timeout
	print("SONS_ERROS ",failures)
	quit(failures)
