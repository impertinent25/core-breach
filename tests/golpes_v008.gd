extends SceneTree
## Demonstração de combate real. Godot Movie Writer em 30 fps com física a 60 Hz.
const Cargas = preload("res://scripts/cargas.gd")
const NAMES := ["MARTELO","PATAS","SOMBRINHA","FOICE","CORDA","VARINHA","GUITARRA","LÁPIS","PISTOLA DE ÁGUA","FLOR","LOBA GIGANTE"]
var g
var card: Node2D
var index := 0
var kind := ""
var tick := 0
var errors := 0

func _init() -> void:
	Save.on = false
	run.call_deferred()

func pad() -> Dictionary:
	return {"dir":Vector2.ZERO,"strong":tick==6,"strong_held":tick>=6 and tick<84,"strong_released":tick==84}

func paint() -> void:
	var tone: Color = g.world.get_node("CargaFX").TINT[kind]
	Moldura.panel(card,Rect2(10,7,460,42),Moldura.NIGHT,tone)
	PixelFont.draw(card,Vector2(21,13),"ARENA DE TESTE   %02d / 11"%(index+1),Hud.GOLD)
	var caption: String = NAMES[index]
	PixelFont.draw(card,Vector2(458-PixelFont.width(caption),13),caption,Hud.CREAM)
	PixelFont.draw(card,Vector2(21,30),Cargas.DATA[kind].name,tone)
	var status := "SEGURE FORTE" if tick<66 else ("ESTRELA CHEIA" if tick<84 else "SOLTE!")
	PixelFont.draw(card,Vector2(458-PixelFont.width(status),30),status,Hud.CREAM)
	Moldura.panel(card,Rect2(41,240,398,21),Moldura.NIGHT,tone)
	PixelFont.centered(card,245,"K OU X   /   Y NO CONTROLE   /   MARTELO NO TOQUE",Hud.CREAM)

func run() -> void:
	var film := OS.get_cmdline_user_args().has("filme")
	Save.data = Save.blank()
	for i in Cargas.DATA.size():
		index = i
		kind = Cargas.DATA.keys()[i]
		seed(42+i)
		g = load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		Settings.still_camera = true
		Settings.attack_tips = false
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
		var p: Player = g.player
		p.become(kind if kind in ["flor","loba"] else "isis")
		p.equip(kind)
		if kind in ["lapis","agua"]:
			p.give_toy(kind)
		p.world_x = 124
		p.world_z = 28
		p.facing = 1
		p.sync_view()
		g.flor.world_x = 40
		g.flor.sync_view()
		if p.is_flor():
			g.flor.visible = false
		var e: Enemy = g._add_enemy("chiclete",p.world_x+40,28)
		e.cooldown = 30
		e.facing = -1
		e.sync_view()
		card = Node2D.new()
		g.hud.get_parent().add_child(card)
		card.draw.connect(paint)
		var hit := false
		var full := false
		var hp := e.hp
		for n in 162:
			tick = n
			g._physics_process(1.0/60)
			if n==84:
				full = p.move.get("charged","")==kind and p.move.power==1
			if n>=84 and is_instance_valid(e) and e.hp<hp:
				hit = true
			if film and n%2==0:
				card.queue_redraw()
				await process_frame
		print(kind," carga=",full," acerto=",hit)
		if not full or not hit:
			errors += 1
		g.queue_free()
		if not film:
			await process_frame
	print("GOLPES_ERROS ",errors)
	quit(errors)
