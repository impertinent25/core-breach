extends "res://tests/cinema_v022.gd"
## -- <pasta nova> para ver as 24 combinações no quadro 109, nos trajes do print.
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		var dir:=args[0].get_file()
		out=ProjectSettings.globalize_path("res://../provas_v024/"+dir)
		if not dir.is_valid_filename() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	root.size=Vector2i(960,540)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	c=g.cinema
	Settings.still_camera=false
	Save.data.places=10
	Save.data.outfit="diabinha"
	g._start_talk(Stage.INTRO,g._begin_play)
	g.hud.curtain=0
	g._view_all()
	g._film(0)
	check(c.visible,"cena inicial")
	var checked:=0
	var cast=c.cast
	for look in 6:
		for scarf in 4:
			Save.data.flor_look=look
			Save.data.scarf=scarf
			Outfit.set_all("flor",scarf==2)
			cast.clear()
			check(cast.prepare(),"preparar")
			check(cast.look==look and cast.scarf==scarf,"seleção")
			for id in 4:
				check(cast.lights[id].size()==180,"luz")
				for frame in 180:
					cast.display(id,frame)
					for actor in cast.bodies.values():
						if not actor.visible:continue
						check(actor.frame<actor.hframes*actor.vframes and actor.texture!=null,"pose")
						if actor.offset!=Vector2(-64,-100):continue
						check(actor.get_child_count()==int(scarf!=0),"ativação")
						if scarf!=0:
							var scarf_node:Sprite2D=actor.get_child(0)
							check(actor.frame==scarf_node.frame and actor.offset==scarf_node.offset,"âncora")
							check(scarf_node.self_modulate.is_equal_approx(cast.BAND.TONES[scarf]),"tom")
							check(scarf_node.get_rect()==actor.get_rect(),"proporções")
						checked+=1
			c.cell=109
			c.time=109.0/30.0
			c._paint()
			c.queue_redraw()
			await capture("look%d_lenco%d"%[look,scarf])
	for costume in Loja.ids():
		var path:="res://assets/close/passos24/isis_%s.png"%costume
		check(ResourceLoader.exists(path) and load(path).get_size()==Vector2(1200,992),"traje "+costume)
	check(checked>10000,"movimento")
	print("VESTES_V024 poses=",checked," capturas=",sampled," falhas=",bad)
	g.queue_free()
	await process_frame
	quit(int(bad>0))
