extends "res://tests/sem_faro_v031.gd"

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var out:="user://"+(args[0] if args.size()>0 else "album_%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(out)
	OS.set_environment("QA_SHOTS",ProjectSettings.globalize_path(out))
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.hud.curtain=0
	t=g.hud.telas
	for count in [1,4,10]:
		Save.data=Save._clean({"v":1,"places":count})
		t.album.open(t)
		check(t.album.pages.size()==count,"legado "+str(count))
		for i in count:
			check(t.album.current==t.cards[i],"cartão legado "+str(i))
			t.act(true,false)
		if count==1:await shot("novo")
		t.act(false,true)
	Save.store()
	var file:=Save._path(Save.slot)
	var before:=FileAccess.get_sha256(file)
	Save.begin_visit()
	Save.data.bosque.aberto=5
	Save.data.bosque.vitorias=1
	Save.store()
	Save.end_visit()
	Save.use(Save.slot)
	check(FileAccess.get_sha256(file)==before and Save.data.bosque.vitorias==0,"visita não deixa foto")
	for n in 6:
		Save.data.bosque.aberto=mini(n+1,5)
		Save.data.bosque.vitorias=int(n==5)
		Save.data.clears=1
		check(Save.store(),"guardar progresso")
		Save.use(Save.slot)
		t.album.open(t)
		check(t.album.pages.size()==10+n,"liberar foto "+str(n))
	for i in 15:
		check(t.album.position==i and t.album.current!=null,"página "+str(i+1))
		await shot("foto_%02d"%(i+1))
		t.act(true,false)
	t.act(false,false,Vector2i.LEFT)
	check(t.album.position==14,"voltar na primeira")
	t.act(false,true)
	g.bosque.start(g,4)
	g.hud.curtain=0
	g.bosque._finish()
	for i in 168:g._physics_process(1.0/60)
	await shot("despedida")
	for page in [1,2]:
		g.bosque.next_page=true
		g._physics_process(1.0/60)
		check(g.bosque.page==page,"avanço "+str(page))
		await shot("fim_"+str(page))
	var e:=InputEventAction.new()
	e.action="move_right"
	e.pressed=true
	g.hud._input(e)
	check(g.bosque.credits.choice==1,"menu de créditos")
	g.queue_free()
	await process_frame
	await create_timer(.25,true,false,true).timeout
	print("ALBUM ",checks," FALHAS ",failures)
	quit(failures)
