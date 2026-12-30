extends SceneTree
## O telhado usa passarelas. Só a montaria e a cortina da transição continuam de algodão.
const BRIDGE:=preload("res://assets/stage/passarela_v057.png")
var checks:=0
var errors:=0

func check(ok:bool,detail:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=3:push_error(detail)

func _init()->void:
	Save.on=false
	run.call_deferred()

func run()->void:
	for checkpoint in [7,8]:
		var game=load("res://scenes/main.tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		game.cinema.seen=4095
		game.start_from(checkpoint,false)
		var tower:CenaTorre=game.torre
		var park=game.get_node("ParqueVivo")
		for restored in [false,true,false]:
			park.sugar=restored
			park._restore()
			var ride=park.PUFF if restored else park.DARK
			check(tower.ride.texture==ride,"Montaria do Barão")
			for c in tower.bank:
				check(c.texture==ride and not c.visible,"Cortina antes da virada")
			for p in tower.puffs:
				check(p.node.texture==BRIDGE,"A restauração não deve trocar uma passarela por uma nuvem")
		if checkpoint==7 and tower.step=="espera":tower._board()
		check(tower.trays.size()==2 and tower.puffs.size()==3,"Número de apoios")
		if checkpoint==7:
			for floor_id in CenaTorre.FLOORS:
				tower.run=CenaTorre.TALL*floor_id
				tower._scroll()
				for tray in tower.trays:check(tray.on and tray.node.visible,"Prato invisível")
				for puff in tower.puffs:check(not puff.on and not puff.node.visible,"Plataforma antecipada")
		else:
			check(tower.step=="topo","Entrada pelo mapa")
			tower.t=2
			for i in tower.puffs.size():
				var puff:=tower.puffs[i]
				tower._puff(puff,i,0)
				check(puff.on and puff.node.visible and puff.node.get_node("Piso").visible,"Apoio do Barão")
				check(puff.x==CenaTorre.X+float(CenaTorre.PUFFS[i][0]),"Posição do apoio")
				check(puff.node.hframes==5 and puff.node.texture.get_size()==Vector2(620,60),"Atlas da passarela")
				var origin:float=puff.top
				game.shots.append({"kind":"agua","z":puff.z+puff.d*.5,"x":puff.x+40.,"g":puff.foot+8.,"h":0.})
				tower._puff(puff,i,0)
				game.shots.pop_back()
				check(not puff.on and not puff.node.get_node("Piso").visible and puff.node.frame==4,"Água retrai o apoio")
				tower._puff(puff,i,.5)
				check(not puff.node.visible and not puff.on,"Apoio retirado")
				tower._puff(puff,i,5.6)
				check(puff.node.visible and puff.on and is_equal_approx(puff.top,origin),"Retorno à cota inicial")
		game.queue_free()
		await process_frame
	await create_timer(.25,true,false,true).timeout
	print("NUVENS_V045 ",checks," verificações, ",errors," falhas")
	quit(1 if errors else 0)
