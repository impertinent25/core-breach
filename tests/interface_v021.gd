extends SceneTree
## Pares determinísticos de telas com o mesmo estado de jogo.
var g
var h
var t
var folder:String
var count:=0
var errors:=0

func _init()->void:
	Save.on=false
	Save.base="user://galeria_021_"
	run.call_deferred()

func shoot(id:String,frames:=4)->void:
	for i in frames:
		await physics_frame
	h.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image.save_png(folder.path_join(id+".png"))!=OK:
		errors+=1
	count+=1

func run()->void:
	var tag:=OS.get_cmdline_user_args()[0]
	folder=ProjectSettings.globalize_path("res://../provas_v021/"+tag)
	if not tag.is_valid_identifier() or DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder)!=OK:
		quit(5)
		return
	seed(19)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	h=g.hud
	t=h.telas
	await shoot("inicio",24)
	Save.data.places=10
	Save.data.wallet=12345
	Save.data.best=987654
	Save.data.luzes=range(30)
	Save.data.jobs=[6,2,6,3,3,2]
	Save.data.flor_look=4
	Save.data.run={"at":8,"hp":13,"coins":237,"meter":8,"score":87230,"lives":7,"stars":30}
	await shoot("menu")
	g.missoes.opened=true
	g.missoes.page=3
	await shoot("missoes")
	g.missoes.opened=false
	t.main_i=1
	t.act(true,false)
	await shoot("mapa")
	t.screen="album"
	await shoot("album")
	g.trilhas.open(g,0)
	await shoot("trilha",20)
	g.trilhas.close(g)
	g.trilhas.open(g,10)
	g.trilhas.action(g)
	await shoot("mirante")
	g.trilhas.close(g)
	t.screen="colecao"
	await shoot("colecao")
	for i in Player.TOYS.size():
		Save.data.found[Player.TOYS.keys()[i]]=i*3+1
	await shoot("itens")
	t.screen=""
	t.main_i=3
	t.act(true,false)
	t.slots[0]=Save.data.duplicate(true)
	await shoot("salvos")
	t.screen="ajuda"
	await shoot("ajuda")
	t.screen=""
	t.main_i=0
	t.act(true,false)
	await shoot("armas",32)
	t.act(false,false,Vector2i.RIGHT)
	t.act(true,false)
	await shoot("compra")
	t.ask=""
	t._leave()
	t.main_i=2
	t.act(true,false)
	await shoot("roupas",20)
	t.act(false,false,Vector2i.ZERO,1)
	await shoot("sombras",20)
	t.act(false,false,Vector2i.ZERO,1)
	await shoot("neon",20)
	t._leave()
	paused=true
	h.open_menu()
	await shoot("opcoes")
	for n in 5:
		g.audio.extras.append("qa"+str(n))
	h.menu_i=10
	await shoot("opcoes_total")
	g.audio.extras.clear()
	h.menu_i=0
	h.remap_i=3
	await shoot("controle")
	h.remap_i=-1
	paused=false
	g._begin_play()
	await shoot("jogo",91)
	g.set_physics_process(false)
	g.player.meter=10
	g.score=987654
	h.score_seen=g.score
	g.lives=12
	g.coin_count=12345
	g.best_hits=123
	g.banner_t=0
	h.curtain=0
	g.cinema.hide()
	g.mode=g.Mode.PLAY
	g.missoes.timer=0
	await shoot("cheio")
	var mobile=g.get_meta("touch_ui")
	g.player.give_toy("agua")
	g.player.give_toy("lapis")
	g.player.give_toy("bolhas")
	g.hits=126
	g.hits_timer=1
	mobile.enabled=true
	await shoot("touch")
	mobile.enabled=false
	g.missoes.current=3
	g.missoes.timer=1
	await shoot("premio")
	g.missoes.timer=0
	var foe=g._add_enemy(Stage.BOSSES[1],243,24)
	foe.sync_view()
	foe.phase=1
	g.locked=true
	await shoot("chefe")
	g.hits=0
	g.hits_timer=0
	g.segunda.start(foe)
	await shoot("aviso")
	g.segunda.reset()
	g.cinema.seen=0
	g.using_pad=true
	g.cinema.show_once(0)
	if "shortcut" in g.cinema:
		g.cinema.shortcut = g.label("attack")
		g.cinema.use_pad = g.using_pad
	g.cinema.tick(0.7)
	await shoot("cinema")
	g.cinema.hide()
	g.using_pad=false
	paused=true
	h.open_menu()
	await shoot("pausa")
	paused=false
	g.mode=g.Mode.TALK
	g.talk=[[0,"ISIS","Flor, as luzes do parque voltaram! Vamos seguir as estrelas até o mirante da amizade?"]]
	g.talk_i=0
	g.talk_chars=999
	await shoot("fala")
	g.mode=g.Mode.OVER
	g.mode_t=4
	await shoot("fim")
	g.mode=g.Mode.CLEAR
	g.mode_t=12
	await shoot("placar")
	g.queue_free()
	await process_frame
	print("INTERFACES ",count," erros=",errors)
	quit(errors)
