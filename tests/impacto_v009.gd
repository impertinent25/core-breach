extends SceneTree
## Contato confirmado, bloqueio, erro e defesas da sombrinha. Sem alterar saves.
var g
var p: Player
var issues := 0
var out := ""
var trail
const DT := 1.0/60.0

func _init() -> void:
	Save.on = false
	run.call_deferred()

func check(ok: bool,label: String) -> void:
	if not ok:
		issues += 1
		print("FALHA ",label)

func snap(label: String) -> void:
	if out=="":
		return
	g._view_all()
	trail._process(DT)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(out.path_join(label+".png"))==OK,label)

func strike(k: String) -> void:
	p.become(k if k in ["flor","loba"] else "isis")
	p.equip(k)
	p.bag.clear()
	p.sync_bag()
	if k in ["agua","lapis"]:
		p.give_toy(k)
	p.world_x = 106
	p.world_z = 26
	p.facing = 1
	for i in 90:
		g.clock += DT
		p.tick(DT,{"dir":Vector2.ZERO,"strong":i==0,"strong_held":i<60,"strong_released":i==60})
		p.sync_view()
		trail._process(DT)
		if p.attack_active():
			return
	check(false,k+" não disparou")

func reset() -> void:
	for e in g.enemies:
		e.free()
	g.enemies.clear()
	g._tick_fx(1.5)
	check(not g.contatos.visible and g.contatos.marks.is_empty(),"limpeza")

func run() -> void:
	if DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty():
		var tag := OS.get_cmdline_user_args()[0].get_file()
		out = ProjectSettings.globalize_path("res://../../qa_v009/parque/"+tag)
		if DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out)!=OK:
			quit(1)
			return
	Save.data = Save.blank()
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.hud.curtain = 0
	g.banner_t = 0
	p = g.player
	trail = g.world.get_node("CargaFX")
	trail.set_process(false)
	for k in Player.Cargas.DATA:
		reset()
		strike(k)
		g._resolve_hits()
		check(g.contatos.marks.is_empty(),k+" sem alvo")
		var e: Enemy = g._add_enemy("chiclete",p.world_x+40,26)
		var hp := e.hp
		g._resolve_hits()
		g._resolve_hits()
		check(g.contatos.marks.size()==1 and not g.contatos.marks[0].guard and hp-e.hp==p.move.dmg,k+" dano simples")
		if k in ["martelo","agua","foice"]:
			g.clock += 0.06
			g._tick_fx(0.06)
			await snap(k)
		var other: Enemy = g._add_enemy("chiclete",p.world_x+24,26)
		g._resolve_hits()
		check(g.contatos.marks.size()==2 and other.hp<other.max_hp,k+" dois alvos")
		var chief: Enemy = g._add_enemy("manivela",p.world_x+27,26)
		chief.phase_t = 1.0
		g._resolve_hits()
		check(g.contatos.marks.size()==3 and g.contatos.marks.back().guard and chief.hp==chief.max_hp,k+" defesa do chefe")
		if k=="martelo":
			await snap("grupo")
	reset()
	strike("sombrinha")
	var gun: Enemy = g._add_enemy("gelado",p.world_x+52,26)
	g._on_enemy_shot(gun)
	g.magias.guard()
	check(g.enemy_shots.is_empty() and g.contatos.marks.size()==1 and g.contatos.marks[0].guard,"escudo tiro")
	reset()
	strike("sombrinha")
	var bat: Enemy = g._add_enemy("pisca",p.world_x+92,26)
	bat.begin_windup()
	bat.state_t = bat.pattern.duration.x+0.32
	bat.pattern.advance(bat)
	g.magias.guard()
	check(bat.pattern.spent and g.contatos.marks.size()==1 and g.contatos.marks[0].guard,"escudo pulso")
	await snap("escudo")
	g.contatos.advance(DT,false)
	check(g.contatos.marks.is_empty(),"mudança de cena")
	print("CONTATO_ERROS ",issues)
	g.queue_free()
	await process_frame
	quit(issues)
