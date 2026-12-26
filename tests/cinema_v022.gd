extends SceneTree
## 60 Hz de simulação. --script res://tests/cinema_v022.gd [-- <pasta nova>]
var bad:=0
var sampled:=0
var out:=""
var g
var c

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,reason:String)->void:
	if not ok:
		if bad<20:
			print("FALHA ",reason)
		bad+=1

func capture(tag:String)->void:
	if out.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(tag+".png"))==OK,"PNG")
	sampled+=1

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var legacy:=false
	if DisplayServer.get_name()!="headless" and not args.is_empty() and not legacy:
		var dir:=args[0].get_file()
		out=ProjectSettings.globalize_path("res://../provas_v024/"+dir)
		if not dir.is_valid_filename() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	c=g.cinema
	Settings.voice=4
	if not args.has("hd"):
		root.size=Vector2i(480,270)
	Save.data.places=10
	# A abertura antecede a fala de entrada da fase.
	g._start_talk(Stage.INTRO,g._begin_play)
	g.mode_t=15
	g.banner_t=0
	g.go_timer=0
	g.hud.curtain=0
	g._view_all()
	var fx:AudioStreamPlayer=g.audio.speakers["dupla"]
	var covered:=0
	for calm in [false,true]:
		Settings.still_camera=calm
		var dressed:bool=calm!=args.has("roupa")
		Save.data.outfit="diabinha" if dressed else ""
		Save.data.flor_look=1 if dressed else 0
		Save.data.scarf=3 if dressed else 0
		Outfit.set_all("isis",args.has("neon"))
		Outfit.set_all("flor",args.has("neon"))
		g.wear_saved()
		c.seen=0
		for id in 4:
			var before:float=g.mode_t
			fx.stop()
			g.audio.next_reply_ms=0
			g.audio.last_reply.clear()
			if not calm:
				var flags:int=c.seen
				c.warm(id)
				c.warm(id)
				check(c.waiting.size()==(0 if legacy else 3) and c.seen==flags and not c.visible,"preparar uma vez")
			var ms:=Time.get_ticks_msec()
			g._film(id)
			check(c.waiting.is_empty() and c.queued==-1,"liberar pedidos")
			print("CENA ",id," fixa=",calm," carga_ms=",Time.get_ticks_msec()-ms," atlas=",c.pages.size())
			check(c.pages.size()==(1 if legacy else 3) and c.sheet.get_size()==Vector2(3840,1620 if legacy else 2160),"faltou atlas")
			check(g.audio.last_reply.has("isis"),"primeira fala")
			var seen:={}
			for i in 360:
				if not c.visible:
					check(false,"encerrou cedo")
					break
				var logical:int=i/2
				var frame:int=c.STILLS[id][i/90] if calm else logical
				if legacy:
					frame=frame*48/120
				check(c.cell==logical,"cadência")
				check(c.cast.costume==Save.data.outfit and c.cast.look==Save.data.flor_look,"trajes")
				check(c.cast.scarf==Save.data.scarf,"lenço")
				if i==8 or i==350:
					check(c.rim.is_empty()==calm,"íris")
				var index:int=c.pages.find(c.film.texture)*64+c.film.frame
				check(index==frame,"quadro %d/%d"%[index,frame])
				check(PixelFont.width(c.FALAS[id][int(i>=180)][1],2)<=396,"legenda")
				seen[index]=seen.get(index,0)+1
				if (not calm and i in [8,36,120,128,138,177,180,218,222,256,309,350]) or (calm and i in [60,150,240,330]):
					await capture("%d_%03d_%s"%[id,i,"fixa" if calm else "normal"])
				if i==150:
					# A simulação é acelerada, sem três segundos de relógio de áudio.
					fx.stop()
					g.audio.next_reply_ms=0
					g.audio.last_reply.clear()
				if i in [179,180]:
					check(g.audio.last_reply.is_empty()==(i==179),"resposta aos 3s")
				g._physics_process(1.0/60)
			check(seen.size()==(4 if calm else (48 if legacy else 180)),"frames diferentes")
			for count in seen.values():
				check((count in [6,9]) if legacy and not calm else count==(90 if calm else 2),"duração")
			covered+=seen.size()
			check(not c.visible and c.pages.is_empty() and not c.sheet and not c.film.texture,"liberar atlas")
			check(g.mode_t==before,"pausa")
			g._film(id)
			check(not c.visible,"repetiu")
		check(c.seen==15,"flags")
	Settings.still_camera=false
	c.seen=0
	for id in 4:
		c.show_once(id)
		c.tick(3.43)
		check(c.cell==102,"salto de tempo")
		var e:InputEvent
		match id:
			0:
				e=InputEventScreenTouch.new()
				e.pressed=true
			1:
				e=InputEventMouseButton.new()
				e.button_index=MOUSE_BUTTON_LEFT
				e.pressed=true
			2:
				e=InputEventKey.new()
				e.physical_keycode=KEY_J
				e.keycode=KEY_J
				e.pressed=true
			3:
				e=InputEventAction.new()
				e.action="jump"
				e.pressed=true
		root.push_input(e,true)
		e.pressed=false
		root.push_input(e,true)
		c.tick(1.0/60)
		check(not c.visible and c.pages.is_empty(),"pular")
	print("CINEMA_V024 quadros=",covered," capturas=",sampled," falhas=",bad)
	g.queue_free()
	await process_frame
	quit(int(bad>0))
