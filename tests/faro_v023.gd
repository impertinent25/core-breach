extends "res://tests/trilhas_v014.gd"
var frames:=0
var record:=false

func shot()->void:
	if not record:
		return
	frames+=1
	if frames%2==0:
		await snap("frame%04d"%(frames/2))

func rest(n:int)->void:
	for i in n:
		if z.active:
			step()
		await shot()

func walk(x:float,jumping:bool,k:int)->void:
	for i in 90:
		var d:float=x-z.foot.x
		step(signf(d) if absf(d)>1.6 else 0.0,jumping and i==0)
		await shot()
		if z.platform==k and (absf(d)<=1.6 or z.inside and k==3):
			break
	check(z.platform==k,"parada %d apoio %d"%[z.place,k])

func press(s:String)->void:
	var e:=InputEventAction.new()
	e.action=s
	e.pressed=true
	g.hud._input(e)

func tap(at:Vector2)->void:
	var e:=InputEventScreenTouch.new()
	e.position=at
	e.pressed=true
	g.hud._input(e)

func enter(i:int)->void:
	z.cue_tick(g,0.1)
	match i%3:
		0:
			var e:=InputEventKey.new()
			e.pressed=true
			e.physical_keycode=KEY_G
			g.hud._input(e)
		1:
			var e:=InputEventJoypadButton.new()
			e.pressed=true
			e.button_index=JOY_BUTTON_RIGHT_STICK
			g.hud._input(e)
		2:
			tap(z.faro.sign_at)

func state()->Array:
	return [g.point,g.wave,g.mode,g.player.hp,g.player.world_x,g.player.world_z,g.player.height,g.cam_x,g.cam_y,g.play_time,g.clock,g.lives,Save.data.run.at]

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		out=ProjectSettings.globalize_path("res://../provas_v023/"+args[0].get_file())
		if DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Settings.pad={}
	Save.base="user://faro_"+str(Time.get_ticks_usec())+"_"
	Save.on=true
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	Save.use(1)
	g.set_physics_process(false)
	g.bot=func()->Dictionary:return pad
	t=g.hud.telas
	z=g.trilhas
	g.hud.curtain=0
	g._begin_play()
	g.go_timer=0
	g.banner_t=0
	g._view_all()
	g.locked=true
	enter(0)
	check(not z.active,"bloqueio")
	g.locked=false
	g.enemy_shots.append({})
	enter(1)
	check(not z.active,"projétil")
	g.enemy_shots.clear()
	g.player.height=4
	enter(2)
	check(not z.active,"ar")
	g.player.height=0
	enter(0)
	check(z.active and paused,"entrada")
	if not z.active:
		print("bloqueio ",g.point," ",Save.data.places," ",g.mode," ",g.player.state," ",g.player.height," ",g.cinema.visible," ",g.enemies.size()," ",g.trilho.active," ",g.player.riding," ",g.locked," ",g.banner_t)
		quit(1)
		return
	press("special")
	var ui=g.get_meta("touch_ui")
	ui.enabled=true
	z.cue_tick(g,0.1)
	await snap("toque")
	var ev:=InputEventScreenTouch.new()
	ev.pressed=true
	ev.position=z.faro.badge(g.hud).get_center()
	root.push_input(ev,true)
	check(z.active and paused,"toque pela janela")
	var release:=InputEventScreenTouch.new()
	release.position=ev.position
	root.push_input(release,true)
	var back:=InputEventScreenTouch.new()
	back.pressed=true
	back.position=z.PASS.get_center()
	root.push_input(back,true)
	ui.enabled=false
	check(not paused and not z.active,"voltar")
	for i in 10:
		g.point=i
		if i>0:
			g._snapshot()
		var initial:=state()
		z.cue_tick(g,0.1)
		check(z.faro.route==i,"oferta %d"%i)
		record=i==0 and args.size()>1
		if i==0:
			await snap("sinal")
			await rest(65)
		enter(i)
		check(z.place==i and z.active and paused,"campo "+str(i))
		await rest(19)
		var r:Array=z.ROUTES[i]
		await walk(r[0],false,0)
		await rest(8)
		await walk(r[1].x,true,1)
		await rest(14)
		await walk(r[2].x,true,3)
		check(z.faro.match_open and z.dots==3,"portal")
		await rest(42)
		var answer:int=z.faro.answer
		tap(z.faro.card((answer+2)%3).get_center())
		check(z.faro.hint and z.faro.match_open and z.dots==3,"dica")
		if i==0:
			await snap("dica")
		await rest(47)
		if i%2:
			tap(z.faro.card(answer).get_center())
		else:
			for j in 3:
				if z.faro.selected==answer:
					break
				press("move_right")
			await rest(12)
			press("jump")
		check(not z.faro.match_open,"solução")
		await rest(25)
		await walk(r[4].x,true,4)
		if i==0:
			await snap("bau")
		check(z.faro.leaving,"saída")
		await rest(91)
		check(not z.active and not paused and state()==initial,"retorno "+str(i))
		z.cue_tick(g,0.1)
		if i==0:
			await snap("fim")
			await rest(33)
		check(z.faro.route<0 and Save.data.luzes.size()==3*i+3,"única")
		check(not z.collect(g,i*3+2),"repetida")
	Save.use(2)
	check(Save.data.luzes.is_empty(),"slots isolados")
	Save.use(1)
	check(Save.data.luzes.size()==30 and Save.data.wallet==550 and Save.data.run.at==9,"persistência")
	print("FARO 10 trilhas 30 luzes 550 moedas frames=",frames/2," erros=",bad)
	Save.on=false
	g.queue_free()
	await process_frame
	quit(int(bad>0))
