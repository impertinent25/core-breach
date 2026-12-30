extends "res://tests/sem_faro_v031.gd"
var a
var tutor
func run()->void:
	Save.on=false
	Save.data=Save.blank()
	var args:=OS.get_cmdline_user_args()
	var out:="user://"+(args[0] if args.size()>0 else "aprendizado_%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(out)
	OS.set_environment("QA_SHOTS",ProjectSettings.globalize_path(out))
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	t=g.hud.telas
	for v in g.hud.get_parent().get_children():
		if "tutor" in v:a=v
	tutor=a.tutor
	Settings.wide_view=not args.has("compact")
	g.refresh_framing()
	g._begin_play()
	g.hud.curtain=0
	g.banner_t=0
	g.point=0
	g.missoes.timer=0
	g.goal.clear()
	Settings.attack_tips=true
	g._view_all()
	tutor.tick(g,1.5,false)
	tutor.tick(g,0.1,false)
	check(tutor.exposed and tutor.focus=="move","mover")
	await shot("andar")
	g.player.vel.x=50
	tutor.tick(g,.02,false)
	check(not tutor.exposed and tutor.learned.has("move"),"sumiu ao andar")
	g.player.vel.x=0
	tutor.tick(g,1.5,false)
	tutor.tick(g,.05,false)
	check(tutor.focus=="jump","salto")
	tutor._miss("jump")
	check(tutor.demo==0,"uma tentativa")
	tutor._miss("jump")
	check(tutor.demo>0,"duas tentativas")
	tutor.tick(g,.04,false)
	await shot("salto")
	var e:=InputEventScreenTouch.new()
	e.position=tutor.skip.get_center()
	e.pressed=true
	check(tutor.dismiss(e) and not tutor.exposed,"dispensar")
	g.player.height=5.0
	g.player.state=Actor.State.JUMP
	tutor.tick(g,.02,false)
	g.player.height=0.0
	g.player.state=Actor.State.IDLE
	g.locked=true
	tutor.tick(g,1.5,false)
	tutor.tick(g,.05,false)
	check(tutor.focus=="attack","acerto")
	await shot("ataque")
	tutor._mark("attack")
	tutor.tick(g,1.5,false)
	tutor.tick(g,.05,false)
	check(tutor.focus=="strong","carregar")
	var touch=g.get_meta("touch_ui")
	g.using_pad=true
	await shot("forte_pad")
	touch.enabled=true
	g.using_pad=false
	await shot("forte_toque")
	tutor._mark("strong")
	g.locked=false
	Save.data.weapons=["martelo","foice"]
	tutor.tick(g,1.5,false)
	tutor.tick(g,.05,false)
	check(tutor.focus=="arsenal","armas")
	await shot("armas")
	g.hud.gear.swap(g.hud,1)
	tutor.tick(g,.1,false)
	check(tutor.learned.has("arsenal"),"arma trocada")
	g.hud.gear.flash=0
	g.hud.gear.pending=""

	tutor.tick(g,1.5,false)
	tutor.tick(g,.05,false)
	check(tutor.focus=="leader","troca")
	await shot("troca")
	check(g.duo.toggle(g),"alternar")
	tutor.tick(g,.1,false)
	check(tutor.learned.has("leader"),"liderança")
	g.duo.restore(g)
	g.mode=0
	Save.data.bosque.aberto=2
	g.bosque.start(g,1)
	g.hud.curtain=0
	g.bosque.speech=0
	g.banner_t=0
	g._view_all()
	tutor.tick(g,1.5,false)
	tutor.tick(g,.05,false)
	check(tutor.focus=="echo","Eco")
	await shot("eco")
	g.bosque.pair=1
	tutor.tick(g,.05,false)
	check(tutor.learned.has("echo") and not tutor.exposed,"retirar Eco")
	g.queue_free()
	await process_frame
	await create_timer(0.25,true,false,true).timeout
	print("APRENDIZADO ",checks," FALHAS ",failures)
	quit(failures)
