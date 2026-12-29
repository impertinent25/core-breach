class_name Settings
extends RefCounted
## Escolhas do jogador, guardadas entre uma partida e outra.

const PATH := "user://config.cfg"
const STEPS := 10
## Sobe quando o volume padrão muda: ajustes salvos por uma versão mais antiga voltam ao padrão.
const SOUND_VERSION := 2

## Volumes de 0 a 10. O padrão é baixo de propósito.
const WIDE_RATIO := 0.9
static var wide_view:=true
static var music: int = 4
static var sfx: int = 5
static var voice: int = 6
static var extra_voice := true
static var attack_tips := true
## Botões do controle trocados pelo jogador: ação -> número do botão. Vazio usa o padrão.
static var pad: Dictionary = {}
## Roupa neon: personagem -> lista de peças ligadas (ver Outfit). light é a cor da luz.
static var outfit: Dictionary = {}
static var light: int = 0
## Último espaço de jogo salvo usado (ver Save).
static var relaxed := false
static var still_camera := false
## Poses novas da série de socos (assets/golpes_v077). Desligada, volta às folhas de antes. Não é salva.
static var poses_novas := true
static var window_width:=0
static var soft_text:=true
static var mobile_integer:=false
static var mobile_lite:=false
static var fast_mobile:=true
static var fullscreen:=true
static var slot: int = 0

static func load_all() -> void:
	var f := ConfigFile.new()
	if f.load(PATH) != OK:
		return
	if int(f.get_value("som", "versao", 1)) >= SOUND_VERSION:
		music = clampi(int(f.get_value("som", "musica", music)), 0, STEPS)
		sfx = clampi(int(f.get_value("som", "efeitos", sfx)), 0, STEPS)
		voice = clampi(int(f.get_value("som", "vozes", voice)), 0, STEPS)
	attack_tips = bool(f.get_value("jogo", "dicas_de_ataque", true))
	extra_voice = bool(f.get_value("som", "voz_extra", true))
	var saved: Variant = f.get_value("controle", "botoes", {})
	if saved is Dictionary:
		pad = saved
	var worn: Variant = f.get_value("roupa", "pecas", {})
	if worn is Dictionary:
		outfit = worn
	light = int(f.get_value("roupa", "luz", 0))
	relaxed = f.get_value("jogo","tranquilo",false)
	still_camera = f.get_value("jogo","camera",false)
	wide_view=bool(f.get_value("video","ampla",true))
	window_width=clampi(int(f.get_value("video","largura",0)),0,3840)
	soft_text=bool(f.get_value("video","suave",true))
	mobile_integer=bool(f.get_value("video","inteiro_mobile",false))
	mobile_lite=bool(f.get_value("video","leve_mobile",false))
	fast_mobile=bool(f.get_value("video","rapido_mobile",true))
	fullscreen=bool(f.get_value("video","cheia",true))
	slot = clampi(int(f.get_value("jogo", "espaco", 0)), 0, Save.SLOTS - 1)

static func save() -> void:
	if OS.has_feature("ensaio_v053") or OS.get_cmdline_user_args().has("--ensaio-v053"):return
	var f := ConfigFile.new()
	f.set_value("som", "versao", SOUND_VERSION)
	f.set_value("som", "musica", music)
	f.set_value("som", "efeitos", sfx)
	f.set_value("som", "vozes", voice)
	if not attack_tips:
		f.set_value("jogo", "dicas_de_ataque", false)
	if not extra_voice:
		f.set_value("som", "voz_extra", false)
	f.set_value("controle", "botoes", pad)
	f.set_value("roupa", "pecas", outfit)
	f.set_value("roupa", "luz", light)
	f.set_value("jogo", "espaco", slot)
	f.set_value("jogo","tranquilo",relaxed)
	f.set_value("jogo","camera",still_camera)
	f.set_value("video","ampla",wide_view)
	f.set_value("video","largura",window_width)
	f.set_value("video","suave",soft_text)
	f.set_value("video","inteiro_mobile",mobile_integer)
	f.set_value("video","leve_mobile",mobile_lite)
	f.set_value("video","rapido_mobile",fast_mobile)
	f.set_value("video","cheia",fullscreen)
	f.save(PATH)

## Volume em decibéis: cada passo muda pouco no alto e mais perto do zero, como o ouvido espera.
static func db(level: int) -> float:
	if level <= 0:
		return -80.0
	return linear_to_db(pow(float(level) / STEPS, 2.0))
