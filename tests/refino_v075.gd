extends SceneTree
## Refino da v075: pausa curta para criança, moedas e avisos do Bosque.
## godot --headless --path . --script res://tests/refino_v075.gd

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
	g.visiting = true
	b.start(g, 0)
	check(b.active, "bosque abre")
	# Pausa: começa curta e as setas só passam pelas linhas que aparecem.
	var h = g.hud
	h.open_menu()
	check(h._simple() and h._shown() == h.SIMPLE, "pausa curta na partida")
	var seen := []
	for i in h.SIMPLE.size():
		seen.append(h.menu_i)
		h._step_row(1)
	check(seen == h.SIMPLE and h.menu_i == 0, "setas seguem as linhas visíveis")
	h._step_row(-1)
	check(h.menu_i == h.MORE, "volta chega em Mais opções")
	h._menu_ok()
	check(h.menu_more and h.menu_i == 0 and h._shown().size() == h._rows(), "Mais opções abre tudo")
	h.open_menu()
	check(not h.menu_more, "pausa volta curta ao reabrir")
	# Bosque: cada capítulo tem moedas e um aviso de luta próprio.
	var texts := {}
	for ch in 5:
		b.enter(ch)
		check(g.coins.size() >= 10, "moedas no capítulo %d" % ch)
		for d in g.coins:
			check(float(d.x) > 40.0 and float(d.x) < b.width - 40.0, "moeda dentro do capítulo %d" % ch)
			if ch == 0:
				for gap in b.gaps:
					check(float(d.h) > 12.0 or float(d.x) < gap.x or float(d.x) > gap.y, "moeda rente só em chão firme")
		check(b.FIGHT[ch].split(" ").size() <= 5, "aviso curto %d" % ch)
		texts[b.FIGHT[ch]] = true
	check(texts.size() == 5, "avisos diferentes")
	# Pegar a primeira fileira andando.
	b.enter(1)
	var wallet: int = Save.data.wallet
	var p = g.player
	p.world_x = 120.0
	for i in 90:
		p.world_x += 1.2
		b._coin_step()
	check(int(Save.data.wallet) >= wallet + 5, "moedas entram no cofrinho")
	print("REFINO_V075 falhas ", fails)
	g.queue_free()
	await process_frame
	quit(1 if fails else 0)
