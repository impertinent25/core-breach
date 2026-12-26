extends SceneTree
## A mesma simulação em duas versões. Movie Writer a 30 fps, física a 60 Hz.
const COMBOS := [
	["martelo","MMMM","SÉRIE DO MARTELO"],
	["patas","MMF","FURACÃO DE GARRAS"],
	["sombrinha","MF","VOO RODOPIANDO"],
	["foice","MMF","RODA GIGANTE"],
	["corda","FF","FANTASMA QUE SOBE"],
	["guitarra","MMF","ACORDE DUPLO"],
	["varinha","MMF","CHUVA DE ABÓBORAS"],
	["flor","MF","BOTE DA LUA"],
	["loba","M","MORDIDA GIGANTE"],
	["guitarra","S","ESPECIAL DA GUITARRA"],
]
const ITEMS := [
	["escudo","I","PROTEÇÃO TEMPORÁRIA"],
	["suco","I","VIDA E ENERGIA"],
	["bolhas","I","PRENDA O ALVO"],
	["giz","I","O RABISCO ATACA"],
	["pato","I","ATAQUE PELO ALTO"],
	["ioio","I","IDA E VOLTA"],
	["vacina","I","APLIQUE DE PERTO"],
	["lapis","MMM","SEQUÊNCIA DE PERTO"],
	["agua","MMM","ESGUICHO E JATO"],
]
var g
var p: Player
var e: Enemy
var frame := 0
var row := 0
var take: Array
var item := false
var used := 0
var bubble := false
var started: Array = []
var card: Node2D
var failures := 0
var film := false
var kind := ""
var sequence := ""
var amount := 0

func _init() -> void:
	Save.on = false
	film = OS.get_cmdline_user_args().has("filme")
	run.call_deferred()

func pad() -> Dictionary:
	var packet := {"dir":Vector2.ZERO}
	if frame<12 or used>=sequence.length() or g.hitstop>0:
		return packet
	if used>0:
		if p.state != Actor.State.ATTACK or started.size()!=used:
			return packet
		var point: int = int(p.move.get("cancel",90))
		if p.hit_confirm:
			point = mini(point,int(p.move["to"]))
		if p.frame_index()<maxi(0,point-1):
			return packet
	packet[{"M":"attack","F":"strong","I":"toy","S":"special"}[sequence[used]]] = true
	used += 1
	return packet

func _attack(_actor: Actor) -> void:
	started.append(p.anim)

func paint() -> void:
	var tone := Hud.TEAL if item else Hud.GOLD
	Moldura.panel(card,Rect2(10,7,460,42),Moldura.NIGHT,tone)
	PixelFont.draw(card,Vector2(21,13),"ARENA DE TESTE    /    "+("ITENS" if item else "ATAQUES"),tone)
	var title: String = Player.TOYS[kind].name if item else kind.to_upper()
	PixelFont.draw(card,Vector2(21,30),title,Hud.CREAM)
	var n := "%02d / %02d"%[row+1,ITEMS.size() if item else COMBOS.size()]
	PixelFont.draw(card,Vector2(458-PixelFont.width(n),13),n,Hud.CREAM)
	PixelFont.draw(card,Vector2(458-PixelFont.width(take[2]),30),take[2],tone)
	Moldura.panel(card,Rect2(47,240,386,21),Moldura.NIGHT,tone)
	var keys := ""
	for i in sequence.length():
		var key: String = {"M":"J","F":"K","I":"I","S":"L"}[sequence[i]]
		keys += ("   " if i else "")+key
	PixelFont.draw(card,Vector2(58,245),keys,Hud.CREAM)
	if used>0:
		var shown := keys.substr(0,1+(used-1)*4)
		PixelFont.draw(card,Vector2(58,245),shown,tone)
		card.draw_rect(Rect2(58,257,PixelFont.width(shown),1),tone)
	var detail := "GOLPE COMUM" if sequence.length()==1 else "SEQUÊNCIA"
	if item:
		detail = ("DURABILIDADE" if p.is_weapon(kind) else "USOS")+"   %d / %d"%[p.toy_uses,amount]
		if kind=="escudo" and p.invuln>0:
			detail = "PROTEÇÃO ATIVA  /  "+detail
		elif kind=="suco":
			detail = "VIDA %d   ENERGIA %d  /  "%[p.hp,p.meter]+detail
		elif kind=="bolhas" and bubble:
			detail = "ALVO PRESO  /  "+detail
	elif sequence=="S":
		detail = "ENERGIA   %d / %d"%[p.meter,Player.METER_MAX]
	PixelFont.draw(card,Vector2(420-PixelFont.width(detail),245),detail,Hud.CREAM)

func setup() -> void:
	seed(42+row)
	Save.data = Save.blank()
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	Settings.still_camera = false
	Settings.attack_tips = false
	Settings.relaxed = false
	g.set_physics_process(false)
	g._begin_play()
	for prop in g.props:
		prop.node.queue_free()
	g.props.clear()
	for coin in g.coins:
		coin.node.queue_free()
	g.coins.clear()
	g.bot = pad
	g.locked = true
	g.wave = 99
	g.hud.visible = false
	g.hud.curtain = 0
	g.banner_t = 0
	p = g.player
	p.become(kind if kind in ["flor","loba"] else "isis")
	p.equip(kind)
	if item:
		p.give_toy(kind)
		if kind=="suco":
			p.hp = 3
			p.meter = 2
	else:
		p.meter = Player.METER_MAX
	amount = p.toy_uses
	p.invuln = 0
	p.world_x = 111
	p.world_z = 28
	p.facing = 1
	p.sync_view()
	g.flor.world_x = 40
	g.flor.sync_view()
	if p.is_flor():
		g.flor.visible = false
	e = g._add_enemy("chiclete",p.world_x+float({"vacina":60 if film else 33,"pato":58,"ioio":63,"agua":65,"bolhas":56}.get(kind,33)),28)
	if film and kind=="flor":
		e.world_z += 6.0
	e.cooldown = 30
	e.facing = -1
	e.hp = 80
	e.max_hp = 80
	e.sync_view()
	p.attack_started.connect(_attack)
	card = Node2D.new()
	g.hud.get_parent().add_child(card)
	card.draw.connect(paint)
	bubble = false
	used = 0
	started.clear()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	for inventory in [false,true]:
		item = inventory
		if film and item!=args.has("itens"):
			continue
		var list: Array = ITEMS if item else COMBOS.duplicate()
		if not item and not film:
			for weapon in Armas.ORDER:
				for path in Armas.INFO[weapon].combos:
					list.append([weapon,path[0],path[1]])
				list.append([weapon,"S",""])
			list.append(["flor","MMM",""])
		for i in list.size():
			row = i
			take = list[i]
			kind = take[0]
			sequence = take[1]
			setup()
			var timeline := []
			var sounds := []
			var prior := 80
			var output := []
			var length: int = {"patas":132,"sombrinha":138,"foice":130,"corda":104,"guitarra":168 if sequence=="S" else 136,"varinha":158,"flor":100,"loba":92,"vacina":132,"ioio":138,"giz":160,"bolhas":140}.get(kind,116)
			for tick in length:
				frame = tick
				# Ignora o intervalo real do mixer só no ensaio acelerado.
				g.audio.last_played.clear()
				g._physics_process(1.0/60.0)
				var hp: int = e.hp if is_instance_valid(e) else 0
				if is_instance_valid(e) and e.state==Actor.State.BUBBLE:
					bubble = true
				if hp!=prior:
					output.append([frame,prior-hp])
					prior = hp
				if not g.audio.last_played.is_empty():
					sounds.append([frame,g.audio.last_played.keys()])
				timeline.append([p.hp,p.state,p.anim,p.frame_index(),p.world_x,p.world_z,p.height,p.toy_uses,p.meter,p.invuln,hp,e.state if is_instance_valid(e) else -1,g.hitstop,g.score,Save.data.wallet,Save.data.earned])
				if film and tick%2==0:
					card.queue_redraw()
					await process_frame
			print("TRACE ",kind," ",sequence," ",started," hp=",output," usos=",amount-p.toy_uses," estado=",hash(timeline)," sons=",hash(sounds))
			var missing := used!=sequence.length() or started.size()<sequence.length() or (item and amount<=p.toy_uses)
			if kind=="bolhas" and not bubble:
				missing = true
			if kind=="suco" and (p.hp<=3 or p.meter<=2):
				missing = true
			if kind=="escudo" and p.invuln<=0:
				missing = true
			if missing:
				print("INCOMPLETO ",take)
				failures+=1
			g.queue_free()
			if not film:
				await process_frame
	print("ARENA_ERROS ",failures)
	quit(failures)
