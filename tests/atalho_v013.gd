extends SceneTree
## Eventos sintéticos de teclado, controle e toque. Pasta isolada de teste.
var g
var failures := 0

func _init() -> void:
	Save.on=false
	run.call_deferred()

func send(device: String,down: bool) -> void:
	if device=="touch":
		var ui=g.get_meta("touch_ui")
		var event:=InputEventScreenTouch.new()
		event.position=ui._center("special")
		event.index=2
		event.pressed=down
		ui._input(event)
	elif device in ["pad","remap"]:
		var b := InputEventJoypadButton.new()
		b.device=1
		b.button_index=(JOY_BUTTON_B if device=="pad" else JOY_BUTTON_RIGHT_STICK)
		b.pressed=down
		Input.parse_input_event(b)
	else:
		var key := InputEventKey.new()
		key.keycode=KEY_L if device=="L" else KEY_C
		key.physical_keycode=key.keycode
		key.pressed=down
		Input.parse_input_event(key)
	Input.flush_buffered_events()

var launches := 0
func trace(_who: Actor) -> void:
	if g.player.is_special():
		launches+=1

func run() -> void:
	for device in ["L","C","pad","remap","touch"]:
		Save.data=Save.blank()
		g=load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		g._begin_play()
		g.locked=true
		g.wave=99
		g.player.wear_outfit("unicornio")
		g.player.attack_started.connect(trace)
		launches=0
		Settings.pad={"special":JOY_BUTTON_RIGHT_STICK} if device=="remap" else {}
		g._setup_input()
		for i in 3:
			await physics_frame
		g.player.meter=9
		send(device,true)
		for i in 3:
			await physics_frame
		send(device,false)
		for i in 12:
			await physics_frame
		var blocked: bool = launches==0 and g.player.meter==9 and g.player.special_deck.is_empty()
		g.player.meter=10
		send(device,true)
		for i in 6:
			await physics_frame
		var live: bool = launches==1 and g.player.is_special() and g.player.meter==0 and g.player.special_deck.size()==2
		g.player.meter=10
		for i in 165:
			await physics_frame
		send(device,false)
		for i in 4:
			await physics_frame
		var finish: bool = launches==1 and not g.player.is_special() and g.player.meter==10 and g.player.special_deck.size()==2
		print("TECLA ",device," ",blocked," ",live," ",finish)
		if not blocked or not live or not finish:
			failures+=1
		g.queue_free()
		await process_frame
	# Variedade na troca de trios e independência do sorteio dos demais ataques.
	var player := Player.new()
	player.special_rng.seed=13
	var sequences := {}
	var trio := []
	var prior := -1
	var totals := [0,0,0]
	seed(123)
	var sample := randi()
	seed(123)
	for i in 3000:
		player._draw_special()
		var current := player.special_card
		if current==prior or current in trio:
			failures+=1
		totals[current]+=1
		prior=current
		trio.append(current)
		if trio.size()==3:
			sequences[str(trio)]=true
			trio.clear()
	if randi()!=sample or sequences.size()!=6 or totals!=[1000,1000,1000]:
		failures+=1
	player.free()
	print("TRIOS ",sequences.size()," TOTAIS ",totals)
	print("ATALHO_ERROS ",failures)
	quit(failures)
