class_name GameAudio
extends Node
## Toca efeitos em vários canais e a música em laço.

const DIR := "res://assets/audio/"
const VOICES := 10

var music: AudioStreamPlayer
var voices: Array[AudioStreamPlayer] = []
var next_voice: int = 0
var current: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music = AudioStreamPlayer.new()
	music.volume_db = -11.0
	add_child(music)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.volume_db = -5.0
		add_child(p)
		voices.append(p)

func _exit_tree() -> void:
	music.stop()
	for p in voices:
		p.stop()

func sfx(sound: String, pitch_spread: float = 0.06) -> void:
	var p := voices[next_voice]
	next_voice = (next_voice + 1) % VOICES
	p.stream = load(DIR + sound + ".wav")
	p.pitch_scale = randf_range(1.0 - pitch_spread, 1.0 + pitch_spread)
	p.play()

func play_music(track: String) -> void:
	if track == current:
		return
	current = track
	if track == "":
		music.stop()
		return
	var s: AudioStreamOggVorbis = load(DIR + track + ".ogg")
	s.loop = true
	music.stream = s
	music.play()
