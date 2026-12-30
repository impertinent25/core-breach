extends "res://tests/arena_v010.gd"
## Mesmo comando em cada roupa. A coleta compara o estado físico em cada passo.
const SHOW := ["","unicornio","astronauta","sereia","aranha","vampirinha","ceifadora"]
var dress := ""
var sign_x := 1
var slides := 0

func pad() -> Dictionary:
	var dir := Vector2(sign_x,0) if frame>=7 and frame<81 else Vector2.ZERO
	if row%2 and frame==10:
		dir=Vector2.ZERO
	return {"dir":dir,"run":row%2==0,"dodge":frame==52}

func paint() -> void:
	var tone: Color = Hud.TEAL if frame<52 else Hud.GOLD
	Moldura.panel(card,Rect2(12,9,456,40),Moldura.NIGHT,tone)
	PixelFont.draw(card,Vector2(25,15),"ARENA DE TESTE   /   "+("CORRIDA" if frame<52 else "ESQUIVA"),tone)
	PixelFont.draw(card,Vector2(25,30),Loja.display(dress),Hud.CREAM)
	var caption := "%02d / %02d"%[row+1,SHOW.size()]
	PixelFont.draw(card,Vector2(454-PixelFont.width(caption),30),caption,Hud.CREAM)

func run() -> void:
	var list := SHOW if film else [""]+Loja.ids()
	for i in list.size():
		row = i
		dress = list[i]
		kind = "martelo"
		sequence = ""
		setup()
		e.free()
		g.enemies.clear()
		g.flor.visible=false
		g.flor.world_x=15
		sign_x = 1 if film or i%2==0 else -1
		p.world_x=57 if sign_x>0 else 263
		p.facing=sign_x
		p.sync_view()
		Save.data.outfit=dress
		g.wear_saved()
		assert(Sheets.dressed==dress)
		var samples := []
		var sprint := 0
		var dodge := 0
		var protected := 0
		for t in 104:
			frame=t
			g._physics_process(1.0/60)
			sprint+=int(p.anim=="run")
			dodge+=int(p.dodge_t>0)
			protected+=int(p.invuln>0)
			samples.append([p.anim,p.world_x,p.world_z,p.height,p.vel,p.dodge_t,p.dodge_rest,p.invuln,p.hp,p.meter,p.ground,p.state,p.facing,p.running,p.can_be_hit(),g.score,Save.data.wallet])
			if film and (frame%2==0 or (frame>=52 and frame<80)):
				if frame in [36,61]:
					print("AMOSTRA ",i," ",slides)
				card.queue_redraw()
				await process_frame
				slides+=1
		print("FISICA ",i," ",hash(samples)," corrida=",sprint," esquiva=",dodge," seguro=",protected)
		if sprint<16 or dodge<15 or protected<12:
			failures+=1
		g.queue_free()
		if not film:
			await process_frame
	print("PERCURSO_ERROS ",failures)
	quit(failures)
