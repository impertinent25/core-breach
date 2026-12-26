extends RefCounted
## A caixa acompanha o peito do pé nos quadros 2–3, com a projeção do rastro.
const DATA := {
	"rasteira": {"anim":"rasteira","from":2,"to":3,"cancel":4,"reach":31.0,"top":17.0,"tall":18.0,"dmg":1,"knock":24.0,"lift":0.0,"step":55.0,"sound":"chute","swing":"vento","next":{"m":"m2","s":"s1"}},
	"crescente": {"anim":"crescente","from":2,"to":3,"cancel":4,"reach":33.0,"top":39.0,"tall":36.0,"dmg":2,"knock":24.0,"lift":165.0,"step":48.0,"sound":"chute","swing":"vento_forte","jump_cancel":true,"next":{"m":"m3","s":"s2"}},
	"tesoura": {"anim":"tesoura","air":true,"from":2,"to":3,"cancel":4,"reach":32.0,"top":32.0,"tall":35.0,"dmg":1,"knock":20.0,"lift":90.0,"step":0.0,"sound":"chute","swing":"vento","next":{}},
	"voadora": {"anim":"voadora","air":true,"from":2,"to":3,"cancel":5,"reach":35.0,"top":23.0,"tall":30.0,"dmg":3,"knock":175.0,"lift":110.0,"step":0.0,"sound":"final","swing":"vento_forte","heavy":true,"next":{}},
}
const DIR := "res://assets/chutes/"
static var meta := {}

static func info() -> Dictionary:
	if meta.is_empty():
		meta = JSON.parse_string(FileAccess.get_file_as_string(DIR+"chutes.json"))
	return meta

static func dress(actor: Actor, active: bool) -> void:
	actor._info = info() if active else Sheets.meta("isis")
	var skin := "classica" if Sheets.dressed.is_empty() else Sheets.dressed
	actor.body.frame = 0
	actor.body.texture = load(DIR+skin+".png") if active else Sheets.texture("isis")
	actor.body.hframes = int(actor._info.cols)
	actor.body.vframes = int(actor._info.rows)
	Outfit.apply(actor)
	if active:
		actor.mat.set_shader_parameter("parts",load(DIR+"pecas.png"))

# Todas as rotas são finitas. Nenhuma emenda dispara um especial.
static func path(weapon: String, low: bool) -> Array:
	if weapon=="martelo":
		return ["rasteira","m6","crescente","m4"] if low else ["m1","crescente","s2"]
	var end := "f3" if weapon in ["patas","foice","guitarra"] else "f4"
	return ["rasteira","x2",end] if low else ["x1","crescente","f4" if end=="f3" else "f3"]
