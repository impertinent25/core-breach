extends SceneTree
## Rodar apenas com APPDATA isolado ou em teste automatizado, sem perfil pessoal.
var errors:=0
var checks:=0
var g
var slot:int
var path:String

func check(ok:bool,detail:String)->void:
	checks+=1
	if not ok:
		errors+=1
		push_error(detail)

func _init()->void:
	call_deferred("run")

func mount()->void:
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.set_physics_process(false)

func unmount()->void:
	g.queue_free()
	await process_frame
	await process_frame

func reload_after_menu()->void:
	g.back_to_menu()
	for i in 5:await process_frame
	g=current_scene
	g.set_physics_process(false)

func run()->void:
	Save.base="user://qa_campanha_%d_"%Time.get_ticks_usec()
	Settings.load_all()
	slot=Settings.slot
	path=Save._path(slot)
	if FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"):
		push_error("Use um perfil isolado novo.")
		quit(2)
		return
	var legacy:={"v":1,"places":6,"wallet":218,"found":{"lapis":5},"run":{"at":5,"lives":3,"hp":9,"score":6789,"bag":[{"kind":"lapis","uses":3}],"selected":0}}
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	var original:=FileAccess.get_sha256(path)
	for i in 15:
		mount()
		check(g.resume_stage()==5 and Save.data.wallet==218,"Retomar legado")
		g.visit_stage(i)
		check(g.visiting and g.mode!=g.Mode.TITLE,"Entrada avulsa %d"%i)
		check(g.bosque.active==(i>=10),"Mundo %d"%i)
		if i>0:check(g.point==i%10,"Parada %d"%i)
		Save.earn(88)
		Save.data.bosque.retratos=7
		Save.store()
		g.save_now()
		check(not g.save_here(),"Bloqueio de salvamento avulso")
		if i==11:
			g.bosque._finish()
			check(g.bosque.chapter==2 and g.visiting,"Visita continua pelo próximo portal")
		if i==3 or i==11:
			await reload_after_menu()
			check(not g.visiting and g.resume_stage()==5,"Sair pelo menu")
		await unmount()
		check(FileAccess.get_sha256(path)==original and not FileAccess.file_exists(path+".bak"),"Save original intacto %d"%i)
	mount()
	g.continue_campaign()
	check(g.point==5 and g.score==6789 and g.player.bag[0].uses==3,"Campanha restaurada")
	g._finish_stage()
	check(g.resume_stage()==10 and Save.peek(slot).forest_run.bag[0].uses==3,"Checkpoint na passagem")
	await unmount()
	mount()
	check(g.resume_stage()==10,"Retomar ao reabrir o jogo")
	g.continue_campaign()
	check(g.bosque.active and g.bosque.chapter==0 and g.player.bag[0].uses==3,"Entrar na Ponte com inventário")
	g.player.bag[0].uses=2
	g.bosque._finish()
	check(g.bosque.chapter==1 and g.save_here(),"Salvar o Lago")
	await reload_after_menu()
	check(g.resume_stage()==11,"Retomar Lago")
	g.continue_campaign()
	check(g.player.bag[0].uses==2,"Usos restaurados")
	for i in 4:g.bosque._finish()
	check(g.campaign_complete() and g.resume_stage()==0,"Fim e recomeço")
	await unmount()
	mount()
	Save.data=Save._clean({"v":1,"bosque":{"aberto":4,"at":3}})
	check(g.resume_stage()==13,"Bosque v042 sem progresso do Parque")
	Save.data=Save.blank()
	check(not g.stage_open(10) and g.resume_stage()==0,"Nenhum progresso fictício")
	g.start_from(9,false)
	g._finish_stage()
	for i in 600:
		if not g.cinema.visible:break
		g._physics_process(1./60)
	check(not g.cinema.visible,"Filme concluído")
	g.bot=func():return {"attack":true}
	g.mode_t=Hud.REVEAL+1.3
	g._physics_process(1./60)
	for i in 5:await process_frame
	g=current_scene
	g.set_physics_process(false)
	check(g.bosque.active and g.bosque.chapter==0 and not Save.open_forest,"Transição direta")
	await unmount()
	var digest:=FileAccess.get_sha256(path)
	mount()
	g.visit_stage(9)
	g._finish_stage()
	for i in 600:
		if not g.cinema.visible:break
		g._physics_process(1./60)
	check(not g.cinema.visible,"Filme concluído")
	g.bot=func():return {"attack":true}
	g.mode_t=Hud.REVEAL+1.3
	g._physics_process(1./60)
	for i in 5:await process_frame
	g=current_scene
	g.set_physics_process(false)
	check(g.bosque.active and g.visiting and g.bosque.chapter==0,"Visita continua no Bosque")
	await reload_after_menu()
	check(not g.visiting and FileAccess.get_sha256(path)==digest,"Visita entre mundos isolada")
	await unmount()
	# O mixer de OGG só libera os canais alguns ciclos após a remoção da cena.
	await create_timer(.50,true,false,true).timeout
	print("CAMPANHA_V044 ",checks," verificações, ",errors," falhas")
	quit(1 if errors else 0)
