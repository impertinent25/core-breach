extends "res://tests/test_playthrough.gd"
## Do começo de uma campanha nova até o primeiro contato da Flor.
## Sem salto de ondas, inimigos de treino ou restauração forçada de vida.
func ataques()->Dictionary:
	var pad:=_bot()
	if game.mode==2 and game.locked:
		pad.toy=false
		pad.strong=false
		pad.jump=false
		pad.special=false
		var close:=false
		for enemy in game.enemies:
			var dx:float=(enemy.world_x-game.player.world_x)*game.player.facing
			if enemy.can_be_hit() and dx>=0 and dx<35 and absf(enemy.world_z-game.player.world_z)<9:
				close=true
		if close:pad.dir=Vector2.ZERO
		pad.attack=frame%13==0 and close
	return pad

func _run()->void:
	seed(11)
	preload("res://scripts/ensaio_v053.gd").isolate()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.bot=ataques
	# A mesma sequência de sorteios da IA tanto no laboratório quanto em nova tentativa.
	game.dupla.rng.seed=1
	var starts:=0
	var typed:=0
	for tick in 7800:
		frame=tick
		game._physics_process(1./60.)
		if game.dupla.starts>starts:
			starts=game.dupla.starts
			var target:Enemy=game.dupla.target
			print("SALTO ",tick," onda ",game.wave," tipo ",target.kind," hp ",target.hp,"/",target.max_hp)
		if game.dupla.joins>0:
			for item in game.world.get_children():
				if item.get_script()==preload("res://scripts/impacto72.gd") and item.tipo=="dupla":
					typed+=1
			break
		if tick%600==0:print("FASE ",tick," ",game.mode," ",game.wave," ",game.player.world_x," ",game.player.anim," ",game.dupla.chain)
		if tick%60==0:await process_frame
	var ok:bool=game.dupla.joins==1 and typed==1
	print("DUPLA72 ",frame," passos, inícios ",starts," acertos ",game.dupla.joins," sinais ",typed," sucesso ",ok)
	game.bot=Callable()
	game.queue_free()
	await process_frame
	await create_timer(.25).timeout
	quit(int(not ok))
