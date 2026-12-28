extends SceneTree
## Simula o ciclo mobile no PC. Sem acesso a microfone, arquivos de save ou dispositivos.
const Trial:=preload("res://scripts/ensaio_v053.gd")
var g
var ui
var checks:=0
var errors:=0
var ends:=0
var conflicts:=0
var backwards:=0
var last_pos:=0.
var origin:AudioStream
var theme:AudioStreamPlayer

func _init()->void:
	Trial.isolate()
	run.call_deferred()

func verify(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FALHA ",label)

func tick(n:int)->void:
	for i in n:await physics_frame

func touch(id:int,point:Vector2,down:bool)->void:
	var event:=InputEventScreenTouch.new()
	event.index=id
	event.position=point
	event.pressed=down
	root.push_input(event,true)

func sample()->void:
	var s:AudioStreamPlayer=g.audio.speakers.dupla
	var other:AudioStreamPlayer=g.audio.speakers.isis
	if s.playing:
		var p:=s.get_playback_position()
		if other.playing or s.stream!=origin:conflicts+=1
		if p+.01<last_pos:backwards+=1
		last_pos=p
	if g.audio.old.playing and g.audio.old.stream==theme.stream:conflicts+=1

func run()->void:
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	ui=g.get_meta("touch_ui")
	g.cinema.seen=15
	g.visit_stage(1)
	await tick(120)
	# A criação da janela no PC pode emitir FOCUS_OUT. Só simule o celular
	# depois que o cenário estiver ativo e antes de introduzir os dois dedos.
	verify(not paused and g.mode==2 and g.point==1,"início jogável")
	ui.mobile=true
	ui.enabled=true
	ui._replace_pads({})
	g.hud.curtain=0.
	touch(1,ui._pad()+Vector2(19,0),true)
	touch(2,ui._center("strong"),true)
	await tick(10)
	verify(not paused and Input.is_action_pressed("move_right") and Input.is_action_pressed("strong"),"duas pressões")
	theme=g.audio.music
	var track=theme.stream
	g.audio.react("ISIS","Pronto")
	var speech:AudioStreamPlayer=g.audio.speakers.dupla
	origin=speech.stream
	speech.finished.connect(func(): ends+=1)
	physics_frame.connect(sample)
	await tick(6)
	var x:float=g.player.world_x
	var hp:int=g.player.hp
	var before:=speech.get_playback_position()
	var start_m:=theme.get_playback_position()
	verify(speech.playing and before>0 and origin!=null,"voz ativa antes da pausa")
	verify(theme.playing and start_m>0,"tema ativo")
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await tick(48)
	g._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await tick(12)
	g._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await tick(7)
	var during:=speech.get_playback_position()
	var held_m:=theme.get_playback_position()
	verify(paused and x==g.player.world_x and g.player.hp==hp and g.point==1,"cena e posição")
	verify(ui.fingers.is_empty() and ui.active.is_empty() and ui.stick==-1,"dedos soltos")
	verify(not Input.is_action_pressed("move_right") and not Input.is_action_pressed("strong") and not g.player.charging,"sem ação presa")
	verify(speech.stream_paused and absf(before-during)<.09 and ends==0,"fala suspensa")
	verify(theme.stream_paused and absf(start_m-held_m)<.09,"tema suspenso")
	if OS.get_cmdline_user_args().has("--pad"):
		ui._replace_pads({7:"Xbox Wireless Controller"})
		var b:=InputEventJoypadButton.new()
		b.device=7
		b.button_index=JOY_BUTTON_START
		b.pressed=true
		root.push_input(b,true)
		b.pressed=false
		root.push_input(b,true)
	else:
		await RenderingServer.frame_post_draw
		verify(not g.hud.menu_hot.is_empty(),"botão Continuar")
		if not g.hud.menu_hot.is_empty():
			var center:Vector2=g.hud.menu_hot[0][0].get_center()
			touch(3,center,true)
			touch(3,center,false)
	await tick(3)
	g.audio.react("ISIS","Pronto")
	var after:=speech.get_playback_position()
	verify(not paused and speech.playing and after>=during and speech.stream==origin,"continuidade da voz")
	verify(theme==g.audio.music and theme.stream==track and not theme.stream_paused and theme.playing,"mesmo tema")
	await tick(95)
	verify(theme.get_playback_position()>held_m and theme.playing,"tema avançou")
	verify(ends==1 and not speech.playing and conflicts==0 and backwards==0,"fim único sem sobreposição, troca ou reinício")
	physics_frame.disconnect(sample)
	print("RETOMADA68 SIMULACAO PC voz=",before,"/",during,"/",after," tema=",start_m,"/",held_m,"/",theme.get_playback_position()," conflitos=",conflicts," reinicios=",backwards," fins=",ends," total=",checks," falhas=",errors)
	paused=false
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	quit(int(errors>0))
