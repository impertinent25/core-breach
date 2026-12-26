extends "res://tests/arena_v010.gd"
## Mesma ação, cinco históricos de coleta, física a 60 Hz.
func paint() -> void:
	var tone: Color = Colecao.COLORS[row]
	Moldura.panel(card,Rect2(12,9,456,40),Moldura.NIGHT,tone)
	PixelFont.draw(card,Vector2(25,15),"ARENA DE TESTE   /   BOLHA ESCUDO",Hud.CREAM)
	PixelFont.draw(card,Vector2(25,30),Colecao.label(kind),tone)
	var detail := "%02d REPETIÇÕES"%Colecao.count(kind)
	PixelFont.draw(card,Vector2(456-PixelFont.width(detail),30),detail,tone)

func run() -> void:
	item = true
	kind = "escudo"
	sequence = "I"
	take = ITEMS[0]
	var total := 0
	for tier in 5:
		row = tier
		setup()
		e.free()
		g.enemies.clear()
		for i in 1+5*tier:
			Colecao.collect(kind)
		assert(Colecao.rank(kind)==tier)
		var shown := false
		for tick in 109:
			frame=tick
			g._physics_process(1.0/60)
			if tick%2==0 or (tick>=14 and tick<65):
				for mark in g.itens_fx.rarity.marks:
					if not shown and mark.age/mark.life>=0.375:
						assert(mark.rank==tier and p.invuln>0)
						print("NIVEL ",tier," quadro=",total)
						shown = true
				if film:
					card.queue_redraw()
					await process_frame
				total += 1
		assert(shown)
		g.queue_free()
	quit()
