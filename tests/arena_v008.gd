extends SceneTree
## Dois ensaios por espécie com simulação a 60 Hz. O replay mostra a esquiva a meia velocidade.
## Filme a 30 fps em 480x270, sem acesso à pasta de sons privados.
const CAST := [
	["mordeficha","BOTE DA MOLA",50,"SAIA DA LINHA DA MORDIDA"],
	["pisca","PULSO DE LUZ",100,"MUDE DE FAIXA ANTES DO RAIO"],
	["caramelo","CALDA EM ARCO",98,"SAIA DA MARCA NO CHÃO"],
	["rodaranha","ONDA DE IMPACTO",66,"PULE QUANDO A ONDA CHEGAR"],
	["suspiro","LEQUE DE BOLHAS",100,"FIQUE ENTRE DUAS BOLHAS"]
]
var game
var e: Enemy
var card: Node2D
var index := 0
var dodge := false
var frame := 0
var phase := 0
var film := false
var failures := 0

func _init() -> void:
	Save.on = false
	film = OS.get_cmdline_user_args().has("filme")
	run.call_deferred()

func _pad() -> Dictionary:
	var pad := {"dir":Vector2.ZERO, "run":false, "jump":false, "jump_held":false, "attack":false,
		"strong":false, "special":false, "toy":false, "dodge":false, "toy_next":false, "toy_prev":false}
	if dodge:
		match e.kind:
			"rodaranha":
				pad.jump = frame == 56
				pad.jump_held = frame >= 56 and frame < 88
			"suspiro":
				if frame >= 36 and frame < 65 and game.player.world_z < e.world_z + 9.0:
					pad.dir = Vector2.DOWN
			_:
				if frame >= 14 and frame < 48:
					pad.dir = Vector2.DOWN
	return pad

func _prepare() -> void:
	seed(42+index)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game._begin_play()
	# A arena remove itens de cenário para não esconder as marcas no chão.
	for prop in game.props:
		prop.node.queue_free()
	game.props.clear()
	for coin in game.coins:
		coin.node.queue_free()
	game.coins.clear()
	game.bot = _pad
	game.locked = true
	game.wave = 99
	game.hud.visible = false
	game.hud.curtain = 0
	game.banner_t = 0
	game.player.world_x = 160.0 - float(CAST[index][2])*0.5
	game.player.world_z = 27
	game.player.invuln = 0
	game.player.sync_view()
	game.flor.world_x = game.player.world_x - 45
	game.flor.sync_view()
	e = game._add_enemy(CAST[index][0],game.player.world_x+CAST[index][2],27)
	e.cooldown = 30
	e.facing = -1
	e.target_x = game.player.world_x
	e.sync_view()
	card = Node2D.new()
	game.hud.get_parent().add_child(card)
	card.draw.connect(_card)
	phase = -1

func _card() -> void:
	var color: Color = e.pattern.TINT[e.kind]
	Moldura.panel(card,Rect2(10,8,460,40),Moldura.NIGHT,color)
	PixelFont.draw(card,Vector2(21,13),"ARENA DE TESTE    0%d / 05"%(index+1),Hud.GOLD)
	var caption: String = "ESQUIVA EM CÂMERA LENTA" if dodge else "GOLPE EM TEMPO REAL"
	PixelFont.draw(card,Vector2(459-PixelFont.width(caption),13),caption,Hud.CREAM)
	PixelFont.draw(card,Vector2(21,29),e.display_name()+"   /   "+CAST[index][1],color)
	for i in 3:
		var active := phase == i
		var ink := color if active else Color("40345b")
		var x := 253+i*70
		card.draw_rect(Rect2(x,28,66,15),ink)
		var title: String = ["AVISO","GOLPE","RECUPERA"][i]
		PixelFont.draw(card,Vector2(x+33-PixelFont.width(title)*0.5,30),title,Hud.INK if active else Hud.CREAM,1,not active)
	Moldura.panel(card,Rect2(67,240,346,21),Moldura.NIGHT,Hud.TEAL if dodge else color)
	PixelFont.centered(card,245,CAST[index][3] if dodge else "OBSERVE O AVISO E O ALCANCE DO GOLPE",Hud.CREAM)

func run() -> void:
	Save.data = Save.blank()
	Settings.attack_tips = false
	Settings.still_camera = true
	for easy in ([false] if film else [false,true]):
		for n in CAST.size():
			index = n
			for evade in [false,true]:
				dodge = evade
				_prepare()
				Settings.relaxed = easy
				var stages := {}
				var hp: int = game.player.hp
				var loss := 0
				var span := int(ceil(e.pattern.TIMING[e.kind].x * 60.0)) + 96
				frame = -24
				while frame < span:
					if frame == 0:
						e.target_x = game.player.world_x
						e.begin_windup()
					if frame >= 1:
						e.cooldown = 10
					if easy and frame == 1:
						assert(is_equal_approx(e.pattern.duration.x, e.pattern.TIMING[e.kind].x+0.2))
					game._physics_process(1.0/60)
					if frame >= 0:
						phase = e.pattern.phase
						stages[phase] = true
					if hp > game.player.hp:
						loss += 1
						hp = game.player.hp
					if film and (dodge or frame%2==0):
						card.queue_redraw()
						await process_frame
					frame += 1
				print(e.kind," leve=",easy," desvio=",dodge," impactos=",loss," fases=",stages.size())
				if stages.size()!=3 or loss!=(0 if dodge else 1) or e.pattern.atlas==null:
					failures+=1
				game.queue_free()
				if not film:
					await process_frame
	print("ARENA_ERROS ",failures)
	quit(failures)
