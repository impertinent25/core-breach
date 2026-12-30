extends SceneTree

func _init()->void:
	run.call_deferred()

func run()->void:
	Save.on=false
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	await process_frame
	var before:=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var hits:=0
	for i in 100:
		var sugar:bool=i%2==0
		g._add_hazard("algodao" if sugar else "calda",280,24,.4,0.)
		var h:Dictionary=g.hazards.back()
		var asset:="fx_boom" if sugar else "fx_drop"
		assert(h.drop.texture==Sheets.texture(asset))
		assert(h.drop.hframes==(int(Sheets.meta("fx_boom")["cols"]) if sugar else 3))
		assert(h.shadow.is_inside_tree())
		g._tick_hazards(1.)
		if g.hazards.is_empty():hits+=1
	await process_frame
	await process_frame
	var after:=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	print("HAZARD55 hits=",hits," before=",before," after=",after," delta=",after-before)
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.45,true,false,true).timeout
	quit(int(after!=before or hits!=100))
