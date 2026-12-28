extends SceneTree
## godot --headless -s tests/chefes_v027.gd
## Com vídeo habilitado, passe uma pasta nova após -- para guardar as provas.
const DT:=1.0/60.0
const IDS:=["manivela","canudo","reflexo","barao","coracao"]
const WAVES:=[3,4,7,10,11]
var g
var p:Player
var e:Enemy
var arena
var failures:=0
var checks:=0
var shots:=0
var folder:=""
var warnings:={}
var current:=""

func _init()->void:
	Save.on=false
	call_deferred("run")

func expect(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		print("FALHA ",current," ",what)

func capture(label:String)->void:
	if folder=="" or Settings.relaxed:
		return
	g.shake=0
	g.clock+=0.21
	g._update_camera(DT)
	g._tick_scenery(DT)
	g._view_all()
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var dest:=folder.path_join("%s_%d_%s.png"%[e.kind,e.phase+1,label])
	expect(root.get_texture().get_image().save_png(dest)==OK,dest)
	shots+=1

func setup(index:int,easy:bool)->void:
	seed(90+index)
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.get_meta("touch_ui").enabled=false
	Settings.relaxed=easy
	Settings.still_camera=easy
	g._begin_play()
	g.wave=WAVES[index]
	g.locked=true
	g.group=99
	g.cam_x=Stage.WAVES[g.wave].cam
	p=g.player
	if index==1:
		g.poco.start()
		g.poco.climbing=false
		g.poco.at_top=true
		g.poco.roof.on=true
		p.ground=Stage.SHAFT_TOP
		p.plat=g.poco.roof
		g.cam_y=p.ground-14
	elif index==3:
		g.torre.jump_to_roof()
		for tray in g.torre.trays:
			expect(is_zero_approx(tray.top),"prato nivelado no topo")
	elif index==4:
		g.coracao.enter()
		g.coracao._mount()
	g.hud.curtain=0
	g.goal={}
	g.go_timer=0
	g.banner_t=0
	g.mode_t=14
	p.world_x=g.cam_x+120
	p.world_z=27
	g.flor.world_x=p.world_x-47
	g.flor.world_z=24
	g.flor.ground=p.ground
	p.invuln=0
	e=g.coracao.boss if index==4 else g._add_enemy(IDS[index],g.cam_x+238,28)
	e.facing=1 if index==4 else -1
	e.in_view=true
	e.ground=p.ground
	arena=g.arena
	expect(g.boss()==e,"chefe real")

func move_to(mark:Dictionary)->void:
	p.world_x=mark.x
	p.world_z=mark.z
	p.ground=mark.ground
	p.height=0
	p.vel=Vector2.ZERO

func reset_player()->void:
	g._tick_fx(2.0)
	g.hitstop=0
	p.hp=p.max_hp
	p.flash=0
	p.jolt=0
	p.vel=Vector2.ZERO
	p.buf=""
	p.squat_t=0
	p.move={}
	p.height=0
	p.vy=0
	p.invuln=0
	p.dodge_t=0
	p.dodge_rest=0
	p.world_x=g.cam_x+120
	p.world_z=27
	p.set_state(Actor.State.IDLE,"idle")

func mark_of(role:String,order:=0)->Dictionary:
	for m in arena.marks:
		if m.role==role and (order==0 or m.get("order",0)==order):
			return m
	return {}

func begin()->bool:
	arena.reset()
	reset_player()
	arena.start(e)
	expect(arena.chief==e and arena.kind==e.kind and arena.phase==e.phase,"início")
	expect(arena.state=="warning" and not arena.hint.is_empty(),"aviso")
	expect(not arena.marks.is_empty(),"marcas")
	return arena.state=="warning" and not arena.marks.is_empty()

func solve()->void:
	var role:="target" if e.kind in ["reflexo","barao"] else "switch"
	for order in ([1,2] if e.kind=="coracao" else [0]):
		var m:=mark_of(role,order)
		expect(not m.is_empty(),"objetivo "+role)
		if m.is_empty():
			return
		var jumped:=false
		for i in 220:
			var delta:=Vector2(m.x-p.world_x,m.z-p.world_z)
			var near:bool=absf(delta.x)<m.rx-2 and absf(delta.y)<m.rz-2
			var pad:={"dir":Vector2(signf(delta.x) if absf(delta.x)>4 else 0.0,signf(delta.y) if absf(delta.y)>4 else 0.0),"run":true}
			if near and e.kind=="reflexo":
				pad.attack=true
			if near and e.kind=="barao" and not jumped:
				pad.jump=true
				jumped=true
			pad.jump_held=jumped
			var last:=Vector2(p.world_x,p.world_z)
			p.tick(DT,pad)
			Terrain.settle(p,last.x,last.y)
			arena.step(DT,pad)
			g.clock+=DT
			if arena.state!="warning" or m.done:
				break
	expect(arena.success and arena.state=="counter" and e.exposed,"contra-ataque")
	p.height=0

func check_transition(phase:int)->void:
	var retained:=e.hp
	e.take_hit(p.world_x,4,0,0)
	expect(retained-e.hp==5,"bônus de dano de 25%")
	retained=e.hp
	e.take_hit(p.world_x,ceili((e.hp-floori(e.max_hp*(2-phase)/3.0))*0.8) if phase<2 else e.hp,0,0)
	expect(e.hp<retained,"vulnerável após resolver")
	if phase==2:
		if e.kind=="coracao":
			g.coracao.tick(DT)
			expect(g.coracao.step=="final","janela da dupla")
			g.coracao.pad={"attack":true,"strong":true}
			g.coracao.tick(DT)
			expect(g.coracao.step=="espirro","ataque duplo")
			expect(g.restaurado(4),"restauro após golpe duplo")
			for t in 152:
				g.coracao.tick(DT)
			expect(g.coracao.step=="onda","onda final")
		expect(e.dead and g.boss()==null,"vitória")
		arena.step(DT,{})
		expect(arena.kind.is_empty(),"limpeza na vitória")
		return
	expect(e.phase==phase+1 and e.phase_t>0,"subir fase")
	retained=e.hp
	e.take_hit(p.world_x,8,0,0)
	expect(e.hp==retained,"proteção na transição")
	for extra in g.enemies.duplicate():
		if extra!=e:
			g.enemies.erase(extra)
			extra.free()
	for i in 100:
		if e.phase_t<=0:
			break
		e.tick(DT,p)
	expect(e.phase_t<=0,"fim da transição")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		folder=args[0]
		if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder)!=OK:
			quit(2)
			return
	for easy in [false,true]:
		for i in IDS.size():
			current=IDS[i]
			setup(i,easy)
			for phase in 3:
				current="%s fase %d leve=%s"%[IDS[i],phase+1,easy]
				await scenario(phase)
			g.queue_free()
			await process_frame
			await process_frame
	await create_timer(0.45,true,false,true).timeout
	print("CHEFES_V027 controles=",checks," imagens=",shots," falhas=",failures)
	quit(int(failures>0))

func check_hit(dodge:bool)->void:
	if not begin():
		return
	var hp:=p.hp
	for i in 480:
		if arena.state!="warning":
			break
		if dodge and arena.duration-arena.time<=2*DT and p.dodge_t<=0:
			p.start_dodge(Vector2.LEFT)
			expect(not p.can_be_hit(),"invulnerabilidade da esquiva")
		arena.step(DT,{})
		if arena.state=="warning" and hp!=p.hp:
			expect(false,"dano antes do ataque")
			break
	expect(arena.state=="active","aviso converte em ataque")
	var danger:=mark_of("danger")
	expect(not danger.is_empty(),"área de dano")
	if danger.is_empty():
		return
	if e.kind!="manivela" and not dodge:
		await capture("golpe")
	for i in 180:
		if arena.state!="active":
			break
		if e.kind=="manivela" and dodge:
			move_to(danger)
		if e.kind=="manivela" and i==20 and not dodge:
			await capture("golpe")
		arena.step(DT,{})
		if dodge:
			p.invuln=maxf(0,p.invuln-DT)
			if p.invuln<=0:
				break
	expect(hp-p.hp==(0 if dodge else (1 if Settings.relaxed else (3 if e.phase==2 else 2))),"esquiva=%s dano=%d"%[dodge,hp-p.hp])

func scenario(phase:int)->void:
	reset_player()
	var classic:=phase==1 and e.kind!="coracao"
	var seen:=false
	if classic:
		p.invuln=10
	for tick in 430:
		if classic:
			e.tick(DT,p)
			g.segunda.step(DT)
			seen=seen or g.segunda.style>=0
		if e.kind=="coracao":
			g.coracao.tick(DT)
		arena.step(DT,{})
		if arena.state=="warning":
			break
	expect(arena.state=="warning" and arena.chief==e,"entrada automática")
	if classic:
		expect(seen and g.segunda.style<0,"especial original antes do novo")
	if not begin():
		return
	var id:="%s-%d"%[e.kind,phase]
	if Settings.relaxed:
		expect(arena.duration>warnings.get(id,0.0),"mais tempo em Leve")
	else:
		warnings[id]=arena.duration
	var frozen:float=arena.time
	paused=true
	arena.step(0.15,{})
	paused=false
	expect(arena.time==frozen,"pausa")
	for m in arena.marks:
		expect(m.x>=g.cam_x and m.x<=g.cam_x+Stage.VIEW_W and m.z>=Actor.Z_MIN and m.z<=Actor.Z_MAX,"marca acessível")
	arena.reset()
	expect(arena.kind.is_empty() and arena.marks.is_empty() and arena.chief==null,"reset")
	await check_hit(true)
	await check_hit(false)
	if not begin():
		return
	await capture("aviso")
	match e.kind:
		"coracao":
			move_to(mark_of("switch",2))
		"reflexo":
			move_to(mark_of("fake"))
		"barao":
			move_to(mark_of("target"))
		"manivela":
			move_to(mark_of("switch"))
			p.height=25
		"canudo":
			move_to(mark_of("switch"))
	arena.step(DT,{"attack":true})
	expect(arena.state=="warning" and not arena.success,"rejeita solução incompleta")
	if not begin():
		return
	solve()
	await capture("abertura")
	check_transition(phase)
	print("CICLO ",current," falhas acumuladas=",failures)
