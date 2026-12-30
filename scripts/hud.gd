class_name Hud
extends Control
## Desenha título, barras, frutas, brinquedo, falas e telas finais com a fonte própria. Tela de 480x270.

const CREAM := Color("fff4d7")
const GOLD := Color("ffcd61")
const CORAL := Color("ff686d")
const TEAL := Color("73ebcb")
const PINK := Color("f179ae")
const INK := Color("211631")
const W := 480.0
const H := 270.0

var game: Node2D
var portraits: Texture2D
var arrow: Texture2D
var fruits: Texture2D
var toys: Texture2D
var back: Texture2D
var logo: Texture2D
var coin: Texture2D
var star: Texture2D
var factory: Texture2D
var factory_window: Texture2D
var clock: float = 0.0
var badge
var gear:=preload("res://scripts/equipamento.gd").new()

## A lua impressa cruza o O do título. Separamos a faixa no carregamento
## para que o céu da bilheteria possa ter sua própria lua.
func _letreiro()->Texture2D:
	var original:=Sheets.texture("logo")
	if original.get_size()!=Vector2(300,104):return original
	var art:=original.get_image()
	if art==null:return original
	if art.is_compressed() and art.decompress()!=OK:return original
	for box in [Rect2i(200,0,56,9),Rect2i(207,17,10,15),Rect2i(217,19,1,2),
			Rect2i(207,47,49,15),Rect2i(216,45,4,2),Rect2i(249,59,51,34)]:
		art.fill_rect(box,Color.TRANSPARENT)
	for y in range(40,47):
		art.fill_rect(Rect2i(219,y,1+(y-40)*2,1),Color.TRANSPARENT)
	return ImageTexture.create_from_image(art)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portraits = Sheets.texture("portraits")
	arrow = Sheets.texture("ui_vai")
	fruits = Sheets.texture("frutas")
	toys = Sheets.texture("brinquedos")
	back = Sheets.texture("costas")
	logo = _letreiro()
	coin = load("res://assets/stage/moeda.png")
	star = load("res://assets/stage/estrela.png")
	factory = load("res://assets/stage/fabrica.png")
	factory_window = load("res://assets/stage/fabrica_janela.png")
	telas = Telas.new(self)
	badge=preload("res://scripts/medalhao.gd").new(self)

## Vida e pontos com reação: um rastro claro mostra o dano que acabou de entrar e o placar dá um pulinho.
var hp_trail: float = 1.0
var boss_trail: float = 1.0
var score_seen: int = 0
var score_pop: float = 0.0
var hurt_pop: float = 0.0
var hp_seen: int = 0

func _process(delta: float) -> void:
	clock += delta
	curtain = maxf(curtain - delta * 1.4, 0.0)
	if game == null or game.player == null:
		return
	telas.tick(delta)
	badge.tick(delta)
	var ratio: float = float(game.player.hp) / float(game.player.max_hp)
	if game.player.hp < hp_seen:
		hurt_pop = 0.35
	hp_seen = game.player.hp
	hp_trail = ratio if ratio > hp_trail else move_toward(hp_trail, ratio, delta * 0.45)
	if game.score != score_seen:
		score_pop = 0.25 if game.score > score_seen else 0.0
		score_seen = game.score
	score_pop = maxf(score_pop - delta, 0.0)
	hurt_pop = maxf(hurt_pop - delta, 0.0)
	var b: Enemy = game.boss()
	var br: float = float(b.hp) / float(b.max_hp) if b != null else 1.0
	boss_trail = br if br > boss_trail else move_toward(boss_trail, br, delta * 0.3)

# --- pausa: volume e controle ---------------------------------------------

const MENU := ["CONTINUAR", "MÚSICA", "EFEITOS", "VOZES", "CONFIGURAR CONTROLE", "CONTROLE PADRÃO", "DIFICULDADE", "CÂMERA", "SALVAR JOGO", "VOLTAR AO MENU", "SAIR DO JOGO"]
## Ordem em que a configuração pede os botões, com o nome mostrado na tela.
const REMAP := [["attack", "GOLPE MÉDIO"], ["strong", "GOLPE FORTE"], ["jump", "PULAR"], ["toy", "BRINQUEDO"], ["special", "ESPECIAL"], ["run", "ESQUIVAR E CORRER"], ["pause", "PAUSA"]]

var save_result := ""
var menu_i: int = 0
## Durante a partida a pausa começa curta, só com o que uma criança usa. "Mais opções" abre o resto.
var menu_more := false
const MORE := -1
const SIMPLE := [0, 1, 2, 9, MORE]

func _simple() -> bool:
	return game.mode != 0 and not menu_more

## Linhas que aparecem agora, na ordem da tela.
func _shown() -> Array[int]:
	var list: Array[int] = []
	list.assign(SIMPLE if _simple() else range(_rows()))
	return list

func _step_row(step: int) -> void:
	var list := _shown()
	menu_i = list[posmod(maxi(list.find(menu_i), 0) + step, list.size())]
## Linhas da pausa no quadro atual, para o mouse: [retângulo, índice em MENU].
var menu_hot: Array = []
var remap_i: int = -1
var remap_new: Dictionary = {}

func open_menu() -> void:
	game.cancel_strong()
	save_result = ""
	menu_hot.clear()
	menu_i = 0
	menu_more = false
	remap_i = -1
	queue_redraw()

func _close_menu() -> void:
	if game.mode == 0:
		game.audio.stop_preview()
	Settings.save()
	get_tree().paused = false

## Menu principal, loja e mapa (ver Telas).
var telas: Telas
## Cortina que abre devagar quando a partida começa no meio da fase.
var curtain: float = 0.0

var held: Dictionary = {}

## Botão apertado agora. O analógico manda muitos eventos seguidos; só o primeiro conta.
func pressed(event: InputEvent, action: String) -> bool:
	if not event is InputEventJoypadMotion:
		return event.is_action_pressed(action)
	if not event.is_action(action):
		return false
	var now := event.is_action_pressed(action)
	var was: bool = held.get(action, false)
	held[action] = now
	return now and not was

## No menu principal a mesma tela serve de Opções: sem voltar nem sair.
func _rows() -> int:
	if game.mode == 0:
		return 10 if game.audio.extras.is_empty() else 12
	return MENU.size()+1

## Mouse na pausa: passar por cima escolhe, clicar confirma; na barra de volume, clicar escolhe o nível.
func _menu_mouse(event: InputEventMouse) -> void:
	for spot: Array in menu_hot:
		var r: Rect2 = spot[0]
		if not r.has_point(event.position):
			continue
		if menu_i != spot[1]:
			menu_i = spot[1]
			game.audio.sfx("menu", 0.0)
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if menu_i in [1, 2, 3]:
				var now: int = [Settings.music, Settings.sfx, Settings.voice][menu_i - 1]
				if event.position.x < VOLUME_X - 6.0:
					continue             # clicar no nome não mexe no volume
				_turn(clampi(ceili((event.position.x - VOLUME_X) / 9.0), 0, Settings.STEPS) - now)
			else:
				_menu_ok()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode in [KEY_ESCAPE, KEY_BACK] or event.physical_keycode in [KEY_ESCAPE, KEY_BACK]):
		if game._mobile_back():
			get_viewport().set_input_as_handled()
			return
	if game.bosque.ending and not get_tree().paused:
		if game.bosque.page==2:
			if game.bosque.credits.input(game,event):get_viewport().set_input_as_handled()
			return
		if event.device==InputEvent.DEVICE_ID_EMULATION:return
		if (event is InputEventScreenTouch and event.pressed and not event.canceled) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT):
			game.bosque.next_page=true
			get_viewport().set_input_as_handled()
		return
	var touch = game.get_meta("touch_ui") if game.has_meta("touch_ui") else null
	var pad_active: bool = is_instance_valid(touch) and touch.pad_active
	if pad_active and game.mode==2 and not get_tree().paused and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse):
		return
	if game.mode==0 or get_tree().paused:
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.device==InputEvent.DEVICE_ID_EMULATION:
			return
		if event is InputEventScreenTouch and event.pressed and not event.canceled:
			if not pad_active and is_instance_valid(touch):
				game.using_pad=false
				touch.enabled=true
		if event is InputEventScreenTouch:
			var tap:=InputEventMouseButton.new()
			tap.position=event.position
			tap.button_index=MOUSE_BUTTON_LEFT
			tap.pressed=event.pressed and not event.canceled
			event=tap
	if gear.input(self,event):
		get_viewport().set_input_as_handled()
		queue_redraw()
		return
	if game.duo.input(game,event):
		get_viewport().set_input_as_handled()
		return
	if not game.bosque.active and game.missoes.input(self,event):
		get_viewport().set_input_as_handled()
		queue_redraw()
		return
	if not get_tree().paused:
		if game.mode == 0:
			game._input(event)      # quem aperta primeiro decide as dicas: teclado ou controle
		if game.mode == 0 and telas.input(event):
			get_viewport().set_input_as_handled()
			queue_redraw()
		return
	if remap_i >= 0:
		_remap_input(event)
	elif event is InputEventMouse:
		_menu_mouse(event)
	elif event is InputEventKey and event.pressed and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_menu_ok()               # aqui Enter confirma; Esc e P fecham
	elif event.is_action_pressed("pause") or event.is_action_pressed("special") or event.is_action_pressed("strong"):
		_close_menu()
	elif pressed(event, "move_up"):
		_step_row(-1)
		game.audio.sfx("menu", 0.0)
	elif pressed(event, "move_down"):
		_step_row(1)
		game.audio.sfx("menu", 0.0)
	elif pressed(event, "move_left"):
		_turn(-1)
	elif pressed(event, "move_right"):
		_turn(1)
	elif event.is_action_pressed("attack") or event.is_action_pressed("jump"):
		_menu_ok()
	else:
		return
	get_viewport().set_input_as_handled()
	queue_redraw()

func _video_row()->int:
	return _rows()-2 if game.mode==0 else _rows()-1

func _menu_ok() -> void:
	if menu_i == MORE:
		menu_more = true
		menu_i = 0
		game.audio.sfx("menu", 0.0)
		return
	if menu_i==_video_row():
		game.video.open()
		return
	if game.mode == 0 and menu_i >= 8:
		if menu_i == _rows() - 1:
			_turn(-1 if Settings.attack_tips else 1)
		elif menu_i == 8:
			_turn(-1 if Settings.extra_voice else 1)
		else:
			game.audio.preview()
		return
	match menu_i:
		0:
			_close_menu()
		1, 2, 3:
			_turn(1)
		4:
			remap_i = 0
			remap_new = {}
		5:
			Settings.pad = {}
			game._setup_input()
			Settings.save()
			game.audio.sfx("pega", 0.0)
		6:
			Settings.relaxed = not Settings.relaxed
		7:
			Settings.still_camera = not Settings.still_camera
		8:
			if game.visiting:
				save_result="CAMPANHA PROTEGIDA"
				return
			save_result = ("SALVO! BOSQUE %d/5"%(game.point+1) if game.bosque.active else "SALVO! PARADA %02d" % (game.point+1)) if game.save_here() else "NÃO SALVOU. TENTE DE NOVO"
			if save_result.begins_with("SALVO"):
				game.audio.sfx("pega",0.0)
		9:
			if game.mode == 0:
				_close_menu()
			else:
				Settings.save()
				game.back_to_menu()
		10:
			Settings.save()
			game.request_exit()

func _turn(step: int) -> void:
	if game.mode == 0 and menu_i == _rows() - 1:
		Settings.attack_tips = step > 0
		Settings.save()
		return
	if game.mode == 0 and menu_i == 8 and not game.audio.extras.is_empty():
		Settings.extra_voice = step > 0
		if not Settings.extra_voice:
			game.audio.stop_preview()
		Settings.save()
		return
	if menu_i == 1:
		Settings.music = clampi(Settings.music + step, 0, Settings.STEPS)
	elif menu_i == 2:
		Settings.sfx = clampi(Settings.sfx + step, 0, Settings.STEPS)
	elif menu_i == 3:
		Settings.voice = clampi(Settings.voice + step, 0, Settings.STEPS)
	else:
		return
	game.audio.apply_volume()
	if menu_i == 2:
		game.audio.sfx("soco", 0.0)
	elif menu_i == 3:
		game.audio.say("outros", "b_curado", 1.0, 0.0, true)

## Cada botão apertado no controle vira o botão da ação pedida. Esc desiste.
func _remap_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and CANCEL_REMAP.has_point(event.position):
		remap_i = -1
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		remap_i = -1
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index in remap_new.values() or event.button_index in game.PAD_MOVES.values():
			return               # esse botão já tem dono
		remap_new[REMAP[remap_i][0]] = event.button_index
		remap_i += 1
		if remap_i >= REMAP.size():
			remap_i = -1
			Settings.pad = remap_new
			Settings.save()
			game._setup_input()
			game.audio.sfx("pega", 0.0)

const CANCEL_REMAP := Rect2(183,195,114,26)
const VOLUME_X := 260.0

func _draw_menu() -> void:
	menu_hot.clear()
	_dim(0.6)
	var r := Rect2(110, 15, 260, 240)
	Moldura.frame(self, r, clock)
	if remap_i >= 0:
		PixelFont.centered(self, 40, "CONTROLE", GOLD, 2)
		PixelFont.centered(self, 84, "APERTE O BOTÃO PARA:", CREAM)
		PixelFont.centered(self, 108, REMAP[remap_i][1], GOLD, 2)
		for i in REMAP.size():
			draw_rect(Rect2(180 + i * 18, 150, 12, 12), INK)
			draw_rect(Rect2(181 + i * 18, 151, 10, 10), TEAL if i < remap_i else (GOLD if i == remap_i else Color("4a3a66")))
		if touch_hints():
			Moldura.panel(self,CANCEL_REMAP,GRAPE,GOLD)
			PixelFont.centered(self,202,"Desistir",CREAM)
			return
		var kw := Moldura.key(self, Vector2(190, 200), "ESC", false)
		PixelFont.draw(self, Vector2(196 + kw, 203), "DESISTIR", CREAM)
		return
	var title:bool=game.mode==0
	var heading:="OPÇÕES" if title else "PAUSA"
	for x in [145,335]:
		preload("res://scripts/oficina.gd").piece(self,15 if not title else 7,Vector2(x,26),25)
	Moldura.heading(self,18,heading)
	var y:=41.0
	var touch_only:=touch_hints() and Input.get_connected_joypads().is_empty()
	var simple:=_simple()
	if simple:y+=14
	for i: int in _shown():
		if touch_only and i in [4,5]:
			continue
		var on:=i==menu_i
		var big:=simple or i==0 or (i==8 and not title)
		if simple:
			y+=7
		elif i in [1,4,8]:
			y+=2
		var row:=Rect2(121,y,238,(23 if simple else 17) if big else (14 if title and _rows()>10 else 15))
		if touch_only:
			row.size.y+=3
		menu_hot.append([row,i])
		var mid:=y+floorf(row.size.y/2.0)
		if on:
			_round_panel(row,GRAPE,GOLD)
			draw_rect(Rect2(row.position+Vector2(5,1),Vector2(row.size.x-10,2)),Color("fff1bd35"))
			preload("res://scripts/atmosfera.gd").glow(self,Vector2(130,mid),Vector2(13,10),Color("ffca6766"))
			for n in 4:
				draw_rect(Rect2(129+n,mid+n-3,1,7-n*2),GOLD)
		elif i%2==1:
			draw_rect(Rect2(126,y,228,row.size.y),Color("FFFFFF0B"))
		var text:=_sentence(MENU[i]) if i>=0 and i<MENU.size() else ""
		var state:=""
		if i==MORE:
			text="Mais opções"
		elif i==_video_row():
			text="Tela e resolução"
			state="Ajustar" if touch_hints() else "F11"
		elif title and i==0:
			text="Pronto"
		elif title and i==_rows()-1:
			text="Dicas de ataque"
			state="Sim" if Settings.attack_tips else "Não"
		elif title and i==8:
			text="Voz extra"
			state="Ligada" if Settings.extra_voice else "Desligada"
		elif title and i==9:
			text="Ouvir exemplo"
			state="%d/%d"%[game.audio.sample_index+1,game.audio.extras.size()]
			if not Settings.extra_voice:
				text="Ligue a voz extra"
			elif Settings.voice==0:
				text="Aumente as vozes"
		elif i==8 and game.visiting:
			text="Fase livre não salva" if save_result.is_empty() else "Campanha protegida"
		elif i==8 and not save_result.is_empty():
			text=_sentence(save_result)
		elif i==6:
			state="Aventura leve" if Settings.relaxed else "Normal"
		elif i==7:
			state="Sem tremor" if Settings.still_camera else "Dinâmica"
		PixelFont.draw(self,Vector2(139,mid-6),text,GOLD if on else CREAM)
		_right(347,mid-6,state,TEAL)
		if i>=1 and i<=3:
			var level:int=[Settings.music,Settings.sfx,Settings.voice][i-1]
			_right(251,mid-6,"%d"%level,TEAL)
			for k in Settings.STEPS:
				var col:Color=(GOLD if on else TEAL) if k<level else Color("614c78")
				draw_rect(Rect2(VOLUME_X+k*9,mid-3,7,6),col)
				draw_rect(Rect2(VOLUME_X+k*9+1,mid-4,5,8),col)
		y+=row.size.y+1
	if title:
		var pads:=Input.get_connected_joypads()
		var who:="Sem controle conectado" if pads.is_empty() else Input.get_joy_name(pads[0]).left(34)
		PixelFont.centered(self,235,"Controles por toque" if touch_only else who,SOFT)
	else:
		badge.details()
		if game.bosque.active:
			Moldura.panel(self,Rect2(377,121,96,75),NIGHT,TRIM)
			for i in 4:
				var line:String=["Abraço","de Luz","Troque" if touch_hints() else ("R3" if game.using_pad else "G"),"e ataque" if touch_hints() else "+ "+game.label("attack")][i]
				PixelFont.draw(self,Vector2(425-PixelFont.width(line)/2,130+i*15),line,GOLD if i<2 else CREAM)
		if game.mode==2:
			gear.pause_draw(self)

## Pisca devagar de propósito: nada de piscadas rápidas na tela.
func _blink(rate: float = 2.0) -> bool:
	return int(clock * rate) % 2 == 0

## Botão grande com a tecla de verdade, para as telas entre uma partida e outra.
func _prompt(r: Rect2, action: String, picture: String, text: String) -> void:
	draw_rect(r.grow(5), Color(1.0, 0.85, 0.45, 0.12 + 0.12 * sin(clock * 3.0)))
	Moldura.panel(self, r, Color("2f7a68"), Moldura.GOLD)
	if touch_hints():
		var cx:=r.get_center().x-floorf(PixelFont.width(text)*0.5)
		Moldura.sign(self,picture,Vector2(cx-2,r.get_center().y))
		PixelFont.draw(self,Vector2(cx+12,r.get_center().y-6),text,CREAM)
		return
	var kw := Moldura.key(self, r.position + Vector2(8, (r.size.y - 16) * 0.5), game.label(action), game.using_pad)
	Moldura.sign(self, picture, r.position + Vector2(kw + 24, r.size.y * 0.5))
	PixelFont.draw(self, r.position + Vector2(kw + 42, r.size.y * 0.5 - 6), text, CREAM)

func _box(r: Rect2, fill: Color, edge: Color) -> void:
	Moldura.panel(self, r, fill, Moldura.GOLD if edge == CREAM else edge)

func _bar(pos: Vector2, w: float, h: float, ratio: float, color: Color) -> void:
	draw_rect(Rect2(pos - Vector2(2, 2), Vector2(w + 4, h + 4)), INK)
	draw_rect(Rect2(pos - Vector2(1, 1), Vector2(w + 2, h + 2)), CREAM)
	draw_rect(Rect2(pos, Vector2(w, h)), Color("43324c"))
	var fill := ceilf(w * clampf(ratio, 0.0, 1.0))
	draw_rect(Rect2(pos, Vector2(fill, h)), color)
	draw_rect(Rect2(pos, Vector2(fill, 2)), color.lightened(0.4))

func _portrait(i: int, pos: Vector2) -> void:
	if i == 0 and Sheets.dressed != "":
		# Com roupa da loja, o retrato sai da própria folha: a cabeça do primeiro quadro.
		var m := Sheets.meta("isis")
		draw_rect(Rect2(pos, Vector2(48, 48)), Color("5a3a78"))
		draw_texture_rect_region(Sheets.texture("isis"), Rect2(pos, Vector2(48, 48)), Rect2(float(m["ox"]) - 24.0, float(m["oy"]) - 74.0, 48, 48))
		return
	draw_texture_rect_region(portraits, Rect2(pos, Vector2(48, 48)), Rect2(i * 48, 0, 48, 48))

func _dim(a: float) -> void:
	draw_rect(Rect2(0, 0, W, H), Color(INK, a))

# O diálogo só existe em OVER. Não adiciona avisos durante a partida.
func _retry_tip(place:int)->String:
	if not Settings.attack_tips:return ""
	if game.bosque.active:
		var hint:String=game.bosque.hint
		if not hint.is_empty() and PixelFont.width(hint)<=302:return hint
		return "Olhe o caminho antes de pular."
	var chief:Enemy=game.boss()
	if chief!=null:
		match chief.kind:
			"canudo":return "Quando a calda subir, pule no pudim!"
			"reflexo":return "Troque de golpe para ela não copiar."
		return "Desvie e ataque quando ele cansar."
	if game.poco.flying:return "Ande contra o vento!"
	match place:
		2:return "Pule quando faltar um pedaço do trilho."
		3:return "Pule duas vezes para subir mais alto."
		5:return "Qual espelho se mexe ao contrário?"
		7:return "Pule de um vagão para o outro."
		8:return "Na gangorra, pule e bata forte."
		9:return "Pule ou rebata as engrenagens."
	return "Desvie primeiro. Depois, ataque!"

func _retry_destination(place:int)->String:
	if game.bosque.active:
		var nome:String=game.bosque.NAMES[game.bosque.chapter]
		return ("Você volta à " if nome.begins_with("A ") else "Você volta ao ")+nome.substr(2)
	var artigo:="aos" if place in [1,6] else ("à" if place in [3,8] else "ao")
	return "Você volta "+artigo+" "+_sentence(Stage.ZONES[place][1])

func _draw_retry()->void:
	_dim(0.60)
	var place:=Stage.place_of(game.cam_x)
	var destino:=_retry_destination(place)
	var tip:=_retry_tip(place)
	var y:=0 if not tip.is_empty() else 12
	Moldura.frame(self,Rect2(68,43+y,344,184-2*y),clock)
	PixelFont.centered(self,59+y,"As vidas acabaram",GOLD,2)
	PixelFont.centered(self,92+y,destino,CREAM)
	var pts:=int(game.score/2.0)
	var pontos:="1 ponto" if pts==1 else "%d pontos"%pts
	for i in 3:Moldura.sign(self,"coracao",Vector2(155+22*i,121+y))
	PixelFont.draw(self,Vector2(218,115+y),"3 vidas e "+pontos,TEAL)
	if not tip.is_empty():PixelFont.centered(self,147,tip,CREAM)
	var r:=Rect2(152,179-y,176,31)
	if game.mode_t<=1.2:
		Moldura.panel(self,r,Color("403657"),SOFT)
		PixelFont.centered(self,188-y,"Respire um pouco...",SOFT)
		draw_rect(Rect2(r.position+Vector2(5,26),Vector2(roundf(166*clampf(game.mode_t/1.2,0.,1.)),2)),TEAL)
	else:
		_prompt(r,"attack","coracao","Tentar de novo")

func _draw() -> void:
	match game.mode:
		0:
			telas.draw()
		1:
			_draw_talk()
		2:
			_draw_status()
			if not get_tree().paused and not game.bosque.ending:
				gear.feedback(self)
				game.duo.draw(self,game)
		4:
			_draw_clear()
		5:
			_draw_retry()
	if curtain > 0.0:
		_dim(smoothstep(0.0, 1.0, minf(curtain, 1.0)))
	if get_tree().paused:
		_draw_menu()
	elif game.banner_t > 0.0 and game.mode == 2:
		# O aviso desce e some com suavidade, em vez de aparecer e sumir de uma vez.
		var caption:=_sentence(game.banner)
		var w := minf(PixelFont.width(caption) + 56.0,464.0)
		var come := smoothstep(0.0, 0.16, game.banner_age)
		var k := minf(come, smoothstep(0.0, 0.3, game.banner_t))
		var banner_y := 52.0
		var r := Rect2(roundf((W - w) * 0.5), banner_y - roundf(5.0 * (1.0 - come)), w, 18)
		Moldura.panel(self, r, NIGHT, Moldura.GOLD, k)
		for x in [r.position.x + 13.0, r.end.x - 13.0]:
			Moldura.sign(self, "estrela", Vector2(x, r.position.y + 9.0), Color(1, 1, 1, k))
		PixelFont.centered(self, r.position.y + 3.0, caption, Color(CREAM, k))


	if not game.bosque.active:game.missoes.draw(self)

# Também vale durante menus, filmes e diálogos, fora do modo PLAY.
func touch_hints() -> bool:
	var ui = game.get_meta("touch_ui",null)
	return is_instance_valid(ui) and ui.enabled and not game.using_pad

func touch_icon(action:String, center:Vector2) -> void:
	var accent:Color=preload("res://scripts/toque.gd").ACCENT.get(action,CREAM)
	draw_circle(center,7.5,INK)
	draw_arc(center,7.5,0,TAU,20,accent,1)
	if action=="move":
		draw_circle(center+Vector2(2,-1),3,TEAL)
	else:
		draw_set_transform(center,0,Vector2.ONE*0.47)
		preload("res://scripts/toque.gd").icon(self,action,accent,2.8)
		draw_set_transform(Vector2.ZERO)

func _touch_controls(y:float) -> void:
	var rows:=[["move","Andar","Arraste o círculo da esquerda."],
		["jump","Pular","Toque duas vezes para pular de novo."],
		["attack","Atacar","Toque em sequência para fazer combos."],
		["strong","Golpe forte","Segure e solte na estrela."],
		["dodge","Esquivar","Role para escapar do perigo."],
		["special","Especial","Junte 10 frutas e toque na estrela."],
		["toy","Usar item","Toque no brinquedo que aparecer."],
		["toy_next","Trocar item","Use as setas acima do brinquedo."]]
	for i in rows.size():
		var top:=y+i*19
		touch_icon(rows[i][0],Vector2(87,top+8))
		PixelFont.draw(self,Vector2(102,top+3),rows[i][1],GOLD)
		PixelFont.draw(self,Vector2(184,top+3),rows[i][2],CREAM,1,true,true)
	PixelFont.centered(self,y+158,"Arraste até a borda para correr. Toque em Trocar para alternar.",TEAL)
	PixelFont.centered(self,y+176,"Toque na arma para trocar. Zoom e salvar na pausa.",CREAM)

## Lista de comandos com os botões desenhados, a partir da altura y.
func _draw_controls(y: float) -> void:
	if touch_hints():
		_touch_controls(y)
		return
	var pad: bool = game.using_pad
	var rows := [["", "Andar"], ["jump", "Pular duas vezes para o salto duplo"], ["attack", "Atacar"], ["strong", "Golpe forte, segure e solte"], ["dodge", "Rolar para escapar"],
		["run", "Correr"], ["toy", "Usar o brinquedo"], ["special", "Especial com 10 frutas"]]
	for i in rows.size():
		var at := Vector2(104, y + i * 19)
		if i%2==0:Moldura._round(self,Rect2(88,at.y-1,311,17),Color("826bb926"),3)
		draw_rect(Rect2(193,at.y+5,2,5),TEAL if i%2==0 else GOLD)
		if rows[i][0] == "":
			if pad:
				Moldura.key(self, at, "DIRECIONAL", false)
			else:
				for k in 4:
					Moldura.key(self, at + Vector2(k * 16, 0), "WASD"[k], false)
		else:
			Moldura.key(self, at, game.label(rows[i][0]), pad)
			if rows[i][0] == "run":
				PixelFont.draw(self, at + Vector2(46, 3), "Segure", Color("b9a8c9"))
		PixelFont.draw(self, Vector2(200, y + 3 + i * 19), rows[i][1], CREAM,1,true,true)
	PixelFont.centered(self, y + 158, "L3 troca a arma   •   BACK muda o zoom" if pad else "R / T trocam a arma   •   B muda o zoom", GOLD)
	PixelFont.centered(self, y + 176, "R3 alterna entre Isis e Maria Flor" if pad else "G alterna entre Isis e Maria Flor", TEAL)

func _mobile() -> bool:
	var ui = game.get_meta("touch_ui",null)
	return is_instance_valid(ui) and ui.enabled and game.mode == 2

func _high() -> bool:
	var p: Player = game.player
	return p.feet_y()-p.height-p.body_height+game.cam_y < 58.0

# Os recortes do lápis e da vacina no atlas de 30 px terminavam antes da ponta.
# Miniaturas de inventário em pixels inteiros, mantendo a paleta do desenho.
func _item_icon(kind: String, center: Vector2, small: bool=false, canvas: CanvasItem=self) -> void:
	var index := int(Player.TOYS[kind]["icon"])
	if kind in ["escudo","suco"]:
		var unit := 1 if small else 2
		var shape := ["....ee....","..eeaaee..","eeaaaaaaee","eawaaaaaae","eawaawaaae","eaawwwwaae",".eaaawaae.",".eaaaaaae.","..eeaaee..","....ee...."] if kind=="escudo" else [".....eeee.",".....e....",".wwwwwwww.",".errrrrre.",".erwwrrre.",".erwwrrre.","..errrre..","..errrre..","..errrre..","..eeeeee.."]
		for j in 10:
			for i in 10:
				var key: String = shape[j].substr(i,1)
				if key!=".":
					canvas.draw_rect(Rect2(center+Vector2(i-5,j-5)*unit,Vector2.ONE*unit),{"e":INK,"w":CREAM,"a":TEAL,"r":CORAL}[key])
		return
	if kind in ["lapis","vacina"]:
		var n := 9 if small else 17
		var origin := center - Vector2.ONE * floorf(n/2.0)
		for outlines in [true,false]:
			for j in n:
				var p := origin + Vector2(j,j)
				var color := Color("ffcf6d")
				if kind=="lapis":
					if j < 2:
						color = Color("ef96ac")
					elif j == 2:
						color = Color("bbaccd")
					elif j >= n-4:
						color = INK if j >= n-2 else Color("ffefbd")
				else:
					color = Color("ef7497") if j%4<2 else Color("fff1d4")
					if j<2 or j>=n-3:
						color=Color("9fe9da")
				var r := 1 if small else 2
				if j>=n-4:
					r=1 if j==n-4 else 0
				if outlines:
					r+=1
				canvas.draw_rect(Rect2(p-Vector2.ONE*r,Vector2.ONE*(2*r+1)),INK if outlines else color)
				if not outlines and r>0:
					canvas.draw_rect(Rect2(p+Vector2(-r,0),Vector2.ONE),CREAM)
		if kind=="vacina":
			for j in range(-2,3):
				canvas.draw_rect(Rect2(origin+Vector2(j,-j),Vector2.ONE*2),CORAL)
		return
	var area := Rect2(index*30,0,30,30)
	var side := 10 if small else 22
	canvas.draw_texture_rect_region(toys,Rect2(center-Vector2.ONE*(side/2),Vector2.ONE*side),area)

const NIGHT := Color("211b38")
const GRAPE := Color("493364")
const SOFT := Color("c7badc")
const TRIM := Color("a682bc")
const ROSE := Color("ff95aa")

func _right(x:int,y:int,text:String,tint:Color) -> void:
	PixelFont.draw(self,Vector2(x-PixelFont.width(text),y),text,tint)

func _round_panel(r:Rect2,c:Color,edge:Color) -> void:
	# Bordas em degraus, sem antialiasing e sem crescer sobre as caixas vizinhas.
	for i in 3:
		var col:Color=[INK,edge,c][i]
		var area:=r.grow(-i)
		var cut:=6-i
		for k in cut:
			var d:=maxi(0,cut-[0,2,3,4,5,5][k])
			draw_rect(Rect2(area.position.x+d,area.position.y+k,area.size.x-2*d,1),col)
			draw_rect(Rect2(area.position.x+d,area.end.y-k-1,area.size.x-2*d,1),col)
		draw_rect(Rect2(area.position.x,area.position.y+cut,area.size.x,area.size.y-cut*2),col)
	draw_rect(Rect2(r.position+Vector2(7,2),Vector2(r.size.x-14,1)),Color(1,1,1,0.13))

func _meter(x:int,y:int,w:int,height:int,value:float,trail:float,fill:Color) -> void:
	var n:=clampi(ceili(value*w),0,w)
	draw_rect(Rect2(x-1,y-1,w+2,height+2),INK)
	draw_rect(Rect2(x,y,w,height),Color("584371"))
	draw_rect(Rect2(x,y,clampi(ceili(w*trail),0,w),height),CREAM)
	if n:
		draw_rect(Rect2(x,y,n,height),fill.darkened(0.3))
		draw_rect(Rect2(x,y,n,height-1),fill)
		draw_rect(Rect2(x,y,n,1),fill.lightened(0.5))

func _name(text:String) -> String:
	return text.capitalize().replace(" Da "," da ").replace(" De "," de ").replace(" Do "," do ").replace(" E "," e ").replace(" Dos "," dos ")

func _draw_status() -> void:
	if get_tree().paused:
		return
	var p:Player=game.player
	var head:Vector2=game.world.to_global(Vector2(p.world_x,p.feet_y()-p.body_height))
	var jumping:bool=p.height>0.0 or (head.y<27*Sheets.PX and head.x<164)
	if not jumping and not game.bosque.ending:
		badge.draw(p)
		if not game.bosque.active and game.arena.state=="idle":badge.info()
	if game.bosque.active:
		game.bosque.status(self)
		return
	var chief: Enemy=game.boss()
	if chief!=null:
		_draw_boss(chief)
	elif game.banner_t<=0 and game.missoes.timer<=0 and not jumping and game.last_enemy_t>0 and is_instance_valid(game.last_enemy):
		var e:Enemy=game.last_enemy
		var name_text:String={"mordeficha":"Morde-Ficha","rodaranha":"Roda-Aranha"}.get(e.kind,_name(e.display_name()))
		var w:=maxi(PixelFont.width(name_text)+18,105)
		_round_panel(Rect2(477-w,50,w,24),NIGHT,TRIM)
		_right(469,53,name_text,CREAM)
		_meter(485-w,66,w-16,3,float(e.hp)/e.max_hp,0,ROSE)
	if game.hits>=3 and game.missoes.timer<=0 and not jumping and game.banner_t<=0:
		var text:="%d acertos"%game.hits
		var w:=PixelFont.width(text)+21
		_round_panel(Rect2(4,51,w,20),NIGHT,PINK)
		PixelFont.draw(self,Vector2(14,55),text,GOLD)
	if game.go_timer>0 and _blink(1.5) and not _mobile():
		draw_texture_rect_region(arrow,Rect2(W-58,92,50,24),Rect2(0,0,84,40))

func _draw_boss(e:Enemy) -> void:
	var note:="Fase %d de 3"%(e.phase+1)
	var color:=SOFT
	if e.phase_t>0:
		note="Ficou mais bravo!" if e.phase==1 else "Última fase!"
		color=GOLD
	elif e.copy!="":
		note="Copiou! Mude de golpe"
		color=ROSE
	elif e.stun_t>0 and e.state==Actor.State.STUN and e.phase>=1:
		note="Cansou! Ataque agora"
		color=TEAL
	elif e.phase==1 and game.segunda.style>=0 and game.segunda.chief==e:
		note=game.segunda.TIPS[game.segunda.style] if Settings.attack_tips else game.segunda.NAMES[game.segunda.style]
		color=game.segunda.COLORS[game.segunda.style]
	elif e.casting>0:
		if e.kind=="canudo" and game.poco.at_top:
			note="Suba no pudim!"
		elif not game.hazards.is_empty():
			note="Desvie das sombras!"
		else:
			note="Desvie do golpe!"
		color=GOLD
	if game.arena.chief==e and not game.arena.hint.is_empty():
		note=game.arena.hint
		color=TEAL if game.arena.success else GOLD
	var mobile:=_mobile()
	var top:bool=(game.arena.chief==e and game.arena.state!="idle") or e.casting>0 or not game.hazards.is_empty()
	var w:=326 if top else (195 if mobile else 302)
	var x:=146 if top else (105 if mobile else 89)
	var two_lines:=PixelFont.width(_name(e.display_name()))+PixelFont.width(note)+30>w
	var y:=6 if top else (222 if two_lines else 233)
	var gauge:=y+(30 if two_lines else 18) if top else 252
	_round_panel(Rect2(x,y,w,gauge+13-y),NIGHT,PINK)
	var title:=_name(e.display_name())
	if note==note.to_upper():
		note=_sentence(note)
	PixelFont.draw(self,Vector2(x+10,y+5),title,GOLD)
	if two_lines:
		PixelFont.draw(self,Vector2(x+10,y+18),note,color)
		_right(x+w-10,y+5,"%d/3"%(e.phase+1),SOFT)
	else:
		_right(x+w-10,y+5,note,color)
	var fill:Color=[CORAL,Color("ff9a50"),PINK][e.phase]
	_meter(x+10,gauge,w-20,8,float(e.hp)/e.max_hp,boss_trail,fill)
	for i in [1,2]:
		draw_rect(Rect2(x+9+roundi((w-20)*i/3.0),gauge-1,2,10),INK)

const MEDAL:=preload("res://assets/ui_v021/medalhao.png")

## Mantém a pontuação e os índices da revelação. Nunca rearranja a linha
## durante o efeito letra a letra.
func _sentence(raw:String) -> String:
	var text:=raw.to_lower()
	var first:=true
	var result:=""
	for ch in text:
		if first and ch.to_upper()!=ch:
			ch=ch.to_upper()
			first=false
		if ch in [".","!","?","("]:
			first=true
		result+=ch
	for k in ["Isis","Maria","Flor","Manivela","Canudo","Barão","Algodão","Madame","Reflexo","Lua","Doce","Dona","Capitão"]:
		result=result.replace(" "+k.to_lower()," "+k)
	return result

func _draw_talk() -> void:
	var line:Array=game.talk[mini(game.talk_i,game.talk.size()-1)]
	var text:=_sentence(line[2])
	var rows:=_wrap(text,218)
	var high:=maxi(44,23+13*rows.size())
	var accent:=PINK if line[0]==0 else (TEAL if line[0]==1 else GOLD)
	var left:=80
	var y:=10
	_round_panel(Rect2(left,y,320,high),NIGHT,accent)
	var at:=Vector2(left+10,y+floori((high-32)*.5))
	draw_set_transform(at,0,Vector2.ONE*(2.0/3))
	_portrait(line[0],Vector2.ZERO)
	draw_texture(MEDAL,Vector2(-3,-3))
	draw_set_transform(Vector2.ZERO)
	PixelFont.draw(self,Vector2(left+53,y+5),_name(line[1]),accent)
	var shown:=int(game.talk_chars)
	var top:=y+18
	for row in rows:
		if shown<=0:
			break
		if PixelFont.soft(self):
			var shown_text:=row.left(shown)
			var extent:=minf(0.277,225.0/maxf(PixelFont._extent(row),1))
			PixelFont.lettering(self,Vector2(left+53,top+10),shown_text,CREAM,11.1,extent*PixelFont._extent(shown_text))
		else:
			PixelFont.draw(self,Vector2(left+53,top),row.left(shown),CREAM)
		shown-=row.length()+1
		top+=13
	_right(391,y+5,"%d/%d"%[game.talk_i+1,game.talk.size()],SOFT)
	if game.talk_chars>=text.length():
		if touch_hints():
			Moldura.sign(self,"seta",Vector2(380,y+high-13))
		else:
			var label:String=game.label("attack")
			Moldura.key(self,Vector2(390-maxi(15,PixelFont.width(label)+8),y+high-21),label,game.using_pad)
func _wrap(text:String,limit:int,font_size:int=1) -> Array[String]:
	var rows:Array[String]=[]
	var row:=""
	for word in text.split(" "):
		var test:=word if row.is_empty() else row+" "+word
		if not row.is_empty() and PixelFont.width(test,font_size)>limit:
			rows.append(row)
			row=word
		else:
			row=test
	rows.append(row)
	# Uma última palavra muito curta fica mais legível junto da anterior.
	if rows.size()>1 and rows[-1].length()<10:
		var n:=rows[-2].rfind(" ")
		if n>0:
			var pair:=rows[-2].substr(n+1)+" "+rows[-1]
			if PixelFont.width(pair,font_size)<=limit:
				rows[-2]=rows[-2].left(n)
				rows[-1]=pair
	return rows

## Segundos da cena da janela antes de o placar final entrar.
const REVEAL := 8.0

## Fim da fase: a fábrica ao longe, uma janela que acende devagar e a mamãe acenando lá dentro.
func _draw_clear() -> void:
	var t: float = game.mode_t
	var show := clampf(t / 1.2, 0.0, 1.0)
	_dim(show)
	draw_texture(factory, Vector2.ZERO, Color(1, 1, 1, show))
	var stage:=preload("res://scripts/oficina.gd")
	stage.piece(self,2,Vector2(186,139),84,Color("9879cd",.66*show))
	stage.piece(self,0,Vector2(242,148),79,Color("b587be",.62*show))
	for x in [281,465]:
		stage.piece(self,3,Vector2(x,183),73,Color(1,1,1,show))
		preload("res://scripts/atmosfera.gd").glow(self,Vector2(x,169),Vector2(21,20),Color(1,.75,.27,.41*show))
	for i in 5:
		stage.piece(self,5,Vector2(193+i*28,207),35,Color(.77,.78,1,show))
	var lit := smoothstep(1.6, 3.8, t)
	var r := factory_window.get_height()
	var i := int(game.clock * 7.0) % (factory_window.get_width() / r)
	draw_texture_rect_region(factory_window, Rect2(376 - r / 2, 148 - r / 2, r, r), Rect2(i * r, 0, r, r), Color(1, 1, 1, lit))
	draw_texture_rect_region(star, Rect2(406, 88, 40, 36), Rect2(int(game.clock * 6.0) % 6 * 40, 0, 40, 36), Color(1, 1, 1, smoothstep(3.0, 4.4, t)))
	if t < 5.4:
		_pose("isis", "win" if t > 4.2 else "idle", Vector2(66, 258), show)
		_pose("flor", "happy" if t > 4.2 else "idle", Vector2(118, 262), show)
	else:
		_hug(t)
	if t < REVEAL:
		if t > 4.2:
			_caption("É A MAMÃE! ELA VIU A GENTE!")
		elif t > 1.4:
			_caption("OLHA! UMA JANELA ACENDEU...")
		return
	_round_panel(Rect2(10,10,274,175),NIGHT,GOLD)
	var title:="Muito bem!"
	PixelFont.draw(self,Vector2(147-floori(PixelFont.width(title,2)/2.0),15),title,GOLD,2)
	for x in [43,250]:
		Moldura.sign(self,"estrela",Vector2(x,26))
	_mid(40,"Você salvou o parque!",CREAM)
	_mid(53,"A mamãe espera na fábrica!",CREAM)
	var rows:=[["Pontos",str(game.score)],["Maior sequência",str(game.best_hits)],["Visitantes curados",str(game.rescued)],["Moedas (+%d de prêmio)"%game.prize,str(game.coin_count+game.prize)],["Estrelas","%d / %d"%[game.star_count,Stage.STAR_TOTAL]],["Tempo","%d:%02d"%[int(game.play_time)/60,int(game.play_time)%60]]]
	for k in rows.size():
		var y:=70+k*15
		if k%2==0:
			draw_rect(Rect2(22,y-1,250,14),GRAPE)
		PixelFont.draw(self,Vector2(30,y),rows[k][0],CREAM)
		_right(264,y,rows[k][1],GOLD if k==0 else TEAL)
	var gift:=telas.can_buy("weapons") or telas.can_buy("outfits")
	_mid(165,"Tem um presente na loja!" if gift else "Continua...",GOLD)
	if t>REVEAL+1.2:
		_prompt(Rect2(136,197,208,26),"attack","presente" if gift else "certo","Continuar no Bosque")

func _mid(y:float,text:String,color:Color) -> void:
	PixelFont.draw(self,Vector2(147-floori(PixelFont.width(text)/2.0),y),text,color)

func _caption(text:String) -> void:
	var phrase:=_sentence(text)
	var w:=PixelFont.width(phrase,2)+28
	_round_panel(Rect2(240-floori(w/2.0),20,w,35),NIGHT,GOLD)
	PixelFont.centered(self,26,phrase,CREAM,2)

## Desenha uma personagem direto na tela, com o pé em at.
func _pose(sheet: String, anim: String, at: Vector2, a: float) -> void:
	var m := Sheets.meta(sheet)
	var an: Dictionary = m["anims"][anim]
	var f := Sheets.frame_at(an, int(game.clock * float(an["fps"])) % int(an["n"]))
	var cell := Vector2(m["w"], m["h"])
	var from := Vector2(f % int(m["cols"]), f / int(m["cols"])) * cell
	draw_texture_rect_region(Sheets.texture(sheet), Rect2(at - Vector2(m["ox"], m["oy"]), cell), Rect2(from, cell), Color(1, 1, 1, a))


# Três planos da mesma folha nativa: sorriso, pelúcia voltada para Isis e braço por cima.
func _hug(t: float) -> void:
	var k := 1.0 if Settings.still_camera else smoothstep(5.4,6.15,t)
	var root_at := Vector2(66,258)
	var xy := Vector2(10*176,15*124)
	var dress := Sheets.texture("isis")
	draw_texture_rect_region(dress,Rect2(root_at-Vector2(72,106),Vector2(176,124)),Rect2(xy,Vector2(176,124)))
	var feet := Vector2(lerpf(118,87,k),lerpf(262,255,k)-sin(PI*k)*16).round()
	draw_set_transform(feet,0,Vector2(-1,1))
	draw_texture_rect_region(Sheets.texture("flor"),Rect2(-32,-50,66,60),Rect2(0,0,66,60))
	draw_set_transform(Vector2.ZERO)
	if k>0.66:
		var frame := Vector2(10*176,16*124)
		draw_texture_rect_region(dress,Rect2(63,234,13,7),Rect2(frame+Vector2(66,81),Vector2(13,7)))
		Moldura.heart(self,Vector2(88,193 if Settings.still_camera else 193+roundf(sin(t*3.0)*2)))
