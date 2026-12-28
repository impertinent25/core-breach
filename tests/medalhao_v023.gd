extends SceneTree
## --script res://tests/medalhao_v023.gd -- <nova pasta em provas_v023>
var g
var h
var p:Player
var touch
var out:=""
var bad:=0
var total:=0

func _init()->void:
	Save.on=false
	run.call_deferred()

func check(ok:bool,what:String)->void:
	if not ok:
		print("FALHA ",what)
		bad+=1

func snap(tag:String)->void:
	g._view_all()
	await process_frame
	h.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	total+=1
	if out!="":
		check(im.save_png(out.path_join(tag+".png"))==OK,tag)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		var tag:=args[0].get_file()
		out=ProjectSettings.globalize_path("res://../provas_v023/"+tag)
		if not tag.is_valid_filename() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Save.data=Save.blank()
	seed(980)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	if args.has('nativa'):
		root.size=Vector2i(480,270)
		await process_frame
	h=g.hud
	touch=g.get_meta("touch_ui")
	touch.enabled=false
	h.curtain=0
	paused=true
	h.open_menu()
	await snap("opcoes")
	paused=false
	g._begin_play()
	g.go_timer=0
	g.banner_t=0
	g.mode_t=12
	p=g.player
	g.using_pad=false
	p.world_x=115
	p.world_z=25
	p.meter=5
	g.flor.world_x=74
	g.flor.world_z=25
	await snap("inicio")
	g.score=78250
	g.star_count=26
	g.point=6
	Save.data.wallet=364
	g.hits=18
	g.lives=6
	p.meter=10
	for i in Player.TOYS:
		Save.data.found[i]=24
		p.give_toy(i)
	p.sel=7
	p.sync_bag()
	var e:Enemy=g._add_enemy("mordeficha",217,25)
	g.last_enemy=e
	g.last_enemy_t=1
	await snap("inventario")
	paused=true
	h.open_menu()
	await snap("pausa_cheia")
	paused=false
	p.hp=3
	g.score=23456789
	g.hits=102
	g.lives=123
	Save.data.wallet=912345
	p.sel=1
	p.sync_bag()
	g.goal={"set":"disfarce"}
	await snap("limite")
	p.height=85
	p.play("jump")
	await snap("alto")
	p.height=0
	p.play("idle")
	g.goal={}
	e.dead=true
	e.hide()
	g.last_enemy_t=0
	g.score=45680
	Save.data.wallet=982
	g.hits=12
	g.lives=2
	p.hp=13
	var b:Enemy=g._add_enemy("manivela",234,29)
	b.phase=1
	b.hp=57
	g.segunda.style=0
	g.segunda.chief=b
	g.locked=true
	await snap("chefe")
	touch.enabled=true
	g._show_banner("ENGRENAGENS TRAVADAS! A DONA MANIVELA VEM AÍ!")
	g.banner_age=0.4
	await snap("toque_aviso")
	g.banner_t=0
	await snap("toque")
	for button in touch.BUTTONS:
		check(touch._hit(touch._center(button))==button,button)
	touch.enabled=false
	g.segunda.style=-1
	g.locked=false
	b.dead=true
	b.hide()
	g.using_pad=true
	p.sel=8
	p.sync_bag()
	g.goal={"set":"carrossel"}
	await snap("gamepad")
	g.goal={}
	g._show_banner("SUBIU! ARMA BASTÃO DE LÁPIS LENDÁRIO")
	g.banner_age=0.4
	await snap("aviso")
	g.banner_t=0
	p.bag.clear()
	p.sync_bag()
	p.equip("sombrinha")
	g.hits=0
	await snap("sombrinha")
	p.become("flor")
	g.flor.hide()
	p.flor_finish="PRESA DE ESTRELA"
	await snap("flor")
	g.using_pad=false
	g.flor.show()
	p.become("isis")
	paused=true
	h.open_menu()
	h.menu_i=2
	await snap("pausa")
	check(h.menu_hot.size()==h._shown().size(),"menus")
	paused=false
	g._start_talk(Stage.WAVES[3].talk,func():pass)
	g.talk_chars=999
	await snap("fala")
	g._start_talk(Stage.WAVES[8].talk,func():pass)
	g.talk_chars=999
	await snap("fala_longa")
	g.talk_chars=12
	await snap("parcial")
	g._start_talk([[0,"ISIS","A ESTRELA DELA! É DO CHAVEIRO DA MAMÃE!"]],func():pass)
	g.talk_chars=999
	await snap("acentos")
	g._set_mode(g.Mode.CLEAR)
	g.mode_t=10
	g.rescued=20
	g.coin_count=164
	g.prize=50
	g.best_hits=64
	g.play_time=856
	await snap("placar")
	g._set_mode(g.Mode.OVER)
	await snap("fim")
	g._set_mode(g.Mode.PLAY)
	g.using_pad=false
	g.banner_t=0
	g.hits=0
	g.goal={}
	g.mode_t=6.5
	g.point=0
	await snap("dica")
	g.locked=true
	g._add_enemy("caramelo",214,30)
	await snap("perigo")
	g.locked=false
	for wave in Stage.WAVES:
		for line in wave.get("talk",[]):
			var text:String=h._sentence(line[2])
			var rows:Array=h._wrap(text,326,2)
			check(" ".join(rows)==text,"quebra "+line[2])
			for row in rows:
				check(PixelFont.width(row,2)<=326,"largura "+row)
	print("MEDALHAO_V023 quadros=",total," tela=",root.size," falhas=",bad)
	g.queue_free()
	await process_frame
	quit(int(bad>0))
