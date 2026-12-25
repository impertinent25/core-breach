class_name Telas
extends RefCounted
## Telas do menu principal: mapa da fase, armas, roupas, jogo salvo e ajuda. A Hud desenha e repassa os botões.

const MAIN := ["JOGAR", "ARMAS", "ROUPAS", "JOGO SALVO", "COMO JOGAR", "OPÇÕES", "SAIR"]
const TABS := ["NORMAIS", "SOMBRIAS", "NEON"]
const PANEL := Color("2b2036")
const SOFT := Color("b9a8c9")
const COLS := 5
const X0 := 212.0                    # onde começa o painel da direita

var h: Hud
var g: Node2D
## Tela aberta: "" é o menu principal.
var screen: String = ""
var main_i: int = 0
var map_i: int = 0
var arm_i: int = 0
var tab: int = 0
var out_i: int = 0
var neon_i: int = 0
var slot_i: int = 0
## Pergunta em aberto: "", "comprar" ou "apagar".
var ask: String = ""
## Recado curto no rodapé (faltam moedas, comprou, salvou).
var note: String = ""
var note_t: float = 0.0
var wait_t: float = -1.0             # espera o cursor parar antes de trocar a roupa da prévia
## Roupa da prévia que ainda está carregando, para o menu não engasgar.
var coming: String = ""
var slots: Array[Dictionary] = []
var vitrine: Texture2D
var icons: Texture2D
var thumbs: Texture2D
var demo_t: float = 0.0
var demo_c: int = 0
var demo_k: int = 0

func _init(hud: Hud) -> void:
	h = hud
	g = hud.game
	vitrine = Sheets.texture("vitrine")
	icons = Sheets.texture("armas")
	thumbs = Sheets.texture("mapa_fase")

func tick(delta: float) -> void:
	note_t = maxf(note_t - delta, 0.0)
	if wait_t >= 0.0:
		wait_t -= delta
		if wait_t < 0.0 and coming != "":
			wait_t = 0.02                # uma de cada vez: a anterior ainda está carregando
		elif wait_t < 0.0 and screen == "roupas" and tab < 2:
			coming = _outfit()[0]
			if ResourceLoader.exists(Sheets.dress_path("isis", coming)):
				ResourceLoader.load_threaded_request(Sheets.dress_path("isis", coming))
	if coming != "":
		var path := Sheets.dress_path("isis", coming)
		if not ResourceLoader.exists(path):
			coming = ""
		elif ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var ready: Resource = ResourceLoader.load_threaded_get(path)
			if screen == "roupas" and tab < 2 and coming == _outfit()[0] and ready != null:
				g.player.wear_outfit(coming)
			coming = ""

func _say(text: String) -> void:
	note = text
	note_t = 2.4

# --- botões ------------------------------------------------------------------

func input(event: InputEvent) -> bool:
	var ok := event.is_action_pressed("attack") or event.is_action_pressed("jump")
	var back := event.is_action_pressed("strong") or (screen != "" and event.is_action_pressed("pause"))
	var move := Vector2i.ZERO
	if event.is_action_pressed("move_right"):
		move.x = 1
	elif event.is_action_pressed("move_left"):
		move.x = -1
	elif event.is_action_pressed("move_down"):
		move.y = 1
	elif event.is_action_pressed("move_up"):
		move.y = -1
	var turn := int(event.is_action_pressed("toy_next")) - int(event.is_action_pressed("toy_prev"))
	var extra := event.is_action_pressed("toy")
	if not (ok or back or extra) and move == Vector2i.ZERO and turn == 0:
		return false
	if ask != "":
		if ok:
			_confirm()
		elif back:
			ask = ""
			_beep()
		return true
	match screen:
		"":
			_main(ok, move)
		"mapa":
			_map(ok, back, move)
		"armas":
			_arms(ok, back, move)
		"roupas":
			if tab == 2:
				_neon(ok, back, move, turn)
			else:
				_outfits(ok, back, move, turn)
		"salvos":
			_slots(ok, back, move, extra)
		"ajuda":
			if ok or back:
				screen = ""
				_beep()
	return true

func _beep(good: bool = false) -> void:
	g.audio.sfx("pega" if good else "menu", 0.0)

func _main(ok: bool, move: Vector2i) -> void:
	if move.y != 0:
		main_i = posmod(main_i + move.y, MAIN.size())
		_beep()
	if not ok:
		return
	_beep(true)
	match main_i:
		0:
			if Save.fresh():
				g.start_game()
			else:
				screen = "mapa"
				map_i = int(Save.data["run"].get("at", 0))
		1:
			screen = "armas"
			arm_i = Armas.ORDER.find(Save.data["weapon"])
			_restart_demo()
			g.show_stage("armas")
		2:
			screen = "roupas"
			tab = 0
			out_i = 0
			var worn := Loja.row(Save.data["outfit"]) - 1
			if worn >= 0:
				tab = worn / Loja.HALF
				out_i = worn % Loja.HALF
			else:
				tab = 0
			g.show_stage("roupas")
		3:
			screen = "salvos"
			slot_i = Save.slot
			_read_slots()
		4:
			screen = "ajuda"
		5:
			h.get_tree().paused = true
			h.open_menu()
		6:
			g.save_now()
			h.get_tree().quit()

func _leave() -> void:
	screen = ""
	note_t = 0.0
	wait_t = -1.0
	g.show_stage("")
	Settings.save()
	_beep()

func _map(ok: bool, back: bool, move: Vector2i) -> void:
	if back:
		screen = ""
		_beep()
	elif move != Vector2i.ZERO:
		var to := map_i + move.x + move.y * COLS
		if to >= 0 and to < Caminho.LIST.size():
			map_i = to
			_beep()
	elif ok:
		if map_i >= int(Save.data["places"]):
			_say("CHEGUE LÁ JOGANDO PARA ABRIR")
			_beep()
		else:
			_beep(true)
			screen = ""
			g.start_from(map_i, resumes(map_i))

## Escolher o último ponto salvo continua a partida; qualquer outro lugar começa uma nova dali.
func resumes(i: int) -> bool:
	return Save.data["run"].has("at") and int(Save.data["run"]["at"]) == i

func _arms(ok: bool, back: bool, move: Vector2i) -> void:
	var kind: String = Armas.ORDER[arm_i]
	if back:
		_leave()
	elif move.y != 0:
		arm_i = posmod(arm_i + move.y, Armas.ORDER.size())
		_restart_demo()
		_beep()
	elif ok:
		if kind in Save.data["weapons"]:
			Save.data["weapon"] = kind
			Save.store()
			_say("PRONTO! É A ARMA DELA AGORA.")
			_beep(true)
		else:
			_ask_buy(int(Armas.INFO[kind]["price"]))

func _outfit() -> Array:
	return Loja.OUTFITS[tab * Loja.HALF + out_i]

func _outfits(ok: bool, back: bool, move: Vector2i, turn: int) -> void:
	if back:
		_leave()
		return
	if turn != 0:
		_go_tab(tab + turn)
	elif move != Vector2i.ZERO:
		var col := out_i % COLS + move.x
		if col < 0 or col >= COLS:
			_go_tab(tab + move.x)
			return
		out_i = posmod(out_i + move.y * COLS, Loja.HALF) if move.y != 0 else out_i + move.x
		wait_t = 0.12
		_beep()
	elif ok:
		var o := _outfit()
		if Save.data["outfit"] == o[0]:
			_wear("")
			_say("VOLTOU PARA O VESTIDO DE FESTA")
		elif o[0] in Save.data["outfits"]:
			_wear(o[0])
			_say("FICOU LINDA!" if tab == 0 else "FICOU FOFA E ASSUSTADORA!")
		else:
			_ask_buy(int(o[2]))

func _go_tab(to: int) -> void:
	tab = posmod(to, TABS.size())
	note_t = 0.0
	neon_i = 0
	_beep()
	if tab == 2:
		g.player.wear_outfit("")
		wait_t = -1.0
	else:
		wait_t = 0.12

func _wear(id: String) -> void:
	Save.data["outfit"] = id
	Save.store()
	g.player.wear_outfit(id if id != "" or tab == 2 else str(_outfit()[0]))
	_beep(true)

func _ask_buy(price: int) -> void:
	if int(Save.data["wallet"]) < price:
		_say("FALTAM %d MOEDAS" % (price - int(Save.data["wallet"])))
		g.audio.sfx("menu", 0.0)
		return
	ask = "comprar"
	_beep()

func _confirm() -> void:
	var what := ask
	ask = ""
	if what == "apagar":
		Save.erase(slot_i)
		_read_slots()
		g.wear_saved()
		_say("ESPAÇO %d LIMPO" % (slot_i + 1))
		_beep()
	elif screen == "armas":
		var kind: String = Armas.ORDER[arm_i]
		if Save.buy("weapons", kind, int(Armas.INFO[kind]["price"])):
			Save.data["weapon"] = kind
			Save.store()
			_say("COMPROU! JÁ ESTÁ NA MÃO DELA.")
			g.audio.sfx("energia", 0.0)
	elif Save.buy("outfits", _outfit()[0], int(_outfit()[2])):
		_wear(_outfit()[0])
		_say("COMPROU! JÁ ESTÁ VESTIDA.")
		g.audio.sfx("energia", 0.0)

## Linhas da aba neon: roupa clássica, depois [personagem, peça], luz.
func _neon_rows() -> Array:
	var rows: Array = [["festa", 0]]
	for who in ["isis", "flor"]:
		for i in Outfit.PARTS[who].size():
			rows.append([who, i])
		rows.append([who, -1])
	rows.append(["luz", 0])
	return rows

func _neon(ok: bool, back: bool, move: Vector2i, turn: int) -> void:
	var rows := _neon_rows()
	var row: Array = rows[neon_i]
	if back:
		_leave()
	elif turn != 0 or (row[0] == "festa" and move.x != 0):
		_go_tab(tab + (turn if turn != 0 else move.x))
	elif move.y != 0:
		neon_i = posmod(neon_i + move.y, rows.size())
		_beep()
	elif ok or move.x != 0:
		if row[0] == "festa":
			_wear("")
			_say("VESTIDO DE FESTA")
			return
		if row[0] == "luz":
			Settings.light = posmod(Settings.light + (move.x if move.x != 0 else 1), Outfit.LIGHTS.size())
		elif row[1] < 0:
			# Liga tudo; se já está tudo ligado, volta para a roupa de sempre.
			var all_on := true
			for i in Outfit.PARTS[row[0]].size():
				all_on = all_on and Outfit.is_on(row[0], i)
			Outfit.set_all(row[0], not all_on)
		else:
			Outfit.toggle(row[0], row[1])
		_beep(true)
		g.dress()

func _read_slots() -> void:
	slots.clear()
	for i in Save.SLOTS:
		slots.append(Save.peek(i))

func _slots(ok: bool, back: bool, move: Vector2i, extra: bool) -> void:
	if back:
		screen = ""
		_beep()
	elif move.y != 0:
		slot_i = posmod(slot_i + move.y, Save.SLOTS)
		_beep()
	elif extra and not slots[slot_i].is_empty():
		ask = "apagar"
		_beep()
	elif ok:
		g.save_now()
		Save.use(slot_i)
		Settings.slot = slot_i
		Settings.save()
		g.wear_saved()
		screen = ""
		main_i = 0
		_beep(true)

# --- demonstração dos combos -------------------------------------------------

func _restart_demo() -> void:
	demo_t = 0.0
	demo_c = 0
	demo_k = 0
	g.player.equip(Armas.ORDER[arm_i])
	g.player.set_state(Actor.State.IDLE, "idle")

## A Isis mostra sozinha cada combo da lista, um de cada vez, com um respiro entre eles.
func demo_pad(delta: float) -> Dictionary:
	var p: Player = g.player
	var pad := {"dir": Vector2.ZERO, "attack": false, "strong": false}
	demo_t += delta
	if demo_t < 0.7:
		return pad
	var combo: String = Armas.INFO[Armas.ORDER[arm_i]]["combos"][demo_c][0]
	var free := p.state == Actor.State.IDLE
	if demo_k < combo.length():
		var f := p.frame_index()
		var due := free if demo_k == 0 else (free or (p.state == Actor.State.ATTACK and f >= int(p.move.get("cancel", 0)) - 1))
		if due and p.buf == "":
			pad["attack" if combo[demo_k] == "M" else "strong"] = true
			demo_k += 1
			demo_gap = 0.0
	elif free:
		demo_gap += delta
		if demo_gap > 0.6:
			demo_gap = 0.0
			demo_k = 0
			demo_c = (demo_c + 1) % (Armas.INFO[Armas.ORDER[arm_i]]["combos"] as Array).size()
	return pad

var demo_gap: float = 0.0

# --- desenho -------------------------------------------------------------------

func draw() -> void:
	match screen:
		"":
			_draw_main()
		"mapa":
			_draw_map()
		"armas":
			_draw_arms()
		"roupas":
			_draw_outfits()
		"salvos":
			_draw_slots()
		"ajuda":
			h._draw_help()

## Moedas guardadas, com o ícone girando devagar.
func _wallet(right: float, y: float, n: int, color: Color = Hud.GOLD) -> void:
	var text := str(n)
	var w := PixelFont.width(text)
	PixelFont.draw(h, Vector2(right - w, y), text, color)
	_coin(Vector2(right - w - 24, y - 6))

func _coin(at: Vector2) -> void:
	h.draw_texture_rect_region(h.coin, Rect2(at, Vector2(24, 24)), Rect2((int(h.clock * 7.0) % 8) * 24, 0, 24, 24))

func _draw_main() -> void:
	h._dim(0.55)
	var bob := roundf(sin(h.clock * 2.0) * 2.0)
	h.draw_texture(h.logo, Vector2(90, 6 + bob))
	PixelFont.centered(h, 115, "ISIS E MARIA FLOR CONTRA OS ZUMBIS FOFINHOS", Color("ffd0e2"))
	h._box(Rect2(176, 131, 128, 112), PANEL, Hud.CREAM)
	for i in MAIN.size():
		var y := 134 + i * 15.5
		y = floorf(y)
		var on := i == main_i
		if on:
			h.draw_rect(Rect2(180, y, 120, 14), Hud.PINK)
		PixelFont.draw(h, Vector2(200, y), MAIN[i], Hud.GOLD if on else Hud.CREAM)
	_wallet(474, 10, int(Save.data["wallet"]))
	PixelFont.centered(h, 251, "%s ESCOLHE   %s: PAUSA E VOLUME" % [g.label("attack"), g.label("pause")], SOFT)

func _side_panel(title: String) -> void:
	h.draw_rect(Rect2(X0 + 2, 0, Hud.W, Hud.H), Color(Hud.INK, 0.92))
	h.draw_rect(Rect2(X0, 0, 2, Hud.H), Hud.CREAM)
	PixelFont.draw(h, Vector2(X0 + 14, 6), title, Hud.GOLD, 2)
	_wallet(472, 12, int(Save.data["wallet"]))

func _foot(hint: String) -> void:
	if ask != "":
		var q := "APAGAR ESTE JOGO SALVO?" if ask == "apagar" else "COMPRAR?"
		var r := Rect2(150, 88, 180, 44)
		if ask == "comprar":
			var price: int = Armas.INFO[Armas.ORDER[arm_i]]["price"] if screen == "armas" else _outfit()[2]
			q = "COMPRAR POR %d MOEDAS?" % price
			r = Rect2(X0 + 34, 170, 200, 44)
		h._box(r, Hud.PINK, Hud.GOLD)
		_mid(r, 5, q, Hud.CREAM)
		_mid(r, 24, "%s: SIM   %s: NÃO" % [g.label("attack"), g.label("strong")], Hud.GOLD)
	elif note_t > 0.0:
		PixelFont.draw(h, Vector2(X0 + 14, 254), note, Hud.GOLD)
	else:
		PixelFont.draw(h, Vector2(X0 + 14, 254), hint, SOFT)

func _mid(r: Rect2, y: float, text: String, color: Color) -> void:
	PixelFont.draw(h, r.position + Vector2(floorf((r.size.x - PixelFont.width(text)) * 0.5), y), text, color)

func _draw_arms() -> void:
	_side_panel("ARMAS")
	for i in Armas.ORDER.size():
		var kind: String = Armas.ORDER[i]
		var info: Dictionary = Armas.INFO[kind]
		var y := 30.0 + i * 17
		var on := i == arm_i
		var mine: bool = kind in Save.data["weapons"]
		if on:
			h.draw_rect(Rect2(X0 + 8, y, 254, 17), Color("5a3a78"))
		PixelFont.draw(h, Vector2(X0 + 14, y + 3), info["name"], Hud.GOLD if on else (Hud.CREAM if mine else SOFT))
		if Save.data["weapon"] == kind:
			_right(y + 3, "USANDO", Hud.TEAL)
		elif mine:
			_right(y + 3, "É SUA", SOFT)
		else:
			_wallet(470, y + 3, info["price"], Hud.GOLD if int(Save.data["wallet"]) >= int(info["price"]) else Hud.CORAL)
	var now: Dictionary = Armas.INFO[Armas.ORDER[arm_i]]
	PixelFont.draw(h, Vector2(X0 + 14, 154), now["text"], Color("ffd0e2"))
	var combos: Array = now["combos"]
	for i in combos.size():
		var y := 171.0 + i * 16
		var x := X0 + 14
		if i == demo_c:
			h.draw_rect(Rect2(X0 + 8, y - 1, 254, 15), Color("43324c"))
		for c in str(combos[i][0]):
			_key(Vector2(x, y), c == "F")
			x += 15
		PixelFont.draw(h, Vector2(X0 + 64, y + 1), combos[i][1], Hud.GOLD if i == demo_c else Hud.CREAM)
	_key(Vector2(8, 8), false)
	PixelFont.draw(h, Vector2(24, 9), g.label("attack") + " MÉDIO", Hud.CREAM)
	_key(Vector2(8, 24), true)
	PixelFont.draw(h, Vector2(24, 25), g.label("strong") + " FORTE", Hud.CREAM)
	h._box(Rect2(138, 8, 66, 66), Color("5a3a78"), Hud.GOLD)
	h.draw_texture_rect_region(icons, Rect2(139, 9, 64, 64), Rect2(arm_i * 64, 0, 64, 64))
	_foot("%s: USAR OU COMPRAR   %s: VOLTAR" % [g.label("attack"), g.label("strong")])

func _right(y: float, text: String, color: Color) -> void:
	PixelFont.draw(h, Vector2(470 - PixelFont.width(text), y), text, color)

## Botão desenhado: rosa é o médio, laranja é o forte.
func _key(at: Vector2, strong: bool) -> void:
	h.draw_rect(Rect2(at, Vector2(13, 13)), Hud.INK)
	h.draw_rect(Rect2(at + Vector2(1, 1), Vector2(11, 11)), Color("e08a2e") if strong else Hud.PINK)
	h.draw_rect(Rect2(at + Vector2(1, 1), Vector2(11, 2)), Color("ffc07a") if strong else Color("f08ab4"))
	PixelFont.draw(h, at + Vector2(4, 1), "F" if strong else "M", Hud.CREAM)

func _draw_outfits() -> void:
	_side_panel("ROUPAS")
	for i in TABS.size():
		var r := Rect2(X0 + 14 + i * 82, 28, 78, 15)
		h.draw_rect(r, Hud.PINK if i == tab else Color("43324c"))
		PixelFont.draw(h, Vector2(r.position.x + 39 - PixelFont.width(TABS[i]) / 2, 30), TABS[i], Hud.GOLD if i == tab else SOFT)
	if tab == 2:
		_draw_neon()
		_foot("%s: TROCAR   %s: VOLTAR" % [g.label("attack"), g.label("strong")])
		return
	for i in Loja.HALF:
		var o: Array = Loja.OUTFITS[tab * Loja.HALF + i]
		var at := Vector2(X0 + 14 + (i % COLS) * 50, 49 + (i / COLS) * 57)
		var on := i == out_i
		var mine: bool = o[0] in Save.data["outfits"]
		var worn: bool = Save.data["outfit"] == o[0]
		h.draw_rect(Rect2(at - Vector2(2, 2), Vector2(50, 57)), Hud.GOLD if on else (Hud.TEAL if worn else Hud.INK))
		h.draw_rect(Rect2(at, Vector2(46, 53)), Color("5a3a78") if on else (Color("3a3560") if tab == 1 else Color("4a3558")))
		var n := tab * Loja.HALF + i + 1
		h.draw_texture_rect_region(vitrine, Rect2(at, Vector2(46, 53)), Rect2((n % 8) * 46, (n / 8) * 53, 46, 53))
		if worn:
			_tag(at, "USANDO", Hud.TEAL)
		elif not mine:
			_tag(at, str(o[2]), Hud.GOLD if int(Save.data["wallet"]) >= int(o[2]) else Hud.CORAL)
	var now := _outfit()
	PixelFont.draw(h, Vector2(X0 + 14, 224), now[1], Hud.GOLD, 2)
	if now[0] in Save.data["outfits"]:
		_right(240, "É DELA", Hud.TEAL)
	else:
		_wallet(470, 240, now[2])
	_foot("%s: VESTIR OU COMPRAR   %s: VOLTAR" % [g.label("attack"), g.label("strong")])

func _tag(at: Vector2, text: String, color: Color) -> void:
	var w := PixelFont.width(text) + 5.0
	h.draw_rect(Rect2(at + Vector2(46 - w, 42), Vector2(w, 11)), Color(Hud.INK, 0.9))
	PixelFont.draw(h, at + Vector2(49 - w, 41), text, color, 1, false)

func _draw_neon() -> void:
	var rows := _neon_rows()
	var y := 48
	var last := ""
	for i in rows.size():
		var row: Array = rows[i]
		var who: String = row[0]
		if Outfit.PARTS.has(who) and who != last:
			PixelFont.draw(h, Vector2(X0 + 14, y), Outfit.NAMES[who], Hud.TEAL)
			y += 13
		last = who
		var on := i == neon_i
		var color := Hud.GOLD if on else Hud.CREAM
		if on:
			h.draw_rect(Rect2(X0 + 10, y - 1, 250, 13), Color("5a3a78"))
		var x := X0 + 28
		if who == "festa":
			PixelFont.draw(h, Vector2(x, y), "USAR O VESTIDO DE FESTA", color)
			if Save.data["outfit"] == "":
				_right(y, "USANDO", Hud.TEAL)
		elif who == "luz":
			PixelFont.draw(h, Vector2(x, y), "COR DA LUZ", color)
			h.draw_rect(Rect2(392, y + 1, 12, 10), Hud.INK)
			h.draw_rect(Rect2(393, y + 2, 10, 8), Outfit.light())
			PixelFont.draw(h, Vector2(410, y), str(Outfit.LIGHTS[Settings.light][0]), color)
		elif row[1] < 0:
			PixelFont.draw(h, Vector2(x, y), "TUDO NEON OU TUDO NORMAL", color)
		else:
			PixelFont.draw(h, Vector2(x, y), str(Outfit.PARTS[who][row[1]]), color)
			var neon := Outfit.is_on(who, row[1])
			PixelFont.draw(h, Vector2(410, y), "NEON" if neon else "NORMAL", Outfit.light() if neon else SOFT)
		y += 13

func _draw_map() -> void:
	h._dim(0.82)
	PixelFont.centered(h, 8, "ONDE COMEÇAR?", Hud.GOLD, 2)
	_wallet(474, 12, int(Save.data["wallet"]))
	var open := int(Save.data["places"])
	for i in Caminho.LIST.size():
		var at := _spot(i)
		# O caminho entre os lugares: pontinhos claros até onde ela já chegou.
		if i + 1 < Caminho.LIST.size():
			var to := _spot(i + 1)
			var lit := Hud.GOLD if i + 1 < open else Color("5a4a6c")
			if i % COLS < COLS - 1:
				for k in 2:
					h.draw_rect(Rect2(at + Vector2(83 + k * 4, 22), Vector2(2, 2)), lit)
			else:
				for k in 4:
					h.draw_rect(Rect2(at + Vector2(39, 50 + k * 5), Vector2(2, 2)), lit)
	for i in Caminho.LIST.size():
		var at := _spot(i)
		var on := i == map_i
		h.draw_rect(Rect2(at - Vector2(3, 3), Vector2(86, 52)), Hud.INK)
		h.draw_rect(Rect2(at - Vector2(2, 2), Vector2(84, 50)), Hud.GOLD if on else (Hud.CREAM if i < open else Color("5a4a6c")))
		if i < open:
			h.draw_texture_rect_region(thumbs, Rect2(at, Vector2(80, 46)), Rect2(i * 80, 0, 80, 46), Color.WHITE if on else Color(0.8, 0.78, 0.86))
		else:
			h.draw_rect(Rect2(at, Vector2(80, 46)), PANEL)
			PixelFont.draw(h, at + Vector2(35, 13), "?", Color("7a6a8c"), 2)
		if resumes(i):
			h.draw_texture_rect_region(h.portraits, Rect2(at + Vector2(57, 23), Vector2(24, 24)), Rect2(48, 0, 48, 48))
	var known := map_i < open
	PixelFont.centered(h, 180, str(Caminho.LIST[map_i][0]) if known else "???", Hud.GOLD if known else SOFT, 2)
	var what := "CONTINUAR DAQUI, COM TUDO QUE ELA TINHA" if resumes(map_i) else "PARTIDA NOVA A PARTIR DAQUI"
	if not known:
		what = "CHEGUE LÁ JOGANDO PARA ABRIR"
	PixelFont.centered(h, 206, what, Hud.TEAL if resumes(map_i) else Hud.CREAM)
	if int(Save.data["best"]) > 0:
		PixelFont.centered(h, 224, "RECORDE %06d   FASE VENCIDA %dX" % [int(Save.data["best"]), int(Save.data["clears"])], Color("ffd0e2"))
	PixelFont.centered(h, 250, "%s: JOGAR   %s: VOLTAR" % [g.label("attack"), g.label("strong")], SOFT)

## Os lugares vão em ziguezague: a segunda fileira volta da direita para a esquerda no desenho do caminho.
func _spot(i: int) -> Vector2:
	return Vector2(24 + (i % COLS) * 88, 40 + (i / COLS) * 72)

func _draw_slots() -> void:
	h._dim(0.82)
	PixelFont.centered(h, 12, "JOGO SALVO", Hud.GOLD, 2)
	for i in Save.SLOTS:
		var d: Dictionary = slots[i]
		var r := Rect2(80, 44 + i * 62, 320, 52)
		h._box(r, Color("5a3a78") if i == slot_i else PANEL, Hud.GOLD if i == slot_i else Hud.CREAM)
		PixelFont.draw(h, r.position + Vector2(10, 14), str(i + 1), Hud.GOLD, 2)
		if d.is_empty():
			PixelFont.draw(h, r.position + Vector2(40, 20), "VAZIO: COMEÇAR UM JOGO NOVO", SOFT)
			continue
		var n := Loja.row(d["outfit"])
		h.draw_texture_rect_region(vitrine, Rect2(r.position + Vector2(32, 0), Vector2(46, 52)), Rect2((n % 8) * 46, (n / 8) * 53, 46, 52))
		var at := int(d["run"].get("at", 0))
		PixelFont.draw(h, r.position + Vector2(88, 5), str(Caminho.LIST[at][0]), Hud.CREAM)
		PixelFont.draw(h, r.position + Vector2(88, 20), "%d ARMAS   %d ROUPAS" % [d["weapons"].size(), d["outfits"].size()], Color("ffd0e2"))
		PixelFont.draw(h, r.position + Vector2(88, 35), "FASE VENCIDA %dX   %d:%02d H" % [int(d["clears"]), int(d["time"]) / 3600, int(d["time"]) / 60 % 60], SOFT)
		var w := PixelFont.width(str(int(d["wallet"])))
		PixelFont.draw(h, r.position + Vector2(310 - w, 5), str(int(d["wallet"])), Hud.GOLD)
		_coin(r.position + Vector2(289 - w, -1))
		if i == Save.slot:
			PixelFont.draw(h, r.position + Vector2(310 - PixelFont.width("ABERTO"), 35), "ABERTO", Hud.TEAL)
	PixelFont.centered(h, 234, note if note_t > 0.0 else "O JOGO SALVA SOZINHO NOS PONTOS E NAS COMPRAS", Hud.GOLD if note_t > 0.0 else Hud.CREAM)
	PixelFont.centered(h, 251, "%s: USAR   %s: APAGAR   %s: VOLTAR" % [g.label("attack"), g.label("toy"), g.label("strong")], SOFT)
	if ask == "apagar":
		_foot("")
