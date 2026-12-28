extends SceneTree
## Uso manual de QA no Windows gráfico, com APPDATA de teste.
## Minimiza e restaura apenas a janela criada para este processo.
var steps:=0
var checks:=0
var errors:=0
var g

func _init()->void:
	call_deferred("run")

func pad()->Dictionary:
	steps+=1
	return {"dir":Vector2.ZERO,"run":false,"jump":false,"jump_held":false,"strong":false,"attack":false,"special":false,"dodge":false,"toy":false}

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		push_error(label)

func minimize(seconds:float)->void:
	root.mode=Window.MODE_MINIMIZED
	var stop:=Time.get_ticks_usec()+int(seconds*1000000)
	while Time.get_ticks_usec()<stop:await process_frame
	print("MIN69 modo ",g.mode," janela ",root.mode," pausa ",paused)
	check(root.mode==Window.MODE_MINIMIZED,"Windows confirmou janela minimizada")
	root.mode=Window.MODE_WINDOWED
	for i in 5:await process_frame
	check(root.mode==Window.MODE_WINDOWED,"janela restaurada")

func confirm()->void:
	for state in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=KEY_ENTER
		e.physical_keycode=KEY_ENTER
		e.pressed=state
		root.push_input(e,true)

func run()->void:
	if not OS.has_feature("windows") or DisplayServer.get_name()=="headless":
		print("MIN69 requer janela no Windows")
		quit(2)
		return
	preload("res://scripts/ensaio_v053.gd").isolate()
	if change_scene_to_file("res://scenes/main.tscn")!=OK:
		quit(2)
		return
	await scene_changed
	g=current_scene
	g.cinema.seen=15
	g.bot=pad
	for i in 30:await process_frame
	await minimize(.3)
	check(g.mode==0 and not paused,"título")
	g.visit_stage(4)
	for i in 60:await process_frame
	var before:=steps
	g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await physics_frame
	await physics_frame
	check(not paused and steps>before,"foco isolado não pausa")
	before=steps
	var hp:int=g.player.hp
	var start:Vector2=g.player.position
	g.player.buf="attack"
	await minimize(1.5)
	print("MIN69 antes ",before," depois ",steps," vida ",hp," / ",g.player.hp)
	check(steps==before and g.player.hp==hp and g.player.position==start,"sem avanço nem dano")
	check(paused and g.hud.menu_i==0 and g.player.buf=="","continuar e sem golpe pendente")
	check(g.audio.music.stream_paused,"tema suspenso")
	await minimize(.25)
	check(paused and steps==before,"repetir sem destravar")
	confirm()
	for i in 10:await process_frame
	check(not paused and steps>before and not g.audio.music.stream_paused,"retomou só após Enter")
	g._start_talk(Stage.INTRO,g._begin_play)
	await minimize(.3)
	check(not paused and g.mode==g.Mode.TALK,"sem menu sobre fala")
	g.bot=Callable()
	g.queue_free()
	await create_timer(.5).timeout
	print("MIN69 ",checks," falhas ",errors)
	quit(int(errors>0))
