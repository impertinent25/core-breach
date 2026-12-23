class_name Hud
extends Control
## Desenha título, barras, falas e telas finais com a fonte própria.

const CREAM := Color("fff3d1")
const GOLD := Color("ffd766")
const CORAL := Color("e0544c")
const TEAL := Color("5cc9a7")
const INK := Color("24143a")

var game: Node2D
var portraits: Texture2D
var arrow: Texture2D
var clock: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(320, 180)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portraits = Sheets.texture("portraits")
	arrow = Sheets.texture("ui_vai")

func _process(delta: float) -> void:
	clock += delta

func _input(event: InputEvent) -> void:
	if get_tree().paused and event.is_action_pressed("pause"):
		get_tree().paused = false
		get_viewport().set_input_as_handled()
		queue_redraw()

func _blink(rate: float = 2.5) -> bool:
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
	draw_rect(Rect2(pos, Vector2(fill, 1)), color.lightened(0.4))

func _portrait(i: int, pos: Vector2, s: float) -> void:
	draw_texture_rect_region(portraits, Rect2(pos, Vector2(s, s)), Rect2(i * 64, 0, 64, 64))

func _draw() -> void:
	match game.mode:
		0:
			_draw_title()
		1:
			_draw_talk()
		2, 3:
			_draw_status()
			if get_tree().paused:
				draw_rect(Rect2(0, 0, 320, 180), Color(INK, 0.6))
				PixelFont.centered(self, 74, "PAUSA", GOLD, 2)
				PixelFont.centered(self, 100, "HORA DO LANCHE", CREAM)
		4:
			_draw_clear()
		5:
			draw_rect(Rect2(0, 0, 320, 180), Color(INK, 0.75))
			PixelFont.centered(self, 54, "QUE SONO...", CORAL, 3)
			PixelFont.centered(self, 96, "A ISIS E A MARIA FLOR PRECISAM DESCANSAR", CREAM)
			if _blink():
				PixelFont.centered(self, 122, "J PARA CONTINUAR DAQUI", GOLD)

func _draw_title() -> void:
	draw_rect(Rect2(0, 0, 320, 180), Color(INK, 0.55))
	var bob := roundf(sin(clock * 2.0) * 2.0)
	_box(Rect2(46, 28 + bob, 228, 52), Color("c94f86"), CREAM)
	PixelFont.centered(self, 28 + bob, "ISIS E MARIA FLOR", CREAM, 2)
	PixelFont.centered(self, 48 + bob, "CONTRA OS ZUMBIS FOFINHOS", Color("ffd0e2"))
	PixelFont.centered(self, 64 + bob, "FASE 1: PARQUE LUA DOCE", GOLD)
	PixelFont.centered(self, 96, "WASD OU SETAS: ANDAR", CREAM)
	PixelFont.centered(self, 108, "J: BATER    K: PULAR", CREAM)
	PixelFont.centered(self, 120, "L: UIVO DA MARIA FLOR (BARRA CHEIA)", CREAM)
	if _blink():
		PixelFont.centered(self, 146, "APERTE J PARA COMEÇAR", GOLD)

func _draw_status() -> void:
	var p: Player = game.player
	_portrait(0, Vector2(5, 5), 32)
	draw_rect(Rect2(4, 4, 34, 34), CREAM, false, 1.0)
	PixelFont.draw(self, Vector2(42, 0), "ISIS", CREAM)
	PixelFont.draw(self, Vector2(68, 0), "VIDAS %d" % maxi(game.lives, 0), GOLD)
	var ratio := float(p.hp) / p.max_hp
	_bar(Vector2(43, 14), 84, 6, ratio, TEAL if ratio > 0.3 or not _blink(6.0) else CORAL)
	var full := p.meter >= Player.METER_MAX
	_bar(Vector2(43, 25), 60, 3, float(p.meter) / Player.METER_MAX, CREAM if full and _blink(8.0) else GOLD)
	if full:
		PixelFont.draw(self, Vector2(108, 20), "L!", GOLD)
	var pts := "%06d" % game.score
	PixelFont.draw(self, Vector2(316 - PixelFont.width(pts), 0), pts, CREAM)
	var boss: Boss = game.boss
	if boss and boss.active:
		var stunned := boss.plan == "stun"
		var label := "CÉREBRO CONGELOU! BATE!" if stunned and _blink(6.0) else "SORVETÃO"
		_bar(Vector2(140, 14), 120, 6, float(boss.hp) / boss.max_hp, CORAL)
		PixelFont.draw(self, Vector2(200 - PixelFont.width(label) / 2, 0), label, GOLD if stunned else CREAM)
	elif game.last_enemy_t > 0.0 and is_instance_valid(game.last_enemy):
		var e: Enemy = game.last_enemy
		PixelFont.draw(self, Vector2(316 - PixelFont.width(e.display_name()), 10), e.display_name(), GOLD)
		_bar(Vector2(255, 25), 60, 3, float(e.hp) / e.max_hp, CORAL)
	if game.hits >= 3:
		var n := str(game.hits)
		var pop := 3 if game.hits_timer > 1.5 else 2
		PixelFont.draw(self, Vector2(8, 44), n, GOLD, pop)
		PixelFont.draw(self, Vector2(12 + PixelFont.width(n, pop), 54), "ACERTOS", CREAM)
	if game.go_timer > 0.0 and _blink(6.0):
		draw_texture_rect_region(arrow, Rect2(262, 66, 50, 25), Rect2(0, 0, 100, 50))

func _draw_talk() -> void:
	var line: Array = game.talk[mini(game.talk_i, game.talk.size() - 1)]
	_box(Rect2(10, 10, 300, 44), Color("2b2036"), CREAM)
	_portrait(line[0], Vector2(16, 16), 32)
	PixelFont.draw(self, Vector2(56, 10), line[1], GOLD)
	var shown: String = str(line[2]).substr(0, int(game.talk_chars))
	var y := 23
	for row in _wrap(line[2], 246):
		if shown.is_empty():
			break
		PixelFont.draw(self, Vector2(56, y), shown.substr(0, row.length()), CREAM)
		shown = shown.substr(row.length() + 1)
		y += 12
	if game.talk_chars >= str(line[2]).length() and _blink(4.0):
		draw_colored_polygon(PackedVector2Array([Vector2(298, 46), Vector2(306, 46), Vector2(302, 51)]), GOLD)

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

func _draw_clear() -> void:
	draw_rect(Rect2(0, 0, 320, 180), Color(INK, 0.45))
	_box(Rect2(50, 24, 220, 126), Color("3a2f7a"), CREAM)
	PixelFont.centered(self, 26, "FASE LIMPA!", GOLD, 3)
	PixelFont.centered(self, 62, "O PARQUE ACORDOU!", CREAM)
	PixelFont.centered(self, 74, "MAS A MÁQUINA FUGIU...", CREAM)
	PixelFont.draw(self, Vector2(70, 92), "PONTOS", TEAL)
	PixelFont.draw(self, Vector2(70, 104), "MAIOR SEQUÊNCIA", TEAL)
	PixelFont.draw(self, Vector2(70, 116), "CURADOS E TEMPO", TEAL)
	PixelFont.draw(self, Vector2(200, 92), "%06d" % game.score, CREAM)
	PixelFont.draw(self, Vector2(200, 104), str(game.best_hits), CREAM)
	PixelFont.draw(self, Vector2(200, 116), "%d   %d:%02d" % [game.rescued, int(game.play_time) / 60, int(game.play_time) % 60], CREAM)
	if _blink() and game.mode_t > 1.2:
		PixelFont.centered(self, 134, "J PARA JOGAR DE NOVO", GOLD)
