class_name Hud
extends Control
## Desenha título, barras, frutas, brinquedo, falas e telas finais com a fonte própria. Tela de 480x270.

const CREAM := Color("fff3d1")
const GOLD := Color("ffd766")
const CORAL := Color("e0544c")
const TEAL := Color("5cc9a7")
const PINK := Color("c94f86")
const INK := Color("24143a")
const W := 480.0
const H := 270.0

var game: Node2D
var portraits: Texture2D
var arrow: Texture2D
var fruits: Texture2D
var toys: Texture2D
var logo: Texture2D
var coin: Texture2D
var star: Texture2D
var factory: Texture2D
var factory_window: Texture2D
var clock: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portraits = Sheets.texture("portraits")
	arrow = Sheets.texture("ui_vai")
	fruits = Sheets.texture("frutas")
	toys = Sheets.texture("brinquedos")
	logo = Sheets.texture("logo")
	coin = load("res://assets/stage/moeda.png")
	star = load("res://assets/stage/estrela.png")
	factory = load("res://assets/stage/fabrica.png")
	factory_window = load("res://assets/stage/fabrica_janela.png")

## Vida e pontos com reação: um rastro claro mostra o dano que acabou de entrar e o placar dá um pulinho.
var hp_trail: float = 1.0
var boss_trail: float = 1.0
var score_seen: int = 0
var score_pop: float = 0.0
var hurt_pop: float = 0.0
var hp_seen: int = 0

func _process(delta: float) -> void:
	clock += delta
	if game == null or game.player == null:
		return
	var ratio: float = float(game.player.hp) / float(game.player.max_hp)
	if game.player.hp < hp_seen:
		hurt_pop = 0.35
	hp_seen = game.player.hp
	hp_trail = ratio if ratio > hp_trail else move_toward(hp_trail, ratio, delta * 0.45)
	if game.score != score_seen:
		score_pop = 0.25 if game.score > score_seen else 0.0
		score_seen = game.score
	score_pop = maxf(score_pop - delta, 0.0)
	hurt_pop = maxf(hurt_pop - delta, 0.0)
	var b: Enemy = game.boss()
	var br: float = float(b.hp) / float(b.max_hp) if b != null else 1.0
	boss_trail = br if br > boss_trail else move_toward(boss_trail, br, delta * 0.3)

# --- pausa: volume e controle ---------------------------------------------

const MENU := ["CONTINUAR", "MÚSICA", "EFEITOS", "VOZES", "CONFIGURAR CONTROLE", "CONTROLE PADRÃO", "SAIR DO JOGO"]
## Ordem em que a configuração pede os botões, com o nome mostrado na tela.
const REMAP := [["attack", "GOLPE MÉDIO"], ["strong", "GOLPE FORTE"], ["jump", "PULAR"], ["toy", "BRINQUEDO"], ["special", "ESPECIAL"], ["run", "ESQUIVAR E CORRER"], ["pause", "PAUSA"]]

var menu_i: int = 0
var remap_i: int = -1
var remap_new: Dictionary = {}

func open_menu() -> void:
	menu_i = 0
	remap_i = -1
	queue_redraw()

func _close_menu() -> void:
	Settings.save()
	get_tree().paused = false

# --- menu principal e roupas ----------------------------------------------

const MAIN := ["JOGAR", "ROUPAS", "COMO JOGAR", "OPÇÕES", "SAIR"]

var main_i: int = 0
## Tela aberta por cima do menu principal: "" nenhuma, "roupas" ou "ajuda".
var screen: String = ""
var wear_i: int = 0

## Linhas da tela de roupas: [personagem, peça] para cada peça, depois luz e voltar.
func _wear_rows() -> Array:
	var rows: Array = []
	for who in ["isis", "flor"]:
		for i in Outfit.PARTS[who].size():
			rows.append([who, i])
		rows.append([who, -1])
	rows.append(["luz", 0])
	rows.append(["voltar", 0])
	return rows

func _title_input(event: InputEvent) -> bool:
	var ok := event.is_action_pressed("attack") or event.is_action_pressed("jump")
	var up := event.is_action_pressed("move_up")
	var down := event.is_action_pressed("move_down")
	var side := 0
	if event.is_action_pressed("move_right"):
		side = 1
	elif event.is_action_pressed("move_left"):
		side = -1
	if not (ok or up or down or side != 0 or event.is_action_pressed("strong")):
		return false
	if screen == "ajuda":
		screen = ""
		game.audio.sfx("menu", 0.0)
	elif screen == "roupas":
		var rows := _wear_rows()
		if up or down:
			wear_i = posmod(wear_i + (1 if down else -1), rows.size())
			game.audio.sfx("menu", 0.0)
		elif event.is_action_pressed("strong"):
			_leave_wardrobe()
		elif ok or side != 0:
			var row: Array = rows[wear_i]
			match row[0]:
				"voltar":
					_leave_wardrobe()
				"luz":
					Settings.light = posmod(Settings.light + (side if side != 0 else 1), Outfit.LIGHTS.size())
				_:
					if row[1] < 0:
						# Liga tudo; se já está tudo ligado, volta para a roupa de sempre.
						var all_on := true
						for i in Outfit.PARTS[row[0]].size():
							all_on = all_on and Outfit.is_on(row[0], i)
						Outfit.set_all(row[0], not all_on)
					else:
						Outfit.toggle(row[0], row[1])
			if screen == "roupas":
				game.audio.sfx("pega", 0.0)
				game.dress()
	elif up or down:
		main_i = posmod(main_i + (1 if down else -1), MAIN.size())
		game.audio.sfx("menu", 0.0)
	elif ok:
		match main_i:
			0:
				game.start_game()
			1:
				screen = "roupas"
				wear_i = 0
				game.show_wardrobe(true)
			2:
				screen = "ajuda"
			3:
				get_tree().paused = true
				open_menu()
			4:
				Settings.save()
				get_tree().quit()
		game.audio.sfx("pega", 0.0)
	return true

func _leave_wardrobe() -> void:
	screen = ""
	Settings.save()
	game.show_wardrobe(false)
	game.audio.sfx("menu", 0.0)

func _input(event: InputEvent) -> void:
	if not get_tree().paused:
		if game.mode == 0:
			game._input(event)      # quem aperta primeiro decide as dicas: teclado ou controle
		if game.mode == 0 and _title_input(event):
			get_viewport().set_input_as_handled()
			queue_redraw()
		return
	if remap_i >= 0:
		_remap_input(event)
	elif event.is_action_pressed("pause"):
		_close_menu()
	elif event.is_action_pressed("move_up"):
		menu_i = posmod(menu_i - 1, MENU.size())
		game.audio.sfx("menu", 0.0)
	elif event.is_action_pressed("move_down"):
		menu_i = posmod(menu_i + 1, MENU.size())
		game.audio.sfx("menu", 0.0)
	elif event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		_turn(1 if event.is_action_pressed("move_right") else -1)
	elif event.is_action_pressed("attack") or event.is_action_pressed("jump"):
		match menu_i:
			0:
				_close_menu()
			1, 2, 3:
				_turn(1)
			4:
				remap_i = 0
				remap_new = {}
			5:
				Settings.pad = {}
				game._setup_input()
				Settings.save()
				game.audio.sfx("pega", 0.0)
			6:
				Settings.save()
				get_tree().quit()
	else:
		return
	get_viewport().set_input_as_handled()
	queue_redraw()

func _turn(step: int) -> void:
	if menu_i == 1:
		Settings.music = clampi(Settings.music + step, 0, Settings.STEPS)
	elif menu_i == 2:
		Settings.sfx = clampi(Settings.sfx + step, 0, Settings.STEPS)
	elif menu_i == 3:
		Settings.voice = clampi(Settings.voice + step, 0, Settings.STEPS)
	else:
		return
	game.audio.apply_volume()
	if menu_i == 2:
		game.audio.sfx("soco", 0.0)
	elif menu_i == 3:
		game.audio.say("outros", "b_curado", 1.0, 0.0, true)

## Cada botão apertado no controle vira o botão da ação pedida. Esc desiste.
func _remap_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		remap_i = -1
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index in remap_new.values() or event.button_index in game.PAD_MOVES.values():
			return               # esse botão já tem dono
		remap_new[REMAP[remap_i][0]] = event.button_index
		remap_i += 1
		if remap_i >= REMAP.size():
			remap_i = -1
			Settings.pad = remap_new
			Settings.save()
			game._setup_input()
			game.audio.sfx("pega", 0.0)

func _draw_menu() -> void:
	_dim(0.7)
	_box(Rect2(120, 34, 240, 204), Color("2b2036"), CREAM)
	if remap_i >= 0:
		PixelFont.centered(self, 52, "CONFIGURAR CONTROLE", GOLD, 2)
		PixelFont.centered(self, 100, "APERTE NO CONTROLE O BOTÃO PARA:", CREAM)
		PixelFont.centered(self, 124, REMAP[remap_i][1], GOLD, 2)
		PixelFont.centered(self, 170, "%d DE %d" % [remap_i + 1, REMAP.size()], TEAL)
		PixelFont.centered(self, 200, "ESC: DESISTIR", CREAM)
		return
	PixelFont.centered(self, 40, "PAUSA", GOLD, 3)
	for i in MENU.size():
		var y := 78 + i * 18
		var on := i == menu_i
		var color := GOLD if on else CREAM
		if on:
			PixelFont.draw(self, Vector2(134, y), ">", GOLD)
		PixelFont.draw(self, Vector2(146, y), MENU[i], color)
		if i >= 1 and i <= 3:
			var level: int = [Settings.music, Settings.sfx, Settings.voice][i - 1]
			for k in Settings.STEPS:
				draw_rect(Rect2(232 + k * 11, y + 2, 9, 8), color if k < level else Color("43324c"))
	var pads := Input.get_connected_joypads()
	var who := "SEM CONTROLE LIGADO" if pads.is_empty() else Input.get_joy_name(pads[0]).to_upper().left(34)
	PixelFont.centered(self, 208, who, TEAL)
	PixelFont.centered(self, 222, "CIMA E BAIXO ESCOLHEM, LADOS MUDAM O VOLUME", Color("7a6a8c"))

## Pisca devagar de propósito: nada de piscadas rápidas na tela.
func _blink(rate: float = 2.0) -> bool:
	return int(clock * rate) % 2 == 0

func _box(r: Rect2, fill: Color, edge: Color) -> void:
	draw_rect(r.grow(2), INK)
	draw_rect(r.grow(1), edge)
	draw_rect(r, fill)

func _bar(pos: Vector2, w: float, h: float, ratio: float, color: Color) -> void:
	draw_rect(Rect2(pos - Vector2(2, 2), Vector2(w + 4, h + 4)), INK)
	draw_rect(Rect2(pos - Vector2(1, 1), Vector2(w + 2, h + 2)), CREAM)
	draw_rect(Rect2(pos, Vector2(w, h)), Color("43324c"))
	var fill := ceilf(w * clampf(ratio, 0.0, 1.0))
	draw_rect(Rect2(pos, Vector2(fill, h)), color)
	draw_rect(Rect2(pos, Vector2(fill, 2)), color.lightened(0.4))

func _portrait(i: int, pos: Vector2) -> void:
	draw_texture_rect_region(portraits, Rect2(pos, Vector2(48, 48)), Rect2(i * 48, 0, 48, 48))

func _dim(a: float) -> void:
	draw_rect(Rect2(0, 0, W, H), Color(INK, a))

func _draw() -> void:
	match game.mode:
		0:
			_draw_title()
		1:
			_draw_talk()
		2:
			_draw_status()
		4:
			_draw_clear()
		5:
			_dim(0.75)
			PixelFont.centered(self, 80, "QUE SONO...", CORAL, 3)
			PixelFont.centered(self, 130, "A ISIS E A MARIA FLOR PRECISAM DESCANSAR", CREAM)
			if _blink():
				PixelFont.centered(self, 160, game.label("attack") + " PARA CONTINUAR DAQUI", GOLD)
	if get_tree().paused:
		_draw_menu()
	elif game.banner_t > 0.0 and game.mode != 1:
		# O aviso desce e some com suavidade, em vez de aparecer e sumir de uma vez.
		var w := PixelFont.width(game.banner) + 20.0
		var come := smoothstep(0.0, 0.16, game.banner_age)
		var k := minf(come, smoothstep(0.0, 0.3, game.banner_t))
		var r := Rect2((W - w) * 0.5, 60.0 - roundf(5.0 * (1.0 - come)), w, 17)
		draw_rect(r.grow(2), Color(INK, k))
		draw_rect(r.grow(1), Color(CREAM, k))
		draw_rect(r, Color(PINK, k))
		PixelFont.centered(self, r.position.y + 2.0, game.banner, Color(CREAM, k))

func _draw_title() -> void:
	if screen == "roupas":
		_draw_wardrobe()
		return
	_dim(0.55)
	if screen == "ajuda":
		_draw_help()
		return
	var bob := roundf(sin(clock * 2.0) * 2.0)
	draw_texture(logo, Vector2(90, 14 + bob))
	PixelFont.centered(self, 124, "ISIS E MARIA FLOR CONTRA OS ZUMBIS FOFINHOS", Color("ffd0e2"))
	_box(Rect2(176, 142, 128, 94), Color("2b2036"), CREAM)
	for i in MAIN.size():
		var y := 148 + i * 17
		var on := i == main_i
		if on:
			draw_rect(Rect2(180, y - 1, 120, 15), PINK)
			PixelFont.draw(self, Vector2(186, y), ">", GOLD)
		PixelFont.draw(self, Vector2(200, y), MAIN[i], GOLD if on else CREAM)
	PixelFont.centered(self, 246, "%s ESCOLHE   %s: PAUSA E VOLUME" % [game.label("attack"), game.label("pause")], Color("b9a8c9"))

func _draw_help() -> void:
	_box(Rect2(70, 24, 340, 222), Color("2b2036"), CREAM)
	PixelFont.centered(self, 30, "COMO JOGAR", GOLD, 2)
	var pad: bool = game.using_pad
	var rows := [
		["DIRECIONAL OU ANALÓGICO" if pad else "WASD OU SETAS", "ANDAR (2 TOQUES OU %s: CORRER)" % game.label("run")],
		[game.label("jump"), "PULAR (SOBE NAS PEÇAS)"],
		[game.label("dodge"), "ESQUIVAR ROLANDO"],
		[game.label("attack"), "GOLPE MÉDIO"],
		[game.label("strong"), "GOLPE FORTE"],
		[game.label("toy"), "USAR O BRINQUEDO"],
		[game.label("toy_prev") + " " + game.label("toy_next"), "TROCAR DE BRINQUEDO"],
		[game.label("special"), "ESPECIAL (10 FRUTAS)"]]
	for i in rows.size():
		var y := 56 + i * 15
		PixelFont.draw(self, Vector2(212 - PixelFont.width(rows[i][0]), y), rows[i][0], GOLD)
		PixelFont.draw(self, Vector2(222, y), rows[i][1], CREAM)
	PixelFont.centered(self, 182, "MISTURE %s E %s: CADA COMBO SAI DIFERENTE!" % [game.label("attack"), game.label("strong")], TEAL)
	PixelFont.centered(self, 200, "A MARIA FLOR AJUDA SOZINHA E UIVA QUANDO APERTA.", TEAL)
	if _blink():
		PixelFont.centered(self, 226, "%s PARA VOLTAR" % game.label("attack"), GOLD)

## Roupas: as duas ficam à esquerda, em tamanho grande, e mudam na hora.
func _draw_wardrobe() -> void:
	draw_rect(Rect2(214, 0, 266, H), Color(INK, 0.88))
	draw_rect(Rect2(212, 0, 2, H), CREAM)
	PixelFont.draw(self, Vector2(228, 8), "ROUPAS", GOLD, 2)
	var rows := _wear_rows()
	var y := 34
	var last := ""
	for i in rows.size():
		var row: Array = rows[i]
		var who: String = row[0]
		if Outfit.PARTS.has(who) and who != last:
			PixelFont.draw(self, Vector2(228, y), Outfit.NAMES[who], TEAL)
			y += 14
		last = who
		if who in ["luz", "voltar"] and last != "x":
			y += 4
		var on := i == wear_i
		var color := GOLD if on else CREAM
		if on:
			draw_rect(Rect2(224, y - 1, 246, 14), Color("5a3a78"))
			PixelFont.draw(self, Vector2(228, y), ">", GOLD)
		if who == "voltar":
			PixelFont.draw(self, Vector2(242, y), "VOLTAR", color)
		elif who == "luz":
			PixelFont.draw(self, Vector2(242, y), "COR DA LUZ", color)
			draw_rect(Rect2(370, y + 1, 12, 10), INK)
			draw_rect(Rect2(371, y + 2, 10, 8), Outfit.light())
			PixelFont.draw(self, Vector2(388, y), str(Outfit.LIGHTS[Settings.light][0]), color)
		elif row[1] < 0:
			PixelFont.draw(self, Vector2(242, y), "TUDO NEON / TUDO NORMAL", color)
		else:
			PixelFont.draw(self, Vector2(242, y), str(Outfit.PARTS[who][row[1]]), color)
			var neon := Outfit.is_on(who, row[1])
			PixelFont.draw(self, Vector2(388, y), "NEON" if neon else "NORMAL", Outfit.light() if neon else Color("b9a8c9"))
		y += 14
	PixelFont.draw(self, Vector2(228, 254), "%s: TROCAR   %s: VOLTAR" % [game.label("attack"), game.label("strong")], Color("b9a8c9"))

func _draw_status() -> void:
	var p: Player = game.player
	draw_rect(Rect2(5, 5, 50, 50), INK)
	draw_rect(Rect2(6, 6, 48, 48), CREAM)
	_portrait(1 if p.is_flor() else 0, Vector2(6, 6))
	PixelFont.draw(self, Vector2(62, 2), "FLOR" if p.is_flor() else "ISIS", CREAM)
	PixelFont.draw(self, Vector2(92, 2), "VIDAS %d" % maxi(game.lives, 0), GOLD)
	var ratio := float(p.hp) / p.max_hp
	# Barra de vida grande, com contorno grosso; o pedaço claro é o dano que acabou de entrar.
	var lp := Vector2(63, 15 + (1 if hurt_pop > 0.25 else 0))
	draw_rect(Rect2(lp - Vector2(3, 3), Vector2(140, 17)), INK)
	draw_rect(Rect2(lp - Vector2(2, 2), Vector2(138, 15)), GOLD if hurt_pop <= 0.0 else CREAM)
	draw_rect(Rect2(lp - Vector2(1, 1), Vector2(136, 13)), INK)
	draw_rect(Rect2(lp, Vector2(134, 11)), Color("43324c"))
	draw_rect(Rect2(lp, Vector2(ceilf(134 * hp_trail), 11)), Color("f4e9d0"))
	var lc := TEAL if ratio > 0.3 else CORAL
	draw_rect(Rect2(lp, Vector2(ceilf(134 * ratio), 11)), lc)
	draw_rect(Rect2(lp, Vector2(ceilf(134 * ratio), 3)), lc.lightened(0.4))
	# Energia das frutas: cada fruta pega acende uma casa.
	var full := p.meter >= Player.METER_MAX
	for i in Player.METER_MAX:
		var at := Vector2(61 + i * 13, 32)
		if i < p.meter:
			var lift := Vector2(0, -1) if full and int(clock * 3.0 + i * 0.5) % 2 == 0 else Vector2.ZERO
			draw_texture_rect_region(fruits, Rect2(at + lift, Vector2(14, 14)), Rect2((i % 4) * 14, 0, 14, 14))
		else:
			draw_texture_rect_region(fruits, Rect2(at, Vector2(14, 14)), Rect2((i % 4) * 14, 0, 14, 14), Color(0.1, 0.07, 0.2, 0.75))
	if p.is_flor():
		# Quem joga agora é a Maria Flor: lembra os golpes dela.
		PixelFont.draw(self, Vector2(62, 43), "%s MORDE  %s BOTE  %s UIVO" % [game.label("attack"), game.label("strong"), game.label("special")], GOLD if p.howl_rest <= 0.0 else CREAM)
	elif full:
		PixelFont.draw(self, Vector2(62, 43), game.label("special") + ": ESPECIAL!", GOLD)
	# Brinquedo na mão.
	_box(Rect2(206, 4, 30, 26), Color("2b2036"), CREAM)
	if p.toy == "" and not p.bag.is_empty():
		PixelFont.draw(self, Vector2(242, 2), "MÃOS LIVRES", CREAM)
		PixelFont.draw(self, Vector2(242, 14), "%s %s" % [game.label("toy_prev"), game.label("toy_next")], Color("b9a8c9"))
	if p.toy != "":
		draw_texture_rect_region(toys, Rect2(206, 2, 30, 30), Rect2(int(Player.TOYS[p.toy]["icon"]) * 30, 0, 30, 30))
		PixelFont.draw(self, Vector2(242, 2), str(Player.TOYS[p.toy]["name"]), CREAM)
		if p.armed():
			# Arma: barrinha de durabilidade, que muda de cor perto do fim.
			var d: float = p.durability()
			_bar(Vector2(242, 16), 60, 5, d, TEAL if d > 0.25 else CORAL)
		else:
			PixelFont.draw(self, Vector2(242, 14), "%s   X%d" % [game.label("toy"), p.toy_uses], GOLD)
		# Mochila: os outros brinquedos guardados, em miniatura, com o escolhido marcado.
		if p.bag.size() > 1:
			PixelFont.draw(self, Vector2(206, 34), "%s %s" % [game.label("toy_prev"), game.label("toy_next")], Color("b9a8c9"))
			for i in p.bag.size():
				var at := Vector2(242 + i * 17, 28)
				if i == p.sel:
					draw_rect(Rect2(at + Vector2(0, 2), Vector2(16, 16)), GOLD)
				draw_rect(Rect2(at + Vector2(1, 3), Vector2(14, 14)), Color("2b2036"))
				draw_texture_rect_region(toys, Rect2(at + Vector2(0, 1), Vector2(16, 16)), Rect2(int(Player.TOYS[p.bag[i]["kind"]]["icon"]) * 30, 0, 30, 30))
	else:
		PixelFont.draw(self, Vector2(217, 9), "?", Color("7a6a8c"))
	var pts := "%06d" % game.score
	var pw := PixelFont.width(pts, 2)
	draw_rect(Rect2(W - 10 - pw, 1, pw + 8, 19), Color(INK, 0.7))
	PixelFont.draw(self, Vector2(W - 6 - pw, 2 - (2 if score_pop > 0.12 else 0)), pts, GOLD if score_pop > 0.0 else CREAM, 2)
	var chief: Enemy = game.boss()
	if chief != null:
		_draw_boss(chief)
	elif game.last_enemy_t > 0.0 and is_instance_valid(game.last_enemy):
		var e: Enemy = game.last_enemy
		PixelFont.draw(self, Vector2(W - 6 - PixelFont.width(e.display_name()), 22), e.display_name(), GOLD)
		_bar(Vector2(W - 96, 35), 90, 4, float(e.hp) / e.max_hp, CORAL)
	_draw_progress()
	if game.hits >= 3:
		var n := str(game.hits)
		var pop := 2
		PixelFont.draw(self, Vector2(10, 82), n, GOLD, pop)
		PixelFont.draw(self, Vector2(16 + PixelFont.width(n, pop), 92), "ACERTOS", CREAM)
	if game.go_timer > 0.0 and _blink(1.5):
		draw_texture_rect_region(arrow, Rect2(W - 96, 96, 84, 40), Rect2(0, 0, 84, 40))
	_draw_goal()

## Moedas, estrelas de luz e a tarefa do lugar, sempre no mesmo canto.
func _draw_goal() -> void:
	draw_rect(Rect2(5, 58, 74, 18), Color(INK, 0.6))
	var lift := 2.0 if game.coin_pop > 0.12 else 0.0
	draw_texture_rect_region(coin, Rect2(6, 55 - lift, 24, 24), Rect2((int(clock * 8.0) % 8) * 24, 0, 24, 24))
	PixelFont.draw(self, Vector2(30, 61), "%d/%d" % [game.coin_count % Stage.COINS_FOR_LIFE, Stage.COINS_FOR_LIFE], GOLD if game.coin_pop > 0.0 else CREAM)
	if game.star_count > 0:
		for i in Stage.STAR_TOTAL:
			draw_texture_rect_region(star, Rect2(84 + i * 18, 57, 20, 18), Rect2(0, 0, 40, 36), Color.WHITE if i < game.star_count else Color(0.12, 0.08, 0.22, 0.8))
	if game.goal.is_empty():
		return
	var set_name: String = game.goal["set"]
	var total: int = game.tasks_total(set_name)
	var done: int = game.tasks_done(set_name)
	var text: String = Stage.GOALS[set_name][0]
	var w := roundf((PixelFont.width(text) + 16.0 + total * 14.0) * 0.5) * 2.0         # largura par: letra em meio pixel sai quebrada
	# Na torre o aviso vai para baixo, para não tapar a próxima tampa.
	var y := H - 24.0 if set_name == "poco" else 82.0
	_box(Rect2((W - w) * 0.5, y, w, 16), Color("2b2036"), GOLD)
	PixelFont.draw(self, Vector2((W - w) * 0.5 + 6, y + 2.0), text, CREAM)
	for i in total:
		var at := Vector2((W + w) * 0.5 - 8.0 - (total - i) * 14.0 + 4.0, y + 4.0)
		draw_rect(Rect2(at, Vector2(9, 9)), INK)
		draw_rect(Rect2(at + Vector2(1, 1), Vector2(7, 7)), TEAL if i < done else Color("43324c"))

## Barra grande do chefe embaixo da tela, em três pedaços: um para cada fase de vida.
func _draw_boss(e: Enemy) -> void:
	var w := 300.0
	var x0 := (W - w) * 0.5
	var y := H - 20.0
	var ratio := clampf(float(e.hp) / e.max_hp, 0.0, 1.0)
	var note := "FASE %d DE 3" % (e.phase + 1)
	var note_c := CREAM
	if e.phase_t > 0.0:
		note = "FICOU MAIS BRAVO!" if e.phase == 1 else "ÚLTIMA FASE!"
	elif e.casting > 0.0:
		note = "SOBE NO TANQUE!" if e.kind == "canudo" else "CUIDADO COM O CHÃO!"
	elif e.copy != "":
		note = "COPIOU! MUDE DE GOLPE"
		note_c = CORAL
	elif e.stun_t > 0.0 and e.state == Actor.State.STUN and e.phase >= 2:
		note = "CANSOU: BATE AGORA!"
		note_c = TEAL
	draw_rect(Rect2(x0 - 6, y - 16, w + 12, 32), Color(INK, 0.72))
	PixelFont.draw(self, Vector2(x0, y - 15), e.display_name(), GOLD)
	PixelFont.draw(self, Vector2(x0 + w - PixelFont.width(note), y - 15), note, note_c)
	draw_rect(Rect2(x0 - 3, y - 3, w + 6, 15), INK)
	draw_rect(Rect2(x0 - 2, y - 2, w + 4, 13), CREAM)
	draw_rect(Rect2(x0 - 1, y - 1, w + 2, 11), INK)
	draw_rect(Rect2(x0, y, w, 9), Color("43324c"))
	draw_rect(Rect2(x0, y, ceilf(w * boss_trail), 9), Color("f4e9d0"))
	var c: Color = [CORAL, Color("f0a24a"), Color("e0527a")][e.phase]
	draw_rect(Rect2(x0, y, ceilf(w * ratio), 9), c)
	draw_rect(Rect2(x0, y, ceilf(w * ratio), 3), c.lightened(0.35))
	for i in [1, 2]:
		draw_rect(Rect2(x0 + roundf(w * i / 3.0) - 1, y - 2, 3, 13), INK)

## Caminho da fase no alto da tela: um ponto por área e a carinha da Maria Flor onde as duas estão.
func _draw_progress() -> void:
	var n: int = Stage.WAVES.size()
	var x0 := 376.0
	var w := 96.0
	var y := 60.0
	draw_rect(Rect2(x0 - 54.0, y - 19.0, w + 62.0, 28.0), Color(INK, 0.6))
	PixelFont.draw(self, Vector2(x0 - 8.0 - PixelFont.width("FASE 1"), y - 5.0), "FASE 1", CREAM)
	draw_rect(Rect2(x0 - 1, y - 1, w + 2, 5), INK)
	draw_rect(Rect2(x0, y, w, 3), Color("43324c"))
	var done := clampf(float(game.player.world_x) / Stage.WIDTH, 0.0, 1.0)
	draw_rect(Rect2(x0, y, roundf(w * done), 3), TEAL)
	for i in n:
		var px := x0 + roundf(w * float(Stage.WAVES[i]["cam"] + 160.0) / Stage.WIDTH)
		var cleared: bool = i < game.wave
		draw_rect(Rect2(px - 2, y - 2, 5, 7), INK)
		draw_rect(Rect2(px - 1, y - 1, 3, 5), GOLD if cleared else (CORAL if i == game.wave and game.locked else CREAM))
	var mx := x0 + roundf(w * done)
	draw_texture_rect_region(portraits, Rect2(mx - 7, y - 16, 14, 14), Rect2(48, 0, 48, 48))
	draw_rect(Rect2(mx - 8, y - 17, 16, 1), INK)

func _draw_talk() -> void:
	var line: Array = game.talk[mini(game.talk_i, game.talk.size() - 1)]
	_box(Rect2(30, 12, 420, 60), Color("2b2036"), CREAM)
	_portrait(line[0], Vector2(36, 18))
	PixelFont.draw(self, Vector2(94, 14), line[1], GOLD)
	var shown: String = str(line[2]).substr(0, int(game.talk_chars))
	var y := 28
	for row in _wrap(line[2], 340):
		if shown.is_empty():
			break
		PixelFont.draw(self, Vector2(94, y), shown.substr(0, row.length()), CREAM)
		shown = shown.substr(row.length() + 1)
		y += 13
	if game.talk_chars >= str(line[2]).length() and _blink(3.0):
		draw_colored_polygon(PackedVector2Array([Vector2(432, 62), Vector2(442, 62), Vector2(437, 68)]), GOLD)

func _wrap(text: String, limit: int) -> Array[String]:
	var rows: Array[String] = []
	var row := ""
	for word in text.split(" "):
		var test := word if row.is_empty() else row + " " + word
		if PixelFont.width(test) > limit:
			rows.append(row)
			row = word
		else:
			row = test
	rows.append(row)
	return rows

## Segundos da cena da janela antes de o placar final entrar.
const REVEAL := 8.0

## Fim da fase: a fábrica ao longe, uma janela que acende devagar e a mamãe acenando lá dentro.
func _draw_clear() -> void:
	var t: float = game.mode_t
	var show := clampf(t / 1.2, 0.0, 1.0)
	_dim(show)
	draw_texture(factory, Vector2.ZERO, Color(1, 1, 1, show))
	var lit := smoothstep(1.6, 3.8, t)
	var r := factory_window.get_height()
	var i := int(game.clock * 7.0) % (factory_window.get_width() / r)
	draw_texture_rect_region(factory_window, Rect2(376 - r / 2, 148 - r / 2, r, r), Rect2(i * r, 0, r, r), Color(1, 1, 1, lit))
	draw_texture_rect_region(star, Rect2(406, 88, 40, 36), Rect2(int(game.clock * 6.0) % 6 * 40, 0, 40, 36), Color(1, 1, 1, smoothstep(3.0, 4.4, t)))
	_pose("isis", "win" if t > 4.2 else "idle", Vector2(66, 258), show)
	_pose("flor", "happy" if t > 4.2 else "idle", Vector2(118, 262), show)
	if t < REVEAL:
		if t > 4.2:
			_caption("É A MAMÃE! ELA VIU A GENTE!")
		elif t > 1.4:
			_caption("OLHA! UMA JANELA ACENDEU...")
		return
	_box(Rect2(12, 12, 270, 172), Color("3a2f7a"), CREAM)
	PixelFont.draw(self, Vector2(147 - PixelFont.width("MUITO BEM!") * 3 / 2, 16), "MUITO BEM!", GOLD, 3)
	_mid(58, "O PARQUE ESTÁ LIVRE DOS CAPANGAS.", CREAM)
	_mid(72, "A MAMÃE ESPERA NA FÁBRICA!", CREAM)
	var rows := [["PONTOS", "%06d" % game.score], ["MAIOR SEQUÊNCIA", str(game.best_hits)], ["VISITANTES CURADOS", str(game.rescued)], ["MOEDAS E ESTRELAS", "%d E %d/%d" % [game.coin_count, game.star_count, Stage.STAR_TOTAL]],
		["TEMPO", "%d:%02d" % [int(game.play_time) / 60, int(game.play_time) % 60]]]
	for k in rows.size():
		PixelFont.draw(self, Vector2(40, 90 + k * 13), rows[k][0], TEAL)
		PixelFont.draw(self, Vector2(190, 90 + k * 13), rows[k][1], CREAM)
	_mid(156, "CONTINUA...", GOLD)
	if _blink() and t > REVEAL + 1.2:
		_mid(169, game.label("attack") + " PARA JOGAR DE NOVO", CREAM)

## Texto centrado no quadro do placar final.
func _mid(y: float, text: String, color: Color) -> void:
	PixelFont.draw(self, Vector2(147 - PixelFont.width(text) / 2, y), text, color)

func _caption(text: String) -> void:
	var w := PixelFont.width(text) + 16
	_box(Rect2(150 - w / 2, 24, w, 20), Color("2b2036"), CREAM)
	PixelFont.draw(self, Vector2(158 - w / 2, 28), text, CREAM)

## Desenha uma personagem direto na tela, com o pé em at.
func _pose(sheet: String, anim: String, at: Vector2, a: float) -> void:
	var m := Sheets.meta(sheet)
	var an: Dictionary = m["anims"][anim]
	var f := int(an["start"]) + int(game.clock * float(an["fps"])) % int(an["n"])
	var cell := Vector2(m["w"], m["h"])
	var from := Vector2(f % int(m["cols"]), f / int(m["cols"])) * cell
	draw_texture_rect_region(Sheets.texture(sheet), Rect2(at - Vector2(m["ox"], m["oy"]), cell), Rect2(from, cell), Color(1, 1, 1, a))
