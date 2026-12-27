extends SceneTree
var g
var z
var c
var failures:=0
var frames:=0
var pad:={}
var out:=""

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(value:bool,tag:String)->void:
	if not value:
		failures+=1
		printerr("FALHA ",tag)

func snap(name:String)->void:
	if out.is_empty():
		return
	g.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(name+".png"))==OK,"imagem")

func press(action:String)->void:
	var e:=InputEventAction.new()
	e.action=action
	e.pressed=true
	g.hud._input(e)

func touch(pos:Vector2,key:int=0,down:bool=true)->void:
	var e:=InputEventScreenTouch.new()
	e.pressed=down
	e.position=pos
	e.index=key
	g.hud._input(e)

func step(axis:float=0,pulo:bool=false,hit:bool=false)->void:
	pad={"dir":Vector2(axis,0),"jump":pulo,"attack":hit}
	g._physics_process(1.0/60)
	frames+=1

func path(i:int)->void:
	for k in 3:
		for j in 85:
			var dx:float=c.ledge(k).x-c.foot.x
			step(signf(dx) if absf(dx)>1.65 else 0,j==0)
			if c.lights & (1<<k):
				break
		check(bool(c.lights & (1<<k)),"luz %d %d"%[i,k])
	check(c.phase==c.Phase.AIM,"luta %d"%i)

func duel(i:int)->void:
	var warned:=false
	var hit:=false
	for j in 1600:
		if c.phase==c.Phase.AIM and not warned and c.timer>0.6:
			await snap("aviso%d"%i)
			warned=true
		if c.phase==c.Phase.STRIKE and not hit and c.timer>c.duration()*0.57:
			await snap("ataque%d"%i)
			hit=true
		var dx:float=c.guard_x-c.foot.x
		var strike:bool=c.phase==c.Phase.REST
		var dir:=signf(dx) if absf(dx)>32 and strike else 0.0
		var bite:bool=strike and absf(dx)<45
		step(dir,false,bite)
		if c.phase==c.Phase.WON:
			break
	check(c.phase==c.Phase.WON and c.strikes>=3 and c.complete(i),"selo %d"%i)
	await snap("fim%d"%i)
	for j in 300:
		if z.active:step()

func run()->void:
	if DisplayServer.get_name()!="headless":
		root.size=Vector2i(480,270)
		var args:=OS.get_cmdline_user_args()
		if args.size()>0:
			out="user://"+args[0].get_file()
			if DirAccess.make_dir_absolute(out)!=OK:
				quit(2)
				return
			print(ProjectSettings.globalize_path(out))
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	Save.base="user://qa_flor_%d_"%Time.get_ticks_usec()
	Save.on=true
	Save.use(1)
	Save.data.places=10
	g.set_physics_process(false)
	g.bot=func()->Dictionary:return pad
	g._begin_play()
	g.hud.curtain=0
	g.go_timer=0
	g.banner_t=0
	g._view_all()
	z=g.trilhas
	c=z.chapters
	var start:Vector2=Vector2(g.player.world_x,g.player.world_z)
	var clock:float=g.play_time
	for i in 5:
		var id:=i*2
		g.point=id
		Settings.relaxed=i%2==1
		Settings.still_camera=i==2
		Save.data.flor_look=i+1
		Save.data.scarf=i%4
		z.cue_tick(g,0.1)
		touch(z.faro.sign_at)
		check(z.active and paused and not c.found(i),"entrada")
		if i==0:await snap("pista")
		for k in 180:
			var dx:float=z.ROUTES[id][0]-z.foot.x
			step(signf(dx))
			if c.found(i):break
		check(c.found(i),"porta")
		for k in 180:step()
		if i==0:await snap("porta")
		if i%2:touch(c.DOOR_BUTTON.get_center())
		else:press("strong")
		check(c.chapter==i,"capítulo")
		await snap("busca%d"%i)
		path(i)
		await duel(i)
		check(not paused and not z.active,"voltar")
		check(start==Vector2(g.player.world_x,g.player.world_z) and g.play_time==clock,"campanha")
	var money:int=Save.data.wallet
	check(money==250,"moedas "+str(money))
	Save.use(2)
	check(c.count()==0 and not c.found(0),"outro slot")
	Save.use(1)
	check(c.count()==5 and Save.data.flor_doors==31,"persistência")
	g.mode=g.Mode.TITLE
	g.show_stage("menu")
	g.hud.telas.screen="mapa"
	g.hud.telas.map_i=0
	g.hud.curtain=0
	await snap("mapa")
	if out.is_empty():press("run")
	else:touch(c.MAP_BUTTON.get_center())
	check(c.chapter==0 and z.active,"atalho")
	touch(Vector2(93,248),1)
	touch(c.JUMP.get_center(),2)
	step()
	check(c.foot.y<224 and c.foot.x>42,"multitoque")
	touch(Vector2(93,248),1,false)
	touch(c.JUMP.get_center(),2,false)
	press("pause")
	check(not z.active and not paused,"saída")
	press("run")
	check(c.chapter==0 and z.active,"teclado")
	path(0)
	await duel(0)
	check(Save.data.wallet==money,"sem duplicar")
	var legacy:=Save.blank()
	legacy.erase("flor_doors")
	legacy.erase("flor_badges")
	legacy.luzes=[1,7]
	var migrated:=Save._clean(legacy)
	check(migrated.flor_doors==0 and migrated.luzes==[1,7],"v028")
	print("FARO_V029 passos=",frames," selos=",c.count()," moedas=",Save.data.wallet," falhas=",failures)
	Save.on=false
	g.queue_free()
	await process_frame
	await create_timer(0.3,true,false,true).timeout
	quit(int(failures>0))
