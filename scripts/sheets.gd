class_name Sheets
extends RefCounted
## Folhas de sprites e seus dados de animação (gerados por tools/sheets32.py e fx32.py).

const DIR := "res://assets/sprites/"
## A tela tem 480x270 pixels e o jogo conta em unidades de 320x180: 1 unidade = 1,5 pixel.
const PX := 1.5
const ART := 1.0 / PX

static var _meta: Dictionary = {}

static func meta(sheet: String) -> Dictionary:
	if _meta.is_empty():
		_meta = JSON.parse_string(FileAccess.get_file_as_string(DIR + "sprites.json"))
	if not _meta.has(sheet):
		_meta[sheet] = JSON.parse_string(FileAccess.get_file_as_string(DIR + sheet + ".json"))
	return _meta[sheet]

static func texture(sheet: String) -> Texture2D:
	return load(DIR + sheet + ".png")

static func sprite(sheet: String) -> Sprite2D:
	var m := meta(sheet)
	var s := Sprite2D.new()
	s.texture = texture(sheet)
	s.hframes = int(m["cols"])
	s.vframes = int(m["rows"])
	s.scale = Vector2(ART, ART)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s

## Arredonda uma posição em unidades para cair em pixel inteiro da tela.
static func snap(v: Vector2) -> Vector2:
	return (v * PX).round() / PX
