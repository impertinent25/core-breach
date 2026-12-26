extends Node2D
## Arremates da energia das frutas. Movimento no espaço do jogo.
## Cada inimigo pode receber apenas um impacto deste arremate.
const FRUITS := 0
const STARS := 1
const MOON := 2
const NAMES := ["CHUVA DE FRUTAS","CHUVA DE ESTRELAS","ABRAÇO LUNAR"]
const FALL := 0.43
const GAP := 0.105
const FLASH := 0.28
const SPEED := 354.0
var game
var hero: Player
const STAR := preload("res://assets/despertar/estrela.png")
const MOON_WOLF := preload("res://assets/despertar/lua.png")
const SPARK := preload("res://assets/despertar/impacto.png")
var card := FRUITS
var age := 0.0
var origin := Vector2.ZERO
var weapon := ""
var ink := Color.WHITE
var seen := {}
var drops: Array[Dictionary] = []

func install(g, world:Node2D) -> void:
	game = g
	hero = game.player
	world.add_child(self)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2.ONE * Sheets.ART
	hide()

func reset() -> void:
	card = FRUITS
	age = 0
	drops.clear()
	seen.clear()
	hide()

func cast(which:int, style:String) -> void:
	reset()
	if hero.dead or hero.gone or hero.sheet != "isis" or hero.riding:
		return
	weapon = style
	ink = {"agua":Color("94eaff"),"lapis":Color("ffcc83")}.get(style,Color.WHITE)
	card = which
	origin = Vector2(hero.world_x,hero.feet_y())
	z_index = 188 if card==STARS else hero.z_index - 1
	if card == STARS:
		# Fixe os locais de queda na largada. Quem sai do raio pode escapar.
		var slots := [2,1,3,0,4]
		for slot in slots:
			var x: float = game.cam_x + (float(slot)+0.5)*64.0
			var point := Vector2(x,origin.y)
			var best := INF
			for e:Enemy in game.enemies:
				if not e.can_be_hit() or e.gone or not _in_view(e):
					continue
				var dx := absf(e.world_x-x)
				if dx <= 32.0 and dx < best:
					best = dx
					point = Vector2(e.world_x,e.feet_y())
			drops.append({"at":point,"done":false})
	else:
		# A proteção atravessa o lançamento e a passagem dos dois lobos.
		hero.invuln = maxf(hero.invuln,1.5)
	show()
	queue_redraw()

func _in_view(e:Enemy) -> bool:
	return e.world_x >= game.cam_x and e.world_x <= game.cam_x + game.VIEW_W and e.feet_y()+game.cam_y >= 0.0 and e.feet_y()+game.cam_y-e.height-e.body_height <= 180.0

func _hit(e:Enemy, center:float) -> void:
	var id := e.get_instance_id()
	if seen.has(id) or not e.can_be_hit() or e.gone or e.phase_t>0 or not _in_view(e):
		return
	seen[id] = true
	var dmg := 5 if card==STARS or weapon in ["lapis","agua"] else 4
	var result: int = game.coracao.judge(e,"especial",game.espelho.judge(e,"especial",dmg))
	var before := e.hp
	if result > 0:
		e.take_hit(center,result,235.0 if card==MOON else 100.0,140.0 if card==MOON else 245.0,
			{"agua":"melt","lapis":"apart"}.get(weapon,"fruit"))
	if e.hp < before or e.fake:
		game._count_hit(e)
	game.itens_fx.contact(e,weapon,center,e.hp<before or e.fake,true)

func step(delta:float) -> void:
	if card == FRUITS:
		return
	if hero.dead or hero.gone or hero.riding or hero.sheet!="isis" or hero.state in [Actor.State.HURT,Actor.State.FLY,Actor.State.DOWN] or game.mode!=game.Mode.PLAY:
		reset()
		return
	var last := age
	age += delta
	if card==STARS:
		for i in drops.size():
			var d := drops[i]
			if d.done or age < FALL + i*GAP:
				continue
			d.done = true
			var at: Vector2 = d.at
			for e:Enemy in game.enemies:
				if absf(e.world_x-at.x) <= 26.0+e.half_width and absf(e.feet_y()-at.y) <= 28.0+e.deep:
					_hit(e,at.x)
		if age >= FALL + GAP*4 + FLASH:
			reset()
	else:
		# Colisão varrida. Não reaplica dano ao cruzar de lado.
		for e:Enemy in game.enemies:
			var gap := absf(e.world_x-origin.x)
			if gap+e.half_width >= last*SPEED-15.0 and gap-e.half_width <= age*SPEED+15.0 and absf(e.feet_y()-e.height-origin.y)<=44.0+e.deep:
				_hit(e,origin.x)
		if age > 1.0:
			reset()
	queue_redraw()

func _tile(tex:Texture2D, f:int, at:Vector2, direction:=1, alpha:=1.0) -> void:
	if not tex:
		return
	var pos := (at*Sheets.PX).round()
	var a := alpha*(0.68 if Settings.still_camera else 1.0)
	if tex==STAR:
		# A chuva passa na frente dos alvos, mas preserva o rosto da Isis.
		var face := (hero.position*Sheets.PX).round()-Vector2(0,48)
		a *= lerpf(0.25,1.0,smoothstep(15.0,37.0,pos.distance_to(face)))
	draw_texture_rect_region(tex,Rect2(pos-Vector2(36,36),Vector2(72*direction,72)),Rect2(72*f,0,72,72),Color(ink,a))

func _draw() -> void:
	if card==STARS:
		for i in drops.size():
			var t := age-i*GAP
			if t<0.0 or t>=FALL+FLASH:
				continue
			var at:Vector2 = drops[i].at
			if t<FALL:
				var distance := 1.0-pow(t/FALL,1.55)
				var start := 72.0 if Settings.still_camera else 144.0
				var tip := at-Vector2(0,15+start*distance)
				if not Settings.still_camera:
					_streaks(tip,i,t)
				_tile(STAR,int(t*24)%8,tip)
			else:
				_tile(SPARK,mini(int((t-FALL)*8/FLASH),7),at)
	elif card==MOON:
		for side in [-1,1]:
			var pos := origin+Vector2(side*age*SPEED,-21.0)
			if not Settings.still_camera and age>0.1:
				_tile(MOON_WOLF,int(age*19+6)%8,pos-Vector2(side*26,0),side,0.23)
			_tile(MOON_WOLF,int(age*19)%8,pos,side)

## Fragmentos em espelho, estáveis entre quadros, sem avanço do RNG.
func _streaks(tip:Vector2, index:int, t:float) -> void:
	var tail := (tip*Sheets.PX).round()
	for n in 6:
		var offset := (n*19+index*13+int(t*88))%54
		var sign_x := -1 if n%2 else 1
		var delta_x := sign_x*(9+((index*3+n*5)%12))
		var pos := tail+Vector2(delta_x,-offset-12)
		var color := (Color("ffd678") if n%2==0 else Color("ff90b0"))*ink
		color.a = 1.0-offset/73.0
		draw_rect(Rect2(pos,Vector2(1,2+n%5)),color)
		if n%3==0:
			draw_rect(Rect2(pos+Vector2(-1,1),Vector2(3,1)),Color(1,1,1,color.a))
