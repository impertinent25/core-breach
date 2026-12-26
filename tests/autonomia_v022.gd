extends SceneTree
## Godot --script tests/autonomia_v022.gd -- pasta_nova
var g
var p: Player
var f: Companion
var out := ""
var failures := 0
var peak := 0.0
const DT := 1.0/60

func _init() -> void:
	Save.on=false
	run.call_deferred()

func check(ok: bool, why: String) -> void:
	if ok: return
	failures+=1
	if failures<10: print("FALHA ",why)

func advance(n: int) -> void:
	for i in n:
		var x := f.world_x
		g.clock+=DT
		g._tick_flor(DT)
		g._view_all()
		peak=maxf(peak,absf(f.world_x-x))
		if f.height==0:
			check(absf(f.ground-Terrain.surface(f.world_x,f.world_z,f.ground))<0.1,"patas sem apoio")
		check(absf(f.feet_y()-f.position.y-f.height)<0.35,"pivô da Flor")
		check(absf(p.feet_y()-p.position.y-p.height)<0.35,"pivô da Isis")

func photo(id:String) -> void:
	if out=="":return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(id+".png"))==OK,id)

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		out=ProjectSettings.globalize_path("res://../provas_v022/"+args[0].get_file())
		if DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Save.data=Save.blank()
	seed(22)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.hud.curtain=0
	g.banner_t=0
	g.go_timer=0
	g.trilhas.visited=g.point
	p=g.player
	f=g.flor
	p.world_x=141
	p.world_z=25
	p.facing=1
	p.play("idle")
	f.bound_l=8
	f.bound_r=312
	f.world_x=89
	g.stars.clear()
	g.add_star(239,38,16)
	advance(62)
	var before:=f.world_x
	await photo("01_parada")
	advance(90)
	check(f.world_x>p.world_x+35 and f.anim=="idle","pista")
	await photo("02_pista")
	advance(210)
	check(absf(f.world_x-before)<6,"retorno")
	var at:=f.world_x
	advance(22)
	check(f.world_x==at and f.anim=="idle","parada estável")
	p.facing=-1
	for i in 8:
		p.world_x-=1
		advance(1)
	check(absf(f.world_x-at)<1,"reação antecipada")
	var q: Dictionary=g.add_platform("tablado",122,21,0)
	p.plat=q
	p.world_x=180
	p.world_z=32
	p.ground=q.top
	advance(19)
	check(f.anim=="jump" and f.height>0,"arco")
	await photo("03_salto")
	advance(60)
	check(f.plat==q and f.height==0 and f.world_x>=q.x+10 and f.world_x<=q.x+q.w-10,"pouso")
	await photo("04_tablado")
	p.plat=null
	p.ground=0
	p.world_x=106
	advance(90)
	check(f.height==0 and f.plat==null,"descida")
	for i in 100:
		advance(1)
		check(f.height==0,"não saltar sem motivo")
	var a: Dictionary=Terrain.add("vagao",400,2,-12)
	var b: Dictionary=Terrain.add("vagao",836,2,-12)
	p.plat=a
	p.world_x=790
	f.plat=a
	f.world_x=755
	f.bound_l=680
	f.bound_r=984
	g.cam_x=672
	Terrain.base=-70
	p.height=31
	p.world_x=825
	p.plat=null
	advance(28)
	check(f.plat==a and f.world_x<=789,"espera na borda")
	p.height=0
	p.world_x=857
	p.plat=b
	for i in 60:
		advance(1)
		if f.world_x>804 and f.world_x<832:
			check(f.height+f.ground>1 and not f.shadow.visible,"vão")
	check(f.plat==b and f.height==0 and f.world_x>=847,"travessia")
	check(peak<5.1,"passo máximo %.2f"%peak)
	print("AUTONOMIA erros=",failures," passo=",peak)
	quit(1 if failures else 0)
