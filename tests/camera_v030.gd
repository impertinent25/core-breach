extends SceneTree
## Executar em perfil de teste isolado. Não altera arquivos de preferências.
var failed:=0

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool, label:String)->void:
	if not ok:
		failed+=1
		printerr("Falha ", label)

func run()->void:
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.mode=g.Mode.PLAY
	g.cam_y=0.0
	g.shake=0
	await process_frame
	await process_frame
	var factor:=root.get_stretch_transform().get_scale() if root.content_scale_mode==Window.CONTENT_SCALE_MODE_CANVAS_ITEMS else Vector2.ONE
	print("Janela ",root.size," escala física ",factor," escala de tela ",root.get_screen_transform().get_scale()," config ", Settings.wide_view)
	for wide in [true,false]:
		Settings.wide_view=wide
		var zoom:=0.9 if wide else 1.0
		var width:=Stage.VIEW_W/zoom
		for x in [0.0,0.4,1.1,2.0,17.77,20.0,1550.5,Stage.WIDTH-327.0,Stage.WIDTH-Stage.VIEW_W]:
			g.cam_x=x
			g._update_camera(0.0)
			check(is_equal_approx(g.view_ratio,zoom),"razão")
			check(is_equal_approx(g.scale.x,Sheets.PX*zoom) and is_equal_approx(g.scale.x,g.scale.y),"escala uniforme")
			check(is_equal_approx(g.view_right-g.view_left,width),"largura")
			check(is_zero_approx(g.view_top+(20.0 if wide else 0.0)),"altura")
			check(x+g.view_left>=-0.001 and x+g.view_right<=Stage.WIDTH+0.001,"limite do parque")
			var origin:Vector2=g.world.to_global(Vector2.ZERO)*factor
			check(origin.distance_to(origin.round())<0.02,"grade física")
			var left:Vector2=g.world.to_global(Vector2(x+g.view_left,g.view_top))*factor
			check(left.length()<0.8,"borda")
			var pt:=Vector2(207,171)
			check(g.world.to_global(g.world.to_local(pt)).distance_to(pt)<0.01,"projeção da mira")
			check(g.hud.get_global_transform().get_scale().is_equal_approx(Vector2.ONE),"HUD")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.5,true,false,true).timeout
	print("CAMERA V030 falhas=",failed)
	quit(int(failed>0))
