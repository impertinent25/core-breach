class_name PixelFont
extends RefCounted
## Fonte bitmap própria, só maiúsculas, com acentos do português.

const TEX := preload("res://assets/ui/font.png")
const CELL := 6
const TALL := 11

static var _pos: Dictionary = {}
static var _wide: Dictionary = {}

static func _load() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/font.json"))
	var chars: String = d["chars"]
	for i in chars.length():
		_pos[chars[i]] = i
		_wide[chars[i]] = int(d["widths"][i])

static func width(text: String, size: int = 1) -> int:
	if _pos.is_empty():
		_load()
	var w := 0
	for c in text.to_upper():
		w += int(_wide.get(c, 3)) + 1
	return maxi(w - 1, 0) * size

static func draw(ci: CanvasItem, pos: Vector2, text: String, color: Color, size: int = 1, shade: bool = true) -> void:
	if _pos.is_empty():
		_load()
	pos = pos.round()
	if shade:
		_draw_run(ci, pos + Vector2(size, size), text, Color("1b1420", color.a), size)
	_draw_run(ci, pos, text, color, size)

static func centered(ci: CanvasItem, y: float, text: String, color: Color, size: int = 1) -> void:
	draw(ci, Vector2(240 - floori(width(text, size) / 2.0), y), text, color, size)

static func _draw_run(ci: CanvasItem, pos: Vector2, text: String, color: Color, size: int) -> void:
	var x := pos.x
	for c in text.to_upper():
		var w := int(_wide.get(c, 3))
		if _pos.has(c):
			ci.draw_texture_rect_region(TEX, Rect2(x, pos.y, w * size, TALL * size), Rect2(int(_pos[c]) * CELL, 0, w, TALL), color)
		x += (w + 1) * size
