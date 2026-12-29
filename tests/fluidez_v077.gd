extends SceneTree
## Fluidez dos golpes: piscada em duas fases com teto por segundo, amassado do
## inimigo, uma faísca por contato, avanço em arrancada e tremor só no pesado.
const R:=preload("res://scripts/resposta72.gd")
const DT:=1./60.
var g
var p:Player
var errors:=0
var checks:=0

func _init()->void:
	preload("res://scripts/ensaio_v053.gd").isolate()
	run.call_deferred()

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FALHA ",msg)

func alvo(tipo:="algodao")->Enemy:
	var e:Enemy=g._add_enemy(tipo,p.world_x+24.,26.)
	e.hp=90
	e.max_hp=90
	return e

func forca(e:Enemy)->float:
	return float(e.mat.get_shader_parameter("flash"))

func bater(e:Enemy,extra:Dictionary)->void:
	p.start_move(p._named("m1").merged(extra,true))
	g._player_hits(e)
	e.sync_view()

func run()->void:
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.wave=1
	g.locked=true
	g.group=99
	p=g.player
	p.world_x=165.
	p.world_z=26.
	p.facing=1

	# Duas fases, com a cor certa: 3 quadros de branco e 4 de vermelho.
	var e:=alvo()
	var antes:=faiscas()
	g.shake=0.
	bater(e,{"heavy":false,"dmg":1})
	check(faiscas()==antes+1,"uma faísca por contato")
	check(e.flash>0.,"contato aceso")
	check(g.shake==0.,"golpe leve não treme")
	var fases:=""
	var magro:=1.
	var baixo:=1.
	for n in 30:
		var cor:Color=e.mat.get_shader_parameter("flash_color")
		fases+="." if forca(e)==0. else ("B" if cor==Enemy.BRANCO else "V")
		e.tick(DT,p)
		e.sync_view()
		magro=minf(magro,e.stretch.x)
		baixo=minf(baixo,e.stretch.y)
	check(fases.begins_with("BBBVVVV.") and fases.count("B")==3 and fases.count("V")==4,"fases "+fases)
	check(magro<.95 and baixo<.95,"espreme e achata")
	check(magro>.85 and baixo>.85,"amassado discreto")
	check(e.stretch.distance_to(Vector2.ONE)<.01,"amassado volta a 1")

	# A pausa do impacto não estica a piscada.
	e=alvo()
	bater(e,{"heavy":true,"dmg":1})
	check(g.shake==3.,"golpe pesado treme")
	var acesos:=0
	for n in 12:
		if forca(e)>0.:acesos+=1
		e.set_state(Actor.State.HURT,"hurt")
		g._tick_play(DT,{"dir":Vector2.ZERO})
	check(acesos==7,"piscada dura 7 quadros mesmo na pausa: %d"%acesos)

	# Cinco acertos por segundo durante três segundos.
	e=alvo()
	var piscadas:Array[int]=[]
	var aceso:=false
	for n in 180:
		if n%12==0:
			e.take_hit(p.world_x,1,0.,0.)
			check(e.flash>0.,"contador positivo mesmo na espera")
		e.sync_view()
		if forca(e)>0. and not aceso:piscadas.append(n)
		aceso=forca(e)>0.
		e.tick(DT,p)
	var pior:=0
	for a in piscadas:
		pior=maxi(pior,piscadas.filter(func(b):return b>=a and b<a+60).size())
	check(piscadas.size()>=6 and pior<=3,"no máximo 3 clarões por segundo: "+str(piscadas))

	# Mesma distância total da velocidade constante, com o começo mais rápido.
	for id in ["m1","m3"]:
		p.world_x=165.
		p.start_move(p._named(id))
		var x0:=p.world_x
		var passos:Array[float]=[]
		var reto:=0.
		for n in 40:
			if p.state!=Actor.State.ATTACK:break
			var x:=p.world_x
			p.tick(DT,{"dir":Vector2.ZERO})
			if p.state==Actor.State.ATTACK and p.frame_index()<=int(p.move.to):
				reto+=float(p.move.step)*DT
				passos.append(p.world_x-x)
		check(absf(p.world_x-x0-reto)<.01 and reto>3.,"%s anda %.3f, antes %.3f"%[id,p.world_x-x0,reto])
		check(passos[0]>passos[-1]*3.,id+" arranca e freia")

	# A série de socos não atravessa quem está na frente.
	for outro in g.enemies:outro.world_z=50.
	e=alvo()
	e.world_x=p.world_x+e.half_width+8.
	var partida:=p.world_x
	p.serie.begin(p)
	for n in 12:
		var x:=p.world_x
		p.tick(DT,{"dir":Vector2.ZERO})
		p.serie.conter(g,x)
	check(p.world_x<=e.world_x-e.half_width-6.+.01 and p.world_x>partida+1.,"passo contido")

	# Inclinação do corpo só durante o golpe.
	p.set_state(Actor.State.IDLE,"idle")
	p.play("m1",true)
	p.sync_view()
	var pivo:=p.body.position
	p.start_move(p._named("m1"))
	p.sync_view()
	check(p.body.position.is_equal_approx(pivo+Vector2(-1,0)*Sheets.ART),"recuo no preparo, só no golpe")
	p.hold_frame(1)
	check(p._inclinado()==Vector2(1,1),"avanço no contato")
	g.queue_free()
	await process_frame
	await process_frame
	print("FLUIDEZ77 ",checks," falhas ",errors)
	quit(int(errors>0))

func faiscas()->int:
	return g.world.get_children().filter(func(c):return c.get_script()==R.Efeito).size()
