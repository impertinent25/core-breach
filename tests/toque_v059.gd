extends SceneTree
## Exercita a mesma entrada do Android em perfil de teste local.
var g
var touch
var errors := 0
var checks := 0

func _init() -> void:
	Save.on = false
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		print("FALHA ",what)

func finger(id: int, p: Vector2, press: bool = true, cancel: bool = false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = p
	e.pressed = press
	e.canceled = cancel
	touch._input(e)

func wait_ticks(n: int) -> void:
	for i in n:
		await physics_frame

func run() -> void:
	seed(591)
	Save.data = Save.blank()
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.start_from(1,false)
	touch = g.get_meta("touch_ui")
	touch.enabled = true
	await wait_ticks(125)
	check(g.mode==2,"partida")
	Save.data.weapons.append("patas")
	g.player.give_toy("pato")
	g.player.meter = 10
	var shots := OS.get_cmdline_user_args().has("depois")
	var jump := Vector2(371,239)
	var strong := Vector2(451,175)
	check(touch.BUTTONS.jump==Vector3(jump.x,jump.y,23),"posição e raio de pulo")
	check(touch.BUTTONS.strong==Vector3(strong.x,strong.y,22),"posição e raio de forte")
	if DisplayServer.get_name()!="headless":
		g.video.mobile = true
		Settings.mobile_integer = false
		for size in [Vector2i(1280,720),Vector2i(2772,1280)]:
			root.mode = Window.MODE_WINDOWED
			root.size = size
			for lite in [false,true]:
				Settings.mobile_lite = lite
				g.video._mobile_apply()
				await process_frame
				await process_frame
				await RenderingServer.frame_post_draw
				var pic := root.get_texture().get_image()
				print("TOQUE ",root.size," ",pic.get_size()," leve=",lite)
				check(root.size==size,"dimensão "+str(size))
				if shots: check(pic.save_png("user://depois_%d_%d.png"%[size.x,int(lite)])==OK,"foto")
	for margins in [Vector4.ZERO,Vector4(8,7,14,6)]:
		touch.edges = margins
		for action in touch.BUTTONS:
			var center: Vector2 = touch._center(action)
			var radius: float = touch.BUTTONS[action].z+4.0
			check(touch._hit(center)==action,"centro "+action)
			for side in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
				check(touch._hit(center+side*(radius-0.1))==action,"lado interno "+action)
				check(touch._hit(center+side*(radius+0.1))!=action,"lado externo "+action)
			for other in touch.BUTTONS:
				if other!=action:
					check(center.distance_to(touch._center(other))>=radius+touch.BUTTONS[other].z+4.0,"discos separados")
	touch.edges=Vector4.ZERO
	var p: Player = g.player
	finger(1,touch._pad()+Vector2(19,0))
	await wait_ticks(5)
	finger(2,strong)
	await wait_ticks(50)
	check(p.charging and Input.is_action_pressed("strong") and Input.is_action_pressed("move_right"),"dois dedos e carga")
	check(not Input.is_action_pressed("jump"),"forte não pula")
	finger(2,strong,false)
	await wait_ticks(2)
	check(not p.charging and p.move.get("power",0.0)>0.0,"soltar dispara forte")
	check(Input.is_action_pressed("move_right"),"direcional continua")
	finger(1,Vector2.ZERO,false)
	await wait_ticks(52)
	finger(3,jump)
	await wait_ticks(4)
	finger(3,jump,false)
	await wait_ticks(6)
	check(p.height>0 and not p.air_jumped,"primeiro salto")
	finger(4,jump)
	await wait_ticks(3)
	check(p.air_jumped and p.height>0 and not Input.is_action_pressed("strong"),"salto duplo")
	finger(4,jump,false)
	await wait_ticks(75)
	finger(5,strong)
	await wait_ticks(22)
	check(p.charging,"carga antes de cancelar")
	finger(5,strong,false,true)
	await wait_ticks(2)
	check(not p.charging and not Input.is_action_pressed("strong"),"cancelamento")
	touch._clear()
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4,true,false,true).timeout
	print("TOQUE59 checks=",checks," erros=",errors)
	quit(int(errors>0))
