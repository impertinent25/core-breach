extends SceneTree
## --script res://tests/despertar_v013.gd -- pasta_nova [piloto]
var g
var p: Player
var fx
var out := ""
var bad := 0
var trials := 0
const DT := 1.0/60.0
func _init() -> void:
	Save.on = false
	run.call_deferred()

func check(ok:bool, action:String) -> void:
	if not ok:
		bad += 1
		if bad<12: print("FALHA ",action)

func trial(id:String, neon:int) -> void:
	var index := Loja.row(id) if neon<0 else 31+neon
	Settings.light = maxi(0,neon)
	Outfit.set_all("isis",neon>=0)
	p.wear_outfit(id)
	p.start_move(Player.MOVES.special)
	p.hold_frame(3)
	g._view_all()
	var sheet:Image
	for card in [-1,0,1,2]:
		fx.reset()
		p.special_card=card
		if card>=0:
			var phases := {}
			for j in 42:
				fx.step(DT)
				phases[fx.frame]=true
			check(phases.size()==12 and fx.active and fx.kind==card and fx.row==Loja.row(id),"quadros "+id)
			check(fx.light==neon and p.mat.get_shader_parameter("wake")>0.95,"peças "+id)
			var stamp:float=fx.clock
			paused=true
			fx.step(DT)
			paused=false
			check(fx.clock==stamp,"pausa")
			trials+=1
		if out!="":
			await process_frame
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			var pos := Vector2i(p.get_global_transform_with_canvas().origin)
			if sheet==null: sheet = Image.create(512,104,false,im.get_format())
			sheet.blit_rect(im,Rect2i(pos-Vector2i(64,86),Vector2i(128,104)),Vector2i(128*(card+1),0))
	if sheet!=null:
		check(sheet.save_png(out.path_join("%02d.png"%index))==OK,"salvar")
	p.state=Actor.State.HURT
	fx.step(DT)
	check(not fx.visible and p.mat.get_shader_parameter("wake")==0.0 and Sheets.dressed==id,"interrupção")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		var tag := args[0].get_file()
		out=ProjectSettings.globalize_path("res://../provas_v013/"+tag)
		if not tag.is_valid_filename() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Save.data=Save.blank()
	seed(108)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.hud.hide()
	g.hud.curtain=0
	g.locked=true
	g.wave=99
	fx=g.despertar
	p=g.player
	p.world_x=160
	p.world_z=22
	g.flor.hide()
	for prop in g.props: prop.node.hide()
	for coin in g.coins: coin.node.hide()
	check(fx.SHEET.get_size()==Vector2(1344,2604),"atlas")
	for id in [""]+Loja.ids():
		if args.has("piloto") and id not in ["","unicornio","gata"]: continue
		await trial(id,-1)
	for i in Outfit.LIGHTS.size():
		await trial("",i)
	Settings.still_camera=true
	p.start_move(Player.MOVES.sp_lapis)
	for j in 10: fx.step(DT)
	p.state=Actor.State.IDLE
	for j in 20: fx.step(DT)
	check(fx.active and fx.frame==6 and fx.modulate.a<0.6,"movimento reduzido e onda")
	for j in 20: fx.step(DT)
	check(not fx.active,"fim")
	p.start_move(Player.MOVES.special)
	fx.step(DT)
	g._set_mode(g.Mode.TALK)
	check(not fx.active,"diálogo")
	print("DESPERTAR_V013 ensaios=",trials," falhas=",bad)
	g.queue_free()
	await process_frame
	quit(0 if bad==0 else 1)
