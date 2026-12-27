extends SceneTree
## Execute em um perfil de QA separado. O salvamento é sintético.
var g
var p:Player
var touch
var failures:=0
var checks:=0
var folder:=OS.get_environment("QA_SHOTS")

func _init():
	Save.base="user://qa_troca_%d_"%Time.get_ticks_usec()
	run.call_deferred()

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FALHA ",what)

func wait_steps(count:int):
	for i in count:await physics_frame

func capture(label:String):
	if folder.is_empty() or DisplayServer.get_name()=="headless":return
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK,label)

func event(device:String,down:bool):
	if device=="touch":
		var tap:=InputEventScreenTouch.new()
		tap.index=3
		tap.position=g.duo.rect(g).get_center()
		tap.pressed=down
		root.push_input(tap,true)
	elif device=="pad":
		var joy:=InputEventJoypadButton.new()
		joy.button_index=JOY_BUTTON_RIGHT_STICK
		joy.device=1
		joy.pressed=down
		Input.parse_input_event(joy)
	else:
		var key:=InputEventKey.new()
		key.physical_keycode=KEY_G
		key.keycode=key.physical_keycode
		key.pressed=down
		Input.parse_input_event(key)
	Input.flush_buffered_events()

func swap(device:String):
	var old_score:int=g.score
	var old_wallet:int=Save.data.wallet
	event(device,true)
	check(g.score==old_score and Save.data.wallet==old_wallet,"pontuação na troca "+device)
	await wait_steps(3)
	event(device,false)
	await wait_steps(3)

func run():
	Settings.load_all()
	Save.use(Settings.slot)
	Save.data.wallet=88
	Save.data.earned=123
	Save.data.places=6
	Save.data.scarf=2
	Save.data.flor_look=2
	Save.data.outfits=["","unicornio"]
	Save.data.outfit="unicornio"
	Save.data.found={"agua":11,"lapis":3}
	check(Save.store(),"preparar")
	seed(212)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.start_from(1,false)
	touch=g.get_meta("touch_ui")
	p=g.player
	g.hud.curtain=0
	g.go_timer=0
	g.banner_t=0
	g.locked=false
	g.wave=2
	g.group=0
	g.point=1
	await wait_steps(5)
	p.hp=10
	g.score=8123
	var bag:=p.bag.duplicate(true)
	var sel:=p.sel
	await capture("isis")
	for device in ["keyboard","pad","touch"]:
		touch.enabled=device=="touch"
		touch.visible=touch.enabled
		var start:=Vector2(p.world_x,p.world_z)
		await swap(device)
		check(p.is_flor() and p.flor_livre and g.flor.sheet=="isis",device+" assume")
		check(p.hp==10 and p.sel==sel and p.bag==bag,"recursos "+device)
		check(start.distance_to(Vector2(p.world_x,p.world_z))<=1.0,"posição "+device)
		await capture("flor_"+device)
		check(not g.duo.toggle(g) and p.flor_livre,"bloqueia toque duplo "+device)
		if device=="keyboard":
			paused=true
			g.hud.open_menu()
			event("keyboard",true)
			event("keyboard",false)
			check(p.flor_livre and not g.duo.available(g),"mantém Flor na pausa")
			paused=false
			check(g._collect_star(3) and g.star_count==1,"estrela com Flor")
			check(g.save_here() and Save.peek(Save.slot).run.score==g.score,"salvar com Flor")
			var seen:=[]
			for j in 70:
				if j%5==0:Input.action_press("attack")
				if j%5==1:Input.action_release("attack")
				await physics_frame
				var id:String=p.move.get("flor_id","")
				if id!="" and id not in seen:
					seen.append(id)
					await capture(id)
			Input.action_release("attack")
			print("SEQUÊNCIA ",seen)
			check("mordida" in seen and "giro" in seen and "estrela" in seen,"combo básico")
		await wait_steps(60)
		await swap(device)
		check(p.sheet=="isis" and g.flor.sheet=="flor" and not p.flor_livre,device+" retorna")
		check(p.hp==10 and p.sel==sel and p.bag==bag,"mochila "+device)
		await wait_steps(60)
	check(not g._collect_star(3) and g._collect_star(6) and g.star_count==2,"estrela com Isis sem duplicação")
	await swap("keyboard")
	check(p.flor_livre,"nova troca")
	var earned:int=g.score
	var wallet:int=Save.data.wallet
	check(earned>8123 and wallet>88,"coleta com a dupla")
	g.wave=4
	g._tick_save(1.0/60)
	var saved:=Save.peek(Save.slot)
	check(saved.run.at==2 and saved.run.score==earned and saved.wallet==wallet and "bailarina" in saved.outfits,"progresso com Flor")
	check(saved.run.bag==bag and saved.run.selected==sel,"mochila no checkpoint")
	g.queue_free()
	await process_frame
	await process_frame
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.start_from(2,true)
	p=g.player
	check(g.point==2 and g.star_count==2 and g.score==earned and Save.data.wallet==wallet and p.bag==bag and p.sel==sel,"retomada")
	check(g.duo.toggle(g) and p.flor_livre,"troca antes da montaria")
	g.cam_x=Stage.RIDE_X-120.0
	g.hud.curtain=0
	p.world_x=Stage.RIDE_X
	p.world_z=26
	g.trilho._mount()
	await wait_steps(3)
	check(p.riding and not p.flor_livre and not g.duo.available(g),"trilho")
	await swap("keyboard")
	check(p.riding and not p.flor_livre,"bloqueio no trilho")
	await wait_steps(16)
	await capture("trilho")
	print("ALTERNANCIA verificações=",checks," falhas=",failures)
	Save.on=false
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.4).timeout
	quit(int(failures>0))
