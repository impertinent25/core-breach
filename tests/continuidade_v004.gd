extends SceneTree
## Duas execuções em perfis de QA. Use o mesmo identificador exclusivo em ambas.
## v003: -- gravar caso01 | v004: -- validar caso01
func _init() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	assert(args.size()==2 and args[1].is_valid_identifier())
	Save.base = "user://qa_continuidade_"+args[1]+"_"
	var writing := args[0]=="gravar"
	var points := [1,5,9]
	var dresses := ["bailarina","fada","astronauta"]
	for i in 3:
		Settings.slot = i
		var stage: int = points[i]
		var dress: String = dresses[i]
		if writing:
			assert(Save.peek(i).is_empty())
			Save.use(i)
			Save.data.outfits.append(dress)
			Save.data.outfit = dress
			Save.data.wallet = 103+i
			Save.data.earned = 140+i
			Save.data.found = {"lapis":11,"pato":6}
			Save.data.secrets = [0,1]
			Save.data.places = stage+1
			Save.data.scarf = i+1
			assert(Save.store())
		var g = load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		Save.use(i)
		g.wear_saved()
		g.start_from(stage,not writing)
		if writing:
			g.player.give_toy("pato")
			g.player.sel=1
			g.player.sync_bag()
			g.score = 1000+i
			g.cinema.seen = [1,3,7][i]
			g.coin_count = 17+i
			g.play_time = 122.5+i
			assert(g.save_here())
		else:
			assert(Save.data.outfit == dress and Sheets.dressed == dress)
			assert(Save.data.places == stage+1 and Save.data.scarf==i+1)
			assert(Save.data.wallet==103+i and Save.data.earned==140+i)
			assert(Save.data.secrets == [0,1])
			assert(g.score==1000+i and g.point==stage and g.play_time==122.5+i)
			assert(g.coin_count==17+i and g.cinema.seen==[1,3,7][i])
			assert(g.player.bag.size()==2 and g.player.sel==1 and g.player.bag[1].kind=="pato")
			assert(g.player.bag[0].uses==46 and g.player.bag[1].uses==3)
			assert(Colecao.rank("lapis")==2 and Colecao.rank("pato")==1)
			assert(g.save_here() and Save.peek(i).run.selected==1)
			g._film(0)
			assert(not g.cinema.visible)
			if i==2:
				g.coracao.enter()
				g.coracao.t = 1.31
				g.coracao._grow(0.02)
				assert(not g.cinema.visible)
				g.coracao.t = 3.36
				g.coracao._grow(0.02)
				assert(g.player.is_loba() and g.coracao.step=="luta")
				assert(g.player.body.texture.resource_path.ends_with("loba_astronauta.png"))
		print("SLOT_OK ",i+1," ",dress," parada ",stage+1)
		g.queue_free()
		await process_frame
	print("GRAVACAO_V003_OK" if writing else "CONTINUIDADE_V004_OK")
	quit()
