extends Node
## Exclusivo do ensaio isolado. Envia eventos ao viewport local, nunca ao Android.
## Os botões respondem à entrada sintética. A ergonomia continua sendo prova humana.
var bench
var g
var ui

func _ticks(n:int)->void:
	for i in n:await get_tree().physics_frame

func _finger(id:int,point:Vector2,on:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=point
	e.pressed=on
	get_viewport().push_input(e,true)

func _hit(control:String,n:int=-1)->void:
	for spot in g.hud.telas.hot:
		if spot[1]==control and (n<0 or spot[2]==n):
			var p:Vector2=spot[0].get_center()
			_finger(0,p,true)
			_finger(0,p,false)
			return

func _check(test:String,ok:bool)->void:
	bench._emit("TOUCH %s %s"%[test,"OK" if ok else "FAIL"])

func _button(action:String,n:int)->void:
	var pt:Vector2=ui._center(action)
	_finger(2,pt,true)
	await _ticks(n)
	_finger(2,pt,false)

func run(scene,owner_bench)->void:
	g=scene
	bench=owner_bench
	ui=g.get_meta("touch_ui")
	var root:=get_tree().root
	await _ticks(5)
	bench._emit("TOUCH synthetic=true pad=%s connected=%d viewport=%s safe=%s"%[ui.pad_active,Input.get_connected_joypads().size(),root.size,ui.edges])
	g.hud.curtain=0
	g.cinema.seen=15
	var menu=g.hud.telas
	menu._open_route()
	await RenderingServer.frame_post_draw
	_hit("world",1)
	await RenderingServer.frame_post_draw
	var forest:bool=menu.screen=="bosque"
	_hit("world",0)
	await RenderingServer.frame_post_draw
	_check("T13.3A",forest and menu.screen=="mapa")
	_hit("map",1)
	await RenderingServer.frame_post_draw
	_hit("visit")
	await _ticks(160)
	var playing:bool=g.mode==2 and g.visiting and g.point==1
	_check("T13.3B",playing)
	if playing and not ui.pad_active:
		await _play()
	elif ui.pad_active:
		_check("gamepad",not ui.visible and not ui.enabled)
	bench._emit("TOUCH end")
	get_tree().paused=false
	ui._clear()
	get_tree().reload_current_scene()

func _play()->void:
	var p:Player=g.player
	p.give_toy("pato")
	await RenderingServer.frame_post_draw
	var start:=p.world_x
	_finger(1,ui._pad()+Vector2(19,0),true)
	await _ticks(5)
	await _button("jump",4)
	await _ticks(8)
	bench._emit("TOUCH jump x0=%.1f x1=%.1f h=%.1f right=%s"%[start,p.world_x,p.height,Input.is_action_pressed("move_right")])
	_check("T13.2A",p.height>0 and p.world_x>start and Input.is_action_pressed("move_right"))
	_finger(1,Vector2.ZERO,false)
	await _ticks(60)
	_finger(1,ui._pad()+Vector2(19,0),true)
	await _ticks(6)
	await _button("attack",4)
	_check("T13.2B",p.state==Actor.State.ATTACK and Input.is_action_pressed("move_right"))
	_finger(1,Vector2.ZERO,false)
	await _ticks(37)
	await _button("strong",47)
	await _ticks(2)
	_check("T13.2C",not p.charging and p.move.get("power",0.)>0.)
	await _ticks(56)
	_finger(1,ui._pad()+Vector2(-19,0),true)
	await _ticks(6)
	await _button("dodge",4)
	_check("T13.2D",p.dodge_t>0 and Input.is_action_pressed("move_left"))
	_finger(1,Vector2.ZERO,false)
	await _ticks(48)
	var count:=p.toy_uses
	var before:=p.toy
	await _button("toy",4)
	_check("T13.2E",p.toy==before and p.toy_uses==count-1)
	await _ticks(20)
	g._start_talk(Stage.INTRO,g._begin_play)
	await _ticks(3)
	g.talk_chars=999.
	_finger(0,Vector2(220,100),true)
	await _ticks(3)
	_finger(0,Vector2(220,100),false)
	await _ticks(4)
	_check("T13.3D",g.talk_i==1)
	g._set_mode(2)
	await _ticks(4)
	await _button("pause",2)
	_check("T13.3C",get_tree().paused and not Input.is_action_pressed("attack"))
