extends SceneTree
## Comparar duas versões com o mesmo arquivo via --script, --fixed-fps 60 e --disable-vsync.
## Só os quadros depois do aquecimento entram nos tempos. O resumo por golpe
## inclui o instante do primeiro acerto e uma assinatura de estado a cada passo.
var g
var at := 0
var samples: Array[int] = []
var calls := 0
var failures := 0

func _init() -> void:
	Save.on = false
	run.call_deferred()

func pad() -> Dictionary:
	return {"dir":Vector2.ZERO,"strong":at==6,"strong_held":at>=6 and at<84,"strong_released":at==84}

func run() -> void:
	Save.data = Save.blank()
	for i in Player.Cargas.DATA.size():
		var kind: String = Player.Cargas.DATA.keys()[i]
		seed(42+i)
		g = load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		Settings.still_camera = not OS.get_cmdline_user_args().has("normal")
		Settings.attack_tips = false
		g.set_physics_process(false)
		g._begin_play()
		g.bot = pad
		g.locked = true
		g.wave = 99
		g.hud.curtain = 0
		g.banner_t = 0
		var p: Player = g.player
		p.become(kind if kind in ["flor","loba"] else "isis")
		p.equip(kind)
		if kind in ["lapis","agua"]:
			p.give_toy(kind)
		p.world_x = 124
		p.world_z = 28
		p.facing = 1
		p.sync_view()
		g.flor.world_x = 40
		g.flor.sync_view()
		if p.is_flor():
			g.flor.visible = false
		var e: Enemy = g._add_enemy("chiclete",p.world_x+40,28)
		e.cooldown = 30
		e.facing = -1
		e.hp = 80
		e.max_hp = 80
		e.sync_view()
		var first := -1
		var timeline := []
		seed(1080+i)
		for n in 162:
			at = n
			var start := Time.get_ticks_usec()
			g._physics_process(1.0/60)
			if e.hp < 80 and first < 0:
				first = at
			timeline.append([p.hp,p.state,p.frame_index(),p.world_x,p.world_z,p.height,p.toy_uses,p.charge,e.hp,e.state,e.world_x,e.world_z,e.height,g.hitstop])
			await process_frame
			if n>=12:
				samples.append(Time.get_ticks_usec()-start)
				calls = maxi(calls,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		print("TRACE ",kind," primeiro=",first," dano=",80-e.hp," assinatura=",hash(timeline))
		if first<84 or first>90 or e.hp>=70:
			failures += 1
		g.queue_free()
		await process_frame
	samples.sort()
	print("FRAMES ",samples.size()," mediana_us=",samples[samples.size()/2]," p95_us=",samples[int(samples.size()*0.95)]," max_draws=",calls)
	quit(failures)
