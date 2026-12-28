extends SceneTree

func _init()->void:
	run.call_deferred()

func run()->void:
	var audio:=GameAudio.new()
	root.add_child(audio)
	audio.folders.clear()
	var seen:={}
	for key in GameAudio.FOREST:
		audio.play_music(key)
		var sound:=audio.music.stream
		assert(sound!=null and sound.loop and sound.get_length()>1)
		assert(not seen.has(sound.resource_path))
		seen[sound.resource_path]=true
		assert(sound.resource_path.begins_with(GameAudio.DIR))
	for key in GameAudio.TRACKS:
		assert(not seen.has(audio.stream(key).resource_path))
	for key in ["cano_1","vento","bolha","nota1","nota2","nota3","energia","magia_forte","acorde","fusao"]:
		assert(audio.stream(key)!=null)
	assert(audio.air.bus=="Efeitos" and audio.music.bus=="Musica")
	audio.queue_free()
	await process_frame
	await create_timer(.24).timeout
	print("SOM051_OK")
	quit()
