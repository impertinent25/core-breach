extends SceneTree
## Poses novas das armas, da Flor e da loba: mesma janela de dano, contato na hora certa e queda para a folha antiga.
const X:=preload("res://scripts/golpes_extra.gd")
const Rotas:=preload("res://scripts/rotas62.gd")
const Flor:=preload("res://scripts/golpes_flor.gd")
const DT:=1./60.
var checks:=0
var errors:=0
var g
var p:Player

func _init()->void:
	preload("res://scripts/ensaio_v053.gd").isolate()
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FALHA ",label)

## Percorre a animação inteira: relógio igual ao da folha antiga e contato só dentro da janela.
func percorre(nome:String,i:int,rotulo:String)->void:
	var antes:Dictionary=Sheets.meta(p.sheet).anims[p.anim]
	var a:Dictionary=p._info.anims[p.anim]
	check(p._info.get("nome","")==nome,rotulo+" usa a folha nova")
	if p._info.get("nome","")!=nome:return
	check(a.n==antes.n and a.fps==antes.fps and a.loop==antes.loop and a.seq.size()==int(antes.n),rotulo+" ritmo")
	check(p.body.texture.resource_path==X.png(nome) and p.body.hframes==int(p._info.cols),rotulo+" textura")
	var contato:=0
	var borroes:=0
	for tick in ceili(float(a.n)/a.fps*60.):
		p.anim_t=tick*DT
		p.sync_view()
		var q:int=p.body.frame-i*5
		check(q>=0 and q<5,rotulo+" quadro do próprio golpe")
		if q==1:borroes+=1
		if q==2:
			contato+=1
			check(p.frame_index()>=int(p.move.from) and p.frame_index()<=int(p.move.to),rotulo+" contato na janela")
	check(contato>=3,rotulo+" contato visível")
	check(borroes>0 and borroes<=8,rotulo+" borrão curto")

func run()->void:
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	p=g.player
	for arma:String in X.ARMAS:
		check(not X.ficha(arma).is_empty(),"ficha "+arma)
		p.equip(arma)
		p.serie.begin(p,arma)
		for i in 10:
			if i>0:p.serie._next(p)
			var m:=p.move
			var rota:Dictionary=Rotas.strike(p,arma,i+1)
			for key in ["dmg","from","to","reach","knock","lift","cancel"]:
				check(m.get(key)==rota.get(key),"%s %d %s"%[arma,i+1,key])
			percorre(arma,i,"%s %d"%[arma,i+1])
	# As 30 roupas da loja: folha própria nas sete armas e só a combinação atual na memória.
	var roupas:=Array(DirAccess.get_directories_at(X.DIR))
	check(roupas.size()==30,"30 roupas com folha nova")
	for item in ResourceLoader.list_directory("res://assets/golpes_v077"):
		var veste:=item.get_basename()
		if item.ends_with(".png") and veste not in ["classica","pecas"]:check(veste in roupas,"falta a roupa "+veste)
	for veste:String in roupas:
		p.wear_outfit(veste)
		for arma:String in X.ARMAS:
			p.equip(arma)
			check(p._kicks._folhas.has(X.DIR+veste+"/"+arma+".png"),veste+" "+arma+" aquecida")
			check(p._kicks._folhas.size()<=4,veste+" "+arma+" cache pequeno")
			p.serie.begin(p,arma)
			check(p.body.texture.get_size()==load(X.DIR+arma+".png").get_size(),veste+" "+arma+" tamanho")
			percorre(arma,0,veste+" "+arma)
		check(p._kicks._folhas.keys().all(func(k):return not k.begins_with(X.DIR) or k.ends_with("_pecas.png") or k.begins_with(X.DIR+veste+"/")),veste+" sem folha de outra roupa")
	# No provador (tamanho grande) nada é lido.
	p.set_state(Actor.State.IDLE,"idle")
	p.grow=1.88
	p.wear_outfit("gata")
	check(p._kicks._folhas.is_empty(),"provador não lê folhas de golpe")
	p.grow=1.
	# Troca de roupa e quedas para a folha antiga, com o golpe em curso.
	p.equip("foice")
	p.serie.begin(p,"foice")
	p.wear_outfit("bailarina")
	check(p.body.texture.resource_path==X.DIR+"bailarina/foice.png","troca de roupa no golpe")
	p.wear_outfit("sem_folha")
	check(is_same(p._info,Sheets.meta("isis")) and p.body.hframes==16 and p.body.texture==Sheets.texture("isis"),"roupa sem folha nova fica na antiga")
	p.wear_outfit("")
	p.serie.begin(p,"foice")
	check(p._info.has("nome"),"volta à roupa clássica")
	Settings.poses_novas=false
	p.serie.begin(p,"foice")
	check(is_same(p._info,Sheets.meta("isis")),"chave desligada")
	Settings.poses_novas=true
	p.set_state(Actor.State.IDLE,"idle")
	check(is_same(p._info,Sheets.meta("isis")) and p.body.texture==Sheets.texture("isis"),"parada na folha de sempre")
	check(p.mat.get_shader_parameter("parts").resource_path==Sheets.DIR+"isis_pecas.png","peças da folha de sempre")
	for ruim in [null,{},{"cols":8},X.ficha("foice").merged({"pontas":[]},true),X.ficha("foice").merged({"rows":1},true)]:
		check(not X.valid(ruim,10),"ficha incompleta recusada")

	p.become("flor")
	p.flor_livre=true
	for id:String in X.FLOR:
		p.height=0.
		Flor.strike(p,id,Vector2.RIGHT)
		percorre("flor",X.FLOR.find(id),"Flor "+id)
	p.start_move(p._flor_move("bite"))
	check(p._info.get("nome","")=="flor","mordida avulsa")
	p.start_move(p.MOVES.raise.merged({"anim":"bite","flor_item":true},true))
	check(is_same(p._info,Sheets.meta("flor")),"brinquedo na folha antiga")
	p.set_state(Actor.State.IDLE,"idle")
	check(is_same(p._info,Sheets.meta("flor")) and p.body.texture.resource_path.ends_with("sprites/flor.png") and p.body.hframes==8,"Flor parada")
	Save.data.places=9
	Save.data.flor_look=1
	Flor.strike(p,"bote",Vector2.RIGHT)
	check(is_same(p._info,Sheets.meta("flor")),"figurino da Flor fica na folha antiga")
	Save.data.flor_look=0

	p.become("loba")
	p.sync_view()
	var antiga:Texture2D=p.mat.get_shader_parameter("close_color")
	var vistos:={}
	for vez in 2:
		p.start_move(p._flor_move("bite"))
		p.sync_view()
		p.anim_t=1.5/18.
		p.sync_view()
		check(p.mat.get_shader_parameter("close_color").resource_path==X.DIR+"loba.png","loba usa a folha nova")
		vistos[p.mat.get_shader_parameter("close_rect")]=true
	check(vistos.size()==2,"mordida e patada se alternam")
	p.start_move(p._flor_move("pounce"))
	p.anim_t=5.5/17.
	p.sync_view()
	var r:Vector4=p.mat.get_shader_parameter("close_rect")
	check(roundi(r.x*8)+roundi(r.y*2)*8==12,"marretada no contato")
	check(is_same(p._info,Sheets.meta("loba")),"corpo e relógio da loba intactos")
	p.set_state(Actor.State.IDLE,"idle")
	p.sync_view()
	check(p.mat.get_shader_parameter("close_color")==antiga,"loba volta à folha de sempre")
	r=p.mat.get_shader_parameter("close_rect")
	check(is_equal_approx(r.z,.125) and is_equal_approx(r.w,1./7.),"recorte da folha de sempre")
	Settings.poses_novas=false
	p.start_move(p._flor_move("bite"))
	p.sync_view()
	check(p.mat.get_shader_parameter("close_color")==antiga,"loba com a chave desligada")
	Settings.poses_novas=true
	# O borrão passa rápido nos três golpes.
	for id in ["bite","bite","pounce"]:
		p.set_state(Actor.State.IDLE,"idle")
		p.start_move(p._flor_move(id))
		var borroes:=0
		var linha:=-1
		for tick in 40:
			p.anim_t=tick*DT
			if p.frame_index()>=int(p._info.anims[p.anim].n):break
			p.sync_view()
			r=p.mat.get_shader_parameter("close_rect")
			var q:=roundi(r.x*8)+roundi(r.y*2)*8
			linha=q/5
			borroes+=int(q%5==1)
		check(borroes>0 and borroes<=4,"loba borrão curto no golpe %d (%d)"%[linha,borroes])
	# Loba com roupa da loja: folha comum fora do golpe, folha nova no golpe e devolução nos dois sentidos.
	for veste:String in roupas:
		p.set_state(Actor.State.IDLE,"idle")
		p.wear_outfit(veste)
		p.sync_view()
		check(p.mat.get_shader_parameter("close_grid")==Vector2.ZERO,veste+" loba parada na folha comum")
		p.start_move(p._flor_move("pounce"))
		p.sync_view()
		var tex:Texture2D=p.mat.get_shader_parameter("close_color")
		check(tex!=null and tex.resource_path==X.DIR+veste+"/loba.png" and tex.get_size()==load(X.DIR+"loba.png").get_size()/2.,veste+" loba na folha nova")
		check(p.mat.get_shader_parameter("close_grid")==Vector2(6,10) and p.mat.get_shader_parameter("close_crisp")==true,veste+" loba recorte")
	p.wear_outfit("sem_folha")
	p.sync_view()
	check(p.mat.get_shader_parameter("close_grid")==Vector2.ZERO,"loba sem folha nova fica na antiga")
	p.wear_outfit("gata")
	p.start_move(p._flor_move("pounce"))
	p.sync_view()
	p.become("isis")
	p.sync_view()
	check(p.mat.get_shader_parameter("close_grid")==Vector2.ZERO and p.mat.get_shader_parameter("close_crisp")==false,"desmontar no golpe limpa a folha da loba")
	p.wear_outfit("")
	g.queue_free()
	await process_frame
	await process_frame
	print("EXTRA77 ",checks," falhas ",errors)
	quit(int(errors>0))
