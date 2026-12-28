extends SceneTree
## Android simulado. Os eventos de dedos são do Godot e passam pela interface da partida.
var g
var ui
var checks := 0
var failed := 0

func _init() -> void:
	Save.on = false
	run.call_deferred()

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FALHA ",label)

func finger(id: int, pos: Vector2, down := true) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = pos
	e.pressed = down
	root.push_input(e,true)

func picture(label: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		verify(root.get_texture().get_image().save_png("user://"+label+".png")==OK,"foto "+label)

func run() -> void:
	seed(601)
	Save.data = Save.blank()
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	ui = g.get_meta("touch_ui")
	await process_frame
	ui.mobile = true
	ui.enabled = true
	ui._replace_pads({7:"Xbox Wireless Controller"})
	verify(g.using_pad and not ui.enabled and not g.hud.touch_hints(),"controle presente no título")
	finger(1,Vector2(2,2))
	finger(1,Vector2(2,2),false)
	verify(g.using_pad and not ui.enabled,"menu por toque mantém dicas do controle")
	g.start_from(1,false)
	for i in 125: await physics_frame
	verify(g.mode==2 and not ui.visible and g.using_pad,"entrada na fase com controle")
	g._on_joy(7,false)
	await process_frame
	verify(not g.using_pad and ui.enabled and ui.visible,"sem controle")
	Save.data.weapons.append("patas")
	g.player.give_toy("pato")
	g.player.meter=10
	for label in ["Virtual","gpio-keys","USB Keyboard","Generic Mouse","Proximity Sensor"]:
		ui.pad_changed(0,true,label,true)
		verify(not ui.pad_active,label)
	ui.pad_changed(0,true,"Accessory",false)
	verify(not ui.pad_active,"desconhecido sem botão")
	await picture("Toque")
	finger(2,ui._pad()+Vector2(24,0))
	finger(3,ui._center("strong"))
	for i in 15: await physics_frame
	verify(ui.active.has("move_right") and g.player.charging,"analógico e carga ativos")
	ui.pad_changed(3,true,"USB Gamepad",false)
	verify(ui.pad_active and not ui.enabled and not ui.visible and g.using_pad,"genérico anunciado")
	verify(ui.active.is_empty() and ui.fingers.is_empty() and ui.stick==-1 and ui.direction==Vector2.ZERO,"limpa dedos")
	verify(not Input.is_action_pressed("strong") and not Input.is_action_pressed("move_right") and not g.player.charging,"sem ações presas")
	finger(2,Vector2.ZERO,false)
	finger(3,Vector2.ZERO,false)
	for action in ui.BUTTONS:
		var p: Vector2 = ui._center(action)
		finger(1,p)
		verify(ui._hit(p)=="" and ui.fingers.is_empty() and not ui.enabled and not paused and (not InputMap.has_action(action) or not Input.is_action_pressed(action)),"área escondida "+action)
		finger(1,p,false)
	verify(not g.player.move.has("power") or g.player.move.power==0,"sem disparo")
	await picture("Controle")
	ui.pad_changed(4,true,"Device 4",true)
	g._on_joy(3,false)
	verify(g.using_pad and not ui.visible and ui.pads.size()==1,"ainda há controle")
	g.using_pad=false
	verify(g.using_pad and not g.hud.touch_hints(),"dica preservada")
	paused=true
	g.hud.open_menu()
	finger(1,Vector2(1,1))
	finger(1,Vector2(1,1),false)
	verify(not ui.enabled,"pausa")
	paused=false
	g._on_joy(4,false)
	await picture("Retorno")
	verify(ui.enabled and ui.visible and not g.using_pad and g.hud.touch_hints(),"último removido")
	verify(ui._hit(Vector2(371,239))=="jump" and ui._hit(Vector2(451,175))=="strong","posições v059")
	ui.pad_changed(8,true,"Accessory",false,true)
	verify(g.using_pad and not ui.enabled,"botão real de pad sem perfil")
	if Input.get_connected_joypads().is_empty():
		ui.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		await process_frame
		await process_frame
		verify(ui.visible and ui.enabled and not g.using_pad,"remoção em segundo plano")
	print("PAD60 verificações=",checks," falhas=",failed)
	g.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
