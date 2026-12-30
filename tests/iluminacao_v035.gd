extends "res://tests/bosque_v032.gd"
## Use o renderizador gráfico para validar também a compilação dos shaders.
## -- --capturar salva os cinco cenários em user://iluminacao/.
func run()->void:
	Save.on=false
	Save.data=Save.blank()
	seed(233)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.bot=func():return pad
	p=g.player
	b=g.bosque
	b.start(g,0)
	var art=b.art
	assert(art.GROVE.get_size()==art.COPA.get_size())
	assert(art.COBBLE.get_size()==art.STONE.get_size())
	assert(art.COPA.get_size()==Vector2(540,224))
	assert(art.STONE.get_size()==Vector2(192,96))
	assert(b.river.get_index()<b.bank.get_index())
	assert(b.front.z_index>b.back.z_index)
	var capture:=OS.get_cmdline_user_args().has("--capturar")
	var out:="user://iluminacao/"
	if capture:DirAccess.make_dir_recursive_absolute(out)
	for chapter in 5:
		if chapter>0:b.enter(chapter)
		g.hud.curtain=0
		for i in (259 if chapter==0 else 66):
			frame=i
			drive()
			g._physics_process(1.0/60)
			if chapter==0 and b.friend.is_finite():
				assert(b.friend.y>=52.99 and b.friend.y<=89.01)
		for n in 3:await process_frame
		if capture:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(out+str(chapter)+".png")==OK)
	g.bot=Callable()
	g.queue_free()
	b=null
	p=null
	g=null
	for i in 4:await process_frame
	print("ILUMINACAO_OK")
	quit()
