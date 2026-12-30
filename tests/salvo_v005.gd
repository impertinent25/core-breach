extends SceneTree
## Dois processos no mesmo perfil descartável de QA usam dados de teste.
## v004 -- gravar caso01 | v005 -- ler caso01
func _init() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	assert(args.size()==2 and args[1].is_valid_identifier())
	var writing := args[0]=="gravar"
	Save.base = "user://qa_unicornio_"+args[1]+"_"
	Settings.load_all()
	Save.use(Settings.slot)
	if writing:
		assert(Save.fresh())
		Save.earn(200)
		assert(Save.buy("outfits","unicornio",65))
		Save.data.outfit="unicornio"
		Save.data.scarf=1
		Save.data.places=2
		Save.data.found={"lapis":11,"pato":6}
		assert(Save.store())
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	assert(Save.data.outfit=="unicornio" and Sheets.dressed=="unicornio")
	assert(g.player.body.texture.resource_path.ends_with("isis_unicornio.png"))
	assert(g.player._look_color.resource_path.ends_with("isis_unicornio.png"))
	assert(g.audio.current=="tema_menu")
	g.start_from(1,not writing)
	if writing:
		g.score=11240
		g.cinema.seen=3
		g.player.give_toy("pato")
		g.player.sel=1
		g.player.sync_bag()
		assert(g.save_here())
	else:
		assert(g.player._look_color==null and g.score==11240)
		assert(Save.data.wallet==135 and Save.data.scarf==1)
		assert(g.cinema.seen==3 and g.player.sel==1 and g.player.bag[1].kind=="pato")
		assert(g.audio.current=="area1_carrossel")
		assert(g.save_here() and Save.peek(Save.slot).run.films==3)
		g.player.become("loba")
		assert(g.player.body.texture.resource_path.ends_with("loba_unicornio.png"))
	print("UNICORNIO_V004_GRAVADO" if writing else "UNICORNIO_V005_RETOMADO")
	g.queue_free()
	await process_frame
	if not writing:
		Save.on=false
		Save.data=Save.blank()
		g=load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		g.start_game()
		assert(g.cinema.visible and g.audio.current=="tema_menu")
		g.cinema.tick(6.1)
		g.talk_next.call()
		assert(g.audio.current=="area1_carrossel" and g.audio.music.playing)
		print("INICIO_COM_TRILHA_OK ",g.audio.music.stream.resource_path)
		g.queue_free()
		await process_frame
	quit()
