extends Node2D
## Somente apresentação. A marcha segue o pé da pose atual. A esquiva segue
## o relógio de movimento do Player, independente da janela de invulnerabilidade.
const RUN := preload("res://assets/passos/corrida.png")
const ROLL := preload("res://assets/passos/esquiva.png")
var hero: Player
var sprite := Sprite2D.new()
var echo := Sprite2D.new()
var active := ""
var row := 0
var garment := "#"
var light := -1
var neon := ShaderMaterial.new()
var poses: Array[Vector2] = []
var frames: Array[int] = []

func install(world: Node2D, who: Player) -> void:
	hero = who
	world.add_child(self)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(echo)
	add_child(sprite)
	echo.centered = false
	echo.modulate.a = 0.18
	sprite.centered = false
	sprite.hframes = 8
	sprite.vframes = Loja.OUTFITS.size() + 1
	sprite.scale = Vector2.ONE * Sheets.ART
	neon.shader = preload("res://scripts/passos_neon.gdshader")
	hide()

func reset() -> void:
	hide()
	active = ""
	echo.hide()
	echo.texture = null
	frames.clear()
	poses.clear()

func _light() -> int:
	if Sheets.dressed.is_empty():
		for i in Outfit.PARTS.isis.size():
			if Outfit.is_on("isis", i):
				return Settings.light
	return -1

func _dress() -> void:
	var tone := _light()
	if garment == Sheets.dressed and light == tone:
		return
	reset()
	garment = Sheets.dressed
	row = Loja.row(garment)
	light = tone
	sprite.material = neon if light >= 0 else null
	if light >= 0:
		neon.set_shader_parameter("lamp", Outfit.light())

func _pose() -> void:
	# Um único eco, na posição realmente cruzada pela Isis, mesmo na diagonal.
	poses.push_back(hero.position + hero.body.position)
	frames.push_back(hero.body.frame)
	if poses.size() <= 4:
		return
	var prior := poses.pop_front() as Vector2
	var frame: int = frames.pop_front()
	echo.visible = prior.distance_to(hero.position + hero.body.position) > 5.0
	if echo.visible:
		echo.position = prior
		echo.texture = hero.body.texture
		echo.material = hero.body.material
		echo.hframes = hero.body.hframes
		echo.vframes = hero.body.vframes
		echo.scale = hero.body.scale
		echo.flip_h = hero.body.flip_h
		echo.frame = frame

func advance(from: Vector2) -> void:
	if hero.sheet != "isis" or hero.riding or hero.gone or hero.dead or not hero.visible or hero.height > 0 or hero.state != Actor.State.WALK or hero.grow != 1.0:
		if visible:
			reset()
		return
	var rolling := hero.anim == "roll" and hero.dodge_t > 0.0
	var moved := Vector2(hero.world_x, hero.world_z) - from
	var running := hero.anim == "run" and hero.running and moved.length_squared() > 0.001
	if not rolling and not running:
		if visible:
			reset()
		return
	_dress()
	if active != hero.anim:
		reset()
		active = hero.anim
		sprite.texture = ROLL if rolling else RUN
		show()
	z_index = hero.z_index - 1
	var phase := clampi(int((1.0 - hero.dodge_t / Player.DODGE_T) * 8.0), 0, 7) if rolling else hero.frame_index()
	var pivot := Vector2(88,62) if rolling else Vector2(53,34)
	sprite.frame_coords = Vector2i(phase, row)
	sprite.flip_h = hero.body.flip_h
	if sprite.flip_h:
		pivot.x = (112 if rolling else 64) - pivot.x
	sprite.position = Sheets.snap(hero.position - pivot * Sheets.ART)
	sprite.modulate.a = 0.54 if Settings.still_camera else 1.0
	if rolling and not Settings.still_camera:
		_pose()
	else:
		echo.hide()
