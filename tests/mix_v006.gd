extends SceneTree
## Níveis independentes dos três canais. Não escreve configuração nem arquivos de progresso.

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var audio := GameAudio.new()
	root.add_child(audio)
	for level in range(Settings.STEPS + 1):
		Settings.music = Settings.STEPS - level
		Settings.sfx = level
		Settings.voice = (level + 5) % (Settings.STEPS + 1)
		audio.apply_volume()
		audio.apply_volume()
		var values := {"Musica": Settings.music, "Efeitos": level, "Vozes": Settings.voice}
		assert(Settings.sfx == level)
		for name: String in values:
			var bus := AudioServer.get_bus_index(name)
			var expected: float = Settings.db(values[name])
			if name == "Efeitos" and level > 0:
				expected -= 3.0
			assert(is_equal_approx(AudioServer.get_bus_volume_db(bus),expected))
			assert(AudioServer.is_bus_mute(bus) == (values[name] == 0))
	check_optional_audio(audio)
	audio.queue_free()
	await process_frame
	print("MIX_OK 11 níveis e 3 canais")
	quit()

## Um segundo de silêncio em memória permite testar o pacote opcional sem arquivos.
func check_optional_audio(audio: GameAudio) -> void:
	var fake := AudioStreamWAV.new()
	var buffer := PackedByteArray()
	buffer.resize(16000)
	fake.format = AudioStreamWAV.FORMAT_16_BITS
	fake.mix_rate = 8000
	fake.data = buffer
	fake.take_over_path(GameAudio.EXTRA_DIR + "qa.wav")
	audio.folders.clear()
	audio.extras.clear()
	var p: AudioStreamPlayer = audio.speakers["isis"]
	audio.preview()
	assert(not p.playing)
	audio.extras.append("qa")
	Settings.voice = 0
	audio.apply_volume()
	audio.preview()
	assert(not p.playing)
	Settings.voice = 6
	audio.apply_volume()
	Settings.extra_voice = false
	audio.preview()
	audio.say("isis", "qa")
	assert(not p.playing)
	Settings.extra_voice = true
	audio.preview()
	assert(p.playing and p.stream == fake and p.bus == "Vozes")
	audio.stop_preview()
	assert(not p.playing)
	audio.say("isis", "qa")
	assert(p.playing and p.pitch_scale == 1.0)
	p.stop()
	audio.say("isis", "qa")
	assert(not p.playing)
	print("EXTRA_OK")
