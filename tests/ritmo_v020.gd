extends SceneTree

func _init() -> void:
	Save.on=false
	run.call_deferred()

func run() -> void:
	var failures:=0
	for easy in [false,true]:
		var g=load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		g._begin_play()
		var p:Player=g.player
		g.locked=true
		g.wave=99
		p.invuln=0.0
		p.world_x=141
		p.world_z=27
		Settings.relaxed=easy
		g._stampede()
		var lag:=0.30 if easy else 0.0
		if g.runners.size()!=3 or not is_equal_approx(g.runners[0].wait,1.2+lag):
			failures+=1
		g._add_hazard("eng_c",p.world_x,p.world_z,1.1,0.6)
		var hp:=p.hp
		for i in 63:
			g._tick_hazards(1.0/60)
		if p.hp!=hp or g.hazards.size()!=1 or not is_equal_approx(g.hazards[0].follow,0.6):
			failures+=1
		for i in 8:
			g._tick_hazards(1.0/60)
		if hp-p.hp!=(0 if easy else 2):
			failures+=1
		for i in 20:
			g._tick_hazards(1.0/60)
		if hp-p.hp!=(1 if easy else 2) or not g.hazards.is_empty():
			failures+=1
		print("JANELA ",easy," perda=",hp-p.hp," extra=",lag)
		g.queue_free()
		await process_frame
	print("RITMO_ERROS ",failures)
	quit(failures)
