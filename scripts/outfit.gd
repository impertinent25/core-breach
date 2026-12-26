class_name Outfit
extends RefCounted
## Roupa neon futurista, trocada peça por peça. Cada peça tem a roupa de sempre ou a de neon,
## e a cor da luz vale para as duas personagens.

## Peças de cada personagem, na ordem dos números da folha de peças (1 em diante).
const PARTS := {
	"isis": ["LAÇO", "VESTIDO", "MANGAS", "MEIA-CALÇA", "TÊNIS"],
	"flor": ["LACINHO E ORELHAS", "PELO", "PATAS", "COLEIRA"],
}
## Corte de claridade de cada peça: acima dele o desenho vira fio de luz.
const EDGES := {"isis": [0.62, 0.8, 0.9, 0.9, 0.6], "flor": [0.62, 0.7, 0.9, 0.62]}
const NAMES := {"isis": "ISIS", "flor": "MARIA FLOR"}
const LIGHTS := [["AZUL", Color("33f0ff")], ["ROSA", Color("ff4fd8")], ["VERDE", Color("7dff5a")], ["LARANJA", Color("ffa23a")], ["ROXO", Color("b78cff")]]

static func is_on(who: String, part: int) -> bool:
	var list: Array = Settings.outfit.get(who, [])
	return part < list.size() and bool(list[part])

static func toggle(who: String, part: int) -> void:
	var list: Array = Settings.outfit.get(who, []).duplicate()
	while list.size() < PARTS[who].size():
		list.append(false)
	list[part] = not bool(list[part])
	Settings.outfit[who] = list

static func set_all(who: String, on: bool) -> void:
	var list: Array = []
	for i in PARTS[who].size():
		list.append(on)
	Settings.outfit[who] = list

static func light() -> Color:
	return LIGHTS[clampi(Settings.light, 0, LIGHTS.size() - 1)][1]

## Passa a escolha para o desenho da personagem.
static func apply(actor: Actor) -> void:
	# Montada na loba gigante, a folha é outra, mas a roupa é a mesma da Isis.
	var who := "isis" if actor.sheet == "loba" else actor.sheet
	if not PARTS.has(who) or actor.mat == null:
		return
	actor.mat.set_shader_parameter("mounted",actor.sheet=="loba")
	if actor.sheet=="loba":
		const Looks := preload("res://scripts/figurino_flor.gd")
		var item: String = Looks.ITEMS[Looks.index()]
		var path := "res://assets/montaria/%s.png"%["natural" if item=="" else item]
		actor.mat.set_shader_parameter("mount_cloth",load(path))
		var accents := Vector4.ZERO
		for j in 4:
			accents[j]=1.0 if is_on("flor",j) else 0.0
		actor.mat.set_shader_parameter("mount_lights",accents)
	else:
		actor.mat.set_shader_parameter("mount_cloth",null)
	var neon := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var edge := PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0, 1.0])
	# O neon é da roupa clássica; com roupa da loja ele descansa.
	var plain := who == "flor" or Sheets.dressed == ""
	for i in PARTS[who].size():
		neon[i + 1] = 1.0 if plain and is_on(who, i) else 0.0
		edge[i + 1] = EDGES[who][i]
	actor.mat.set_shader_parameter("edge", edge)
	actor.mat.set_shader_parameter("parts", load(Sheets.DIR + actor.sheet + "_pecas.png"))
	actor.mat.set_shader_parameter("neon", neon)
	actor.mat.set_shader_parameter("glow", light())
