class_name CenaManha
extends RefCounted
## Cena 11, o portão ao amanhecer: a calmaria. Os visitantes curados fazem festa pelo caminho, a máquina minúscula foge
## entre as pernas deles, todos os canos apontam para a fábrica e a estrela da mamãe brilha em cima dela.

const X := Stage.DAWN
## Quem espera pelo caminho: [tipo, x, z]. Os quatro capangas ficam juntos, já curados.
const CROWD := [["bocejo", 150.0, 44.0], ["rodinha", 205.0, 14.0], ["gelado", 300.0, 45.0], ["pirulito", 352.0, 12.0], ["algodao", 440.0, 45.0],
	["manivela", 640.0, 46.0], ["canudo", 694.0, 48.0], ["reflexo", 748.0, 47.0], ["barao", 802.0, 46.0], ["bocejo", 610.0, 8.0], ["chiclete", 850.0, 34.0]]
const WARM := Color(1.16, 0.98, 0.92)

var g: Node2D
var on: bool = false
var t: float = 0.0
var sky: Sprite2D
var star: Sprite2D
var tiny: Sprite2D
var tiny_x: float = 0.0
var tiny_z: float = 26.0
var crowd: Array[Dictionary] = []
var rest: float = 0.0

func _init(game: Node2D) -> void:
	g = game
	sky = g._picture("amanhecer", g)
	sky.region_enabled = true
	sky.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sky.z_index = -59
	sky.visible = false
	star = g._picture("estrela", g)
	star.hframes = 6
	star.centered = true
	star.z_index = -58
	star.visible = false

func enter() -> void:
	g.duo.restore(g)
	on = true
	t = 0.0
	g.cam_x = X
	g.items_off()
	sky.visible = true
	var p: Player = g.player
	p.become("isis")
	p.hp = p.max_hp
	p.world_x = X + 92.0
	p.world_z = 24.0
	p.facing = 1
	g.flor.visible = true
	g.flor.grow = 1.0
	g.flor.world_x = X + 60.0
	g.flor.world_z = 32.0
	for a: Actor in [p, g.flor]:
		a.plat = null
		a.ground = 0.0
		a.height = 0.0
		a.vy = 0.0
	for n: Node in g.world.get_children():
		if n is Sprite2D and n.z_index == -10 and n.position.x >= Stage.DAWN - 30.0:
			n.modulate = WARM
	for c: Array in CROWD:
		var a := Actor.new()
		a.half_width = 9.0
		g.world.add_child(a)
		a.build(c[0], X + float(c[1]), c[2])
		a.grow = 1.15 if c[0] in ["manivela", "canudo", "reflexo", "barao"] else 1.0
		a.facing = -1
		a.anim_t = randf()
		a.play("idle")
		crowd.append({"who": a, "near": false, "hop": 0.0, "seed": randf() * 6.0})
	tiny = g._picture("maquininha", g.world)
	tiny.hframes = 4
	tiny_x = X + 118.0
	g.audio.play_music("area_achados")

func active() -> bool:
	return on

func tick(delta: float) -> void:
	if not on:
		return
	t += delta
	_draw_sky()
	_run_tiny(delta)
	for c in crowd:
		var a: Actor = c["who"]
		a.anim_t += delta
		c["hop"] = maxf(c["hop"] - delta, 0.0)
		if absf(a.world_x - tiny_x) < 26.0 and c["hop"] <= 0.0:
			c["hop"] = 0.5                      # susto: ela passou entre as pernas
			g.audio.sfx("soluco", 0.25, -6.0)
		a.height = sin(c["hop"] / 0.5 * PI) * 14.0
		if not c["near"] and absf(a.world_x - g.player.world_x) < 74.0:
			c["near"] = true
			a.play("cured")
			g.audio.say("outros", "b_curado", 0.7, 0.8)
			g._add_fx("fx_heart", a.world_x, a.feet_y() - 56.0, 500, {"fps": 5.0, "life": 1.3, "vy": -14.0})
		elif c["near"] and fmod(g.clock + float(c["seed"]), 2.4) < delta and g.fx.size() < 14:
			g._add_fx("fx_confete", a.world_x, a.feet_y() - 50.0, 480, {"frame": randi() % 4, "life": 1.4, "vx": randf_range(-40.0, 40.0), "vy": -90.0, "g": 140.0})
		a.sync_view()
	if g.locked:
		rest += delta
		if rest > 2.6 and g.player.height <= 0.0:
			g.scene_done["amanhecer"] = true

## O céu anda devagar e deixa a fábrica no meio do caminho quando a câmera chega ao fim.
func _draw_sky() -> void:
	var k := clampf((g.cam_x - X) / (Stage.DAWN_END - X), 0.0, 1.0)
	var from := lerpf(150.0, 330.0, k)
	var left:=floorf(g.view_left*Sheets.PX)
	sky.region_rect = Rect2(roundf(from)+left, 0, ceilf(g.view_right*Sheets.PX)-left, 270)
	sky.position=Vector2(left*Sheets.ART,g.view_top)
	star.visible = k > 0.35
	star.modulate.a = smoothstep(0.35, 0.8, k)
	star.frame = int(g.clock * 4.0) % 6
	var s := (1.0 + 0.12 * sin(g.clock * 1.4)) * Sheets.ART
	star.scale = Vector2(s, s)
	star.position = Sheets.snap(Vector2((560.0 - from) * Sheets.ART, 14.0+g.view_top))

func _run_tiny(delta: float) -> void:
	if tiny == null:
		return
	# Espera a onda escorrer, dá um pulinho e foge na direção da fábrica.
	var v := 0.0 if t < 1.7 else 128.0
	tiny_x += v * delta
	tiny_z = 26.0 + sin(tiny_x * 0.045) * 13.0
	tiny.frame = int(g.clock * 12.0) % 4 if v > 0.0 else 0
	tiny.position = Sheets.snap(Vector2(tiny_x - 16.0, g._ground_y(tiny_z) - 32.0 - absf(sin(t * 7.0)) * 3.0))
	tiny.z_index = g._order(tiny_z)
	if tiny_x > Stage.WIDTH + 40.0:
		tiny.queue_free()
		tiny = null
