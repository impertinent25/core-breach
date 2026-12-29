extends SceneTree
## Trocas reais de cena com progresso em memória. As texturas precisam manter
## a identidade, enquanto nós, materiais e o cache de passagem já foram soltos.
const Trial:=preload("res://scripts/ensaio_v053.gd")
var checks:=0
var errors:=0

func _init()->void:
	Trial.isolate()
	_run.call_deferred()

func check(ok:bool,item:String)->void:
	checks+=1
	if not ok:
		errors+=1
		push_error(item)

func _run()->void:
	if change_scene_to_file("res://scenes/main.tscn")!=OK:
		quit(2)
		return
	await scene_changed
	var origin:=scene_changed.get_connections().size()
	var paths:=["res://assets/stage/noite.png","res://assets/sprites/isis_pecas.png","res://assets/combo_v077/golpes.png","res://assets/carga_v009/agua.png"]
	for point:int in [10,1,4,8,10,4,8]:
		var scene=current_scene
		scene.cinema.seen=15
		scene.visit_stage(point)
		await process_frame
		var old:WeakRef=weakref(scene)
		var old_material:WeakRef=weakref(scene.night.material)
		var ids:=[]
		for key in paths:
			var tex:=ResourceLoader.get_cached_ref(key)
			check(tex!=null,"Textura de origem "+key)
			ids.append(tex.get_instance_id() if tex!=null else -1)
		scene.back_to_menu()
		await scene_changed
		await process_frame
		check(old.get_ref()==null,"Cena antiga solta")
		check(old_material.get_ref()==null,"Material antigo solto")
		check(scene_changed.get_connections().size()==origin,"Sem conexão residual")
		check(current_scene.mode==0 and not paused,"Retorno ao menu")
		for i in paths.size():
			var tex:=ResourceLoader.get_cached_ref(paths[i])
			check(tex!=null and tex.get_instance_id()==ids[i],"Reutilizar "+paths[i])
	current_scene.queue_free()
	await process_frame
	await process_frame
	var until:=Time.get_ticks_msec()+350
	while Time.get_ticks_msec()<until:
		OS.delay_msec(5)
		await process_frame
	print("CENAS68 ",checks," falhas ",errors)
	quit(int(errors>0))
