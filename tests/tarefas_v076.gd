extends SceneTree
## Brincadeiras do caminho (v076): três paradas por capítulo do Bosque.
## godot --headless --path . --script res://tests/tarefas_v076.gd
## O Bosque inteiro com as paradas é jogado pelo robô de tests/bosque_v032.gd.

var fails := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		fails += 1
		printerr("FALHA ", label)

func _init() -> void:
	run.call_deferred()

func run() -> void:
	Save.on = false
	Save.data = Save.blank()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var b = g.bosque
	var p: Player = g.player
	g.visiting = true
	var kinds := {}
	for id in 5:
		b.start(g, id) if id == 0 else b.enter(id)
		var q = b.tarefas
		check(q.spots.size() == 3 and q.index == 0 and not q.done(), "capítulo %d começa com 3 paradas" % id)
		kinds[q.current().kind] = true
		check(q.HINTS[id].length() <= 30, "aviso curto %d" % id)
		for lines in q.CHEERS[id]:
			check(lines.split(" ").size() <= 8, "fala de até 8 palavras: " + lines)
		var last := -INF
		for s in q.spots:
			check(s.x > last + 200 and s.x < b.width - 150, "parada %d em ordem e dentro do capítulo" % id)
			last = s.x
			# Nenhuma luta começa no meio da brincadeira.
			for w in b.waves:
				check(w[0] < s.x - 60 or w[0] > q.barrier() - 1 or s.n != q.index, "luta longe da parada %d" % id)
		# A parada segura o caminho e o portal espera por ela.
		b.solved = true
		b.wave_i = b.waves.size()
		p.world_x = b.width - 30
		b.step(1.0 / 60)
		check(p.world_x <= q.spots[0].x + 66.5, "parada segura o caminho %d" % id)
		check(not b.props.back().on, "portal espera as paradas %d" % id)
		# Resolver uma parada libera a seguinte e marca o ponto de volta.
		for n in 3:
			var s: Dictionary = q.current()
			p.world_x = s.x
			for i in 3 - s.got:
				q._got(b, s, Vector2(s.x, 100))
			check(s.done and q.index == n + 1, "parada %d.%d resolvida" % [id, n])
			check(is_equal_approx(b.checkpoint, s.x), "ponto de volta na parada %d.%d" % [id, n])
		check(q.done() and q.barrier() == INF, "caminho livre %d" % id)
	check(kinds.size() == 5, "cada capítulo tem a sua brincadeira")
	# Vaga-lume: andar por baixo não pega, pular pega.
	b.enter(0)
	var q = b.tarefas
	var s: Dictionary = q.current()
	g.coins.clear()
	b.wave_i = b.waves.size()
	p.world_x = q.firefly(s, 0, b.age).x
	p.height = 0
	b.step(1.0 / 60)
	check(s.got == 0, "vaga-lume não se pega andando")
	p.world_x = q.firefly(s, 0, b.age).x
	p.height = 24
	b.step(1.0 / 60)
	check(s.got == 1 and s.bits[0], "vaga-lume se pega pulando")
	# Retrato: o errado só ri, o certo resolve. Flor: só a que brilha conta.
	check(q.RIGHT.size() == 3 and q.ORDER.size() == 3, "tabelas das paradas")
	for row in q.ORDER:
		var sorted: Array = row.duplicate()
		sorted.sort()
		check(sorted == [0, 1, 2], "cada flor acende uma vez")
	# Expresso: perto do apito as sombras dão sossego.
	b.enter(3)
	q = b.tarefas
	b.wave_i = b.waves.size()
	p.world_x = q.current().x
	p.height = 0
	b.next_risk = 0.0
	b.step(1.0 / 60)
	check(b.risks.is_empty(), "sem sombra nova perto do apito")
	# Festa: ficar perto chama o amigo para a fila.
	b.enter(4)
	q = b.tarefas
	b.wave_i = b.waves.size()
	p.world_x = q.current().x
	p.height = 0
	for i in 80:
		b.step(1.0 / 60)
	check(q.index == 1 and q.line.size() == 1, "amigo tímido entra na fila")
	print("TAREFAS_V076 ", fails, " falhas")
	g.queue_free()
	await process_frame
	await process_frame
	quit(1 if fails else 0)
