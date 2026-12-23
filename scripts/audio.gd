class_name GameAudio
extends Node
## Toca efeitos em vários canais e a música em laço.
## Para trocar um som sem mexer no jogo, ponha um arquivo com o mesmo nome (.wav, .ogg ou .mp3)
## numa pasta "sons" ao lado do executável. A lista de nomes está no README.

const DIR := "res://assets/audio/"
const VOICES := 10
const TYPES := ["wav", "ogg", "mp3"]
## O mesmo som não recomeça antes deste tempo: evita picos quando vários golpes acertam juntos.
const SAME_GAP := 0.07

var music: AudioStreamPlayer
var voices: Array[AudioStreamPlayer] = []
var next_voice: int = 0
var current: String = ""
var cache: Dictionary = {}
var last_played: Dictionary = {}
var folders: Array[String] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	folders = [OS.get_executable_path().get_base_dir().path_join("sons"), "user://sons"]
	music = AudioStreamPlayer.new()
	music.bus = "Musica"
	music.volume_db = -11.0
	add_child(music)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Efeitos"
		p.volume_db = -5.0
		add_child(p)
		voices.append(p)
	apply_volume()

## Música e efeitos em canais separados, e um limitador no fim para a soma nunca estourar.
func _setup_buses() -> void:
	for bus_name in ["Musica", "Efeitos"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus_name)
			AudioServer.set_bus_send(i, "Master")
	if AudioServer.get_bus_effect_count(0) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -4.0
		lim.pre_gain_db = 0.0
		AudioServer.add_bus_effect(0, lim)

func apply_volume() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musica"), Settings.db(Settings.music))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Efeitos"), Settings.db(Settings.sfx))

func _exit_tree() -> void:
	music.stop()
	for p in voices:
		p.stop()

## Procura primeiro um arquivo do jogador na pasta "sons"; se não houver, usa o som que vem no jogo.
func stream(sound: String) -> AudioStream:
	if cache.has(sound):
		return cache[sound]
	var s: AudioStream = null
	for folder in folders:
		for type in TYPES:
			var path := folder.path_join(sound + "." + type)
			if s == null and FileAccess.file_exists(path):
				match type:
					"wav":
						s = AudioStreamWAV.load_from_file(path)
					"ogg":
						s = AudioStreamOggVorbis.load_from_file(path)
					"mp3":
						s = AudioStreamMP3.load_from_file(path)
	if s == null:
		for type in ["wav", "ogg"]:
			if s == null and ResourceLoader.exists(DIR + sound + "." + type):
				s = load(DIR + sound + "." + type)
	cache[sound] = s
	return s

func sfx(sound: String, pitch_spread: float = 0.06) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last_played.get(sound, -9.0)) < SAME_GAP:
		return
	var s := stream(sound)
	if s == null:
		return
	last_played[sound] = now
	var p := voices[next_voice]
	next_voice = (next_voice + 1) % VOICES
	p.stream = s
	p.pitch_scale = randf_range(1.0 - pitch_spread, 1.0 + pitch_spread)
	p.play()

func play_music(track: String) -> void:
	if track == current:
		return
	current = track
	if track == "":
		music.stop()
		return
	var s := stream(track)
	if s == null:
		return
	if s is AudioStreamOggVorbis:
		s.loop = true
	elif s is AudioStreamMP3:
		s.loop = true
	elif s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	music.stream = s
	music.play()
