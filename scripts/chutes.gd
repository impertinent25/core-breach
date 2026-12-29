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

const Extra := preload("res://scripts/golpes_extra.gd")
## Poses novas da série de socos. Quando a roupa ou o golpe não estão nesta pasta,
## vale a folha de sempre.
const GOLPES := "res://assets/golpes_v077/"
const GRADE := {"cols":6,"rows":9,"w":144,"h":124,"ox":72,"oy":106}
static var golpes := {}
static var golpes_checked := false

# Mesma grade dos chutes, mas com "seq". Passos e ritmo iguais aos da folha que ela
# substitui: a janela de dano lê o relógio da animação.
static func golpes_valid(data: Variant) -> bool:
	if not data is Dictionary or not data.get("anims") is Dictionary or not data.get("costas") is Array:return false
	for key in GRADE:
		if data.get(key)!=GRADE[key]:return false
	if data.costas.size()>GRADE.cols*GRADE.rows:return false
	for point in data.costas:
		if point!=null and (not point is Array or point.size()!=4):return false
	for key in data.anims:
		var a:Variant=data.anims[key]
		var antes:Variant=(info() if DATA.has(key) else Sheets.meta("isis")).get("anims",{}).get(key)
		if not a is Dictionary or not antes is Dictionary or not a.get("seq") is Array:return false
		if a.get("n")!=antes.n or a.get("fps")!=antes.fps or a.get("loop")!=false or a.seq.size()!=int(a.n):return false
		for i in a.seq:
			if i<0 or i>=data.costas.size():return false
		# O borrão só engana o olho se passar num único passo.
		var q:Variant=a.get("quadros")
		if not q is Dictionary or not q.has("borrao") or a.seq.count(q.borrao)>1:return false
		if q.borrao<0 or q.borrao>=data.costas.size():return false
		if not a.get("ponto") is Array or a.ponto.size()!=2:return false
	return true

static func golpes_info() -> Dictionary:
	if not golpes_checked:
		golpes_checked=true
		var source:Variant=JSON.parse_string(FileAccess.get_file_as_string(GOLPES+"golpes.json"))
		if golpes_valid(source):golpes=source
		else:push_error("Atlas de golpes incompleto: "+GOLPES+"golpes.json. Usando as folhas de antes.")
	return golpes

## Quem tem um só passo de preparo mostra o borrão no fim dele, no último quadro de tela
## antes do contato. Os outros já o trazem no "seq".
static func borrao(p: Player) -> int:
	var a:Dictionary=p._info.anims[p.anim]
	var passo:=p.anim_t*float(a.fps)-float(p.move.get("from",99))
	return int(a.quadros.borrao) if passo>=-minf(.45,.8*p.anim_rate) and passo<0. and not a.seq.has(a.quadros.borrao) else -1

static func skin() -> String:
	return "classica" if Sheets.dressed.is_empty() else Sheets.dressed

## Folha dos golpes novos da roupa atual; vazio quando ela não tem.
static func golpes_png() -> String:
	var path := GOLPES+skin()+".png"
	return path if Settings.poses_novas and ResourceLoader.exists(path) else ""

## Qual folha desenha esta animação agora.
static func folha(actor: Actor, anim: String) -> Dictionary:
	var extra := Extra.folha(actor,anim)
	if not extra.is_empty():return extra
	if actor.sheet!="isis":return Sheets.meta(actor.sheet)
	var m := actor.move
	if Settings.poses_novas and actor.state==Actor.State.ATTACK and m.get("arma_serie","")=="soco" and m.get("anim","")==anim and actor.grow==1.0:
		if golpes_info().get("anims",{}).has(anim) and not golpes_png().is_empty():return golpes
	return info() if DATA.has(anim) and not info().is_empty() else Sheets.meta("isis")

# A textura principal e sua máscara precisam continuar vivas enquanto o
# sprite mostra os chutes. Sem estas referências são decodificadas e enviadas
# à GPU de novo no primeiro quadro de cada retorno.
var _regular: Texture2D
var _parts: Texture2D
## Folhas de golpe já abertas da roupa atual: a série alterna entre as pastas.
var _folhas := {}
const KICK_PARTS := preload("res://assets/chutes/pecas.png")
const GOLPES_PARTS := preload("res://assets/golpes_v077/pecas.png")

func release_pose() -> void:
	_regular = null
	_parts = null

func guarda(path: String) -> Texture2D:
	if not _folhas.has(path):
		if _folhas.size() >= 4:
			_folhas.clear()
		_folhas[path] = load(path)
	return _folhas[path]

func dress(actor: Actor, sheet: Dictionary) -> void:
	var active := not is_same(sheet, Sheets.meta(actor.sheet))
	var extra: String = sheet.get("nome","")
	var antiga: Texture2D = preload("res://scripts/figurino_flor.gd").sheet("") if actor.sheet=="flor" else Sheets.texture(actor.sheet)
	var novas := active and is_same(sheet, golpes)
	actor._info = sheet
	actor.body.frame = 0
	if active:
		var path := (GOLPES if novas else DIR) + skin() + ".png" if extra.is_empty() else Extra.DIR+extra+".png"
		_regular = antiga
		_parts = load(Sheets.DIR + actor.sheet + "_pecas.png")
		actor.body.texture = guarda(path)
	else:
		actor.body.texture = _regular if _regular else antiga
	actor.body.hframes = int(actor._info.cols)
	actor.body.vframes = int(actor._info.rows)
	Outfit.apply(actor)
	if active:
		actor.mat.set_shader_parameter("parts", guarda(Extra.DIR+extra+"_pecas.png") if not extra.is_empty() else (GOLPES_PARTS if novas else KICK_PARTS))
	else:
		release_pose()

# Todas as rotas são finitas. Nenhuma emenda dispara um especial.
static func path(weapon: String, low: bool) -> Array:
	if weapon=="martelo":
		return ["rasteira","m6","crescente","m4"] if low else ["m1","crescente","s2"]
	var end := "f3" if weapon in ["patas","foice","guitarra"] else "f4"
	return ["rasteira","x2",end] if low else ["x1","crescente","f4" if end=="f3" else "f3"]
