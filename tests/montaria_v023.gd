extends SceneTree
## Verificação das duas escalas, variações de cor e saída da luta.
func _init()->void:
	Save.on=false
	run.call_deferred()

func run()->void:
	Save.data=Save.blank()
	Save.data.places=10
	Save.data.scarf=2
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.hud.visible=false
	g.flor.visible=false
	var p:Player=g.player
	p.world_x=150
	p.world_z=24
	var bad:=0
	var photos:=DisplayServer.get_name()!="headless"
	for i in 6:
		Save.data.flor_look=i
		Outfit.set_all("flor",i==1)
		Outfit.set_all("isis",i==0)
		p.wear_outfit(["","fada","astronauta","bailarina","unicornio","heroina"][i])
		for who in ["flor","loba"]:
			p.become(who)
			var big:bool=who=="loba"
			var overlay=p.mat.get_shader_parameter("mount_cloth")
			if big and (overlay==null or p.body.texture!=Sheets.texture("loba")):bad+=1
			if not big and p.body.texture!=preload("res://scripts/figurino_flor.gd").sheet(""):bad+=1
			for action in ["idle","walk","bite","happy","jump","howl"]:
				if not p.has_anim(action):continue
				p.play(action,true)
				for f in int(p._info.anims[action].n):
					p.hold_frame(f)
					p.sync_view()
					if f==2 and photos and action in ["idle","jump"]:
						await process_frame
						await RenderingServer.frame_post_draw
						var im:=root.get_texture().get_image()
						im.resize(480,270,Image.INTERPOLATE_NEAREST)
						var path:=ProjectSettings.globalize_path("res://../provas_v023/%s_%d_%s.png"%[who,i,action]).simplify_path()
						if im.save_png(path)!=OK:bad+=1
		p.become("isis")
		if p.mat.get_shader_parameter("mounted") or p.body.texture!=Sheets.texture("isis"):bad+=1
	print("MONTARIA_FALHAS ",bad)
	quit(bad)
