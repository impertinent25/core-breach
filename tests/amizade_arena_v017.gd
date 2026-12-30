extends "res://tests/arena_v010.gd"
## Isola o oitavo especial válido após sete usos sem ajuda.
var repeat := 0
var kept := -1
var shots := 0

func paint() -> void:
	Moldura.panel(card,Rect2(15,4,450,22),Moldura.NIGHT,Hud.GOLD)
	PixelFont.centered(card,10,"ARENA DE TESTE    /    CORAÇÃO CADENTE",Hud.GOLD)
	Moldura.panel(card,Rect2(30,242,420,22),Moldura.NIGHT,Hud.TEAL)
	var title := "OITAVO ESPECIAL APÓS SETE SEM AJUDA"
	if g.amizade.connects>0:
		title="DUPLA    /    +2 DE DANO    /    +1 DE VIDA"
	if repeat==1:
		title="REPRISE LENTA   /   "+("ACERTO DA DUPLA" if g.amizade.connects>0 else "ISIS E FLOR")
	PixelFont.centered(card,248,title,Hud.CREAM)

func run() -> void:
	kind="martelo"
	sequence="S"
	for i in 2 if film else 1:
		repeat=i
		setup()
		if repeat==1:
			p.special_deck.assign([kept])
		g.amizade.dry=7
		p.hp=p.max_hp-2
		var life:=p.hp
		p.world_x=121
		g.flor.world_x=77
		g.flor.world_z=p.world_z
		e.world_x=245
		e.hp=26
		e.max_hp=26
		e.invuln=0
		e.cooldown=4
		for a in [p,g.flor,e]:
			a.sync_view()
		var landed:=false
		for t in (186 if i==0 else 108):
			frame=t
			var prior:=e.hp
			g._physics_process(1.0/60)
			if not landed and g.amizade.connects>0:
				landed=true
				print("DUPLA17 quadro=",shots," vida=",p.hp-life," dano=",prior-e.hp)
				if p.hp!=life+1 or prior-e.hp!=2:
					failures+=1
			if film and (i==1 or t%2==0):
				card.queue_redraw()
				await process_frame
				shots+=1
		if g.amizade.count!=1 or g.amizade.active or not landed or p.meter!=0:
			failures+=1
		kept=p.special_card
		g.queue_free()
		if not film:
			await process_frame
	print("CORACAO erros=",failures)
	quit(failures)
