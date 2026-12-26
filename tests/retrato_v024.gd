extends SceneTree
## Executar com -- <pasta nova> [pixel|filme|roupas]. Grava somente imagens.
var g
var c
var out:=""
var film:=false
var looks:=false
var failures:=0
var count:=0
var intermediate:=0
var printed:=Vector2i.ZERO
var expected:=Vector2i(1920,1080)
const SHOTS:=[[35,65,109,130,157],[45,88,130],[56,90,109,136,161],[27,60,91,120,152]]

func _init()->void:
	Save.on=false
	run.call_deferred()

func capture(name:String)->void:
	await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	printed=im.get_size()
	if printed!=expected or im.save_png(out.path_join(name+".png"))!=OK:
		failures+=1
	count+=1

func wardrobe(id:int)->void:
	Save.data.outfit=["diabinha","fada","unicornio",""][id]
	Save.data.flor_look=[1,3,5,2][id]
	Save.data.scarf=[3,0,2,1][id]
	Settings.light=id
	Outfit.set_all("isis",id==3)
	Outfit.set_all("flor",id==3)
	g.wear_saved()

func turn(id:int,n:int)->void:
	if c.cell!=n or not c.visible or c.shot!=id:
		failures+=1
	# O segundo passo interpola apenas as posições. Os cortes não podem
	# atravessar a tela, a pose e o lenço devem continuar solidários.
	var active:Dictionary={}
	for body in c.cast.bodies.values():
		if body.visible:
			active[body]=body.position
	g._physics_process(1.0/60)
	for body in active:
		var offset:float=body.position.distance_to(active[body])
		if offset>6.001:
			failures+=1
		if offset>0.001:
			intermediate+=1
		if body.get_child_count()>0:
			var scarf:Sprite2D=body.get_child(0)
			if scarf.frame!=body.frame or scarf.global_transform!=body.global_transform:
				failures+=1
	g._physics_process(1.0/60)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	out=ProjectSettings.globalize_path("res://../provas_v024/"+args[0].get_file())
	if not args[0].is_valid_filename() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
		quit(2)
		return
	film=args.has("filme")
	looks=args.has("roupas")
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	Save.data=Save.blank()
	Save.data.places=10
	Settings.still_camera=false
	PixelFont.smooth=not args.has("pixel")
	if args.has("pixel"):
		expected=Vector2i(480,270)
	root.size=Vector2i(1920,1080)
	g.video._resize()
	c=g.cinema
	g._start_talk(Stage.INTRO,g._begin_play)
	g.hud.curtain=0
	for n in 4:
		await process_frame
	if not looks:
		for id in 4:
			wardrobe(id)
			g._film(id)
			for n in 180:
				if film or n in SHOTS[id]:
					await capture("f%04d"%(180*id+n) if film else "c%d_%03d"%[id,n])
				turn(id,n)
			if c.visible:
				failures+=1
	else:
		for id in [0,2,3]:
			wardrobe(id)
			Outfit.set_all("flor",false)
			for look in 6:
				Save.data.flor_look=look
				Save.data.scarf=3 if id==0 else (2 if id==2 else 1)
				g.wear_saved()
				c.seen=0
				g._film(id)
				var shot:=109 if id==0 else (161 if id==2 else 117)
				for n in 180:
					if n==shot:
						await capture("r%d_%d"%[id,look])
					turn(id,n)
	if intermediate<400:
		failures+=1
	print("RETRATOS ",count," erros=",failures," tamanho=",printed," movimentos=",intermediate)
	g.queue_free()
	await process_frame
	# O mixer de áudio é assíncrono mesmo ao capturar com driver Dummy.
	await create_timer(0.25,true,false,true).timeout
	quit(int(failures!=0))
