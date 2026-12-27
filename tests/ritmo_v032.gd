extends SceneTree
## Cinco golpes de cada adversário em alcance fixo, sem interferência dos demais.
const DT:=1.0/60.0
var g
var p:Player
var checks:=0
var errors:=0

func _init():
	Save.on=false
	run.call_deferred()

func expect(ok:bool,label:String):
	checks+=1
	if not ok:
		errors+=1
		printerr("FALHA ",label)

func sample(kind:String,level:int,easy:bool)->Dictionary:
	Settings.relaxed=easy
	seed(110+level)
	var e:=Enemy.new()
	g.world.add_child(e)
	e.setup(kind,350.0,28.0,level)
	e.in_view=true
	e.has_token=true
	e.grounded=200
	e.height=0
	e.special_cd=200
	e.cooldown=0.0
	e.bound_l=0
	e.bound_r=512
	var span:float=e.info.range
	for step in 24:e._think(DT,p)
	var stride:=350.0-e.world_x
	e.walk_v=Vector2.ZERO
	var starts:=[]
	var warns:=[]
	var rests:=[]
	var initial:=0
	var visible:=false
	for step in 2400:
		e.world_x=p.world_x+span*0.75
		e.world_z=p.world_z
		var hitting:=e.state==Actor.State.ATTACK
		e.tick(DT,p)
		if e.winding and not visible:
			initial=step
			starts.append(step)
		elif not e.winding and visible:
			warns.append(step-initial)
		if hitting and e.state!=Actor.State.ATTACK:
			rests.append(e.cooldown)
			if rests.size()==5:break
		visible=e.winding
	var hp:=e.max_hp
	e.free()
	expect(starts.size()==5 and warns.size()==5 and rests.size()==5,"cinco golpes "+kind)
	var ticks:int=starts.back()-starts.front() if starts.size()>1 else 0
	if OS.has_environment("QA_CICLOS"):print("CICLO ",JSON.stringify([kind,level,easy,stride,hp,ticks,warns,rests]))
	return {"stride":stride,"hp":hp,"ticks":ticks,"warns":warns,"rests":rests}

func verify_pace():
	# A pausa após um golpe muda gradativamente, sem tocar no tempo de aviso.
	for kind in ["bocejo","canudo"]:
		for level in 9:
			var e:=Enemy.new()
			g.world.add_child(e)
			Settings.relaxed=false
			e.setup(kind,300.0,28.0,level)
			var factor:=0.05 if kind=="canudo" else 0.12
			expect(is_equal_approx(e.after_attack(1.0),1.0-factor*minf(level/4.0,1.0)),"ritmo "+kind+" "+str(level))
			Settings.relaxed=true
			expect(e.after_attack(1.0)==1.0,"mudança de dificuldade")
			e.free()

func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	p=g.player
	p.world_x=130.0
	p.world_z=28.0
	for level in [0,4,8]:
		for kind in Enemy.TYPES:
			if kind=="coracao":continue
			var normal=sample(kind,level,false)
			var light=sample(kind,level,true)
			var title:String=kind+" nível "+str(level)
			var boss:bool=Enemy.TYPES[kind].get("boss",false)
			var hp:=roundi(Enemy.TYPES[kind].hp*(1.0+0.06*level))
			expect(light.hp==hp and normal.hp==(roundi(hp*1.08) if boss else hp),title+" vida")
			expect(normal.stride>=light.stride and normal.stride<=light.stride*1.09+0.001,title+" limite do passo")
			if level==0 or boss:
				expect(is_equal_approx(normal.stride,light.stride),title+" passo preservado")
			if kind in Enemy.Pattern.TIMING:
				expect(light.warns[0]>=normal.warns[0]+11,title+" aviso no Leve")
			else:
				expect(normal.warns==light.warns,title+" aviso completo")
				if level>0:
					expect(normal.ticks<light.ticks and normal.ticks>=light.ticks*0.90,title+" cadência moderada")
				else:
					expect(normal.rests==light.rests,title+" primeira onda")
	verify_pace()
	print("RITMO verificações=",checks," erros=",errors)
	g.queue_free()
	await process_frame
	await process_frame
	quit(int(errors>0))
