extends SceneTree
## --script res://tests/trilhas_v014.gd [-- <nova pasta em provas_v020>]
var g
var z
var t
var bad:=0
var out:=""
var pad:={"dir":Vector2.ZERO,"jump":false}

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,s:String)->void:
	if not ok:
		print("FALHA ",s)
		bad+=1

func snap(tag:String)->void:
	if out=="":
		return
	g.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(tag+".png"))==OK,tag)

func step(dx:=0.0,jump:=false)->void:
	pad.dir=Vector2(dx,0)
	pad.jump=jump
	g._physics_process(1.0/60)

func travel(x:float,jump:bool,target:int)->void:
	for i in 84:
		if target==3 and z.inside:
			break
		var d:float=x-z.foot.x
		step(signf(d) if absf(d)>1.6 else 0.0,jump and i==0)
		if absf(d)<=1.6 and z.platform==target:
			break
	check(z.platform==target,"%d em %d busca %d"%[z.place,z.platform,target])

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		var tag:=args[0].get_file()
		out=ProjectSettings.globalize_path("res://../provas_v020/"+tag)
		if not tag.is_valid_filename() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	var old:=Save._clean({"v":1,"secrets":[1,2,3],"places":8,"run":{"at":7,"stars":4,"lives":2},"earned":145,"outfits":["fada"],"outfit":"fada"})
	check(old.luzes==[3,6,9,10] and old.outfit=="fada" and old.run.at==7 and old.earned==145,"legado")
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.bot=func()->Dictionary:return pad
	t=g.hud.telas
	z=g.trilhas
	g.hud.curtain=0
	z.open(g,10)
	z.open(g,1)
	check(not z.active,"bloqueios")
	Save.data.places=10
	Save.data.run={"at":6,"hp":9,"coins":20,"stars":0}
	Save.on=true
	Save.base="user://ensaio_v014_"+str(Time.get_ticks_usec())+"_"
	var bank:=0
	for repeat in 2:
		for i in 10:
			Settings.still_camera=i%2==1
			t.map_i=i
			t.screen="mapa" if i%2==0 else "album"
			t.act(false,false,Vector2i.ZERO,0,true)
			check(z.active,"entrada "+str(i))
			for n in 10:
				step()
			var route:Array=z.ROUTES[i]
			if not repeat:
				await snap("pista%02d"%i)
			travel(route[0],false,0)
			travel(route[1].x,true,1)
			if not repeat:
				await snap("portal%02d"%i)
			travel(route[2].x,true,3)
			if not repeat:
				await snap("bau%02d"%i)
			travel(route[4].x,true,4)
			check(z.dots==7 and Save.data.luzes.size()==(30 if repeat else (i+1)*3),"trilha "+str(i))
			z.close(g)
			if i==4 and not repeat:
				await snap("mapa15")
		if repeat==0:
			bank=Save.data.wallet
		check(Save.data.wallet==bank and Save.data.luzes.size()==30,"sem farm")
	Save.use(0)
	check(Save.data.run.at==6 and Save.data.run.coins==20 and Save.data.luzes.size()==30,"persistência")
	t.screen="mapa"
	await snap("mapa30")
	t.screen="album"
	await snap("album30")
	z.open(g,10)
	check(z.active,"jardim")
	await snap("jardim")
	z.action(g)
	Save.use(0)
	check(z.unlocked and Save.data.luzes.size()==30,"constelação")
	z.action(g)
	z.close(g)
	g._begin_play()
	g.point=6
	g.hud.open_menu()
	paused=true
	await snap("pausa")
	var old_x:float=g.player.world_x
	var ev:=InputEventAction.new()
	ev.action="toy"
	ev.pressed=true
	g.hud._input(ev)
	check(z.active and z.place==6,"entrada pausa")
	if z.active:
		step(1.0)
		z.close(g)
	check(paused and g.player.world_x==old_x,"continuidade")
	paused=false
	Save.on=false
	print("TRILHAS_V014 estrelas=",Save.data.luzes.size()," banco=",bank," erros=",bad)
	g.queue_free()
	await process_frame
	quit(int(bad>0))
