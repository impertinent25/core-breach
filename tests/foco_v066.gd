extends SceneTree
## Simula a sequência FOCUS_OUT / PAUSED / RESUMED / FOCUS_IN sem depender
## de eventos do Windows. A rota inicial usa os mesmos comandos do ensaio Android.
const Trial:=preload("res://scripts/ensaio_v053.gd")
var g
var ui
var trial
var checks:=0
var errors:=0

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

func open_game()->void:
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	ui=g.get_meta("touch_ui")
	ui.mobile=true
	ui.enabled=true
	ui._replace_pads({})

func dispose()->void:
	paused=false
	g.queue_free()
	await process_frame
	await process_frame

func leave()->void:
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)

func resume_by_pad()->void:
	var button:=InputEventJoypadButton.new()
	button.device=7
	button.button_index=JOY_BUTTON_START
	button.pressed=true
	root.push_input(button,true)
	button.pressed=false
	root.push_input(button,true)

func resume_by_touch()->void:
	await process_frame
	await process_frame
	if DisplayServer.get_name()=="headless":
		# Não existe desenho do menu no modo sem janela.
		g.hud.menu_hot=[[Rect2(121,30,238,20),0]]
	else:
		await RenderingServer.frame_post_draw
		verify(not g.hud.menu_hot.is_empty(),"menu desenhado")
		if g.hud.menu_hot.is_empty():return
	var point:Vector2=g.hud.menu_hot[0][0].get_center()
	touch(3,point,true)
	touch(3,point,false)

func escape()->void:
	var e:=InputEventKey.new()
	e.keycode=KEY_ESCAPE
	e.physical_keycode=KEY_ESCAPE
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func run()->void:
	await open_game()
	leave()
	verify(not paused,"título")
	g.hud.telas.screen="colecao"
	g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	escape()
	verify(g.hud.telas.screen=="" and g.hud.telas.ask=="","Voltar duplicado nos menus")
	g._last_mobile_back=-1000
	g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	verify(g.hud.telas.ask=="sair" and not g.is_queued_for_deletion(),"título pede confirmação")
	g.hud.telas.act(false,true)
	trial=Trial.new()
	root.add_child(trial)
	trial.begin(g)
	trial.collecting=false
	while trial.step_id<359:await physics_frame
	var hp:int=g.player.hp
	var x:float=g.player.world_x
	var theme=g.audio.music
	var track=theme.stream
	var was_locked:bool=g.locked
	leave()
	verify(paused and g.hud.menu_i==0,"pausa antes do próximo tick")
	var played:float=theme.get_playback_position()
	await tick(48)
	print("FOCUS 359 -> ",trial.step_id," x=",g.player.world_x," hp=",g.player.hp," combate=",g.locked)
	verify(trial.step_id==359 and was_locked==g.locked and not g.locked,"sem ativar combate ao sair")
	verify(g.player.hp==hp and g.player.world_x==x,"sem dano nem deslocamento")
	verify(theme.stream_paused and absf(theme.get_playback_position()-played)<.1,"tema suspenso")
	g._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	g._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await tick(5)
	verify(paused and trial.step_id==359 and Save.visiting(),"avulsa intacta e ainda em pausa")
	await resume_by_touch()
	verify(not paused,"Continuar por toque")
	if paused:paused=false
	await tick(48)
	verify(g.locked and trial.step_id>=406,"combate apenas após confirmação")
	verify(g.audio.music==theme and theme.stream==track and theme.playing and not theme.stream_paused,"mesmo tema retomado")
	g.bot=Callable()
	trial.game=null
	trial.queue_free()
	await dispose()
	await open_game()
	g.visit_stage(1)
	await tick(10)
	g.hud.curtain=0.
	touch(1,ui._pad()+Vector2(19,0),true)
	touch(2,ui._center("strong"),true)
	await tick(9)
	verify(Input.is_action_pressed("move_right") and Input.is_action_pressed("strong"),"toques simultâneos")
	g.player.buf="attack"
	leave()
	verify(paused and ui.fingers.is_empty() and ui.active.is_empty() and ui.stick==-1,"limpeza de dedos")
	verify(not g.player.charging and g.player.buf=="" and not Input.is_action_pressed("move_right") and not Input.is_action_pressed("strong"),"sem carga nem direção presa")
	g.hud.menu_i=2
	g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	verify(paused and g.hud.menu_i==2,"preserva seleção anterior")
	ui._replace_pads({7:"Xbox Wireless Controller"})
	resume_by_pad()
	verify(not paused,"Continuar por controle")
	if paused:paused=false
	await tick(4)
	verify(not g.player.charging and g.player.state!=Actor.State.ATTACK,"soltura sem ataque")
	g._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	verify(paused,"suspensão direta")
	resume_by_pad()
	if paused:paused=false
	await tick(2)
	await tick(4)
	g._last_mobile_back=-1000
	g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	escape()
	verify(paused and not g.is_queued_for_deletion(),"Voltar e Escape juntos mantêm a pausa")
	resume_by_pad()
	if paused:paused=false
	await tick(4)
	g._last_mobile_back=-1000
	escape()
	g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	verify(paused and not g.is_queued_for_deletion(),"Escape antes de Voltar não fecha")
	resume_by_pad()
	if paused:paused=false
	await tick(4)
	ui.mobile=false
	leave()
	verify(not paused,"PC continua sem pausa automática")
	ui.mobile=true
	g.hud.telas.screen="mapa"
	leave()
	verify(not paused,"não abre outra tela sobre o mapa")
	g.hud.telas.screen=""
	g.cinema.visible=true
	leave()
	verify(not paused,"não esconde filme")
	g.cinema.visible=false
	g.bosque.ending=true
	leave()
	verify(not paused,"não cobre fim")
	g.bosque.ending=false
	g._start_talk(Stage.INTRO,g._begin_play)
	leave()
	verify(not paused and g.mode==g.Mode.TALK,"não cobre diálogo")
	await dispose()
	# O mixer usa o relógio real mesmo em simulações com --fixed-fps.
	var until:=Time.get_ticks_msec()+400
	while Time.get_ticks_msec()<until:
		OS.delay_msec(8)
		await process_frame
	print("FOCO66 ",checks," falhas ",errors)
	quit(int(errors>0))
