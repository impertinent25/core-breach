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
	Enemy.piscadas.clear()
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

	check(ResourceLoader.has_cached(Player.Chutes.GOLPES+"classica.png"),"folha dos golpes pronta antes do primeiro soco")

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
	check(g.shake==3. and g.shake_lado==3.,"golpe pesado treme para os lados")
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
		await physics_frame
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
	check(piscadas.size()>=5 and pior<=2,"golpe leve deixa uma vaga por segundo: "+str(piscadas))

	# Séries emendadas em vários ritmos: o décimo golpe pisca sempre e o teto continua valendo.
	for ritmo in [8,10,11,14,19]:
		e=alvo()
		e.hp=900
		piscadas.clear()
		for n in ritmo*30:
			await physics_frame
			if n%ritmo==0:
				var passo:int=n/ritmo%10+1
				p.start_move(p._named("m1").merged({"serie":passo,"arma_serie":"soco","dmg":1,"lift":0.},true))
				g._player_hits(e)
				check(not e.forte,"aviso de golpe forte não sobra")
				if e._clarao==0.:piscadas.append(n)
				if passo==10:check(e._clarao==0.,"final pisca no ritmo %d"%ritmo)
			e.tick(DT,p)
		pior=0
		for a in piscadas:
			pior=maxi(pior,piscadas.filter(func(b):return b>=a and b<=a+60).size())
		check(pior<=3,"teto no ritmo %d: %s"%[ritmo,piscadas])
	# Só o décimo pesa: a voadora do toque 9 responde como golpe médio. Fora da série nada muda.
	p.serie.begin(p)
	while p.serie.index<10:
		p.serie._next(p)
		if p.serie.index==9:check(p.anim=="voadora" and R.peso(p.move)==2 and p.move.sound=="chute","toque 9 médio")
	check(R.peso(p.move)==4 and p.move.sound=="final","toque 10 pesado")
	check(R.peso(Player.Chutes.DATA.voadora)==3 and Player.Chutes.DATA.voadora.sound=="final","voadora avulsa igual")
	p.serie.clear()

	# Grupo apanhando fora de compasso: o teto vale para a tela, não para cada inimigo.
	var grupo:=[alvo(),alvo(),alvo()]
	for ritmo in [10,12,15]:
		Enemy.piscadas.clear()
		piscadas.clear()
		for n in 240:
			await physics_frame
			if n%ritmo==0:
				var quem:Enemy=grupo[n/ritmo%3]
				quem.hp=90
				quem.forte=n/ritmo%10==9
				quem.take_hit(p.world_x,1,0.,0.)
				quem.forte=false
				check(quem.flash>0.,"contador positivo no grupo")
				if quem._clarao==0.:piscadas.append(n)
			for um in grupo:um.tick(DT,p)
		pior=0
		for a in piscadas:
			pior=maxi(pior,piscadas.filter(func(b):return b>=a and b<=a+60).size())
		check(piscadas.size()>=4 and pior<=3,"teto da tela no ritmo %d: %s"%[ritmo,piscadas])
	# Um golpe que pega os três no mesmo quadro acende todos com uma vaga só.
	Enemy.piscadas.clear()
	for um in grupo:um.take_hit(p.world_x,1,0.,0.)
	check(grupo.all(func(um):return um._clarao==0.) and Enemy.piscadas.size()==1,"grupo pisca junto")

	# Mesma distância total da velocidade constante, com o começo mais rápido.
	for id in ["m1","m3"]:
		p.world_x=165.
		p.start_move(p._named(id))
		var x0:=p.world_x
		var passos:Array[float]=[]
		var quadros:=ceili((int(p.move.to)+1)*60./float(p._info.anims[p.anim].fps)-.001)-1
		var reto:=float(p.move.step)*DT*quadros
		for n in 40:
			if p.state!=Actor.State.ATTACK:break
			var x:=p.world_x
			p.tick(DT,{"dir":Vector2.ZERO})
			if p.state==Actor.State.ATTACK and p.frame_index()<=int(p.move.to):
				passos.append(p.world_x-x)
		check(absf(p.world_x-x0-reto)<.01 and reto>3.,"%s anda %.3f, antes %.3f"%[id,p.world_x-x0,reto])
		check(passos[0]>passos[-1]*3.,id+" arranca e freia")

	# O ritmo lento muda só o tempo: estas são as distâncias medidas antes dele (3be8fce).
	var mordida:=0
	for caso in [["isis","dash",26.3],["flor","bite",9.2],["flor","pounce",63.333],["flor","liga",9.583],["loba","bite",16.],["loba","pounce",20.533],["loba","liga",17.5]]:
		p.become(caso[0])
		p.world_x=165.
		if caso[1]=="liga":
			p.flor_chain=1
			p.flor_finish=""
			p._link_flor(Vector2.ZERO,false)
		else:
			p.start_move(p._named("dash") if caso[1]=="dash" else p._flor_move(caso[1]))
		var quadros:=0
		while p.state==Actor.State.ATTACK and quadros<90:
			p.tick(DT,{"dir":Vector2.ZERO})
			quadros+=1
		check(absf(p.world_x-165.-caso[2])<.05,"%s %s anda %.3f, antes %.3f"%[caso[0],caso[1],p.world_x-165.,caso[2]])
		if caso[1]=="bite":mordida=quadros
		if caso[1]=="liga":
			# Antes do ritmo lento a encadeada durava 18 quadros na Flor e 20 na loba.
			check(quadros<=mordida-3 and quadros>=22,"%s encadeada mais ágil: %d contra %d"%[caso[0],quadros,mordida])
	p.become("isis")
	p.world_x=165.

	# A série de socos não atravessa quem está na frente.
	for outro in g.enemies:outro.world_z=50.
	for caso in [[true,26.],[false,6.]]:
		Settings.poses_novas=caso[0]
		e=alvo()
		e.world_x=p.world_x+e.half_width+caso[1]+2.
		var partida:=p.world_x
		p.set_state(Actor.State.IDLE,"idle")
		p.serie.begin(p)
		for n in 12:
			var x:=p.world_x
			p.tick(DT,{"dir":Vector2.ZERO})
			p.serie.conter(g,x)
		check(absf(e.world_x-e.half_width-caso[1]-p.world_x)<.01 and p.world_x>partida+1.,"passo contido %s"%[caso])
		e.world_z=50.
	Settings.poses_novas=true

	# Tremor para os lados: some com a câmera parada e nunca vem de chefe ou de cena.
	var parada:=Settings.still_camera
	Settings.still_camera=true
	bater(alvo(),{"heavy":true,"dmg":1})
	g._update_camera(DT)
	check(g.shake_lado==0.,"câmera parada não treme para os lados")
	Settings.still_camera=false
	e=alvo()
	e.info=e.info.merged({"boss":true},true)
	bater(e,{"heavy":true,"dmg":1})
	check(e.hp<90 and g.shake_lado==0.,"chefe não treme para os lados")
	var base:Vector2=g.world.position
	for n in 8:
		g.shake=3.
		g._update_camera(0.)
		check(is_equal_approx(g.world.position.x,base.x),"tremor de cena só na vertical")
		await physics_frame
	var maior:=0.
	g.shake_lado=3.
	for n in 4:
		g._update_camera(0.)
		maior=maxf(maior,absf(g.world.position.x-base.x))
		await physics_frame
	check(maior>1.,"tremor do golpe vai para os lados")
	g.shake_lado=0.
	Settings.still_camera=parada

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
	poses()
	rastro()
	g.queue_free()
	await process_frame
	await process_frame
	print("FLUIDEZ77 ",checks," falhas ",errors)
	quit(int(errors>0))

## Os dez golpes, do primeiro toque ao último, pela entrada normal da série.
func poses()->void:
	var K:=Player.Chutes
	check(not K.golpes_info().is_empty(),"atlas novo aceito")
	check(not K.golpes_valid({}) and not K.golpes_valid(K.info()),"atlas errado recusado")
	for caso in [["",true],["bailarina",true],["",false]]:
		var novo:bool=caso[1]
		Settings.poses_novas=caso[1]
		p.wear_outfit(caso[0])
		for e in g.enemies:e.world_z=50.
		p.world_z=10.
		p.height=0.
		p.set_state(Actor.State.IDLE,"idle")
		p.serie.begin(p)
		var vistos:={}
		for passo in 10:
			var id:String=p.anim
			vistos[id]=true
			var q:Dictionary=K.golpes.anims[id].quadros
			var ordem:=[]
			var borrao:=0
			while p.state==Actor.State.ATTACK and p.anim==id and not p.anim_done():
				p.sync_view()
				var arquivo:String=p.body.texture.resource_path
				if novo:
					check(arquivo==K.GOLPES+K.skin()+".png" and p.body.hframes==6 and p.body.vframes==9,id+" folha nova")
					if ordem.is_empty() or ordem[-1]!=p.body.frame:ordem.append(p.body.frame)
					if p.body.frame==int(q.borrao):borrao+=1
					var contato:bool=p.body.frame==int(q.contato)
					check(contato==p.attack_active(),id+" contato na janela de dano")
				else:
					check(not arquivo.begins_with(K.GOLPES),id+" folha antiga")
				p.anim_t+=DT
			if novo:
				check(ordem==["preparo","borrao","contato","assenta","volta"].map(func(k):return int(q[k])),id+" ordem das poses "+str(ordem))
				check(borrao>=1 and borrao<=3,id+" borrão de no máximo um passo: %d"%borrao)
				ponto(id)
			if passo<9:p.serie._next(p)
		check(vistos.size()==10,"dez golpes")
		p.set_state(Actor.State.IDLE,"idle")
		p.sync_view()
		check(p.body.hframes==16 and p.body.texture==Sheets.texture("isis"),"volta à folha principal")
	# Troca de roupa no meio do golpe não deixa a folha errada.
	Settings.poses_novas=true
	p.serie.begin(p)
	check(is_same(K.folha(p,p.anim),K.golpes),"roupa com PNG usa a folha nova")
	p.wear_outfit("sem_folha")
	check(is_same(p._info,Sheets.meta("isis")) and p.state==Actor.State.ATTACK,"roupa sem PNG fica na folha antiga")
	check(p.body.texture.resource_path==Sheets.DIR+"isis.png" and p.body.hframes==16 and p.body.vframes==51,"troca para roupa sem PNG no meio do golpe")
	p.wear_outfit("")
	p.serie.begin(p)
	p.wear_outfit("bailarina")
	check(p.body.texture.resource_path==K.GOLPES+"bailarina.png" and p.body.hframes==6,"troca de roupa no golpe")
	p.wear_outfit("")
	check(p.body.texture.resource_path==K.GOLPES+"classica.png" and p.body.hframes==6,"volta à roupa de sempre")

## O risco do soco novo passa por trás do braço; a aura da esquiva e a fita do dueto voltam para a frente.
func rastro()->void:
	var fx:Node2D=g.world.get_node("ComboFX")
	p.wear_outfit("")
	p.serie.begin(p)
	p.sync_view()
	fx._emit(g.clock,"m1")
	check(fx.z_index==p.z_index-1,"risco atrás do braço")
	p.start_move(p._named("dash"))
	check(fx.z_index==452,"golpe seguinte repõe a camada")
	fx.z_index=1
	p.become("flor")
	p.flor_livre=true
	p.dodge_t=.2
	fx._process(DT)
	check(fx.tag=="dodge_flor" and fx.z_index==452,"aura da esquiva na frente")
	p.dodge_t=0.
	fx._process(DT)
	p.become("isis")

## O contato desenhado fica no punho ou no pé, dos dois lados, e sempre dentro do inimigo.
func ponto(id:String)->void:
	var e:Enemy=g.enemies[0]
	var k:Array=Player.Chutes.golpes.anims[id].ponto
	for lado in [1,-1]:
		p.facing=lado
		e.world_z=p.world_z
		e.height=p.height
		e.world_x=p.world_x+lado*float(k[0])*Sheets.ART
		var c:=p.ponto_de_contato(e)
		check(absf(c.x-e.world_x)<.01 and c.y<=p.feet_y()-p.height,id+" contato no punho ou no pé")
		e.world_x+=lado*60.
		check(absf(absf(p.ponto_de_contato(e).x-e.world_x)-e.half_width)<.01,id+" contato dentro do inimigo")
	p.facing=1
	e.world_z=50.

func faiscas()->int:
	return g.world.get_children().filter(func(c):return c.get_script()==R.Efeito).size()
