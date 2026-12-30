extends SceneTree
## A fila usa apenas silêncio em memória. Executar com --audio-driver Dummy em tempo real.
var audio: GameAudio
var player: AudioStreamPlayer
var bed: int

func _init() -> void:
	Save.on = false
	run.call_deferred()

func silent(key: String) -> AudioStreamWAV:
	var sample := AudioStreamWAV.new()
	var pcm := PackedByteArray()
	pcm.resize(9600)
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = 8000
	sample.data = pcm
	sample.take_over_path(GameAudio.DIR + "v_" + key + ".wav")
	return sample

func wait_for(test: Callable) -> void:
	var end := Time.get_ticks_msec() + 5000
	while not test.call():
		assert(Time.get_ticks_msec() < end)
		await process_frame

func run() -> void:
	Settings.voice = 6
	Settings.music = 5
	Settings.sfx = 4
	audio = GameAudio.new()
	root.add_child(audio)
	audio.folders.clear()
	player = audio.speakers["isis"]
	bed = AudioServer.get_bus_index("Musica")
	var base := Settings.db(Settings.music)
	var first := silent("qa_a")
	var second := silent("qa_b")
	var last := silent("qa_c")
	audio.cache["qa_a"] = first
	audio.cache["qa_b"] = second
	audio.cache["v_isis_vitoria"] = last
	audio.say("isis","qa_a")
	assert(player.playing and player.stream == first)
	audio.say("isis","qa_b",1.0,0.0,true)
	assert(player.stream == first and audio.pending_speech == second)
	audio.react("ISIS","!")
	assert(not audio.speakers["dupla"].playing)
	await wait_for(func(): return audio.speech_mix >= 0.99)
	assert(absf(AudioServer.get_bus_volume_db(bed) - base + 4.5) < 0.08)
	assert(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Efeitos")),Settings.db(4) - 3.0))
	paused = true
	await process_frame
	await process_frame
	assert(player.stream_paused and audio.pending_speech == second)
	paused = false
	await wait_for(func(): return player.stream == second)
	assert(player.playing)
	await wait_for(func(): return audio.speech_mix == 0.0 and not player.playing)
	assert(is_equal_approx(AudioServer.get_bus_volume_db(bed), base))
	print("FILA_PAUSA_OK")

	audio.say("isis","qa_a")
	audio.say("isis","qa_b",1.0,0.0,true)
	audio.say("isis","v_isis_vitoria",1.0,0.0,true)
	assert(player.stream == first and audio.pending_speech == last)
	await wait_for(func(): return player.stream == last)
	assert(player.playing and audio.pending_speech == null)
	audio.say("isis","qa_b",1.0,0.0,true)
	Settings.voice = 0
	audio.apply_volume()
	assert(not player.playing and audio.pending_speech == null)
	assert(is_equal_approx(AudioServer.get_bus_volume_db(bed), base))
	print("PRIORIDADE_MUDO_OK")

	Settings.voice = 6
	audio.apply_volume()
	audio.speech_bank = {"qa_a": first, "qa_b": second}
	audio.extras.assign(["qa_a","qa_b"])
	paused = true
	audio.preview()
	audio.preview()
	audio.preview()
	assert(player.stream == first and audio.preview_next)
	await wait_for(func(): return player.stream == second)
	assert(player.playing and not audio.preview_next)
	audio.stop_preview()
	paused = false
	assert(not player.playing)
	audio.say("isis","qa_a")
	audio.say("isis","qa_b",1.0,0.0,true)
	audio.queue_free()
	await process_frame
	await process_frame
	assert(is_equal_approx(AudioServer.get_bus_volume_db(bed),base))
	var next := GameAudio.new()
	root.add_child(next)
	assert(next.pending_speech == null and not next.speakers["isis"].playing)
	next.queue_free()
	await process_frame
	print("PREVIA_REENTRADA_OK")
	quit()
