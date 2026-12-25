extends SceneTree
## Executar com --windowed --resolution 1280x720 --max-fps 60, sem --fixed-fps.
func _init()->void:
	Save.on=false
	run.call_deferred()

func run()->void:
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	var c=g.cinema
	Settings.still_camera=false
	Save.data.places=10
	var bad:=0
	for id in 4:
		Save.data.outfit=["diabinha","fada","unicornio",""][id]
		Save.data.flor_look=id+1
		g.wear_saved()
		c.warm(id)
		await create_timer(1.1).timeout
		var call_time:=Time.get_ticks_usec()
		g._film(id)
		var start:=Time.get_ticks_usec()
		var prev:=start
		var peak:=0
		var distinct:={}
		while c.visible and Time.get_ticks_usec()-start<9000000:
			distinct[c.cell]=true
			await RenderingServer.frame_post_draw
			var now:=Time.get_ticks_usec()
			peak=maxi(peak,now-prev)
			prev=now
		var seconds:=(Time.get_ticks_usec()-start)/1000000.0
		print("FILME ",id," tela=",root.size," duracao=",seconds," quadros=",distinct.size()," pico_us=",peak," entrada_us=",start-call_time)
		if distinct.size()<155 or seconds<5.6 or seconds>6.7:
			bad+=1
	g.queue_free()
	await process_frame
	quit(int(bad>0))
