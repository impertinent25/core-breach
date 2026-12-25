class_name Moldura
extends RefCounted
## Molduras, botões e desenhos usados nos menus e nos painéis da fase. As peças saem de tools/ui32.py.

const ICONS := ["jogar", "roupas", "salvos", "ajuda", "opcoes", "sair"]
const SIGNS := ["certo", "errado", "cadeado", "coracao", "vazio", "estrela", "presente", "seta"]
const NIGHT := Color("2b2036")
const GOLD := Color("ffc84a")
const PAD_COLORS := {"A": Color("4fb86a"), "B": Color("e04a4a"), "X": Color("4a8ce8"), "Y": Color("e8a42c")}

static var _tex: Dictionary = {}

static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = Sheets.texture(name)
	return _tex[name]

## Moldura grande: bengala doce em volta, lâmpadas que acendem em onda e laços nos cantos de cima.
static func frame(ci: CanvasItem, r: Rect2, t: float, fill: Color = NIGHT, bows: bool = true) -> void:
	ci.draw_rect(r.grow(5), Hud.INK)
	ci.draw_rect(r, fill)
	# Bolinhas claras no fundo, como papel de presente.
	for y in range(8, int(r.size.y) - 4, 16):
		for x in range(8 + (y / 16 % 2) * 12, int(r.size.x) - 4, 24):
			ci.draw_rect(Rect2(r.position + Vector2(x, y), Vector2(2, 2)), Color(1, 1, 1, 0.045))
	_run(ci, tex("ui_barra"), Vector2(r.position.x - 6, r.position.y - 9), r.size.x + 12, Vector2(1, 0))
	_run(ci, tex("ui_barra"), Vector2(r.position.x - 6, r.end.y - 3), r.size.x + 12, Vector2(1, 0))
	_run(ci, tex("ui_barra_v"), Vector2(r.position.x - 9, r.position.y - 6), r.size.y + 12, Vector2(0, 1))
	_run(ci, tex("ui_barra_v"), Vector2(r.end.x - 3, r.position.y - 6), r.size.y + 12, Vector2(0, 1))
	bulbs(ci, r.grow(3), t, 26.0)
	if bows:
		var bow := tex("ui_canto")
		ci.draw_texture(bow, Vector2(r.position.x - 21, maxf(r.position.y - 19, 0)).round())
		ci.draw_texture(bow, Vector2(minf(r.end.x - 15, Hud.W - 36), maxf(r.position.y - 19, 0)).round())

static func _run(ci: CanvasItem, piece: Texture2D, from: Vector2, length: float, way: Vector2) -> void:
	var size := piece.get_size()
	var step := size.x if way.x > 0.0 else size.y
	var k := 0.0
	while k < length:
		var part := minf(step, length - k)
		var area := Vector2(part, size.y) if way.x > 0.0 else Vector2(size.x, part)
		ci.draw_texture_rect_region(piece, Rect2((from + way * k).round(), area), Rect2(Vector2.ZERO, area))
		k += step

## Lâmpadas em volta de um retângulo. A luz caminha devagar, sem piscar.
static func bulbs(ci: CanvasItem, r: Rect2, t: float, gap: float) -> void:
	var around := 2.0 * (r.size.x + r.size.y)
	var n := int(around / gap)
	for i in n:
		var at := along(r, (i + 0.5) * around / n)
		var lit := 0.5 + 0.5 * sin(t * 2.0 - i * TAU / 6.0)
		if lit > 0.55:
			ci.draw_rect(Rect2((at - Vector2(8, 5)).round(), Vector2(16, 10)), Color(1.0, 0.8, 0.4, (lit - 0.55) * 0.3))
			ci.draw_rect(Rect2((at - Vector2(5, 8)).round(), Vector2(10, 16)), Color(1.0, 0.8, 0.4, (lit - 0.55) * 0.3))
		ci.draw_texture_rect_region(tex("ui_lampada"), Rect2((at - Vector2(6, 6)).round(), Vector2(12, 12)), Rect2((0 if lit < 0.3 else (1 if lit < 0.75 else 2)) * 12, 0, 12, 12))

static func along(r: Rect2, k: float) -> Vector2:
	if k < r.size.x:
		return r.position + Vector2(k, 0)
	k -= r.size.x
	if k < r.size.y:
		return Vector2(r.end.x, r.position.y + k)
	k -= r.size.y
	if k < r.size.x:
		return Vector2(r.end.x - k, r.end.y)
	return Vector2(r.position.x, r.end.y - (k - r.size.x))

## Painel pequeno: cantos redondos, filete dourado com brilho em cima e sombra embaixo.
static func panel(ci: CanvasItem, r: Rect2, fill: Color, edge: Color, a: float = 1.0) -> void:
	_round(ci, r.grow(3), Color(Hud.INK, a), 2)
	_round(ci, r.grow(2), Color(edge.darkened(0.35), a), 2)
	_round(ci, Rect2(r.position - Vector2(2, 2), r.size + Vector2(4, 3)), Color(edge, a), 2)
	_round(ci, r.grow(1), Color(Hud.INK, a * 0.85), 1)
	_round(ci, r, Color(fill, fill.a * a), 1)
	ci.draw_rect(Rect2(r.position + Vector2(2, 0), Vector2(r.size.x - 4, 1)), Color(1, 1, 1, 0.16 * a))

static func _round(ci: CanvasItem, r: Rect2, c: Color, cut: int) -> void:
	for i in cut:
		ci.draw_rect(Rect2(r.position + Vector2(cut - i, i), Vector2(r.size.x - 2 * (cut - i), 1)), c)
		ci.draw_rect(Rect2(Vector2(r.position.x + cut - i, r.end.y - 1 - i), Vector2(r.size.x - 2 * (cut - i), 1)), c)
	ci.draw_rect(Rect2(r.position + Vector2(0, cut), r.size - Vector2(0, 2 * cut)), c)

static func sign(ci: CanvasItem, name: String, center: Vector2, tint: Color = Color.WHITE) -> void:
	ci.draw_texture_rect_region(tex("ui_sinais"), Rect2((center - Vector2(13, 13)).round(), Vector2(26, 26)), Rect2(SIGNS.find(name) * 26, 0, 26, 26), tint)

static func icon(ci: CanvasItem, name: String, center: Vector2, small: bool = false) -> void:
	var s := 32.0 if small else 64.0
	ci.draw_texture_rect_region(tex("ui_icones_p" if small else "ui_icones"), Rect2((center - Vector2(s, s) * 0.5).round(), Vector2(s, s)), Rect2(ICONS.find(name) * s, 0, s, s))

## Botão de verdade do aparelho de quem joga: tecla clara no teclado, botão colorido no controle. Devolve a largura.
static func key(ci: CanvasItem, at: Vector2, text: String, pad: bool, down: bool = false) -> float:
	var w := maxf(PixelFont.width(text) + 8.0, 15.0)
	var c: Color = PAD_COLORS.get(text, Color("6a5a8c")) if pad else Color("fff3d1")
	var low := 1.0 if down else 0.0
	_round(ci, Rect2(at + Vector2(0, low), Vector2(w, 16 - low)), Hud.INK, 3 if pad else 1)
	_round(ci, Rect2(at + Vector2(1, 3), Vector2(w - 2, 12)), c.darkened(0.35), 3 if pad else 1)
	_round(ci, Rect2(at + Vector2(1, 1 + low), Vector2(w - 2, 11)), c, 3 if pad else 1)
	PixelFont.draw(ci, at + Vector2(floorf((w - PixelFont.width(text)) * 0.5), 1 + low), text, Hud.CREAM if pad else Hud.INK, 1, pad)
	return w

const HEART := ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]

## Coraçãozinho de vida, pequeno, para o painel da fase.
static func heart(ci: CanvasItem, at: Vector2) -> void:
	for ring in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2.ZERO]:
		for y in HEART.size():
			for x in 7:
				if HEART[y][x] == "1":
					ci.draw_rect(Rect2(at + ring + Vector2(x, y), Vector2.ONE), Hud.INK if ring != Vector2.ZERO else (Color("ff8fb0") if y == 1 and x in [1, 2] else Hud.CORAL))

## Barra que enche de moedas até o preço.
static func fill_bar(ci: CanvasItem, r: Rect2, k: float) -> void:
	ci.draw_rect(r.grow(1), Hud.INK)
	ci.draw_rect(r, Color("4a3a66"))
	var w := roundf(r.size.x * clampf(k, 0.0, 1.0))
	ci.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), GOLD if k < 1.0 else Hud.TEAL)
	ci.draw_rect(Rect2(r.position, Vector2(w, 1)), Color(1, 1, 1, 0.5))
