extends SceneTree

var g
var b
var p:Player
var frame:=0
var pad:={"dir":Vector2.ZERO,"run":false,"attack":false,"strong":false,"jump":false,"jump_held":true,"special":false,"dodge":false,"toy":false,"toy_next":false,"toy_prev":false}

func _init()->void:
	run.call_deferred()

func _steer(x:float,z:=26.0)->void:
	var delta:=Vector2(x-p.world_x,z-p.world_z)
	if absf(delta.x)<4:delta.x=0
	if absf(delta.y)<4:delta.y=0
	pad.dir=delta.sign()

## Brincadeiras do caminho (v076): o robô resolve a parada quando chega nela.
func _task()->bool:
	var q=b.tarefas
	if q.done():return false
	var s:Dictionary=q.current()
	if p.world_x<s.x-70:return false
	var grounded:bool=p.height<=0
	match s.kind:
		"vagalume":
			var i:int=s.bits.find(false)
			var x:float=q.firefly(s,i,b.age).x
			_steer(x)
			pad.jump=grounded and absf(p.world_x-x)<9
		"flor":
			var x:float=q.bit_x(s,q.lit(s))
			_steer(x)
			pad.jump=grounded and absf(p.world_x-x)<5 and absf(p.vel.x)<8
		"retrato":
			var x:float=q.bit_x(s,q.RIGHT[s.n])-16
			_steer(x)
			if absf(p.world_x-x)<5:
				pad.dir.x=1.0 if p.facing<0 else 0.0
				pad.attack=frame%9==0
		"apito":
			_steer(s.x)
			pad.jump=grounded and absf(p.world_x-s.x)<8 and absf(p.vel.x)<8
		"amigo":
			_steer(s.x)
	pad.run=false
	return true

func drive()->void:
	pad.run=true
	pad.jump=false
	pad.attack=false
	_steer(b.width)
	if g.mode==g.Mode.OVER:
		pad.attack=true
	elif g.locked:
		var nearest:=INF
		for e in g.enemies:
			if e.dead:continue
			var dx:float=e.world_x-p.world_x
			if absf(dx)>nearest:continue
			nearest=absf(dx)
			pad.run=false
			_steer(e.world_x-signf(dx)*20,e.world_z)
			if absf(dx)<38:
				pad.dir.x=signf(dx) if p.facing*dx<0 else 0.0
				pad.attack=frame%7==0
				pad.jump=e.height>30 and p.height<=0
	elif _task():
		pass
	elif b.chapter==0:
		if b.pair>=3:return
		var shift:float=b.gaps[b.pair].x-260
		if not b.props[b.pair].on:
			_steer(182+shift)
			pad.attack=p.world_x>165+shift and frame%10==0
		else:
			for x in [234,351,477,603]:
				if p.world_x>=x+shift and p.world_x<x+24+shift and p.height<=0:pad.jump=true
	elif b.chapter==1 and b.pair<4:
		var a:float=b.props[b.pair*2].x
		if p.world_x>a+36 and b.trace<=0:
			_steer(a)
		elif p.world_x>=a-9 and p.world_x<a+30 and p.height<=0:
			pad.jump=true
		elif p.world_x>a+29:
			_steer(b.props[b.pair*2+1].x)
	elif b.chapter==2 and b.pair<6:
		var obj:Dictionary=b.props[b.pair*2]
		_steer(obj.x)
		if absf(p.world_x-obj.x)<55:
			pad.jump=p.height<=0 and p.ground<8
			pad.attack=p.height+p.ground>=16 and frame%7==0
	elif b.chapter==3 and b.pair<7:
		var x:float=b.props[b.pair].x
		_steer(x)
		pad.jump=b.other and absf(p.world_x-x)<45 and p.height<=0
		pad.attack=absf(p.world_x-x)<38 and (not b.other or p.height>4) and frame%7==0
	elif b.chapter==4 and not b.solved and b.shade.is_finite():
		var x:float=b.props[0 if b.exposed else 1 if not b.props[1].on else 2].x
		_steer(x)
		pad.attack=absf(p.world_x-x)<35 and frame%7==0

func run()->void:
	Save.on=false
	Save.data=Save.blank()
	seed(233)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.bot=func():return pad
	p=g.player
	b=g.bosque
	b.start(g,0)
	if OS.get_cmdline_user_args().has('--flor'):
		if not g.duo.toggle(g):
			quit(1)
			return
		print('Líder ',p.sheet)
	var visits:=0
	for i in 42000:
		frame=i
		if not b.active or b.ending:break
		visits|=1<<b.chapter
		drive()
		g._physics_process(1.0/60)
		if i%500==0:
			g.hud._process(500.0/60)
			print(i," ",b.chapter," ",b.pair," ",int(p.world_x)," ",int(p.world_z)," ",p.ground," ",b.hint," ",b.strikes," ",p.hp)
			await process_frame
	if b.ending:
		for i in 133:
			g._physics_process(1.0/60)
			if i in [41,132] and DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://sombra_"+str(i)+".png")
		b.next_page=true
		g._physics_process(1.0/60)
	var ok:bool=b.page==1 and visits==31 and b.ending and Save.data.bosque.vitorias==1 and Save.data.run.is_empty()
	print("BOSQUE_V032 ",frame," passos, visitas ",visits," completo ",ok)
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if ok else 1)
