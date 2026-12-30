class_name Actor
extends Node2D
## Base de quem luta: posição no chão (x, z), altura, animação, dano e queda.

enum State { IDLE, WALK, JUMP, ATTACK, HURT, FLY, DOWN, WAKE, STUN, BUBBLE, DANCE, OUTRO }

const Z_MIN := 2.0
const Z_MAX := 52.0
## z = 0 é a borda da frente da tela; z maior fica mais ao fundo.
const FRONT_Y := 175.0
const DEPTH := 0.95
const Z_TOL := 9.0
const GRAVITY := 620.0

signal landed(actor: Actor)
signal attack_started(actor: Actor)
signal bounced(actor: Actor)

var sheet: String = "isis"
var state: State = State.IDLE
var facing: int = 1
var world_x: float = 40.0
var world_z: float = 22.0
var height: float = 0.0
## Altura do chão que sustenta o ator, a peça em que ele está e a lateral em que esbarrou (ver Terrain).
var ground: float = 0.0
var plat: Variant = null
var bumped: Variant = null
## Levanta só o desenho: usado por quem está montado.
var seat: float = 0.0
var vx: float = 0.0
var vy: float = 0.0
var hp: int = 12
var max_hp: int = 12
var speed: float = 80.0
var depth_speed: float = 54.0
var invuln: float = 0.0
var state_t: float = 0.0
var flash: float = 0.0:
	set(v):
		if v > flash:
			_apanhou()
		flash = v
var jolt: float = 0.0
var stun_t: float = 0.0
var juggle: int = 0
var dead: bool = false
var gone: bool = false
var half_width: float = 8.0
var body_height: float = 42.0
## Folga na profundidade para acertar quem é muito largo (o coração da máquina).
var deep: float = 0.0
## Limites da arena: quem voa bate e volta.
var bound_l: float = -INF
var bound_r: float = INF
## Tamanho do desenho: 1 é o normal. Usado em efeitos como inchar e encolher.
var grow: float = 1.0
var stretch: Vector2 = Vector2.ONE

## Golpe em andamento; ver Player.MOVES e Enemy.TYPES para os campos.
var move: Dictionary = {}
var already_hit: Array = []

var anim: String = ""
var anim_t: float = 0.0
var anim_rate: float = 1.0
var body: Sprite2D
var shadow: Sprite2D
var contato: Sprite2D
var mat: ShaderMaterial
var _info: Dictionary = {}
var _hurt_alt: bool = false
var _close_name := ""
var _close_frame := -1

## Preserva body.frame, o ponto de apoio, o encaixe da arma e as colisões.
## Cada roupa tem apenas as 16 poses ampliadas do provador. Mantém só
## a seleção ativa em memória durante os golpes da loja de armas.
var _look_path := ""
var _look_color: Texture2D
var _look_parts: Texture2D

var _enlarged := false

func _sync_close() -> void:
	var zoom := grow > 1.1
	var source := ""
	var look := ""
	if sheet == "loba" and Sheets.dressed.is_empty():
		source = sheet
	elif zoom and sheet == "flor" and body.frame <= 31 and body.texture == preload("res://assets/sprites/flor.png"):
		source = sheet
	elif zoom and sheet == "isis":
		if Sheets.dressed.is_empty():
			if body.frame <= 50:
				source = sheet
		else:
			look = "roupas/isis_" + Sheets.dressed
	if _look_path != look:
		_look_path = look
		_look_color = null
		_look_parts = null
		if not look.is_empty():
			var base := "res://assets/close/" + look
			if ResourceLoader.exists(base+".png") and ResourceLoader.exists(base+"_pecas.png"):
				_look_color = load(base+".png")
				_look_parts = load(base+"_pecas.png")
	var dressed := _look_color != null and anim == "idle" and body.frame < 16
	if dressed:
		source = look
	if source != _close_name:
		_close_frame = -1
		_close_name = source
		if source.is_empty():
			mat.set_shader_parameter("close_grid", Vector2.ZERO)
			mat.set_shader_parameter("close_color", null)
			mat.set_shader_parameter("close_parts", null)
		else:
			var path := "res://assets/close/" + source
			mat.set_shader_parameter("close_color", _look_color if dressed else load(path+".png"))
			mat.set_shader_parameter("close_parts", _look_parts if dressed else load(path+"_pecas.png"))
			mat.set_shader_parameter("close_grid", Vector2(body.hframes,body.vframes))
	var enlarged := zoom and source.is_empty()
	if enlarged != _enlarged:
		_enlarged = enlarged
		mat.set_shader_parameter("enlarged", enlarged)
	if not source.is_empty() and _close_frame != body.frame:
		_close_frame = body.frame
		var cols := 4 if dressed else 8
		var rows := 4.0 if dressed or sheet=="flor" else 7.0
		mat.set_shader_parameter("close_rect",Vector4(float(body.frame%cols)/cols,floorf(float(body.frame)/cols)/rows,1.0/cols,1.0/rows))

func build(p_sheet: String, x: float, z: float) -> void:
	sheet = p_sheet
	world_x = x
	world_z = z
	hp = max_hp
	_info = Sheets.meta(sheet)
	shadow = Sprite2D.new()
	shadow.texture = preload("res://scripts/atmosfera.gd").halo()
	shadow.self_modulate = Color("0e0628df")
	_size_shadow()
	add_child(shadow)
	if sheet in ["isis","flor","loba"]:
		_movimento71=preload("res://scripts/movimento71.gd").new()
		# Núcleo dos pés preso à mesma projeção da penumbra. Some na decolagem.
		contato=Sprite2D.new()
		contato.texture=shadow.texture
		contato.self_modulate=Color("130b2c")
		contato.scale=Vector2(.66,.45)
		shadow.add_child(contato)
	body = Sheets.sprite(sheet)
	body.texture_filter = TEXTURE_FILTER_LINEAR
	body.centered = false
	mat = ShaderMaterial.new()
	mat.shader = preload("res://scripts/flash.gdshader")
	body.material = mat
	add_child(body)
	play("idle")
	sync_view()

# --- animação ----------------------------------------------------------

func has_anim(p_anim: String) -> bool:
	return _info["anims"].has(p_anim)

func play(p_anim: String, restart: bool = false) -> void:
	if anim == p_anim and not restart:
		return
	anim = p_anim
	anim_t = 0.0
	anim_rate = 1.0

func frame_index() -> int:
	var a: Dictionary = _info["anims"][anim]
	var i := int(anim_t * float(a["fps"]))
	var n := int(a["n"])
	return i % n if a["loop"] else mini(i, n - 1)

## Para animações em que o quadro vem de outra medida, como a velocidade do pulo.
func hold_frame(i: int) -> void:
	anim_t = (i + 0.5) / float(_info["anims"][anim]["fps"])

func anim_done() -> bool:
	var a: Dictionary = _info["anims"][anim]
	return not a["loop"] and anim_t * float(a["fps"]) >= float(a["n"])

func set_state(s: State, p_anim: String) -> void:
	state = s
	state_t = 0.0
	play(p_anim, true)

func flipped() -> bool:
	return facing < 0

# Linhas da sola medidas nas folhas originais (alfa > 0,5).
# Apenas repouso e passos apoiados. Os quadros de voo preservam a passada.
const SOLA := {
	"isis.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_abobora.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_aranha.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_astronauta.png": [4,4,4,4,4,4,4,4,4,3,3,3,3,3,3,3,3,2,3,2,2,2,3,2,3,2,2,2,4,1,0,0,4,1,0,0,5,5,5,4,4,4,5,4,4,5,0,0,0,0,0,5,5,4,4],
	"isis_bailarina.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_bombeira.png": [3,4,4,4,4,4,4,4,3,3,3,3,3,3,3,3,2,2,3,2,2,2,2,2,3,2,2,2,4,1,0,0,4,1,0,0,5,5,5,4,3,4,5,4,4,5,0,0,0,0,0,5,5,4,3],
	"isis_borboleta.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_cavaleira.png": [3,3,3,4,4,4,3,3,3,3,3,3,3,3,3,3,2,2,3,1,2,2,2,2,3,1,2,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,5,0,0,0,0,0,5,4,4,3],
	"isis_ceifadora.png": [4,4,4,4,3,3,3,3,3,3,4,4,4,4,4,4,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,5,4,4,5,6,4,4,7,5,6,0,0,0,0,0,5,4,4,5],
	"isis_diabinha.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_dinossaura.png": [4,4,4,4,4,4,4,4,4,4,3,3,3,3,3,4,3,3,3,2,2,2,3,2,3,2,2,3,4,1,0,0,4,1,0,0,5,5,5,4,4,4,5,4,4,5,0,0,0,0,0,6,5,4,4],
	"isis_doutora.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_elfa.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_esqueletinha.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_fada.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_frankenstina.png": [3,4,4,4,4,4,4,4,3,3,3,3,3,3,3,3,2,2,3,2,2,2,2,2,3,2,2,2,4,1,0,0,4,1,0,0,5,5,5,4,3,4,5,4,4,5,0,0,0,0,0,5,5,4,3],
	"isis_gata.png": [3,3,4,4,4,4,4,3,3,3,3,3,3,3,3,3,2,2,3,2,2,2,2,2,3,2,2,2,4,0,0,0,4,0,0,0,5,5,4,4,3,4,4,4,4,5,0,0,0,0,0,5,4,4,3],
	"isis_heroina.png": [3,3,3,4,4,4,3,3,3,3,3,3,3,3,3,3,2,2,3,1,2,2,2,2,3,1,2,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,5,0,0,0,0,0,5,4,4,3],
	"isis_joaninha.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_lobisomem.png": [4,4,4,4,4,4,4,4,4,4,3,3,3,3,3,4,3,3,3,2,2,2,3,2,3,2,2,3,4,1,0,0,4,1,0,0,5,5,5,4,4,4,5,4,4,5,0,0,0,0,0,6,5,4,4],
	"isis_medusa.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,6,4,3,3],
	"isis_mumia.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_noiva.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,2,1,2,2,2,2,2,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,6,0,0,0,0,0,7,4,3,3],
	"isis_pirata.png": [3,3,3,4,4,4,3,3,3,3,3,3,3,3,3,3,2,2,3,1,2,2,2,2,3,1,2,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,5,0,0,0,0,0,5,4,4,3],
	"isis_polvo.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_rainha.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,5,0,0,0,0,0,7,4,3,3],
	"isis_sereia.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,3,1,2,2,2,2,3,1,2,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,5,0,0,0,0,0,5,4,3,3],
	"isis_unicornio.png": [3,4,4,4,4,4,4,4,3,3,3,3,3,3,3,3,2,3,3,3,2,2,2,3,3,3,2,2,4,1,0,0,4,1,0,0,6,5,5,4,3,4,4,4,6,6,0,0,0,0,0,6,6,4,3],
	"isis_vampirinha.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_vodu.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"isis_zumbizinha.png": [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,2,2,2,1,1,2,2,2,2,1,1,2,4,0,0,0,4,0,0,0,4,4,4,3,3,4,4,4,4,4,0,0,0,0,0,5,4,3,3],
	"flor.png": [2,2,1,2,2,2,2,2,2,0,-1,0,2,0,-1,0],
	"piloto.png": [2,2,2,2,2,2,2,2,2,0,-1,1,2,0,-1,0],
	"florista.png": [2,2,2,2,2,2,2,2,2,0,-1,1,2,0,-1,0],
	"bosque.png": [2,2,2,2,2,2,2,2,2,0,-1,1,2,0,-1,0],
	"dragao.png": [2,2,2,2,2,2,2,2,2,0,-1,1,2,0,-1,0],
	"estrela.png": [2,2,2,2,2,2,2,2,2,0,-1,1,2,0,-1,0],
}
var _movimento71
var _sapato:Texture2D
var _passos:Array=[]

func apoio_visual() -> float:
	if plat!=null and plat.get("on",false):
		return float(plat.top)
	return ground

func sync_view() -> void:
	position = Sheets.snap(Vector2(world_x, feet_y() - height))
	if contato!=null:
		# Uma só quantização em coordenadas do mundo, inclusive com pratos móveis.
		var plane:=apoio_visual()
		var gap:=maxf(0.,ground+height-plane)
		shadow.position=Sheets.snap(Vector2(world_x,depth_y()-plane))-position
		shadow.modulate.a=lerpf(1.,.49,smoothstep(0.,72.,gap))
		contato.modulate.a=1.-smoothstep(1.,13.,gap)
	else:
		shadow.position = Sheets.snap(Vector2(0, height))
		shadow.modulate.a = clampf(1.0 - height / 90.0, 0.35, 1.0)
	# Quem está mais perto da câmera (pé mais baixo na tela) é desenhado por cima.
	z_index = int(depth_y())
	if plat!=null and plat.get("on",false) and plat.has("node") and is_instance_valid(plat.node):
		# A tolerância da beirada não pode colocar pés ou sombra atrás da peça.
		z_index=maxi(z_index,plat.node.z_index+1)
	var a: Dictionary = _info["anims"][anim]
	body.frame = Sheets.frame_at(a, frame_index())
	if _movimento71!=null and sheet in ["isis","flor"]:
		body.frame=_movimento71.pose(self,body.frame)
	if sheet in ["isis","flor","loba"]:
		_sync_close()
	var flip := flipped()
	body.flip_h = flip
	var k := Sheets.ART * grow
	var ox := float(_info["ox"])
	# "stretch" amassa e estica o corpo a partir dos pés (preparo e soltura de golpe, pouso).
	# Não reamostrar as mechas e as orelhas durante um passo ou pouso.
	var kv := Vector2(k,k) if sheet in ["isis","flor","loba"] else Vector2(k * stretch.x, k * stretch.y)
	body.scale = kv
	body.position = Vector2(ox - float(_info["w"]) if flip else -ox, -float(_info["oy"])) * kv - Vector2(0, Sheets.snap(Vector2(0, seat)).y)
	if contato!=null and seat==0. and grow==1. and height<=0. and anim in ["idle","walk","run","land","turn","stop","squat"]:
		if _sapato!=body.texture:
			_sapato=body.texture
			_passos=SOLA.get(_sapato.resource_path.get_file(),[])
		if sheet=="flor" and body.frame==42:
			body.position.y-=3.*Sheets.ART
		elif body.frame<_passos.size():
			body.position.y-=float(_passos[body.frame])*Sheets.ART
	body.position = Sheets.snap(body.position)
	if jolt > 0.0:
		# Tremida curta de quem levou o golpe.
		body.position.x += (1.0 if Engine.get_physics_frames() % 4 < 2 else -1.0) * Sheets.ART
	_pintar_clarao()

## Um golpe acabou de acender "flash". Os inimigos respondem com a piscada e o amassado.
func _apanhou() -> void:
	pass

func _pintar_clarao() -> void:
	mat.set_shader_parameter("flash", 0.22 if flash > 0.0 else 0.0)

# --- espaço ------------------------------------------------------------

## Onde os pés ficam na tela quando o ator está no chão dele.
func feet_y() -> float:
	return FRONT_Y - world_z * DEPTH - ground

## Só a profundidade, sem a altura do terreno: decide quem é desenhado na frente.
func depth_y() -> float:
	return FRONT_Y - world_z * DEPTH

func hurt_box() -> Rect2:
	return Rect2(world_x - half_width, -ground - height - body_height, half_width * 2.0, body_height)

## Caixa do golpe no plano x/altura; a profundidade é testada à parte.
func attack_box() -> Rect2:
	var reach := float(move.get("reach", 0.0))
	var x := world_x if facing > 0 else world_x - reach
	var up := ground + height
	if move.get("around", false):
		return Rect2(world_x - reach, -up - 52.0, reach * 2.0, 60.0)
	return Rect2(x, -up - float(move.get("top", 40.0)), reach, float(move.get("tall", 34.0)))

func attack_active() -> bool:
	if state != State.ATTACK or move.is_empty() or anim != move["anim"]:
		return false
	var f := frame_index()
	return f >= int(move["from"]) and f <= int(move["to"])

func can_be_hit() -> bool:
	return not dead and invuln <= 0.0 and not state in [State.DOWN, State.WAKE, State.OUTRO]

func is_busy() -> bool:
	return dead or state in [State.HURT, State.FLY, State.DOWN, State.WAKE, State.STUN, State.BUBBLE, State.DANCE, State.OUTRO]

# --- golpes e dano -----------------------------------------------------

func start_move(m: Dictionary) -> void:
	move = m
	already_hit.clear()
	set_state(State.ATTACK, m["anim"])
	attack_started.emit(self)

## lift > 0 joga para o alto com essa velocidade. hint diz como o inimigo some se for o golpe final.
func take_hit(from_x: float, damage: int, knock: float, lift: float, _hint: String = "") -> void:
	hp = maxi(hp - damage, 0)
	flash = 0.09
	jolt = 0.16
	var away := 1.0 if world_x >= from_x else -1.0
	facing = int(-away)
	if hp <= 0:
		dead = true
	if lift > 0.0 or dead or height > 0.0:
		if height > 0.0:
			juggle += 1
		vx = away * maxf(knock, 70.0)
		vy = lift if lift > 0.0 else 150.0
		if juggle > 3:
			vy = minf(vy, 90.0)      # depois de alguns golpes no ar, cai de vez
		height = maxf(height, 0.1)
		set_state(State.FLY, "fly")
	else:
		vx = away * knock
		_hurt_alt = not _hurt_alt
		set_state(State.HURT, "hurt2" if _hurt_alt and has_anim("hurt2") else "hurt")

func stun(t: float) -> void:
	stun_t = t
	set_state(State.STUN, "hurt")

## Avança os estados comuns. Devolve true quando o estado controla o corpo.
func tick_common(delta: float) -> bool:
	if _movimento71!=null:_movimento71.tick(delta)
	anim_t += delta * anim_rate
	state_t += delta
	invuln = maxf(invuln - delta, 0.0)
	flash = maxf(flash - delta, 0.0)
	jolt = maxf(jolt - delta, 0.0)
	match state:
		State.HURT:
			world_x += vx * delta
			vx = move_toward(vx, 0.0, 420.0 * delta)
			if state_t > 0.3:
				set_state(State.IDLE, "idle")
			return true
		State.STUN:
			world_x += vx * delta
			vx = move_toward(vx, 0.0, 600.0 * delta)
			stun_t -= delta
			if stun_t <= 0.0:
				set_state(State.IDLE, "idle")
			return true
		State.FLY:
			world_x += vx * delta
			if (world_x < bound_l and vx < 0.0) or (world_x > bound_r and vx > 0.0):
				world_x = clampf(world_x, bound_l, bound_r)
				if absf(vx) > 80.0:
					vx = -vx * 0.5
					bounced.emit(self)
				else:
					vx = 0.0
			vy -= GRAVITY * delta
			height += vy * delta
			if height <= 0.0:
				height = 0.0
				if vy < -150.0:
					vy = -vy * 0.32
					vx *= 0.5
					height = 0.1
				else:
					vx = 0.0
					juggle = 0
					set_state(State.DOWN, "down")
				landed.emit(self)
			return true
		State.DOWN:
			if dead:
				_dead_down()
			elif state_t > 0.5:
				set_state(State.WAKE, "wake")
			return true
		State.WAKE:
			if anim_done() or state_t > 0.4:
				invuln = maxf(invuln, wake_invuln())
				set_state(State.IDLE, "idle")
			return true
	return false

func _dead_down() -> void:
	if state_t > 0.45:
		gone = true

func wake_invuln() -> float:
	return 0.25

func clamp_depth() -> void:
	world_z = clampf(world_z, Z_MIN, Z_MAX)


func _size_shadow() -> void:
	shadow.scale = Vector2(half_width * 3.85, 9.0 if half_width < 12.0 else 14.4) / shadow.texture.get_size()
