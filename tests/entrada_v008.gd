extends SceneTree
## Exercita o InputMap, o martelo virtual e a física do jogo com eventos sintéticos.
var g
var errors := 0

func _init() -> void:
	Save.on = false
	run.call_deferred()

func send(device: String, down: bool, cancel := false) -> void:
	if device == "touch":
		var t := InputEventScreenTouch.new()
		t.position = g.get_meta("touch_ui")._center("strong")
		t.index = 2
		t.pressed = down
		t.canceled = cancel
		g.get_meta("touch_ui")._input(t)
	elif device in ["pad","remap"]:
		var b := InputEventJoypadButton.new()
		b.device = 1
		b.button_index = JOY_BUTTON_Y if device == "pad" else JOY_BUTTON_RIGHT_STICK
		b.pressed = down
		Input.parse_input_event(b)
	else:
		var k := InputEventKey.new()
		k.physical_keycode = KEY_K if device == "K" else KEY_X
		k.keycode = k.physical_keycode
		k.pressed = down
		Input.parse_input_event(k)
	Input.flush_buffered_events()

func run() -> void:
	for test in ["K","X","pad","remap","touch","tap","cancel","focus","pause","talk","hitstop","hurt","death","disconnect","partial"]:
		g = load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		g._begin_play()
		g.locked = true
		g.wave = 99
		Settings.pad = {"strong":JOY_BUTTON_RIGHT_STICK} if test=="remap" else {}
		g._setup_input()
		var p: Player = g.player
		var device: String = {"tap":"K","cancel":"touch","disconnect":"pad"}.get(test,test)
		for i in 3:
			await physics_frame
		send(device,true)
		for i in (5 if test == "tap" else (30 if test == "partial" else 68)):
			await physics_frame
		var ok: bool = p.charging and (test in ["tap","partial"] or p.charge==1)
		match test:
			"pause":
				paused = true
				g.hud.open_menu()
			"talk":
				g._set_mode(g.Mode.TALK)
				g._set_mode(g.Mode.PLAY)
			"focus": g.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
			"hitstop": g.hitstop = 0.04
			"hurt","death":
				p.invuln = 0
				p.take_hit(1,999 if test=="death" else 1,5,20)
			"disconnect": g._on_joy(1,false)
		send(device,false,test == "cancel")
		paused = false
		for i in 6:
			await physics_frame
		if test in ["cancel","focus","pause","talk","hurt","death","disconnect"]:
			ok = ok and not p.charging and p.state != Actor.State.ATTACK and not p.move.has("charged")
		elif test=="tap":
			ok = ok and not p.charging and p.state == Actor.State.ATTACK and not p.move.has("charged")
		else:
			ok = ok and not p.charging and p.move.get("charged","")=="martelo" and (p.move.power==1 if test!="partial" else p.move.power<0.6)
		print(test," ",ok," ",p.state," ",p.move.get("charged",""))
		if not ok:
			errors += 1
		g.queue_free()
		await process_frame
	print("INPUT_ERROS ",errors)
	quit(errors)
