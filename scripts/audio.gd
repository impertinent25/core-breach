class_name GameAudio
extends Node
## Toca efeitos em vários canais, vozes em canais próprios e a música em laço.
## Sons com variações (soco1, soco2...) estão listados em sons.json; o jogo sorteia uma delas.
## Para trocar um som sem mexer no jogo, ponha um arquivo com o mesmo nome (.wav, .ogg ou .mp3)
## numa pasta "sons" ao lado do executável. A lista de nomes está no README.

const DIR := "res://assets/audio/"
const STUDIO := "res://assets/som_v005/"
const TRACKS := {
	"tema_menu":"menu", "area1_carrossel":"parque", "area2_calda":"calda",
	"area3_espelhos":"espelhos", "area4_torre":"torre", "area_achados":"achados",
	"musica_final":"trem", "chefe_base":"chefe_base", "chefe_camada2":"chefe_ritmo",
	"chefe_camada3":"chefe_brilho", "vitoria":"vitoria"
}
const CLIPS := ["pulo","pouso","vento","vento_forte","soco","batida","marreta","final","escudo",
	"menu","pega","moeda","estrela","magia","magia_forte","energia","bolha","cura","fruta","mordida"]
const VOICES := 6
const BOSS_LAYERS := ["chefe_base", "chefe_camada2", "chefe_camada3"]
const TYPES := ["wav", "ogg", "mp3"]
## O mesmo som não recomeça antes deste tempo: evita picos quando vários golpes acertam juntos.
const SAME_GAP := 0.07

## Volume da música e quanto dura a troca suave de um tema para outro.
const MUSIC_DB := -5.5
const SILENT := -50.0
const FADE := 0.88

var music: AudioStreamPlayer
## O tema que está saindo.
var old: AudioStreamPlayer
var fade: Tween
var voices: Array[AudioStreamPlayer] = []
var next_voice: int = 0
var current: String = ""
var cache: Dictionary = {}
var last_played: Dictionary = {}
var folders: Array[String] = []
## Quantas variações cada som tem, e qual tocou por último, para não repetir.
var variants: Dictionary = {}
var last_pick: Dictionary = {}
## Quantas variações numeradas o jogador pôs na pasta de sons para cada som.
var own_count: Dictionary = {}
## Um canal por quem fala: ninguém fala por cima de si mesmo.
var speakers: Dictionary = {}
var quiet_until: Dictionary = {}

## Pacote opcional. As falas de ação só entram quando não há substituição do jogador.
const EXTRA_DIR := DIR + "extras/"
var extras: Array[String] = []
var sample_index := 0
var next_extra := 0.0

func stop_preview() -> void:
	var p: AudioStreamPlayer = speakers["isis"]
	if p.stream != null and p.stream.resource_path.begins_with(EXTRA_DIR):
		p.stop()

func preview() -> void:
	if extras.is_empty() or not Settings.extra_voice or Settings.voice == 0:
		return
	var p: AudioStreamPlayer = speakers["isis"]
	if p.playing:
		return
	p.stream = load(EXTRA_DIR + extras[sample_index] + ".wav")
	p.pitch_scale = 1.0
	p.play()
	sample_index = (sample_index + 1) % extras.size()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	for group in ["v_isis_pega","v_isis_golpe","v_isis_vacina","v_isis_especial","v_isis_vitoria"]:
		if ResourceLoader.exists(EXTRA_DIR + group + ".wav"):
			extras.append(group)
	folders = [OS.get_executable_path().get_base_dir().path_join("sons"), "user://sons"]
	music = AudioStreamPlayer.new()
	music.bus = "Musica"
	music.volume_db = MUSIC_DB
	add_child(music)
	old = AudioStreamPlayer.new()
	old.bus = "Musica"
	old.volume_db = SILENT
	add_child(old)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Efeitos"
		p.volume_db = SFX_DB
		add_child(p)
		voices.append(p)
	for who in ["isis", "outros", "locutor", "dupla"]:
		var p := AudioStreamPlayer.new()
		p.bus = "Vozes"
		p.volume_db = -6.0
		add_child(p)
		speakers[who] = p
	if FileAccess.file_exists(DIR + "sons.json"):
		variants = JSON.parse_string(FileAccess.get_file_as_string(DIR + "sons.json"))
	apply_volume()

## Música e efeitos em canais separados, e um limitador no fim para a soma nunca estourar.
func _setup_buses() -> void:
	for bus_name in ["Musica", "Efeitos", "Vozes"]:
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

const SFX_BUS_DB := -3.0

func apply_volume() -> void:
	for bus: String in ["Musica","Efeitos","Vozes"]:
		var level: int = {"Musica":Settings.music,"Efeitos":Settings.sfx,"Vozes":Settings.voice}[bus]
		AudioServer.set_bus_mute(AudioServer.get_bus_index(bus),level == 0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musica"), Settings.db(Settings.music))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Efeitos"), Settings.db(Settings.sfx) + (SFX_BUS_DB if Settings.sfx > 0 else 0.0))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Vozes"), Settings.db(Settings.voice))

func _exit_tree() -> void:
	if fade != null:
		fade.kill()
	for player in get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	cache.clear()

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
		if TRACKS.has(sound):
			s = load(STUDIO + TRACKS[sound] + ".ogg")
		elif sound in CLIPS and not _own_file(sound + "1"):
			s = load(STUDIO + sound + ".wav")
		for type in ["wav", "ogg"]:
			if s == null and ResourceLoader.exists(DIR + sound + "." + type):
				s = load(DIR + sound + "." + type)
	cache[sound] = s
	return s

## Escolhe uma das variações do som, diferente da última. Um arquivo do jogador com o nome
## sem número (soco.wav) vale no lugar de todas; numerados (soco1.wav, soco2.wav...) viram as
## variações, quantos houver em sequência.
func pick(sound: String) -> AudioStream:
	var own := stream(sound)
	if own != null:
		return own
	if not own_count.has(sound):
		var c := 0
		while c < 9 and _own_file(sound + str(c + 1)):
			c += 1
		own_count[sound] = c
	var n := int(own_count[sound])
	if n <= 0:
		n = int(variants.get(sound, 0))
	if n <= 0:
		return null
	var i := randi() % n
	if n > 1 and i == int(last_pick.get(sound, -1)):
		i = (i + 1) % n
	last_pick[sound] = i
	return stream(sound + str(i + 1))

func _own_file(sound: String) -> bool:
	for folder in folders:
		for type in TYPES:
			if FileAccess.file_exists(folder.path_join(sound + "." + type)):
				return true
	return false

const SFX_DB := -11.0

## db muda só este toque: a moeda repete muito e por isso soa mais baixo que o resto.
func sfx(sound: String, pitch_spread: float = 0.06, db: float = 0.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last_played.get(sound, -9.0)) < SAME_GAP:
		return
	var s := pick(sound)
	if s == null:
		return
	last_played[sound] = now
	var p := voices[next_voice]
	next_voice = (next_voice + 1) % VOICES
	p.stream = s
	p.volume_db = (-6.0 if sound in CLIPS else SFX_DB) + db
	p.pitch_scale = randf_range(1.0 - pitch_spread, 1.0 + pitch_spread)
	p.play()

## Fala de um grupo (v_isis_golpe, v_loc_onda...). chance evita repetição; rest é o descanso
## desse grupo em segundos. must interrompe a fala anterior de quem fala.
func say(who: String, group: String, chance: float = 1.0, rest: float = 0.0, must: bool = false) -> void:
	var p: AudioStreamPlayer = speakers[who]
	var now := Time.get_ticks_msec() / 1000.0
	if (p.playing and not must) or now < float(quiet_until.get(group, 0.0)) or randf() > chance:
		return
	var s := pick(group)
	if s == null and group in extras and Settings.extra_voice and Settings.voice > 0:
		if group != "v_isis_vitoria" and (p.playing or now < next_extra):
			return
		s = load(EXTRA_DIR + group + ".wav")
		next_extra = now + 2.5
		rest = maxf(rest, 10.0)
	if s == null:
		return
	quiet_until[group] = now + rest
	p.stream = s
	p.pitch_scale = 1.0 if s.resource_path.begins_with(DIR + "v_") or s.resource_path.begins_with(EXTRA_DIR) else randf_range(0.97, 1.03)
	p.play()

## A vitória pertence ao canal de música e cede lugar ao tema ao terminar.
func victory() -> void:
	if current == "vitoria":
		return
	current = "vitoria"
	var win := stream(current)
	if win == null:
		play_music("tema_menu")
		return
	_swap(win)
	music.volume_db = MUSIC_DB
	music.finished.connect(_after_victory, CONNECT_ONE_SHOT)

func _after_victory() -> void:
	if current == "vitoria":
		play_music("tema_menu")

func play_music(track: String) -> void:
	if track == current:
		return
	current = track
	_swap(_looped(track) if track != "" else null)

func _looped(track: String) -> AudioStream:
	var s := stream(track)
	if s is AudioStreamOggVorbis or s is AudioStreamMP3:
		s.loop = true
	elif s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	return s

## O tema novo entra enquanto o antigo sai, sem corte.
func _swap(s: AudioStream) -> void:
	var gone := music
	music = old
	old = gone
	if fade != null:
		fade.kill()
	fade = create_tween().set_parallel()
	fade.tween_property(old, "volume_db", SILENT, FADE)
	fade.tween_callback(old.stop).set_delay(FADE)
	if s == null:
		# A troca anterior pode ter sido interrompida antes de liberar este canal.
		music.stop()
		music.stream = null
		return
	music.stream = s
	music.volume_db = MUSIC_DB if current == "vitoria" else -26.0
	music.play()
	fade.tween_property(music, "volume_db", MUSIC_DB, FADE * 0.75)

## Chefe: três camadas do mesmo tema tocam juntas, e cada fase de vida abre mais uma.
func play_boss() -> void:
	if current == "chefe":
		return
	current = "chefe"
	var sync := AudioStreamSynchronized.new()
	sync.stream_count = BOSS_LAYERS.size()
	for i in BOSS_LAYERS.size():
		sync.set_sync_stream(i, _looped(BOSS_LAYERS[i]))
		sync.set_sync_stream_volume(i, 0.0 if i == 0 else SILENT)
	_swap(sync)

func boss_phase(phase: int) -> void:
	var sync := music.stream as AudioStreamSynchronized
	if current != "chefe" or sync == null or phase >= BOSS_LAYERS.size():
		return
	create_tween().tween_method(func(db: float) -> void: sync.set_sync_stream_volume(phase, db), -30.0, 0.0, 2.0)

## Uma reação curta por legenda. O canal compartilhado evita sobreposição ao pular falas.
var next_reply_ms := 0
var last_reply := {}

func react(speaker: String, line: String) -> void:
	if speaker != "ISIS" and speaker != "MARIA FLOR":
		return
	var p: AudioStreamPlayer = speakers["dupla"]
	var now := Time.get_ticks_msec()
	if now < next_reply_ms or p.playing or Settings.voice == 0:
		return
	var flor := speaker == "MARIA FLOR"
	var key := "flor" if flor else "isis"
	var index := 0
	if "?" in line:
		index = 1 if flor else 0
	elif "..." in line or "TCHAU" in line or "CUIDO" in line:
		index = 3
	elif "GRRR" in line or "SUSTO" in line or "SOCORRO" in line:
		index = 2
	elif "!" in line:
		index = (4 if "AU AU" in line or "AUUU" in line else 0) if flor else 1
	else:
		index = 3 if flor else 4
	if last_reply.get(key,-1) == index:
		index = (2 if index == 4 else 4)
	var file := STUDIO + key + "_" + str(index) + ".wav"
	if not cache.has(file):
		cache[file] = load(file)
	p.stream = cache[file]
	p.volume_db = -9.5 if flor else -10.0
	p.pitch_scale = 1.0
	p.play()
	last_reply[key] = index
	next_reply_ms = now + 450
