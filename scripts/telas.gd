class_name Telas
extends RefCounted
## Telas do menu principal: mapa da fase, armas, roupas, jogo salvo e ajuda. A Hud desenha e repassa os botões.

## Botões do menu: os três grandes em cima e os quatro pequenos embaixo, com o desenho de cada um.
const MAIN := ["ARMAS", "JOGAR", "ROUPAS", "SALVOS", "AJUDA", "OPÇÕES", "SAIR"]
const BIG := 3
const TABS := ["LINDAS", "SOMBRIAS", "NEON"]
const SOFT := Color("c7bcde")
const LILAC := Color("513979")
const COLS := 5
const ARM_COLS := 4
const X0 := 212.0                    # onde começa o painel da direita
const HOLD := 1.4                    # segundos segurando o botão para apagar um jogo salvo

var h: Hud
var g: Node2D
## Tela aberta: "" é o menu principal.
var screen: String = ""
var main_i: int = 1
var map_i: int = 0
var arm_i: int = 0
var tab: int = 0
var out_i: int = 0
var neon_i: int = 0
var slot_i: int = 0
## Pergunta em aberto: "", "comprar", "apagar" ou "sair".
var ask: String = ""
var wait_t: float = -1.0             # espera o cursor parar antes de trocar a roupa da prévia
## Roupa da prévia que ainda está carregando, para o menu não engasgar.
var coming: String = ""
var slots: Array[Dictionary] = []
var vitrine: Texture2D
var icons: Texture2D
var cards: Array[Texture2D] = []
var album:=preload("res://scripts/album.gd").new()
var demo_t: float = 0.0
var demo_c: int = 0
var demo_k: int = 0

func _init(hud: Hud) -> void:
	h = hud
	g = hud.game
	vitrine = Sheets.texture("vitrine")
	icons = Sheets.texture("armas")
	for i in Caminho.LIST.size():
		cards.append(load("res://assets/album_v001/%d.png" % i))
	if g.get_tree().has_meta("abrir_album"):
		g.get_tree().remove_meta("abrir_album")
		album.open(self,true)

## Áreas clicáveis do quadro desenhado agora: [retângulo, o que é, qual].
var drawn_screen := ""
var drawn_ask := ""
var hot: Array = []
var hold_t: float = 0.0
var clicking: bool = false
## Festa da compra: segundos que faltam e os papeizinhos coloridos.
var party_t: float = 0.0
var party: Array[Dictionary] = []
var bump_t: float = 0.0              # o cartão escolhido dá um pulinho

const ArMenu:=preload("res://scripts/atmosfera.gd")
var entrada_t:=0.
var versao:=preload("res://scripts/atualizacao.gd").new()

func tick(delta: float) -> void:
	if g.mode==0:versao.tick(self,delta)
	entrada_t=maxf(0.,entrada_t-delta)
	bump_t = maxf(bump_t - delta, 0.0)
	party_t = maxf(party_t - delta, 0.0)
	for c in party:
		c["y"] += c["v"] * delta
		c["t"] += delta
	if party_t <= 0.0:
		party.clear()
	if ask == "apagar":
		# Apagar pede para segurar, para ninguém perder o jogo sem querer.
		hold_t = hold_t + delta if clicking or Input.is_action_pressed("attack") or Input.is_action_pressed("jump") or Input.is_physical_key_pressed(KEY_ENTER) else 0.0
		if hold_t >= HOLD:
			_confirm()
	else:
		hold_t = 0.0
	if wait_t >= 0.0:
		wait_t -= delta
		if wait_t < 0.0 and coming != "":
			wait_t = 0.02                # uma de cada vez: a anterior ainda está carregando
		elif wait_t < 0.0 and screen == "roupas" and tab < 2:
			coming = _outfit()[0]
			if ResourceLoader.exists(Sheets.dress_path("isis", coming)):
				ResourceLoader.load_threaded_request(Sheets.dress_path("isis", coming))
	if coming != "":
		var path := Sheets.dress_path("isis", coming)
		if not ResourceLoader.exists(path):
			coming = ""
		elif ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var ready: Resource = ResourceLoader.load_threaded_get(path)
			if screen == "roupas" and tab < 2 and coming == _outfit()[0] and ready != null:
				g.player.wear_outfit(coming)
			coming = ""

# --- botões ------------------------------------------------------------------

func input(event: InputEvent) -> bool:
	if event is InputEventMouse:
		return _mouse(event)
	var enter: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]
	var a := h.pressed(event, "attack")
	var j := h.pressed(event, "jump")
	var k := h.pressed(event, "strong")
	var sp := h.pressed(event, "special")
	var pause := h.pressed(event, "pause") and not enter
	# No menu principal o Start do controle confirma, como criança espera; as opções têm botão próprio.
	var start: bool = pause and event is InputEventJoypadButton and screen == "" and ask == ""
	var ok := a or j or enter or start
	var back := k or sp or (pause and (screen != "" or ask != ""))
	var move := Vector2i.ZERO
	var side := [h.pressed(event, "move_right"), h.pressed(event, "move_left"), h.pressed(event, "move_down"), h.pressed(event, "move_up")]
	for i in 4:
		if side[i]:
			move = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP][i]
	var next := h.pressed(event, "toy_next")
	var prev := h.pressed(event, "toy_prev")
	return act(ok, back, move, int(next) - int(prev), h.pressed(event, "toy"))

func act(ok: bool, back: bool, move: Vector2i = Vector2i.ZERO, turn: int = 0, extra: bool = false) -> bool:
	if not (ok or back or extra) and move == Vector2i.ZERO and turn == 0:
		return false
	if screen=="versao":
		versao.acao(self,ok,back,move)
		return true
	if ok and party_t > 1.4:
		return true                      # a festa da compra não deixa apertar de novo sem querer
	if move != Vector2i.ZERO:
		bump_t = 0.16
	if back:
		party_t = 0.0
	if ask != "":
		if ok and ask != "apagar":
			_confirm()
		elif back:
			ask = ""
			_beep()
		return true
	match screen:
		"":
			if turn != 0:
				screen = "colecao"
			elif extra:
				album.open(self)
			else:
				_main(ok, move)
		"colecao":
			if back:
				screen = ""
			elif extra or move.x!=0:
				var n := preload("res://scripts/figurino_flor.gd").limit(int(Save.data.places))+1
				Save.data.flor_look=posmod(int(Save.data.flor_look)+(-1 if move.x<0 else 1),n)
				preload("res://scripts/figurino_flor.gd").apply(g)
				Save.store()
				_beep()
			elif ok:
				var available := mini(3,int(Save.data["places"])/2)
				Save.data["scarf"] = (int(Save.data["scarf"])+1) % (available+1)
				Save.store()
				_beep()
		"album":
			if back:
				screen = ""
			else:
				album.turn(self,move.x + move.y + int(ok) + turn)
		"mapa","bosque":
			_map(ok,back,move,turn,extra)
		"armas":
			_arms(ok, back, move)
		"roupas":
			if tab == 2:
				_neon(ok, back, move, turn)
			else:
				_outfits(ok, back, move, turn)
		"salvos":
			_slots(ok, back, move, extra)
		"ajuda":
			if extra or turn!=0 or move.x>0:
				versao.manual(self)
			elif ok or back:
				screen = ""
				_beep()
	return true

## Com o mouse, passar por cima escolhe e clicar confirma. Na loja o primeiro clique mostra e o segundo compra.
func _mouse(event: InputEventMouse) -> bool:
	# Um duplo clique não deve ativar um botão antigo na tela recém-aberta.
	if drawn_screen != screen or drawn_ask != ask:
		return true
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
		return false
	var click: bool = event is InputEventMouseButton and event.pressed
	if event is InputEventMouseButton:
		clicking = false
	for i in range(hot.size() - 1, -1, -1):
		var spot: Array = hot[i]
		if not (spot[0] as Rect2).has_point(event.position):
			continue
		var what: String = spot[1]
		if ask != "" and not what in ["ok", "back"]:
			continue
		var n: int = spot[2]
		match what:
			"consultar_versao":
				if click:versao.manual(self)
				return true
			"resposta_versao":
				if click:versao.toque(self,n)
				return true
			"colecao":
				return click and act(false,false,Vector2i.ZERO,1)
			"pagina":
				if click:album.turn(self,n)
				return click
			"album":
				return click and act(false,false,Vector2i.ZERO,0,true)
			"ok":
				clicking = click
				return click and act(true, false)
			"back":
				return click and act(false, true)
			"erase":
				return click and act(false, false, Vector2i.ZERO, 0, true)
			"tab":
				if click and n != tab:
					_go_tab(n)
				return click
			"main":
				if main_i != n:
					main_i = n
					bump_t = 0.16
					_beep()
			"world":
				if click and (n==1)!=(screen=="bosque"):_pick(map_i if n==0 else 10+g.bosque.chosen)
				return click
			"swap":
				if click:_pick(map_i if screen=="bosque" else 10+g.bosque.chosen)
				return click
			"story","visit":
				if click:_play_route(what=="story")
				return click
			"map":
				if click:_pick(n)
				return click
			"slot":
				if slot_i != n:
					slot_i = n
					_beep()
			"arm":
				if click and arm_i != n:
					arm_i = n
					_restart_demo()
					_beep()
					return true
				if arm_i != n:
					return false
			"out":
				if click and out_i != n:
					out_i = n
					wait_t = 0.05
					_beep()
					return true
				if out_i != n:
					return false
			"neon":
				neon_i = n
		return click and act(true, false)
	return false

func _beep(good: bool = false) -> void:
	g.audio.sfx("pega" if good else "menu", 0.0)

func _main(ok: bool, move: Vector2i) -> void:
	if move.x != 0:
		main_i = posmod(main_i + move.x, BIG) if main_i < BIG else BIG + posmod(main_i - BIG + move.x, MAIN.size() - BIG)
		_beep()
	elif move.y != 0:
		main_i = [3, 4, 6, 0, 1, 1, 2][main_i]
		_beep()
	if not ok:
		return
	_beep(true)
	match MAIN[main_i]:
		"JOGAR":
			_open_route()
		"ARMAS":
			screen = "armas"
			arm_i = Armas.ORDER.find(Save.data["weapon"])
			g.show_stage("armas")
			_restart_demo()
		"ROUPAS":
			screen = "roupas"
			var worn := maxi(Loja.row(Save.data["outfit"]) - 1, 0)
			tab = worn / Loja.HALF
			out_i = worn % Loja.HALF
			g.show_stage("roupas")
			wait_t = 0.12 if Save.data["outfit"] == "" else -1.0
		"SALVOS":
			screen = "salvos"
			slot_i = Save.slot
			_read_slots()
		"AJUDA":
			screen = "ajuda"
		"OPÇÕES":
			h.get_tree().paused = true
			h.open_menu()
		"SAIR":
			ask = "sair"

func _leave() -> void:
	screen = ""
	wait_t = -1.0
	g.show_stage("menu")
	Settings.save()
	_beep()

const Travel:=preload("res://scripts/viagem.gd")
var campaign_focus:=true

func _open_route()->void:
	var resume:int=g.resume_stage()
	screen="mapa" if resume<10 else "bosque"
	map_i=resume if resume<10 else 0
	g.bosque.chosen=resume-10 if resume>=10 else int(Save.data.bosque.at)
	campaign_focus=true

func _pick(i:int)->void:
	screen="bosque" if i>=10 else "mapa"
	if i>=10:g.bosque.chosen=i-10
	else:map_i=i
	campaign_focus=false
	bump_t=.16
	_beep()

func _play_route(campaign:bool)->void:
	_beep(true)
	if campaign:g.continue_campaign()
	else:g.visit_stage(10+g.bosque.chosen if screen=="bosque" else map_i)

func _map(ok:bool,back:bool,move:Vector2i,turn:int,extra:bool)->void:
	var forest:=screen=="bosque"
	var i:int=g.bosque.chosen if forest else map_i
	if back:
		screen="mapa" if forest else ""
		campaign_focus=false
		_beep()
	elif extra or turn>0:
		_pick(map_i if forest else 10+g.bosque.chosen)
	elif turn<0:
		_play_route(not campaign_focus)
	elif move!=Vector2i.ZERO:
		if forest:
			_pick(posmod(10+i+move.x+move.y,15))
		elif move.y!=0:
			_pick(9-i)
		else:
			var next:=i+move.x*(1 if i<5 else -1)
			_pick(posmod(next,15))
	elif ok:
		_play_route(campaign_focus)

func _arms(ok: bool, back: bool, move: Vector2i) -> void:
	var kind: String = Armas.ORDER[arm_i]
	if back:
		_leave()
	elif move != Vector2i.ZERO:
		var to := arm_i + move.x + move.y * ARM_COLS
		if to < 0 or to >= Armas.ORDER.size():
			return
		arm_i = to
		_restart_demo()
		_beep()
	elif ok:
		if kind in Save.data["weapons"]:
			Save.data["weapon"] = kind
			Save.store()
			_beep(true)
		else:
			_ask_buy(int(Armas.INFO[kind]["price"]))

func _outfit() -> Array:
	return Loja.OUTFITS[tab * Loja.HALF + out_i]

func _outfits(ok: bool, back: bool, move: Vector2i, turn: int) -> void:
	if back:
		_leave()
		return
	if turn != 0:
		_go_tab(tab + turn)
	elif move != Vector2i.ZERO:
		var col := out_i % COLS + move.x
		if col < 0 or col >= COLS:
			_go_tab(tab + move.x)
			return
		out_i = posmod(out_i + move.y * COLS, Loja.HALF) if move.y != 0 else out_i + move.x
		wait_t = 0.12
		_beep()
	elif ok:
		var o := _outfit()
		if Save.data["outfit"] == o[0]:
			_wear("")
		elif o[0] in Save.data["outfits"]:
			_wear(o[0])
		else:
			_ask_buy(int(o[2]))

func _go_tab(to: int) -> void:
	tab = posmod(to, TABS.size())
	neon_i = 0
	_beep()
	if tab == 2:
		g.player.wear_outfit("")
		wait_t = -1.0
	else:
		wait_t = 0.12

func _wear(id: String) -> void:
	Save.data["outfit"] = id
	Save.store()
	g.player.wear_outfit(id if id != "" or tab == 2 else str(_outfit()[0]))
	_beep(true)

func _ask_buy(price: int) -> void:
	if int(Save.data["wallet"]) < price:
		g.audio.sfx("menu", 0.0)
		return
	ask = "comprar"
	_beep()

func _confirm() -> void:
	var what := ask
	ask = ""
	if what == "sair":
		g.request_exit()
	elif what == "apagar":
		Save.erase(slot_i)
		_read_slots()
		g.wear_saved()
		_beep()
	elif screen == "armas":
		var kind: String = Armas.ORDER[arm_i]
		if Save.buy("weapons", kind, int(Armas.INFO[kind]["price"])):
			Save.data["weapon"] = kind
			Save.store()
			_celebrate()
	elif Save.buy("outfits", _outfit()[0], int(_outfit()[2])):
		_wear(_outfit()[0])
		_celebrate()

func _celebrate() -> void:
	g.audio.sfx("energia", 0.0)
	party_t = 2.2
	party.clear()
	for i in 46:
		party.append({"x": randf_range(0.0, Hud.W), "y": randf_range(-120.0, 10.0), "v": randf_range(70.0, 130.0), "t": randf() * 5.0, "c": [Hud.GOLD, Hud.PINK, Hud.TEAL, Color("8fd8ff"), Color("c9a0ff")].pick_random()})

## Linhas da aba neon: roupa clássica, depois [personagem, peça], luz.
func _neon_rows() -> Array:
	var rows: Array = [["festa", 0]]
	for who in ["isis", "flor"]:
		for i in Outfit.PARTS[who].size():
			rows.append([who, i])
		rows.append([who, -1])
	rows.append(["luz", 0])
	return rows

func _neon(ok: bool, back: bool, move: Vector2i, turn: int) -> void:
	var rows := _neon_rows()
	var row: Array = rows[neon_i]
	if back:
		_leave()
	elif turn != 0 or (row[0] == "festa" and move.x != 0):
		_go_tab(tab + (turn if turn != 0 else move.x))
	elif move.y != 0:
		neon_i = posmod(neon_i + move.y, rows.size())
		_beep()
	elif ok or move.x != 0:
		if row[0] == "festa":
			_wear("")
			return
		if row[0] == "luz":
			Settings.light = posmod(Settings.light + (move.x if move.x != 0 else 1), Outfit.LIGHTS.size())
		elif row[1] < 0:
			# Liga tudo; se já está tudo ligado, volta para a roupa de sempre.
			var all_on := true
			for i in Outfit.PARTS[row[0]].size():
				all_on = all_on and Outfit.is_on(row[0], i)
			Outfit.set_all(row[0], not all_on)
		else:
			Outfit.toggle(row[0], row[1])
		_beep(true)
		g.dress()

func _read_slots() -> void:
	slots.clear()
	for i in Save.SLOTS:
		slots.append(Save.peek(i))

func _slots(ok: bool, back: bool, move: Vector2i, extra: bool) -> void:
	if back:
		screen = ""
		_beep()
	elif move.y != 0:
		slot_i = posmod(slot_i + move.y, Save.SLOTS)
		_beep()
	elif extra and not slots[slot_i].is_empty():
		ask = "apagar"
		_beep()
	elif ok:
		g.save_now()
		Save.use(slot_i)
		Settings.slot = slot_i
		Settings.save()
		g.wear_saved()
		screen = ""
		main_i = 1
		_beep(true)

# --- demonstração dos combos -------------------------------------------------

func _restart_demo() -> void:
	demo_t = 0.0
	demo_c = 0
	demo_k = 0
	g.player.equip(Armas.ORDER[arm_i])
	g.player.set_state(Actor.State.IDLE, "idle")

## A Isis mostra sozinha cada combo da lista, um de cada vez, com um respiro entre eles.
func demo_pad(delta: float) -> Dictionary:
	var p: Player = g.player
	var pad := {"dir": Vector2.ZERO, "attack": false, "strong": false}
	demo_t += delta
	if demo_t < 0.7:
		return pad
	var combo: String = Armas.INFO[Armas.ORDER[arm_i]]["combos"][demo_c][0]
	var free := p.state == Actor.State.IDLE
	if demo_k < combo.length():
		var f := p.frame_index()
		var due := free if demo_k == 0 else (free or (p.state == Actor.State.ATTACK and f >= int(p.move.get("cancel", 0)) - 1))
		if due and p.buf == "":
			pad["attack" if combo[demo_k] == "M" else "strong"] = true
			demo_k += 1
			demo_gap = 0.0
	elif free:
		demo_gap += delta
		if demo_gap > 0.6:
			demo_gap = 0.0
			demo_k = 0
			demo_c = (demo_c + 1) % (Armas.INFO[Armas.ORDER[arm_i]]["combos"] as Array).size()
	return pad

var demo_gap: float = 0.0

# --- desenho -------------------------------------------------------------------

func draw() -> void:
	if drawn_screen!=screen and not Settings.still_camera:entrada_t=.19
	drawn_screen = screen
	drawn_ask = ask
	hot.clear()
	match screen:
		"":
			_draw_main()
		"colecao":
			_draw_collection()
		"album":
			_draw_album()
		"mapa":
			_draw_map()
		"bosque":
			_draw_bosque()
		"armas":
			_draw_arms()
		"roupas":
			_draw_outfits()
		"salvos":
			_draw_slots()
		"ajuda":
			_draw_help()
		"versao":
			versao.desenhar(self)
	if ask != "":
		_draw_ask()
	_draw_party()
	if entrada_t>0.:
		for side in [0,480]:
			ArMenu.glow(h,Vector2(side,135),Vector2(88,188),Color("ffcc99",entrada_t*1.1))

## Botão que confirma e botão que volta, no aparelho de quem joga.
func _ok_name() -> String:
	return g.label("jump") if g.using_pad else "ENTER"

func _back_name() -> String:
	return g.label("special") if g.using_pad else "ESC"

## Moedas guardadas, com o ícone girando devagar.
func _wallet(right: float, y: float, n: int, color: Color = Hud.GOLD, size: int = 1) -> void:
	var text := str(n)
	var w := PixelFont.width(text, size)
	PixelFont.draw(h, Vector2(right - w, y), text, color, size)
	_coin(Vector2(right - w - 24, y - 6 + (size - 1) * 5))

func _coin(at: Vector2) -> void:
	h.draw_texture_rect_region(h.coin, Rect2(at, Vector2(24, 24)), Rect2((int(h.clock * 7.0) % 8) * 24, 0, 24, 24))

func _mid(r: Rect2, y: float, text: String, color: Color, size: int = 1) -> void:
	PixelFont.draw(h, r.position + Vector2(floorf((r.size.x - PixelFont.width(text, size)) * 0.5), y), text, color, size)

func _pulse() -> float:
	return 0.5 if Settings.still_camera else 0.5 + 0.5 * sin(h.clock * 3.0)

## Botão grande de ação: desenho, texto e a tecla que faz aquilo.
func _action(r: Rect2, what: String, picture: String, text: String, key: String, fill: Color, live: bool = true) -> void:
	if live:
		Moldura._round(h,r.grow(4),Color(1.0,0.78,0.35,0.08+0.08*_pulse()),8)
	Moldura.panel(h, r, fill, Moldura.GOLD if live else SOFT)
	var x := r.position.x + 6
	if h.touch_hints():
		var span:=PixelFont.width(text)+(24 if picture!="" else 0)
		x=maxf(x,floorf(r.get_center().x-span*0.5)-2)
	elif key != "":
		x += Moldura.key(h, Vector2(x, r.position.y + (r.size.y - 16) * 0.5), key, g.using_pad) + 2
	if picture != "":
		Moldura.sign(h, picture, Vector2(x + 11, r.position.y + r.size.y * 0.5))
		x += 24
	PixelFont.draw(h, Vector2(x + 2, floorf(r.position.y + (r.size.y - 11) * 0.5)), text, Hud.CREAM)
	if what != "":
		hot.append([r, what, 0])

func _back_button(at: Vector2) -> void:
	var w := PixelFont.width(_back_name()) + 12.0
	var r := Rect2(at, Vector2(maxf(w, 20.0) + 52, 18))
	Moldura.panel(h, r, Color("43324c"), SOFT)
	if h.touch_hints():
		h.touch_icon("toy_prev",at+Vector2(13,9))
	var kw := 16.0 if h.touch_hints() else Moldura.key(h, at + Vector2(3, 1), _back_name(), g.using_pad)
	PixelFont.draw(h, at + Vector2(kw + 8, 4), "Voltar", Hud.CREAM)
	hot.append([r, "back", 0])

## O que dá para comprar agora: "weapons" ou "outfits".
func can_buy(what: String) -> bool:
	return g.cheapest(what) <= int(Save.data["wallet"])

const PLAY := preload("res://assets/ui_v021/jogar.png")
func _draw_main() -> void:
	h._dim(0.13)
	ArMenu.glow(h,Vector2(241,44),Vector2(175,76),Color("190f32dd"))
	var bob:=0.0 if Settings.still_camera else roundf(sin(h.clock*1.9)*1.5)
	h.draw_texture(h.logo, Vector2(90,2+bob))
	# Uma só bancada de atalhos deixa espaço para o parque e a dupla.
	Moldura.panel(h,Rect2(7,220,466,44),Moldura.NIGHT,Color("76619a"))
	for j in 2:
		var r:=Rect2(11+364*j,224,94,36)
		Moldura.panel(h,r,Color("493268"),Color("9372ae"))
		Moldura.pin(h,j,r.position+Vector2(16,18))
		var label:String="Álbum" if j==0 else "Coleção"
		PixelFont.draw(h,r.position+Vector2(32,12 if h.touch_hints() else 4),label,Hud.CREAM)
		if not h.touch_hints():
			Moldura.key(h,r.position+Vector2(32,17),g.label("toy" if j==0 else "toy_next"),g.using_pad)
		hot.append([r,"album" if j==0 else "colecao",0])
	for i in MAIN.size():
		var on:=i==main_i and ask==""
		var hop:=0.0 if Settings.still_camera or not on else roundf(3*sin(bump_t/0.16*PI))
		var r:Rect2
		if i<BIG:
			r=[Rect2(80,129,82,72),Rect2(175,113,130,94),Rect2(318,129,82,72)][i]
			r.position.y-=hop
			ArMenu.glow(h,r.get_center()+Vector2(0,8),r.size*.86,Color("190d2cf0"))
			if on:ArMenu.glow(h,r.get_center(),r.size*.8,Color("ffb555",.49+.15*_pulse()))
			if i==1:
				h.draw_texture(PLAY,r.position,Color.WHITE if on else Color("c0accc"))
				_mid(r,60,"JOGAR",Hud.CREAM,2)
			else:
				Moldura._round(h,Rect2(r.position+Vector2(-1,6),r.size+Vector2(2,0)),Color("160d27"),6)
				Moldura.panel(h,r,Color("524084") if i==0 else Color("673467"),Hud.GOLD if on else Color("ad86d0"))
				var center:=r.position+Vector2(41,30)
				if i==0:
					h.draw_texture_rect_region(Moldura.tex("armas"),Rect2(center-Vector2(32,32),Vector2(64,64)),Rect2(Armas.ORDER.find(Save.data.weapon)*64,0,64,64))
				else:
					Moldura.icon(h,"roupas",center)
				Moldura._round(h,Rect2(r.position+Vector2(2,53),Vector2(78,17)),Moldura.NIGHT,4)
				_mid(r,56,MAIN[i].capitalize(),Hud.GOLD if on else Hud.CREAM)
				if can_buy("weapons" if i==0 else "outfits"):
					Moldura.sign(h,"presente",Vector2(r.end.x-5,r.position.y+5+bob))
			if on:
				for side in [-1,1]:
					var px:float=r.get_center().x+(r.size.x*.5+4)*side
					Moldura.twinkle(h,Vector2(px,r.get_center().y+bob),Hud.GOLD,4)
					Moldura.twinkle(h,Vector2(px-side*8,r.position.y-2),Hud.CREAM,2)
		else:
			r=Rect2(116+(i-BIG)*64,224,56,36)
			if on:
				Moldura.panel(h,r,LILAC,Hud.GOLD)
				Moldura.twinkle(h,r.position+Vector2(5,18),Hud.GOLD,3)
			Moldura.icon(h,["salvos","ajuda","opcoes","sair"][i-BIG],r.position+Vector2(28,10-hop),true)
			_mid(r,25,MAIN[i].capitalize(),Hud.GOLD if on else Hud.CREAM)
		hot.append([r,"main",i])
	_draw_goal_card(Rect2(385,8,87,44))

## Próximo presente: o que está mais perto de ser comprado e quanto falta para encher a barra.
func _draw_goal_card(r: Rect2) -> void:
	Moldura.panel(h, r, Moldura.NIGHT, Moldura.GOLD)
	_wallet(r.end.x - 8, r.position.y + 3, int(Save.data["wallet"]), Hud.GOLD, 1 if int(Save.data.wallet)>999 else 2)
	var price: int = mini(g.cheapest("weapons"), g.cheapest("outfits"))
	if price < 9999:
		Moldura.sign(h, "presente", Vector2(r.position.x + 13, r.end.y - 12))
		Moldura.fill_bar(h, Rect2(r.position.x + 27, r.end.y - 13, r.size.x - 35, 5), float(Save.data["wallet"]) / price)

func _side_panel(title: String) -> void:
	h.draw_rect(Rect2(0, 0, Hud.W, Hud.H), Color(Hud.INK, 0.25))
	var decor:=preload("res://scripts/oficina.gd")
	for side in [13,201]:
		h.draw_line(Vector2(side,0),Vector2(side,64),Color("ffca8a"),1)
		decor.piece(h,8 if title=="ROUPAS" else 7,Vector2(side,66+sin(h.clock*2.)*2),28)
		decor.piece(h,5 if title=="ROUPAS" else 13,Vector2(side+7,242),37)
	Moldura.frame(h, Rect2(X0 + 8, 12, 250, 248), h.clock, Moldura.NIGHT,false)
	Moldura.heading(h,14,title,X0+22+floori(PixelFont.width(title,2)*.5))
	_wallet(452, 14, int(Save.data["wallet"]), Hud.GOLD, 1 if int(Save.data.wallet)>99999 else 2)
	_back_button(Vector2(8, 8))

## Cartão da loja: fundo, preço com a barra enchendo, e a marca do que já é dela.
func _card(r: Rect2, on: bool, mine: bool, using: bool, price: int) -> void:
	var rich := int(Save.data["wallet"]) >= price
	if on:
		Moldura._round(h,r.grow(4), Color(1.0, 0.85, 0.45, 0.12 + 0.1 * _pulse()),7)
	Moldura.panel(h, r, LILAC if on else (Color("3c4a62") if mine else Color("35284f")), Moldura.GOLD if on else (Hud.TEAL if using else Color("574779")))

	if on:
		ArMenu.glow(h,r.get_center(),r.size*.55,Color("ffb36b66"))
		Moldura.twinkle(h,r.position+Vector2(2,3),Hud.CREAM,3)

func _card_state(r: Rect2, mine: bool, using: bool, price: int, focus:bool) -> void:
	var rich := int(Save.data["wallet"]) >= price
	if using:
		Moldura.sign(h, "certo", r.position + Vector2(r.size.x - 9, 9))
	elif not mine:
		h.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 14), Vector2(r.size.x, 14)), Color(Hud.INK, 0.78))
		var w := PixelFont.width(str(price))
		PixelFont.draw(h, r.position + Vector2(r.size.x - w - 3, r.size.y - 16), str(price), Hud.GOLD if rich else Hud.CREAM)
		h.draw_texture_rect_region(h.coin, Rect2(r.position + Vector2(r.size.x - w - 25, r.size.y - 23), Vector2(24, 24)), Rect2(0, 0, 24, 24))
		Moldura.fill_bar(h, Rect2(r.position + Vector2(1, r.size.y - 3), Vector2(r.size.x - 2, 2)), float(Save.data["wallet"]) / price)
		if rich:
			Moldura.twinkle(h,r.position+Vector2(r.size.x-5,5),Hud.GOLD,2)

	if focus:
		var x:=r.position.x-2
		var y:=r.get_center().y
		h.draw_colored_polygon(PackedVector2Array([Vector2(x-2,y-6),Vector2(x+6,y),Vector2(x-2,y+6)]),Hud.INK)
		h.draw_colored_polygon(PackedVector2Array([Vector2(x-1,y-4),Vector2(x+4,y),Vector2(x-1,y+4)]),Hud.GOLD)

## O botão grande embaixo da prévia: usar, tirar, comprar ou quanto falta.
func _buy_button(mine: bool, using: bool, price: int, wear: String, off: String) -> void:
	var r := Rect2(14, 232, 184, 28)
	var need := price - int(Save.data["wallet"])
	if using and off == "":
		Moldura.panel(h, r, Color("2f5a58"), Hud.TEAL)
		Moldura.sign(h, "certo", r.position + Vector2(50, 14))
		PixelFont.draw(h, r.position + Vector2(66, 9), "Em uso", Hud.CREAM)
	elif using:
		_action(r, "ok", "", off, _ok_name(), Color("43324c"))
	elif mine:
		_action(r, "ok", "certo", wear, _ok_name(), Color("236250"))
	elif need <= 0:
		_action(r, "ok", "presente", "Comprar", _ok_name(), Color("9c285a"))
		_wallet(r.end.x - 6, r.position.y + 9, price)
	else:
		Moldura.panel(h, r, Moldura.NIGHT, Color("7a6494"))
		Moldura.sign(h, "cadeado", r.position + Vector2(14, 14))
		PixelFont.draw(h, r.position + Vector2(30, 4), "Faltam %d moedas" % need, Hud.CREAM)
		Moldura.fill_bar(h, Rect2(r.position + Vector2(30, 18), Vector2(144, 5)), float(Save.data["wallet"]) / price)

func _draw_arms() -> void:
	_side_panel("ARMAS")
	for i in Armas.ORDER.size():
		var kind: String = Armas.ORDER[i]
		var price: int = Armas.INFO[kind]["price"]
		var r := Rect2(X0 + 18 + (i % ARM_COLS) * 60, 40 + (i / ARM_COLS) * 58, 52, 50)
		var on := i == arm_i
		var mine: bool = kind in Save.data["weapons"]
		_card(r, on, mine, Save.data["weapon"] == kind, price)
		h.draw_texture_rect_region(Moldura.tex("armas"), Rect2(r.position + Vector2(1, 0), Vector2(50, 48)), Rect2(i * 64 + 7, 6, 50, 48))
		_card_state(r, mine, Save.data["weapon"] == kind, price, on)
		hot.append([r, "arm", i])
	var now: Dictionary = Armas.INFO[Armas.ORDER[arm_i]]
	PixelFont.draw(h, Vector2(X0 + 18, 154), now["name"], Hud.GOLD)
	var combos: Array = now["combos"]
	var strong:String="Forte" if h.touch_hints() else g.label("strong")
	var attack:String="Ataque" if h.touch_hints() else g.label("attack")
	var chain:="%s x10" % attack
	if arm_i==0:chain+="   |   %s > %s x9" % [strong,attack]
	PixelFont.draw(h, Vector2(X0+18,247 if arm_i==0 else 251), chain, Hud.TEAL)
	for i in combos.size():
		var y := 170.0 + i * 16
		var x := X0 + 18
		if i == demo_c:
			h.draw_rect(Rect2(X0 + 14, y - 1, 238, 17), LILAC)
		for c in str(combos[i][0]):
			var action:="strong" if c=="F" else "attack"
			if h.touch_hints():
				h.touch_icon(action,Vector2(x+7,y+8))
				x+=16
			else:
				x += Moldura.key(h, Vector2(x, y), g.label(action), g.using_pad) + 1
		PixelFont.draw(h, Vector2(X0 + 86, y + 2), combos[i][1], Hud.GOLD if i == demo_c else Hud.CREAM)
	var id: String = Armas.ORDER[arm_i]
	_buy_button(id in Save.data["weapons"], Save.data["weapon"] == id, now["price"], "Usar esta", "")

func _draw_outfits() -> void:
	_side_panel("ROUPAS")
	if h.touch_hints():
		for side in [-1,1]:
			var center:=Vector2(X0+(20 if side<0 else 246),45)
			h.touch_icon("toy_prev" if side<0 else "toy_next",center)
			hot.append([Rect2(center-Vector2(11,10),Vector2(22,20)),"tab",posmod(tab+side,TABS.size())])
	else:
		Moldura.key(h, Vector2(X0 + 12, 37), g.label("toy_prev"), g.using_pad)
		Moldura.key(h, Vector2(X0 + 239, 37), g.label("toy_next"), g.using_pad)
	for i in TABS.size():
		var r := Rect2(X0 + 34 + i * 68, 38, 64, 14)
		Moldura.panel(h, r, Color("a73475") if i == tab else Color("43324c"), Moldura.GOLD if i == tab else Color("7a6494"))
		_mid(r, 2, TABS[i], Hud.CREAM if i == tab else SOFT)
		hot.append([r, "tab", i])
	if tab == 2:
		_draw_neon()
		return
	for i in Loja.HALF:
		var o: Array = Loja.OUTFITS[tab * Loja.HALF + i]
		var r := Rect2(X0 + 17 + (i % COLS) * 49, 60 + (i / COLS) * 60, 42, 53)
		var mine: bool = o[0] in Save.data["outfits"]
		var worn: bool = Save.data["outfit"] == o[0]
		_card(r, i == out_i, mine, worn, o[2])
		var n := tab * Loja.HALF + i + 1
		h.draw_texture_rect_region(vitrine, r, Rect2((n % 8) * 46 + 2, (n / 8) * 53, 42, 53))
		_card_state(r, mine, worn, o[2], i==out_i)
		hot.append([r, "out", i])
	var now := _outfit()
	_mid(Rect2(X0 + 8, 242, 250, 14), 1, now[1], Hud.GOLD)
	_buy_button(now[0] in Save.data["outfits"], Save.data["outfit"] == now[0], now[2], "Vestir", "Tirar a roupa")

func _draw_neon() -> void:
	var rows := _neon_rows()
	var y := 59
	var last := ""
	for i in rows.size():
		var row: Array = rows[i]
		var who: String = row[0]
		if Outfit.PARTS.has(who) and who != last:
			PixelFont.draw(h, Vector2(X0 + 18, y), Outfit.NAMES[who], Hud.TEAL)
			y += 13
		last = who
		var on := i == neon_i
		var color := Hud.GOLD if on else Hud.CREAM
		if on:
			Moldura._round(h,Rect2(X0+14,y-1,238,13),LILAC,3)
			Moldura.twinkle(h,Vector2(X0+20,y+5),Hud.GOLD,3)
		var x := X0 + 28
		if who == "festa":
			PixelFont.draw(h, Vector2(x, y), "Vestido de festa", color)
			if Save.data["outfit"] == "":
				Moldura.sign(h, "certo", Vector2(452, y + 5))
		elif who == "luz":
			PixelFont.draw(h, Vector2(x, y), "Cor da luz", color)
			for k in Outfit.LIGHTS.size():
				h.draw_rect(Rect2(380 + k * 16, y, 12, 11), Hud.CREAM if k == Settings.light else Hud.INK)
				h.draw_rect(Rect2(382 + k * 16, y + 2, 8, 7), Outfit.LIGHTS[k][1])
		elif row[1] < 0:
			PixelFont.draw(h, Vector2(x, y), "Tudo de uma vez", color)
		else:
			PixelFont.draw(h, Vector2(x, y), str(Outfit.PARTS[who][row[1]]), color)
			var neon := Outfit.is_on(who, row[1])
			# Chavinha: para a direita é neon.
			Moldura._round(h,Rect2(428,y+1,26,10),Hud.INK,4)
			Moldura._round(h,Rect2(429,y+2,24,8),Outfit.light().darkened(0.3) if neon else Color("4a3a66"),3)
			Moldura._round(h,Rect2(443 if neon else 430,y+2,9,8),Hud.CREAM,3)
		hot.append([Rect2(X0 + 14, y - 1, 238, 13), "neon", i])
		y += 13
	_action(Rect2(14, 232, 184, 28), "ok", "certo", "Trocar", _ok_name(), Color("236250"))

func _draw_map()->void:
	var forest:=screen=="bosque"
	var points:Array=Travel.FOREST if forest else Travel.PARK
	var i:int=g.bosque.chosen if forest else map_i
	var at:=i+10 if forest else i
	var resume:int=g.resume_stage()
	Travel.draw(h,g,points,i,10 if forest else 0)
	h.draw_rect(Rect2(0,0,480,32),Color("201836"))
	h.draw_rect(Rect2(0,31,480,1),Color("9766a5"))
	_back_button(Vector2(7,6))
	for side in 2:
		var focused:bool=side==int(forest)
		var box:=Rect2(101+side*138,3,135,26)
		var label:="Parque Lua Doce" if side==0 else "Bosque dos Sonhos"
		Moldura.panel(h,box,Color("654063") if focused else Color("352752"),Hud.GOLD if focused else SOFT)
		_mid(box,11,label,Hud.GOLD if focused else Hud.CREAM)
		hot.append([box.grow(1),"world",side])
	if h.touch_hints():
		var score:=0
		for n in points.size():score+=int(g.stage_done(n+10 if forest else n))
		_mid(Rect2(377,0,103,32),11,"%d / %d"%( [score,points.size()] ),Hud.GOLD)
	else:
		_action(Rect2(381,4,93,24),"swap","","Trocar",g.label("toy"),Color("34284a"),false)
	for n in points.size():
		var point:Vector2=points[n]
		hot.append([Rect2(point-Vector2(39,44),Vector2(78,64)),"map",n+10 if forest else n])
	h.draw_rect(Rect2(0,195,480,75),Color("201836"))
	h.draw_rect(Rect2(0,195,480,2),Color("a17491"))
	Moldura.panel(h,Rect2(6,204,96,56),Color("352345"),Hud.GOLD)
	if forest:
		h.draw_texture_rect(Travel.Trees.CLOUDS,Rect2(10,208,88,48),false)
		Travel.landmark(h,Vector2(54,256),at,h.clock)
	else:
		h.draw_texture_rect(cards[i],Rect2(10,208,88,48),false)
	var title:String=g.bosque.NAMES[i] if forest else str(Caminho.LIST[i][0]).capitalize().replace(" Do "," do ").replace(" Da "," da ").replace(" Dos "," dos ").replace(" E "," e ")
	var badge:="Concluída" if g.stage_done(at) else "Descoberta" if g.stage_open(at) else "Inédita"
	var restored:=[1,3,4,8,9].find(at)
	if not forest and restored>=0 and g.restaurado(restored):
		badge="Restaurada"
		h.draw_circle(Vector2(90,216),7,Hud.INK)
		Moldura.sign(h,"estrela",Vector2(90,216),Hud.GOLD)
	PixelFont.draw(h,Vector2(111,204),"%02d  %s"%[at+1,title],Hud.GOLD)
	PixelFont.draw(h,Vector2(111,219),Travel.TASKS[at],Hud.CREAM)
	var reward:="Fotos  %d/3"%g.bosque.photo_count() if forest else "Estrelas  %d/30"%Save.data.luzes.size()
	PixelFont.draw(h,Vector2(111,234),badge+"   "+reward,Hud.TEAL)
	PixelFont.draw(h,Vector2(111,251),"Só a campanha salva",SOFT)
	var story:="Recomeçar" if g.campaign_complete() else "Começar" if Save.fresh() and resume==0 else "Continuar"
	var key:=_ok_name()
	_action(Rect2(319,201,154,29),"story","",story+" %02d"%(resume+1),key if campaign_focus else g.label("toy_prev"),Color("196457") if campaign_focus else Color("333054"),campaign_focus)
	_action(Rect2(319,235,154,29),"visit","","Fase livre %02d"%(at+1),g.label("toy_prev") if campaign_focus else key,Color("333054") if campaign_focus else Color("683859"),not campaign_focus)

func _draw_collection() -> void:
	h.draw_rect(Rect2(0,0,480,270),Moldura.NIGHT)
	_back_button(Vector2(9,8))
	Moldura.heading(h,6,"COLEÇÃO")
	PixelFont.centered(h,26,"Comum + 5 repetidos por nível. Os poderes se somam!",Hud.CREAM)
	for i in 4:
		var x:=12+i*116
		var title:String=["Incomum","Raro","Épico","Lendário"][i]
		var perk:String=["Proteção","+1 fruta","+1 vida","2 bolhas"][i]
		PixelFont.draw(h,Vector2(x,39),title+" "+perk,Colecao.COLORS[i+1])
	for x in [174,306]: Moldura.pin(h,2,Vector2(x,19))
	for i in Player.TOYS.size():
		var kind: String = Player.TOYS.keys()[i]
		var data: Dictionary = Player.TOYS[kind]
		var known: bool = Save.data["found"].has(kind)
		var p := Vector2(13+i%3*154,52+i/3*48)
		var ink := Colecao.color(kind) if known else SOFT
		Moldura.panel(h,Rect2(p,Vector2(145,40)),LILAC if known else Color("342949"),ink if known else Color("614d80"))
		PixelFont.draw(h,p+Vector2(7,5),data["name"],Hud.CREAM if known else SOFT)
		if known:
			preload("res://scripts/raridade_fx.gd").badge(h,p+Vector2(122,15),kind,25)
		var amount := "MAX" if Colecao.rank(kind)==4 else "%d/5" % (Colecao.count(kind)%5)
		if not known:
			Moldura.sign(h,"cadeado",p+Vector2(130,22),Color(1,1,1,.6))
		PixelFont.draw(h,p+Vector2(7,22),Colecao.label(kind)+"  "+amount if known else "Procure nas caixas",ink if known else Color("ae9fc1"))
	var scarf: String = ["ORIGINAL","CEREJA","MENTA","SOL"][Save.data["scarf"]]
	const Wardrobe := preload("res://scripts/figurino_flor.gd")
	var selected := Wardrobe.index()
	var available := Wardrobe.limit(int(Save.data.places))
	_action(Rect2(12,210,188,30),"ok","","LENÇO  "+scarf,_ok_name(),LILAC)
	_action(Rect2(266,210,199,30),"erase","","TRAJE  "+Wardrobe.NAMES[selected],g.label("toy"),Color("285272"))
	var f := 0 if Settings.still_camera else int(h.clock*8.0)%8
	h.draw_texture_rect_region(Wardrobe.sheet(""),Rect2(200,191,66,60),Rect2(66*f,0,66,60))
	PixelFont.draw(h,Vector2(13,249),"Lenços nas paradas 02, 04 e 06",Hud.CREAM)
	var hint := "5 trajes da Flor" if available==5 else "Novo traje na parada %02d"%Wardrobe.PLACES[available+1]
	PixelFont.draw(h,Vector2(267,249),hint,Hud.TEAL)

func _draw_album() -> void:
	album.draw(self)

## Calcula a próxima parada sem carregar outra campanha nem trocar o perfil atual.
func _slot_destination(d: Dictionary) -> String:
	var forest: Dictionary = d.get("bosque",{})
	var progress: Dictionary = d.get("run",{})
	var index:=clampi(int(progress.get("at",0)),0,9)
	if progress.is_empty():
		var forest_index:=clampi(int(forest.get("at",0)),0,4)
		var park_done:=int(d.get("clears",0))>0
		var forest_running:bool=not d.get("forest_run",{}).is_empty()
		if park_done and not forest_running and int(forest.get("vitorias",0))>0:
			return "Aventura completa"
		if forest_running or park_done or forest_index>0:
			return "%02d  %s"%[11+forest_index,g.bosque.NAMES[forest_index]]
	return "%02d  %s"%[index+1,str(Caminho.LIST[index][0]).capitalize().replace(" E "," e ").replace(" Do "," do ").replace(" Da "," da ").replace(" Dos "," dos ")]

func _draw_slots() -> void:
	h._dim(0.67)
	_book_sides()
	Moldura.frame(h, Rect2(60, 14, 360, 242), h.clock)
	Moldura.heading(h,17,"JOGOS SALVOS")
	_back_button(Vector2(68, 20))
	for i in Save.SLOTS:
		var d: Dictionary = slots[i]
		var r := Rect2(74, 48 + i * 60, 332, 50)
		var on := i == slot_i
		if on:
			Moldura._round(h,r.grow(5),Color(1.0,0.85,0.45,0.12+0.1*_pulse()),9)
		Moldura.panel(h, r, LILAC if on else Color("372c51"), Moldura.GOLD if on else Color("665483"))
		ArMenu.glow(h,r.position+Vector2(17,25),Vector2(16,22),Color("ffbd6e42"))
		h.draw_rect(Rect2(r.position+Vector2(32,8),Vector2(1,34)),Color("ffcc7677"))
		PixelFont.draw(h, r.position + Vector2(9, 14), str(i + 1), Hud.GOLD, 2)
		if d.is_empty():
			Moldura.pin(h,2,r.position+Vector2(56,25))
			PixelFont.draw(h,r.position+Vector2(84,19),"Começar um novo jogo",Hud.CREAM)
			hot.append([r, "slot", i])
			continue
		var n := Loja.row(d["outfit"])
		h.draw_texture_rect_region(vitrine, Rect2(r.position + Vector2(30, 0), Vector2(46, 50)), Rect2((n % 8) * 46, (n / 8) * 53, 46, 50))
		PixelFont.draw(h,r.position+Vector2(84,4),_slot_destination(d),Hud.CREAM)
		# Mesmas cores e ordem do mapa. O intervalo marca a passagem ao Bosque.
		var forest: Dictionary = d.get("bosque",{})
		var opened:=int(forest.get("aberto",1))
		if opened==1 and d.get("forest_run",{}).is_empty() and int(d.get("clears",0))==0:opened=0
		for k in 15:
			var x:=84+k*12+(6 if k>=10 else 0)
			var reached:=k<int(d.get("places",1)) if k<10 else k-10<opened
			var ink:=Hud.GOLD if k<10 else Hud.TEAL
			h.draw_rect(Rect2(r.position+Vector2(x,20),Vector2(10,6)),Hud.INK)
			h.draw_rect(Rect2(r.position+Vector2(x+1,21),Vector2(8,4)),ink if reached else Color("4a3a66"))
		PixelFont.draw(h, r.position + Vector2(84, 33), "Armas %d    Roupas %d" % [d["weapons"].size(), d["outfits"].size() - 1], Color("ffd0e2"))
		_wallet(r.end.x - 8, r.position.y + 4, int(d["wallet"]))
		if i == Save.slot:
			PixelFont.draw(h,r.position+Vector2(268,33),"Atual",Hud.TEAL)
			Moldura.sign(h, "certo", r.position + Vector2(r.size.x - 14, 37))
		hot.append([r, "slot", i])
	if slots[slot_i].is_empty():
		_action(Rect2(170, 228, 140, 24), "ok", "seta", "Começar", _ok_name(), Color("236250"))
	else:
		_action(Rect2(100, 228, 140, 24), "ok", "certo", "Usar este", _ok_name(), Color("236250"))
		var r := Rect2(280, 231, 100, 18)
		Moldura.panel(h, r, Color("43324c"), SOFT)
		var kw := floorf((r.size.x-PixelFont.width("Apagar"))*0.5)-8 if h.touch_hints() else Moldura.key(h, r.position + Vector2(3, 1), g.label("toy"), g.using_pad)
		PixelFont.draw(h, r.position + Vector2(kw + 8, 4), "Apagar", SOFT)
		hot.append([r, "erase", 0])

func _book_sides()->void:
	var decor:=preload("res://scripts/oficina.gd")
	for side in [29,451]:
		var y:=68. if Settings.still_camera else 68.+roundf(3*sin(h.clock*1.3+side))
		h.draw_line(Vector2(side,0),Vector2(side,y),Color("d7a063"),1)
		ArMenu.glow(h,Vector2(side,y),Vector2(29,34),Color("ffc26166"))
		decor.piece(h,15 if screen=="salvos" else 8,Vector2(side,y),47)
		decor.piece(h,5,Vector2(side,248),72)

func _draw_help() -> void:
	h._dim(0.67)
	_book_sides()
	Moldura.frame(h, Rect2(60, 14, 360, 242), h.clock)
	Moldura.heading(h,17,"COMO JOGAR")
	_back_button(Vector2(68, 20))
	h._draw_controls(50)
	_action(Rect2(312,18,100,26),"consultar_versao","","Atualizar",g.label("toy"),Color("275372"),false)

## Pergunta grande: o que é, e dois botões bem diferentes.
func _draw_ask() -> void:
	hot.clear()
	h._dim(0.55)
	var r := Rect2(130, 62, 220, 146)
	Moldura.frame(h, r, h.clock)
	var c := r.position + Vector2(110, 58)
	var yes := "Sim"
	if ask == "comprar":
		var price: int = Armas.INFO[Armas.ORDER[arm_i]]["price"] if screen == "armas" else _outfit()[2]
		_mid(r, 6, str(Armas.INFO[Armas.ORDER[arm_i]]["name"]) if screen == "armas" else str(_outfit()[1]), Hud.GOLD)
		if screen == "armas":
			h.draw_texture_rect_region(Moldura.tex("armas"), Rect2(c - Vector2(32, 32), Vector2(64, 64)), Rect2(arm_i * 64, 0, 64, 64))
		else:
			var n := tab * Loja.HALF + out_i + 1
			h.draw_texture_rect_region(vitrine, Rect2(c - Vector2(23, 30), Vector2(46, 53)), Rect2((n % 8) * 46, (n / 8) * 53, 46, 53))
		_wallet(c.x + 14, r.position.y + 91, price)
		yes = "Sim!"
	elif ask == "sair":
		_mid(r, 6, "Já vai?", Hud.GOLD, 2)
		Moldura.icon(h, "sair", c)
		_mid(r, 92, "Seu jogo fica salvo.", Hud.CREAM)
	else:
		_mid(r, 6, "Apagar tudo?", Hud.CORAL, 2)
		Moldura.icon(h, "salvos", c)
		_mid(r, 92, "Segure o botão para apagar.", Hud.CREAM)
		yes = "Segure"
	_action(Rect2(r.position + Vector2(8, 114), Vector2(98, 24)), "ok", "certo" if ask != "apagar" else "", yes, _ok_name(), Color("236250") if ask != "apagar" else Color("7a2c3c"), ask != "apagar")
	if ask == "apagar":
		Moldura.fill_bar(h, Rect2(r.position + Vector2(10, 134), Vector2(94, 3)), hold_t / HOLD)
	_action(Rect2(r.position + Vector2(116, 114), Vector2(96, 24)), "back", "errado", "Não", _back_name(), Color("43324c"), false)

func _draw_party() -> void:
	if party_t <= 0.0:
		return
	for c in party:
		var turn: float = absf(sin(c["t"] * 4.0))
		h.draw_rect(Rect2(Vector2(c["x"] + sin(c["t"] * 2.0) * 8.0, c["y"]).round(), Vector2(5, 1.0 + roundf(4.0 * turn))), c["c"])
	var k := smoothstep(0.0, 0.25, 2.2 - party_t)
	var r := Rect2(24, 118.0 - roundf(8.0 * k), 164, 30)
	Moldura.panel(h, r, Hud.PINK, Moldura.GOLD)
	Moldura.sign(h, "estrela", r.position + Vector2(14, 15))
	Moldura.sign(h, "estrela", r.position + Vector2(150, 15))
	_mid(r, 5, "É SUA!", Hud.CREAM, 2)

func open_bosque()->void:
	_pick(10+int(Save.data.bosque.at))

func _draw_bosque()->void:
	_draw_map()
