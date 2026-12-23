class_name Sheets
extends RefCounted
## Folhas de sprites e seus dados de animação (gerados por tools/gen_dolls.py e gen_ui.py).

const DIR := "res://assets/sprites/"
## A arte tem o dobro da resolução das unidades do jogo (320x180).
const ART := 0.5

static var _meta: Dictionary = {}

static func meta(sheet: String) -> Dictionary:
	if _meta.is_empty():
		_meta = JSON.parse_string(FileAccess.get_file_as_string(DIR + "sprites.json"))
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
