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
const FOREST := {"bosque_ponte":"area_achados","bosque_lago":"area3_espelhos",
	"bosque_casa":"area4_torre","bosque_expresso":"musica_final","bosque_festa":"musica_fase"}
const CLIPS := ["pulo","pulo_duplo","pouso","vento","vento_forte","soco","batida","marreta","final","escudo",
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

# Ambiência mais distante que os sinais de batalha, sem ocupar os seis canais de impacto.
var air:=AudioStreamPlayer2D.new()
var wind_time:=2.6
var dynamic_db:=0.0
var charge_level:=0
var duo_cue:=false

func landscape(g,dt:float)->void:
	var power:float=g.player.charge
	var level:=2 if power>=1.0 else (1 if power>=0.24 else 0)
	if level>charge_level:
		sfx("magia_forte" if level==2 else "energia",0.0,-5.)
	charge_level=level
	if g.dupla.active and not duo_cue:sfx("fusao",0.,-3.)
	duo_cue=g.dupla.active
	var target:=-2.4
	if current=="chefe":target=0.
	elif g.locked or g.hits>0:target=-0.5
	elif not g.bosque.active and g.wave>=0 and g.wave<Stage.WAVES.size():
		var wave:Dictionary=Stage.WAVES[g.wave]
		if g.cam_x+325.>float(wave.get("cam",INF)):target=-1.3
	var v:=move_toward(dynamic_db,target,dt*2.6)
	if dynamic_db!=v:
		dynamic_db=v
		_music_level()
	wind_time-=dt
	if wind_time>0. or speech_mix>0. or level>0 or g.locked or current=="chefe":return
	var index:=floori(g.cam_x/220.)
	var cues:=["vento","bolha","nota1","cano_1","nota2"] if g.bosque.active else ["cano_1","bolha","nota1","vento"]
	var area:int=g.bosque.chapter if g.bosque.active else Stage.zone_of(g.cam_x+60.)
	wind_time=4.1+0.4*posmod(index,4)
	air.stream=stream(cues[clampi(area,0,cues.size()-1)])
	if air.stream==null:return
	var view:=get_viewport().get_visible_rect().size
	var pan:=clampf((float(index)*220.+195.-g.cam_x)/240.,.13,.87)
	air.global_position=get_viewport().get_canvas_transform().affine_inverse()*(view*Vector2(pan,.5))
	air.play()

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

## Um único aviso pode esperar pelo fim de uma frase. O desfecho tem prioridade.
const VOICE_GAP := 0.16
const MUSIC_UNDER_VOICE := -4.5
var speech_bank: Dictionary = {}
var pending_speech: AudioStream
var speech_gap := 0.0
var speech_mix := 0.0
var previewing := false
var preview_next := false

func _warm_voices() -> void:
	for key in extras:
		speech_bank[key] = load(EXTRA_DIR + key + ".wav")
	for key in ["v_isis_inicio","v_isis_vida_baixa"]:
		if ResourceLoader.exists(DIR + key + ".wav"):
			stream(key)

func stop_preview() -> void:
	preview_next = false
	if previewing:
		speakers["isis"].stop()
		speech_gap = 0.0
		previewing = false

func preview() -> void:
	if extras.is_empty() or not Settings.extra_voice or Settings.voice == 0:
		return
	var p: AudioStreamPlayer = speakers["isis"]
	if p.playing or (previewing and speech_gap > 0.0):
		preview_next = previewing
		return
	var key := extras[sample_index % extras.size()]
	var clip: AudioStream = speech_bank.get(key)
	if clip == null:
		clip = load(EXTRA_DIR + key + ".wav")
	previewing = true
	preview_next = false
	sample_index = (sample_index + 1) % extras.size()
	_speak(clip)

func _speak(clip: AudioStream) -> void:
	var p: AudioStreamPlayer = speakers["isis"]
	p.stream_paused = false
	p.stream = clip
	p.pitch_scale = 1.0
	p.play()
	speech_gap = VOICE_GAP

func _music_level() -> void:
	var base := Settings.db(Settings.music)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musica"), base + dynamic_db + MUSIC_UNDER_VOICE * speech_mix if Settings.music > 0 else base)

func _process(delta: float) -> void:
	var p: AudioStreamPlayer = speakers["isis"]
	var q: AudioStreamPlayer = speakers["dupla"]
	var hold := get_tree().paused and not previewing
	if p.stream_paused != hold:
		p.stream_paused = hold
	if not hold:
		if p.playing or q.playing:
			speech_gap = VOICE_GAP
		else:
			speech_gap = maxf(0.0, speech_gap - delta)
			if speech_gap == 0.0:
				if pending_speech != null:
					_speak(pending_speech)
					pending_speech = null
				elif preview_next:
					preview()
				else:
					previewing = false
	# A música não volta a subir na pausa curta entre duas frases.
	var linked := speech_mix > 0.0 and (preview_next or pending_speech != null)
	var speaking := not hold and (p.playing or q.playing or linked) and Settings.voice > 0
	var level := move_toward(speech_mix, 1.0 if speaking else 0.0, delta / (0.085 if speaking else 0.38))
	if level != speech_mix:
		speech_mix = level
		_music_level()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	air.bus="Efeitos"
	air.volume_db=-20.
	air.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(air)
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
	_warm_voices()
	# O primeiro chefe troca a música no mesmo quadro em que entra em cena.
	# Prepare os três OGG do jogo antes da partida, sem iniciar a reprodução
	# nem antecipar a leitura de arquivos personalizados de tamanho desconhecido.
	if OS.has_feature("windows"):
		for layer in BOSS_LAYERS:
			if not _own_file(layer):
				stream(layer)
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
	if Settings.voice == 0:
		speakers["isis"].stop()
		speakers["dupla"].stop()
		pending_speech = null
		preview_next = false
		previewing = false
		speech_gap = 0.0
		speech_mix = 0.0
	_music_level()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Efeitos"), Settings.db(Settings.sfx) + (SFX_BUS_DB if Settings.sfx > 0 else 0.0))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Vozes"), Settings.db(Settings.voice))

func _exit_tree() -> void:
	pending_speech = null
	speech_bank.clear()
	speech_mix = 0.0
	_music_level()
	if fade != null:
		fade.kill()
	for player in get_children():
		if player is AudioStreamPlayer or player is AudioStreamPlayer2D:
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
		if FOREST.has(sound):
			s = load(DIR + FOREST[sound] + ".ogg")
		elif TRACKS.has(sound):
			s = load(STUDIO + TRACKS[sound] + ".ogg")
		elif sound in CLIPS and not _own_file(sound + "1"):
			var bank := STUDIO + "v056/" if sound in ["pulo", "pulo_duplo"] else STUDIO
			s = load(bank + sound + ".wav")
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

# Edição portátil com efeitos já disponíveis no banco original. O ganho extra é local, sem
# afetar o volume dos sons enviados pelo jogador ou dos demais efeitos.
enum Corte { PADRAO, SOCO, CHUTE, BOTE, GIRO, AGUA }
const AJUSTE_ARCADE_DB := -3.0
const SOCOS := [
	preload("res://assets/audio/soco1.wav"),
	preload("res://assets/audio/soco2.wav")
]
const CORTES := {
	Corte.CHUTE: preload("res://assets/audio/chute1.wav"),
	Corte.BOTE: preload("res://assets/audio/mordida1.wav"),
	Corte.GIRO: preload("res://assets/audio/vento1.wav"),
	Corte.AGUA: preload("res://assets/audio/bolha1.wav")
}
var proximo_soco:=0

static func corte_de_contato(m:Dictionary)->Corte:
	if m.has("flor_id"):
		match m.anim:
			"pounce":return Corte.BOTE
			"roll":return Corte.GIRO
	if m.get("arma_serie","soco")!="soco" or m.has("charged"):return Corte.PADRAO
	# No encadeamento, a voadora fica com o som clássico para separar
	# o lançamento (6) do arremate (10). O chute m3 pode variar de posição.
	if m.get("serie",0) in [5,9] and m.anim in ["m3","voadora"]:return Corte.PADRAO
	match m.anim:
		"m1","m5","m6":return Corte.SOCO
		"m3","crescente","voadora","queda61","airkick":return Corte.CHUTE
	return Corte.PADRAO

## db muda só este toque: a moeda repete muito e por isso soa mais baixo que o resto.
func sfx(sound: String, pitch_spread: float = 0.06, db: float = 0.0, corte:=Corte.PADRAO) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last_played.get(sound, -9.0)) < SAME_GAP:
		return
	var s := pick(sound)
	if s == null:
		return
	# Sortear o banco habitual primeiro preserva o estado da simulação e
	# as substituições de sons externos, cujo caminho não é res://.
	if corte!=Corte.PADRAO and s.resource_path.begins_with("res://"):
		if corte==Corte.SOCO:
			s=SOCOS[proximo_soco]
			proximo_soco=1-proximo_soco
		else:
			s=CORTES[corte]
		db+=AJUSTE_ARCADE_DB
		pitch_spread=minf(pitch_spread,.012)
	last_played[sound] = now
	var p := voices[next_voice]
	next_voice = (next_voice + 1) % VOICES
	p.stream = s
	p.volume_db = (-6.0 if sound in CLIPS else SFX_DB) + db - speech_mix*3.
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
	var extra := s == null and group in extras and Settings.extra_voice
	if extra:
		if group != "v_isis_vitoria" and now < next_extra:
			return
		s = speech_bank.get(group)
		if s == null:
			s = load(EXTRA_DIR + group + ".wav")
		rest = maxf(rest, 10.0)
	if s == null:
		return
	if who == "isis" and (extra or s.resource_path.begins_with(DIR + "v_")):
		if Settings.voice == 0:
			return
		if p.playing or speakers["dupla"].playing or speech_gap > 0.0 or pending_speech != null:
			if (not must and group != "v_isis_inicio") or (pending_speech != null and group != "v_isis_vitoria"):
				return
			pending_speech = s
		else:
			_speak(s)
		if extra:
			next_extra = now + 3.5
		quiet_until[group] = now + rest
		return
	quiet_until[group] = now + rest
	p.stream = s
	p.pitch_scale = 1.0 if s.resource_path.begins_with(DIR + "v_") else randf_range(0.97, 1.03)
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
	dynamic_db=0.0
	_music_level()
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
	sfx("acorde",0.,-3.)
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
	if now < next_reply_ms or p.playing or Settings.voice == 0 or speakers["isis"].playing or pending_speech != null:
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
