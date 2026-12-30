extends SceneTree
## --script res://tests/especiais_v013.gd [-- <nova pasta em provas_v013>]
const DT := 1.0/60.0
var g
var p: Player
var fx
var failures := 0
var trials := 0
var out := ""
var pad := {"dir":Vector2.ZERO,"run":false,"attack":false,"strong":false,"jump":false,"jump_held":false,"special":false,"dodge":false,"toy":false,"toy_next":false,"toy_prev":false}
var bursts := 0
var waves := 0

func _init() -> void:
	Save.on=false
	run.call_deferred()

func check(ok:bool, context:String) -> void:
	if not ok:
		failures+=1
		if failures<16:
			print("FALHA ",context)

func snap(label:String) -> void:
	if out=="":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	check(im.get_size()==Vector2i(480,270) and im.save_png(out.path_join(label+".png"))==OK,label)

func step(start:=false) -> void:
	pad.special=start
	g._physics_process(DT)

func clean(style: String) -> void:
	fx.reset()
	for enemy in g.enemies:
		enemy.free()
	g.enemies.clear()
	for s in g.shots:
		s.node.queue_free()
		if s.has("shadow"):
			s.shadow.queue_free()
	g.shots.clear()
	p.become("isis")
	p.riding=false
	p.world_x=160
	p.world_z=26
	p.height=0
	p.invuln=0
	p.dodge_t=0
	p.facing=1
	p.meter=10
	p.bag.clear()
	p.sync_bag()
	if style in ["agua","lapis"]:
		p.equip("martelo")
		p.give_toy(style)
	else:
		p.equip(style)
	g.hitstop=0
	g.flor.world_x=115
	g.flor.world_z=39
	g._view_all()
	bursts=0
	waves=0

func trial(style:String, card:int) -> void:
	clean(style)
	var tag := style+"_"+str(card)
	var toy := p.armed()
	var stock := p.toy_uses
	var saw := false
	var own := false
	var frame := 0
	p.special_deck.assign([card])
	step(true)
	check(p.special_card==card and p.special_deck.is_empty() and p.meter==0,"compra "+tag)
	for i in 169:
		step(i<5)
		for s in g.shots:
			if s.kind=="onda":
				own=true
		if fx.visible:
			check(fx.card==card and fx.weapon==style,"fonte "+tag)
			saw=true
			if card==2 and frame==0:
				check(p.invuln>=1.45,"proteção "+tag)
			if style in ["martelo","lapis","agua"] and frame in [11,18,28]:
				await snap(tag+"_"+str(frame))
			frame+=1
	check(saw==(card>0) and own==(toy and card==0),"variante "+tag)
	check(waves+bursts==1 and waves==int(toy),"só um disparo "+tag+" "+str(waves)+" "+str(bursts))
	check(not fx.visible and p.meter==0 and p.toy_uses==stock,"fim "+tag)
	trials+=1

func target(x:float, type:="chiclete") -> Enemy:
	var e:Enemy=g._add_enemy(type,x,24)
	e.hp=80
	e.max_hp=80
	e.invuln=0
	e.sync_view()
	return e

func contacts(card:int) -> void:
	clean("martelo")
	var left := target(48)
	var right := target(276)
	var center := target(160)
	var edge := target(187)
	var protected := target(101)
	protected.invuln=2
	var boss := target(244,"manivela")
	boss.phase_t=2
	var absent := target(325)
	var dying := target(181)
	dying.hp=1
	fx.cast(card,"martelo")
	for i in 83:
		fx.step(DT)
		if i in [9,22,32]:
			await snap("arena_"+str(card)+"_"+str(i))
	for e in [left,right,center,edge]:
		check(e.hp==(75 if card==1 else 76),"dano único "+str(card)+" "+str(e.world_x)+" "+str(e.hp))
	check(protected.hp==80 and boss.hp==80 and absent.hp==80,"proteções e borda "+str(card))
	check(dying.dead and not fx.visible,"derrota "+str(card))
	clean("martelo")
	var e := target(100)
	fx.cast(card,"martelo")
	paused=true
	step()
	check(fx.age==0,"pausa")
	paused=false
	p.dead=true
	fx.step(DT)
	p.dead=false
	check(not fx.visible and e.hp==80,"morte")
	fx.cast(card,"martelo")
	g._set_mode(g.Mode.TALK)
	check(not fx.visible,"diálogo")
	g._set_mode(g.Mode.PLAY)
	fx.cast(card,"martelo")
	p.set_state(Actor.State.HURT,"idle")
	fx.step(DT)
	check(not fx.visible,"dano interrompe")

func verify_deck() -> void:
	clean("martelo")
	p.special_rng.seed=43
	seed(101)
	var expected := randi()
	seed(101)
	var repeats := 0
	var orders := {}
	for cycle in 150:
		var order := ""
		for n in 3:
			var prior := p.special_card
			p._draw_special()
			if prior==p.special_card:
				repeats+=1
			check(not str(p.special_card) in order,"duplicata")
			order+=str(p.special_card)
		orders[order]=true
	check(repeats==0 and orders.size()==6 and randi()==expected,"baralho/RNG")
	p.special_deck.assign([0,1,2])
	p.meter=9
	var last := p.special_card
	step(true)
	check(p.meter==9 and p.special_card==last and p.special_deck.size()==3,"insuficiente")
	p.meter=10
	p.riding=true
	step(true)
	check(p.meter==10 and p.special_deck.size()==3,"montaria")
	p.riding=false
	for sheet in ["flor","loba"]:
		p.become(sheet)
		p.howl_rest=0
		p.tick(DT,pad)
		check(p.howl_rest>0 and p.meter==10 and p.special_deck.size()==3,"uivo "+sheet)
	clean("martelo")
	p.special_deck.clear()
	for n in 12:
		p.meter=10
		last=p.special_card
		step(true)
		check(last!=p.special_card and p.meter==0,"mudança "+str(n))
		for i in 155:
			step()
	check(bursts==12 and p.special_deck.is_empty(),"12 disparos em jogo")

func run() -> void:
	if DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty():
		var tag:=OS.get_cmdline_user_args()[0].get_file()
		out=ProjectSettings.globalize_path("res://../provas_v013/"+tag)
		if not tag.is_valid_filename() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Save.data=Save.blank()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.bot=func()->Dictionary: return pad
	g._begin_play()
	g.hud.hide()
	g.locked=true
	g.wave=99
	p=g.player
	fx=g.especiais
	for props in [g.props,g.coins]:
		for item in props:
			item.node.queue_free()
		props.clear()
	p.special_burst.connect(func(): bursts+=1)
	p.toy_fired.connect(func(_kind): waves+=1)
	verify_deck()
	for style in Armas.INFO.keys()+["agua","lapis"]:
		Settings.still_camera=style in ["patas","varinha"]
		for card in 3:
			await trial(style,card)
	await contacts(1)
	await contacts(2)
	print("ESPECIAIS_V013 baralhos=150 sequência=12 combinações=",trials," falhas=",failures)
	g.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
