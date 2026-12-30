extends SceneTree
## Mesma câmera, relógio e mapa em duas versões. Mede apenas o trabalho de CPU do cenário.
const X := [0,905,11115,11809,13500,400,16670,18000]
func _init() -> void:
	Save.on=false
	run.call_deferred()

func run() -> void:
	seed(1207)
	Save.data=Save.blank()
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.locked=true
	g.hud.hide()
	for i in g.event_on.size():
		g.event_on[i]=true
	var cpu: Array[int]=[]
	var trace := []
	var peak := 0
	for x in X:
		g.cam_x=float(x)
		g.zone=Stage.zone_of(g.cam_x)
		g.player.world_x=x+150.0
		g.player.world_z=31
		g.flor.world_x=x+127.0
		for frame in 148:
			var dir := 1 if frame<74 else -1
			g.cam_x+=dir*0.76
			g.player.world_x=g.cam_x+139
			var then := Time.get_ticks_usec()
			g._tick_scenery(1.0/60)
			g._update_camera(1.0/60)
			if frame>7:
				cpu.append(Time.get_ticks_usec()-then)
			if frame%7==0:
				var sample := []
				for gear in g.gears:
					var x0:float=gear.position.x+g.gear_layer.position.x
					var w:float=gear.scale.x*gear.texture.get_width()/gear.hframes
					if gear.visible and x0<=320 and x0+w>=0:
						sample.append([gear.position,gear.scale,gear.frame])
				peak=maxi(peak,sample.size())
				trace.append([g.place,g.zone,g.prog,g.night.visible,g.indoor_mat.get_shader_parameter("left_k"),g.indoor_mat.get_shader_parameter("right_k"),sample])
			g._tick_fx(1.0/60)
		await process_frame
	cpu.sort()
	print("CENARIO_CPU amostras=",cpu.size()," mediana_us=",cpu[cpu.size()/2]," p95_us=",cpu[floori(cpu.size()*.95)]," engrenagens=",g.gears.size()," visiveis=",peak," controle=",hash(trace))
	g.queue_free()
	await process_frame
	quit()
