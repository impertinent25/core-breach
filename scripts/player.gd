class_name Player
extends Actor
## Isis: anda e corre em todas as direções, pula, encadeia golpes médios e fortes,
## usa brinquedos e solta o especial quando junta a energia das frutas.

const WALK := 66.0
const RUN := 126.0
const DEPTH_RATE := 0.62
const JUMP_V := 236.0
const METER_MAX := 10
## Tempo em que um botão apertado cedo demais ainda vale.
const BUFFER := 0.2
## Durante um golpe o toque espera ele acabar: apertar cedo nunca se perde.
const BUFFER_GOLPE := 0.45
var serie := preload("res://scripts/sequencia.gd").new()
## Esquiva: uma cambalhota curta em qualquer direção, sem levar dano em quase toda ela.
const DODGE_T := 0.34
const DODGE_V := 215.0
const DODGE_SAFE := 0.27
const DODGE_REST := 0.3
const BUTTONS := ["attack", "strong", "jump", "toy", "special", "dodge"]

## Campos: quadros ativos (from..to), cancel (quadro em que já dá para emendar), next (m: médio, s: forte),
## step (avanço), lift (joga para o alto), kill (jeito de o zumbi sumir se for o golpe final).
const MOVES := {
	"m1": {"anim": "m1", "from": 1, "to": 2, "cancel": 3, "reach": 36.0, "dmg": 1, "knock": 50.0, "lift": 0.0, "step": 30.0, "sound": "soco", "swing": "vento", "next": {"m": "m2", "s": "s2"}},
	"m2": {"anim": "m2", "from": 1, "to": 2, "cancel": 3, "reach": 38.0, "top": 34.0, "dmg": 1, "knock": 60.0, "lift": 0.0, "step": 34.0, "sound": "chute", "swing": "vento", "next": {"m": "m3", "s": "s1"}},
	"m3": {"anim": "m3", "from": 2, "to": 3, "cancel": 4, "reach": 42.0, "dmg": 2, "knock": 90.0, "lift": 0.0, "step": 40.0, "z_tol": 12.0, "sound": "chute", "swing": "vento_forte", "next": {"m": "m4", "s": "s2"}},
	"m4": {"anim": "m4", "from": 3, "to": 4, "cancel": 7, "reach": 52.0, "top": 46.0, "tall": 46.0, "dmg": 3, "knock": 250.0, "lift": 120.0, "step": 50.0, "z_tol": 13.0, "sound": "final", "swing": "vento_forte", "heavy": true, "kill": "splat", "next": {}},
	"s1": {"anim": "s1", "from": 4, "to": 6, "cancel": 7, "reach": 48.0, "top": 54.0, "tall": 56.0, "dmg": 4, "knock": 90.0, "lift": 170.0, "step": 40.0, "z_tol": 15.0, "sound": "marreta", "swing": "vento_forte", "heavy": true, "kill": "flat", "next": {"s": "s2"}},
	"s2": {"anim": "s2", "from": 2, "to": 4, "cancel": 5, "reach": 42.0, "top": 76.0, "tall": 76.0, "dmg": 3, "knock": 30.0, "lift": 300.0, "step": 24.0, "z_tol": 13.0, "sound": "marreta", "swing": "vento_forte", "heavy": true, "jump_cancel": true, "next": {"s": "s3", "m": "m1"}},
	"s3": {"anim": "s3", "from": 0, "to": 6, "cancel": 8, "reach": 50.0, "around": true, "dmg": 3, "knock": 200.0, "lift": 130.0, "step": 0.0, "z_tol": 20.0, "sound": "final", "swing": "vento_forte", "heavy": true, "kill": "splat", "next": {}},
	"m5": {"anim": "m5", "from": 1, "to": 2, "cancel": 3, "reach": 34.0, "top": 60.0, "tall": 50.0, "dmg": 2, "knock": 40.0, "lift": 150.0, "step": 30.0, "sound": "soco", "swing": "vento", "next": {"m": "m2", "s": "s2"}},
	"m6": {"anim": "m6", "from": 1, "to": 2, "cancel": 3, "reach": 40.0, "dmg": 1, "knock": 120.0, "lift": 0.0, "step": 40.0, "sound": "soco", "swing": "vento", "next": {"m": "m2", "s": "s1"}},
	"m7": {"anim": "m7", "from": 1, "to": 2, "cancel": 3, "reach": 42.0, "top": 18.0, "tall": 20.0, "dmg": 1, "knock": 30.0, "lift": 110.0, "step": 36.0, "z_tol": 12.0, "sound": "chute", "swing": "vento", "next": {"m": "m3", "s": "s2"}},
	"p1": {"anim": "p1", "from": 1, "to": 2, "cancel": 3, "reach": 66.0, "top": 46.0, "tall": 36.0, "dmg": 2, "knock": 70.0, "lift": 0.0, "step": 40.0, "z_tol": 13.0, "sound": "corte", "swing": "lapis", "next": {"t": "p2"}},
	"p2": {"anim": "p2", "from": 1, "to": 2, "cancel": 3, "reach": 54.0, "around": true, "top": 26.0, "tall": 26.0, "dmg": 2, "knock": 30.0, "lift": 120.0, "step": 14.0, "z_tol": 18.0, "sound": "corte", "swing": "lapis", "next": {"t": "p3"}},
	"p3": {"anim": "p3", "from": 3, "to": 5, "cancel": 6, "reach": 62.0, "top": 74.0, "tall": 74.0, "dmg": 3, "knock": 60.0, "lift": 60.0, "step": 30.0, "z_tol": 14.0, "sound": "corte", "swing": "lapis_forte", "heavy": true, "next": {"t": "p4"}},
	"p4": {"anim": "p4", "from": 0, "to": 7, "cancel": 9, "reach": 62.0, "around": true, "top": 60.0, "tall": 60.0, "dmg": 4, "knock": 240.0, "lift": 150.0, "step": 0.0, "z_tol": 22.0, "sound": "final", "swing": "lapis_giro", "heavy": true, "kill": "apart", "next": {}},
	"w1": {"anim": "w1", "from": 99, "to": 1, "cancel": 2, "fire": 1, "step": 0.0, "swing": "esguicho", "next": {"t": "w1b"}},
	"w1b": {"anim": "w1", "from": 99, "to": 1, "cancel": 2, "fire": 1, "step": 0.0, "swing": "esguicho", "next": {"t": "w2"}},
	"w2": {"anim": "w2", "from": 99, "to": 4, "cancel": 8, "fire": 4, "step": 0.0, "swing": "esguicho", "next": {}},
	# Armas: tiro para cima da pistola e os especiais de cada uma (gastam a energia das frutas).
	"w3": {"anim": "w1", "from": 99, "to": 1, "cancel": 2, "fire": 1, "step": 0.0, "swing": "agua_forte", "up": true, "next": {"t": "w1b"}},
	"sp_lapis": {"onda":true, "anim": "p2", "from": 99, "to": 2, "cancel": 4, "fire": 1, "step": 0.0, "swing": "giz", "next": {}},
	"sp_agua": {"onda":true, "anim": "w2", "from": 99, "to": 4, "cancel": 8, "fire": 4, "step": 0.0, "swing": "esguicho", "next": {}},
	"dash": {"anim": "dash", "from": 1, "to": 4, "cancel": 6, "reach": 34.0, "top": 22.0, "tall": 22.0, "dmg": 2, "knock": 110.0, "lift": 150.0, "step": 150.0, "sound": "chute", "swing": "vento_forte", "next": {"s": "s2", "m": "m2"}},
	"airkick": {"anim": "airkick", "air": true, "from": 1, "to": 3, "cancel": 9, "reach": 36.0, "top": 34.0, "tall": 44.0, "dmg": 2, "knock": 140.0, "lift": 130.0, "step": 0.0, "sound": "chute", "swing": "vento", "next": {}},
	"pound": {"anim": "pound", "pound": true, "from": 2, "to": 3, "cancel": 9, "reach": 30.0, "top": 26.0, "tall": 56.0, "dmg": 3, "knock": 60.0, "lift": 150.0, "step": 0.0, "sound": "marreta", "swing": "vento_forte", "heavy": true, "kill": "flat", "next": {}},
	"pound_land": {"anim": "pound_land", "from": 0, "to": 1, "cancel": 3, "reach": 46.0, "around": true, "dmg": 2, "knock": 120.0, "lift": 190.0, "step": 0.0, "z_tol": 24.0, "sound": "final", "swing": "explosao", "heavy": true, "kill": "flat", "next": {}},
	"special": {"anim": "special", "special": true, "from": 7, "to": 22, "cancel": 30, "burst": 25, "reach": 56.0, "around": true, "dmg": 2, "knock": 60.0, "lift": 160.0, "step": 0.0, "z_tol": 40.0, "sound": "marreta", "swing": "energia", "heavy": true, "kill": "fruit", "next": {}},
	"toss": {"anim": "toss", "from": 99, "to": 2, "cancel": 5, "fire": 2, "step": 0.0, "swing": "vento", "next": {}},
	"raise": {"anim": "raise", "from": 99, "to": 2, "cancel": 6, "fire": 2, "step": 0.0, "swing": "giz", "next": {}},
	"inject": {"anim": "inject", "from": 3, "to": 6, "cancel": 9, "lunge": 3, "reach": 54.0, "top": 40.0, "tall": 30.0, "dmg": 0, "knock": 0.0, "lift": 0.0, "step": 170.0, "z_tol": 12.0, "sound": "vacina", "swing": "vento_forte", "vaccine": true, "next": {}},
}
## Brinquedos: quantas vezes dá para usar e que gesto a Isis faz.
## Golpes da Maria Flor, quando é ela quem joga (ver CenaEspelho).
const FLOR_MOVES := {
	"bite": {"anim": "bite", "from": 1, "to": 3, "cancel": 4, "reach": 34.0, "top": 34.0, "tall": 34.0, "dmg": 3, "knock": 60.0, "lift": 0.0, "step": 50.2, "z_tol": 12.0, "sound": "mordida", "swing": "vento", "next": {"m": "bite"}},
	"pounce": {"anim": "pounce", "from": 2, "to": 6, "cancel": 7, "reach": 34.0, "top": 38.0, "tall": 38.0, "dmg": 4, "knock": 170.0, "lift": 150.0, "step": 190.0, "z_tol": 13.0, "sound": "final", "swing": "latido", "heavy": true, "next": {"m": "bite"}},
	"howl": {"anim": "howl", "from": 99, "to": 99, "cancel": 99, "step": 0.0, "swing": "latido", "next": {}},
}
## Isis montada na Maria Flor gigante (ver CenaCoracao): os mesmos três golpes, bem maiores.
const LOBA_MOVES := {
	"bite": {"anim": "bite", "from": 1, "to": 4, "cancel": 5, "reach": 66.0, "top": 62.0, "tall": 60.0, "dmg": 4, "knock": 130.0, "lift": 0.0, "step": 60.0, "z_tol": 18.0, "sound": "mordida", "swing": "vento", "next": {"m": "bite"}},
	"pounce": {"anim": "slam", "from": 5, "to": 7, "cancel": 9, "reach": 74.0, "top": 74.0, "tall": 76.0, "dmg": 8, "knock": 200.0, "lift": 170.0, "step": 44.0, "z_tol": 22.0, "sound": "final", "swing": "vento_forte", "heavy": true, "kill": "flat", "next": {"m": "bite"}},
	"howl": {"anim": "howl", "from": 99, "to": 99, "cancel": 99, "step": 0.0, "swing": "latido", "next": {}},
}
const FLOR_RUN := 118.0
const HOWL_REST := 5.0
## Poses que só a Isis tem viram a mais parecida da Maria Flor.
const FLOR_POSE := {"run": "walk", "fly": "hurt", "down": "hurt", "win": "happy", "squat": "idle", "land": "idle", "stop": "idle", "turn": "walk", "roll": "jump"}
const TOYS := {
	"escudo": {"name":"BOLHA ESCUDO","uses":2,"move":"raise","icon":0},
	"suco": {"name":"SUCO DE ESTRELA","uses":2,"move":"toss","icon":4},
	"bolhas": {"name": "BOLHAS", "uses": 3, "move": "toss", "icon": 0},
	"giz": {"name": "GIZ DE CERA", "uses": 2, "move": "raise", "icon": 1},
	"pato": {"name": "PATINHO", "uses": 2, "move": "toss", "icon": 2},
	"ioio": {"name": "IOIÔ", "uses": 4, "move": "toss", "icon": 3},
	"vacina": {"name": "VACINA MALUCA", "uses": 3, "move": "inject", "icon": 4},
	# Armas: em vez de usos, têm durabilidade, que só gasta quando o golpe acerta.
	"lapis": {"name": "BASTÃO DE LÁPIS", "uses": 36, "move": "p1", "strong": "p3", "icon": 5, "weapon": true},
	"agua": {"name": "PISTOLA DE ÁGUA", "uses": 48, "move": "w1", "strong": "w3", "icon": 6, "weapon": true},
}
## Cada combo começa por um caminho sorteado, diferente do anterior. Apertar o golpe médio
## segue o caminho médio; apertar o forte segue o caminho forte. Todos fecham num golpe final.
const Chutes := preload("res://scripts/chutes.gd")
var _kicks := Chutes.new()
var _loba_nova := false
const ROUTES_M := [["m1", "m2", "m3", "m4"], ["m6", "m1", "m5", "m4"], ["m2", "m7", "m3", "m4"], ["m5", "m6", "m2", "m4"], ["m7", "m1", "m6", "m4"], ["m1","rasteira","m3","m4"], ["m2","m6","crescente","m4"], ["rasteira","m1","m5","m4"], ["m6","rasteira","m2","m4"], ["m5","m1","crescente","m4"]]
const ROUTES_S := [["s1", "s2", "s3"], ["s2", "s1", "s3"]]
## Quantos brinquedos diferentes cabem na mochila.
const BAG_MAX := 9

signal jumped
## Segundo pulo, no ar.
signal double_jumped
signal dodged
signal toy_fired(kind: String)
signal special_burst

## Baralho local à partida. A única compra é ao confirmar o gasto de dez frutas.
var special_deck: Array[int] = []
var special_card := -1
var special_rng := RandomNumberGenerator.new()

func _draw_special() -> void:
	if special_deck.is_empty():
		special_deck.assign([0,1,2])
		for i in [2,1]:
			var j := special_rng.randi_range(0,i)
			var tmp := special_deck[i]
			special_deck[i] = special_deck[j]
			special_deck[j] = tmp
		if special_deck.back() == special_card:
			var other := special_rng.randi_range(0,1)
			special_deck[2] = special_deck[other]
			special_deck[other] = special_card
	special_card = special_deck.pop_back()
## Hora de uma arma da loja soltar alguma coisa (ver Magias).
signal casted(what: String)
signal pound_landed
var _was_air: bool = false
var _land_t: float = 0.0
var _leap_t: float = 0.0
signal toy_changed
signal weapon_broke(kind: String)
signal howled

var meter: int = 0
var vel: Vector2 = Vector2.ZERO
var running: bool = false
var tap_dir: int = 0
var tap_t: float = 0.0
var had_dir: bool = false
var buf: String = ""
var buf_t: float = 0.0
var squat_t: float = 0.0
var jump_cut: bool = false
## Pulo mais alto em trechos de subida (ver CenaPoco).
var spring: float = 1.0
## Altura do chão de onde o pulo saiu.
var jump_from: float = 0.0
var air_used: bool = false
## O pulo duplo vale uma vez por pulo e volta ao pisar no chão.
var air_jumped: bool = false
const DOUBLE_V := 205.0
var pound_hang: float = 0.0
var hit_confirm: bool = false
var fired: bool = false
var rehit_t: float = 0.0
var hurt_chain: int = 0
## Mochila: [{kind, uses}]. toy e toy_uses espelham o brinquedo escolhido (ver _sync_toy).
var bag: Array = []
var sel: int = 0
var toy: String = ""
var toy_uses: int = 0
var toy_in_use: String = ""
var route_m: Array = ROUTES_M[0]
var route_s: Array = ROUTES_S[0]
var at_m: int = 0
var at_s: int = 0
var last_m: int = -1
var last_s: int = -1
## Os testes fixam o caminho para conferir cada golpe; -1 sorteia.
var force_route: int = -1
## No giro de meia-volta, o primeiro quadro ainda olha para o lado antigo.
var turn_from: int = 0
var dodge_t: float = 0.0
var dodge_rest: float = 0.0
var dodge_dir: Vector2 = Vector2.ZERO
## Montada no cavalinho (ver CenaTrilho).
var riding: bool = false
## Arma do golpe médio e do forte, escolhida no menu (ver Armas), e o desenho dela presa nas costas.
var arsenal: String = "martelo"
var back: Sprite2D
var cast_i: int = 0
var turned: bool = false
var howl_rest: float = 0.0

const Cargas = preload("res://scripts/cargas.gd")
var charging := false
var charge := 0.0
var _held_kind := ""

func charge_kind() -> String:
	if is_flor():
		return sheet
	return toy if armed() else arsenal

func cancel_charge() -> void:
	if not charging:
		return
	charging = false
	charge = 0.0
	_held_kind = ""
	if buf == "strong":
		buf = ""
	if state == State.IDLE:
		play("idle",true)

## Só arma um novo golpe em chão livre. A força dentro de combos, no ar ou
## a cavalo é lida no próprio quadro original, inclusive J → K da Flor.
func _hold_strong(delta: float, pad: Dictionary, dir: Vector2) -> bool:
	if pad.get("strong_cancel",false):
		cancel_charge()
		if buf == "strong":
			buf = ""
		return false
	if not charging:
		if not (pad.get("strong",false) and pad.get("strong_held",false) and buf=="strong"):
			return false
		if riding or height>0 or squat_t>0 or dodge_t>0 or state not in [State.IDLE,State.WALK] or dead or gone:
			return false
		if pad.get("toy_next",false) or pad.get("toy_prev",false):
			buf = ""
			return false
		charging = true
		_held_kind = charge_kind()
		buf = ""
		vel = Vector2.ZERO
		running = false
		move = {}
		set_state(State.IDLE,Cargas.DATA[_held_kind].anim)
	if riding or height>0 or state != State.IDLE or dead or gone or _held_kind != charge_kind() or buf not in ["","strong"]:
		cancel_charge()
		return false
	_face(dir)
	if pad.get("strong_released",false):
		var power := charge
		var kind := _held_kind
		cancel_charge()
		if power < Cargas.MINIMUM:
			buf = "strong"
			buf_t = BUFFER
			return false
		if kind in ["agua","lapis"]:
			if toy_uses < 1:
				return false
			# Uma unidade por disparo. Acertar vários alvos não multiplica o custo.
			wear(kind)
		flor_chain = 0
		flor_finish = ""
		toy_in_use = ""
		var hit := Cargas.strike(kind,power)
		start_move(hit)
		hold_frame(hit.pose)
		return true
	if not pad.get("strong_held",false):
		cancel_charge()
		return false
	charge = minf(1.0,charge + delta/Cargas.FULL)
	if charge>0.99999:
		charge = 1.0
	hold_frame(Cargas.DATA[_held_kind].pose)
	return true

var _scarf: Node2D

func _draw_scarf() -> void:
	var id := clampi(int(Save.data.get("scarf",0)),0,3)
	if id==0 or not is_flor() or anim not in ["idle","walk","run"]:
		return
	var ink: Color = [Color.WHITE,Color("fb6274"),Color("76e8d4"),Color("ffcd50")][id]
	var giant := sheet=="loba"
	var step := body.frame%8
	var bob := float([0,-2,-3,-2,0,-2,-3,-2][step]) if anim!="idle" else 0.0
	if not giant and body.frame in [42,46]:bob=1. if body.frame==42 else -1.
	var y := (-35.0 if giant else -13.0)+bob*(3.0 if giant else 1.0)
	var unit := 2.15 if giant else 1.0
	var side := -1.0 if body.flip_h else 1.0
	_scarf.draw_set_transform(Vector2((19.0 if giant else 0.0)*side,y)*Sheets.ART,0,Vector2(side,1)*Sheets.ART*unit)
	_scarf.draw_rect(Rect2(-6,0,12,4),Color("491f4c"))
	_scarf.draw_rect(Rect2(-5,1,10,2),ink)
	_scarf.draw_rect(Rect2(-10,2,6,3),ink)
	_scarf.draw_rect(Rect2(-12,4,4,2),ink)
	_scarf.draw_rect(Rect2(2,1,2,2),Color("fff7d0"))

func setup(x: float, z: float) -> void:
	max_hp = 16
	build("isis", x, z)
	back = Sheets.sprite("costas")
	back.scale = Vector2.ONE
	body.add_child(back)
	_scarf=Node2D.new()
	add_child(_scarf)
	_scarf.draw.connect(_draw_scarf)

## Veste uma roupa da loja; "" volta para a de sempre.
func wear_outfit(name: String) -> void:
	if name != Sheets.dressed:
		_kicks._folhas.clear()
	Sheets.dressed = name
	Chutes.Extra.aquece(self)
	if sheet!="loba" and not is_same(_info,Sheets.meta(sheet)):
		_kicks.release_pose()
		_kicks.dress(self,Chutes.folha(self,anim))
		_sync_close()
		return
	body.texture = preload("res://scripts/figurino_flor.gd").sheet("") if sheet=="flor" else Sheets.texture(sheet)
	Outfit.apply(self)
	_sync_close()

func equip(kind: String) -> void:
	serie.clear()
	cancel_charge()
	arsenal = kind if Armas.INFO.has(kind) else "martelo"
	move = {}
	Chutes.Extra.aquece(self)

## Tem arma da loja na mão?
func fancy() -> bool:
	return arsenal != "martelo"

func is_special() -> bool:
	return state == State.ATTACK and move.get("special", false)

func attack_active() -> bool:
	return not move.get("ranged",false) and super.attack_active()

func sync_view() -> void:
	super.sync_view()
	preload("res://scripts/poses62.gd").apply(self)
	# Na mesma linha do inimigo, o braço e a perna esticados passam por cima dele.
	# Entre os dois sobra um degrau para o risco (combo_fx.gd).
	var nova := sheet == "loba" and Chutes.Extra.loba(self)
	if _loba_nova and not nova:
		# Devolve a folha de sempre: _sync_close só regrava o que mudou de nome.
		_close_name = "?"
		mat.set_shader_parameter("close_crisp", false)
		_sync_close()
	_loba_nova = nova
	if nova:
		z_index += 2
	if is_same(_info, Chutes.golpes) or _info.has("nome"):
		z_index += 2
		var borrao := Chutes.borrao(self)
		if borrao >= 0:
			body.frame = borrao
	if state == State.ATTACK and seat == 0.0 and not is_special():
		body.position += _inclinado() * Sheets.ART
	if _scarf:
		_scarf.visible=is_flor()
		if _scarf.visible: _scarf.queue_redraw()
	if back == null:
		return
	var spots: Array = _info.get("costas", [])
	var at: Variant = spots[body.frame] if body.frame < spots.size() else null
	back.visible = at != null
	if at == null:
		return
	# Na folha, a arma do quadro 0 aponta para baixo; nas costas a ponta fica para cima.
	var step := (int(roundf(float(at[2]) / 15.0)) + 12) % 24
	back.frame = Armas.ORDER.find(arsenal) * 24 + step
	back.flip_h = body.flip_h
	back.show_behind_parent = int(at[3]) == 0
	var ox := float(_info["ox"]) + float(at[0])
	back.position = Vector2(float(_info["w"]) - ox if body.flip_h else ox, float(_info["oy"]) + float(at[1])).round()

## Onde o punho ou o pé acerta nas poses novas, dentro do corpo do inimigo. Só para o desenho.
## INF quando a folha não diz.
func ponto_de_contato(e: Actor) -> Vector2:
	if not is_same(_info, Chutes.golpes):
		return Vector2.INF
	var p: Array = Chutes.golpes.anims[anim].ponto
	var corpo := e.hurt_box()
	corpo.position.y += e.depth_y()
	return Vector2(world_x + facing * float(p[0]) * Sheets.ART, feet_y() - height + float(p[1]) * Sheets.ART).clamp(corpo.position, corpo.end)

## O corpo recua no preparo e cai para a frente no contato, em pixels inteiros da folha.
func _inclinado() -> Vector2:
	var de := int(move.get("from", 99))
	var ate := int(move.get("to", 0))
	if de > ate:
		return Vector2.ZERO
	var f := frame_index()
	if f < de:
		return Vector2(-facing, 0)
	if f <= ate:
		return Vector2(facing * (2 if move.get("heavy", false) else 1), 1)
	return Vector2(facing, 0) if f == ate + 1 else Vector2.ZERO

func is_flor() -> bool:
	return sheet in ["flor", "loba"]

func is_loba() -> bool:
	return sheet == "loba"

func _flor_move(kind: String) -> Dictionary:
	return (LOBA_MOVES if is_loba() else FLOR_MOVES)[kind]

## Troca quem o jogador controla, sem mexer em vida, pontos ou mochila.
func become(who: String) -> void:
	serie.clear()
	flor_livre = false
	_kicks.release_pose()
	cancel_charge()
	flor_finish = ""
	flor_chain = 0
	sheet = who
	_info = Sheets.meta(who)
	body.texture = preload("res://scripts/figurino_flor.gd").sheet("") if who=="flor" else Sheets.texture(who)
	body.frame = 0
	body.hframes = int(_info["cols"])
	body.vframes = int(_info["rows"])
	half_width = {"flor": 9.0, "loba": 20.0}.get(who, 8.0)
	body_height = {"flor": 24.0, "loba": 58.0}.get(who, 42.0)
	_size_shadow()
	Outfit.apply(self)
	vel = Vector2.ZERO
	running = false
	move = {}
	buf = ""
	set_state(State.IDLE, "idle")
	Chutes.Extra.aquece(self)

func play(p_anim: String, restart: bool = false) -> void:
	if sheet!="loba" and not _info.is_empty():
		var folha := Chutes.folha(self,p_anim)
		if not is_same(folha,_info):
			_kicks.dress(self,folha)
	if sheet=="isis" and Chutes.DATA.has(p_anim) and not _info.is_empty() and not has_anim(p_anim):
		p_anim="m3"
	super.play(p_anim if _info.is_empty() or has_anim(p_anim) else FLOR_POSE.get(p_anim, "idle"), restart)

func wake_invuln() -> float:
	return 1.1

## Guarda o brinquedo na mochila e já deixa ele na mão. Repetido soma os usos.
static func capacity(kind: String) -> int:
	return int(TOYS[kind]["uses"]) + Colecao.rank(kind) * (5 if is_weapon(kind) else 1)

func give_toy(kind: String) -> void:
	var full := capacity(kind)
	for i in bag.size():
		if bag[i]["kind"] == kind:
			# Arma repetida volta a ficar nova; brinquedo repetido soma os usos.
			bag[i]["uses"] = full if is_weapon(kind) else mini(int(bag[i]["uses"]) + full, full * 2)
			if not (fancy() and is_weapon(kind)):
				sel = i
			_sync_toy()
			return
	if bag.is_empty():
		sel = -1
	if bag.size() >= BAG_MAX:
		bag.remove_at(maxi(sel, 0))
	bag.append({"kind": kind, "uses": full})
	# Quem comprou arma na loja continua com ela: a do chão vai para a mochila e se troca nos gatilhos.
	if not (fancy() and is_weapon(kind)):
		sel = bag.size() - 1
	_sync_toy()

## Acabou o que estava na mão: com arma da loja, não passa sozinha para o lápis nem para a pistola.
func _after_empty() -> void:
	if fancy() and sel >= 0 and not bag.is_empty() and is_weapon(bag[mini(sel, bag.size() - 1)]["kind"]):
		sel = -1

func cycle_toy(step: int) -> bool:
	cancel_charge()
	if bag.is_empty():
		return false
	# A volta passa também pelas mãos livres (sel = -1).
	var before:=sel
	for i in bag.size()+1:
		sel = posmod(sel + 1 + step, bag.size() + 1) - 1
		if not flor_livre or sel<0 or not is_weapon(bag[sel].kind):
			break
	if sel==before:return false
	_sync_toy()
	return true

static func is_weapon(kind: String) -> bool:
	return TOYS.has(kind) and TOYS[kind].get("weapon", false)

func armed() -> bool:
	return is_weapon(toy)

## Quanto da arma ainda resta, de 0 a 1.
func durability() -> float:
	return clampf(float(toy_uses) / capacity(toy),0.0,1.0) if armed() else 0.0

## Chamado pelo jogo quando um golpe da arma acerta. kind é a arma que acertou, que pode não estar mais na mão.
func wear(kind: String, n: int = 1) -> void:
	for i in bag.size():
		if bag[i]["kind"] == kind:
			bag[i]["uses"] = int(bag[i]["uses"]) - n
			if int(bag[i]["uses"]) <= 0:
				bag.remove_at(i)
				if sel >= i:
					sel -= 1
				_after_empty()
				weapon_broke.emit(kind)
			_sync_toy()
			return

func _sync_toy() -> void:
	if bag.is_empty() or sel < 0:
		sel = -1 if not bag.is_empty() else 0
		toy = ""
		toy_uses = 0
		return
	sel = clampi(sel, 0, bag.size() - 1)
	toy = bag[sel]["kind"]
	toy_uses = int(bag[sel]["uses"])

## Depois de encher a mochila por fora (jogo salvo).
func sync_bag() -> void:
	_sync_toy()

func _spend_toy() -> void:
	if bag.is_empty():
		return
	bag[sel]["uses"] = int(bag[sel]["uses"]) - 1
	if int(bag[sel]["uses"]) <= 0:
		bag.remove_at(sel)
		_after_empty()
	_sync_toy()

## Sorteia os caminhos do combo que começa agora, sem repetir os do combo anterior.
func _new_routes() -> void:
	var m := force_route
	var s := force_route
	if m < 0:
		m = randi() % ROUTES_M.size()
		if m == last_m:
			m = (m + 1) % ROUTES_M.size()
		s = randi() % ROUTES_S.size()
		if s == last_s:
			s = (s + 1) % ROUTES_S.size()
	last_m = m % ROUTES_M.size()
	last_s = s % ROUTES_S.size()
	route_m = ROUTES_M[last_m]
	route_s = ROUTES_S[last_s]
	at_m = 0
	at_s = 0

func _next_in_route(strong: bool) -> String:
	if strong:
		at_s += 1
		return route_s[at_s - 1] if at_s <= route_s.size() else ""
	at_m += 1
	return route_m[at_m - 1] if at_m <= route_m.size() else ""

func flipped() -> bool:
	if anim == "turn" and frame_index() == 0:
		return turn_from < 0
	return facing < 0

func take_hit(from_x: float, damage: int, knock: float, lift: float, hint: String = "") -> void:
	serie.clear()
	cancel_charge()
	dodge_t = 0.0
	if is_flor() and not flor_livre:
		# A Maria Flor fica tonta por um instante, mas nada derruba ela.
		vel = Vector2.ZERO
		buf = ""
		# Montada, quem apanha é a Isis: aí a vida conta.
		if is_loba():
			super.take_hit(from_x, damage, minf(knock, 90.0), 0.0, hint)
		else:
			super.take_hit(from_x, 0, minf(knock, 110.0), 130.0 if lift > 0.0 else 0.0, hint)
		invuln = 0.9
		return
	if riding and hp > damage:
		# Em cima do cavalinho ela balança, mas não cai.
		hp -= damage
		flash = 0.09
		jolt = 0.3
		invuln = 1.2
		vel.x = -70.0
		return
	riding = false
	hurt_chain += 1
	squat_t = 0.0
	vel = Vector2.ZERO
	running = false
	buf = ""
	# Depois de três golpes seguidos ela cai, para não ficar presa no canto.
	var fall := lift > 0.0 or hurt_chain >= 3
	if fall:
		hurt_chain = 0
	super.take_hit(from_x, damage, knock, maxf(lift, 150.0) if fall else 0.0, hint)
	if not fall:
		invuln = 0.3

func start_move(m: Dictionary) -> void:
	if not m.has("serie"):serie.clear()
	cancel_charge()
	hit_confirm = false
	fired = false
	rehit_t = 0.0
	cast_i = 0
	turned = false
	if m.has("safe"):
		invuln = maxf(invuln, float(m["safe"]))
	super.start_move(m)

# --- comandos ----------------------------------------------------------

## pad: {dir, run, jump, jump_held, attack, strong, toy, special}
func tick(delta: float, pad: Dictionary) -> void:
	var dir: Vector2 = pad["dir"]
	# Pulo e pouso com um amassadinho de desenho animado: só no desenho, o movimento é o mesmo.
	var air := height > 0.0
	if not air:
		air_jumped = false
	if _was_air and not air:
		_land_t = 0.09
	elif air and not _was_air and vy > 0.0:
		_leap_t = 0.09
	_was_air = air
	_land_t = maxf(_land_t - delta, 0.0)
	_leap_t = maxf(_leap_t - delta, 0.0)
	var want := Vector2.ONE
	if seat == 0.0:
		if _land_t > 0.0:
			want = Vector2(1.07, 0.92)
		elif _leap_t > 0.0:
			want = Vector2(0.95, 1.07)
	stretch = stretch.lerp(want, minf(1.0, delta * 22.0))
	for k in BUTTONS:
		if pad.get(k, false):
			buf = k
			buf_t = fila(k)
	if pad.get("toy_next", false) and cycle_toy(1):
		toy_changed.emit()
	if pad.get("toy_prev", false) and cycle_toy(-1):
		toy_changed.emit()
	buf_t = maxf(buf_t - delta, 0.0)
	if buf_t <= 0.0:
		buf = ""
	_track_run(delta, dir, pad.get("run", false))
	if state_t > 1.0:
		hurt_chain = 0
	dodge_rest = maxf(dodge_rest - delta, 0.0)
	if charging and (riding or state != State.IDLE or height>0.0 or dead or gone or dodge_t>0.0):
		cancel_charge()
	if riding:
		_tick_ride(delta, dir)
		clamp_depth()
		return
	anim_rate = _ritmo()
	if tick_common(delta):
		dodge_t = 0.0
		clamp_depth()
		return
	if dodge_t > 0.0:
		_tick_dodge(delta)
		clamp_depth()
		return
	if _hold_strong(delta,pad,dir):
		clamp_depth()
		return
	if buf == "dodge" and can_dodge():
		buf = ""
		start_dodge(dir)
		clamp_depth()
		return
	if serie.tick(self,delta,dir):
		clamp_depth()
		return
	if is_flor():
		_tick_flor(delta, dir)
		clamp_depth()
		return
	if height > 0.0 and state != State.JUMP and not move_in_air():
		_slip(delta)
	match state:
		State.ATTACK:
			_tick_attack(delta, dir)
		State.JUMP:
			_tick_air(delta, dir, pad.get("jump_held", false))
		_:
			_tick_ground(delta, dir)
	clamp_depth()

## Maria Flor: mordida em sequência, bote que atravessa e uivo que atordoa. Corre sempre e pula alto.
const GolpesFlor = preload("res://scripts/golpes_flor.gd")
var flor_livre := false
var flor_chain := 0
var flor_finish := ""

func _link_flor(dir: Vector2, heavy: bool) -> void:
	_face(dir)
	buf = ""
	flor_chain += 1
	var linked := _flor_move("pounce" if heavy else "bite").duplicate()
	if heavy:
		flor_finish = "BOTE DA LUA"
		linked["around"] = true
		linked["dmg"] = int(linked.dmg)+1
		linked["z_tol"] = float(linked.z_tol)+4.0
		linked["lift"] = 190.0
	elif flor_chain >= 3:
		flor_finish = "PRESA DE ESTRELA"
		linked["dmg"] = int(linked.dmg)+2
		linked["lift"] = 130.0
		linked["knock"] = 155.0
		linked["heavy"] = true
	else:
		linked["step"] = 75.0 if is_loba() else 57.5
		linked["speed"] = 1.18
		linked["agil"] = 1.18
	start_move(linked)

func _tick_flor(delta: float, dir: Vector2) -> void:
	if state != State.ATTACK:
		flor_chain = 0
		flor_finish = ""
	howl_rest = maxf(howl_rest - delta, 0.0)
	if height > 0.0:
		if state == State.JUMP and _double():
			pass
		elif flor_livre and state == State.JUMP and buf in ["attack","strong"]:
			GolpesFlor.strike(self,"ar" if buf=="attack" else "mergulho",dir)
		elif state == State.JUMP and (_take("attack") or _take("strong")):
			_face(dir)
			start_move(_flor_move("pounce"))
		vel.x = move_toward(vel.x, dir.x * FLOR_RUN, 420.0 * delta)
		vel.y = move_toward(vel.y, dir.y * WALK * DEPTH_RATE, 260.0 * delta)
		vy -= GRAVITY * delta
		height = maxf(height + vy * delta, 0.0)
		world_x += vel.x * delta
		world_z += vel.y * delta
		if state == State.JUMP:
			hold_frame(1 if vy > 90.0 else (2 if vy > -60.0 else 3))
		if height <= 0.0:
			vy = 0.0
			landed.emit(self)
			if state == State.JUMP:
				set_state(State.IDLE, "idle")
		if state != State.ATTACK:
			return
	if state == State.ATTACK:
		if flor_livre and (move.has("flor_id") or move.has("flor_item")):
			GolpesFlor.attack(self,dir,delta)
			return
		var f := frame_index()
		if f <= int(move["to"]) and height <= 0.0:
			world_x += facing * float(move["step"]) * arranque(delta) * delta
		if anim == "howl":
			if state_t > 0.75:
				set_state(State.IDLE, "idle")
			return
		if not move.has("charged") and buf in ["attack","strong"] and flor_finish.is_empty() and (f >= int(move["cancel"]) or (hit_confirm and f >= int(move["to"]))):
			_link_flor(dir,buf == "strong")
		elif anim_done():
			set_state(State.IDLE, "idle")
		return
	if flor_livre and GolpesFlor.ground(self,dir):
		return
	if _take("attack"):
		flor_chain = 1
		_face(dir)
		start_move(_flor_move("bite"))
		return
	if _take("strong"):
		_face(dir)
		start_move(_flor_move("pounce"))
		return
	if buf in ["special", "toy"]:
		buf = ""
		if howl_rest <= 0.0:
			howl_rest = HOWL_REST
			vel = Vector2.ZERO
			start_move(_flor_move("howl"))
			howled.emit()
			return
	if _take("jump"):
		vy = JUMP_V
		height = 0.1
		set_state(State.JUMP, "jump")
		jumped.emit()
		return
	vel = vel.move_toward(Vector2(dir.x, dir.y * DEPTH_RATE) * FLOR_RUN, 900.0 * delta)
	world_x += vel.x * delta
	world_z += vel.y * delta
	_face(dir)
	var pace := vel.length()
	state = State.WALK if pace > 14.0 else State.IDLE
	play("walk" if pace > 14.0 else "idle")
	if pace > 14.0:
		anim_rate = clampf(pace / 96.0, 0.6, 1.3)

func can_dodge() -> bool:
	return dodge_rest <= 0.0 and height <= 0.0 and state in [State.IDLE, State.WALK, State.ATTACK] and not move.get("special", false) and not move.get("pound", false)

## Rola na direção do comando; parada, rola para onde está virada. Corta qualquer golpe comum.
func start_dodge(dir: Vector2) -> void:
	dodge_dir = dir.normalized() if dir.length() > 0.2 else Vector2(facing, 0.0)
	_face(dir)
	dodge_t = DODGE_T
	dodge_rest = DODGE_T + DODGE_REST
	invuln = maxf(invuln, DODGE_SAFE)
	squat_t = 0.0
	move = {}
	set_state(State.WALK, "roll")
	dodged.emit()

func _tick_dodge(delta: float) -> void:
	dodge_t -= delta
	# Sai rápida e perde força no fim, já emendando no passo.
	var v := lerpf(RUN, DODGE_V, clampf(dodge_t / DODGE_T * 1.6, 0.0, 1.0))
	vel = Vector2(dodge_dir.x * v, dodge_dir.y * v * DEPTH_RATE)
	world_x += vel.x * delta
	world_z += vel.y * delta
	if height > 0.0:
		_slip(delta)
	if dodge_t <= 0.0 and state == State.WALK:
		vel *= 0.6
		play("idle")

func move_in_air() -> bool:
	return state == State.ATTACK and (move.get("air", false) or move.get("pound", false))

## O chão acabou no meio de um passo ou golpe: cai. Parada ou andando, vira queda com controle no ar.
func _slip(delta: float) -> void:
	if state in [State.IDLE, State.WALK] and dodge_t <= 0.0:
		squat_t = 0.0
		vy = minf(vy, 0.0)
		jump_cut = true
		air_used = false
		set_state(State.JUMP, "jump")
		return
	vy -= GRAVITY * delta
	height = maxf(height + vy * delta, 0.0)
	if height <= 0.0:
		vy = 0.0

# --- montada -----------------------------------------------------------

const RIDE_HIT := {"anim": "ride_hit", "from": 1, "to": 5, "reach": 50.0, "around": true, "dmg": 4, "knock": 220.0, "lift": 200.0, "z_tol": 16.0, "sound": "marreta", "swing": "vento_forte", "heavy": true, "kill": "splat", "next": {}}

## O cenário anda sozinho; aqui ela só escolhe onde ficar na tela, pula, bate para os lados e dá arrancada.
func _tick_ride(delta: float, dir: Vector2) -> void:
	anim_t += delta
	state_t += delta
	invuln = maxf(invuln - delta, 0.0)
	flash = maxf(flash - delta, 0.0)
	jolt = maxf(jolt - delta, 0.0)
	dodge_t = maxf(dodge_t - delta, 0.0)
	facing = 1
	if buf == "dodge" and dodge_rest <= 0.0:
		buf = ""
		dodge_dir = dir.normalized() if dir.length() > 0.2 else Vector2(1, 0)
		dodge_t = DODGE_T
		dodge_rest = DODGE_T + 0.5
		invuln = maxf(invuln, 0.4)
		dodged.emit()
	var top := 215.0 if dodge_t > 0.0 else 105.0
	var want := dodge_dir if dodge_t > 0.0 else dir
	vel = vel.move_toward(Vector2(want.x * top, want.y * top * 0.6), (1400.0 if dodge_t > 0.0 else 560.0) * delta)
	world_x += vel.x * delta
	world_z += vel.y * delta
	if height <= 0.0 and buf == "jump":
		buf = ""
		vy = JUMP_V
		height = 0.1
		jumped.emit()
	if height > 0.0:
		vy -= GRAVITY * delta
		height += vy * delta
		if height <= 0.0:
			height = 0.0
			vy = 0.0
			landed.emit(self)
	if state == State.ATTACK:
		if anim_done():
			set_state(State.IDLE, "ride")
	elif buf in ["attack", "strong", "toy"]:
		buf = ""
		start_move(RIDE_HIT.merged({"anim": Armas.PREFIX[arsenal] + "_rh"}, true) if fancy() else RIDE_HIT)
	elif height > 0.0:
		play("ride_jump")
	else:
		play("ride")

func _take(k: String) -> bool:
	if buf == k:
		buf = ""
		return true
	return false

## Corre com dois toques para o lado ou segurando o botão de correr.
func _track_run(delta: float, dir: Vector2, hold: bool) -> void:
	tap_t = maxf(tap_t - delta, 0.0)
	var d := 0 if absf(dir.x) < 0.5 else (1 if dir.x > 0.0 else -1)
	if d != 0 and not had_dir:
		if d == tap_dir and tap_t > 0.0:
			running = true
		tap_dir = d
		tap_t = 0.28
	had_dir = d != 0
	if hold and dir.length() > 0.5:
		running = true

func _face(dir: Vector2) -> void:
	if absf(dir.x) > 0.1:
		facing = 1 if dir.x > 0.0 else -1

func _tick_ground(delta: float, dir: Vector2) -> void:
	if squat_t > 0.0:
		# Agachadinha curta antes de sair do chão: dá peso sem atrasar o pulo.
		squat_t -= delta
		world_x += vel.x * delta
		world_z += vel.y * delta
		if squat_t <= 0.0:
			_launch()
		return
	if buf == "special" and meter < METER_MAX:
		buf = ""
	if buf == "toy" and toy == "":
		buf = ""
	if _take("special"):
		_draw_special()
		meter = 0
		vel = Vector2.ZERO
		if armed():
			# Com a arma na mão, a energia das frutas vira o especial dela.
			invuln = 1.2
			_face(dir)
			toy_in_use = "onda_" + toy
			start_move(MOVES["sp_" + toy])
		else:
			invuln = 2.0
			start_move(Armas.get_move(arsenal, "sp") if fancy() else MOVES["special"])
		return
	if _take("toy"):
		_use_toy(dir)
		return
	if armed() and (buf == "attack" or buf == "strong") and not (buf == "attack" and running and absf(vel.x) > 95.0):
		# Arma na mão: os botões de golpe usam a arma.
		var strong := _take("strong")
		if not strong:
			_take("attack")
		if not strong and absf(dir.y)>0.55:
			_face(dir)
			toy_in_use=toy
			vel=Vector2.ZERO
			# A profundidade do jogo cresce para o fundo. Baixo corresponde a Z negativo.
			var first := "rasteira" if dir.y<0 else "crescente"
			var path := [first,"p2","p3"] if toy=="lapis" else [first,"w1","w2"]
			_branch(path,0,toy)
			return
		if not strong and force_route<0:
			_face(dir)
			toy_in_use=toy
			serie.begin(self,toy)
		else:
			_use_toy(dir,strong)
		return
	if _take("attack"):
		_face(dir)
		_new_routes()
		if running and absf(vel.x) > 95.0:
			at_m = 1
			start_move(MOVES["dash"])
		elif absf(dir.y) > 0.55:
			_branch(Chutes.path(arsenal,dir.y<0),0)
		elif fancy():
			if force_route<0:serie.begin(self,arsenal)
			else:start_move(Armas.get_move(arsenal, "x1"))
		elif force_route<0:
			serie.begin(self)
		else:
			start_move(_named(_next_in_route(false)))
		return
	if _take("strong"):
		_face(dir)
		_new_routes()
		if not fancy() and force_route<0:
			route_s=ROUTES_S[0]
			at_s=1
			serie.begin(self,"martelo")
		else:
			start_move(Armas.get_move(arsenal, "f1") if fancy() else MOVES[_next_in_route(true)])
		return
	if _take("jump"):
		squat_t = 0.06
		play("squat", true)
		return
	var moving := dir.length() > 0.1
	if not moving and running:
		running = false
		if absf(vel.x) > 90.0:
			play("stop", true)
	var top := RUN if running else WALK
	var want := Vector2(dir.x * top, dir.y * top * DEPTH_RATE)
	# Arranque e freada curtos: responde na hora, mas sem tranco.
	var rate := 640.0
	if not moving:
		rate = 420.0 if anim == "stop" else 760.0
	elif dir.x * vel.x < 0.0:
		rate = 1000.0
	vel = vel.move_toward(want, rate * delta)
	world_x += vel.x * delta
	world_z += vel.y * delta
	if absf(dir.x) > 0.1:
		var f := 1 if dir.x > 0.0 else -1
		if f != facing:
			turn_from = facing
			facing = f
			play("turn", true)
	var pace := absf(vel.x) + absf(vel.y) * 1.5
	state = State.WALK if pace > 14.0 else State.IDLE
	if anim in ["turn", "land", "stop", "squat"] and not anim_done() and not (moving and anim == "stop") and not (moving and anim == "land" and frame_index() >= 1):
		return
	if moving or pace > 14.0:
		var a := "run" if running and pace > 84.0 else "walk"
		play(a)
		# O passo acompanha a velocidade de verdade, para o pé não patinar.
		anim_rate = clampf(pace / (RUN if a == "run" else WALK), 0.5, 1.25)
	else:
		play("idle")

func _launch() -> void:
	vy = JUMP_V * spring
	jump_from = ground
	height = 0.1
	jump_cut = false
	air_used = false
	set_state(State.JUMP, "jump")
	jumped.emit()

func _use_toy(dir: Vector2, strong: bool = false) -> void:
	_face(dir)
	toy_in_use = toy
	var m: Dictionary = MOVES[TOYS[toy]["strong" if strong and armed() else "move"]]
	if not armed():
		_spend_toy()
	vel = Vector2.ZERO
	start_move(m)

func _tick_air(delta: float, dir: Vector2, held: bool) -> void:
	# Soltar o botão cedo encurta o pulo.
	if not held and not jump_cut and vy > 90.0 and not Terrain.ledge_near(world_x, world_z, jump_from):
		vy *= 0.55
		jump_cut = true
	if _double():
		return
	if _take("attack") and not air_used:
		air_used = true
		_face(dir)
		start_move(MOVES["airkick"])
		return
	if _take("strong"):
		_face(dir)
		pound_hang = 0.13
		vy = 50.0
		vel.x *= 0.3
		start_move(Armas.get_move(arsenal, "pd") if fancy() else MOVES["pound"])
		return
	_face(dir)
	hold_frame(0 if vy > 130.0 else (1 if vy > 50.0 else (2 if vy > -50.0 else (3 if vy > -140.0 else 4))))
	_fall(delta, dir)

## Pulo duplo: apertar pular de novo no ar dá um segundo impulso. Bem rente ao chão o botão fica guardado
## para o pulo normal, que sai assim que ela pisa.
func _double() -> bool:
	if air_jumped or buf != "jump" or (vy < 0.0 and height < 12.0):
		return false
	_take("jump")
	air_jumped = true
	air_used = false
	jump_cut = false
	vy = DOUBLE_V
	_leap_t = 0.09
	set_state(State.JUMP, "jump")
	double_jumped.emit()
	return true

func _fall(delta: float, dir: Vector2) -> void:
	var top := maxf(absf(vel.x), WALK)
	vel.x = move_toward(vel.x, dir.x * top, (300.0 if spring <= 1.0 else 700.0) * delta)
	vel.y = move_toward(vel.y, dir.y * WALK * DEPTH_RATE * 0.8, 200.0 * delta)
	world_x += vel.x * delta
	world_z += vel.y * delta
	vy -= GRAVITY * delta
	height += vy * delta
	if height <= 0.0:
		height = 0.0
		vy = 0.0
		vel *= 0.8
		set_state(State.IDLE, "land")
		landed.emit(self)

func _named(id: String) -> Dictionary:
	return Chutes.DATA[id] if Chutes.DATA.has(id) else MOVES[id]

func _branch(path: Array, index: int, gear: String="") -> void:
	var id: String = path[index]
	var src := Armas.get_move(arsenal,id) if gear=="" and fancy() and not Chutes.DATA.has(id) else _named(id)
	start_move(src.merged({"path":path,"index":index,"gear":gear}))

## Quanto do passo do golpe cabe neste quadro: começa perto do dobro e freia até quase zero.
## A soma na janela é a mesma da velocidade constante, então a distância total não muda.
func arranque(delta: float, de: int = 0) -> float:
	var fps := float(_info["anims"][anim]["fps"])
	var quadro := delta * float(move.get("speed", 1.0)) * fps
	var n := ceili((int(move["to"]) + 1) / quadro - 0.001) - maxi(ceili(de / quadro - 0.001), 1)
	# O relógio muda de passo entre as poses: anda pela parte da janela já percorrida.
	var passo := anim_rate * delta * fps
	var larg := int(move["to"]) + 1.0 - de
	var agora := (anim_t * fps - de) / larg
	var falta := func(u: float) -> float: return pow(1.0 - clampf(u, 0.0, 1.0), 2.0)
	var resto: float = 0.0 if agora + passo / larg >= 0.999 else falta.call(agora)
	return n * (falta.call(agora - passo / larg) - resto)

## Por quanto tempo o botão fica guardado.
func fila(k: String) -> float:
	return BUFFER_GOLPE if k in ["attack", "strong", "toy"] and (serie.index > 0 or state == State.ATTACK) else BUFFER

## Relógio do golpe, a pedido do autor: preparo e contato seguram a pose, o borrão passa rápido.
## Só freia, nunca acelera. Quem depende do tempo por outro caminho (queda, carga, tiro, vários acertos, carrinho) fica igual.
## "agil" apressa também as poses seguradas: é o que deixa a mordida encadeada mais viva que a primeira.
func _ritmo() -> float:
	if state != State.ATTACK or anim != move.get("anim", ""):
		return anim_rate
	for k in ["air", "special", "charged", "pound", "rehit", "roam", "fire", "lunge"]:
		if move.has(k) and not (k == "air" and move.has("serie")):
			return anim_rate
	var a: Dictionary = _info["anims"][anim]
	var f := frame_index()
	var from := int(move["from"])
	var n := int(a["n"])
	var to := mini(int(move["to"]), n - 1)
	var base := float(move.get("speed", 1.0))
	if anim == "dash" or from < 1 or from >= n or (f == from - 1 and from > 1):
		return base
	var pose := minf(0.06, 0.18 / maxi(1, n - 1 - to))
	if f < from:
		pose = 0.12 if from == 1 else 0.08 / (from - 1)
	elif f <= to:
		pose = 0.18 / (to - from + 1)
	if move.get("serie", 0) == 10:
		pose *= 1.25
	return minf(base, float(move.get("agil", 1.0)) / (float(a["fps"]) * pose))

func _tick_attack(delta: float, dir: Vector2) -> void:
	var f := frame_index()
	if move.get("pound", false):
		pound_hang -= delta
		if pound_hang <= 0.0 and vy > -300.0:
			vy = -430.0
		height += vy * delta
		vy -= GRAVITY * delta * (0.3 if pound_hang > 0.0 else 1.0)
		world_x += facing * 26.0 * delta
		if height <= 0.0:
			height = 0.0
			vy = 0.0
			vel = Vector2.ZERO
			start_move(Armas.get_move(arsenal, "pl") if fancy() else MOVES["pound_land"])
			pound_landed.emit()
			landed.emit(self)
		return
	if move.get("air", false):
		# A gravidade continua atuando. O impulso de contato só pode ocorrer uma vez.
		if anim in ["airkick","tesoura"] and f>=3 and height>3.0:
			if _take("strong"):
				_face(dir)
				pound_hang = 0.13
				vy = 50.0
				vel.x *= 0.3
				start_move(Armas.get_move(arsenal,"pd") if fancy() else MOVES["pound"])
				return
			if _take("attack"):
				_face(dir)
				if anim=="airkick":
					if hit_confirm:
						vy=maxf(vy,38.0)
					vel.x=facing*85.0
					start_move(Chutes.DATA.tesoura)
				else:
					vel.x=facing*137.0
					vy=minf(vy,-70.0)
					start_move(Chutes.DATA.voadora)
				return
		_fall(delta, dir * 0.5)
		return
	_tick_extras(delta, dir, f)
	if move.get("special", false):
		_tick_special(delta, dir, f)
	elif f >= int(move.get("lunge", 0)) and f <= int(move["to"]):
		# No carrinho o avanço perde força aos poucos.
		var st := float(move["step"]) * (1.0 - 0.14 * f if anim == "dash" else arranque(delta, int(move.get("lunge", 0))))
		world_x += facing * st * delta
	if move.has("fire") and not fired and f >= int(move["fire"]):
		fired = true
		toy_fired.emit(toy_in_use)
	var can := f >= int(move["cancel"]) or (hit_confirm and f >= int(move["to"]) + int(move.has("serie")))
	if can and buf != "":
		if move.has("path") and buf in ["attack","strong"]:
			var n := int(move.index)+1
			if n<move.path.size() and (move.gear=="" or (toy==move.gear and armed())):
				_face(dir)
				if _take("strong"):
					if move.gear!="":
						_use_toy(dir,true)
					else:
						start_move(Armas.get_move(arsenal,"f2") if fancy() else MOVES["s2"])
				else:
					buf=""
					_branch(move.path,n,move.gear)
				return
			# Arremate sem reiniciar a sequência.
			buf=""
		var nx := ""
		if buf == "toy" or (armed() and toy == toy_in_use and buf in ["attack", "strong"]):
			# Espada e pistola emendam os próprios golpes com qualquer botão de golpe.
			nx = move["next"].get("t", "") if toy == toy_in_use else ""
		elif fancy() and buf in ["attack", "strong"]:
			var key := "m" if buf == "attack" else "s"
			var id: String = {"m": "x2", "s": "f2"}[key] if move["anim"] == "dash" else move["next"].get(key, "")
			if id != "":
				buf = ""
				_face(dir)
				start_move(Armas.get_move(arsenal, id))
				return
		elif buf in ["attack", "strong"] and move["next"].has("m" if buf == "attack" else "s"):
			if buf == "strong" and at_s == 0 and move["anim"] != "s1" and move["anim"] != "s2":
				# Do médio para o forte, cada golpe leva ao forte que combina com ele.
				nx = move["next"]["s"]
				at_s = route_s.find(nx) + 1
			else:
				nx = _next_in_route(buf == "strong")
		if nx != "":
			buf = ""
			_face(dir)
			start_move(_named(nx))
			return
		if buf == "jump" and hit_confirm and move.get("jump_cancel", false):
			# Depois de jogar o zumbi para o alto, dá para pular atrás dele.
			buf = ""
			vel = Vector2(facing * 30.0, 0.0)
			_launch()
			return
	if anim_done():
		vel = Vector2.ZERO
		set_state(State.IDLE, "idle")
	elif f > int(move["cancel"]) and dir.length() > 0.5 and move["next"].is_empty() == false:
		# No fim do golpe, andar já tira a Isis da pose.
		vel = Vector2.ZERO
		set_state(State.WALK, "walk")

## O que só as armas da loja têm: efeito em certos quadros, acertar várias vezes, andar durante o golpe e o arremate.
func _tick_extras(delta: float, dir: Vector2, f: int) -> void:
	var list: Array = move.get("cast", [])
	while cast_i < list.size() and f >= int(list[cast_i][0]):
		cast_i += 1
		casted.emit(str(list[cast_i - 1][1]))
	if move.has("roam") and f >= mini(int(move["from"]), 2) and f <= int(move["to"]):
		world_x += dir.x * float(move["roam"]) * delta
		world_z += dir.y * float(move["roam"]) * 0.6 * delta
	if move.has("rehit") and attack_active():
		rehit_t += delta
		if rehit_t >= float(move["rehit"]):
			rehit_t = 0.0
			already_hit.clear()
	if move.has("then") and not turned and f >= int(move["then"][0]):
		turned = true
		move = move.merged(move["then"][1], true)
		already_hit.clear()
		rehit_t = -9.0             # o arremate acerta uma vez só

func _tick_special(delta: float, dir: Vector2, f: int) -> void:
	invuln = maxf(invuln, 0.2)
	if move.has("spin") and state_t >= float(move["spin"]):
		start_move(Armas.get_move(arsenal, "sf"))
		return
	if f >= int(move["from"]) and f <= int(move["to"]):
		world_x += dir.x * 46.0 * delta
		world_z += dir.y * 30.0 * delta
		rehit_t += delta
		if rehit_t > 0.24:
			rehit_t = 0.0
			already_hit.clear()
	if not fired and f >= int(move["burst"]):
		fired = true
		special_burst.emit()
