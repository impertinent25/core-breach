extends SceneTree
## Eventos sintéticos de teclado, controle e dois dedos. Pasta isolada de teste.
var g
var failures := 0

func _init() -> void:
	Save.on=false
	run.call_deferred()

func send(device: String,side: bool,down: bool) -> void:
	if device=="touch":
		var ui=g.get_meta("touch_ui")
		var event:=InputEventScreenTouch.new()
		event.position=ui._pad()+Vector2(38,0) if side else ui._center("dodge")
		event.index=1 if side else 2
		event.pressed=down
		ui._input(event)
	elif device in ["pad","remap"]:
		var b := InputEventJoypadButton.new()
		b.device=1
		b.button_index=JOY_BUTTON_DPAD_RIGHT if side else (JOY_BUTTON_LEFT_SHOULDER if device=="pad" else JOY_BUTTON_RIGHT_STICK)
		b.pressed=down
		Input.parse_input_event(b)
	else:
		var key := InputEventKey.new()
		key.keycode=KEY_RIGHT if side else (KEY_F if device=="F" else KEY_CTRL)
		key.physical_keycode=key.keycode
		key.pressed=down
		Input.parse_input_event(key)
	Input.flush_buffered_events()

func run() -> void:
	for device in ["F","Ctrl","pad","remap","touch"]:
		Save.data=Save.blank()
		g=load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		g._begin_play()
		g.locked=true
		g.wave=99
		g.player.wear_outfit("sereia")
		Settings.pad={"run":JOY_BUTTON_RIGHT_STICK} if device=="remap" else {}
		g._setup_input()
		for i in 3:
			await physics_frame
		send(device,true,true)
		if device in ["F","Ctrl"]:
			await physics_frame
			send(device,true,false)
			await physics_frame
			send(device,true,true)
		send(device,false,true)
		var roll := false
		var run_seen := false
		for i in 42:
			await physics_frame
			roll=roll or g.player.dodge_t>0
			run_seen=run_seen or g.player.anim=="run"
		send(device,true,false)
		send(device,false,false)
		for i in 17:
			await physics_frame
		print("INPUT ",device," roll=",roll," run=",run_seen)
		if not roll or not run_seen:
			failures+=1
		g.queue_free()
		await process_frame
	var choices := [""]+Loja.ids()+["unicornio","ceifadora",""]
	Save.base="user://qa_trajes_"+str(Time.get_ticks_usec())+"_"
	Save.on=true
	Save.use(0)
	Save.data.outfits=[""]+Loja.ids()
	Save.data.wallet=321
	for id in choices:
		Save.data.outfit=id
		if not Save.store():
			failures+=1
		Save.use(1)
		Save.use(0)
		if Save.data.outfit!=id or Save.data.wallet!=321:
			failures+=1
	print("TROCAS ",choices.size()," ERROS ",failures)
	quit(failures)
