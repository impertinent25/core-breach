extends SceneTree
## Jogo salvo, compras, combos de cada arma e começo em cada ponto do mapa.
## godot --headless --fixed-fps 60 -s tests/test_loja.gd [-- --parte=salvo|armas|pontos]

var bad := 0
var game: Node2D

func _init() -> void:
	Save.on = false          # o teste nunca mexe no jogo salvo de verdade
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FALHA ", what)
	bad += 0 if ok else 1

func _open() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await physics_frame

func _close() -> void:
	game.queue_free()
	await process_frame

func _run() -> void:
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--parte="):
			part = a.trim_prefix("--parte=")
	if part in ["", "salvo"]:
		_saving()
		await _shop()
	if part in ["", "armas"]:
		await _combos()
	if part in ["", "pontos"]:
		await _points()
	print("TESTES_OK" if bad == 0 else "TESTES_FALHARAM %d" % bad)
	quit(mini(bad, 1))

func _saving() -> void:
	Save.on = true
	Save.base = "user://teste_jogo"
	for i in Save.SLOTS:
		Save.erase(i)
	Save.use(1)
	check(Save.fresh(), "espaço vazio é jogo novo")
	Save.earn(100)
	check(Save.buy("weapons", "patas", 60) and Save.data["wallet"] == 40, "compra desconta as moedas")
	check(not Save.buy("weapons", "patas", 10), "não compra duas vezes")
	check(not Save.buy("outfits", "rainha", 90) and Save.data["wallet"] == 40, "sem moedas não compra")
	Save.data["weapon"] = "patas"
	Save.data["places"] = 5
	Save.data["run"] = {"at": 4, "score": 900, "lives": 2, "hp": 7, "meter": 3, "coins": 12, "stars": 1, "continues": 0, "best_hits": 9, "rescued": 4, "time": 61.5, "bag": [{"kind": "lapis", "uses": 5}]}
	Save.store()
	var saved := Save.data.duplicate(true)
	Save.use(0)
	check(Save.fresh(), "os espaços não se misturam")
	Save.use(1)
	check(JSON.stringify(Save.data) == JSON.stringify(saved), "volta tudo igual do disco")
	Save.earn(5)
	Save.store()
	var f := FileAccess.open("user://teste_jogo2.json", FileAccess.WRITE)
	f.store_string("{\"v\": 1, \"wal")
	f.close()
	Save.use(1)
	check(Save.data["wallet"] == 40 and "patas" in Save.data["weapons"], "arquivo estragado: vale a cópia de segurança")
	Save.store()
	Save.use(1)
	check(Save.data["wallet"] == 40, "depois da cópia, salva por cima do estragado")
	f = FileAccess.open("user://teste_jogo3.json", FileAccess.WRITE)
	f.store_string("{\"v\": 9, \"wallet\": -8, \"weapons\": [\"bazuca\", 3], \"weapon\": \"foice\", \"outfits\": \"x\", \"places\": 99, \"run\": {\"at\": 50, \"bag\": [4, {\"kind\": \"nada\"}]}}")
	f.close()
	Save.use(2)
	check(Save.data["wallet"] == 0 and Save.data["weapon"] == "martelo" and Save.data["places"] == Caminho.LIST.size() and Save.data["run"]["bag"].is_empty(), "arquivo mexido à mão é corrigido")
	for i in Save.SLOTS:
		Save.erase(i)
	check(not FileAccess.file_exists("user://teste_jogo2.json.bak"), "apagar leva a cópia junto")
	Save.on = false

func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	game.hud.telas.input(e)

func _shop() -> void:
	Save.data = Save.blank()
	Save.data["wallet"] = 95
	await _open()
	var t: Telas = game.hud.telas
	t.main_i = 0
	_press("attack")
	_press("move_right")
	_press("attack")
	check(t.ask == "comprar" and Save.data["wallet"] == 95, "comprar pede confirmação")
	_press("strong")
	check(t.ask == "" and Save.data["wallet"] == 95, "dá para desistir")
	_press("attack")
	_press("attack")
	check(Save.data["wallet"] == 35 and Save.data["weapon"] == "patas", "comprou e já está usando")
	_press("strong")
	check(t.screen == "" and game.player.arsenal == "patas", "sai da loja com a arma nova")
	t.main_i = 2
	_press("attack")
	_press("attack")
	_press("attack")
	check(Save.data["outfit"] == "bailarina" and Save.data["wallet"] == 5, "comprou e vestiu a primeira roupa")
	_press("move_right")
	_press("attack")
	check(t.ask == "" and Save.data["wallet"] == 5, "faltam moedas: não compra")
	_press("strong")
	check(Sheets.dressed == "bailarina", "a prévia não fica no corpo")
	check(Loja.OUTFITS.size() == 30, "30 roupas na loja")
	_press("strong")
	await _mouse()
	await _close()
	Save.data = Save.blank()

## Clique no meio de um botão desenhado na tela, achado pelo que ele é.
func _click(what: String, n: int = 0) -> void:
	await physics_frame
	await process_frame
	await process_frame
	for spot: Array in game.hud.telas.hot:
		if spot[1] == what and spot[2] == n:
			for down in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.position = (spot[0] as Rect2).get_center()
				e.pressed = down
				game.hud.telas.input(e)
			return
	check(false, "não achei o botão %s %d na tela" % [what, n])

func _mouse() -> void:
	var t: Telas = game.hud.telas
	Save.data["wallet"] = 200
	await _click("main", 0)
	check(t.screen == "armas", "mouse: abre a loja de armas")
	await _click("arm", 2)
	check(t.arm_i == 2 and t.ask == "", "mouse: o primeiro clique só mostra")
	await _click("ok")
	check(t.ask == "comprar", "mouse: o botão grande pede confirmação")
	await _click("back")
	check(t.ask == "" and Save.data["wallet"] == 200, "mouse: NÃO desiste")
	await _click("arm", 2)
	await _click("ok")
	check(Save.data["weapon"] == Armas.ORDER[2], "mouse: SIM compra")
	await _click("back")
	check(t.screen == "", "mouse: volta ao menu")
	# Apagar um jogo salvo: um toque só não apaga.
	t.slots.resize(Save.SLOTS)
	t.screen = "salvos"
	t.ask = "apagar"
	_press("attack")
	for i in 10:
		await physics_frame
	check(t.ask == "apagar", "apagar não acontece com um toque só")
	_press("strong")
	check(t.ask == "", "dá para desistir de apagar")

## Golpe esperado para cada letra do combo, seguindo os encadeamentos da arma.
func _expected(kind: String, combo: String) -> Array:
	var id := "x1" if combo[0] == "M" else "f1"
	var out: Array = [id]
	for c in combo.substr(1):
		id = Armas.MOVES[kind][id]["next"]["m" if c == "M" else "s"]
		out.append(id)
	return out

func _combos() -> void:
	Save.data = Save.blank()
	await _open()
	var p: Player = game.player
	var t: Telas = game.hud.telas
	for kind: String in Armas.ORDER.slice(1):
		for id: String in Armas.MOVES[kind]:
			var a: Dictionary = p._info["anims"][Armas.MOVES[kind][id]["anim"]]
			var m: Dictionary = Armas.MOVES[kind][id]
			if not m.get("pound", false) and (int(m["cancel"]) >= int(a["n"]) or (int(m["from"]) < 99 and int(m["to"]) >= int(a["n"])) or m.get("cast", []).any(func(c: Array) -> bool: return int(c[0]) >= int(a["n"]))):
				check(false, "%s %s: quadro fora da animação (%d quadros)" % [kind, id, a["n"]])
		t.screen = "armas"
		t.arm_i = Armas.ORDER.find(kind)
		game.show_stage("armas")
		t._restart_demo()
		var want: Array = Armas.INFO[kind]["combos"].map(func(c: Array) -> Array: return _expected(kind, c[0]))
		var got: Array = []
		var last := ""
		var was: Dictionary = {}
		for i in 60 * 16:
			await physics_frame
			if p.state == Actor.State.ATTACK and (p.anim != last or p.move.get("next") != was):
				got.append(p.anim.substr(3))
			last = p.anim if p.state == Actor.State.ATTACK else ""
			was = p.move.get("next", {})
		var line := " ".join(got)
		for i in want.size():
			check(" ".join(want[i]) in line, "%s %s: %s" % [kind, Armas.INFO[kind]["combos"][i][0], Armas.INFO[kind]["combos"][i][1]])
	game.show_stage("menu")
	t.screen = ""
	p.equip("foice")
	p.give_toy("lapis")
	check(p.toy == "" and p.bag.size() == 1, "lápis do chão não tira a foice da mão")
	p.give_toy("pato")
	check(p.toy == "pato", "brinquedo de usar vai para a mão")
	p.toy_in_use = "pato"
	for i in 9:
		if p.toy == "pato":
			p._spend_toy()
	check(p.toy == "" and p.bag.size() == 1, "acabou o patinho: volta para a foice")
	p.cycle_toy(1)
	check(p.toy == "lapis", "o gatilho pega o lápis quando ela quiser")
	# Cada magia e o toque de cada especial, até sumirem sozinhos.
	game._begin_play()
	for kind: String in Armas.ORDER.slice(1):
		var casts: Array = [Armas.INFO[kind]["burst"]]
		for id: String in Armas.MOVES[kind]:
			for c: Array in Armas.MOVES[kind][id].get("cast", []):
				if not c[1] in casts:
					casts.append(c[1])
		for what: String in casts:
			var before: int = game.shots.size() + game.fx.size()
			game.magias.cast(what)
			var made: int = game.shots.size() + game.fx.size() - before
			for i in 60 * 5:
				await physics_frame
			check(made > 0 and game.shots.is_empty(), "%s: %s aparece e some" % [kind, what])
	await _close()

func _points() -> void:
	for i in Caminho.LIST.size():
		Save.data = Save.blank()
		Save.data["places"] = Caminho.LIST.size()
		Save.data["run"] = {"at": i, "score": 900, "lives": 2, "hp": 9, "meter": 3, "coins": 12, "stars": 1, "continues": 0, "best_hits": 9, "rescued": 4, "time": 61.5, "bag": [{"kind": "lapis", "uses": 5}]}
		await _open()
		game.start_from(i, true)
		for k in 30:
			await physics_frame
		var name: String = Caminho.LIST[i][0]
		check(Caminho.reached(game) == i, "%s: começa no lugar certo" % name)
		check(game.score >= 900 and game.lives == 2 and game.player.hp == 9 and game.player.toy == "lapis" and game.player.toy_uses == 5 and Save.data["run"]["at"] == i, "%s: volta com o que tinha" % name)
		await _close()
	Save.data = Save.blank()
