extends SceneTree
## Captura o quadro ativo de todas as entradas reais de Player e Armas.
var g
var fx
var hero: Player
var dest := ""
var captured := 0
var names := PackedStringArray()
var base := false

func _init() -> void:
	Save.on = false
	run.call_deferred()

func run() -> void:
	var tag := OS.get_cmdline_user_args()[0].get_file()
	base = tag.begins_with("base")
	dest = ProjectSettings.globalize_path("res://../provas_v010/"+tag)
	assert(not DirAccess.dir_exists_absolute(dest))
	assert(DirAccess.make_dir_recursive_absolute(dest)==OK)
	Save.data=Save.blank()
	seed(106)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.hud.curtain=0
	g.banner_t=0
	g.hud.visible=false
	for prop in g.props:
		prop.node.queue_free()
	g.props.clear()
	g.flor.visible=false
	hero=g.player
	if not g.world.has_node("ComboFX"):
		preload("res://scripts/combo_fx.gd").install(g,g.world,hero)
	fx=g.world.get_node("ComboFX")
	fx.set_process(false)
	for id: String in Player.MOVES:
		if Player.MOVES[id].anim in ["raise","toss","inject"]:
			continue
		await show_move(id,"martelo",Player.MOVES[id])
	await show_move("ride_hit","martelo",Player.RIDE_HIT)
	for weapon: String in Armas.PREFIX:
		for id: String in ["x1","x2","x3","f1","f2","f3","f4","pd","pl","sp","sf","rh"]:
			var info := Player.RIDE_HIT.merged({"anim":Armas.PREFIX[weapon]+"_rh"},true) if id=="rh" else Armas.get_move(weapon,id)
			await show_move(weapon+"_"+id,weapon,info)
	for who: String in ["flor","loba"]:
		for k: String in ["bite","pounce","howl","estrela","lua"]:
			var id := "bite" if k=="estrela" else ("pounce" if k=="lua" else k)
			var mv: Dictionary=Player.FLOR_MOVES[id] if who=="flor" else Player.LOBA_MOVES[id]
			await show_move(who+"_"+k,who,mv)
	print("FOTOS ",captured)
	var file := FileAccess.open(dest+"/quadros.txt", FileAccess.WRITE)
	file.store_string("\n".join(names))
	file.close()
	quit()

func show_move(id: String,weapon: String,m: Dictionary) -> void:
	hero.become(weapon if weapon in ["flor","loba"] else "isis")
	hero.equip(weapon)
	hero.seat = 17.0 if id.ends_with("_rh") or id=="ride_hit" else 0.0
	hero.riding = hero.seat>0
	hero.toy_in_use = "onda_agua" if id=="sp_agua" else ("onda_lapis" if id=="sp_lapis" else "")
	hero.flor_finish = "PRESA DE ESTRELA" if id.ends_with("estrela") else ("BOTE DA LUA" if id.ends_with("lua") else "")
	hero.world_x=145
	hero.world_z=37
	hero.facing=1
	hero.start_move(m)
	assert(fx.tag!="")
	hero.hold_frame(fx.ready_at)
	hero.sync_view()
	g.clock+=0.5
	if not base:
		fx._process(0.0)
		g.clock+=.046
		fx._process(0.0)
		assert(fx.visible and fx.frames.has(fx.row),id)
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	assert(im.get_size()==Vector2i(480,270))
	assert(im.save_png(dest.path_join("%03d.png"%captured))==OK)
	names.append("%03d %s %s "%[captured,id,fx.row])
	captured+=1
