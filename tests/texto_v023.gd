extends SceneTree
var g
var bad:=0
func _init()->void:
	Save.on=false
	run.call_deferred()

func settle(w:int,smooth:bool)->Image:
	PixelFont.smooth=smooth
	root.size=Vector2i(w,w*9/16)
	g.video._resize()
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	if im.get_width()!=(w if smooth and w>480 else 480):
		bad+=1
	return im

func run()->void:
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.get_meta("touch_ui").enabled=false
	g._begin_play()
	g.hud.curtain=0
	g.banner_t=0
	g._start_talk([[0,"ISIS","JOÃO! É DO CHAVEIRO DA MAMÃE, FLOR!"]],func():pass)
	g.talk_chars=999
	var before:Image=await settle(1440,true)
	await settle(960,true)
	await settle(480,true)
	await settle(1440,false)
	await settle(1920,true)
	var after:Image=await settle(1440,true)
	var area:=Rect2i(255,50,930,106)
	var same:=before.get_region(area).get_data()==after.get_region(area).get_data()
	if not same:
		bad+=1
	print("TEXTO_023 retorno idêntico=",same," erros=",bad)
	g.queue_free()
	await process_frame
	quit(int(bad>0))
