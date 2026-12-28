extends RefCounted
## A caixa acompanha o peito do pé nos quadros 2–3, com a projeção do rastro.
const DATA := {
	"rasteira": {"anim":"rasteira","from":2,"to":3,"cancel":4,"reach":31.0,"top":17.0,"tall":18.0,"dmg":1,"knock":24.0,"lift":0.0,"step":55.0,"sound":"chute","swing":"vento","next":{"m":"m2","s":"s1"}},
	"crescente": {"anim":"crescente","from":2,"to":3,"cancel":4,"reach":33.0,"top":39.0,"tall":36.0,"dmg":2,"knock":24.0,"lift":165.0,"step":48.0,"sound":"chute","swing":"vento_forte","jump_cancel":true,"next":{"m":"m3","s":"s2"}},
	"tesoura": {"anim":"tesoura","air":true,"from":2,"to":3,"cancel":4,"reach":32.0,"top":32.0,"tall":35.0,"dmg":1,"knock":20.0,"lift":90.0,"step":0.0,"sound":"chute","swing":"vento","next":{}},
	"voadora": {"anim":"voadora","air":true,"from":2,"to":3,"cancel":5,"reach":35.0,"top":23.0,"tall":30.0,"dmg":3,"knock":175.0,"lift":110.0,"step":0.0,"sound":"final","swing":"vento_forte","heavy":true,"next":{}},
	"joelho61": {"anim":"joelho61","air":true,"from":2,"to":3,"cancel":4,"reach":29.0,"top":29.0,"tall":32.0,"dmg":2,"knock":20.0,"lift":90.0,"step":0.0,"sound":"chute","swing":"vento","next":{}},
	"queda61": {"anim":"queda61","air":true,"from":2,"to":3,"cancel":5,"reach":38.0,"top":23.0,"tall":38.0,"dmg":3,"knock":170.0,"lift":0.0,"step":0.0,"sound":"final","swing":"vento_forte","heavy":true,"next":{}},
}
const DIR := "res://assets/chutes/"
static var meta := {}

static var checked := false

# A folha de chutes não contém uma pose "idle". Uma tabela incompleta
# precisa ser rejeitada antes de substituir a folha normal da personagem.
static func valid(data: Variant) -> bool:
	if not data is Dictionary or not data.get("anims") is Dictionary:return false
	if data.get("cols")!=6 or data.get("rows")!=6 or data.get("w")!=144 or data.get("h")!=124:return false
	if data.get("ox")!=72 or data.get("oy")!=106:return false
	if not data.get("costas") is Array or data.costas.size()!=36:return false
	for point in data.costas:
		if not point is Array or point.size()!=4:return false
	for key in DATA:
		var a:Variant=data.anims.get(key)
		if not a is Dictionary or a.get("n")!=6 or a.get("fps")!=24 or a.get("loop")!=false:return false
		if a.get("start")!=6*DATA.keys().find(key) or a.has("seq"):return false
	return true

static func info() -> Dictionary:
	if not checked:
		checked=true
		var source:Variant=JSON.parse_string(FileAccess.get_file_as_string(DIR+"chutes.json"))
		if valid(source):meta=source
		else:push_error("Atlas de chutes incompleto: "+DIR+"chutes.json. Usando a folha principal.")
	return meta

# A textura principal e sua máscara precisam continuar vivas enquanto o
# sprite mostra os chutes. Sem estas referências são decodificadas e enviadas
# à GPU de novo no primeiro quadro de cada retorno.
var _regular: Texture2D
var _parts: Texture2D
var _kick: Texture2D
var _skin := ""
const KICK_PARTS := preload("res://assets/chutes/pecas.png")

func release_pose() -> void:
	_regular = null
	_parts = null

func dress(actor: Actor, active: bool) -> void:
	if active and info().is_empty():return
	actor._info = info() if active else Sheets.meta("isis")
	actor.body.frame = 0
	if active:
		var skin := "classica" if Sheets.dressed.is_empty() else Sheets.dressed
		if _skin != skin:
			_skin = skin
			_kick = load(DIR + skin + ".png")
		_regular = Sheets.texture("isis")
		_parts = load(Sheets.DIR + "isis_pecas.png")
		actor.body.texture = _kick
	else:
		actor.body.texture = _regular if _regular else Sheets.texture("isis")
	actor.body.hframes = int(actor._info.cols)
	actor.body.vframes = int(actor._info.rows)
	Outfit.apply(actor)
	if active:
		actor.mat.set_shader_parameter("parts", KICK_PARTS)
	else:
		release_pose()

# Todas as rotas são finitas. Nenhuma emenda dispara um especial.
static func path(weapon: String, low: bool) -> Array:
	if weapon=="martelo":
		return ["rasteira","m6","crescente","m4"] if low else ["m1","crescente","s2"]
	var end := "f3" if weapon in ["patas","foice","guitarra"] else "f4"
	return ["rasteira","x2",end] if low else ["x1","crescente","f4" if end=="f3" else "f3"]
