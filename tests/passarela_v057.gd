extends SceneTree
## Regressão do apoio durante entrada, contato, ocultação e retorno após água.
var testes:=0
var falhas:=0
func _init()->void:
	Save.on=false
	run.call_deferred()

func confirmar(v:bool,rotulo:String)->void:
	testes+=1
	if v:return
	falhas+=1
	if falhas<10:print("FALHA ",rotulo)

func run()->void:
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.cinema.seen=4095
	g.start_from(8,false)
	var t:CenaTorre=g.torre
	confirmar(t.puffs.size()==3 and t.step=="topo","quantidade e entrada")
	var base=load("res://assets/stage/passarela_v057.png")
	confirmar(t.ride.texture!=base,"montaria do Barão")
	confirmar(base.get_size()==Vector2(620,60),"folha de cinco estados")
	var tex:Image=base.get_image()
	for frame in 4:
		for x in range(2,122):
			for y in [6,22,39]:
				confirmar(tex.get_pixel(frame*124+x,y).a>.9,"tampo contínuo")
	for i in 3:
		var p:Dictionary=t.puffs[i]
		var n:Sprite2D=p.node
		t.t=0.
		t._puff(p,i,0.)
		confirmar(not p.on and not n.get_node("Piso").visible,"entrada")
		t.t=2.
		t._puff(p,i,0.)
		confirmar(p.on and n.visible and n.texture==base,"desenho")
		confirmar(p.w==80. and p.d==24. and p.z==16. and p.top==p.foot+14.,"volume")
		confirmar(p.x==CenaTorre.X+float(CenaTorre.PUFFS[i][0]),"abscissa")
		var po=n.get_node("Piso")
		var a:Vector2=n.position+po.position*n.scale
		confirmar(absf(a.x-p.x)*Sheets.PX<=.01,"projeção horizontal")
		confirmar(absf(a.y-g._ground_y(p.z+p.d,p.top))*Sheets.PX<=.51,"projeção vertical")
		confirmar(po.w==120 and po.d==34,"área projetada")
		g.player.plat=p
		g.player.height=0.
		t._puff(p,i,0.)
		confirmar(n.frame==3,"contato")
		g.player.plat=null
		g.shots.append({"kind":"agua","x":p.x+40.,"z":p.z+12.,"g":p.foot,"h":8.})
		t._puff(p,i,0.)
		g.shots.pop_back()
		confirmar(not p.on and n.frame==4 and not po.visible,"recolhimento")
		t._puff(p,i,.35)
		confirmar(not n.visible and not p.on,"sem colisão")
		t._puff(p,i,5.66)
		confirmar(p.on and n.visible and po.visible,"retorno")
	g.restaurar(3)
	await process_frame
	for i in 3:
		t._puff(t.puffs[i],i,0.)
		confirmar(t.puffs[i].node.texture==base and t.puffs[i].node.get_node("Piso").reparada,"reparo")
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	print("PASSARELA_V057 ",testes," FALHAS ",falhas)
	quit(1 if falhas else 0)
