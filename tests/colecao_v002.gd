extends SceneTree
var g
var t
var errors := 0

func check(value: bool, what: String) -> void:
	if not value:
		print("FALHOU ",what)
		errors += 1

func _init() -> void:
	Save.base = "user://teste_colecao_%d_"%Time.get_ticks_usec()
	run.call_deferred()

func finger(id: int, pos: Vector2, down := true) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = id
	ev.position = pos
	ev.pressed = down
	root.push_input(ev,true)

func run() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	Save.use(0)
	g.start_from(1,false)
	t = g.hud.get_parent().get_child(1)
	t.enabled = true
	await process_frame
	for k in ["toy","toy_next","toy_prev"]:
		check(not t._available(k),"contextual vazio "+k)
	for kind: String in Player.TOYS:
		for n in 21:
			Colecao.collect(kind)
			check(Colecao.rank(kind) == n/5,kind+" rank %d"%n)
		g.player.give_toy(kind)
		check(Colecao.count(kind)==20 and Colecao.label(kind)=="LENDÁRIO",kind)
		check(Colecao.power(kind,9)>Colecao.power(kind,0),"escala "+kind)
	for k in ["attack","jump","strong","special","dodge","toy","toy_prev","toy_next"]:
		finger(0,t._center(k))
		check(Input.is_action_pressed(k),k+" pressed")
		finger(0,t._center(k),false)
		check(not Input.is_action_pressed(k),k+" released")
	finger(0,t._pad()+Vector2(38,-10))
	finger(1,t._center("attack"))
	finger(2,t._center("jump"))
	for k in ["run","move_up","move_right","attack","jump"]:
		check(Input.is_action_pressed(k),"multi "+k)
	finger(1,t._center("attack"),false)
	check(Input.is_action_pressed("jump") and not Input.is_action_pressed("attack"),"release independente")
	finger(3,t._center("pause"))
	check(paused and t.active.is_empty(),"pause")
	paused = false
	t._clear()
	finger(0,t._center("strong"))
	finger(1,t._center("attack"))
	check(Input.is_action_pressed("strong") and Input.is_action_pressed("attack"),"golpe final")
	t._clear()
	var sheet: String = g.player.sheet
	g.player.sheet = "flor"
	for k in ["toy","toy_prev","toy_next"]:
		check(not t._available(k),"contextual loba "+k)
	g.player.sheet = sheet
	g.player.hp = 2
	g.player.meter = 0
	g._on_toy("suco")
	check(g.player.hp > 2 and g.player.meter > 0,"suco")
	g._on_toy("escudo")
	check(g.player.invuln >= 3.0,"escudo")
	g.player.sel = 2
	g.player.sync_bag()
	var before: Array = g.player.bag.duplicate(true)
	check(g.save_here(),"salvar")
	check(g.save_here(),"trocar backup")
	Save.use(1)
	check(Colecao.count("agua")==0,"separar slots")
	Save.use(0)
	check(Save.data["run"]["at"]==1 and int(Save.data["run"]["selected"])==2,"restaurar")
	for kind: String in Player.TOYS:
		check(Colecao.count(kind)==20,"persistencia "+kind)
	g.player.bag.clear()
	g._restore(Save.data["run"])
	check(g.player.bag == before and g.player.sel == 2,"mochila")
	var old := Save._clean({"v":1,"places":3,"run":{"at":2,"bag":[{"kind":"agua","uses":40}]}})
	check(old["found"]["agua"]==1 and old["run"]["at"]==2,"migrar")
	Save.erase(0)
	for phase in [0,1,3,5,7,9]:
		for id: String in Player.TOYS:
			var prior := -1
			for level in 5:
				Save.data["found"][id] = level*5+1
				check(Colecao.power(id,phase)>prior,"power "+id)
				prior = Colecao.power(id,phase)
	if DisplayServer.get_name()!="headless":
		var event := InputEventKey.new()
		event.keycode = KEY_F11
		event.pressed = true
		var initial := DisplayServer.window_get_mode()
		print("START MODE ",initial,DisplayServer.window_get_size())
		for step in 2:
			var last := DisplayServer.window_get_mode()
			g._unhandled_input(event)
			for frame in 8:
				await process_frame
			var current := DisplayServer.window_get_mode()
			print("MODE ",current," ",DisplayServer.window_get_size())
			check(current != last and current in [DisplayServer.WINDOW_MODE_WINDOWED,DisplayServer.WINDOW_MODE_FULLSCREEN],"alternancia")
		check(DisplayServer.window_get_mode() == initial,"restaurar janela")
	print("COLECAO_TOQUE ",errors," erros")
	quit(errors)
