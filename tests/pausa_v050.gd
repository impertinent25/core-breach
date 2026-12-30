extends SceneTree
var failures:=0
var checks:=0
func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(note)

func _init()->void:
	Save.on=false
	run.call_deferred()

func run()->void:
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var c=g.cinema
	for id in 4:
		for speech in c.FALAS[id]:
			check(PixelFont.width(speech[1],2)<=398,"legenda "+speech[1])
		for moment in [0.2,5.75,6.1]:
			c.seen=0
			g._film(id)
			check(c.visible,"abertura")
			g._physics_process(0.15)
			var t:float=c.time
			var pause:=InputEventAction.new()
			pause.action="pause"
			pause.pressed=true
			c._input(pause)
			g._physics_process(0.25)
			check(c.time==t and c.film_paused,"pausa")
			var touch:=InputEventScreenTouch.new()
			touch.pressed=true
			touch.position=Vector2(453,17)
			c._input(touch)
			check(not c.film_paused and not c.skip,"retomar")
			g._physics_process(moment-t)
			if moment<6:
				touch.position=Vector2(225,120)
				c._input(touch)
				g._physics_process(.02)
				check(not g.audio.speakers["dupla"].playing,"silêncio ao pular")
			check(not c.visible and not paused,"desfecho")
			await process_frame
	g.queue_free()
	await process_frame
	print("PAUSA v050 ",checks," falhas=",failures)
	quit(int(failures>0))
