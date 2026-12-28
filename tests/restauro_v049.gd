extends SceneTree
## Usa um arquivo novo e isolado em vez do perfil de jogo.
var failures:=0
var checks:=0
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)

func _init()->void:
	Save.base="user://restauro_v049_%d_"%Time.get_ticks_usec()
	start.call_deferred()

func start()->void:
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var slot:=Save.slot
	check(not FileAccess.file_exists(Save._path(slot)),"teste deve ter arquivo único")
	if failures>0:
		quit(1)
		return
	g._begin_play()
	for legacy in [[1,0],[2,0],[3,1],[4,1],[5,3],[6,7],[9,7],[10,15]]:
		var loaded:=Save._clean({"v":1,"places":legacy[0]})
		check(loaded.restauros==legacy[1],"legado "+str(legacy))
	check(Save._clean({"clears":1}).restauros==31,"parque restaurado")
	Save.data=Save.blank()
	Save.data.places=10
	check(Save.store() and Save.peek(slot).restauros==0,"visitar não vence chefes")
	var fake:Enemy=g._add_enemy("reflexo",185,24)
	fake.fake=true
	fake.take_hit(120,999,0,0)
	check(not g.restaurado(2),"reflexo falso")
	for i in 5:
		Save.begin_visit()
		g.restaurar(i)
		check(g.restaurado(i),"mudança visível na visita")
		Save.end_visit()
		Save.use(slot)
		check(not g.restaurado(i),"visita isolada")
		if i==4:
			# A resolução do golpe duplo em cena é coberta por chefes_v027.
			g.restaurar(i)
		else:
			var boss:Enemy=g._add_enemy(g.GUARDIOES[i],180,25)
			boss.take_hit(110,9999,0,0)
		check(g.restaurado(i),"vitória %d"%i)
		Save.use(slot)
		check(Save.data.restauros==(1<<(i+1))-1,"registro %d"%i)
		g.restaurar(i)
		check(Save.peek(slot).restauros==Save.data.restauros,"repetição")
	g.queue_free()
	await process_frame
	print("RESTAURAÇÃO ",checks," falhas=",failures)
	quit(int(failures>0))
