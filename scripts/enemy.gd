class_name Enemy
extends Actor
## Zumbis comuns: cercam a Isis, atacam em turnos (ver Game._assign_tokens) e somem de vários jeitos.

const Pattern = preload("res://scripts/ataques.gd")
var pattern: Pattern
var in_view := true
const TYPES := {
	"mordeficha": {"name": "MORDEFICHA", "hp": 6, "speed": 39.0, "range": 50.0, "windup": 0.54, "cool": 1.1, "half": 9.0, "tall": 44.0, "score": 115, "fruit": 1, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 2, "reach": 36.0, "top": 38.0, "tall": 30.0, "dmg": 1, "knock": 65.0, "lift": 0.0, "step": 70.0, "sound": "mordida"}},
	"pisca": {"name": "PISCA", "fly": true, "hover": 23.0, "hp": 5, "speed": 68.0, "range": 104.0, "windup": 0.58, "cool": 1.35, "half": 9.0, "tall": 44.0, "score": 125, "fruit": 1, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 2, "reach": 39.0, "top": 38.0, "tall": 30.0, "dmg": 1, "knock": 78.0, "lift": 0.0, "step": 102.0, "sound": "mordida"}},
	"caramelo": {"name": "CARAMELO", "hp": 8, "speed": 30.0, "range": 103.0, "windup": 0.62, "cool": 1.3, "half": 9.0, "tall": 44.0, "score": 120, "fruit": 1, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 2, "reach": 31.0, "top": 38.0, "tall": 30.0, "dmg": 1, "knock": 85.0, "lift": 40.0, "step": 45.0, "sound": "mordida"}},
	"rodaranha": {"name": "RODARANHA", "hp": 5, "speed": 59.0, "range": 70.0, "windup": 0.48, "cool": 1.1, "half": 9.0, "tall": 44.0, "score": 135, "fruit": 1, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 2, "reach": 33.0, "top": 38.0, "tall": 30.0, "dmg": 1, "knock": 54.0, "lift": 0.0, "step": 80.0, "sound": "mordida"}},
	"suspiro": {"name": "SUSPIRO", "fly": true, "hover": 16.0, "hp": 8, "speed": 37.0, "range": 106.0, "windup": 0.7, "cool": 1.45, "half": 9.0, "tall": 44.0, "score": 145, "fruit": 1, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 2, "reach": 38.0, "top": 38.0, "tall": 30.0, "dmg": 1, "knock": 90.0, "lift": 54.0, "step": 60.0, "sound": "mordida"}},
	"bocejo": {"name": "BOCEJO", "hp": 7, "speed": 36.0, "range": 26.0, "windup": 0.45, "cool": 1.1, "half": 9.0, "tall": 44.0, "score": 100, "fruit": 1, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 2, "reach": 34.0, "top": 38.0, "tall": 30.0, "dmg": 1, "knock": 70.0, "lift": 0.0, "step": 50.0, "sound": "mordida"}},
	"rodinha": {"name": "RODINHA", "hp": 5, "speed": 84.0, "range": 38.0, "windup": 0.36, "cool": 1.4, "half": 8.0, "tall": 40.0, "score": 150, "fruit": 1, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 3, "reach": 32.0, "top": 34.0, "tall": 28.0, "dmg": 1, "knock": 90.0, "lift": 0.0, "step": 130.0, "sound": "chute"}},
	"algodao": {"name": "ALGODÃO", "hp": 18, "speed": 27.0, "range": 44.0, "windup": 0.75, "cool": 1.6, "half": 14.0, "tall": 58.0, "score": 400, "fruit": 3, "armor": true, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 3, "reach": 56.0, "top": 44.0, "tall": 46.0, "dmg": 3, "knock": 160.0, "lift": 170.0, "step": 20.0, "sound": "marreta", "heavy": true}},
	# Jogam de longe, dão carrinho, pulam em bando ou aguentam muito: aparecem da segunda área em diante.
	"gelado": {"name": "GELADO", "hp": 6, "speed": 40.0, "range": 118.0, "windup": 0.6, "cool": 2.2, "half": 9.0, "tall": 44.0, "score": 200, "fruit": 1, "cures": true,
		"move": {"anim": "attack", "from": 99, "to": 3, "fire": 2, "shoot": true, "reach": 0.0, "dmg": 1, "knock": 60.0, "lift": 0.0, "step": 0.0, "sound": "mordida"}},
	"pirulito": {"name": "PIRULITO", "hp": 8, "speed": 98.0, "range": 58.0, "windup": 0.5, "cool": 1.7, "half": 8.0, "tall": 40.0, "score": 250, "fruit": 2, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 4, "reach": 32.0, "top": 34.0, "tall": 28.0, "dmg": 2, "knock": 140.0, "lift": 120.0, "step": 200.0, "sound": "chute", "heavy": true}},
	"pipoca": {"name": "PIPOCA", "hp": 3, "speed": 78.0, "range": 30.0, "windup": 0.28, "cool": 0.9, "half": 8.0, "tall": 20.0, "score": 120, "fruit": 1, "cures": false, "small": true,
		"move": {"anim": "attack", "from": 1, "to": 3, "reach": 24.0, "top": 26.0, "tall": 24.0, "dmg": 1, "knock": 60.0, "lift": 0.0, "step": 120.0, "sound": "mordida"}},
	"chiclete": {"name": "CHICLETÃO", "hp": 26, "speed": 32.0, "range": 46.0, "windup": 0.65, "cool": 1.4, "half": 14.0, "tall": 58.0, "score": 600, "fruit": 4, "armor": true, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 3, "reach": 58.0, "top": 44.0, "tall": 46.0, "dmg": 3, "knock": 170.0, "lift": 180.0, "step": 26.0, "sound": "marreta", "heavy": true}},
	# Voa fora do alcance dos golpes do chão e desce de tempos em tempos para morder: pulo, gancho ou brinquedo resolvem.
	"morcegoma": {"name": "MORCEGOMA", "small": true, "fly": true, "hover": 50.0, "hp": 4, "speed": 64.0, "range": 26.0, "windup": 0.4, "cool": 1.6, "half": 9.0, "tall": 20.0, "score": 220, "fruit": 2, "cures": false,
		"move": {"anim": "attack", "from": 1, "to": 3, "reach": 24.0, "top": 26.0, "tall": 24.0, "dmg": 1, "knock": 70.0, "lift": 0.0, "step": 110.0, "sound": "mordida"}},
	# Os quatro capangas do Sorvetão, um por área.
	"manivela": {"name": "DONA MANIVELA", "boss": true, "size": 1.3, "hp": 104, "speed": 58.0, "range": 96.0, "windup": 0.75, "cool": 1.5, "half": 15.0, "tall": 62.0, "score": 3000, "fruit": 6, "armor": true, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 4, "reach": 59.0, "top": 46.0, "tall": 44.0, "dmg": 2, "knock": 170.0, "lift": 150.0, "step": 230.0, "sound": "marreta", "heavy": true}},
	"canudo": {"name": "CAPITÃO CANUDO", "boss": true, "size": 1.3, "fan": 3, "hp": 130, "speed": 42.0, "range": 128.0, "windup": 0.8, "cool": 2.0, "half": 15.0, "tall": 62.0, "score": 3500, "fruit": 6, "armor": true, "cures": true,
		"move": {"anim": "attack", "from": 99, "to": 3, "fire": 2, "shoot": true, "reach": 0.0, "dmg": 1, "knock": 70.0, "lift": 0.0, "step": 0.0, "sound": "esguicho"}},
	"reflexo": {"name": "MADAME REFLEXO", "boss": true, "size": 1.3, "blink": true, "hp": 112, "speed": 54.0, "range": 52.0, "windup": 0.6, "cool": 1.1, "half": 13.0, "tall": 66.0, "score": 4000, "fruit": 6, "armor": true, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 3, "reach": 66.0, "top": 48.0, "tall": 46.0, "dmg": 2, "knock": 150.0, "lift": 120.0, "step": 30.0, "sound": "marreta", "heavy": true}},
	"barao": {"name": "BARÃO ALGODÃO", "boss": true, "size": 1.3, "fly": true, "hover": 46.0, "hp": 106, "speed": 60.0, "range": 50.0, "windup": 0.7, "cool": 1.3, "half": 15.0, "tall": 62.0, "score": 5000, "fruit": 8, "armor": true, "cures": true,
		"move": {"anim": "attack", "from": 1, "to": 3, "reach": 54.0, "top": 46.0, "tall": 46.0, "dmg": 3, "knock": 170.0, "lift": 170.0, "step": 40.0, "sound": "marreta", "heavy": true}},
	# Não anda nem ataca sozinho: quem manda nele é a CenaCoracao.
	"coracao": {"name": "CORAÇÃO DA MÁQUINA", "boss": true, "still": true, "hp": 96, "speed": 0.0, "range": 0.0, "windup": 1.0, "cool": 1.0, "half": 48.0, "tall": 116.0, "score": 10000, "fruit": 0, "cures": false, "move": {}},
	"bolinha": {"name": "BOLINHA", "small": true, "hp": 2, "speed": 58.0, "range": 28.0, "windup": 0.36, "cool": 1.2, "half": 8.0, "tall": 20.0, "score": 80, "fruit": 1, "cures": false,
		"move": {"anim": "attack", "from": 1, "to": 3, "reach": 24.0, "top": 26.0, "tall": 24.0, "dmg": 1, "knock": 60.0, "lift": 0.0, "step": 90.0, "sound": "mordida"}},
}
## Efeitos sorteados da Vacina Maluca.
const DOSES := ["balloon", "shrink", "dance", "hiccup"]

## O jogo desenha o efeito pedido: poça, cabeça que salta, estouro, notas, confete...
signal outro_fx(e: Enemy, what: String)
signal died(e: Enemy)
signal growled(e: Enemy)
## Zumbi que joga de longe soltou a bola de sorvete.
signal shot(e: Enemy)
## Voador: começou a descer para atacar.
signal dive(e: Enemy)
## Chefe: mudou de fase de vida (1 ou 2) e começou o especial (o jogo desenha os avisos no chão).
signal phase_up(e: Enemy)
signal boss_special(e: Enemy)

## Quanto um chefe aguenta antes de cair: uns três combos completos.
const POISE := 24
## Tempo de preparo do especial do chefe, com os avisos já no chão.
const CAST := 1.3

var kind: String = "bocejo"
var info: Dictionary = {}
var has_token: bool = false
var cooldown: float = 0.6
var _pressure := 0.0
var winding: bool = false
var _wound: bool = false
var _pop: float = 0.0
var _squash: float = 0.0
## Resposta ao golpe: branco por 3 quadros e vermelho claro por 4, no máximo 3 vezes por segundo
## na tela inteira. Quem apanha no mesmo quadro pisca junto e não gasta outra vaga.
## O golpe leve espera ESPERA e usa só 2 das 3 vagas; a terceira fica para o golpe forte.
const BRANCO := Color("fffdf5")
const VERMELHO := Color("ff6b6b")
const ESPERA := 0.5
## Golpe pesado avulso ou final da série. Quem bate liga antes de take_hit.
var forte := false
var _clarao: float = INF
## Engine.get_physics_frames() em que cada piscada do último segundo começou, de todos os inimigos.
static var piscadas: Array[int] = []
var _baque: float = 0.0
var slot: float = 0.0
var wander: float = 0.0
var walk_v: Vector2 = Vector2.ZERO

## Jeito de sumir depois de derrotado e passo em que essa cena está.
var death: String = ""
var step: int = 0
var step_t: float = 0.0
var away: float = 1.0
var cure_me: bool = false
var bandage: bool = false
var bubble_t: float = 0.0
var dance_t: float = 0.0
var flee_x: float = 0.0
var bubble_node: Sprite2D
var shot_done: bool = false
var fly_t: float = 0.0
var target_x: float = 0.0
var hop: Vector2 = Vector2.ZERO
var was_low: bool = false
## Chefes: fase de vida (0, 1, 2), resistência a cair, golpes que ainda faltam no combo e especial.
var phase: int = 0
var poise: int = POISE
var combo_left: int = 0
var phase_t: float = 0.0
var casting: float = 0.0
var special_cd: float = 4.0
var exposed:=false
const TITAN_SIZE:={"manivela":1.95,"canudo":1.85,"reflexo":1.80,"barao":1.60,"coracao":1.07}
# Medidas do tronco nas folhas em escala final, sem arma, acessório e suporte.
# x: meia largura em unidades de jogo, y: sola abaixo de oy no PNG.
const TITAN_BODY:={"manivela":Vector2(19,3),"canudo":Vector2(19,3),
	"reflexo":Vector2(16,2),"barao":Vector2(21,4),"coracao":Vector2(51.36,0)}
const ARENA_MARGIN:=46.0
var titan:=false

## Cópia da Madame Reflexo: some com um golpe. "copy" é o golpe que a de verdade está imitando.
var fake: bool = false
var copy: String = ""
## Quem voa e perdeu a nuvem fica no chão por este tempo (ver CenaTorre).
var grounded: float = 0.0
## Casca fechada: os golpes batem e não machucam.
var shut: bool = false

## level: número da área. Cada área deixa os zumbis um pouco mais resistentes e rápidos.
func setup(p_kind: String, x: float, z: float, level: int = 0) -> void:
	kind = p_kind
	info = TYPES[kind]
	_pressure = clampf(level / 4.0, 0.0, 1.0)
	max_hp = int(round(float(info["hp"]) * (1.0 + 0.06 * level)))
	speed = float(info["speed"]) * (1.0 + 0.02 * level)
	depth_speed = speed * 0.7
	half_width = info["half"]
	body_height = info["tall"]
	facing = -1
	slot = randf_range(-1.0, 1.0)
	wander = randf() * TAU
	cooldown = randf_range(0.3, 1.0)
	fly_t = randf_range(0.0, 3.0)
	grow = float(info.get("size", 1.0))
	if kind in TITAN_SIZE:
		var ratio:=float(TITAN_SIZE[kind])/grow
		grow=TITAN_SIZE[kind]
		titan=true
		half_width=TITAN_BODY[kind].x
		body_height*=ratio
		if kind!="coracao":
			deep=3.5
		if not Settings.relaxed:
			max_hp=roundi(max_hp*1.08)
	height = float(info.get("hover", 0.0))
	bubble_node = Sheets.sprite("fx_bolha")
	bubble_node.visible = false
	build(kind, x, z)
	add_child(bubble_node)
	if kind in Pattern.TIMING:
		pattern = Pattern.new()
		pattern.setup(self)
		add_child(pattern)

func score_value() -> int:
	return info["score"]

func display_name() -> String:
	return info["name"]

func hurt_box() -> Rect2:
	var rect:=super.hurt_box()
	if not titan or kind=="coracao":
		return rect
	# Os braços avançam bem mais que o tronco. A parte atingível segue o
	# peito e encolhe no preparo, sem somar o comprimento da arma à vida.
	var tall:=body_height*stretch.y
	var shift:=0.0
	if anim=="attack" and frame_index() in [1,2,3,4]:
		shift=facing*half_width*0.36
		tall*=0.88
	var w:=half_width*stretch.x
	return Rect2(world_x+shift-w,rect.end.y-tall,2*w,tall)

func fit_arena(left:float,right:float,previous:float,dt:float) -> void:
	if dead or state==State.OUTRO or kind=="coracao":
		return
	# O mesmo limite vale durante a aproximação e o ataque. Ao nascer
	# fora do palco, caminhe até a faixa sem saltar para a borda.
	var x:=clampf(world_x,left+ARENA_MARGIN,right-ARENA_MARGIN)
	if x!=world_x:
		if signf(walk_v.x)==signf(world_x-x):
			walk_v.x=0
		world_x=move_toward(clampf(world_x,minf(x,previous),maxf(x,previous)),x,maxf(speed,120.0)*dt)

func sync_view() -> void:
	if pattern != null:
		pattern.restore(self)
	super.sync_view()
	if titan and anim in ["idle","walk","attack","windup","hurt","hurt2"]:
		var sole:float=TITAN_BODY[kind].y
		if sole>0:
			if anim=="attack" and frame_index() in [1,2,3,4]:
				sole+=2
			body.position.y-=Sheets.snap(Vector2(0,sole*body.scale.y)).y
	if pattern != null:
		pattern.sync(self)
	if death == "splat" and step > 0:
		z_index = -5          # grudado na parede, atrás de todo mundo
	bubble_node.visible = state == State.BUBBLE or death == "bubble"
	if bubble_node.visible:
		var s := maxf(body_height, 30.0) / 30.0
		bubble_node.scale = Vector2(s, s) * Sheets.ART
		bubble_node.position = Sheets.snap(Vector2(0, -body_height * 0.5))
		bubble_node.frame = int(state_t * 5.0) % 2

# --- dano --------------------------------------------------------------

func _apanhou() -> void:
	_baque = 5.5 / 60.0
	var agora := Engine.get_physics_frames()
	var segundo := Engine.physics_ticks_per_second
	while not piscadas.is_empty() and agora - piscadas[0] > segundo:
		piscadas.pop_front()
	if piscadas.is_empty() or piscadas[-1] != agora:
		var espera := not piscadas.is_empty() and agora - piscadas[-1] < ESPERA * segundo
		if piscadas.size() >= 3 if forte else (espera or piscadas.size() >= 2):
			return
		piscadas.append(agora)
	_clarao = 0.0

## Avança também na pausa do impacto, para a piscada durar o mesmo em golpe leve e pesado.
func piscar(delta: float) -> void:
	_clarao += delta
	_pintar_clarao()

func _pintar_clarao() -> void:
	var branco := _clarao < 2.5 / 60.0
	mat.set_shader_parameter("flash_color", BRANCO if branco else VERMELHO)
	mat.set_shader_parameter("flash", 0.5 if branco else (0.3 if _clarao < 6.5 / 60.0 else 0.0))

func take_hit(from_x: float, damage: int, knock: float, lift: float, hint: String = "") -> void:
	if exposed and damage>0:
		damage+=maxi(1,roundi(damage*0.25))
	if state == State.OUTRO:
		return
	if info.get("still", false):
		_hit_still(damage)
		return
	if fake:
		dead = true
		gone = true
		outro_fx.emit(self, "blink")
		return
	if state == State.BUBBLE:
		# Estourar a bolha derruba de mais alto.
		outro_fx.emit(self, "pop")
		damage += 1
		lift = maxf(lift, 120.0)
	if info.get("boss", false):
		if phase_t > 0.0:
			return                  # trocando de fase: não leva dano
		if hp > damage:
			# Chefe não cai com qualquer golpe: aguenta uns três combos e só então vai ao chão.
			hp -= damage
			poise -= damage
			flash = 0.09
			jolt = 0.16
			if hp * 3 <= max_hp * (2 - phase) and phase < 2:
				phase += 1
				poise = POISE
				phase_t = 1.5
				winding = false
				casting = 0.0
				combo_left = 0
				special_cd = 0.0 if phase==1 else 2.5
				speed *= 1.12
				set_state(State.ATTACK, "windup")
				phase_up.emit(self)
			elif poise <= 0 and state != State.FLY:
				poise = POISE
				winding = false
				casting = 0.0
				combo_left = 0
				super.take_hit(from_x, 0, 130.0, 170.0, hint)
			return
	# Blindado durante o preparo: golpe leve machuca, mas não interrompe.
	if info.get("armor", false) and winding and lift <= 0.0 and hp > damage:
		hp -= damage
		flash = 0.09
		jolt = 0.16
		return
	winding = false
	cooldown = maxf(cooldown, 0.45)
	var grounded := height <= 0.0
	super.take_hit(from_x, damage, knock, lift, hint)
	away = 1.0 if world_x >= from_x else -1.0
	if dead:
		_begin_death(hint, grounded and lift <= 0.0)

## O coração da máquina não sai do lugar: ou a casca devolve o golpe, ou a vida cai. Quem encerra a luta é a cena.
func _hit_still(damage: int) -> void:
	if dead or damage <= 0:
		return
	if shut or phase_t > 0.0:
		outro_fx.emit(self, "clang")
		return
	hp = maxi(hp - damage, 0)
	flash = 0.09
	jolt = 0.16
	if hp > 0 and hp * 3 <= max_hp * (2 - phase) and phase < 2:
		phase += 1
		phase_t = 1.2
		phase_up.emit(self)

func _begin_death(hint: String, light: bool) -> void:
	death = hint
	if death == "":
		death = ["apart", "melt"].pick_random() if light else "fly"
	if info.get("small", false) and death in ["apart", "splat", "dance", "hiccup"]:
		death = "melt"
	step = 0
	step_t = 0.0
	died.emit(self)
	if death in ["fly", "flat"] and height > 0.0:
		return                 # termina a queda antes; ver _dead_down
	_start_outro()

func _start_outro() -> void:
	set_state(State.OUTRO, "hurt")
	match death:
		"melt":
			play("melt", true)
		"flat":
			play("melt", true)
			anim_rate = 2.6
		"apart":
			outro_fx.emit(self, "head")
			body.visible = false
			shadow.visible = false
		"splat":
			play("fly", true)
		"balloon", "bubble":
			play("puff", true)
		"shrink":
			play("hurt", true)
		"dance":
			play("dance", true)
		"hiccup":
			play("puff", true)
		"fruit":
			_finish(true)

func _dead_down() -> void:
	if death == "flat":
		_start_outro()
	elif state_t > 0.4:
		_finish(true)

func _finish(cure: bool) -> void:
	cure_me = cure and info.get("cures", false)
	gone = true

## Brinquedo de bolhas: prende no ar por um tempo; os fraquinhos saem flutuando de vez.
func bubble() -> void:
	if dead or state == State.OUTRO or state == State.BUBBLE:
		return
	if info.get("boss", false):
		take_hit(world_x - facing, 3, 0.0, 0.0)      # chefe estoura a bolha na hora
		return
	winding = false
	outro_fx.emit(self, "bubble")
	if hp <= 2:
		hp = 0
		dead = true
		death = "bubble"
		died.emit(self)
		_start_outro()
		return
	bubble_t = 3.2
	set_state(State.BUBBLE, "puff")

## Contágio da dança: fica dançando, sem atacar.
func dance(t: float) -> void:
	if dead or state in [State.OUTRO, State.BUBBLE, State.FLY, State.DOWN] or info.get("boss", false):
		return
	winding = false
	dance_t = t
	set_state(State.DANCE, "dance")

## Vacina Maluca: cada dose tem um efeito sorteado. Os grandões aguentam a primeira.
func vaccinate(from_x: float) -> void:
	if dead or state == State.OUTRO:
		return
	bandage = true
	outro_fx.emit(self, "bandage")
	if hp > 9:
		take_hit(from_x, 9, 40.0, 0.0)
		if not dead:
			stun(1.6)
		return
	hp = 1
	take_hit(from_x, 1, 0.0, 0.0, DOSES.pick_random())

# --- vez de agir -------------------------------------------------------

## Antecipação: o corpo se encolhe enquanto prepara o golpe, estica ao soltar e amassa ao pousar.
## É o aviso que a criança lê antes de levar o golpe; tudo suave, sem piscar.
func _shape(delta: float) -> void:
	var want := Vector2.ONE
	var busy: bool = state == State.ATTACK
	if busy and winding:
		var e := sin(clampf(state_t / maxf(float(info["windup"]), 0.01), 0.0, 1.0) * PI * 0.5)
		want = Vector2(1.0 + 0.07 * e, 1.0 - 0.09 * e)
	elif busy and _wound:
		_pop = 0.13
	_wound = busy and winding
	if _pop > 0.0:
		_pop -= delta
		want = Vector2(0.95, 1.08)
	elif _squash > 0.0:
		_squash -= delta
		want = Vector2(1.08, 0.9)
	var baque := _baque > 0.0
	if baque:
		# O golpe espreme o corpo por 2 quadros e o achata por 4, antes de voltar.
		_baque -= delta
		want = Vector2(0.86, 1.16) if _baque > 3.0 / 60.0 else Vector2(1.16, 0.85)
	if state == State.OUTRO:
		want = Vector2.ONE
	if titan or (baque and info.get("boss", false)):
		# O atlas já inclina o corpo. Limitar a deformação adicional mantém
		# o encaixe com a estrutura rígida no fundo.
		want=Vector2.ONE.lerp(want,0.35)
	stretch = stretch.lerp(want, minf(1.0, delta * 20.0))

func tick(delta: float, target: Player) -> void:
	piscar(delta)
	if info.get("still", false):
		anim_t += delta
		state_t += delta
		phase_t = maxf(phase_t - delta, 0.0)
		flash = maxf(flash - delta, 0.0)
		jolt = maxf(jolt - delta, 0.0)
		return
	if pattern != null:
		if state != State.ATTACK:
			winding = false
		elif not in_view or target.gone or target.dead:
			winding = false
			set_state(State.IDLE,"idle")
			cooldown = 0.6
	grounded = maxf(grounded - delta, 0.0)
	_shape(delta)
	match state:
		State.OUTRO:
			_tick_outro(delta, target)
			return
		State.BUBBLE:
			anim_t += delta
			state_t += delta
			flash = maxf(flash - delta, 0.0)
			height = move_toward(height, 30.0 + sin(state_t * 4.0) * 3.0, 70.0 * delta)
			bubble_t -= delta
			if bubble_t <= 0.0:
				outro_fx.emit(self, "pop")
				vy = 0.0
				set_state(State.FLY, "fly")
			return
		State.DANCE:
			anim_t += delta
			state_t += delta
			flash = maxf(flash - delta, 0.0)
			jolt = maxf(jolt - delta, 0.0)
			dance_t -= delta
			if dance_t <= 0.0:
				set_state(State.IDLE, "idle")
			return
	if phase_t > 0.0:
		# Troca de fase: uma pausa curta, crescendo e tremendo, antes de voltar mais bravo.
		phase_t -= delta
		anim_t += delta
		state_t += delta
		flash = maxf(flash - delta, 0.0)
		jolt = 0.1
		if phase_t <= 0.0:
			set_state(State.IDLE, "idle")
		return
	special_cd = maxf(special_cd - delta, 0.0)
	if casting > 0.0:
		# Especial: fica parado preparando enquanto os avisos aparecem no chão; depois cansa e abre a guarda.
		casting -= delta
		anim_t += delta
		state_t += delta
		flash = maxf(flash - delta, 0.0)
		jolt = maxf(jolt - delta, 0.0)
		if info.get("fly", false) and grounded <= 0.0:
			height = move_toward(height, float(info["hover"]), 62.0 * delta)
		if casting <= 0.0:
			special_cd = 9.0
			stun(1.8)
		return
	var flier: bool = info.get("fly", false) and grounded <= 0.0
	if height > 0.0 and state != State.FLY and not flier:
		if pattern != null and state == State.ATTACK:
			winding = false
			cooldown = 0.55
			set_state(State.IDLE,"idle")
		_drop(delta)
		return
	if tick_common(delta):
		if state != State.FLY:
			clamp_depth()
		return
	cooldown = maxf(cooldown - delta, 0.0)
	target_x = target.world_x
	if flier:
		_tick_flier(delta, target)
	elif state == State.ATTACK:
		_tick_attack(delta)
	else:
		_think(delta, target)
	clamp_depth()

## Quem voa fica no alto e desce de tempos em tempos; só ataca quando está embaixo.
func _tick_flier(delta: float, target: Player) -> void:
	fly_t += delta
	var low := fmod(fly_t, 5.6) > 3.2
	if kind == "pisca":
		low = fmod(fly_t, 3.8) > 1.55
	elif kind == "suspiro":
		low = fmod(fly_t, 6.0) > 2.1
	if low and not was_low and not info.get("boss", false):
		dive.emit(self)
	was_low = low
	if state == State.ATTACK:
		_tick_attack(delta)
	else:
		if not (low and height < 14.0):
			has_token = false
		_think(delta, target)
	var goal := 5.0 if (low or state == State.ATTACK) else float(info["hover"]) + sin(fly_t * 3.0) * 3.0
	height = move_toward(height, goal, 62.0 * delta)
	vy = 0.0

func _drop(delta: float) -> void:
	anim_t += delta
	vy -= GRAVITY * delta
	height += vy * delta
	# Caindo de um degrau ou pulando para subir nele, segue andando no mesmo rumo.
	if not is_busy():
		world_x += hop.x * delta
		world_z += hop.y * delta
		clamp_depth()
	if height <= 0.0:
		height = 0.0
		vy = 0.0
		hop = Vector2.ZERO
		_squash = 0.1
		landed.emit(self)

## Só o intervalo depois do golpe muda. A primeira onda, os avisos,
## a recuperação de dano e o tempo dos desafios de chefe continuam iguais.
func after_attack(seconds: float) -> float:
	if Settings.relaxed:
		return seconds
	return seconds * (1.0 - _pressure * (0.05 if titan else 0.12))

func _tick_attack(delta: float) -> void:
	if pattern != null:
		pattern.advance(self)
		return
	if winding:
		if state_t >= float(info["windup"]):
			winding = false
			start_move(_copied() if copy != "" else info["move"])
		return
	if move.get("shoot", false) and not shot_done and frame_index() >= int(move["fire"]):
		shot_done = true
		shot.emit(self)
	if frame_index() <= int(move["to"]):
		world_x += facing * float(move["step"]) * delta
	if anim_done():
		if combo_left > 0:
			# Combo do chefe: emenda outro golpe com um preparo bem curto, virado para a Isis.
			combo_left -= 1
			facing = 1 if target_x > world_x else -1
			winding = true
			shot_done = false
			move = {}
			set_state(State.ATTACK, "windup")
			state_t = float(info["windup"]) * 0.5
			return
		cooldown = after_attack(float(info["cool"]) * randf_range(0.8, 1.3) * (1.0 - 0.12 * phase))
		set_state(State.IDLE, "idle")
		if info.get("blink", false):
			# Some numa nuvem e reaparece do outro lado de quem ela estava atacando.
			outro_fx.emit(self, "blink")
			var side := -1.0 if world_x > target_x else 1.0
			var pad:=ARENA_MARGIN-10.0
			var next_x:=target_x + side * 78.0
			if next_x<bound_l+pad or next_x>bound_r-pad:
				next_x=target_x-side*78.0
			world_x = clampf(next_x, bound_l + pad, bound_r - pad)
			facing=1 if target_x>world_x else -1
			outro_fx.emit(self, "blink")

## O golpe que a Madame Reflexo imita: o forte bate mais longe, o bote avança e os outros saem mais secos.
func _copied() -> Dictionary:
	var m: Dictionary = (info["move"] as Dictionary).duplicate()
	match copy:
		"forte", "especial":
			m["reach"] = 78.0
			m["lift"] = 170.0
		"bote", "ar":
			m["step"] = 190.0
		_:
			m["step"] = 90.0
			m["lift"] = 0.0
	return m

func begin_windup() -> void:
	if pattern != null:
		pattern.start(self)
	growled.emit(self)
	winding = true
	shot_done = false
	move = {}
	walk_v = Vector2.ZERO
	set_state(State.ATTACK, "windup")

func _think(delta: float, target: Player) -> void:
	var dx := target.world_x - world_x
	var dz := target.world_z - world_z
	if not titan or absf(dx)>3.0:
		facing = 1 if dx > 0.0 else -1
	var reach := float(info["range"])
	var dir := Vector2.ZERO
	if info.get("boss", false) and not fake and phase >= 1 and special_cd <= 0.0 and not target.is_busy() and (phase>=2 or (in_view and not target.gone)):
		casting = CAST
		walk_v = Vector2.ZERO
		set_state(State.ATTACK, "windup")
		growled.emit(self)
		boss_special.emit(self)
		return
	if has_token and not target.is_busy():
		if absf(dz) > 3.0:
			dir.y = signf(dz)
		if absf(dx) > reach:
			dir.x = signf(dx)
		elif absf(dx) < reach * 0.45:
			dir.x = -signf(dx)
		if (pattern == null or in_view) and absf(dx) <= reach + 4.0 and absf(dz) <= Z_TOL - 3.0 and cooldown <= 0.0:
			combo_left = phase if info.get("boss", false) else 0
			begin_windup()
			return
	else:
		# Espera a vez rondando a uma distância segura.
		wander += delta * 1.3
		var goal_x := target.world_x - signf(dx) * (62.0 + 22.0 * absf(slot))
		var goal_z := clampf(target.world_z + slot * 26.0 + sin(wander) * 8.0, Z_MIN, Z_MAX)
		var to := Vector2(goal_x - world_x, goal_z - world_z)
		if to.length() > 5.0:
			dir = to.normalized() * 0.75
	# Visitantes do parque. Cada aproximação preserva o aviso e a vez de atacar.
	if has_token and absf(dx) > reach + 3.0:
		match kind:
			"mordeficha":
				if absf(dx) > 48.0:
					dir.y = sin(wander * 2.5) * 0.8
					wander += delta * 3.0
			"pisca":
				dir.x *= 1.28 if absf(dx) > 64.0 else 0.68
			"caramelo":
				if absf(dz) > 8.0:
					dir.x *= 0.25
					dir.y = signf(dz)
			"rodaranha":
				if in_view and absf(dx) > 84.0 and cooldown <= 0.0 and height <= 0.0:
					cooldown = 1.1
					vy = 106.0
					height = 0.1
					hop = Vector2(signf(dx) * 86.0, clampf(dz * 2.0, -30.0, 30.0))
					return
			"suspiro":
				if cooldown > 0.55 and absf(dx) < 54.0:
					dir.x = -signf(dx)
	if pattern != null and not in_view:
		# Perto da borda não recua para fora da câmera buscando distância de tiro.
		dir.x = signf(dx)
	if titan and is_finite(bound_l) and is_finite(bound_r):
		if world_x<=bound_l+ARENA_MARGIN-10.0 and dir.x<0:
			dir.x=0.0
		if world_x>=bound_r-ARENA_MARGIN+10.0 and dir.x>0:
			dir.x=0.0
	if dir.length() > 1.0:
		dir = dir.normalized()
	if bumped != null and height <= 0.0 and dir != Vector2.ZERO and not info.get("fly", false):
		var rise: float = float(bumped["top"]) - ground
		if rise < 46.0:
			# Tem uma peça no caminho: pula para cima dela.
			vy = sqrt(2.0 * GRAVITY * (rise + 9.0))
			height = 0.1
			hop = Vector2(dir.x * maxf(speed, 60.0), dir.y * maxf(depth_speed, 44.0))
			return
	# O passo ganha e perde velocidade aos poucos, sem trancos.
	var pace := Vector2(dir.x * speed, dir.y * depth_speed)
	if not Settings.relaxed and not titan and has_token and in_view and not target.is_busy() and absf(dx) > reach + 10.0:
		pace *= 1.0 + 0.06 * _pressure
	walk_v = walk_v.move_toward(pace, speed * 5.0 * delta)
	world_x += walk_v.x * delta
	world_z += walk_v.y * delta
	if walk_v.length() > speed * 0.15:
		state = State.WALK
		play("walk")
		anim_rate = clampf(walk_v.length() / speed, 0.5, 1.2)
	else:
		state = State.IDLE
		play("idle")

# --- cenas de derrota --------------------------------------------------

func _next_step() -> void:
	step += 1
	step_t = 0.0

func _tick_outro(delta: float, target: Player) -> void:
	anim_t += delta * anim_rate
	state_t += delta
	step_t += delta
	flash = maxf(flash - delta, 0.0)
	jolt = maxf(jolt - delta, 0.0)
	if height > 0.0 and not death in ["splat", "balloon", "bubble", "hiccup"]:
		vy -= GRAVITY * delta
		height = maxf(height + vy * delta, 0.0)
	match death:
		"melt":
			# Derrete numa poça de calda, que depois some.
			if step == 0 and anim_done():
				outro_fx.emit(self, "puddle")
				_next_step()
			elif step == 1:
				body.modulate.a = clampf(1.0 - step_t / 0.4, 0.0, 1.0)
				if step_t > 0.4:
					_finish(true)
		"flat":
			# Amassado feito panqueca; depois estufa de volta.
			if step == 0 and anim_done():
				outro_fx.emit(self, "squash")
				_next_step()
			elif step == 1:
				if step_t > 0.35:
					jolt = 0.1
				if step_t > 0.65:
					_finish(true)
		"apart":
			if step_t > 0.95:
				_finish(true)
		"splat":
			# Voa para o fundo, gruda na parede e escorrega.
			if step == 0:
				world_x += away * 170.0 * delta
				world_z = move_toward(world_z, Z_MAX + 6.0, 220.0 * delta)
				height = move_toward(height, 50.0, 260.0 * delta)
				if step_t > 0.24:
					play("splat", true)
					anim_rate = 0.0
					outro_fx.emit(self, "paf")
					shadow.visible = false
					_next_step()
			elif step == 1:
				if step_t > 0.5:
					hold_frame(1)
					_next_step()
			else:
				height -= (20.0 + step_t * 90.0) * delta
				if int(step_t * 12.0) != int((step_t - delta) * 12.0):
					outro_fx.emit(self, "drip")
				if height <= 8.0:
					_finish(true)
		"balloon":
			# Incha feito balão e sobe até sumir.
			grow = minf(1.0 + step_t * 1.1, 1.7) + sin(state_t * 22.0) * 0.03
			if state_t > 0.6:
				height += (30.0 + (state_t - 0.6) * 170.0) * delta
				world_x += sin(state_t * 5.0) * 14.0 * delta
				shadow.modulate.a = 0.3
			if height > 200.0:
				outro_fx.emit(self, "confetti")
				_finish(false)
		"bubble":
			height += (20.0 + state_t * 60.0) * delta
			world_x += sin(state_t * 4.0) * 10.0 * delta
			if height > 200.0:
				_finish(false)
		"shrink":
			# Encolhe e foge correndo para fora da tela.
			if step == 0:
				grow = maxf(1.0 - step_t * 1.6, 0.45)
				if step_t > 0.45:
					facing = 1 if world_x > target.world_x else -1
					flee_x = world_x
					play("walk", true)
					anim_rate = 2.4
					_next_step()
			else:
				world_x += facing * 150.0 * delta
				if absf(world_x - flee_x) > 340.0:
					_finish(false)
		"dance":
			# Dança sem parar e contagia quem está perto.
			if step == 0 and step_t > 0.3:
				outro_fx.emit(self, "infect")
				_next_step()
			if int(state_t * 3.0) != int((state_t - delta) * 3.0):
				outro_fx.emit(self, "note")
			if state_t > 2.4:
				_finish(true)
		"hiccup":
			# Soluça bolhas: cada soluço dá um pulinho e solta uma bolha.
			var t := fmod(state_t, 0.55)
			height = maxf(sin(t / 0.3 * PI) * 12.0, 0.0) if t < 0.3 else 0.0
			if int(state_t / 0.55) > step:
				step += 1
				jolt = 0.1
				outro_fx.emit(self, "hic")
			if state_t > 1.9:
				height = 0.0
				_finish(true)
