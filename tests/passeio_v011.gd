extends SceneTree
## Percurso controlado, sem ondas, nas mesmas câmeras e no mesmo relógio.
const SHOTS := [42,1103,11115,13748,14420,18170]
var label := ""
var card := Node2D.new()

func _init() -> void:
	Save.on=false
	run.call_deferred()

func paint() -> void:
	Moldura.panel(card,Rect2(21,241,438,21),Moldura.NIGHT,Hud.TEAL)
	PixelFont.centered(card,246,"VISITA DE TESTE   /   "+label,Hud.CREAM)

func run() -> void:
	var bench := OS.get_cmdline_user_args().has("medir")
	var gaps: Array[int] = []
	var peak := 0
	Save.data=Save.blank()
	Save.data.places=10
	Save.data.clears=1
	seed(22)
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g._begin_play()
	g.hud.curtain=0
	g.hud.visible=false
	g.locked=true
	g.banner_t=0
	Settings.still_camera=false
	g.hud.get_parent().add_child(card)
	card.draw.connect(paint)
	for x in SHOTS:
		g.cam_x=float(x)
		g.zone=Stage.zone_of(x)
		label=Stage.ZONES[Stage.place_of(x)][1]
		card.queue_redraw()
		for a in [g.player,g.flor]:
			a.world_x=x+(66 if a==g.player else 34)
			a.world_z=27
			a.sync_view()
		var prev := Time.get_ticks_usec()
		for frame in 180:
			g.clock=1.65+frame/60.0
			g.player.tick(1.0/60,{"dir":Vector2.RIGHT if frame<78 else Vector2.ZERO})
			g.flor.follow(1.0/60,g.player)
			g.player.sync_view()
			g.flor.sync_view()
			g._tick_scenery(1.0/60)
			g._update_camera(1.0/60)
			if bench or frame%2==0:
				await process_frame
				if bench:
					var now := Time.get_ticks_usec()
					if frame>=15:
						gaps.append(now-prev)
					prev=now
					peak=maxi(peak,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	if bench:
		gaps.sort()
		print("CENARIO amostras=",gaps.size()," mediana_us=",gaps[gaps.size()/2]," p95_us=",gaps[floori(gaps.size()*.95)]," draws=",peak)
	quit()
