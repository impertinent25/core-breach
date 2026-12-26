extends SceneTree
## Use perfil de QA isolado e --windowed. Nada é salvo.
var bad:=0
func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,where:String)->void:
	if not ok:
		bad+=1
		printerr("FALHA ",where)

func run()->void:
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var v=g.video
	v.mobile=true
	var hz:=Engine.physics_ticks_per_second
	for size in [Vector2i(2772,1280),Vector2i(1920,1080),Vector2i(2400,1080),Vector2i(1280,720)]:
		root.mode=Window.MODE_WINDOWED
		root.size=size
		for lite in [false,true]:
			Settings.mobile_lite=lite
			Settings.mobile_integer=false
			Settings.fast_mobile=true
			v._mobile_apply()
			await process_frame
			await process_frame
			var xform:=root.get_screen_transform()
			var area:=xform*Rect2(0,0,480,270)
			print("TELA ",root.size," area=",area," lite=",lite)
			check(area.position.x>=-1 and area.position.y>=-1 and area.end.x<=root.size.x+1 and area.end.y<=root.size.y+1,"corte")
			check(absf(area.size.y-root.size.y)<=1,"altura")
			check(absf(area.size.x/area.size.y-16.0/9)<0.002,"proporção")
			check(Engine.max_fps==120 and Engine.physics_ticks_per_second==hz,"120 Hz")
	Settings.fast_mobile=false
	Settings.mobile_integer=true
	v._mobile_apply()
	await process_frame
	check(Engine.max_fps==60 and Engine.physics_ticks_per_second==hz,"60 Hz")
	check(root.content_scale_stretch==Window.CONTENT_SCALE_STRETCH_INTEGER,"escala inteira")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.45,true,false,true).timeout
	print("TELA_V025 falhas=",bad)
	quit(int(bad>0))