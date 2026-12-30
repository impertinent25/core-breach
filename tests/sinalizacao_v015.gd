extends SceneTree
## --script res://tests/sinalizacao_v015.gd -- pasta_nova [piloto]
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
	g.hud.hide()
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
	for i in 4:
		g.cam_x=[1371,1710,15100,0][i]
		p.world_x=g.cam_x+78
		g.trem.opened=i==2
		g.clock=1.0
		g._tick_platforms(DT)
		if i==3:
			g._add_hazard("eng_c",150.0,25.0,1.2,0)
			g._add_hazard("eng_c",225.0,27.0,1.8,0)
			g._tick_hazards(0.85)
		g.zone=Stage.zone_of(g.cam_x)
		g._view_all()
		g._tick_scenery(0.0)
		g._update_camera(0.0)
		fx._process(DT)
		if out!="":
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			if i==3:
				check(fx.markers==0,"quedas sem barras de progresso")
				check(g.hazards.size()==2,"duas quedas")
				for h in g.hazards:
					check(h.shadow.visible and h.shadow.z_index<p.z_index,"sombra atrás da Isis")
					check(is_equal_approx(h.shadow.progress,h.t/h.delay),"sombra sincronizada")
			else:
				check(fx.markers>0,"indicadores "+str(i))
			check(im.save_png(out.path_join("%02d.png"%i))==OK,"salvar")
	Settings.still_camera=true
	fx._process(DT)
	check(fx.phase==0,"movimento reduzido")
	g._set_mode(g.Mode.TALK)
	fx._process(DT)
	check(not fx.visible,"diálogo")
	print("SINAIS_V015 falhas=",bad)
	g.queue_free()
	await process_frame
	quit(0 if bad==0 else 1)
