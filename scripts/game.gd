extends Node2D
## Fase 1, os bastidores do carrossel: fluxo, ondas, golpes, brinquedos, câmera e efeitos.

enum Mode { TITLE, TALK, PLAY, ENDING, CLEAR, OVER }

const VIEW_W := Stage.VIEW_W
## Quantos zumbis atacam ao mesmo tempo no começo e do meio da fase em diante.
const ATTACKERS_EARLY := 2
const ATTACKERS_LATE := 3
const TOY_KINDS := ["bolhas", "giz", "pato", "ioio", "vacina", "lapis", "agua"]
## Canos estourados na parede do fundo, em unidades.
const FALLS := [1450.0]

var mode: Mode = Mode.TITLE
var player: Player
var flor: Companion
var dupla := preload("res://scripts/dupla.gd").new()
var enemies: Array[Enemy] = []
var props: Array[Dictionary] = []
var items: Array[Dictionary] = []
var bosque:=preload("res://scripts/bosque.gd").new()
var shots: Array[Dictionary] = []
var fx: Array[Dictionary] = []

var cam_x: float = 0.0
var view_ratio := 1.0
var view_left := 0.0
var view_right := VIEW_W
var view_top := 0.0
## Quanto a câmera subiu: só passa de zero na torre da calda e no balão.
var cam_y: float = 0.0
## Altura que a câmera acompanha: durante o pulo ela não desce até o chão lá de baixo.
var cam_foot: float = 0.0
var locked: bool = false
var wave: int = 0
var group: int = 0
var called_help: bool = false
var hitstop: float = 0.0
var shake: float = 0.0
## Tremor para os lados: só no golpe pesado ou final da jogadora, nunca em chefe.
var shake_lado: float = 0.0
var go_timer: float = 0.0
var mode_t: float = 0.0
var clock: float = 0.0
var score: int = 0
var lives: int = 3
var continues: int = 0
var hits: int = 0
var best_hits: int = 0
var rescued: int = 0
var cured: Array[Actor] = []
var far: Node2D
var gear_layer: Node2D
## Tema (0 a 3) e lugar (índice em Stage.ZONES) em que a câmera está.
var zone: int = 0
var place: int = 0
## Objetos que passam no trilho, um jogo por área, e o que cada sprite mostra agora.
const PASSERS := ["cavalos", "passa1", "passa2", "passa3"]
var passer_tex: Array[Texture2D] = []
var passer_x: Array[float] = []
var mid_layer: Node2D
var gear_home: Array[Vector2] = []
var gear_locations := PackedFloat32Array()
var gear_margin := 0.0
var last_portal := Vector2(-1,-1)
var zone_first := PackedInt32Array()
var zone_count := PackedInt32Array()
## Evento de cenário de cada área: onda em que acontece (-1 = nesta partida não) e quanto já avançou (0 a 1).
var event_wave: Array[int] = [-1, -1, -1, -1]
var event_k: Array[float] = [0.0, 0.0, 0.0, 0.0]
var event_on: Array[bool] = [false, false, false, false]
## Avisos no chão dos especiais dos chefes: [{x, z, t, delay, follow, shadow, drop}].
var hazards: Array[Dictionary] = []
## Quanto da área atual já foi vencido (0 a 1): o fundo fica mais agitado até o chefe.
var prog: float = 0.0
var motes: Array[Polygon2D] = []
var pass_run: float = 0.0
var flood: Polygon2D
var clouds: Polygon2D
var enemy_shots: Array = []
var despertar
var amizade := preload("res://scripts/amizade_especial.gd").new()
var especiais := preload("res://scripts/especiais.gd").new()
var traje_fx := preload("res://scripts/traje_fx.gd").new()
var itens_fx := preload("res://scripts/itens_fx.gd").new()
var contatos := preload("res://scripts/impacto_carga.gd").new()
var hits_timer: float = 0.0
var last_enemy: Actor = null
var last_enemy_t: float = 0.0
var respawn_t: float = 0.0
var play_time: float = 0.0
var banner: String = ""
var banner_t: float = 0.0
var banner_age: float = 0.0
var _banner_was: float = 0.0
var drip_t: float = 1.0
var orbit_t: float = 0.0
var talk: Array = []
var talk_i: int = 0
var talk_chars: float = 0.0
var talk_next: Callable
var talked: Array = []
## Os testes preenchem isto para jogar sem teclado: devolve o mesmo dicionário de _input_state.
var bot: Callable
## Cenas com regra própria, o que já foi cumprido e a tarefa mostrada na tela.
var trilho: CenaTrilho
var poco: CenaPoco
var espelho: CenaEspelho
var achados: CenaAchados
var trem: CenaTrem
var torre: CenaTorre
var coracao: CenaCoracao
var manha: CenaManha
## O que as armas da loja soltam: luas, morcegos, abóboras (ver Magias).
var magias: Magias
## Cano cor-de-rosa que acompanha a fase inteira, ao fundo ou preso na parede, com um calombo que corre por ele.
var pipes: Array[Sprite2D] = []
var lumps: Array[Sprite2D] = []
var pipe_glow: float = 0.0
var pipe_lit: float = -1.0
var scene_done: Dictionary = {}
var goal: Dictionary = {}
var tasks: Array[Dictionary] = []
var coins: Array[Dictionary] = []
var coin_count: int = 0
var coin_pop: float = 0.0
var stars: Array[Dictionary] = []
var star_count: int = 0
var lantern: Sprite2D
## Chão rolante e cavalos soltos da Dona Manivela.
var belt: float = 0.0
var conveyor: Node2D
var runners: Array[Dictionary] = []
var specials: int = 0
var segunda := preload("res://scripts/segunda_fase.gd").new()
var arena := preload("res://scripts/arena_chefes.gd").new()
var ember: Sprite2D
var high_stars:=Node2D.new()
var night: Sprite2D
var night_top: Polygon2D
var indoor: Array[CanvasItem] = []
## Parque lá embaixo, durante o voo de balão.
var below: Array[Sprite2D] = []
var indoor_mat: ShaderMaterial

var world: Node2D
var layers: Array[Dictionary] = []
var gears: Array[Sprite2D] = []
var horses: Array[Sprite2D] = []
var falls: Array[Sprite2D] = []
var front: Sprite2D
var yoyo_line: Line2D
var audio: GameAudio
var hud: Hud
var missoes := preload("res://scripts/missoes.gd").new()
var duo := preload("res://scripts/revezamento.gd").new()

var video:=preload("res://scripts/tela_video.gd").new()
var cinema := preload("res://scripts/sonhos.gd").new()

const Ensaio := preload("res://scripts/ensaio_v053.gd")

func _ready() -> void:
	get_tree().auto_accept_quit = false
	if OS.has_feature("mobile"):get_tree().quit_on_go_back=false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Ensaio.requested():
		Ensaio.isolate()
	else:
		Settings.load_all()
	# A passagem de mundo usa o perfil que já está na memória. Recarregar
	# do disco aqui trocaria uma sessão avulsa pelo progresso da campanha.
	if not Save.open_forest and not Ensaio.requested():
		Save.use(Settings.slot)
	star_count = Stage.campaign_stars()
	Sheets.warm_opening()
	Sheets.dressed=str(Save.data.get("outfit",""))
	var preparo:=preload("res://scripts/preparo.gd").new()
	add_child(preparo)
	_setup_input()
	Input.joy_connection_changed.connect(_on_joy)
	# No celular, a interface de toque filtra periféricos virtuais.
	using_pad = not OS.has_feature("mobile") and not Input.get_connected_joypads().is_empty()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	audio = GameAudio.new()
	add_child(audio)
	scale = Vector2(Sheets.PX, Sheets.PX)
	Terrain.clear()
	_build_scenery()
	# Finalizar a leitura antes da HUD evita redesenhar uma tela ainda incompleta.
	var folhas:=preparo.receber_isis()
	hud = Hud.new()
	hud.game = self
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	for gift in [[395.0,"escudo"],[975.0,"suco"],[1510.0,"escudo"],[2150.0,"suco"],[12880.0,"escudo"],[14380.0,"suco"]]:
		_add_prop(gift[0],10.0,gift[1])
	for p in Stage.PROPS:
		_add_prop(p[0], p[1], p[2])
	player = Player.new()
	player.setup(64.0, 24.0)
	player.landed.connect(_on_landed)
	player.attack_started.connect(_on_isis_attack)
	player.jumped.connect(func() -> void: audio.sfx("pulo", 0.018))
	player.double_jumped.connect(func() -> void:
		audio.sfx("pulo_duplo", 0.0)
		# Uma nuvenzinha de poeira e duas estrelas embaixo do pé, no ar.
		_strip("fx_dust", player.world_x, player.feet_y() - player.height - 2.0, player.z_index - 1, 14.0)
		_stars(player.world_x, player.feet_y() - player.height, player.z_index, 2))
	player.dodged.connect(_on_dodge)
	player.toy_fired.connect(_on_toy)
	player.weapon_broke.connect(func(kind: String) -> void:
		audio.sfx("quebra")
		_show_banner(str(Player.TOYS[kind]["name"]) + " ACABOU"))
	player.howled.connect(_on_flor_howl)
	player.special_burst.connect(_on_special_burst)
	player.casted.connect(func(what: String) -> void: magias.cast(what))
	player.pound_landed.connect(_on_pound)
	player.toy_changed.connect(func() -> void: audio.sfx("menu", 0.0))
	world.add_child(player)
	flor = Companion.new()
	flor.setup(34.0, 32.0)
	world.add_child(flor)
	var mundo_vivo = preload("res://scripts/mundo_vivo.gd").new()
	add_child(mundo_vivo)
	mundo_vivo.iniciar(self)
	add_child(preload("res://scripts/horizonte.gd").new(self))
	add_child(preload("res://scripts/entrada.gd").new(self))
	preload("res://scripts/parque_vivo.gd").install(self,world)
	dupla.install(self)
	amizade.install(self,layer)
	preload("res://scripts/afeto.gd").install(self, world, player, flor)
	var controls = preload("res://scripts/toque.gd").new(self)
	layer.add_child(controls)
	layer.add_child(preload("res://scripts/aventura.gd").new(self,controls))
	preload("res://scripts/carga_fx.gd").install(self,world,player)
	preload("res://scripts/combo_fx.gd").install(self,world,player)
	world.add_child(contatos)
	itens_fx.install(self,world,player)
	traje_fx.install(world,player)
	despertar = preload("res://scripts/despertar.gd").install(self,world,player)
	especiais.install(self,world)
	segunda.install(self)
	arena.install(self)
	preload("res://scripts/chefes_visuais.gd").new().install(self)
	layer.add_child(cinema)
	video.game=self
	layer.add_child(video)
	cinema.input_device.connect(func(is_pad: bool) -> void: using_pad = is_pad)
	wear_saved()
	folhas.clear()
	flor.moon_warn.connect(_on_moon_warn)
	flor.moon_howl.connect(_on_moon_howl)
	flor.moon_hit.connect(_on_moon_hit)
	yoyo_line = Line2D.new()
	yoyo_line.width = 1.0 / Sheets.PX
	yoyo_line.default_color = Color("fff3d1")
	yoyo_line.visible = false
	world.add_child(yoyo_line)
	_build_course()
	trilho = CenaTrilho.new(self)
	poco = CenaPoco.new(self)
	espelho = CenaEspelho.new(self)
	achados = CenaAchados.new(self)
	trem = CenaTrem.new(self)
	torre = CenaTorre.new(self)
	coracao = CenaCoracao.new(self)
	manha = CenaManha.new(self)
	magias = Magias.new(self)
	_build_pipe()
	audio.play_music("tema_menu")
	show_stage("menu")
	_update_camera(1.0)
	if Ensaio.requested():
		_attach_bench.call_deferred()
	elif Save.open_forest:
		Save.open_forest=false
		bosque.start(self,0)

func _attach_bench()->void:
	Ensaio.attach(self)

const Controls := preload("res://scripts/controles.gd")
const PAD_MOVES := Controls.PAD_MOVES

var using_pad: bool = false:
	set(value):
		var ui = get_meta("touch_ui") if has_meta("touch_ui") else null
		using_pad = ui.pad_active if is_instance_valid(ui) and ui.mobile else value

func _setup_input() -> void:
	Controls.register_actions()

func label(action: String) -> String:
	return Controls.label(action, using_pad)

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		using_pad = true
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.6 and (using_pad or not OS.has_feature("mobile")):
		using_pad = true
	elif event is InputEventKey and event.pressed:
		using_pad = false

func _on_joy(device: int, connected: bool) -> void:
	var ui = get_meta("touch_ui") if has_meta("touch_ui") else null
	if is_instance_valid(ui) and ui.mobile:
		ui.pad_changed(device,connected,Input.get_joy_name(device) if connected else "",connected and Input.is_joy_known(device))
		return
	if not connected and using_pad:
		cancel_strong()
	if connected:
		using_pad = true
		audio.sfx("pega", 0.0)
		_show_banner("CONTROLE CONECTADO" if Input.is_joy_known(device) else "CONTROLE NOVO: CONFIGURE OS BOTÕES NA PAUSA")
	elif Input.get_connected_joypads().is_empty():
		_show_banner("CONTROLE DESCONECTADO")
		if using_pad and mode == Mode.PLAY:
			# Sem controle no meio da luta: o jogo espera.
			get_tree().paused = true
		using_pad = false

# --- cenário -----------------------------------------------------------

var _pixel_art := ShaderMaterial.new()

func _picture(file: String, parent: Node, px: Vector2 = Vector2.ZERO) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/stage/%s.png" % file)
	if not _pixel_art.shader:
		_pixel_art.shader = preload("res://scripts/grade_pixel.gdshader")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.material = _pixel_art
	s.centered = false
	s.scale = Vector2(Sheets.ART, Sheets.ART)
	s.position = px * Sheets.ART
	preload("res://scripts/oficina.gd").mount(s,file)
	parent.add_child(s)
	return s

## Camada que anda mais devagar que a câmera: quanto menor o fator, mais longe parece.
func _layer(factor: float, z: int) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	add_child(n)
	layers.append({"node": n, "k": factor})
	return n

func _build_scenery() -> void:
	# As ondas não mudam durante a partida.
	zone_first.resize(event_wave.size())
	zone_first.fill(-1)
	zone_count.resize(event_wave.size())
	zone_count.fill(0)
	for w in Stage.WAVES.size():
		var theme := Stage.zone_of(float(Stage.WAVES[w]["cam"]))
		if zone_first[theme] < 0:
			zone_first[theme] = w
		zone_count[theme] += 1
	# Céu aberto por trás de tudo; o fundo das áreas fechadas se dissolve por cima dele aos poucos.
	night_top = Polygon2D.new()
	night_top.polygon = PackedVector2Array([Vector2(0, 0), Vector2(VIEW_W, 0), Vector2(VIEW_W, 180), Vector2(0, 180)])
	night_top.z_index = -61
	add_child(night_top)
	night = _picture("noite", self)
	var sky_material:=ShaderMaterial.new()
	sky_material.shader=preload("res://scripts/ceu_parque.gdshader")
	night.material=sky_material
	night.z_index = -60
	night.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	night.region_enabled = true
	# Tom da borda de noite.png (4, 1). Não copiar o céu da GPU para ler um pixel.
	night_top.color = Color("070323")
	high_stars.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	night.add_child(high_stars)
	high_stars.draw.connect(_draw_high_stars)
	indoor_mat = ShaderMaterial.new()
	indoor_mat.shader = preload("res://scripts/dissolve.gdshader")
	ember = _picture("brasa", self)
	ember.z_index = -50
	indoor.append(ember)
	far = _layer(0.25, -40)
	for t in 5:
		var s := _picture("fundo_v002" if t == 0 else "fundo", far, Vector2(t * 1350.0, 0))
		extend_roof(s, 16)
		s.flip_h = t % 2 == 1      # espelhado, a emenda some
		s.get_node("Cornija").flip_h = s.flip_h
		indoor.append(s)
	# Engrenagens girando devagar atrás da mureta.
	var back := _layer(0.5, -30)
	var spec := [["eng_a", 174, 26], ["eng_c", 90, 96], ["eng_b", 126, 40], ["eng_c", 90, 30], ["eng_a", 174, 54], ["eng_b", 126, 84]]
	var x := 40.0
	var i := 0
	while x < (Stage.WIDTH * 0.5 + VIEW_W) * Sheets.PX:
		var g: Array = spec[i % spec.size()]
		var s := _picture(g[0], back, Vector2(x, g[2]))
		s.hframes = 8
		s.set_meta("fps", 5.0 if g[1] > 150 else (-8.0 if g[1] > 100 else 11.0))
		gears.append(s)
		indoor.append(s)
		x += g[1] + 60.0 + (i % 3) * 34.0
		i += 1
	# Cavalos do carrossel passando pendurados num trilho.
	gear_layer = back
	for g in gears:
		gear_home.append(g.position)
		gear_locations.append(g.position.x)
		# Cada peça pode crescer a 150% e se deslocar até 46 pixels na festa.
		gear_margin=maxf(gear_margin,(g.texture.get_width()/float(g.hframes)*1.5+48.0)*Sheets.ART)
		g.set_meta("to", Vector2(randf_range(-46.0, 46.0), randf_range(-34.0, 30.0)))
		g.set_meta("size", randf_range(0.6, 1.5))
	# Calda que sobe e nuvens de algodão-doce: ficam presas à tela, entre o fundo e as engrenagens.
	flood = Polygon2D.new()
	flood.z_index = -35
	flood.color = Color(0.45, 0.95, 0.72, 0.8)
	add_child(flood)
	clouds = Polygon2D.new()
	clouds.z_index = -35
	clouds.color = Color(1.0, 0.72, 0.88, 0.85)
	add_child(clouds)
	var mid := _layer(0.75, -20)
	mid_layer = mid
	for name in PASSERS:
		passer_tex.append(load("res://assets/stage/%s.png" % name))
	for k in 18:
		var s := _picture("cavalos", mid)
		s.hframes = 4
		s.frame = k % 4
		horses.append(s)
		indoor.append(s)
		passer_x.append(0.0)
	world = Node2D.new()
	add_child(world)
	for t in Stage.TILES:
		if Stage.wall_name(t) == "":
			continue                      # trecho do trem: o cenário corre (ver CenaTrem)
		var s := _picture(Stage.wall_name(t) + ("_v002" if t in [2,3] else ""), world, Vector2(t * 825.0, 0))
		# A parede da torre é mais alta que a tela: o chão dela é que fica alinhado.
		s.position.y = 180.0 - s.texture.get_height() * Sheets.ART
		s.z_index = -10
		if t in [2,3]:
			extend_roof(s,25)
		elif Stage.wall_name(t).begins_with("parede_e"):
			var cornice:=extend_roof(s, 34)
			cornice.texture=preload("res://assets/stage/tunel0.png")
			cornice.modulate=Color(0.88,0.64,0.94)
	for fall_x in FALLS:
		var s := _picture("queda", world, Vector2(fall_x * Sheets.PX - 13.0, 94.0))
		s.region_enabled = true
		s.z_index = -9
		falls.append(s)
	# Partículas do ambiente, só na parte de cima da tela: aumentam conforme a área avança.
	for mi in 18:
		var m := Polygon2D.new()
		var r := 1.5 + (mi % 3)
		m.polygon = PackedVector2Array([Vector2(-r, 0), Vector2(0, -r), Vector2(r, 0), Vector2(0, r)])
		m.z_index = -7
		add_child(m)
		motes.append(m)
	front = _picture("frente", self)
	front.z_index = 900
	front.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	front.region_enabled = true
	indoor.append(front)
	for c in indoor + [flood, clouds]:
		c.material = indoor_mat
	# Tendas e brinquedos do parque vistos do balão.
	for bi in 6:
		var tent := _picture(["parede_t1", "parede_t2", "parede_t3"][bi % 3], self)
		tent.region_enabled = true
		tent.region_rect = Rect2(0, 0, 825, 168)
		tent.scale *= 0.7
		tent.z_index = -45
		tent.modulate = Color(0.62, 0.62, 0.95)
		tent.visible = false
		below.append(tent)

# Entrada dos bastidores. O dissolve termina em 20 ticks, inclusive com a câmera parada.
# No checkpoint a arena já está fechada. A saída e as outras áreas mantêm a curva original.
var backstage_mix := 0.0
var sky_mix := 0.0
var last_sky_x := 0.0
func _tick_scenery(delta: float) -> void:
	clock += delta
	pass_run += delta * 30.0 * prog       # o trilho acelera perto do chefe
	for k in horses.size():
		# A fila anda sem parar e cada cavalo sobe e desce no seu tempo.
		# A fila dá a volta em torno da câmera, para ter cavalo em qualquer ponto da fase.
		var base := cam_x * 0.75 * Sheets.PX
		var px := fposmod(k * 150.0 - clock * 22.0 - pass_run - base, 18.0 * 150.0) + base - 90.0
		# Quando dá a volta, fora da tela, troca para o objeto da área atual.
		if absf(px - passer_x[k]) > 600.0:
			horses[k].texture = passer_tex[zone]
		passer_x[k] = px
		horses[k].position = Vector2(roundf(px), roundf(78.0 + sin(clock * 1.6 + k * 1.9) * 7.0)) * Sheets.ART
	# O fundo distante muda de cor aos poucos conforme a área; ao entrar num lugar, aparece o nome.
	var tint := Color(1, 1, 1)
	for z: Array in Stage.ZONES:
		var k := smoothstep(0.0, 1.0, clampf((cam_x + VIEW_W * 0.5 - float(z[0]) + 450.0) / 900.0, 0.0, 1.0))
		tint = tint.lerp(z[2], k)
	far.modulate = tint
	gear_layer.modulate = tint
	var here := Stage.place_of(cam_x)
	if here != place:
		place = here
		zone = Stage.ZONES[place][3]
		if mode == Mode.PLAY:
			_show_banner(Stage.ZONES[place][1])
	# Céu aberto e lugar fechado trocam em trama, de um lado da tela para o outro.
	var l: float
	var rr: float
	if cam_x < 1080.0:
		if cam_x >= 940.0:
			backstage_mix = 1.0
		elif cam_x >= 780.0:
			backstage_mix = move_toward(backstage_mix,1.0,delta*3.0)
		else:
			backstage_mix = 0.0
		l = smoothstep(0.20,1.0,backstage_mix)
		rr = smoothstep(0.0,0.80,backstage_mix)
	else:
		# O centro da tela cruza cada portal. A transição tem fim, mesmo em repouso.
		var target := 1.0 if Stage.open_sky(cam_x+VIEW_W*0.5) <= 0.5 else 0.0
		sky_mix = target if absf(cam_x-last_sky_x)>VIEW_W else move_toward(sky_mix,target,delta*3.0)
		l = smoothstep(0.20,1.0,sky_mix)
		rr = smoothstep(0.0,0.80,sky_mix)
	if cam_x < 1080.0:
		sky_mix = backstage_mix
	last_sky_x = cam_x
	var portal := Vector2(l,rr)
	if last_portal != portal:
		last_portal=portal
		indoor_mat.set_shader_parameter("left_k", l)
		indoor_mat.set_shader_parameter("right_k", rr)
		for n: CanvasItem in indoor:
			n.visible = l + rr > 0.0
		night.visible = l + rr < 2.0
	var aloft := poco != null and cam_y > 6.0 and cam_x > Stage.SHAFT_CAM + 100.0
	for i in below.size():
		below[i].visible = aloft
		if aloft:
			var bx := fposmod(i * 385.0 - cam_x * 0.45 - clock * 14.0, 6.0 * 385.0) - 385.0
			below[i].position = Sheets.snap(Vector2(bx, 92.0 + cam_y * 0.05))
	# Avanço dentro da área: conta as ondas vencidas dela.
	var first := zone_first[zone]
	var count := zone_count[zone]
	var want_prog := clampf(float(wave - first + (0.5 if locked else 0.0)) / maxf(count, 1.0), 0.0, 1.0) if first >= 0 else 0.0
	prog = move_toward(prog, want_prog, delta * 0.12)
	# Faíscas, bolhas, brilhos ou flocos, conforme a área; devagar e sem piscar.
	var mc: Color = [Color(1.0, 0.75, 0.35), Color(0.6, 1.0, 0.82), Color(0.78, 0.9, 1.0), Color(1.0, 0.72, 0.9)][zone]
	var shown := int(5.0 + 13.0 * prog)
	for i in motes.size():
		var m := motes[i]
		m.visible = i < shown and mode != Mode.TITLE
		if not m.visible:
			continue
		var up := -1.0 if zone < 2 else 1.0
		var sp := (9.0 + (i % 5) * 4.0) * (1.0 + prog)
		var mx := fposmod(i * 97.0 - cam_x * 0.9 * Sheets.PX + sin(clock * 0.7 + i) * 10.0, 500.0) - 10.0
		var my := fposmod(i * 53.0 + up * clock * sp, 150.0)
		m.position = Vector2(roundf(mx), roundf(my))
		m.color = Color(mc, 0.5 * sin(my / 150.0 * PI))
	_tick_events(delta)
	_tick_pipe(delta)
	for s in falls:
		s.region_rect = Rect2((int(clock * 9.0) % 4) * 40, 0, 40, 88)
	# Pingos de calda caindo do teto, de vez em quando.
	drip_t -= delta
	if drip_t <= 0.0 and mode != Mode.TITLE and Stage.open_sky(cam_x + VIEW_W * 0.5) < 0.4:
		drip_t = randf_range(0.5, 1.4)
		_add_fx("fx_calda", cam_x + randf_range(10.0, VIEW_W - 10.0), 22.0 - cam_y, -8, {"fps": 6.0, "life": 0.9, "vy": 40.0, "g": 260.0})

func _build_pipe() -> void:
	var back := _layer(0.5, -31)
	for k in 2:
		var s := _picture("cano", back if k == 0 else world, Vector2(0.0, 92.0) if k == 0 else Vector2(CenaEspelho.X * Sheets.PX, 4.0))
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, (Stage.WIDTH * 0.5 + VIEW_W) * Sheets.PX if k == 0 else (CenaEspelho.HALL_END - CenaEspelho.X) * Sheets.PX, 24)
		s.z_index = 0 if k == 0 else -8
		pipes.append(s)
		for i in 3:
			var l := _picture("calombo", s.get_parent())
			l.z_index = s.z_index
			lumps.append(l)

## O calombo anda sempre na direção da fábrica; quando os canos respondem à caixinha, eles brilham um pouco.
func _tick_pipe(delta: float) -> void:
	pipe_glow = move_toward(pipe_glow, 0.0, delta * 0.8)
	if pipes.is_empty():
		return
	pipes[0].visible = cam_y < 6.0
	for i in lumps.size():
		var wall := i >= 3
		var from := cam_x if wall else cam_x * 0.5
		var x := from + fposmod(clock * 62.0 + (i % 3) * 170.0 - from, 510.0) - 60.0
		var l := lumps[i]
		l.visible = pipes[1 if wall else 0].visible and (not wall or (x > CenaEspelho.X and x < CenaEspelho.HALL_END - 26.0))
		l.position = Sheets.snap(Vector2(x, (4.0 if wall else 92.0) * Sheets.ART - 2.0))
	if pipe_glow == pipe_lit:
		return
	pipe_lit = pipe_glow
	var lit := Color.WHITE.lerp(Color(1.35, 1.2, 1.3), smoothstep(0.0, 1.0, pipe_glow))
	for n in pipes:
		n.modulate = lit
	for n in lumps:
		n.modulate = lit

# --- chefes ------------------------------------------------------------

func boss() -> Enemy:
	for e in enemies:
		if e.info.get("boss", false) and not e.dead and not e.fake:
			return e
	return null

## Fase nova do chefe: uma onda de choque sem clarão, reforços na segunda fase e a arena muda na terceira.
func _on_phase_up(e: Enemy) -> void:
	if arena.chief==e:
		arena.reset()
	audio.sfx("uivo", 0.0)
	audio.boss_phase(e.phase)
	shake = maxf(shake, 2.0)
	_strip("fx_howl", e.world_x, e.feet_y() - e.height - 14.0, e.z_index + 3, 13.0)
	var z := Stage.BOSSES.find(e.kind)
	if e.kind == "coracao":
		coracao.on_phase()
		return
	if e.kind == "reflexo" and espelho.here():
		espelho.on_phase(e.phase)
	if e.phase == 1 and z == 2:
		return                       # em vez de ajudantes, a Madame chama as próprias cópias
	if e.phase == 1:
		for i in 2:
			var m := _add_enemy(["rodinha", "gelado", "pirulito", "morcegoma"][z], cam_x + (-18.0 if i == 0 else VIEW_W + 18.0), 14.0 + i * 30.0)
			m.height = float(m.info.get("hover", 0.0))
	elif z >= 0:
		event_on[z] = true

## Especial do chefe: a sombra antecipa o objeto em queda. Cada chefe tem um desenho.
func _on_boss_special(e: Enemy) -> void:
	if e.phase==1:
		segunda.start(e)
		return
	var px := player.world_x
	var pz := player.world_z
	var lo := cam_x + 20.0
	var hi := cam_x + VIEW_W - 20.0
	specials += 1
	match e.kind:
		"manivela" when specials % 2 == 0:
			_stampede()
		"manivela":
			# Roda de engrenagens em volta da Isis: quem fica no meio escapa; depois ela fecha no centro.
			for i in 6:
				var a := i * TAU / 6.0
				_add_hazard("eng_c", clampf(px + cos(a) * 44.0, lo, hi), pz + sin(a) * 20.0, 1.2, 0.0)
			_add_hazard("eng_c", px, pz, 2.1, 1.5)
		"canudo" when poco.at_top:
			poco.tide()
		"canudo":
			# Maré de calda: uma fileira que varre a arena de um lado ao outro, com um vão para passar.
			var gap := randi_range(1, 5)
			for i in 7:
				if i != gap:
					_add_hazard("calda", lerpf(lo, hi, i / 6.0), pz, 1.1 + i * 0.16, 0.0)
		"reflexo":
			# Cacos de espelho que perseguem a Isis: é preciso continuar andando.
			for i in 5:
				_add_hazard("passa2", px, pz, 1.1 + i * 0.5, 0.6 + i * 0.5)
		_:
			# Tempestade de algodão-doce: tufos caem espalhados pela arena.
			for i in 8:
				_add_hazard("algodao", randf_range(lo, hi), randf_range(Actor.Z_MIN + 4.0, Actor.Z_MAX - 4.0), 1.1 + i * 0.22, 0.0)
			_add_hazard("algodao", px, pz, 1.4, 0.7)

## A janela extra do Leve começa depois de travar o alvo.
func _warning_time(base:float) -> float:
	return base + (0.30 if Settings.relaxed else 0.0)

## follow: até esse tempo o aviso acompanha a Isis; depois fica parado.
func _add_hazard(what: String, x: float, z: float, delay: float, follow: float) -> void:
	var sh:=preload("res://scripts/mira_chefe.gd").new()
	sh.scale=Vector2.ONE*Sheets.ART
	world.add_child(sh)
	var d := Sprite2D.new()
	match what:
		"eng_c":
			d.texture = load("res://assets/stage/eng_c.png")
			d.hframes = 8
			d.scale = Vector2(0.6, 0.6) * Sheets.ART
			d.modulate = Color(1.5, 1.25, 0.7)
		"passa2":
			d.texture = load("res://assets/stage/passa2.png")
			d.hframes = 4
			d.frame = randi() % 4
			d.scale = Vector2(0.5, 0.5) * Sheets.ART
		"calda":
			d.texture = Sheets.texture("fx_drop")
			d.hframes = 3
			d.modulate = Color(0.6, 1.0, 0.8)
			d.scale = Vector2(5.0, 5.0) * Sheets.ART
		_:
			d.texture = Sheets.texture("fx_boom")
			d.hframes = int(Sheets.meta("fx_boom")["cols"])
			d.modulate = Color(1.0, 0.75, 0.9)
			d.scale = Vector2(0.9, 0.9) * Sheets.ART
	world.add_child(d)
	hazards.append({"tipo":what,"g": player.ground if not player.gone else Terrain.base, "x": x, "z": clampf(z, Actor.Z_MIN, Actor.Z_MAX), "t": 0.0, "delay": _warning_time(delay), "follow": follow, "shadow": sh, "drop": d})

func _tick_hazards(delta: float) -> void:
	for h in hazards.duplicate():
		h["t"] += delta
		if h["t"] < h["follow"]:
			h["x"] = move_toward(h["x"], player.world_x, 170.0 * delta)
			h["z"] = move_toward(h["z"], player.world_z, 90.0 * delta)
		var k := clampf(float(h["t"]) / float(h["delay"]), 0.0, 1.0)
		var cotton:bool=h.get("tipo","")=="algodao"
		var surface:Variant=null
		if cotton:
			surface=Terrain.under(h.x,h.z,INF)
			h.g=surface.top if surface!=null else Terrain.base
		var y := _ground_y(h["z"], h["g"])
		var sh = h["shadow"]
		var d: Sprite2D = h["drop"]
		# A sombra ganha definição no chão; o objeto só aparece caindo no último meio segundo.
		sh.position = Sheets.snap(Vector2(h["x"], y))
		sh.progress = k
		sh.queue_redraw()
		# A sombra fica sob os atores, inclusive quando a Isis está no alvo.
		sh.z_index = mini(player.z_index,_order(h["z"]))-1
		sh.visible = h.delay-h.t <= 1.35
		var fall := clampf((float(h["delay"]) - float(h["t"])) / 0.5, 0.0, 1.0)
		d.visible = fall < 1.0
		d.position = Sheets.snap(Vector2(h["x"], y - 10.0 - fall * 190.0))
		d.z_index = _order(h["z"]) + 1
		if h["t"] >= h["delay"]:
			audio.sfx("pouso")
			_strip("fx_dust", h["x"], y - 3.0, _order(h["z"]) + 1, 12.0)
			var near: bool = absf(player.world_x - float(h["x"])) < 17.0 and absf(player.world_z - float(h["z"])) < 11.0 and absf(_rise(player, h) + 5.0) < 35.0
			if cotton and absf(player.ground-float(h.g))>Terrain.STEP:
				near=false
			if near and player.can_be_hit() and mode == Mode.PLAY:
				_hurt_player(float(h["x"]) - player.facing, {"dmg": 2, "knock": 120.0, "lift": 130.0, "sound": "marreta", "heavy": true})
			sh.queue_free()
			d.queue_free()
			hazards.erase(h)

# --- eventos de cenário ------------------------------------------------

## Sorteia, a cada partida, em quais áreas o fundo se transforma e em que onda isso acontece.
func _roll_events() -> void:
	for z in event_wave.size():
		var first := -1
		var last := -1
		for w in Stage.WAVES.size():
			if Stage.zone_of(float(Stage.WAVES[w]["cam"])) == z:
				if first < 0:
					first = w
				last = w
		event_wave[z] = randi_range(first + 1, last) if randf() < 0.7 and last > first else -1
		event_on[z] = false
		event_k[z] = 0.0

## Chamado quando uma onda começa: se for a sorteada, o capanga da área mexe no cenário.
func _check_event() -> void:
	for z in event_wave.size():
		if event_wave[z] == wave and not event_on[z]:
			event_on[z] = true
			audio.sfx(["desmonta", "derrete", "vento_forte", "vento_forte"][z], 0.0)

## Sincronizar depois da câmera evita um quadro atrasado ao saltar de parada.
func _visible_gears() -> void:
	if last_portal==Vector2.ZERO:
		return
	var left := -gear_layer.position.x
	var start := gear_locations.bsearch(left+view_left-gear_margin)
	var stop := gear_locations.bsearch(left+view_right+gear_margin,false)
	# 1) Dona Manivela: as engrenagens mudam de lugar e de tamanho, e passam a girar mais rápido.
	var k := smoothstep(0.0, 1.0, event_k[0])
	for i in range(start,stop):
		var g := gears[i]
		g.position = gear_home[i] + (g.get_meta("to") as Vector2) * k * Sheets.ART
		var sc := lerpf(1.0, float(g.get_meta("size")), k) * Sheets.ART
		g.scale = Vector2(sc, sc)
		g.frame = posmod(int(clock * float(g.get_meta("fps")) * (1.0 + k)), 8)

func _tick_events(delta: float) -> void:
	# Tudo acontece devagar, em uns quatro segundos, sem clarão.
	for z in event_k.size():
		var want := 1.0 if event_on[z] and (z == 0 or z == zone) else 0.0
		# Antes do evento, o fundo já vai mudando um pouco a cada onda vencida.
		if z == zone and z != 2:
			want = maxf(want, prog * 0.3)
		event_k[z] = move_toward(event_k[z], want, delta / 4.0)
	# 2) Capitão Canudo: a calda de menta sobe no fundo, com ondas.
	_wavy(flood, 270.0 - 150.0 * smoothstep(0.0, 1.0, event_k[1]), 270.0, 5.0, 1.6, false)
	# 3) Madame Reflexo: o fundo vira de cabeça para baixo, como num espelho.
	var flip := 1.0 - 2.0 * smoothstep(0.0, 1.0, event_k[2])
	for n: Node2D in [far, gear_layer, mid_layer]:
		n.scale.y = flip
		n.position.y = (1.0 - flip) * 0.5 * 150.0 * Sheets.ART
	# 4) Barão Algodão: nuvens de algodão-doce crescem no alto do fundo.
	_wavy(clouds, 0.0, 96.0 * smoothstep(0.0, 1.0, event_k[3]), 16.0, 0.5, true)

## Faixa com a borda ondulada, em pixels de arte. bumpy troca a onda por gomos de nuvem.
func _wavy(poly: Polygon2D, top: float, bottom: float, amp: float, rate: float, bumpy: bool) -> void:
	poly.visible = absf(bottom - top) > 1.0
	if not poly.visible:
		return
	var pts := PackedVector2Array()
	for i in range(-3,28):
		var x := i * 20.0
		var w := sin(x * 0.05 + clock * rate)
		if bumpy:
			pts.append(Vector2(x, bottom - amp + absf(sin(x * 0.045 + clock * rate * 0.4)) * amp) * Sheets.ART)
		else:
			pts.append(Vector2(x, top + w * amp) * Sheets.ART)
	if bumpy:
		pts.append(Vector2(540.0, top-32.0) * Sheets.ART)
		pts.append(Vector2(-60.0, top-32.0) * Sheets.ART)
	else:
		pts.append(Vector2(540.0, bottom) * Sheets.ART)
		pts.append(Vector2(-60.0, bottom) * Sheets.ART)
	poly.polygon = pts

# --- laço principal ----------------------------------------------------

# Impactos suspendem a física por alguns quadros. Guarde a borda do botão
# até o próximo tick jogável. Nunca transporte uma soltura entre cenas.
var _strong_down := false
var _strong_up := false
var _strong_cancel := false

func cancel_strong() -> void:
	_strong_down = false
	_strong_up = false
	_strong_cancel = true
	if is_instance_valid(player):
		player.cancel_charge()
		if player.buf == "strong":
			player.buf = ""

func _input_state() -> Dictionary:
	if bot.is_valid():
		return bot.call()
	var cancelled := _strong_cancel
	_strong_cancel = false
	var down := Input.is_action_just_pressed("strong") and not cancelled
	# Um evento no início do passo de física pode baixar o nível um quadro
	# antes da borda de soltura registrada pelo InputMap.
	var held := Input.is_action_pressed("strong")
	var up := (Input.is_action_just_released("strong") or (player.charging and not held)) and not cancelled
	return {
		"dir": Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_down", "move_up")).limit_length(1.0),
		"run": Input.is_action_pressed("run"),
		"jump": Input.is_action_just_pressed("jump"),
		"dodge": Input.is_action_just_pressed("dodge"),
		"jump_held": Input.is_action_pressed("jump"),
		"attack": Input.is_action_just_pressed("attack"),
		"strong": down or _strong_down,
		"strong_held": held and not cancelled,
		"strong_released": up or _strong_up,
		"strong_cancel": cancelled,
		"toy": Input.is_action_just_pressed("toy"),
		"special": Input.is_action_just_pressed("special"),
		"toy_prev": Input.is_action_just_pressed("toy_prev"),
		"toy_next": Input.is_action_just_pressed("toy_next"),
	}

func _physics_process(delta: float) -> void:
	# Uma janela minimizada pode continuar recebendo física sem apresentar
	# quadros. Trocar de aplicativo com a janela visível não aciona a pausa.
	if _desktop_window and mode==Mode.PLAY and not get_tree().paused and get_window().mode==Window.MODE_MINIMIZED:
		cancel_strong()
		_pause_gameplay()
	if _focus_paused and not get_tree().paused:
		audio.process_mode=Node.PROCESS_MODE_ALWAYS
		_focus_paused=false
	if cinema.visible:
		_reset_costume()
		var prev_cell := cinema.cell
		cinema.tick(delta)
		if not cinema.visible and cinema.skip:
			audio.speakers["dupla"].stream_paused=false
			audio.speakers["dupla"].stop()
			audio.next_reply_ms=0
		elif cinema.visible:
			audio.speakers["dupla"].stream_paused=cinema.film_paused
		if cinema.visible and prev_cell < cinema.REPLY and cinema.cell >= cinema.REPLY:
			var reply: Array = cinema.FALAS[cinema.shot][1]
			audio.react(reply[0],str(reply[1]).to_upper())
		return
	banner_age = 0.0 if banner_t > _banner_was else banner_age + delta
	banner_t = maxf(banner_t - delta, 0.0)
	_banner_was = banner_t
	if get_tree().paused:
		cancel_strong()
		hud.queue_redraw()
		return
	mode_t += delta
	var pad := _input_state()
	if bosque.active and bosque.ending:
		bosque.goodbye(delta,pad)
		hud.queue_redraw()
		return
	var confirm: bool = pad.get("attack", false) or pad.get("jump", false)
	match mode:
		Mode.TITLE:
			if mode_t>=0.1:
				cinema.warm(0)
			# O menu processa a entrada enquanto a dupla fica em repouso.
			if hud.telas.screen == "armas":
				_tick_shop(delta)
			else:
				_idle_all(delta)
			if bot.is_valid() and confirm:
				start_game()
		Mode.TALK:
			_tick_talk(delta, confirm)
			_idle_all(delta)
		Mode.PLAY:
			hud.gear.tick(hud,delta)
			audio.landscape(self,delta)
			play_time += delta
			_tick_play(delta, pad)
			if mode == Mode.PLAY:
				if not bosque.active:_tick_save(delta)
				duo.tick(self,delta)
				if not bosque.active:missoes.audit(self,delta)
		Mode.CLEAR:
			_idle_all(delta)
			if confirm and mode_t > 1.2 and mode_t < Hud.REVEAL:
				mode_t = Hud.REVEAL                 # um toque pula a janela, o próximo entra no Bosque
			elif confirm and mode_t > Hud.REVEAL + 1.2:
				Save.open_forest=true
				get_tree().reload_current_scene.call_deferred()
				return
		Mode.OVER:
			if confirm and mode_t > 1.2:
				_continue_here()
	if bosque.active:
		bosque.camera(delta)
		bosque.update_nodes()
		_tick_fx(delta)
		_tick_cured(delta)
		hud.queue_redraw()
		return
	_tick_scenery(delta)
	_tick_fx(delta)
	_tick_cured(delta)
	_update_camera(delta)
	hud.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not bosque.ending and event.is_action_pressed("pause") and mode in [Mode.PLAY, Mode.TITLE] and not get_tree().paused and hud.telas.screen == "":
		get_tree().paused = true
		hud.open_menu()
		get_viewport().set_input_as_handled()

func _reset_costume() -> void:
	amizade.cancel()
	traje_fx.reset()
	especiais.reset()
	if despertar != null:
		despertar.reset()

func _set_mode(m: Mode) -> void:
	if m in [Mode.TITLE,Mode.CLEAR,Mode.OVER] and player!=null:
		duo.restore(self)
	arena.reset()
	segunda.reset()
	_reset_costume()
	dupla.cancel()
	if mode == Mode.PLAY:
		cancel_strong()
	mode = m
	mode_t = 0.0

func _start_talk(lines: Array, then: Callable) -> void:
	talk = lines
	talk_i = 0
	talk_chars = 0.0
	talk_next = then
	_set_mode(Mode.TALK)

func _tick_talk(delta: float, confirm: bool) -> void:
	var size: int = str(talk[talk_i][2]).length()
	var before := int(talk_chars)
	var speaker := str(talk[talk_i][1])
	if talk_chars == 0.0 and delta > 0.0:
		audio.react(speaker,str(talk[talk_i][2]))
	talk_chars = minf(talk_chars + delta * 38.0, size)
	if speaker not in ["ISIS","MARIA FLOR"] and int(talk_chars) > before and int(talk_chars) % 2 == 0:
		audio.sfx("fala", 0.2)
	if confirm:
		if talk_chars < size:
			talk_chars = size
		else:
			talk_i += 1
			talk_chars = 0.0
			if talk_i >= talk.size():
				talk_next.call()

func _film(id: int) -> void:
	dupla.cancel()
	if (cinema.seen & (1 << id)) == 0:
		cancel_strong()
		get_meta("touch_ui")._clear()
		cinema.shortcut = "" if hud.touch_hints() else label("attack")
		cinema.use_pad = using_pad
		cinema.show_once(id)
		if cinema.visible:
			var first: Array = cinema.FALAS[id][0]
			audio.react(first[0],str(first[1]).to_upper())

func start_game() -> void:
	if mode == Mode.TITLE:
		show_stage("jogo")
		_roll_events()
		_start_talk(Stage.INTRO, _begin_play)
		_film(0)

## Veste as duas com a roupa escolhida no menu.
func dress() -> void:
	Outfit.apply(player)
	Outfit.apply(flor)

## Roupa e arma do jogo salvo.
func wear_saved() -> void:
	player.wear_outfit(Save.data["outfit"])
	player.equip(Save.data["weapon"])
	dress()

## Nas telas da loja elas vêm para a frente, em tamanho grande: "roupas", "armas", "menu" ou "jogo".
func show_stage(what: String) -> void:
	duo.restore(self)
	for s in shots:
		s["node"].queue_free()
	shots.clear()
	# No menu elas ficam uma de cada lado dos botões; "jogo" é o lugar de começar a fase.
	# Asas à esquerda, chapéu no topo e pés acima do botão de compra.
	# Limites medidos nas 16 poses de repouso de cada traje.
	var costume: bool = Save.data["outfit"] != ""
	player.grow = {"roupas": 1.88, "armas": 1.6, "menu": 1.2 if costume else 1.5}.get(what, 1.0)
	flor.grow = {"roupas": 1.7, "menu": 1.6}.get(what, 1.0)
	flor.visible = what != "armas"
	player.world_x = {"roupas": 59.0, "armas": 54.0, "menu": 38.0 if costume else 32.0}.get(what, 64.0)
	player.world_z = {"roupas": 36.0, "armas": 20.0, "menu": 34.0}.get(what, 24.0)
	player.height = 0.0
	player.vy = 0.0
	player.vel = Vector2.ZERO
	player.facing = 1
	player.set_state(Actor.State.IDLE, "idle")
	flor.world_x = {"roupas": 117.0, "menu": 288.0}.get(what, 34.0)
	flor.world_z = {"roupas": 33.0, "menu": 34.0}.get(what, 32.0)
	flor.facing = -1 if what in ["roupas", "menu"] else 1
	if what != "armas":
		player.wear_outfit(Save.data["outfit"])
	player.equip(Save.data["weapon"])
	player.sync_view()
	flor.sync_view()

## Na loja de armas a Isis mostra os combos de verdade, com os efeitos.
func _tick_shop(delta: float) -> void:
	player.tick(delta, hud.telas.demo_pad(delta))
	# Volta para o lugar dela quando o golpe acaba.
	if player.state != Actor.State.ATTACK:
		player.world_x = lerpf(player.world_x, 54.0, minf(1.0, delta * 8.0))
	player.world_x = clampf(player.world_x, 30.0, 96.0)
	player.world_z = lerpf(player.world_z, 20.0, minf(1.0, delta * 8.0))
	player.facing = 1 if player.state != Actor.State.ATTACK else player.facing
	_tick_shots(delta)
	player.sync_view()

# --- progresso ---------------------------------------------------------------

## Ponto de salvamento mais longe desta partida; -1 antes de começar.
var point: int = -1
var save_t: float = 0.0
## Moedas de prêmio por terminar a fase.
var prize: int = 0

var visiting:bool:
	get:return Save.visiting()

func stage_open(i:int)->bool:
	if i<0 or i>=15:return false
	if i<10:return i<int(Save.data.places)
	if i==10:
		return int(Save.data.clears)>0 or int(Save.data.bosque.aberto)>1 or not Save.data.forest_run.is_empty()
	return i-10<int(Save.data.bosque.aberto)

func stage_done(i:int)->bool:
	if i<0 or i>=15:return false
	if i==9:return int(Save.data.clears)>0
	if i==14:return int(Save.data.bosque.vitorias)>0
	return stage_open(i+1)

func campaign_complete()->bool:
	return Save.data.run.is_empty() and Save.data.forest_run.is_empty() and stage_done(9) and stage_done(14)

func resume_stage()->int:
	if not Save.data.run.is_empty():return int(Save.data.run.at)
	if campaign_complete():return 0
	if stage_done(9) or not Save.data.forest_run.is_empty() or int(Save.data.bosque.at)>0:
		return 10+int(Save.data.bosque.at)
	return 0

func continue_campaign()->void:
	if mode!=Mode.TITLE or visiting:return
	var i:=resume_stage()
	hud.telas.screen=""
	if i>=10:bosque.start(self,i-10)
	elif Save.data.run.is_empty():start_game()
	else:start_from(i,true)

func visit_stage(i:int)->void:
	if mode!=Mode.TITLE or visiting or i<0 or i>=15:return
	Save.begin_visit()
	hud.telas.screen=""
	if i>=10:bosque.start(self,i-10)
	elif i==0:start_game()
	else:start_from(i,false)

func _store_forest_gear()->void:
	var bag:Array=[]
	for b in player.bag:
		bag.append({"kind":b.kind,"uses":b.uses})
	Save.data.forest_run={"bag":bag,"selected":player.sel}

func _restore_bag(gear:Dictionary)->void:
	if gear.is_empty():return
	player.bag.clear()
	for b in gear.bag:
		var uses:=Player.capacity(b.kind)
		player.bag.append({"kind":b.kind,"uses":clampi(int(b.uses),1,uses*(1 if Player.is_weapon(b.kind) else 2))})
	player.sel=clampi(int(gear.get("selected",player.bag.size()-1)),-1,player.bag.size()-1)
	player.sync_bag()

## Começa no ponto i. Com resume, volta com a vida, os pontos e a mochila que a Isis tinha.
func start_from(i: int, resume: bool) -> void:
	if mode != Mode.TITLE:
		return
	var run: Dictionary = Save.data["run"].duplicate(true)
	if resume:
		cinema.seen = int(run.get("films", 0)) | 1
	if i == 0:
		start_game()
	else:
		show_stage("jogo")
		_roll_events()
		Caminho.start_at(self, i)
		_set_mode(Mode.PLAY)
		go_timer = 2.0
		hud.curtain = 1.3
		_area_music()
		_show_banner(Caminho.LIST[i][0])
	if resume:
		_restore(run)
	point = i
	_recover_gear()
	_snapshot()
	Save.store()

func _recover_gear() -> void:
	star_count = Stage.campaign_stars()
	for kind in ["lapis","agua"]:
		if Save.data.get("found",{}).has(kind) and not player.bag.any(func(entry: Dictionary) -> bool: return entry["kind"] == kind):
			var chosen := player.sel if not player.bag.is_empty() else -1
			player.give_toy(kind)
			player.sel = chosen
			player.sync_bag()

func _snapshot() -> void:
	if bosque.active:return
	Save.data["places"] = maxi(int(Save.data["places"]), point + 1)
	Save.data["best"] = maxi(int(Save.data["best"]), score)
	var bag: Array = []
	for b in player.bag:
		bag.append({"kind": b["kind"], "uses": b["uses"]})
	Save.data["run"] = {"at": point, "score": score, "lives": maxi(lives, 1), "hp": maxi(player.hp, 1), "meter": player.meter, "coins": coin_count, "stars": Save.data.luzes.size(),
		"continues": continues, "best_hits": best_hits, "rescued": rescued, "time": play_time, "bag": bag, "selected": player.sel, "films": cinema.seen}

func _restore(run: Dictionary) -> void:
	score = int(run["score"])
	lives = maxi(int(run["lives"]), 1)
	player.hp = player.max_hp if Settings.relaxed else clampi(int(run["hp"]), player.max_hp / 2, player.max_hp)
	if Settings.relaxed:
		lives = maxi(lives,3)
	player.meter = mini(int(run["meter"]), Player.METER_MAX)
	coin_count = int(run["coins"])
	star_count = Stage.campaign_stars()
	continues = int(run["continues"])
	best_hits = int(run["best_hits"])
	rescued = int(run["rescued"])
	play_time = float(run["time"])
	_restore_bag(run)

## Chegou num ponto novo? Salva a partida dali. Entre um ponto e outro só as moedas vão sendo gravadas.
func _tick_save(delta: float) -> void:
	Save.data["time"] += delta
	if player.dead or player.gone:
		return
	var at := Caminho.reached(self)
	if at > point and point >= 0:
		flor.get_node("VidaFlor").comemorar(at - 1)
		point = at
		if at in [2,5,8]:
			var prize_id: String = ["bailarina","fada","astronauta"][[2,5,8].find(at)]
			if not prize_id in Save.data["outfits"]:
				Save.data["outfits"].append(prize_id)
		_recover_gear()
		if Settings.relaxed:
			player.hp = player.max_hp
			lives = maxi(3, lives)
		_snapshot()
		Save.store()
		var prefix:="PROGRESSO SALVO: " if not Save.dirty else "TENTE SALVAR: "
		_show_banner(("FASE LIVRE: " if visiting else prefix)+str(Caminho.LIST[at][0]))
		audio.sfx("energia", 0.0)
	save_t += delta
	if save_t > 10.0:
		save_t = 0.0
		if Save.dirty:
			Save.store()

func save_here() -> bool:
	if visiting:return false
	if bosque.active and not bosque.ending and not player.dead and not player.gone:
		_store_forest_gear()
		return Save.store()
	if mode != Mode.PLAY or player.dead or player.gone or point < 0:
		return false
	_snapshot()
	return Save.store()

func save_now() -> void:
	if visiting:return
	if bosque.active:
		if not bosque.ending:_store_forest_gear()
		Save.store()
		return
	if mode == Mode.PLAY and not player.dead and not player.gone and point >= 0:
		_snapshot()
	Save.data["best"] = maxi(int(Save.data["best"]), score)
	Save.store()

func back_to_menu() -> void:
	save_now()
	get_tree().paused = false
	get_tree().reload_current_scene.call_deferred()

func request_exit() -> void:
	if is_queued_for_deletion():
		return
	save_now()
	# O mixer libera os canais de forma assíncrona. Remova a cena primeiro e
	# mantenha a árvore ativa por mais alguns ciclos, mesmo durante a pausa.
	var tree := get_tree()
	queue_free()
	_finish_exit(tree)

static func _finish_exit(tree: SceneTree) -> void:
	# A troca de cena pode consumir o tempo de um quadro inteiro.
	await tree.process_frame
	await tree.process_frame
	await tree.create_timer(0.18, true, false, true).timeout
	tree.quit()

# O Android ainda pode enviar quadros entre a perda de foco e a suspensão.
# A volta é pelo menu de pausa para que não se retome uma luta sem aviso.
var _focus_paused := false
var _desktop_window:=OS.has_feature("windows") and DisplayServer.get_name()!="headless"

func _pause_on_mobile_background() -> void:
	if not is_node_ready() or not is_inside_tree() or is_queued_for_deletion():return
	var touch = get_meta("touch_ui") if has_meta("touch_ui") else null
	if not is_instance_valid(touch) or not touch.mobile:return
	touch._clear()
	_pause_gameplay()

func _pause_gameplay() -> void:
	if mode!=Mode.PLAY or get_tree().paused or cinema.visible or bosque.ending or hud.telas.screen!="":return
	for action in Controls.KEYS:
		if Input.is_action_pressed(action):Input.action_release(action)
	player.buf=""
	hud.held.clear()
	# Os reprodutores e a transição de música herdam a pausa da árvore.
	# A pausa manual de opções continua com o comportamento normal.
	audio.process_mode=Node.PROCESS_MODE_PAUSABLE
	_focus_paused=true
	get_tree().paused=true
	hud.open_menu()

var _last_mobile_back := -1000

func _mobile_back() -> bool:
	if not is_node_ready() or not is_inside_tree() or is_queued_for_deletion():return false
	var touch = get_meta("touch_ui") if has_meta("touch_ui") else null
	if not is_instance_valid(touch) or not touch.mobile:return false
	# Alguns aparelhos entregam o mesmo gesto como Voltar e Escape.
	var now:=Time.get_ticks_msec()
	if now-_last_mobile_back<250:return true
	_last_mobile_back=now
	if cinema.visible or bosque.ending:return true
	if mode==Mode.TITLE:
		if get_tree().paused:
			if hud.remap_i>=0:hud.remap_i=-1
			else:hud._close_menu()
		elif hud.telas.screen!="" or hud.telas.ask!="":
			hud.telas.act(false,true)
		else:
			hud.telas.ask="sair"
		hud.queue_redraw()
	elif mode==Mode.PLAY and not get_tree().paused:
		cancel_strong()
		_pause_on_mobile_background()
	return true

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		_mobile_back()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		cancel_strong()
		_pause_on_mobile_background()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and hud != null:
		request_exit()

## Menor preço entre o que ela ainda não tem; 9999 quando já tem tudo.
func cheapest(what: String) -> int:
	var low := 9999
	if what == "weapons":
		for k: String in Armas.ORDER:
			if not k in Save.data["weapons"]:
				low = mini(low, int(Armas.INFO[k]["price"]))
	else:
		for o: Array in Loja.OUTFITS:
			if not o[0] in Save.data["outfits"]:
				low = mini(low, int(o[2]))
	return low

func earn(n: int) -> void:
	var before: int = Save.data["wallet"]
	Save.earn(n)
	for what in ["outfits", "weapons"]:
		var price := cheapest(what)
		if not visiting and before < price and before + n >= price:
			_show_banner("JÁ DÁ PARA COMPRAR UMA %s!" % ("ROUPA" if what == "outfits" else "ARMA"))
			audio.sfx("pega", 0.0)
	for i in n:
		coin_count += 1
		if coin_count % Stage.COINS_FOR_LIFE == 0:
			lives += 1
			audio.sfx("energia", 0.0)
			_show_banner("%d MOEDAS: VIDA EXTRA!" % coin_count)
	coin_pop = 0.25

func _begin_play() -> void:
	if cinema.queued==0:
		cinema.discard()
	dupla.cancel()
	dupla.misses = 0
	dupla.rest = 0.0
	Enemy.piscadas.clear()
	if mode == Mode.TITLE:
		show_stage("jogo")
	_area_music()
	audio.say("isis", "v_isis_inicio")
	_set_mode(Mode.PLAY)
	go_timer = 2.0
	if point < 0:
		point = 0
		_recover_gear()
		_snapshot()
		Save.store()

func _idle_all(delta: float) -> void:
	player.anim_t += delta
	if mode == Mode.CLEAR:
		player.play("win")
		flor.play("happy")
	elif player.height <= 0.0 and not player.dead:
		player.state = Actor.State.IDLE
		player.vel = Vector2.ZERO
		player.play("idle")
	player.sync_view()
	if mode == Mode.TITLE:
		flor.anim_t += delta
		flor.play("idle")
	else:
		flor.follow(delta, player)
	flor.sync_view()
	for e in enemies:
		e.sync_view()

func _tick_play(delta: float, pad: Dictionary) -> void:
	if hitstop > 0.0:
		hitstop -= delta
		for e in enemies:
			e.piscar(delta)
		# Não perde o botão apertado durante a pausa do impacto.
		_strong_down = pad.get("strong",false)
		_strong_up = pad.get("strong_released",false)
		for k in Player.BUTTONS:
			if k != "strong" and pad.get(k, false):
				player.buf = k
				player.buf_t = player.fila(k)
		return
	_strong_down = false
	_strong_up = false
	if espelho.busy():
		_reset_costume()
		dupla.cancel()
		cancel_strong()
		espelho.tick(delta)
		_view_all()
		return
	if torre.busy() or coracao.busy():
		_reset_costume()
		dupla.cancel()
		cancel_strong()
		torre.tick(delta)
		coracao.tick(delta)
		manha.tick(delta)
		_bury()
		_view_all()
		return
	if bosque.active:
		bosque.before(delta)
	else:
		trilho.carry(delta)
		_tick_platforms(delta)
		poco.tick(delta)
		espelho.tick(delta)
		achados.tick(delta)
		trem.tick(delta)
		torre.tick(delta)
		coracao.pad = pad
		coracao.tick(delta)
		manha.tick(delta)
		_tick_belt(delta)
	var start_foot := Vector2(player.world_x, player.world_z)
	if player.gone:
		_tick_respawn(delta)
	elif not (bosque.active and bosque.chapter==0 and bosque.net.returning(player,delta)):
		Terrain.carry(player)
		start_foot = Vector2(player.world_x, player.world_z)
		player.tick(delta, pad)
		player.serie.conter(self, start_foot.x)
		player.world_x = clampf(player.world_x, cam_x + 16.0, cam_x + VIEW_W - 16.0)
		Terrain.settle(player, start_foot.x, start_foot.y)
		if player.gone:
			respawn_t = 0.5
	flor.bound_l = cam_x + 8.0
	flor.bound_r = cam_x + VIEW_W - 8.0
	if espelho.trapped:
		flor.world_x = player.world_x
		flor.world_z = player.world_z
	elif not dupla.active and not trilho.active and not achados.holds_flor() and not player.is_loba():
		_tick_flor(delta)
	_assign_tokens()
	for e in enemies:
		e.bound_l = cam_x + 10.0 if locked else -INF
		e.bound_r = cam_x + VIEW_W - 10.0 if locked else INF
		Terrain.carry(e)
		var from := Vector2(e.world_x, e.world_z)
		e.in_view = e.world_x >= cam_x+10 and e.world_x <= cam_x+VIEW_W-10
		e.tick(delta, player)
		if locked and e.titan and not e.dead:
			e.fit_arena(cam_x,cam_x+VIEW_W,from.x,delta)
		elif locked and e.state in [Actor.State.HURT, Actor.State.STUN, Actor.State.DOWN, Actor.State.WAKE, Actor.State.ATTACK]:
			e.world_x = clampf(e.world_x, cam_x + 12.0, cam_x + VIEW_W - 12.0)
		if e.state != Actor.State.OUTRO:
			Terrain.settle(e, from.x, from.y)
	if not bosque.active:trilho.tick(delta)
	_separate(delta)
	magias.guard()
	_resolve_hits()
	dupla.tick(delta)
	_tick_shots(delta)
	_tick_enemy_shots(delta)
	_tick_hazards(delta)
	_tick_items(delta)
	if not bosque.active:_tick_course(delta)
	if not bosque.active:_tick_runners(delta)
	_tick_special_show(delta)
	especiais.step(delta)
	amizade.step(delta)
	if not bosque.active:segunda.step(delta)
	if not bosque.active:arena.step(delta,pad)
	_bury()
	if bosque.active:bosque.step(delta)
	else:_tick_waves()
	_view_all()
	if mode == Mode.PLAY and not cinema.visible:
		traje_fx.advance(start_foot)
		despertar.step(delta)
	hits_timer = maxf(hits_timer - delta, 0.0)
	if hits_timer <= 0.0:
		hits = 0
	last_enemy_t = maxf(last_enemy_t - delta, 0.0)
	go_timer = maxf(go_timer - delta, 0.0)

## Nas passagens as duas só olham o que está acontecendo.
func idle_two(delta: float) -> void:
	if player.height <= 0.0 and not player.anim in ["idle", "happy"]:
		player.set_state(Actor.State.IDLE, "idle")
	for a: Actor in [player, flor]:
		a.anim_t += delta
		a.flash = 0.0
		a.jolt = 0.0
	if not flor.anim in ["idle", "howl", "happy"]:
		flor.play("idle")

func items_off() -> void:
	for it in items:
		it["node"].queue_free()
	items.clear()

func hazards_off() -> void:
	for h in hazards:
		h["shadow"].queue_free()
		h["drop"].queue_free()
	hazards.clear()

func _view_all() -> void:
	player.sync_view()
	flor.sync_view()
	# A acompanhante em salto atravessa por trás do rosto de quem lidera.
	if absf(player.position.x-flor.position.x)<19.0 and flor.height>0.0:
		flor.z_index=mini(flor.z_index,player.z_index-1)
	for actor: Actor in [player,flor]:
		actor.shadow.visible = Terrain.base>=0 or actor.plat!=null
	for p in Terrain.plats:
		if not p.on or absf(p.x-cam_x-160)>350 or not p.has("node") or not is_instance_valid(p.node) or not p.node.has_node("Piso"):
			continue
		var behind:=false
		for a:Actor in [player,flor]:
			if a.visible and a.world_x>=p.x-a.half_width and a.world_x<=p.x+p.w+a.half_width and a.world_z>p.z+p.d and a.ground+a.height<p.top and a.feet_y()-a.height>=_ground_y(p.z+p.d,p.top):
				behind=true
		p.node.modulate.a=0.54 if behind else 1.0
	for e in enemies:
		e.sync_view()

func _tick_respawn(delta: float) -> void:
	player.visible = false
	respawn_t -= delta
	if respawn_t > 0.0:
		return
	lives -= 1
	called_help = false
	if lives <= 0:
		audio.play_music("")
		audio.sfx("derrota", 0.0)
		_set_mode(Mode.OVER)
		return
	_revive()

## Depois do descanso, a fase segue do mesmo ponto, com três vidas e metade dos pontos.
func _continue_here() -> void:
	lives = 3
	score /= 2
	continues += 1
	if bosque.active:
		# A sombra já apareceu. O encontro não recria o gatilho da música ao retomar.
		if bosque.chapter==4 and bosque.shade.is_finite() and not bosque.solved:
			audio.play_boss()
		else:
			audio.play_music(bosque.SONGS[bosque.chapter])
	else:
		_area_music()
	_set_mode(Mode.PLAY)
	_revive()

func _revive() -> void:
	player.visible = true
	player.dead = false
	player.gone = false
	player.hp = player.max_hp
	player.world_z = 24.0
	player.vy = 0.0
	player.vel = Vector2.ZERO
	player.jump_cut = true
	player.air_used = false
	player.invuln = 2.5
	if bosque.active:
		player.world_x=clampf(bosque.checkpoint,cam_x+26,cam_x+284)
		player.ground=0
	elif trilho.revive():
		return
	poco.revive()
	if trem.active():
		trem.revive()
	torre.revive()
	coracao.revive()
	player.height = 90.0
	player.plat = Terrain.under(player.world_x, player.world_z, player.ground + 2.0)
	player.set_state(Actor.State.JUMP, "jump")
	for e in enemies:
		if not e.dead:
			e.take_hit(player.world_x, 0, 160.0, 150.0)

# --- ondas -------------------------------------------------------------

func _tick_waves() -> void:
	if wave==3 and not locked:
		cinema.warm(1)
	if wave >= Stage.WAVES.size():
		return
	if not locked:
		var after: String = Stage.WAVES[wave].get("after", "")
		if cam_x >= float(Stage.WAVES[wave]["cam"]) - 0.5 and (after == "" or scene_done.has(after)):
			var lines: Array = Stage.WAVES[wave].get("talk", [])
			if not lines.is_empty() and not wave in talked:
				talked.append(wave)
				if wave == 3:
					_film(1)
				_start_talk(lines, func() -> void: _set_mode(Mode.PLAY))
				return
			locked = true
			group = 0
			_check_event()
			_spawn_group()
			if boss() != null:
				audio.play_boss()
		return
	var groups: Array = Stage.WAVES[wave]["groups"]
	var alive := 0
	for e in enemies:
		if not e.dead:
			alive += 1
	if group < groups.size() and alive <= 1:
		_spawn_group()
	# Libera a fase assim que o último cai: não espera a cena de derrota nem o visitante sair.
	elif group >= groups.size() and alive == 0 and (not Stage.WAVES[wave].has("hold") or scene_done.has(Stage.WAVES[wave]["hold"])):
		locked = false
		belt = 0.0
		wave += 1
		if wave >= Stage.WAVES.size():
			audio.play_music("")
			cinema.warm(3)
			_start_talk(Stage.ENDING, _finish_stage)
			return
		if wave in [10, 11]:
			return                       # a luta continua no mesmo lugar ou a virada já vem
		go_timer = 2.6
		audio.sfx("vai", 0.0)
		_area_music()
		if wave == 5:
			poco.call_basket()

## A música acompanha o tema do lugar; no chefe ela cresce em camadas.
func _area_music() -> void:
	if boss() != null:
		audio.play_boss()
	elif poco.flying:
		audio.play_music("tema_menu")
	elif trem.active() or (coracao.step != "espera" and not manha.active()):
		audio.play_music("musica_final")
	elif manha.active():
		audio.play_music("area_achados")
	else:
		audio.play_music(["area1_carrossel", "area2_calda", "area3_espelhos", "area4_torre"][Stage.zone_of(cam_x + 60.0)])

## Daqui em diante os zumbis não ficam mais resistentes: o que muda é a cena.
const LEVEL_MAX := 8

func _spawn_group() -> void:
	if group >= Stage.WAVES[wave]["groups"].size():
		return
	var list: Array = Stage.WAVES[wave]["groups"][group]
	for i in list.size():
		var side: String = list[i][1]
		var x := cam_x + VIEW_W + 18.0 + i * 14.0
		if side == "E":
			x = cam_x - 18.0 - i * 14.0
		elif side == "T":
			x = clampf(player.world_x + (i * 2 - 1) * 60.0, cam_x + 30.0, cam_x + VIEW_W - 30.0)
		var e := _add_enemy(list[i][0], x, list[i][2])
		if side == "T":
			e.height = 150.0 + i * 36.0
	group += 1

func _add_enemy(kind: String, x: float, z: float) -> Enemy:
	var e := Enemy.new()
	if player.ground > 100.0 and not Enemy.TYPES[kind].get("fly", false):
		x = clampf(x, cam_x + 20.0, cam_x + VIEW_W - 20.0)      # no alto não há chão fora da tela
	e.setup(kind, x, z, mini(wave, LEVEL_MAX) if wave < Stage.WAVES.size() else 0)
	e.ground = Terrain.surface(x, z, player.ground + 2.0)
	e.shot.connect(_on_enemy_shot)
	if e.pattern != null:
		e.pattern.released.connect(func(sound: String) -> void: audio.sfx(sound,0.04,-9.0))
	e.dive.connect(func(_who: Enemy) -> void: audio.sfx("morcegoma_guincho"))
	e.phase_up.connect(_on_phase_up)
	e.boss_special.connect(_on_boss_special)
	e.landed.connect(_on_landed)
	e.bounced.connect(_on_bounced)
	e.died.connect(_on_died)
	e.growled.connect(func(z: Enemy) -> void:
		audio.say("outros", "b_%s_ataque" % z.kind, 0.3, 3.0))
	e.outro_fx.connect(_on_outro_fx)
	world.add_child(e)
	enemies.append(e)
	return e

func _assign_tokens() -> void:
	var ready: Array[Enemy] = []
	for e in enemies:
		e.has_token = e.state == Actor.State.ATTACK
		if not e.is_busy() and arena.state!="warning":
			ready.append(e)
	ready.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return absf(a.world_x - player.world_x) + a.cooldown * 40.0 < absf(b.world_x - player.world_x) + b.cooldown * 40.0)
	for i in mini(ATTACKERS_LATE if wave >= 4 else ATTACKERS_EARLY, ready.size()):
		ready[i].has_token = true

func _separate(delta: float) -> void:
	for i in enemies.size():
		for j in range(i + 1, enemies.size()):
			var a := enemies[i]
			var b := enemies[j]
			if a.is_busy() or b.is_busy() or (a.pattern != null and a.state == Actor.State.ATTACK) or (b.pattern != null and b.state == Actor.State.ATTACK):
				continue
			# A finta dos aliados não desloca um chefe que já marcou o alvo.
			if a.titan or b.titan:
				continue
			if absf(a.world_x - b.world_x) < 16.0 and absf(a.world_z - b.world_z) < 7.0:
				var push := (1.0 if a.world_z >= b.world_z else -1.0) * 22.0 * delta
				a.world_z += push
				b.world_z -= push
				a.clamp_depth()
				b.clamp_depth()

func _finish_stage() -> void:
	flor.get_node("VidaFlor").comemorar(9)
	score += lives * 1000
	prize = 50 + lives * 5
	Save.earn(prize)
	Save.data["clears"] += 1
	Save.data["best"] = maxi(int(Save.data["best"]), score)
	Save.data["run"] = {}
	Save.data.bosque.at=0
	_store_forest_gear()
	Save.store()
	audio.victory()
	audio.say("isis", "v_isis_vitoria", 1.0, 0.0, true)
	_set_mode(Mode.CLEAR)
	_film(3)

# --- golpes ------------------------------------------------------------

func _touches(a: Actor, b: Actor) -> bool:
	if b in a.already_hit or not b.can_be_hit():
		return false
	var tol := float(a.move.get("z_tol", Actor.Z_TOL))
	return absf(a.world_z - b.world_z) <= tol + b.deep and a.attack_box().intersects(b.hurt_box())

func _resolve_hits() -> void:
	if player.attack_active():
		for e in enemies:
			if _touches(player, e):
				_player_hits(e)
		_hit_props()
	for e in enemies:
		if e.pattern != null:
			if e.pattern.touches(e,player):
				_hurt_player(e.world_x,e.info.move)
		elif e.attack_active() and _touches(e, player):
			e.already_hit.append(player)
			_hurt_player(e.world_x, e.move)

func _count_hit(e: Enemy) -> void:
	hits += 1
	best_hits = maxi(best_hits, hits)
	hits_timer = 1.8
	last_enemy = e
	last_enemy_t = 2.5

## Mantém o orçamento e os sorteios, substituindo apenas os sprites antigos.
func _replace_visuals(first: int) -> void:
	for i in range(first,fx.size()):
		fx[i].node.hide()

const Resposta:=preload("res://scripts/resposta72.gd")

func _player_hits(e: Enemy) -> void:
	var m := player.move
	player.already_hit.append(e)
	player.hit_confirm = true
	_count_hit(e)
	var x := (player.world_x + e.world_x) * 0.5 + player.facing * 8.0
	var y := e.feet_y() - e.height - e.body_height * 0.6
	var contact:=Vector2.INF
	var pausa_anterior:=hitstop
	var tremor_anterior:=shake
	if e.titan:
		var overlap:=player.attack_box().intersection(e.hurt_box())
		if overlap.has_area():
			contact=overlap.get_center()+Vector2(0,e.depth_y())
			x=contact.x
			y=contact.y
	else:
		var golpe:=player.ponto_de_contato(e)
		if golpe.is_finite():
			contact=golpe
			x=golpe.x
			y=golpe.y
	if m.get("vaccine", false):
		var prior := e.hp
		e.vaccinate(player.world_x)
		itens_fx.contact(e,"vacina",player.world_x,e.hp<prior or e.fake,false,false,contact)
		var legacy := fx.size()
		_impact(x, y, e.z_index, false, "vacina")
		if e.hp>=prior:hitstop=pausa_anterior
		_replace_visuals(legacy)
		for i in 2:
			_add_fx("frutas", x, y, e.z_index + 2, {"frame": i % 4, "life": 0.6, "vx": randf_range(-60.0, 60.0), "vy": randf_range(-140.0, -60.0), "g": 420.0})
		return
	var heavy: bool = m.get("heavy", false)
	if str(m["anim"]) in ["p1", "p2", "p3", "p4"]:
		# Cada traço pode atravessar a fila, mas dá um bônus e custa um uso.
		if player.already_hit.size()==1:
			if not m.has("charged"):
				player.wear("lapis")
			Colecao.bonus(self,"lapis")
		m = m.duplicate()
		if not m.has("serie") or m.serie in [3,6,10]:m["dmg"] += Colecao.power("lapis",point)
	var hp_before := e.hp
	# Dentro da série, só o décimo golpe tem a piscada garantida.
	e.forte = Resposta.peso(m)>=3 and m.get("serie",10)==10
	e.take_hit(player.world_x, coracao.judge(e, _move_kind(m), espelho.judge(e, _move_kind(m), m["dmg"])), m["knock"], m["lift"], m.get("kill", ""))
	e.forte = false
	var first_fx := fx.size()
	var corte:=GameAudio.corte_de_contato(m) if e.hp<hp_before else GameAudio.Corte.PADRAO
	_impact(x, y, e.z_index, heavy, m["sound"],corte)
	if e.hp<hp_before:
		hitstop=maxf(pausa_anterior,Resposta.duracao(m,player.is_special()))
		var tipo:="flor" if player.is_flor() else "isis"
		if tipo=="isis" and (m.get("arma_serie","soco")!="soco" or player.armed() or m.has("charged")):
			tipo="arma"
		Resposta.contato(self,e,Vector2(x,y),player.facing,Resposta.peso(m),tipo,m.get("serie",0)!=10)
		# Só o golpe pesado ou final balança a câmera. O chefe já tem o seu sinal.
		if Resposta.peso(m)>=3 and not e.info.get("boss",false):
			shake=maxf(shake,3.0)
			shake_lado=3.0
	else:
		hitstop=pausa_anterior
		shake=tremor_anterior
	if not e.dead and m.has("pull"):
		# Puxa para a frente da Isis e deixa tonto; chefe não sai do lugar.
		if not e.info.get("boss", false) and e.height <= 0.0:
			var gap := maxf(absf(e.world_x - player.world_x) - float(m["pull"]), 0.0)
			e.stun(float(m["stun"]))
			e.vx = -signf(e.world_x - player.world_x) * sqrt(1200.0 * gap)
	_drops(x, y, e.z_index, 3 if heavy else 1)
	if m.has("charged"):
		# Mantém a sequência aleatória e o orçamento de efeitos.
		# Substitui só a imagem da pancada. Os efeitos da derrota ficam intactos.
		for i in range(first_fx,fx.size()):
			fx[i].node.hide()
		contatos.hit(player,e,hp_before)
		if e.hp<hp_before and m.charged in ["lapis","agua"]:
			itens_fx.rarity.contact(e,m.charged)
	else:
		_replace_visuals(first_fx)
		if e.hp<hp_before and m.get("serie",0)!=10 and player.ponto_de_contato(e).is_finite():
			# O anel já marca o punho: a estrela por cima dele virava uma roda e tampava o golpe.
			itens_fx.rarity.contact(e,itens_fx.combo_kind())
		else:
			itens_fx.contact(e,itens_fx.combo_kind(),player.world_x,e.hp<hp_before or e.fake,heavy,false,contact)
		if e.hp<hp_before:
			player.serie.confirm(self,e,Vector2(x,y))
			dupla.confirmed(e)

## Família do golpe, para a Madame Reflexo saber o que copiar.
func _move_kind(m: Dictionary) -> String:
	var a := str(m["anim"])
	if m.get("air", false) or m.get("pound", false):
		return "ar"
	if m.get("special", false):
		return "especial"
	if a.length() > 3 and a[2] == "_":
		return "forte" if m.get("heavy", false) else "medio"           # golpes das armas da loja
	return {"bite": "mordida", "pounce": "bote", "special": "especial", "dash": "ar"}.get(a, {"s": "forte", "p": "arma"}.get(a[0], "medio"))

func _hurt_player(from_x: float, m: Dictionary) -> void:
	player.take_hit(from_x, ceili(float(m["dmg"]) * 0.5) if Settings.relaxed else m["dmg"], m["knock"], m["lift"])
	hits = 0
	_impact(player.world_x, player.feet_y() - player.height - 26.0, player.z_index, m.get("heavy", false), m["sound"])
	if player.is_flor():
		return
	audio.sfx("dor")
	# Vida baixa: um pedido de ajuda, no máximo uma vez por vida.
	if not called_help and player.hp > 0 and player.hp * 4 <= player.max_hp:
		called_help = true
		audio.say("isis", "v_isis_vida_baixa", 1.0, 0.0, true)
	else:
		audio.say("isis", "v_isis_dor", 0.8, 0.0, true)

func _impact(x: float, y: float, z: int, heavy: bool, sound: String, corte:=GameAudio.Corte.PADRAO) -> void:
	hitstop = 0.1 if heavy else 0.05
	shake = maxf(shake, 1.6 if heavy else 0.0)
	audio.sfx(sound,.06,0.,corte)
	_strip("fx_hit", x, y, z + 2, 22.0)
	if heavy:
		_strip("fx_slam", x, y + 18.0, z + 1, 18.0)
	_stars(x, y, z, 3 if heavy else 1)

const GUARDIOES := ["manivela", "canudo", "reflexo", "barao"]

func restaurado(id:int)->bool:
	return id>=0 and id<5 and (int(Save.data.get("restauros",0)) & (1<<id))!=0

func restaurar(id:int)->void:
	if id<0 or id>=5 or restaurado(id) or bosque.active:return
	audio.sfx("nota3",0.,-2.)
	Save.data.restauros=int(Save.data.get("restauros",0)) | (1<<id)
	Save.store()
	# A quinta vitória tem a fala própria em Stage.ENDING, após o espirro.
	if id<4:_show_banner(Stage.ALEGRIA[id])

func _on_died(e: Enemy) -> void:
	if not e.fake and e.kind in GUARDIOES:
		restaurar(GUARDIOES.find(e.kind))
	score += e.score_value() + hits * 10
	audio.say("outros", "b_%s_derrota" % e.kind, 0.4, 0.6)
	var how: String = {"melt": "derrete", "balloon": "balao", "shrink": "encolhe", "dance": "danca"}.get(e.death, "")
	if how != "":
		audio.sfx(how)
	if e.death != "fruit":
		# Uma fruta só por zumbi, valendo o que ele dava antes: menos coisa caindo na tela.
		_add_item("fruta", e.world_x, e.world_z, e.height + e.body_height * 0.5)
		items[-1]["value"] = int(e.info["fruit"])
	# Moedas para a loja: uma por zumbi, um punhado por chefe.
	for i in 5 if e.info.get("boss", false) else 1:
		_add_item("moeda", e.world_x, e.world_z, e.height + e.body_height * 0.5)
		items[-1]["value"] = 3 if e.info.get("boss", false) else 1

func _bury() -> void:
	var kept: Array[Enemy] = []
	for e in enemies:
		if e.gone:
			_farewell(e)
			e.queue_free()
		else:
			kept.append(e)
	enemies = kept

func _on_isis_attack(a: Actor) -> void:
	if bosque.active:bosque.on_attack()
	dupla.new_move()
	if player.flor_livre and a.move.get("flor_id","")=="aurora" and flor.visible and flor.sheet=="isis" and a.position.distance_to(flor.position)<=150.0:
		# O pulso é um só. A ajuda da Isis fortalece o golpe, sem repetir
		# o dano, os pontos de combo ou a ativação dos objetos da fase.
		a.move["duet"]=true
		a.move.dmg+=2
		player.flor_finish="AURORA EM DUPLA"
	var spec: bool = a.move.get("special", false)
	if a.move["swing"] != "":
		var agua:bool=a.move.swing=="esguicho" and not a.move.get("onda",false)
		audio.sfx(a.move.swing,.06,0.,GameAudio.Corte.AGUA if agua else GameAudio.Corte.PADRAO)
	if a.move.get("heavy", false) and not spec and not player.flor_livre:
		audio.say("isis", "v_isis_golpe", 0.45)
	elif a.anim == "inject" or a.move.get("vaccine",false):
		itens_fx.use("vacina")
		Colecao.bonus(self,"vacina")
		player.invuln = maxf(player.invuln,0.1*Colecao.power("vacina",point))
		audio.say("isis", "v_isis_vacina", 0.9)
	if a.move.get("onda", false) or (spec and int(a.move["from"]) < 99):
		especiais.reset()
		amizade.begin()
		missoes.special(player.special_card)
	if spec and int(a.move["from"]) < 99:
		audio.say("isis", "v_isis_especial", 1.0, 0.0, true)
		flor.howl(player)
		_strip("fx_ring", player.world_x, player.feet_y() - 4.0, player.z_index - 1, 12.0)

func _on_landed(a: Actor) -> void:
	audio.sfx("pouso")
	_strip("fx_dust", a.world_x, a.feet_y() - 3.0, a.z_index + 1, 14.0)

func _on_bounced(a: Actor) -> void:
	audio.sfx("pouso")
	shake = maxf(shake, 2.0)
	_strip("fx_hit", a.world_x, a.feet_y() - a.height - 16.0, a.z_index + 2, 22.0)
	_stars(a.world_x, a.feet_y() - a.height - 16.0, a.z_index, 3)

func _on_pound() -> void:
	shake = maxf(shake, 3.0)
	torre.on_pound()
	_strip("fx_slam", player.world_x, player.feet_y() - 12.0, player.z_index + 1, 16.0)
	_strip("fx_ring", player.world_x, player.feet_y() - 4.0, player.z_index - 1, 14.0)

# --- especial: energia das frutas --------------------------------------

func _tick_special_show(delta: float) -> void:
	if not player.is_special():
		return
	orbit_t -= delta
	if orbit_t <= 0.0:
		orbit_t = 0.16
		var a := clock * 9.0
		_add_fx("frutas", player.world_x + cos(a) * 30.0, player.feet_y() - 26.0 + sin(a) * 9.0, player.z_index + (2 if sin(a) > 0.0 else -2),
			{"frame": randi() % 4, "life": 0.5, "vy": -50.0})

func _on_special_burst() -> void:
	audio.sfx("sp_isis", 0.0)       # no lugar do uivo com explosão: um som só, para não somar volume
	shake = 2.0
	_strip("fx_howl", player.world_x, player.feet_y() - 14.0, player.z_index + 3, 13.0)
	if player.fancy():
		magias.cast(Armas.INFO[player.arsenal]["burst"])
	if player.special_card > 0:
		especiais.cast(player.special_card,player.arsenal)
		return
	# Chuva de frutas na tela toda.
	for i in 9:
		_add_fx("frutas", cam_x + randf_range(0.0, VIEW_W), randf_range(-60.0, 0.0) - cam_y, 800, {"frame": i % 4, "life": 1.3, "vx": randf_range(-20.0, 20.0), "vy": randf_range(120.0, 220.0), "g": 200.0})
	for e in enemies:
		if e.can_be_hit() and absf(e.world_x - player.world_x) < VIEW_W:
			_count_hit(e)
			var prior := e.hp
			e.take_hit(player.world_x, 4, 160.0, 240.0, "fruit")
			itens_fx.contact(e,itens_fx.combo_kind(),player.world_x,e.hp<prior)

# --- brinquedos --------------------------------------------------------

func _on_toy(kind: String) -> void:
	var base_kind := kind.trim_prefix("onda_")
	Colecao.bonus(self,base_kind)
	var power := Colecao.power(base_kind,point)
	if kind == "escudo":
		player.invuln = maxf(player.invuln,3.0+power*0.5)
		itens_fx.use("escudo")
		var fx_before := fx.size()
		_pop_bubbles(player.world_x,player.feet_y()-12,player.z_index,8)
		_replace_visuals(fx_before)
		audio.sfx("escudo")
		return
	if kind == "suco":
		itens_fx.use("suco")
		player.hp = mini(player.max_hp,player.hp+4+power)
		player.meter = mini(Player.METER_MAX,player.meter+3+power)
		var legacy := fx.size()
		_stars(player.world_x,player.feet_y()-20,player.z_index,8)
		_replace_visuals(legacy)
		audio.sfx("fruta")
		return
	itens_fx.use(kind)
	audio.say("isis", "v_isis_" + kind, 0.8)
	var f := player.facing
	var z := player.world_z
	match kind:
		"bolhas":
			audio.sfx("bolha")
			for i in 3 + power:
				_add_shot("bolha", "fx_bolhinha", player.world_x + f * 16.0, z + (i - 1) * 10.0, 22.0, {"vx": f * (86.0 + i * 16.0), "life": 1.7})
		"giz":
			_add_shot("rabisco", "fx_rabisco", player.world_x + f * 26.0, z, 0.0, {"vx": f * (120.0+power*8), "life": 3.4+power*0.3, "hit": {}})
			_stars(player.world_x + f * 26.0, player.feet_y() - 14.0, player.z_index, 6)
		"pato":
			var x := clampf(player.world_x + f * 58.0, cam_x + 34.0, cam_x + VIEW_W - 34.0)
			var s := _add_shot("pato", "fx_pato", x, z, 230.0, {"vy": -120.0-power*30, "life": 9.0, "landed": false})
			var sh := Sheets.sprite("shadow")
			world.add_child(sh)
			s["shadow"] = sh
		"agua":
			# Esguicho curto nos dois primeiros tiros; o terceiro é um jatão que atravessa a fila.
			var big := player.anim == "w2"
			var s := _add_shot("jato" if big else "agua", "fx_drop", player.world_x + f * 10.0, z, 24.0, {"vx": f * ((300.0 if big else 240.0)+power*25), "life": 0.9 if big else 0.6, "hit": {}})
			if player.move.has("jet_v"):
				var tip:=preload("res://scripts/poses62.gd").tip(player)
				s.x=tip.x
				s.h=player.feet_y()-tip.y
				s.vx=f*(player.move.jet_speed+power*10.)
				s.vh=player.move.jet_v
				s.link=player.serie.token
				var finish:bool=player.move.serie==10
				s.dmg=3 if finish else 1
				s.knock=230. if finish else 23.
				s.lift=173. if finish else 0.
				s.kill="melt"
			elif player.move.get("up", false):
				# Tiro para cima: sobe em diagonal, feito para os voadores.
				s["vx"] = f * 170.0
				s["vh"] = 150.0
			s["node"].modulate = Color(0.55, 0.85, 1.0)
			if big:
				s["node"].scale *= 2.4
				shake = maxf(shake, 1.5)
		"onda_lapis", "onda_agua":
			# Especial da arma: uma onda larga que atravessa a tela e carrega quem estiver no caminho, no chão ou voando.
			var water := kind == "onda_agua"
			audio.sfx("sp_agua" if water else "sp_lapis", 0.0)
			if player.special_card > 0 and player.move.get("onda",false):
				especiais.cast(player.special_card,base_kind)
				return
			var s := _add_shot("onda", "fx_drop" if water else "fx_rabisco", player.world_x + f * 30.0, z, 20.0, {"vx": f * 230.0, "life": 1.6, "hit": {}, "water": water})
			s["node"].scale *= 4.2 if water else 2.4
			if water:
				s["node"].modulate = Color(0.55, 0.85, 1.0)
			shake = maxf(shake, 1.5)
		"ioio":
			audio.sfx("ioio")
			_add_shot("ioio", "fx_ioio", player.world_x, z, 20.0, {"life": 0.62+power*0.04, "dir": f, "hit": {}})

## Bola de sorvete de quem ataca de longe: voa reta e dá para desviar andando para o fundo ou pulando.
func _on_enemy_shot(e: Enemy) -> void:
	audio.sfx("bolha")
	var n := int(e.info.get("fan", 1))
	for i in n:
		var s := Sheets.sprite("fx_drop")
		s.scale *= 1.8
		world.add_child(s)
		# O leque do Capitão Canudo cobre três faixas do chão: dá para passar entre elas ou pular.
		var z := clampf(e.world_z + (i - (n - 1) * 0.5) * 16.0, Actor.Z_MIN, Actor.Z_MAX)
		var muzzle:=39.0 if e.kind=="canudo" else 14.0
		enemy_shots.append({"g":e.ground, "node":s, "x":e.world_x+e.facing*muzzle, "z":e.world_z,
			"source_z":e.world_z, "lane":z, "h":31.0 if e.kind=="canudo" else 26.0,
			"vx":e.facing*(135.0-absf(i-(n-1)*0.5)*18.0), "t":0.0})

func _tick_enemy_shots(delta: float) -> void:
	for s in enemy_shots.duplicate():
		s["t"] += delta
		if s.has("lane"):
			# As três gotas partem do mesmo bico. O impacto acompanha a
			# faixa em que a gota está visível, inclusive ao abrir o leque.
			s.z=lerpf(s.source_z,s.lane,minf(s.t/0.22,1.0))
			if s.source_z!=s.lane or s.h>26.0:
				s.h=move_toward(s.h,26.0,24.0*delta)
		s["x"] += s["vx"] * delta
		var node: Sprite2D = s["node"]
		var y := _ground_y(s["z"], s["g"])
		node.position = Sheets.snap(Vector2(s["x"], y - s["h"]))
		node.z_index = _order(s["z"])
		node.frame = int(s["t"] * 8.0) % 3
		var touch: bool = absf(player.world_x - s["x"]) < 11.0 and absf(player.world_z - s["z"]) < 9.0 and _rise(player, s) < 34.0 and _rise(player, s) > -40.0
		if touch and player.can_be_hit():
			_hurt_player(s["x"] - signf(s["vx"]) * 10.0, {"dmg": 1, "knock": 60.0, "lift": 0.0, "sound": "gruda"})
		elif touch and itens_fx.shield>0.0:
			itens_fx.intercept(node.position)
		if touch or s["t"] > 2.6 or s["x"] < cam_x + view_left - 20.0 or s["x"] > cam_x + view_right + 20.0:
			_puff(s["x"], y - s["h"], node.z_index, 3)
			node.queue_free()
			enemy_shots.erase(s)

# --- Uivo da Lua: o especial da Maria Flor ---------------------------------

func _on_moon_warn() -> void:
	audio.sfx("latido")
	banner = "MARIA FLOR: UIVO DA LUA!"
	banner_t = 1.6
	_strip("fx_ring", flor.world_x, flor.feet_y() - 4.0, flor.z_index - 1, 10.0)

func _on_moon_howl() -> void:
	audio.sfx("uivo", 0.0)
	shake = maxf(shake, 2.0)
	_strip("fx_howl", flor.world_x, flor.feet_y() - 14.0, flor.z_index + 3, 13.0)
	for e in enemies:
		if e.can_be_hit() and e.height <= 0.0 and absf(e.world_x - flor.world_x) < 170.0:
			e.stun(2.0)
			_stars(e.world_x, e.feet_y() - e.body_height - 6.0, e.z_index, 3)

## Uivo dado pelo jogador, quando a Maria Flor é quem luta.
func _on_flor_howl() -> void:
	coracao.on_howl()
	audio.sfx("uivo", 0.0)
	shake = maxf(shake, 1.5)
	_strip("fx_howl", player.world_x, player.feet_y() - 14.0, player.z_index + 3, 13.0)
	for e in enemies:
		if e.can_be_hit() and absf(e.world_x - player.world_x) < 150.0:
			var boss_: bool = e.info.get("boss", false)
			e.take_hit(player.world_x, coracao.judge(e, "uivo", espelho.judge(e, "uivo", 2)), 60.0, 0.0)
			if not e.dead and not boss_:
				e.stun(1.8)
			_stars(e.world_x, e.feet_y() - e.body_height - 6.0, e.z_index, 3)

func _on_moon_hit(e: Enemy) -> void:
	# Derruba e machuca um pouco, mas deixa o golpe final para a Isis.
	_count_hit(e)
	e.take_hit(flor.world_x - flor.facing * 10.0, 1 if e.hp > 2 else 0, 120.0, 130.0)
	_impact(e.world_x, e.feet_y() - e.body_height * 0.5, e.z_index, false, "mordida")

func _add_shot(kind: String, sheet: String, x: float, z: float, h: float, data: Dictionary) -> Dictionary:
	var s := Sheets.sprite(sheet)
	world.add_child(s)
	var d := {"g": player.ground, "kind": kind, "node": s, "x": x, "z": z, "h": h, "t": 0.0, "vx": 0.0}
	d.merge(data, true)
	d["path_fx"] = []
	d["style_fx"] = sheet if kind=="magia" else (("onda_agua" if d.water else "onda_lapis") if kind=="onda" else {"bolha":"bolhas","rabisco":"giz"}.get(kind,kind))
	shots.append(d)
	return d

func _near(s: Dictionary, e: Enemy, rx: float, rz: float) -> bool:
	return absf(e.world_x - float(s["x"])) < rx + e.half_width and absf(e.world_z - float(s["z"])) < rz and _rise(e, s) > -34.0

## Altura dos pés de alguém em relação ao chão de onde o tiro ou o aviso saiu.
func _rise(a: Actor, s: Dictionary) -> float:
	return a.ground + a.height - float(s["g"])

func _toy_hit(e: Enemy, from_x: float, dmg: int, knock: float, lift: float, kill: String, style := "", final_serie:=false) -> void:
	_count_hit(e)
	var prior := e.hp
	e.take_hit(from_x, dmg, knock, lift, kill)
	if not style.is_empty():
		itens_fx.contact(e,style,from_x,e.hp<prior or e.fake)
	var legacy := fx.size()
	var anterior:=hitstop
	var pos:=Vector2(e.world_x,e.feet_y()-e.height-e.body_height*.5)
	_impact(pos.x,pos.y,e.z_index,false,"soco")
	hitstop=anterior
	if e.hp<prior:
		var nivel:=clampi(dmg,1,3)
		hitstop=maxf(anterior,(nivel+.5)/60.)
		Resposta.contato(self,e,pos,1 if from_x<=e.world_x else -1,nivel,"arma",not final_serie)
	if not style.is_empty():
		_replace_visuals(legacy)

func _tick_shots(delta: float) -> void:
	yoyo_line.visible = false
	# A cópia permite remover o disparo atual sem pular o seguinte.
	for shot in shots.duplicate():
		shot.t += delta
		var sprite: Sprite2D = shot.node
		var expired: bool = shot.t >= shot.life
		var done := expired
		match shot.kind:
			"bolha":
				done = _tick_bubble(shot, sprite, delta, expired)
			"onda":
				_tick_wave_shot(shot, sprite, delta)
			"agua", "jato":
				done = _tick_water(shot, sprite, delta, expired)
			"rabisco":
				_tick_scribble(shot, sprite, delta, expired)
			"pato":
				_tick_duck(shot, sprite, delta, expired)
			"magia":
				done = magias.tick_shot(shot, delta)
			"ioio":
				_tick_yoyo(shot)
		# O último ponto da trilha também entra no efeito antes de remover o sprite.
		_draw_shot(shot, sprite)
		if done:
			sprite.queue_free()
			shots.erase(shot)

func _draw_shot(shot: Dictionary, sprite: Sprite2D) -> void:
	var y := _ground_y(shot.z, shot.g) - float(shot.h)
	match shot.kind:
		"pato":
			y -= float(Sheets.meta("fx_pato")["h"]) * 0.5 * Sheets.ART
		"rabisco":
			y -= float(Sheets.meta("fx_rabisco")["h"]) * 0.5 * Sheets.ART
	sprite.position = Sheets.snap(Vector2(shot.x, y))
	sprite.z_index = _order(shot.z) + 1
	itens_fx.trace(shot)
	if shot.kind in ["agua", "jato"] and mode == Mode.PLAY:
		sprite.hide()

func _tick_bubble(shot: Dictionary, sprite: Sprite2D, delta: float, expired: bool) -> bool:
	shot.x += shot.vx * delta
	shot.h = 22.0 + sin(shot.t * 7.0 + shot.z) * 4.0
	sprite.frame = int(shot.t * 6.0) % 2
	for enemy in enemies:
		if not enemy.dead and enemy.state != Actor.State.BUBBLE and _rise(enemy, shot) < 30.0 and _near(shot, enemy, 6.0, 9.0):
			var prior := enemy.hp
			enemy.bubble()
			var affected := enemy.state == Actor.State.BUBBLE or enemy.dead or enemy.hp < prior
			itens_fx.contact(enemy, "bolhas", shot.x, affected, false, shot.get("bonus", false))
			_count_hit(enemy)
			expired = true
			break
	if expired:
		_pop_bubbles(shot.x, _ground_y(shot.z, shot.g) - shot.h, sprite.z_index, 3)
	return expired

func _tick_wave_shot(shot: Dictionary, sprite: Sprite2D, delta: float) -> void:
	shot.x += shot.vx * delta
	sprite.frame = int(shot.t * 8.0) % sprite.hframes
	sprite.flip_h = shot.vx < 0.0
	var swept: Dictionary = shot.hit
	for enemy in enemies:
		if enemy.can_be_hit() and not swept.has(enemy) and absf(enemy.world_x - float(shot.x)) < 26.0 + enemy.half_width:
			swept[enemy] = true
			_toy_hit(enemy, shot.x - signf(shot.vx) * 10.0, 5, 220.0, 170.0, "melt" if shot.water else "apart", shot.style_fx)

func _linked_hit(shot:Dictionary,enemy:Enemy,source:float)->void:
	var hp:=enemy.hp
	var damage:=coracao.judge(enemy,"arma",espelho.judge(enemy,"arma",shot.dmg))
	_toy_hit(enemy,source,damage,shot.knock,shot.lift,shot.kill,shot.style_fx,shot.dmg==3 and shot.link==player.serie.token)
	if enemy.hp<hp and shot.link==player.serie.token:
		player.serie.confirm(self,enemy,Vector2(enemy.world_x,enemy.feet_y()-enemy.height-enemy.body_height*.5))

func _tick_water(shot: Dictionary, sprite: Sprite2D, delta: float, expired: bool) -> bool:
	shot.x += shot.vx * delta
	shot.h += float(shot.get("vh", 0.0)) * delta
	sprite.frame = int(shot.t * 12.0) % 3
	sprite.flip_h = shot.vx < 0.0
	var jet: bool = shot.kind == "jato"
	if int(shot.t * 30.0) % 2 == 0:
		_add_fx("fx_drop", shot.x - signf(shot.vx) * 8.0, _ground_y(shot.z, shot.g) - shot.h + randf_range(-3.0, 3.0), sprite.z_index, {"life": 0.25, "vy": 30.0, "frame": 2})
		fx.back().node.hide()
	var wet: Dictionary = shot.hit
	# A água também abre caixa de brinde.
	for prop in props:
		if prop["hp"] > 0 and not wet.has(prop) and shot.h < 40.0 and absf(float(prop["x"]) - float(shot.x)) < 14.0 and absf(float(prop["z"]) - float(shot.z)) < 14.0:
			wet[prop] = true
			_crack_prop(prop, 2 if jet else 1)
			expired = not jet
	for enemy in enemies:
		var outside_height: bool = absf(_rise(enemy, shot) + enemy.body_height * 0.5 - float(shot.h)) > enemy.body_height * 0.5 + 12.0
		if enemy.can_be_hit() and not outside_height and not wet.has(enemy) and _near(shot, enemy, 14.0 if jet else 8.0, 14.0 if jet else 10.0):
			wet[enemy] = true
			if not shot.get("spent",false):
				shot.spent=true
				player.wear("agua")
			if shot.has("link"):
				_linked_hit(shot,enemy,shot.x-signf(shot.vx)*10.)
				if not jet:return true
			elif jet:
				_toy_hit(enemy, shot.x - signf(shot.vx) * 10.0, 3, 230.0, 110.0, "melt", shot.style_fx)
			else:
				_toy_hit(enemy, shot.x - signf(shot.vx) * 10.0, 1, 70.0, 0.0, "melt", shot.style_fx)
				expired = true
				break
	return expired

func _tick_scribble(shot: Dictionary, sprite: Sprite2D, delta: float, expired: bool) -> void:
	# O bicho rabiscado corre de um lado para o outro mordendo quem encontra.
	shot.x += shot.vx * delta
	if shot.x < cam_x + 12.0 or shot.x > cam_x + VIEW_W - 12.0:
		shot.x = clampf(shot.x, cam_x + 12.0, cam_x + VIEW_W - 12.0)
		shot.vx = -shot.vx
	sprite.frame = int(shot.t * 10.0) % 4
	sprite.flip_h = shot.vx < 0.0
	var seen: Dictionary = shot.hit
	for enemy in enemies:
		if enemy.can_be_hit() and _rise(enemy, shot) < 24.0 and _near(shot, enemy, 12.0, 12.0) and float(seen.get(enemy, -9.0)) < shot.t - 0.8:
			seen[enemy] = shot.t
			audio.sfx("mordida")
			_toy_hit(enemy, shot.x - signf(shot.vx) * 10.0, 2, 70.0, 170.0, "apart", shot.style_fx)
	if expired:
		_stars(shot.x, _ground_y(shot.z, shot.g) - 14.0, sprite.z_index, 8)
		audio.sfx("giz")

func _tick_duck(shot: Dictionary, sprite: Sprite2D, delta: float, expired: bool) -> void:
	var shadow: Sprite2D = shot.shadow
	if not shot.landed:
		shot.vy -= 900.0 * delta
		shot.h += shot.vy * delta
		var k := clampf(1.0 - shot.h / 230.0, 0.2, 1.0) * 2.2
		shadow.scale = Vector2(k, k) * Sheets.ART
		shadow.position = Sheets.snap(Vector2(shot.x, _ground_y(shot.z, shot.g)))
		shadow.z_index = _order(shot.z) - 1
		if shot.h <= 0.0:
			shot.h = 0.0
			shot.landed = true
			shot.t = 0.0
			shot.life = 0.9
			sprite.frame = 1
			audio.sfx("quack", 0.0)
			audio.sfx("explosao")
			shake = 3.0
			_strip("fx_slam", shot.x, _ground_y(shot.z, shot.g) - 12.0, sprite.z_index + 1, 16.0)
			_strip("fx_ring", shot.x, _ground_y(shot.z, shot.g) - 4.0, sprite.z_index - 2, 12.0)
			for enemy in enemies:
				if enemy.can_be_hit() and _near(shot, enemy, 40.0, 22.0):
					_toy_hit(enemy, shot.x, 5, 130.0, 190.0, "flat", shot.style_fx)
	else:
		sprite.frame = 1 if shot.t < 0.18 else 0
		sprite.modulate.a = clampf((shot.life - shot.t) / 0.25, 0.0, 1.0)
		shadow.modulate.a = sprite.modulate.a
	if expired:
		shadow.queue_free()

func _tick_yoyo(shot: Dictionary) -> void:
	# Cada alvo só pode ser puxado uma vez, na ida ou na volta.
	var hand := Vector2(player.world_x + player.facing * 10.0, player.feet_y() - player.height - 24.0)
	shot.x = player.world_x + shot.dir * (14.0 + sin(shot.t / shot.life * PI) * 118.0)
	shot.z = player.world_z
	shot.g = player.ground
	var seen: Dictionary = shot.hit
	for enemy in enemies:
		if enemy.can_be_hit() and not seen.has(enemy) and _rise(enemy, shot) < 30.0 and _near(shot, enemy, 8.0, 12.0):
			seen[enemy] = true
			var gap := maxf(absf(enemy.world_x - player.world_x) - 30.0, 0.0)
			_toy_hit(enemy, enemy.world_x + shot.dir * 10.0, 1, 0.0, 0.0, "", shot.style_fx)
			if not enemy.dead:
				enemy.stun(1.4)
				enemy.vx = -shot.dir * sqrt(1200.0 * gap)
	yoyo_line.visible = true
	yoyo_line.points = PackedVector2Array([hand, Vector2(shot.x, _ground_y(shot.z, shot.g) - shot.h)])
	yoyo_line.z_index = player.z_index + 1

## Linha do chão na tela; g é a altura do terreno naquele ponto.
func _ground_y(z: float, g: float = 0.0) -> float:
	return Actor.FRONT_Y - z * Actor.DEPTH - g

## Ordem de desenho: só a profundidade conta, nunca a altura.
func _order(z: float) -> int:
	return int(Actor.FRONT_Y - z * Actor.DEPTH)

# --- jeitos de sumir ---------------------------------------------------

func _on_outro_fx(e: Enemy, what: String) -> void:
	var x := e.world_x
	var mid := e.feet_y() - e.height - e.body_height * 0.5
	var z := e.z_index
	match what:
		"clang":
			coracao.on_clang()
		"blink":
			_strip("fx_boom", x, mid, z + 2, 14.0)
		"puddle":
			_strip("fx_poca", x, e.feet_y() - 3.0, z - 1, 5.0)
			_drops(x, e.feet_y() - 8.0, z, 4)
		"squash":
			audio.sfx("amassa")
			_strip("fx_dust", x - 10.0, e.feet_y() - 3.0, z + 1, 12.0)
			_strip("fx_dust", x + 10.0, e.feet_y() - 3.0, z + 1, 12.0)
			_stars(x, e.feet_y() - 8.0, z, 5)
		"head":
			_pieces(e)
			audio.sfx("desmonta")
		"paf":
			audio.sfx("gruda")
			shake = maxf(shake, 2.0)
			_strip("fx_slam", x, mid + 10.0, -4, 16.0)
			_drops(x, mid, -4, 6)
		"drip":
			_add_fx("fx_calda", x + randf_range(-8.0, 8.0), mid + 10.0, -4, {"fps": 6.0, "life": 0.5, "vy": 30.0, "g": 300.0})
		"confetti":
			audio.sfx("estouro")
			for i in 14:
				_add_fx("fx_confete", x, 10.0 - cam_y, 600, {"frame": i % 4, "life": 1.6, "vx": randf_range(-70.0, 70.0), "vy": randf_range(-40.0, 60.0), "g": 120.0})
		"bubble":
			audio.sfx("bolha")
		"pop":
			_pop_bubbles(x, mid, z, 6)
		"infect":
			audio.sfx("pega", 0.0)
			for o in enemies:
				if o != e and absf(o.world_x - x) < 80.0 and absf(o.world_z - e.world_z) < 30.0:
					o.dance(2.4)
		"note":
			_add_fx("fx_nota", x + randf_range(-12.0, 12.0), mid - 20.0, z + 2, {"frame": randi() % 3, "life": 0.9, "vy": -34.0, "vx": randf_range(-14.0, 14.0)})
		"hic":
			audio.sfx("soluco", 0.2)
			_add_fx("fx_bolhinha", x + e.facing * 6.0, mid - 12.0, z + 2, {"fps": 5.0, "life": 1.1, "vy": -40.0, "vx": randf_range(-12.0, 12.0)})
		"bandage":
			_add_fx("fx_curativo", x, mid - 6.0, z + 3, {"life": 1.0, "vy": -10.0})

func _pop_bubbles(x: float, y: float, z: int, n: int) -> void:
	audio.sfx("estouro", 0.2)
	for i in n:
		_add_fx("fx_bolhinha", x, y, z + 2, {"fps": 6.0, "life": 0.45, "vx": randf_range(-60.0, 60.0), "vy": randf_range(-70.0, 30.0)})

## O zumbi se desmonta em três pedaços, que depois se juntam de novo quando ele é curado.
func _pieces(e: Enemy) -> void:
	var m := Sheets.meta(e.sheet)
	var fw := float(m["w"])
	var fh := float(m["h"])
	var cell := Vector2((e.body.frame % int(m["cols"])) * fw, (e.body.frame / int(m["cols"])) * fh)
	var ox := fw - float(m["ox"]) if e.body.flip_h else float(m["ox"])
	var tall := e.body_height * Sheets.PX + 12.0
	var top := float(m["oy"]) - tall
	var parts := [
		[Rect2(ox - 26.0, top, 52.0, tall * 0.5), Vector2(e.away * 30.0, -230.0), 5.0],
		[Rect2(ox - 26.0, top + tall * 0.5, 26.0, tall * 0.5), Vector2(-70.0, -130.0), -7.0],
		[Rect2(ox, top + tall * 0.5, 26.0, tall * 0.5), Vector2(70.0, -150.0), 7.0]]
	for p in parts:
		var r: Rect2 = p[0]
		var s := Sprite2D.new()
		s.texture = e.body.texture
		s.region_enabled = true
		s.region_rect = Rect2(cell + r.position, r.size)
		s.flip_h = e.body.flip_h
		s.scale = Vector2(Sheets.ART, Sheets.ART)
		world.add_child(s)
		var at := e.position + (r.get_center() - Vector2(ox, float(m["oy"]))) * Sheets.ART
		var v: Vector2 = p[1]
		_track_fx(s, at.x, at.y, e.z_index + 1, {"life": 0.9, "vx": v.x, "vy": v.y, "g": 560.0, "rot": p[2], "floor": e.feet_y() - 6.0})
	_stars(e.world_x, e.feet_y() - e.body_height * 0.6, e.z_index, 6)
	_drops(e.world_x, e.feet_y() - e.body_height * 0.6, e.z_index, 5)

## Depois da cena de derrota: quem era visitante volta ao normal e sai correndo, feliz.
func _farewell(e: Enemy) -> void:
	if not e.cure_me:
		if e.death in ["fly", "melt", "flat", "fruit", ""]:
			_puff(e.world_x, e.feet_y() - 12.0, e.z_index, 4)
		if e.death == "fruit":
			_fruit_burst(e.world_x, e.feet_y() - e.height - 16.0, e.z_index)
		return
	var x := clampf(e.world_x, cam_x + 12.0, cam_x + VIEW_W - 12.0)
	var z := clampf(e.world_z, Actor.Z_MIN, Actor.Z_MAX)
	if e.death == "fruit":
		_fruit_burst(e.world_x, e.feet_y() - e.height - 16.0, e.z_index)
	var happy := Actor.new()
	happy.half_width = e.half_width
	world.add_child(happy)
	happy.build(e.kind, x, z)
	happy.ground = e.ground
	happy.facing = 1 if player.world_x > x else -1
	happy.play("cured")
	cured.append(happy)
	rescued += 1
	audio.say("outros", "b_curado", 0.5, 1.2)
	_puff(x, happy.feet_y() - 16.0, happy.z_index, 6)
	_add_fx("fx_heart", x, happy.feet_y() - e.body_height - 14.0, 500, {"fps": 5.0, "life": 1.3, "vy": -14.0})
	if e.bandage:
		_add_fx("fx_curativo", x, happy.feet_y() - e.body_height - 4.0, 501, {"life": 1.3, "vy": -8.0})

func _fruit_burst(x: float, y: float, z: int) -> void:
	_strip("fx_boom", x, y, z + 2, 14.0)
	for i in 2:
		_add_fx("frutas", x, y, z + 3, {"frame": i % 4, "life": 0.8, "vx": randf_range(-90.0, 90.0), "vy": randf_range(-170.0, -60.0), "g": 420.0})

func _tick_cured(delta: float) -> void:
	for a in cured.duplicate():
		a.anim_t += delta
		a.state_t += delta
		if a.anim == "cured" and a.state_t > 0.8:
			# Sai correndo pelo lado mais perto da tela.
			a.facing = 1 if a.world_x > cam_x + VIEW_W * 0.5 else -1
			a.play("crun")
		if a.anim == "crun":
			a.world_x += a.facing * 210.0 * delta
		a.sync_view()
		if a.world_x < cam_x - 30.0 or a.world_x > cam_x + VIEW_W + 30.0 or a.state_t > 3.5:
			a.queue_free()
			cured.erase(a)

func _flor_bites(e: Enemy) -> void:
	flor.bite_target = null
	if not e.can_be_hit() or absf(e.ground - flor.ground) > 20.0:
		return
	e.take_hit(flor.world_x, 1, 60.0, 0.0)
	last_enemy = e
	last_enemy_t = 2.0
	_strip("fx_hit", e.world_x, e.feet_y() - e.body_height * 0.4, e.z_index + 2, 26.0)
	audio.sfx("latido")

# --- caixas e itens ------------------------------------------------

## As caixas ficam no meio da calçada, com sombra: encostadas no fundo pareciam coladas na parede.
const PROP_Z := 37.0

func _add_prop(x: float, z: float, item: String) -> void:
	z = minf(z, PROP_Z)
	var s := Sheets.sprite("prop_caixa")
	var y := _ground_y(z)
	s.position = Sheets.snap(Vector2(x, y - 13.0))
	s.z_index = int(y)
	world.add_child(s)
	var sh := Sheets.sprite("shadow")
	sh.scale = Vector2(1.25, 1.1) * Sheets.ART
	sh.position = Sheets.snap(Vector2(x, y))
	sh.z_index = -4
	world.add_child(sh)
	s.tree_exiting.connect(sh.queue_free)
	props.append({"node": s, "x": x, "z": z, "hp": 2, "item": item})

func _hit_props() -> void:
	for p in props:
		if p["hp"] <= 0 or p in player.already_hit:
			continue
		var box := Rect2(float(p["x"]) - 12.0, -34.0, 24.0, 34.0)
		if absf(player.world_z - float(p["z"])) > 14.0 or not player.attack_box().intersects(box):
			continue
		player.already_hit.append(p)
		player.hit_confirm = true
		_crack_prop(p, 2 if player.move.get("heavy", false) else 1)

func _crack_prop(p: Dictionary, dmg: int) -> void:
	p["hp"] -= dmg
	var node: Sprite2D = p["node"]
	node.frame = 1 if p["hp"] > 0 else 2
	_impact(p["x"], node.position.y - 6.0, node.z_index, false, "quebra")
	if p["hp"] <= 0:
		score += 50
		var kind: String = p["item"]
		if kind == "sorte":
			kind = TOY_KINDS.pick_random()
		_add_item(kind, float(p["x"]) + 14.0, maxf(float(p["z"]) - 12.0, 2.0), 20.0)

func _add_item(kind: String, x: float, z: float, h: float) -> void:
	var s: Sprite2D
	if kind == "fruta":
		s = Sheets.sprite("frutas")
		s.frame = randi() % 4
	elif kind == "moeda":
		s = Sprite2D.new()
		s.texture = preload("res://assets/stage/moeda.png")
		s.hframes = 8
		s.scale = Vector2(Sheets.ART, Sheets.ART)
	elif kind == "maca":
		s = Sheets.sprite("item_maca")
	else:
		s = Sheets.sprite("brinquedos")
		s.frame = int(Player.TOYS[kind]["icon"])
		if kind in ["suco","escudo"]:
			s.modulate = Color("ff8d74") if kind == "suco" else Color("59ffe3")
	world.add_child(s)
	items.append({"g": player.ground if player.ground > 60.0 else 0.0, "node": s, "kind": kind, "x": x, "z": clampf(z, Actor.Z_MIN, Actor.Z_MAX), "h": h, "v": 130.0, "vx": randf_range(-40.0, 40.0) if kind in ["fruta", "moeda"] else 0.0, "t": 0.0})

func _tick_items(delta: float) -> void:
	for it in items.duplicate():
		if poco.flying and it["x"] < cam_x + 9.0:
			it["node"].queue_free()          # ficou para trás quando o balão subiu
			items.erase(it)
			continue
		it["t"] += delta
		it["v"] -= 500.0 * delta
		it["h"] += it["v"] * delta
		var up: float = it["g"] + it["h"]
		it["g"] = Terrain.surface(it["x"], it["z"], up)
		it["h"] = up - it["g"]
		if it["h"] <= 0.0:
			# Quica um pouquinho antes de parar.
			it["h"] = 0.0
			it["v"] = -it["v"] * 0.4 if it["v"] < -60.0 else 0.0
			it["vx"] *= 0.5
		it["x"] = clampf(it["x"] + it["vx"] * delta, cam_x + 8.0, maxf(cam_x + VIEW_W - 8.0, it["x"]))
		var d := Vector2(player.world_x - it["x"], player.world_z - it["z"])
		var alive := not player.dead and not player.gone
		# As frutas correm para a Isis quando ela chega perto.
		var flies: bool = it["kind"] in ["fruta", "moeda"]
		if flies and alive and it["t"] > 0.45:
			var pull := d.normalized() * minf(d.length(), (150.0 + it["t"] * 160.0) * delta)
			it["x"] += pull.x
			it["z"] += pull.y
		var node: Sprite2D = it["node"]
		var y := _ground_y(it["z"], it["g"])
		var bob := sin(it["t"] * 5.0) * 1.5 if not flies else 0.0
		if it["kind"] == "moeda":
			node.frame = int(clock * 10.0) % 8
		node.position = Sheets.snap(Vector2(it["x"], y - 8.0 - float(it["h"]) + bob))
		node.z_index = _order(it["z"])
		var close: bool = absf(d.x) < 14.0 and absf(d.y) < 11.0 and absf(up - player.ground - player.height - 8.0) < 34.0
		if close and alive and it["t"] > 0.3:
			_pick(it)
			node.queue_free()
			items.erase(it)
		elif flies and it["t"] > 12.0:
			node.queue_free()
			items.erase(it)

func _pick(it: Dictionary) -> void:
	if it.has("node"):
		itens_fx.pickup(it.kind,it.node.position)
	var kind: String = it["kind"]
	if kind == "moeda":
		earn(int(it["value"]))
		audio.sfx("moeda", 0.08, COIN_DB)
		return
	if kind == "fruta":
		var before := player.meter
		player.meter = mini(player.meter + int(it.get("value", 1)), Player.METER_MAX)
		score += 20
		audio.sfx("fruta", 0.12)
		if player.meter == Player.METER_MAX and before < Player.METER_MAX:
			audio.sfx("energia", 0.0)
			missoes.report(1,missoes.progress(1)+1)
			_show_banner("ENERGIA DAS FRUTAS CHEIA!")
		return
	score += 200
	audio.sfx("pega", 0.0)
	if kind == "maca":
		player.hp = mini(player.hp + 6, player.max_hp)
		_add_fx("fx_heart", player.world_x, player.feet_y() - 56.0, 500, {"fps": 5.0, "life": 1.0, "vy": -14.0})
	else:
		var grew := Colecao.collect(kind)
		if grew:
			itens_fx.rarity.promote(kind)
		player.give_toy(kind)
		audio.say("isis", "v_isis_pega", 0.8)
		var title := "ARMA " if Player.is_weapon(kind) else ""
		_show_banner(("SUBIU! " if grew else title)+str(Player.TOYS[kind]["name"])+" "+Colecao.label(kind))
		if grew:
			_stars(player.world_x,player.feet_y()-30,player.z_index,8)
			Save.store()

func _show_banner(text: String) -> void:
	banner = text
	banner_t = 2.2

# --- efeitos -----------------------------------------------------------

func _track_fx(s: Sprite2D, x: float, y: float, z: int, data: Dictionary) -> Dictionary:
	s.position = Sheets.snap(Vector2(x, y))
	s.z_index = z
	var f := {"node": s, "x": x, "y": y, "t": 0.0, "fps": 0.0, "life": 1.0, "vx": 0.0, "vy": 0.0, "g": 0.0, "rot": 0.0, "floor": INF}
	f.merge(data, true)
	if f.has("frame"):
		s.frame = int(f["frame"])
	fx.append(f)
	return f

func _add_fx(sheet: String, x: float, y: float, z: int, data: Dictionary) -> Dictionary:
	var s := Sheets.sprite(sheet)
	world.add_child(s)
	return _track_fx(s, x, y, z, data)

func _strip(sheet: String, x: float, y: float, z: int, fps: float) -> void:
	_add_fx(sheet, x, y, z, {"fps": fps, "life": float(Sheets.meta(sheet)["cols"]) / fps})

## Enfeites (gotas e estrelas) têm teto: com a tela cheia de efeitos, os novos não nascem.
const FX_BUDGET := 26

func _drops(x: float, y: float, z: int, n: int) -> void:
	for i in n:
		if fx.size() >= FX_BUDGET:
			return
		_add_fx("fx_drop", x, y, z + 1, {"fps": 5.0, "life": randf_range(0.35, 0.6), "vx": randf_range(-80.0, 80.0), "vy": randf_range(-120.0, -20.0), "g": 420.0})

func _stars(x: float, y: float, z: int, n: int) -> void:
	for i in (n + 1) / 2:
		if fx.size() >= FX_BUDGET:
			return
		_add_fx("fx_star", x, y, z + 1, {"fps": randf_range(4.0, 6.0), "life": randf_range(0.4, 0.7), "vx": randf_range(-90.0, 90.0), "vy": randf_range(-150.0, -40.0), "g": 260.0})

func _puff(x: float, y: float, z: int, stars: int) -> void:
	audio.sfx("cura", 0.1)
	_strip("fx_boom", x, y, z + 2, 14.0)
	_stars(x, y, z, stars)

func _tick_fx(delta: float) -> void:
	contatos.advance(delta,mode==Mode.PLAY)
	itens_fx.advance(delta,mode==Mode.PLAY)
	for f in fx.duplicate():
		f["t"] += delta
		var node: Sprite2D = f["node"]
		if f["t"] >= f["life"]:
			node.queue_free()
			fx.erase(f)
			continue
		f["vy"] += f["g"] * delta
		f["x"] += f["vx"] * delta
		f["y"] += f["vy"] * delta
		if f["y"] > f["floor"]:
			# Pedaço que bate no chão quica e vai parando.
			f["y"] = f["floor"]
			f["vy"] = -f["vy"] * 0.35
			f["vx"] *= 0.5
			f["rot"] *= 0.4
		node.position = Sheets.snap(Vector2(f["x"], f["y"]))
		node.rotation += f["rot"] * delta
		if f["fps"] > 0.0:
			node.frame = int(f["t"] * f["fps"]) % node.hframes
		if f["life"] - f["t"] < 0.15:
			node.modulate.a = (f["life"] - f["t"]) / 0.15

func _update_camera(delta: float) -> void:
	if not locked and not trilho.active and not poco.flying and not espelho.busy() and not torre.busy() and not coracao.busy():
		# Dê espaço à frente das plataformas sem afastar a câmera por frações de pixel.
		var lead := 0.0
		if not Settings.still_camera and not trem.active():
			lead = 15.0*smoothstep(18.0,72.0,player.vel.x)
		var target := clampf(player.world_x - 124.0 + lead, 0.0, Stage.WIDTH - VIEW_W)
		if wave < Stage.WAVES.size():
			target = minf(target, float(Stage.WAVES[wave]["cam"]))
		if wave == 4 and not trilho.over:
			target = minf(target, Stage.RIDE_X - 170.0)
		if wave == 5 and not poco.landed:
			target = minf(target, Stage.SHAFT_CAM + 191.0)
		if trem.active():
			target = trem.camera(target, delta)
		if wave == 11 and not scene_done.has("virada"):
			target = cam_x
		# A tarefa que falta nunca fica para trás.
		for t in tasks:
			if not t["done"] and t["set"] == "carrossel":
				target = minf(target, float(t["x"]) - 60.0)
		# A câmera só avança, como nos fliperamas, e alcança a Isis com suavidade.
		if target > cam_x:
			cam_x = minf(lerpf(cam_x, target, minf(1.0, delta * 5.0)) + 4.0 * delta, target)
	var up := 0.0
	if poco.climbing or poco.at_top or poco.flying:
		var foot := player.ground + player.height
		if player.height <= 0.0:
			cam_foot = player.ground
		else:
			cam_foot = clampf(cam_foot, foot - 52.0, foot)
		up = maxf((Terrain.base if poco.flying else cam_foot) - 14.0, 0.0)
	if not Settings.still_camera and not poco.climbing and not poco.at_top and not poco.flying and not trem.active() and not torre.busy() and not coracao.busy() and not trilho.active:
		var head := player.feet_y() - player.height - player.body_height
		up = clampf(40.0-head,0.0,30.0)
	if trem.lift >= 0.0 and not trem.over:
		up = maxf(player.ground - 6.0, 0.0)
	cam_y = lerpf(cam_y, up, minf(1.0, delta * (6.0 if poco.flying else 3.5)))
	if absf(cam_y - up) < 0.3:
		cam_y = up
	shake = maxf(shake - delta * 14.0, 0.0)
	shake_lado = 0.0 if Settings.still_camera else maxf(shake_lado - delta * 14.0, 0.0)
	# O tremor é curto. Na vertical só mexe para baixo e nas pontas do percurso não vai
	# para o lado de fora, para nunca mostrar a borda do cenário.
	var lado := 1.0 if Engine.get_physics_frames() % 4 < 2 else -1.0
	var jolt := Vector2(roundf(shake_lado) * lado, roundf(randf_range(0.0, shake * 0.6))) * Sheets.ART
	jolt.x = clampf(jolt.x, minf(cam_x - Stage.WIDTH + VIEW_W, 0.0), maxf(cam_x, 0.0))
	if Settings.still_camera:
		jolt = Vector2.ZERO
	refresh_framing()
	var cam := Vector2(cam_x,cam_y)
	# O conjunto de cada camada avança por pixels físicos inteiros. Manter os
	# blocos unidos evita frestas entre peças vizinhas com escala fracionária.
	var win := get_window()
	var out_scale := win.get_stretch_transform().get_scale() if win.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS else Vector2.ONE
	var tilt := torre.lean if torre != null else 0.0
	var origin := Vector2(-cam.x, cam.y - tilt * (cam.x + VIEW_W * 0.5)) + jolt
	world.transform = Transform2D(Vector2(1.0, tilt), Vector2(0.0, 1.0), _pixel_origin(origin, out_scale))
	for l in layers:
		var layer := l["node"] as Node2D
		layer.position.x = _pixel_origin(Vector2(-cam.x * float(l["k"]),0.0),out_scale).x
	_visible_gears()
	# Os canos pendurados bem na frente são dos bastidores; nos outros lugares pareciam manchas.
	front.self_modulate.a = 0.0 if mode == Mode.TITLE else 1.0 - smoothstep(2250.0, 2500.0, cam_x)
	espelho.draw()

func _pixel_origin(origin: Vector2, output: Vector2) -> Vector2:
	if output.x <= 0.0 or output.y <= 0.0:
		return origin
	return (((position + origin * scale) * output).round() / output - position) / scale

## Coordenadas visíveis em unidades do parque, relativas à câmera lógica.
## O passo da física e os limites de combate continuam independentes do zoom.
func refresh_framing(stage_width: float = Stage.WIDTH) -> void:
	view_ratio = Settings.WIDE_RATIO if Settings.wide_view and mode != Mode.TITLE else 1.0
	var width := VIEW_W / view_ratio
	var extra := width - VIEW_W
	view_left = clampf(cam_x - extra * 0.5, 0.0, stage_width - width) - cam_x
	view_right = view_left + width
	view_top = 180.0 - 180.0 / view_ratio
	scale = Vector2.ONE * (Sheets.PX * view_ratio)
	position = Vector2(-view_left,-view_top) * scale
	frame_scenery()


# --- terreno alto, tarefas, moedas e estrelas ------------------------------

func _build_course() -> void:
	for p: Array in Stage.PLATS:
		var d := add_platform(p[0], p[1], p[2], p[3])
		if p.size() > 4:
			set_mover(d, p[4])
	for t: Array in Stage.TASKS:
		add_task(t[0], t[1], t[2], t[3], t[4])
		if t.size() > 5:
			tasks[-1]["plat"] = Terrain.plats[t[5]]
	for c: Array in Stage.COINS:
		add_coins(c[0], c[1], c[2], c[3], c[4], c[5])
	for s: Array in Stage.STARS:
		add_star(s[0], s[1], s[2])
	lantern = _picture("lanterna", world)
	lantern.hframes = 3
	lantern.position = Sheets.snap(Vector2(Stage.LANTERN[0] - 13.0, _ground_y(Stage.LANTERN[1]) - 38.0))
	lantern.z_index = _order(Stage.LANTERN[1])
	conveyor=Node2D.new()
	conveyor.z_index=-6
	conveyor.hide()
	conveyor.draw.connect(_draw_conveyor)
	world.add_child(conveyor)

## A correia dentada acompanha a chapa metálica ao fundo da pista.
## Os elos se deslocam na mesma velocidade que os atores sobre o piso.
func _draw_conveyor()->void:
	var start:=floorf(view_left)-12.
	var end:=ceilf(view_right)+12.
	conveyor.draw_rect(Rect2(start,-2,end-start,5),Color("18132f"))
	for i in range(floori(start/12),ceili(end/12)):
		var x:=snappedf(i*12.+fposmod(belt_run,12.),Sheets.ART)
		conveyor.draw_rect(Rect2(x,-1,10,3),Color("674158"))
		conveyor.draw_rect(Rect2(x,-1,9,1),Color("ca7850"))
		conveyor.draw_rect(Rect2(x+2,0,2,1),Color("ffd67c"))

func add_platform(kind: String, x: float, z: float, foot: float) -> Dictionary:
	var p := Terrain.add(kind, x, z, foot)
	p["node"] = _picture("plat_" + kind if kind != "cesto" else "cesto", world)
	if kind != "cesto":
		place_platform(p)
		var rear:=Vector2(x,_ground_y(z+float(p.d),p.top))
		preload("res://scripts/piso.gd").install(p,p.node,rear-p.node.position)
	return p

## Folga do desenho abaixo do pé e de cada lado da peça, em px do jogo (as mesmas de tools/fase32.py, divididas por 1,5).
const PLAT_DROP := {"tampa": 36.0, "engrenagem": 24.0}
const PLAT_SIDE := {"pudim": 12.0}

func place_platform(p: Dictionary) -> void:
	var n: Sprite2D = p["node"]
	var kind: String = p["kind"]
	n.position = Sheets.snap(Vector2(float(p["x"]) - float(PLAT_SIDE.get(kind, 4.0)), _ground_y(p["z"], p["foot"]) + float(PLAT_DROP.get(kind, 12.0)) - n.texture.get_height() * Sheets.ART))
	n.z_index = _order(float(p["z"]) + float(p["d"])) - 1

## Peça que vai e volta: [eixo, quanto anda para cada lado, segundos da volta]. O pinhão dela anda num trilho de
## dentes parado, preso na parede, para ninguém achar que ela flutua no nada.
func set_mover(p: Dictionary, move: Array) -> void:
	p["move"] = move
	var file := "guia_%s%d" % [move[0], int(move[1])]
	if p["kind"] != "engrenagem" or not ResourceLoader.exists("res://assets/stage/%s.png" % file):
		return
	var rail := _picture(file, world)
	var mid := float(p["x"]) + float(p["w"]) * 0.5
	var deep := float(p["z"]) + float(p["d"]) * 0.5
	var size := Vector2(rail.texture.get_size()) * Sheets.ART
	if move[0] == "x":
		# Os dentes ficam logo abaixo do pinhão, que tem o centro 15 abaixo do pé da peça e raio 12,5.
		rail.position = Sheets.snap(Vector2(mid - size.x * 0.5, _ground_y(deep, float(p["foot"]) - 27.5) - 10.0))
	else:
		# De pé, ao lado do pinhão: vai do ponto mais baixo ao mais alto do passeio.
		rail.position = Sheets.snap(Vector2(mid + 2.0, _ground_y(deep, float(p["foot"]) - 15.0) - size.y * 0.5))
	rail.z_index = _order(float(p["z"]) + float(p["d"])) - 2
	p["rail"] = rail

func _tick_platforms(_delta: float) -> void:
	for p in Terrain.plats:
		if not p.has("move") or absf(float(p["x"]) - cam_x - 160.0) > 400.0:
			continue
		var m: Array = p["move"]
		var off := sin(clock * TAU / float(m[2])) * float(m[1])
		var home: Vector2 = p["home"]
		if m[0] == "x":
			p["dx"] = home.x + off - float(p["x"])
			p["x"] = home.x + off
		else:
			p["foot"] = home.y + off
			p["top"] = home.y + off + float(Terrain.KINDS[p["kind"]][2])
		place_platform(p)

var percurso_flor := preload("res://scripts/percurso_flor.gd").new()

func _tick_flor(delta: float) -> void:
	percurso_flor.step(self,delta)

func _on_dodge() -> void:
	audio.sfx("vento")
	_strip("fx_dust", player.world_x, player.feet_y() - 3.0, player.z_index - 1, 14.0)
	# Manter o mesmo orçamento de efeitos (e portanto o mesmo RNG).
	if player.sheet == "isis" and not player.riding and player.grow == 1.0:
		fx.back().node.hide()

func add_task(set_name: String, kind: String, x: float, z: float, h: float) -> void:
	var n := _picture(kind, world)
	n.hframes = 4
	tasks.append({"set": set_name, "kind": kind, "node": n, "x": x, "z": z, "h": h, "done": false, "t": 0.0})
	_place_task(tasks[-1])

func _place_task(t: Dictionary) -> void:
	if t.has("plat"):
		t["h"] = t["plat"]["top"]
	var n: Sprite2D = t["node"]
	n.position = Sheets.snap(Vector2(float(t["x"]) - 16.0, _ground_y(t["z"], t["h"]) - 34.0))
	n.z_index = _order(t["z"])

func tasks_total(set_name: String) -> int:
	if set_name == "disfarce":
		return 3
	if set_name in ["caixinha", "corda", "espelho", "elevador"]:
		return {"elevador": CenaTorre.FLOORS, "caixinha": 3, "corda": 6, "espelho": 1}[set_name]
	return tasks.filter(func(t: Dictionary) -> bool: return t["set"] == set_name).size()

func tasks_done(set_name: String) -> int:
	if set_name == "disfarce":
		return 3 - espelho.hidden_left()
	if set_name in ["caixinha", "corda", "espelho", "elevador"]:
		return {"elevador": torre.floor_now(), "caixinha": achados.got, "corda": int(achados.t / CenaAchados.DEFENSE * 6.0), "espelho": 0}[set_name]
	return tasks.filter(func(t: Dictionary) -> bool: return t["set"] == set_name and t["done"]).size()

## anchor: peça que leva a moeda junto (o cesto do balão).
func add_coins(x: float, z: float, h: float, n: int, gap: float, arc: float, anchor: Dictionary = {}) -> void:
	for i in n:
		var up := h + sin(PI * (i + 0.5) / n) * arc
		_add_pickup(coins, "moeda", 8, x + i * gap, z, up, anchor)

func add_star(x: float, z: float, h: float, anchor: Dictionary = {}) -> void:
	_add_pickup(stars, "estrela", 6, x, z, h, anchor)
	# Quatro atalhos da campanha, inclusive as duas coletas distintas da torre.
	stars.back().light_id = 10 if not anchor.is_empty() else (3 if x == 1862.0 else (9 if x == CenaPoco.X+330 else 6))

func _add_pickup(list: Array[Dictionary], file: String, frames: int, x: float, z: float, h: float, anchor: Dictionary) -> void:
	var n := _picture(file, world)
	n.hframes = frames
	n.visible = false
	var d := {"node": n, "x": x, "z": z, "h": h, "plat": anchor, "t": 0.0}
	if not anchor.is_empty():
		d["x"] = x - float(anchor["x"])
		d["h"] = h - float(anchor["top"]) if h >= float(anchor["top"]) else h
	list.append(d)

## Mexe só no que está perto da tela. Devolve o que a Isis acabou de pegar.
func _sweep(list: Array[Dictionary], half: Vector2, fps: float, reach: float) -> Array[Dictionary]:
	var got: Array[Dictionary] = []
	for d in list:
		var on: bool = not d["plat"].is_empty()
		var x: float = d["x"] + (d["plat"]["x"] if on else 0.0)
		var h: float = d["h"] + (d["plat"]["top"] if on else 0.0)
		var n: Sprite2D = d["node"]
		d["t"] += 1.0 / 60.0
		if d.has("light_id") and d.light_id in Save.data.luzes:
			d.lost = true
			continue
		n.visible = x >= cam_x + view_left - 30.0 and x <= cam_x + view_right + 30.0
		if x < cam_x - 60.0 or (on and d["t"] > 14.0):
			d["lost"] = true
			continue
		if not n.visible:
			continue
		n.frame = int(clock * fps) % n.hframes
		n.position = Sheets.snap(Vector2(x, _ground_y(d["z"], h) - 9.0 + sin(clock * 3.0 + x * 0.05) * 1.5) - half)
		n.z_index = _order(d["z"])
		var dy := h - player.ground - player.height
		if not player.gone and not player.dead and absf(x - player.world_x) < reach and absf(float(d["z"]) - player.world_z) < reach + 3.0 and dy > -18.0 and dy < 44.0:
			d["at"] = Vector2(x, _ground_y(d["z"], h) - 9.0)
			got.append(d)
	for i in range(list.size() - 1, -1, -1):
		if list[i].has("lost") or list[i].has("at"):
			(list[i]["node"] as Node).queue_free()
			list.remove_at(i)
	return got

const COIN_DB := -3.0

func _collect_star(id: int) -> bool:
	if id not in Stage.STAR_IDS or id in Save.data.luzes:
		return false
	var place:=id/3
	var first:bool=place not in Save.data.secrets
	if first:
		Save.data.secrets.append(place)
	Save.data.luzes.append(id)
	star_count=Stage.campaign_stars()
	earn(25 if first else 10)
	if not Save.data.run.is_empty():
		Save.data.run.stars=Save.data.luzes.size()
	Save.store()
	return true

func _tick_course(delta: float) -> void:
	coin_pop = maxf(coin_pop - delta, 0.0)
	for d in _sweep(coins, Vector2(8, 8), 10.0, 14.0):
		earn(1)
		score += 30
		audio.sfx("moeda", 0.08, COIN_DB)
		if fx.size() < FX_BUDGET:
			_add_fx("fx_star", d["at"].x, d["at"].y, 500, {"fps": 8.0, "life": 0.35, "vy": -40.0})
	for d in _sweep(stars, Vector2(13, 12), 7.0, 17.0):
		if not _collect_star(d.light_id):
			continue
		score += 1000
		audio.sfx("estrela", 0.0)
		_strip("fx_ring", d["at"].x, d["at"].y + 8.0, 499, 10.0)
		_stars(d["at"].x, d["at"].y, 500, 8)
		_show_banner("ESTRELA DE LUZ %d DE %d" % [star_count, Stage.STAR_TOTAL])
		if not trilho.active and player.height <= 0.0:
			start_talk_once("estrela", Stage.STAR_TALK)
	for t in tasks:
		if absf(float(t["x"]) - cam_x - 160.0) < 260.0:
			_tick_task(t, delta)
	if goal.is_empty() and cam_x > 1150.0 and cam_x < 1880.0 and tasks_done("carrossel") < tasks_total("carrossel"):
		goal = {"set": "carrossel"}
		_show_banner("BATA NAS ALAVANCAS PARA TRAVAR AS ENGRENAGENS")
	if goal.is_empty() and wave == 5 and locked and espelho.hidden_left() > 0:
		goal = {"set": "disfarce"}
	# A lanterna da mamãe acende quando as duas chegam perto.
	if lantern != null and wave >= 1 and not locked:
		var near := absf(player.world_x - Stage.LANTERN[0]) < 60.0
		if near and not "lanterna" in talked and player.height <= 0.0:
			lantern.frame = 1
			audio.sfx("energia", 0.0)
			start_talk_once("lanterna", Stage.LANTERN_TALK)
	if "lanterna" in talked:
		lantern.frame = 1 + int(clock * 2.0) % 2

func _tick_task(t: Dictionary, delta: float) -> void:
	_place_task(t)
	var n: Sprite2D = t["node"]
	if t["done"]:
		t["t"] += delta
		n.frame = mini(1 + int(t["t"] * 10.0), 3)
		return
	var box := Rect2(float(t["x"]) - 14.0, -float(t["h"]) - 38.0, 28.0, 38.0)
	var hit := player.attack_active() and absf(player.world_z - float(t["z"])) <= 15.0 and player.attack_box().intersects(box)
	# Água, onda e os outros brinquedos também servem.
	for s in shots:
		var up: float = float(s["g"]) + float(s["h"]) - float(t["h"])
		hit = hit or (absf(float(s["x"]) - float(t["x"])) < 18.0 and absf(float(s["z"]) - float(t["z"])) < 16.0 and up > -6.0 and up < 46.0)
	if not hit:
		return
	t["done"] = true
	player.hit_confirm = true
	score += 300
	_impact(t["x"], _ground_y(t["z"], t["h"]) - 20.0, _order(t["z"]), true, "marreta")
	audio.sfx("energia", 0.0)
	var set_name: String = t["set"]
	var done := tasks_done(set_name)
	var total := tasks_total(set_name)
	if set_name == "poco":
		poco.calm_down()
	if done < total:
		_show_banner("%s %d DE %d" % ["ALAVANCA" if t["kind"] == "alavanca" else "VÁLVULA", done, total])
		return
	_show_banner(Stage.GOALS[set_name][1])
	score += 1500
	goal = {}
	add_coins(float(t["x"]) - 50.0, 40.0, float(t["h"]), 5, 18.0, 26.0)

func start_talk_once(key: String, lines: Array) -> void:
	if key in talked or mode != Mode.PLAY:
		return
	talked.append(key)
	_start_talk(lines, func() -> void: _set_mode(Mode.PLAY))

func start_shaft() -> void:
	poco.start()

# --- arena da Dona Manivela ----------------------------------------------

## Da segunda fase em diante o chão vira esteira, e o sentido troca a cada quatro segundos.
func _tick_belt(delta: float) -> void:
	var b := boss()
	var on := b != null and b.kind == "manivela" and b.phase >= 1
	belt = move_toward(belt, (26.0 if fmod(clock, 8.0) < 4.0 else -26.0) if on else 0.0, 60.0 * delta)
	conveyor.visible=absf(belt)>2.
	if conveyor.visible:
		conveyor.position=Sheets.snap(Vector2(cam_x,_ground_y(Actor.Z_MAX)-2))
		conveyor.queue_redraw()
	belt_run += belt * delta
	if absf(belt) <= 2.0:
		return
	if player.height <= 0.0 and player.ground <= 0.0 and not player.gone:
		player.world_x += belt * delta
	for e in enemies:
		if e.height <= 0.0 and e.ground <= 0.0 and not e.dead:
			e.world_x += belt * delta

var belt_run: float = 0.0

## Cavalos do carrossel se soltam e atravessam a arena por três faixas, sempre com uma livre.
func _stampede() -> void:
	var free := randi() % 4
	var side := 1.0 if player.world_x < cam_x + VIEW_W * 0.5 else -1.0
	var k := 0
	for lane in 4:
		if lane == free:
			continue
		var z := 9.0 + lane * 12.0
		var mark := Polygon2D.new()
		mark.polygon = PackedVector2Array([Vector2(0, -4), Vector2(VIEW_W, -4), Vector2(VIEW_W, 4), Vector2(0, 4)])
		mark.color = Color(0.95, 0.3, 0.3, 0.0)
		mark.position = Vector2(cam_x, _ground_y(z))
		mark.z_index = -6
		world.add_child(mark)
		var n := _picture("corcel" if k % 2 == 0 else "corcel2", world)
		n.hframes = 6
		n.flip_h = side < 0.0
		n.visible = false
		runners.append({"node": n, "mark": mark, "z": z, "x": cam_x - 40.0 if side > 0.0 else cam_x + VIEW_W + 40.0, "vx": side * 240.0, "wait": _warning_time(1.2 + k * 0.45), "hit": false})
		k += 1

func _tick_runners(delta: float) -> void:
	for r in runners.duplicate():
		var n: Sprite2D = r["node"]
		var mark: Polygon2D = r["mark"]
		r["wait"] -= delta
		if r["wait"] > 0.0:
			# O aviso aparece devagar no chão, sem piscar.
			mark.color.a = move_toward(mark.color.a, 0.4, delta * 0.6)
			continue
		mark.color.a = move_toward(mark.color.a, 0.0, delta * 0.8)
		if not n.visible:
			n.visible = true
			audio.sfx("vento_forte")
		r["x"] += r["vx"] * delta
		n.frame = int(clock * 14.0) % 6
		n.position = Sheets.snap(Vector2(r["x"] - 36.0, _ground_y(r["z"]) - 54.0))
		n.z_index = _order(r["z"])
		if not r["hit"] and player.can_be_hit() and absf(player.world_x - float(r["x"])) < 22.0 and absf(player.world_z - float(r["z"])) < 8.0 and player.ground + player.height < 26.0:
			r["hit"] = true
			_hurt_player(float(r["x"]) - signf(r["vx"]) * 10.0, {"dmg": 2, "knock": 150.0, "lift": 150.0, "sound": "marreta", "heavy": true})
		if r["x"] < cam_x - 80.0 or r["x"] > cam_x + VIEW_W + 80.0:
			n.queue_free()
			mark.queue_free()
			runners.erase(r)

## Prolonga a estrutura acima do teto sem deslocar o piso ou seus pontos de colisão.
func extend_roof(panel: Sprite2D, rows: int) -> Sprite2D:
	var strip:=Sprite2D.new()
	strip.name="Cornija"
	strip.centered=false
	strip.texture=panel.texture
	strip.region_enabled=true
	strip.region_rect=Rect2(0,0,panel.texture.get_width(),rows)
	strip.flip_v=true
	strip.scale.y=34.0/rows
	strip.position.y=-34.0
	strip.use_parent_material=true
	panel.add_child(strip)
	return strip

## Na subida do balão a câmera vê além da última linha do céu original.
## Pontos fixos, sem consumir o gerador aleatório dos combates.
func _draw_high_stars() -> void:
	# A lua pertence ao céu, atrás das placas e construções do parque.
	var moon_x:=fposmod(470.0-night.region_rect.position.x+96,960)-96
	if moon_x<night.region_rect.size.x+96:
		preload("res://scripts/atmosfera.gd").moon(high_stars,Vector2(moon_x,28))
	for i in 83:
		var pos:=Vector2((i*167+i*i*7)%547,-1-(i*29+i*i*3)%73)
		var light:=Color("60548f") if i%3 else Color("413869")
		if i%11==0:
			high_stars.draw_rect(Rect2(pos-Vector2(2,0),Vector2(5,1)),light)
			high_stars.draw_rect(Rect2(pos-Vector2(0,2),Vector2(1,5)),light)
			light=Color("fcdda6")
		high_stars.draw_rect(Rect2(pos,Vector2.ONE),light)

func frame_scenery() -> void:
	var left:=floorf(view_left*Sheets.PX)
	var width:=ceilf(view_right*Sheets.PX)-left
	var cam:=Sheets.snap(Vector2(cam_x,cam_y))
	front.region_rect=Rect2(roundf(cam.x*Sheets.PX*1.5)+left,0,width,96)
	front.position=Vector2(left*Sheets.ART,cam.y+view_top)
	var sky_x:=roundf(cam.x*Sheets.PX*0.06)+left+162.0
	if night.region_rect.position.x!=sky_x or night.region_rect.size.x!=width:
		night.region_rect=Rect2(sky_x,0,width,270)
		high_stars.queue_redraw()
	night.position=Vector2(left*Sheets.ART,roundf(cam.y*0.1*Sheets.PX)*Sheets.ART+view_top)
	night_top.scale=Vector2.ONE/view_ratio
	night_top.position=Vector2(view_left,view_top)
	# A brasa é um gradiente sem objetos. Acompanha o horizonte do fundo.
	ember.position=night_top.position
	ember.scale=Vector2.ONE*Sheets.ART/view_ratio
