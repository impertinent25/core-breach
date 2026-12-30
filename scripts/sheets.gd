class_name Sheets
extends RefCounted
## Folhas de sprites e seus dados de animação (gerados por tools/sheets32.py e fx32.py).

const DIR := "res://assets/sprites/"
## A tela tem 480x270 pixels e o jogo conta em unidades de 320x180: 1 unidade = 1,5 pixel.
const PX := 1.5
const ART := 1.0 / PX

# Dois primeiros grupos do Parque e da Ponte. Referências estáveis evitam
# descompactar as folhas de novo entre ondas ou na entrada de dois rivais.
const OPENING := {
	"rodinha": preload("res://assets/sprites/rodinha.png"),
	"pisca": preload("res://assets/sprites/pisca.png"),
	"bocejo": preload("res://assets/sprites/bocejo.png"),
	"mordeficha": preload("res://assets/sprites/mordeficha.png"),
	"bolinha": preload("res://assets/sprites/bolinha.png"),
	"fx_ring": preload("res://assets/sprites/fx_ring.png"),
	"fx_bolha": preload("res://assets/sprites/fx_bolha.png")
}
static var _meta: Dictionary = {}

static func warm_opening() -> void:
	for key in OPENING:
		meta(key)

## Roupa da loja que a Isis está usando ("" é a de sempre). Os quadros são os mesmos; só a imagem muda.
static var dressed: String = ""

static func meta(sheet: String) -> Dictionary:
	if _meta.is_empty():
		_meta = JSON.parse_string(FileAccess.get_file_as_string(DIR + "sprites.json"))
	if not _meta.has(sheet):
		_meta[sheet] = JSON.parse_string(FileAccess.get_file_as_string(DIR + sheet + ".json"))
	return _meta[sheet]

static func dress_path(sheet: String, name: String) -> String:
	return DIR + "roupas/%s_%s.png" % [sheet, name]

static func texture(sheet: String) -> Texture2D:
	if OPENING.has(sheet):return OPENING[sheet]
	if dressed != "" and sheet in ["isis", "loba"]:
		var path := dress_path(sheet, dressed)
		if ResourceLoader.exists(path):
			return load(path)
	return load(DIR + sheet + ".png")

## Quadro da folha para o passo i de uma animação. Giros repetem quadros, e aí a lista vem em "seq".
static func frame_at(a: Dictionary, i: int) -> int:
	return int(a["seq"][i]) if a.has("seq") else int(a["start"]) + i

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
