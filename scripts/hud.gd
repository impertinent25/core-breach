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
var back: Texture2D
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
	back = Sheets.texture("costas")
	logo = Sheets.texture("logo")
	coin = load("res://assets/stage/moeda.png")
	star = load("res://assets/stage/estrela.png")
	factory = load("res://assets/stage/fabrica.png")
	factory_window = load("res://assets/stage/fabrica_janela.png")
	telas = Telas.new(self)

## Vida e pontos com reação: um rastro claro mostra o dano que acabou de entrar e o placar dá um pulinho.
var hp_trail: float = 1.0
var boss_trail: float = 1.0
var score_seen: int = 0
var score_pop: float = 0.0
var hurt_pop: float = 0.0
var hp_seen: int = 0

func _process(delta: float) -> void:
	clock += delta
	curtain = maxf(curtain - delta * 1.4, 0.0)
	if game == null or game.player == null:
		return
	telas.tick(delta)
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

const MENU := ["CONTINUAR", "MÚSICA", "EFEITOS", "VOZES", "CONFIGURAR CONTROLE", "CONTROLE PADRÃO", "DIFICULDADE", "CÂMERA", "VOLTAR AO MENU", "SAIR DO JOGO"]
## Ordem em que a configuração pede os botões, com o nome mostrado na tela.
const REMAP := [["attack", "GOLPE MÉDIO"], ["strong", "GOLPE FORTE"], ["jump", "PULAR"], ["toy", "BRINQUEDO"], ["special", "ESPECIAL"], ["run", "ESQUIVAR E CORRER"], ["pause", "PAUSA"]]

var menu_i: int = 0
## Linhas da pausa no quadro atual, para o mouse: [retângulo, índice em MENU].
var menu_hot: Array = []
var remap_i: int = -1
var remap_new: Dictionary = {}

func open_menu() -> void:
	menu_i = 0
	remap_i = -1
	queue_redraw()

func _close_menu() -> void:
	Settings.save()
	get_tree().paused = false

## Menu principal, loja e mapa (ver Telas).
var telas: Telas
## Cortina que abre devagar quando a partida começa no meio da fase.
var curtain: float = 0.0

var held: Dictionary = {}

## Botão apertado agora. O analógico manda muitos eventos seguidos; só o primeiro conta.
func pressed(event: InputEvent, action: String) -> bool:
	if not event is InputEventJoypadMotion:
		return event.is_action_pressed(action)
	if not event.is_action(action):
		return false
	var now := event.is_action_pressed(action)
	var was: bool = held.get(action, false)
	held[action] = now
	return now and not was

## No menu principal a mesma tela serve de Opções: sem voltar nem sair.
func _rows() -> int:
	return MENU.size() - (2 if game.mode == 0 else 0)

## Mouse na pausa: passar por cima escolhe, clicar confirma; na barra de volume, clicar escolhe o nível.
func _menu_mouse(event: InputEventMouse) -> void:
	for spot: Array in menu_hot:
		var r: Rect2 = spot[0]
		if not r.has_point(event.position):
			continue
		if menu_i != spot[1]:
			menu_i = spot[1]
			game.audio.sfx("menu", 0.0)
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if menu_i in [1, 2, 3]:
				var now: int = [Settings.music, Settings.sfx, Settings.voice][menu_i - 1]
				if event.position.x < VOLUME_X - 6.0:
					continue             # clicar no nome não mexe no volume
				_turn(clampi(ceili((event.position.x - VOLUME_X) / 9.0), 0, Settings.STEPS) - now)
			else:
				_menu_ok()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not get_tree().paused:
		if game.mode == 0:
			game._input(event)      # quem aperta primeiro decide as dicas: teclado ou controle
		if game.mode == 0 and telas.input(event):
			get_viewport().set_input_as_handled()
			queue_redraw()
		return
	if remap_i >= 0:
		_remap_input(event)
	elif event is InputEventMouse:
		_menu_mouse(event)
	elif event is InputEventKey and event.pressed and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_menu_ok()               # aqui Enter confirma; Esc e P fecham
	elif event.is_action_pressed("pause") or event.is_action_pressed("special") or event.is_action_pressed("strong"):
		_close_menu()
	elif pressed(event, "move_up"):
		menu_i = posmod(menu_i - 1, _rows())
		game.audio.sfx("menu", 0.0)
	elif pressed(event, "move_down"):
		menu_i = posmod(menu_i + 1, _rows())
		game.audio.sfx("menu", 0.0)
	elif pressed(event, "move_left"):
		_turn(-1)
	elif pressed(event, "move_right"):
		_turn(1)
	elif event.is_action_pressed("attack") or event.is_action_pressed("jump"):
		_menu_ok()
	else:
		return
	get_viewport().set_input_as_handled()
	queue_redraw()

func _menu_ok() -> void:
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
			Settings.relaxed = not Settings.relaxed
		7:
			Settings.still_camera = not Settings.still_camera
		8:
			if game.mode == 0:
				_close_menu()
			else:
				Settings.save()
				game.back_to_menu()
		9:
			Settings.save()
			game.save_now()
			get_tree().quit()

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

const VOLUME_X := 260.0

func _draw_menu() -> void:
	menu_hot.clear()
	_dim(0.6)
	var r := Rect2(110, 20, 260, 232)
	Moldura.frame(self, r, clock)
	if remap_i >= 0:
		PixelFont.centered(self, 40, "CONTROLE", GOLD, 2)
		PixelFont.centered(self, 84, "APERTE O BOTÃO PARA:", CREAM)
		PixelFont.centered(self, 108, REMAP[remap_i][1], GOLD, 2)
		for i in REMAP.size():
			draw_rect(Rect2(180 + i * 18, 150, 12, 12), INK)
			draw_rect(Rect2(181 + i * 18, 151, 10, 10), TEAL if i < remap_i else (GOLD if i == remap_i else Color("4a3a66")))
		var kw := Moldura.key(self, Vector2(190, 200), "ESC", false)
		PixelFont.draw(self, Vector2(196 + kw, 203), "DESISTIR", CREAM)
		return
	var title: bool = game.mode == 0
	PixelFont.centered(self, 23, "OPÇÕES" if title else "PAUSA", GOLD, 2)
	var y := 43.0
	for i in _rows():
		var on := i == menu_i
		var big: bool = i == 0 or i == 8
		var row := Rect2(124, y, 232, 24 if big else 17)
		Moldura.panel(self, row, Color("5a3a78") if on else Color("3a2a50"), Moldura.GOLD if on else Color("7a6494"))
		menu_hot.append([row, i])
		var mid := y + floorf(row.size.y * 0.5)
		if i == 0:
			Moldura.sign(self, "certo" if title else "seta", Vector2(146, mid))
		elif i == 8:
			Moldura.icon(self, "salvos", Vector2(146, mid), true)
		var text := "PRONTO" if title and i == 0 else str(MENU[i])
		if i == 6:
			text += "    " + ("TRANQUILA" if Settings.relaxed else "NORMAL")
		if i == 7:
			text += "    " + ("SEM TREMOR" if Settings.still_camera else "DINÂMICA")
		PixelFont.draw(self, Vector2(168 if big else 132, mid - 6), text, GOLD if on else CREAM)
		if i >= 1 and i <= 3:
			var level: int = [Settings.music, Settings.sfx, Settings.voice][i - 1]
			for k in Settings.STEPS:
				var tall := 4.0 + k
				draw_rect(Rect2(VOLUME_X + k * 9, y + 15 - tall, 7, tall), (GOLD if on else TEAL) if k < level else Color("5a4a6c"))
		y += row.size.y + 2
	var pads := Input.get_connected_joypads()
	var who := "SEM CONTROLE LIGADO" if pads.is_empty() else Input.get_joy_name(pads[0]).to_upper().left(34)
	if title:
		PixelFont.centered(self, 219, who, TEAL)

## Pisca devagar de propósito: nada de piscadas rápidas na tela.
func _blink(rate: float = 2.0) -> bool:
	return int(clock * rate) % 2 == 0

## Botão grande com a tecla de verdade, para as telas entre uma partida e outra.
func _prompt(r: Rect2, action: String, picture: String, text: String) -> void:
	draw_rect(r.grow(5), Color(1.0, 0.85, 0.45, 0.12 + 0.12 * sin(clock * 3.0)))
	Moldura.panel(self, r, Color("2f7a68"), Moldura.GOLD)
	var kw := Moldura.key(self, r.position + Vector2(8, (r.size.y - 16) * 0.5), game.label(action), game.using_pad)
	Moldura.sign(self, picture, r.position + Vector2(kw + 24, r.size.y * 0.5))
	PixelFont.draw(self, r.position + Vector2(kw + 42, r.size.y * 0.5 - 6), text, CREAM)

func _box(r: Rect2, fill: Color, edge: Color) -> void:
	Moldura.panel(self, r, fill, Moldura.GOLD if edge == CREAM else edge)

func _bar(pos: Vector2, w: float, h: float, ratio: float, color: Color) -> void:
	draw_rect(Rect2(pos - Vector2(2, 2), Vector2(w + 4, h + 4)), INK)
	draw_rect(Rect2(pos - Vector2(1, 1), Vector2(w + 2, h + 2)), CREAM)
	draw_rect(Rect2(pos, Vector2(w, h)), Color("43324c"))
	var fill := ceilf(w * clampf(ratio, 0.0, 1.0))
	draw_rect(Rect2(pos, Vector2(fill, h)), color)
	draw_rect(Rect2(pos, Vector2(fill, 2)), color.lightened(0.4))

func _portrait(i: int, pos: Vector2) -> void:
	if i == 0 and Sheets.dressed != "":
		# Com roupa da loja, o retrato sai da própria folha: a cabeça do primeiro quadro.
		var m := Sheets.meta("isis")
		draw_rect(Rect2(pos, Vector2(48, 48)), Color("5a3a78"))
		draw_texture_rect_region(Sheets.texture("isis"), Rect2(pos, Vector2(48, 48)), Rect2(float(m["ox"]) - 24.0, float(m["oy"]) - 74.0, 48, 48))
		return
	draw_texture_rect_region(portraits, Rect2(pos, Vector2(48, 48)), Rect2(i * 48, 0, 48, 48))

func _dim(a: float) -> void:
	draw_rect(Rect2(0, 0, W, H), Color(INK, a))

func _draw() -> void:
	match game.mode:
		0:
			telas.draw()
		1:
			_draw_talk()
		2:
			_draw_status()
		4:
			_draw_clear()
		5:
			_dim(0.6)
			Moldura.frame(self, Rect2(90, 62, 300, 140), clock)
			PixelFont.centered(self, 72, "QUE SONO...", GOLD, 3)
			PixelFont.centered(self, 118, "VAMOS DESCANSAR E TENTAR DE NOVO?", CREAM)
			_prompt(Rect2(165, 150, 150, 28), "attack", "coracao", "DE NOVO!")
	if curtain > 0.0:
		_dim(smoothstep(0.0, 1.0, minf(curtain, 1.0)))
	if get_tree().paused:
		_draw_menu()
	elif game.banner_t > 0.0 and game.mode != 1:
		# O aviso desce e some com suavidade, em vez de aparecer e sumir de uma vez.
		var w := PixelFont.width(game.banner) + 56.0
		var come := smoothstep(0.0, 0.16, game.banner_age)
		var k := minf(come, smoothstep(0.0, 0.3, game.banner_t))
		var r := Rect2(roundf((W - w) * 0.5), 62.0 - roundf(5.0 * (1.0 - come)), w, 18)
		Moldura.panel(self, r, PINK, Moldura.GOLD, k)
		for x in [r.position.x + 13.0, r.end.x - 13.0]:
			Moldura.sign(self, "estrela", Vector2(x, r.position.y + 9.0), Color(1, 1, 1, k))
		PixelFont.centered(self, r.position.y + 3.0, game.banner, Color(CREAM, k))


## Lista de comandos com os botões desenhados, a partir da altura y.
func _draw_controls(y: float) -> void:
	var pad: bool = game.using_pad
	var rows := [["", "ANDAR"], ["jump", "PULAR (2 VEZES: PULO DUPLO)"], ["attack", "BATER"], ["strong", "BATER FORTE"], ["dodge", "ROLAR PARA FUGIR"],
		["run", "CORRER"], ["toy", "USAR O BRINQUEDO"], ["special", "ESPECIAL, COM 10 FRUTAS"]]
	for i in rows.size():
		var at := Vector2(104, y + i * 19)
		if rows[i][0] == "":
			if pad:
				Moldura.key(self, at, "DIRECIONAL", false)
			else:
				for k in 4:
					Moldura.key(self, at + Vector2(k * 16, 0), "WASD"[k], false)
		else:
			Moldura.key(self, at, game.label(rows[i][0]), pad)
			if rows[i][0] == "run":
				PixelFont.draw(self, at + Vector2(46, 3), "SEGURE", Color("b9a8c9"))
		PixelFont.draw(self, Vector2(200, y + 3 + i * 19), rows[i][1], CREAM)
	PixelFont.centered(self, y + 158, "PEGUE MOEDAS PARA COMPRAR ARMAS E ROUPAS!", GOLD)
	PixelFont.centered(self, y + 176, "A MARIA FLOR AJUDA SOZINHA.", TEAL)

func _draw_status() -> void:
	var p: Player = game.player
	_box(Rect2(6, 6, 48, 48), Color("2b2036"), CREAM)
	_portrait(1 if p.is_flor() else 0, Vector2(6, 6))
	PixelFont.draw(self, Vector2(62, 2), "FLOR" if p.is_flor() else "ISIS", CREAM)
	# Um coração por vida; quando são muitas, um coração e o número.
	var lives := maxi(game.lives, 0)
	for i in (lives if lives <= 9 else 1):
		Moldura.heart(self, Vector2(98 + i * 11, 4))
	if lives > 9:
		PixelFont.draw(self, Vector2(109, 2), "X%d" % lives, CREAM)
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
		draw_rect(Rect2(60, 45, 90, 18), Color(1.0, 0.85, 0.45, 0.16 + 0.12 * sin(clock * 3.0)))
		var kw := Moldura.key(self, Vector2(62, 46), game.label("special"), game.using_pad)
		PixelFont.draw(self, Vector2(67 + kw, 49), "ESPECIAL!", GOLD)
	# Brinquedo na mão.
	_box(Rect2(206, 4, 30, 26), Color("2b2036"), CREAM)
	if p.toy == "" and p.fancy() and not p.is_flor():
		# Sem brinquedo na mão, o quadrinho mostra a arma da loja.
		draw_texture_rect_region(back, Rect2(206, 3, 30, 28), Rect2(9 * 96 + 33, Armas.ORDER.find(p.arsenal) * 96 + 34, 30, 28))
		PixelFont.draw(self, Vector2(242, 2), str(Armas.INFO[p.arsenal]["name"]), CREAM)
		if not p.bag.is_empty():
			PixelFont.draw(self, Vector2(242, 14), "%s %s" % [game.label("toy_prev"), game.label("toy_next")], Color("b9a8c9"))
	elif p.toy == "" and not p.bag.is_empty():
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
			var tw := Moldura.key(self, Vector2(242, 13), game.label("toy"), game.using_pad)
			PixelFont.draw(self, Vector2(246 + tw, 16), "X%d" % p.toy_uses, GOLD)
		# Mochila: os outros brinquedos guardados, em miniatura, com o escolhido marcado.
		if p.bag.size() > 1:
			PixelFont.draw(self, Vector2(206, 34), "%s %s" % [game.label("toy_prev"), game.label("toy_next")], Color("b9a8c9"))
			for i in p.bag.size():
				var at := Vector2(242 + i * 17, 28)
				if i == p.sel:
					draw_rect(Rect2(at + Vector2(0, 2), Vector2(16, 16)), GOLD)
				draw_rect(Rect2(at + Vector2(1, 3), Vector2(14, 14)), Color("2b2036"))
				draw_texture_rect_region(toys, Rect2(at + Vector2(0, 1), Vector2(16, 16)), Rect2(int(Player.TOYS[p.bag[i]["kind"]]["icon"]) * 30, 0, 30, 30))
	elif not p.fancy() or p.is_flor():
		PixelFont.draw(self, Vector2(217, 9), "?", Color("7a6a8c"))
	var pts := "%06d" % game.score
	var pw := PixelFont.width(pts, 2)
	Moldura.panel(self, Rect2(W - 12 - pw, 4, pw + 8, 22), Color("2b2036"), Moldura.GOLD)
	PixelFont.draw(self, Vector2(W - 8 - pw, 4 - (2 if score_pop > 0.12 else 0)), pts, GOLD if score_pop > 0.0 else CREAM, 2)
	var chief: Enemy = game.boss()
	if chief != null:
		_draw_boss(chief)
	elif game.last_enemy_t > 0.0 and is_instance_valid(game.last_enemy):
		var e: Enemy = game.last_enemy
		PixelFont.draw(self, Vector2(W - 6 - PixelFont.width(e.display_name()), 28), e.display_name(), GOLD)
		_bar(Vector2(W - 98, 40), 90, 4, float(e.hp) / e.max_hp, CORAL)
	_draw_progress()
	if game.hits >= 3:
		var n := str(game.hits)
		var pop := 2
		PixelFont.draw(self, Vector2(10, 90), n, GOLD, pop)
		PixelFont.draw(self, Vector2(16 + PixelFont.width(n, pop), 100), "ACERTOS", CREAM)
	if game.go_timer > 0.0 and _blink(1.5):
		draw_texture_rect_region(arrow, Rect2(W - 96, 96, 84, 40), Rect2(0, 0, 84, 40))
	_draw_goal()

## Moedas, estrelas de luz e a tarefa do lugar, sempre no mesmo canto.
func _draw_goal() -> void:
	# Moedas guardadas, com a barrinha enchendo até o próximo presente da loja.
	var wallet := int(Save.data["wallet"])
	var price: int = mini(game.cheapest("weapons"), game.cheapest("outfits"))
	Moldura.panel(self, Rect2(6, 63, 70, 20), Color("2b2036"), Moldura.GOLD)
	var lift := 2.0 if game.coin_pop > 0.12 else 0.0
	draw_texture_rect_region(coin, Rect2(5, 60 - lift, 24, 24), Rect2((int(clock * 8.0) % 8) * 24, 0, 24, 24))
	PixelFont.draw(self, Vector2(29, 64), str(wallet), GOLD if game.coin_pop > 0.0 else CREAM)
	if price < 9999:
		Moldura.fill_bar(self, Rect2(29, 78, 42, 2), float(wallet) / price)
		if wallet >= price:
			Moldura.sign(self, "presente", Vector2(72, 66))
	if game.star_count > 0:
		for i in Stage.STAR_TOTAL:
			draw_texture_rect_region(star, Rect2(88 + i * 18, 64, 20, 18), Rect2(0, 0, 40, 36), Color.WHITE if i < game.star_count else Color(0.12, 0.08, 0.22, 0.8))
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
		note = "SOBE NO PUDIM!" if e.kind == "canudo" else "CUIDADO COM O CHÃO!"
	elif e.copy != "":
		note = "COPIOU! MUDE DE GOLPE"
		note_c = CORAL
	elif e.stun_t > 0.0 and e.state == Actor.State.STUN and e.phase >= 2:
		note = "CANSOU: BATE AGORA!"
		note_c = TEAL
	Moldura.panel(self, Rect2(x0 - 6, y - 17, w + 12, 32), Color("2b2036"), Moldura.GOLD)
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
	Moldura.panel(self, Rect2(x0 - 52.0, y - 17.0, w + 57.0, 25.0), Color("2b2036"), Color("7a6494"))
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
	if game.talk_chars >= str(line[2]).length():
		Moldura.key(self, Vector2(428, 52 + roundf(sin(clock * 3.0))), game.label("attack"), game.using_pad)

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
	var rows := [["PONTOS", "%06d" % game.score], ["MAIOR SEQUÊNCIA", str(game.best_hits)], ["VISITANTES CURADOS", str(game.rescued)], ["MOEDAS (PRÊMIO: %d)" % game.prize, "%d" % (game.coin_count + game.prize)], ["ESTRELAS", "%d/%d" % [game.star_count, Stage.STAR_TOTAL]],
		["TEMPO", "%d:%02d" % [int(game.play_time) / 60, int(game.play_time) % 60]]]
	for k in rows.size():
		PixelFont.draw(self, Vector2(40, 88 + k * 11), rows[k][0], TEAL)
		PixelFont.draw(self, Vector2(190, 88 + k * 11), rows[k][1], CREAM)
	var gift := telas.can_buy("weapons") or telas.can_buy("outfits")
	_mid(158, "TEM PRESENTE TE ESPERANDO NA LOJA!" if gift else "CONTINUA...", GOLD)
	if t > REVEAL + 1.2:
		_prompt(Rect2(160, 194, 170, 28), "attack", "presente" if gift else "certo", "VOLTAR AO MENU" if not gift else "IR PARA O MENU")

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
	var f := Sheets.frame_at(an, int(game.clock * float(an["fps"])) % int(an["n"]))
	var cell := Vector2(m["w"], m["h"])
	var from := Vector2(f % int(m["cols"]), f / int(m["cols"])) * cell
	draw_texture_rect_region(Sheets.texture(sheet), Rect2(at - Vector2(m["ox"], m["oy"]), cell), Rect2(from, cell), Color(1, 1, 1, a))
