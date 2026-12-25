extends SceneTree
## Mesmo apoio e mesmos comandos nas duas versões. -- nome_da_pasta para capturas.
var g
var out:=""
var errors:=0
var measured:=0

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,label:String)->void:
	measured+=1
	if not ok:
		errors+=1
		if errors<=10:print("FALHA ",label)

func at(a:Actor,x:float,z:float,q:Variant,h:=0.0)->void:
	a.world_x=x
	a.world_z=z
	a.plat=q
	a.ground=q.top if q!=null else 0.0
	a.height=h
	a.play("idle")
	a.facing=1
	a.sync_view()

func snap(label:String)->void:
	g._tick_scenery(0.0)
	g._view_all()
	g._update_camera(0.0)
	g.hud.queue_redraw()
	if out!="":
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(out.path_join(label+".png"))==OK,label)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>0 and DisplayServer.get_name()!="headless":
		out=ProjectSettings.globalize_path("res://../provas_v023/"+args[0].get_file())
		if DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	seed(23)
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.banner_t=0
	g.hud.curtain=0
	g.go_timer=0
	g.clock=2.2
	g.locked=true
	var p:Player=g.player
	var f:Companion=g.flor
	g.cam_x=1665
	g.wave=3
	g.tasks[0].done=true
	g.tasks[1].done=true
	g.goal={"set":"carrossel"}
	for t in g.tasks:g._place_task(t)
	var q:Dictionary=Terrain.plats[4]
	at(p,1787,38,q)
	at(f,1735,46,q)
	await snap("carrossel")
	at(p,1776,52,null)
	at(f,1781,22,null)
	await snap("atras")
	for i in [0,1,2,8]:
		q=Terrain.plats[i]
		g.cam_x=q.x-90
		at(p,q.x+q.w*0.64,q.z+q.d*0.4,q)
		at(f,q.x+q.w*0.16,q.z+q.d*0.6,q)
		await snap(q.kind)
	g.cam_x=CenaTorre.X
	g.torre.jump_to_roof()
	g.torre._balance(0.0)
	g.torre.t=3
	g.wave=10
	g.shake=0
	g.banner_t=0
	g.goal={}
	q=g.torre.puffs[1]
	for z in [16,28,40]:
		at(p,q.x+45,z,q)
		var r:Dictionary=g.torre.puffs[0]
		at(f,r.x+32,32,r)
		for i in 3:g.torre._puff(g.torre.puffs[i],i,0.0)
		Terrain.carry(p)
		Terrain.carry(f)
		await snap("nuvem%d"%z)
	var kinds:={}
	for base in Terrain.plats:
		if not base.has("node") or not base.node.has_node("Piso"):
			continue
		var deck=base.node.get_node("Piso")
		var expected:Vector2=Vector2(base.x,g._ground_y(base.z+base.d,base.top))
		var actual:Vector2=base.node.position+deck.position*Sheets.ART
		check(actual.distance_to(expected)<1.1,"pivô "+base.kind)
		kinds[base.kind]=true
		for x in [base.x+3.0,base.x+base.w*0.5,base.x+base.w-3.0]:
			for z in [base.z,base.z+base.d*0.5,base.z+base.d]:
				at(p,x,z,base)
				var pos:Vector2=(p.position-actual)*Sheets.PX
				check(pos.x>=0 and pos.x<deck.w and pos.y>=-2 and pos.y<deck.d+2,"projeção "+base.kind)
				check(p.z_index>base.node.z_index,"ordem "+base.kind)
				check(absf(p.position.y+p.shadow.position.y-p.feet_y())<0.5,"sombra "+base.kind)
	print("PISOS tipos=",kinds)
	check(kinds.has("nuvem") and kinds.has("andaime"),"nuvens e andaimes")
	at(p,q.x+45,28,q)
	q.node.texture=load("res://assets/parque_v003/acucar.png")
	await snap("restaurada")
	var shot:Dictionary={"kind":"onda","x":q.x+45,"g":0,"h":q.foot+8,"z":4.0,"water":true}
	g.shots.append(shot)
	g.torre._puff(q,1,0.0)
	check(q.on,"água em outra faixa")
	shot.z=28
	shot.water=false
	g.torre._puff(q,1,0.0)
	check(q.on,"lápis não molha")
	var hp:=p.hp
	p.invuln=0
	g._add_hazard("algodao",p.world_x,p.world_z,0.8,0)
	g._tick_hazards(0.4)
	var h:Dictionary=g.hazards.back()
	check(absf(h.g-q.top)<0.01 and h.shadow.z_index>q.node.z_index,"aviso acima")
	await snap("aviso")
	at(p,q.x+45,28,null)
	g._tick_hazards(2)
	check(p.hp==hp,"andar abaixo")
	at(p,q.x+45,28,q)
	g._add_hazard("algodao",p.world_x,p.world_z,0.8,0)
	g._tick_hazards(2)
	check(p.hp<hp,"golpe no topo")
	shot.water=true
	g.torre._puff(q,1,0.0)
	check(not q.on and not q.node.get_node("Piso").visible,"dissolver")
	Terrain.settle(p,p.world_x,p.world_z)
	print("QUEDA ",p.plat.kind if p.plat!=null else "solo",p.ground," ",p.height," ",Terrain.base)
	check(p.plat!=q and p.ground==0 and p.height>0,"queda")
	g.shots.clear()
	g.torre._puff(q,1,7)
	check(q.on and q.node.get_node("Piso").visible,"retorno")
	g.queue_free()
	await process_frame
	print("PISOS ",measured," erros=",errors)
	quit(int(errors!=0))
