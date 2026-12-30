extends SceneTree
## --script res://tests/figurinos_v015.gd -- pasta_nova [piloto]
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

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		var tag := args[0].get_file()
		out=ProjectSettings.globalize_path("res://../provas_v020/"+tag)
		if not tag.is_valid_filename() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Save.data=Save.blank()
	seed(108)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.hud.show()
	g.hud.curtain=0
	g.locked=true
	g.wave=99
	fx=g.world.get_node('Sinalizacao')
	p=g.player
	p.world_x=160
	p.world_z=22
	g.flor.hide()
	for prop in g.props: prop.node.hide()
	for coin in g.coins: coin.node.hide()
	const Looks := preload("res://scripts/figurino_flor.gd")
	for place in range(1,11):
		var old := Save.blank()
		old.erase("flor_look")
		check(Save._clean(old).flor_look==0,"save original")
		old.places=place
		old.flor_look=99
		check(Save._clean(old).flor_look==Looks.limit(place),"limite")
	Save.data.places=10
	Save.data.scarf=2
	g.flor.show()
	g.flor.world_x=162
	p.world_x=92
	g.flor.world_z=24
	g._view_all()
	var menus=g.hud.telas
	var sheet:Image
	for i in range(6):
		g.mode=g.Mode.TITLE
		menus.screen="colecao"
		if i>0: menus.act(false,false,Vector2i.RIGHT)
		check(Save.data.flor_look==i and Save._clean(Save.data).flor_look==i,"persistência "+str(i))
		check(Save.data.scarf==2,"lenço")
		check(g.flor.body.texture==Looks.sheet("") and g.dupla.sprite.texture==Looks.sheet("_dupla") and g.flor.get_node("VidaFlor").texture==Looks.sheet("_vida"),"trajes "+str(i))
		if out!="":
			g.hud.show()
			g.hud.queue_redraw()
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			check(im.save_png(out.path_join("menu%02d.png"%i))==OK,"menu")
			g.mode=g.Mode.PLAY
			menus.screen=""
			g.hud.hide()
			await process_frame
			await RenderingServer.frame_post_draw
			im=root.get_texture().get_image()
			if sheet==null:sheet=Image.create(480,396,false,im.get_format())
			var at := Vector2i(g.flor.get_global_transform_with_canvas().origin)
			sheet.blit_rect(im,Rect2i(at-Vector2i(40,52),Vector2i(80,66)),Vector2i(i*80,0))
			check(im.save_png(out.path_join("campo%02d.png"%i))==OK,"jogo")
	if sheet!=null:
		check(sheet.get_region(Rect2i(0,0,480,66)).save_png(out.path_join("flor.png"))==OK,"galeria")
	print("FIGURINOS_V015 falhas=",bad)
	g.queue_free()
	await process_frame
	quit(0 if bad==0 else 1)
