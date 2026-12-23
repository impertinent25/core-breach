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

func _process(delta: float) -> void:
	clock += delta

func _input(event: InputEvent) -> void:
	if get_tree().paused and event.is_action_pressed("pause"):
		get_tree().paused = false
		get_viewport().set_input_as_handled()
		queue_redraw()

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
			if get_tree().paused:
				_dim(0.6)
				PixelFont.centered(self, 96, "PAUSA", GOLD, 3)
				PixelFont.centered(self, 140, "HORA DO LANCHE", CREAM)
		4:
			_draw_clear()
		5:
			_dim(0.75)
			PixelFont.centered(self, 80, "QUE SONO...", CORAL, 3)
			PixelFont.centered(self, 130, "A ISIS E A MARIA FLOR PRECISAM DESCANSAR", CREAM)
			if _blink():
				PixelFont.centered(self, 160, "J PARA CONTINUAR DAQUI", GOLD)

func _draw_title() -> void:
	_dim(0.6)
	var bob := roundf(sin(clock * 2.0) * 2.0)
	_box(Rect2(104, 22 + bob, 272, 58), PINK, CREAM)
	PixelFont.centered(self, 24 + bob, "ISIS E MARIA FLOR", CREAM, 2)
	PixelFont.centered(self, 46 + bob, "CONTRA OS ZUMBIS FOFINHOS", Color("ffd0e2"))
	PixelFont.centered(self, 62 + bob, "FASE 1: BASTIDORES DO CARROSSEL", GOLD)
	var rows := [
		["WASD OU SETAS", "ANDAR (2 TOQUES OU SHIFT: CORRER)"],
		["ESPAÇO", "PULAR"],
		["J", "GOLPE MÉDIO"],
		["K", "GOLPE FORTE"],
		["I", "USAR O BRINQUEDO"],
		["L", "ESPECIAL (10 FRUTAS)"]]
	for i in rows.size():
		var y := 98 + i * 15
		PixelFont.draw(self, Vector2(196 - PixelFont.width(rows[i][0]), y), rows[i][0], GOLD)
		PixelFont.draw(self, Vector2(206, y), rows[i][1], CREAM)
	PixelFont.centered(self, 194, "MISTURE J E K PARA FAZER COMBOS!", TEAL)
	if _blink():
		PixelFont.centered(self, 226, "APERTE J PARA COMEÇAR", GOLD)

func _draw_status() -> void:
	var p: Player = game.player
	draw_rect(Rect2(5, 5, 50, 50), INK)
	draw_rect(Rect2(6, 6, 48, 48), CREAM)
	_portrait(0, Vector2(6, 6))
	PixelFont.draw(self, Vector2(62, 2), "ISIS", CREAM)
	PixelFont.draw(self, Vector2(92, 2), "VIDAS %d" % maxi(game.lives, 0), GOLD)
	var ratio := float(p.hp) / p.max_hp
	_bar(Vector2(63, 17), 130, 8, ratio, TEAL if ratio > 0.3 or not _blink() else CORAL)
	# Energia das frutas: cada fruta pega acende uma casa.
	var full := p.meter >= Player.METER_MAX
	for i in Player.METER_MAX:
		var at := Vector2(61 + i * 13, 31)
		if i < p.meter:
			var lift := Vector2(0, -1) if full and int(clock * 3.0 + i * 0.5) % 2 == 0 else Vector2.ZERO
			draw_texture_rect_region(fruits, Rect2(at + lift, Vector2(14, 14)), Rect2((i % 4) * 14, 0, 14, 14))
		else:
			draw_texture_rect_region(fruits, Rect2(at, Vector2(14, 14)), Rect2((i % 4) * 14, 0, 14, 14), Color(0.1, 0.07, 0.2, 0.75))
	if full:
		PixelFont.draw(self, Vector2(196, 32), "L: ESPECIAL!", GOLD if _blink() else CREAM)
	# Brinquedo na mão.
	_box(Rect2(206, 4, 30, 26), Color("2b2036"), CREAM)
	if p.toy != "":
		draw_texture_rect_region(toys, Rect2(206, 2, 30, 30), Rect2(int(Player.TOYS[p.toy]["icon"]) * 30, 0, 30, 30))
		PixelFont.draw(self, Vector2(242, 2), str(Player.TOYS[p.toy]["name"]), CREAM)
		PixelFont.draw(self, Vector2(242, 14), "I   X%d" % p.toy_uses, GOLD)
	else:
		PixelFont.draw(self, Vector2(217, 9), "?", Color("7a6a8c"))
	var pts := "%06d" % game.score
	PixelFont.draw(self, Vector2(W - 6 - PixelFont.width(pts), 2), pts, CREAM)
	if game.last_enemy_t > 0.0 and is_instance_valid(game.last_enemy):
		var e: Enemy = game.last_enemy
		PixelFont.draw(self, Vector2(W - 6 - PixelFont.width(e.display_name()), 16), e.display_name(), GOLD)
		_bar(Vector2(W - 96, 32), 90, 5, float(e.hp) / e.max_hp, CORAL)
	if game.hits >= 3:
		var n := str(game.hits)
		var pop := 3 if game.hits_timer > 1.65 else 2
		PixelFont.draw(self, Vector2(10, 62), n, GOLD, pop)
		PixelFont.draw(self, Vector2(16 + PixelFont.width(n, pop), 72), "ACERTOS", CREAM)
	if game.banner_t > 0.0:
		var w := PixelFont.width(game.banner) + 20.0
		_box(Rect2((W - w) * 0.5, 60, w, 17), PINK, CREAM)
		PixelFont.centered(self, 62, game.banner, CREAM)
	if game.go_timer > 0.0 and _blink(3.0):
		draw_texture_rect_region(arrow, Rect2(W - 96, 96, 84, 40), Rect2(0, 0, 84, 40))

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

func _draw_clear() -> void:
	_dim(0.5)
	_box(Rect2(110, 34, 260, 180), Color("3a2f7a"), CREAM)
	PixelFont.centered(self, 40, "MUITO BEM!", GOLD, 3)
	PixelFont.centered(self, 82, "OS BASTIDORES ESTÃO LIMPOS.", CREAM)
	PixelFont.centered(self, 96, "A MÁQUINA FUGIU PARA O TÚNEL DOS ESPELHOS...", CREAM)
	var rows := [["PONTOS", "%06d" % game.score], ["MAIOR SEQUÊNCIA", str(game.best_hits)], ["VISITANTES CURADOS", str(game.rescued)],
		["TEMPO", "%d:%02d" % [int(game.play_time) / 60, int(game.play_time) % 60]]]
	for i in rows.size():
		PixelFont.draw(self, Vector2(150, 120 + i * 14), rows[i][0], TEAL)
		PixelFont.draw(self, Vector2(290, 120 + i * 14), rows[i][1], CREAM)
	PixelFont.centered(self, 182, "CONTINUA...", GOLD)
	if _blink() and game.mode_t > 1.2:
		PixelFont.centered(self, 196, "J PARA JOGAR DE NOVO", CREAM)
