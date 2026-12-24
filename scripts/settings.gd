class_name Settings
extends RefCounted
## Escolhas do jogador, guardadas entre uma partida e outra.

const PATH := "user://config.cfg"
const STEPS := 10
## Sobe quando o volume padrão muda: ajustes salvos por uma versão mais antiga voltam ao padrão.
const SOUND_VERSION := 2

## Volumes de 0 a 10. O padrão é baixo de propósito.
static var music: int = 4
static var sfx: int = 5
static var voice: int = 6
## Botões do controle trocados pelo jogador: ação -> número do botão. Vazio usa o padrão.
static var pad: Dictionary = {}

static func load_all() -> void:
	var f := ConfigFile.new()
	if f.load(PATH) != OK:
		return
	if int(f.get_value("som", "versao", 1)) >= SOUND_VERSION:
		music = clampi(int(f.get_value("som", "musica", music)), 0, STEPS)
		sfx = clampi(int(f.get_value("som", "efeitos", sfx)), 0, STEPS)
		voice = clampi(int(f.get_value("som", "vozes", voice)), 0, STEPS)
	var saved: Variant = f.get_value("controle", "botoes", {})
	if saved is Dictionary:
		pad = saved

static func save() -> void:
	var f := ConfigFile.new()
	f.set_value("som", "versao", SOUND_VERSION)
	f.set_value("som", "musica", music)
	f.set_value("som", "efeitos", sfx)
	f.set_value("som", "vozes", voice)
	f.set_value("controle", "botoes", pad)
	f.save(PATH)

## Volume em decibéis: cada passo muda pouco no alto e mais perto do zero, como o ouvido espera.
static func db(level: int) -> float:
	if level <= 0:
		return -80.0
	return linear_to_db(pow(float(level) / STEPS, 2.0))
