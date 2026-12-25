extends SceneTree

var failures := 0
func _init() -> void:
	Save.on = false
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("VOZES " + label)

func run() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	var a: GameAudio = g.audio
	var p: AudioStreamPlayer = a.speakers["dupla"]
	Settings.voice = 6
	a.apply_volume()
	check(p.bus=="Vozes","canal")
	for who in ["isis","flor"]:
		for i in 5:
			var take: AudioStream = load(a.STUDIO+who+"_"+str(i)+".wav")
			check(take != null and take.get_length() > .2 and take.get_length() < 1.0,who+str(i))
	g.start_game()
	check(g.cinema.visible and p.playing and p.stream.resource_path.ends_with("isis_0.wav"),"abertura")
	a.react("MARIA FLOR","AU!")
	check(p.stream.resource_path.ends_with("isis_0.wav"),"sem interrupção")
	await create_timer(.8).timeout
	g._physics_process(3.01)
	check(p.playing and p.stream.resource_path.ends_with("flor_0.wav"),"segunda legenda")
	g.cinema.skip = true
	g._physics_process(.02)
	await create_timer(1.15).timeout
	g.talk_i = 1
	g._tick_talk(.03,false)
	check(p.playing and p.stream.resource_path.ends_with("isis_1.wav"),"diálogo Isis")
	await create_timer(.8).timeout
	g.talk_chars = 0
	g._tick_talk(.03,false)
	check(p.playing and p.stream.resource_path.ends_with("isis_4.wav"),"alternância")
	await create_timer(1.1).timeout
	g.talk_chars = 0
	g.talk_i = 2
	g._tick_talk(.03,false)
	check(p.playing and p.stream.resource_path.ends_with("flor_4.wav"),"diálogo Flor")
	Settings.voice = 0
	a.apply_volume()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Vozes")),"silenciar")
	await create_timer(1.12).timeout
	a.react("ISIS","TCHAU!")
	check(not p.playing,"não iniciar em silêncio")
	g.queue_free()
	await create_timer(.3).timeout
	print("VOZES_ERROS ",failures)
	quit(failures)
