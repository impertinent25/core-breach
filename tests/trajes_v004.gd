extends SceneTree
## Godot em janela, -- prefixo_novo [piloto]. Sem gravações no perfil.
var g
var p
var t
var args := OS.get_cmdline_user_args()

func _init() -> void:
	Save.on = false
	run.call_deferred()

func shot(label: String) -> void:
	g.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var name := args[0].get_file()+"_"+label+".png"
	var dest := ProjectSettings.globalize_path("res://../provas_v004/"+name)
	assert(not FileAccess.file_exists(dest))
	assert(img.get_size()==Vector2i(480,270))
	assert(img.save_png(dest)==OK)

func preview(id: String) -> void:
	for i in 160:
		t.tick(0.02)
		if t.coming.is_empty() and t.wait_t < 0:
			break
		await process_frame
	assert(Sheets.dressed==id,"Prévia não aplicada: "+id)
	assert(p._look_color!=null and p._look_color.resource_path.ends_with("isis_"+id+".png"))
	assert(p._look_parts!=null and p._look_parts.resource_path.ends_with("isis_"+id+"_pecas.png"))
	assert(p._look_color.get_size()==Vector2(1408,992))
	assert(p._look_parts.get_size()==p._look_color.get_size())
	var pivot: Vector2 = p.body.position
	for i in 16:
		p.anim_t = (i+0.01)/9.0
		p.sync_view()
		assert(p.body.frame==i and p.body.position==pivot)
		assert(p.mat.get_shader_parameter("close_grid")==Vector2(16,51))
		assert(p.mat.get_shader_parameter("close_rect")==Vector4(float(i%4)/4.0,floorf(i/4.0)/4.0,0.25,0.25))
	p.anim_t = 0.0
	p.sync_view()
	if id in ["fada","astronauta","medusa","bailarina"]:
		# Reconstitui apenas o tratamento antigo, mantendo câmera, posição e HUD.
		var grid: Vector2 = p.mat.get_shader_parameter("close_grid")
		p.mat.set_shader_parameter("close_grid",Vector2.ZERO)
		p.body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		await shot(id+"_antes")
		p.body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		p.mat.set_shader_parameter("close_grid",grid)
		await shot(id+"_depois")
	print("TRAJE_OK ",id)

func run() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.hud.curtain = 0.0
	p = g.player
	t = g.hud.telas
	t.main_i = 2
	t.act(true,false)
	assert(t.screen=="roupas")
	if args.has("piloto"):
		t.act(false,false,Vector2i.DOWN)
		for i in 3:
			t.act(false,false,Vector2i.RIGHT)
		await preview("fada")
	else:
		for tab in 2:
			for j in 15:
				if j > 0:
					var step := Vector2i.DOWN if j%5==0 else (Vector2i.LEFT if j>=5 and j<10 else Vector2i.RIGHT)
					t.act(false,false,step)
				await preview(Loja.OUTFITS[tab*15+t.out_i][0])
			if tab == 0:
				for i in 4:
					t.act(false,false,Vector2i.LEFT)
				t.act(false,false,Vector2i.DOWN)
				t.act(false,false,Vector2i.ZERO,1)
			else:
				t.act(false,false,Vector2i.ZERO,1)
		assert(t.tab==2 and p._look_color==null and Sheets.dressed=="")
		await shot("neon")
	t.act(false,true)
	Save.data["outfit"]="fada"
	g.show_stage("menu")
	p.sync_view()
	await shot("menu")
	g.show_stage("armas")
	var pivot: Vector2 = p.body.position
	var scale0: Vector2 = p.body.scale
	var cached = p._look_color
	p.play("m1",true)
	p.sync_view()
	assert(p.anim!="idle" and p.mat.get_shader_parameter("close_grid")==Vector2.ZERO)
	assert(p.body.position==pivot and p.body.scale==scale0)
	p.play("idle",true)
	p.sync_view()
	assert(p._look_color==cached and p.mat.get_shader_parameter("close_grid")==Vector2(16,51))
	g.show_stage("jogo")
	assert(p._look_color==null and p._look_parts==null)
	assert(p.body.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST and p.mat.get_shader_parameter("close_grid")==Vector2.ZERO)
	print("TRAJES_OK")
	g.queue_free()
	await process_frame
	quit()
