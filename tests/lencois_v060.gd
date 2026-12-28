extends SceneTree
## Bordas reais, retorno ao tecido móvel e recomeço. Não toca em saves.
const DT:=1./60.
var errors:=0
var checks:=0
var g
var b
var p:Player
var pad:={"dir":Vector2.ZERO}
var max_step:=0.
func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<9:printerr("FALHA ",label)

func prepare(slot:int,wolf:bool)->Dictionary:
	b.enter(0)
	# As moedas do caminho dariam vida extra no meio das medições de pouso.
	for d in g.coins:d.node.queue_free()
	g.coins.clear()
	# As paradas de brincar (v076) seguram o caminho; aqui só os lençóis são medidos.
	b.tarefas.index=3
	b.pair=slot/3
	b.wave_i=b.pair*2
	b.checkpoint=b.gaps[b.pair].x-54.
	b.props[b.pair].on=true
	for j in range(b.pair*3,b.pair*3+3):
		b.tiles[j].on=true
		b.tiles[j].ground.on=true
	var q:Dictionary=b.tiles[slot].ground
	p.world_x=q.x+42.
	p.world_z=26.
	p.ground=q.top
	p.plat=q
	p.height=0.
	p.vy=0.
	g.cam_x=p.world_x-116.
	g.flor.world_x=q.x+10.
	g.flor.ground=q.top
	g.flor.plat=q
	g.hud.curtain=0
	if p.flor_livre!=wolf:
		check(g.duo.toggle(g),"troca de líder")
	pad.dir=Vector2.ZERO
	g._physics_process(DT)
	return q

func run()->void:
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.bot=func():return pad
	p=g.player
	b=g.bosque
	b.start(g,0)
	for easy in [false,true]:
		Settings.relaxed=easy
		for wolf in [false,true]:
			for slot in 9:
				for vector in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
					var q:=prepare(slot,wolf)
					# Um passo curto não atravessa o vão final por inércia de corrida.
					if vector==Vector2.RIGHT and slot%3==2:p.world_x=q.x+q.w-.05
					var oldhp:=p.hp
					var lives:int=g.lives
					var began:=false
					var fell:=false
					var last:float=p.world_x
					var originally:int=b.pair
					for i in 168:
						if vector==Vector2.RIGHT and slot%3==2:
							pad.dir=vector*.45 if p.world_x<q.x+q.w+5. and not began else Vector2.ZERO
						else:
							pad.dir=vector if p.plat==q and not fell else Vector2.ZERO
						g._physics_process(DT)
						max_step=maxf(max_step,absf(last-p.world_x))
						last=p.world_x
						if p.plat==null:fell=true
						if b.net.duration>0:began=true
						elif began:break
					var tag:="%s %s %d %s"%[easy,p.sheet,slot,vector]
					check(began and fell,"queda "+tag)
					check(p.plat==q and p.height==0 and is_equal_approx(p.ground,q.top),"pouso "+tag)
					check(absf(p.world_x-q.x-42.)<.1 and absf(p.world_z-28.5)<.1,"centro "+tag)
					check(oldhp==p.hp and lives==g.lives and b.pair==originally,"sem perda ou avanço "+tag)
					check(wolf==p.flor_livre,"líder "+tag)
					pad.dir=Vector2.ZERO
				await process_frame
	check(max_step<7.,"sem salto instantâneo")
	var moving:=prepare(4,false)
	for i in 270:
		g._physics_process(DT)
		check(absf(p.world_x-moving.x-42.)<.1,"transporte em repouso")
	check(g.duo.toggle(g),"troca no varal")
	pad.dir=Vector2.UP
	for n in 90:
		g._physics_process(DT)
		if b.net.duration>0.:break
	check(b.net.duration>0 and not g.duo.available(g),"segura troca durante retorno")
	b.enter(0)
	check(b.net.duration==0. and b.pair==0 and b.net.anchor.top==0 and b.tiles[4].on==false,"reinício")
	for i in 3:
		var gap:Vector2=b.gaps[i]
		for x in [gap.x-2.,gap.y+2.]:
			for z in [2.,52.]:
				check(Terrain.under(x,z,0.,0.)!=null,"margens inteiras")
	b.enter(2)
	for tile in b.tiles:
		check(Terrain.under(tile.x+42,2,60,0)==null and Terrain.base==0,"chão da mansão")
	g.bot=Callable()
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(1.1,true,false,true).timeout
	print("LENCOIS60 checks=",checks," falhas=",errors," maior passo=",max_step)
	quit(int(errors!=0))
