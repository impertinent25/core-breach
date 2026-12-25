extends Node2D
## Cena de teste pesada (cena "pesada-v1"): o jogo inteiro mais um fundo animado e
## muitos sprites com a arte nova (efeitos e frutas) se mexendo ao mesmo tempo. Não muda regras do jogo.

const N_SPRITES := 160
const N_LINHAS := 400
const TEXTURAS := [
	preload("res://assets/sprites/fx_star.png"),
	preload("res://assets/sprites/fx_confete.png"),
	preload("res://assets/sprites/fx_bolha.png"),
	preload("res://assets/sprites/frutas.png"),
]

var fundo: Node2D
var sprites: Array = []
var fase := 0.0

func _ready() -> void:
	fundo = Node2D.new()
	fundo.z_index = -20
	fundo.draw.connect(_desenhar_fundo)
	add_child(fundo)
	for i in N_SPRITES:
		var s := Sprite2D.new()
		s.texture = TEXTURAS[i % TEXTURAS.size()]
		s.z_index = 5
		s.position = Vector2(randf_range(0, 640), randf_range(0, 360))
		add_child(s)
		sprites.append(s)
	var jogo: Node = load("res://scenes/main.tscn").instantiate()
	jogo.name = "Jogo"
	add_child(jogo)

func _process(delta: float) -> void:
	fase += delta
	for i in sprites.size():
		var s: Sprite2D = sprites[i]
		s.position = Vector2(320, 180) + Vector2(cos(fase * 1.3 + i) * (120 + i % 90), sin(fase * 0.9 + i * 0.7) * (70 + i % 50))
		s.rotation = fase * (1.0 + i % 3)
	fundo.queue_redraw()

func _desenhar_fundo() -> void:
	for i in N_LINHAS:
		var a := Vector2(fmod(i * 37.0 + fase * 80.0, 640.0), 0)
		var b := Vector2(fmod(i * 53.0 - fase * 60.0, 640.0), 360)
		fundo.draw_line(a, b, Color.from_hsv(fmod(i * 0.013 + fase * 0.1, 1.0), 0.6, 0.8), 1.0 + i % 3)
