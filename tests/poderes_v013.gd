extends "res://tests/arena_v010.gd"
## Arena de jogo com troca de roupa e recarga entre tomadas.
## Um único sorteio por uso. O próprio personagem embaralha as duas séries.
const DRESSES := ["unicornio","astronauta","ceifadora","sereia","rainha","vampirinha"]
const WEAPONS := ["martelo","martelo","martelo","sombrinha","varinha","guitarra"]
const POWERS := ["CHUVA DE FRUTAS","CHUVA DE ESTRELAS","ABRAÇO LUNAR"]
const INK := [Color("ff79b7"),Color("ffcf54"),Color("72e6ff")]
var chosen := -1
var count := 0

func paint() -> void:
	var tone: Color = INK[chosen] if chosen>=0 else Hud.CREAM
	Moldura.panel(card,Rect2(12,8,456,42),Moldura.NIGHT,tone)
	var use_name: String = POWERS[chosen] if chosen>=0 else "ESPECIAL"
	PixelFont.draw(card,Vector2(23,14),"ARENA DE TESTE",Hud.CREAM)
	PixelFont.draw(card,Vector2(23,30),use_name,tone)
	var label: String = Loja.display(DRESSES[row])
	PixelFont.draw(card,Vector2(456-PixelFont.width(label),14),label,tone)
	var gear: String = Armas.INFO[WEAPONS[row]].name
	PixelFont.draw(card,Vector2(456-PixelFont.width(gear),30),gear,Hud.CREAM)

	Moldura.panel(card,Rect2(85,242,310,21),Moldura.NIGHT,tone)
	PixelFont.centered(card,247,"10 FRUTAS   /   L OU C   /   CONTROLE B",Hud.CREAM)

func run() -> void:
	kind="martelo"
	sequence="S"
	setup()
	var drawn := []
	var made := {}
	var prev := -1
	for idx in DRESSES.size():
		row=idx
		if row%3==0:
			made.clear()
		used=0
		started.clear()
		chosen=-1
		for enemy in g.enemies:
			enemy.queue_free()
		g.enemies.clear()
		Save.data.outfit=DRESSES[row]
		Save.data.weapon=WEAPONS[row]
		g.wear_saved()
		p.world_x=157
		p.world_z=25
		p.meter=Player.METER_MAX
		p.facing=1
		p.sync_view()
		g.flor.world_x=115
		g.flor.world_z=25
		g.flor.sync_view()
		for side in [-1,1]:
			e=g._add_enemy("chiclete",p.world_x+side*132,25)
			e.cooldown=6
			e.facing=-side
			e.sync_view()
		var costs := 0
		var once := false
		var aura := false
		var contacts := 0
		for t in 205:
			frame=t
			var prior := p.meter
			g._physics_process(1.0/60)
			contacts=maxi(contacts,g.especiais.seen.size())
			costs+=maxi(0,prior-p.meter)
			if p.is_special() and chosen<0:
				chosen=p.special_card
				drawn.append(chosen)
				if chosen==prev or chosen not in [0,1,2] or chosen in made:
					failures+=1
				made[chosen]=true
				prev=chosen
			if p.has_node("Despertar") and p.get_node("Despertar").active:
				aura=true
			if p.fired and not once and p.is_special():
				once=true
				print("EXPLOSAO ",row," ",count)
			if t%2==0:
				if film:
					card.queue_redraw()
					await process_frame
				count+=1
		var damage := 52
		for foe in g.enemies:
			damage-=maxi(0,foe.hp)
		if costs!=10 or p.is_special() or not aura or g.despertar.active or damage<=0 or (row<3 and chosen>0 and contacts==0):
			failures+=1
		print("ROUPA ",row," efeito=",chosen," custo=",costs," dano=",damage," aura=",aura," contatos=",contacts)
		if not film:
			await process_frame
	print("SERIE ",drawn," ERROS ",failures)
	quit(failures)
