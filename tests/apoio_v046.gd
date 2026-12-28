extends SceneTree
## Casos de borda sem salvar ou conduzir a campanha.
var checks:=0
var errors:=0

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<8:printerr("Falha de apoio ",label)

func run()->void:
	Save.data=Save.blank()
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var a:Player=g.player
	var forest=g.bosque
	forest.start(g,0)
	for id in 5:
		if id>0:forest.enter(id)
		for wide in [false,true]:
			Settings.wide_view=wide
			for x in [60.0,630.33,forest.width-1]:
				a.world_x=x
				forest.camera(20.0)
				check(g.cam_x+g.view_left>=-0.01 and g.cam_x+g.view_right<=forest.width+0.01,"margem %d"%id)
				var pixel:Vector2=g.world.to_global(Vector2.ZERO)
				if root.content_scale_mode==Window.CONTENT_SCALE_MODE_CANVAS_ITEMS:
					pixel*=root.get_stretch_transform().get_scale()
				check(pixel.distance_to(pixel.round())<0.02,"grade %d"%id)
		if id==0:
			forest.props[1].on=true
			var tile:Dictionary=forest.tiles[3]
			a.plat=tile.ground
			a.plat.on=true
			a.height=0
			a.world_x=tile.x+25.0
			for i in 180:
				forest.before(1.0/60)
				Terrain.carry(a)
				check(absf(a.world_x-tile.x-25.0)<0.01,"deslocamento no tecido")
	Terrain.clear()
	for kind in ["prato","nuvem","tampa","vagao","caixote","andaime","chao"]:
		Terrain.clear()
		var q:=Terrain.add(kind,120,8,13)
		for sign_x in [-1,1]:
			var edge:float=q.x if sign_x<0 else q.x+q.w
			a.world_z=q.z+q.d*0.5
			a.world_x=edge+3*sign_x
			a.ground=0
			a.height=q.top+1
			a.vy=-35
			Terrain.settle(a,a.world_x+sign_x,a.world_z)
			check(a.plat==q and a.world_x==edge and a.height==0 and a.vy==0,"chegada "+kind)
			a.world_x=edge+sign_x
			Terrain.settle(a,edge,a.world_z)
			check(a.plat==null and a.ground==0,"saída "+kind)
			a.world_x+=sign_x
			a.vy=-10
			Terrain.settle(a,a.world_x-sign_x,a.world_z)
			check(a.plat==null,"sem puxar de volta "+kind)
		if q.thin:
			a.world_x=q.x+15
			a.height=q.top-2
			a.vy=96
			Terrain.settle(a,a.world_x,a.world_z)
			check(a.plat==null and a.height==q.top-2 and a.vy==96,"subida "+kind)
	g.queue_free()
	await process_frame
	print("APOIO v046 ",checks," falhas=",errors)
	quit(int(errors>0))
