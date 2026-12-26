extends "res://tests/arena_v010.gd"
## Acertos gerados no combate do jogo com a sequência J J J J e alvo resistente.
var proof := 0
var tests := 0
var stage := ""

func check(ok: bool,label: String) -> void:
	tests += 1
	if not ok:
		failures += 1
		print("FALHOU ",label)

func prepare(sample: int) -> void:
	row = 0
	take = COMBOS[0]
	kind = "martelo"
	sequence = "MMMM"
	setup()
	g.dupla.rng.seed = sample
	g.flor.rest = 5
	g.flor.world_x = p.world_x-25
	g.flor.world_z = p.world_z
	e.hp = 80
	p.sync_view()
	g.flor.sync_view()
	g.hud.visible = false
	g.banner_t = 0

func paint() -> void:
	Moldura.panel(card,Rect2(12,9,456,40),Moldura.NIGHT,Hud.GOLD)
	PixelFont.draw(card,Vector2(25,15),"ARENA DE TESTE   /   ISIS E MARIA FLOR",Hud.GOLD)
	PixelFont.draw(card,Vector2(25,30),stage,Hud.CREAM)
	Moldura.panel(card,Rect2(48,241,384,20),Moldura.NIGHT,Hud.TEAL)
	var caption := "J   J   J   J     /     EMENDE OS ATAQUES"
	if g.dupla.active or g.dupla.starts>0:
		caption = "FLOR ENTROU NA DUPLA!" if g.dupla.joins==0 else "PANCADA EM DUPLA    /    +1 DE DANO"
	PixelFont.centered(card,245,caption,Hud.CREAM)

func walk_case(sample: int,mode: String) -> void:
	prepare(sample)
	var d = g.dupla
	var seen := {}
	var paused_once := false
	var changed := false
	var hp := 80
	if mode=="garantia":
		d.misses = 2
	if mode=="recarga":
		d.rest = 5
	if mode=="solo":
		sequence = "M"
	if mode=="indisponivel":
		g.flor.moon = 2
	if mode=="morte_alvo":
		e.hp = 2
	if mode in ["comum","filme"]:
		g.enemies.erase(e)
		e.free()
		e = g._add_enemy("mordeficha",p.world_x+33,p.world_z)
		e.facing=-1
		e.sync_view()
		g.flor.rest=1.5
	if mode=="filme":
		stage = "COMBO DE MARTELO    /    "+("EM TEMPO REAL" if proof==0 else "REPRISE EM CÂMERA LENTA")
	for tick in 152:
		frame = tick
		if mode!="filme":
			g.audio.last_played.clear()
		if d.active and not changed:
			changed = true
			hp = e.hp
			match mode:
				"fuga": e.world_x += 180
				"invc": e.invuln = 3
				"fase": e.phase_t = 1
				"morte":
					p.dead = true
					d.tick(1.0/60)
					check(not d.active and g.flor.modulate.a==1,"morte")
					break
				"pausa":
					var when: float = d.elapsed
					paused = true
					g._physics_process(0.2)
					paused = false
					paused_once = d.elapsed==when and e.hp==hp
				"cena":
					g._set_mode(g.Mode.TALK)
					check(not d.active and g.flor.modulate.a==1,"troca")
					break
		g._physics_process(1.0/60.0)
		if d.active:
			seen[d.sprite.frame] = true
		if film and (tick%2==0 or (proof==1 and tick>=17 and tick<106)):
			card.queue_redraw()
			await process_frame
	print("CASO ",mode," seed=",sample," inicios=",d.starts," contatos=",d.joins," poses=",seen.size())
	if mode in ["comum","ok","garantia","pausa","filme"]:
		check(d.joins==1 and d.starts==1 and not d.active and d.rest>0,mode)
		check(seen.has(6) and seen.size()==12,"12 poses")
		if mode=="pausa":
			check(paused_once,"pausa mantém o quadro")
	elif mode!="piloto":
		check(d.joins==0,mode)
		if mode in ["fuga","invc","fase","morte","cena"]:
			check(changed,"interrupção durante o golpe")
		else:
			check(not changed,"bloqueio antes do salto")
	check(g.flor.modulate.a==1.0,"devolveu Flor")
	g.queue_free()
	if not film:
		await process_frame

func run() -> void:
	if film:
		for i in 2:
			proof = i
			await walk_case(1,"filme")
	else:
		for mode in ["comum","ok","pausa","fuga","invc","fase","morte","cena","recarga","indisponivel","solo","morte_alvo"]:
			await walk_case(1,mode)
		await walk_case(2,"sorte")
		await walk_case(2,"garantia")
		prepare(1)
		var d = g.dupla
		e.in_view = true
		for track in ["montaria","loba","chefe","invisivel","longe"]:
			p.riding = track=="montaria"
			if track=="loba":
				p.become("flor")
			g.flor.visible = track!="invisivel"
			e.info = e.info.duplicate()
			e.info.boss = track=="chefe"
			g.flor.world_x = 1 if track=="longe" else 93
			d.chain=3
			d.previous_hit=false
			p.move={"next":{}}
			d.confirmed(e)
			check(d.starts==0,track)
			if track=="loba":
				p.become("isis")
		g.flor.world_x=93
		var worst := 0
		for i in 1000:
			d.rest=0
			d.chain=3
			d.confirmed(e)
			worst=maxi(worst,d.misses)
			d.cancel()
		check(worst==2 and d.starts>420 and d.starts<540,"frequência")
		print("FREQ ",d.starts,"/1000 faltas=",worst)
		g.queue_free()
		await process_frame
	print("DUPLA_ERROS ",failures," testes=",tests)
	quit(failures)
