extends SceneTree
## Exercita a entrada normal e os alvos reais do jogo com as duas orientações.
const DT:=1./60.
var g
var p:Player
var pad:={"dir":Vector2.ZERO,"attack":false,"strong":false}
var checks:=0
var errors:=0

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<9:printerr("SÉRIE ",label)

func stage(face:int)->Enemy:
	seed(611)
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.bot=func():return pad
	g._begin_play()
	g.wave=1
	g.group=99
	g.locked=true
	p=g.player
	p.world_x=150.-face*56
	p.world_z=26.
	p.facing=face
	g.flor.world_x=p.world_x-face*60.
	var e:Enemy=g._add_enemy("algodao",p.world_x+face*26.,26.)
	e.facing=-face
	e.in_view=true
	return e

func dispose()->void:
	g.bot=Callable()
	g.queue_free()
	await process_frame

func run()->void:
	for face in [1,-1]:
		for cadence in [12,15,19,24]:
			var e:=stage(face)
			var poses:={}
			var lifted:=false
			var peak:=0.
			var count:=0
			var flow:=p.serie
			var contatos:=[]
			for n in 340:
				# Aperta sem parar até o décimo golpe: toque adiantado não se perde nem vira golpe a mais.
				pad.attack=n%cadence==0 and flow.index<10 and flow.finals==0
				if pad.attack:count+=1
				g._physics_process(DT)
				check(flow.index<=count,"um avanço por toque")
				if flow.hits>contatos.size():contatos.append(n)
				if p.state==Actor.State.ATTACK and p.move.has("serie"):poses[p.anim]=true
				if e.height>10:lifted=true
				peak=maxf(peak,p.height)
			print("cadeia ",face," / ",cadence," ",poses.keys()," efeito ",flow.finals," altura ",peak)
			check(poses.size()==10,"dez gestos")
			check(flow.finals==1 and (cadence<24 or count==10),"um toque por golpe basta: %d"%count)
			# Pedido do autor: dá para ver cada golpe, mesmo apertando rápido.
			for i in range(1,contatos.size()):
				var ms:float=(contatos[i]-contatos[i-1])*1000./60.
				check(ms>=320. and ms<=420.,"contato %d depois de %d ms"%[i+1,ms])
			check(lifted and peak>10,"subida do alvo e da Isis")
			check(flow.finals==1,"um final")
			check(p.height==0 and p.state!=Actor.State.ATTACK,"retorno")
			await dispose()
	var foe:=stage(1)
	for n in 160:
		pad.attack=n%15==0 and n<150
		if n==130:foe.world_z=51.
		g._physics_process(DT)
	check(p.serie.finals==0,"fora da faixa não finaliza")
	p.take_hit(foe.world_x,1,0,0)
	check(p.serie.index==0,"interrupção por dano")
	await dispose()
	stage(1)
	for n in 95:
		pad.attack=n==0
		g._physics_process(DT)
	check(p.serie.index==0 and p.serie.finals==0,"janela fecha")
	await dispose()
	await create_timer(1.25,true,false,true).timeout
	print("SEQUENCIA61 ",checks," falhas ",errors)
	quit(int(errors!=0))
