class_name CenaAchados
extends RefCounted
## Cena 7, Achados e Perdidos: um respiro entre brinquedos esquecidos. A Isis junta três peças, a Maria Flor dá corda
## na caixinha e os brinquedos ajudam a defender. A melodia é da mamãe; no fim a parede cai e a sala era um vagão.

const X := 14300.0
const BOX := Vector2(14590.0, 45.0)
## Onde cada peça espera: [x, z, altura].
const PARTS := [[14535.0, 40.0, 38.0], [14700.0, 40.0, 36.0], [14462.0, 38.0, 62.0]]
const DEFENSE := 24.0
## Quem vem na defesa: uma das três listas, sorteada a cada partida.
const GUESTS := [["bolinha", "pipoca", "rodinha", "pipoca", "bocejo", "morcegoma"], ["pipoca", "bocejo", "gelado", "rodinha", "bolinha", "bocejo"], ["morcegoma", "bolinha", "pirulito", "pipoca", "morcegoma", "rodinha"]]
const TOYS := [["piao", 14486.0, 20.0, 66.0, 66.0, 6], ["tambor", 14640.0, 14.0, 78.0, 60.0, 3], ["urso", 14712.0, 44.0, 156.0, 132.0, 3]]
const TOY_REST := 6.5

var g: Node2D
## "", "pecas", "defesa", "melodia", "queda" ou "fim".
var step: String = ""
var t: float = 0.0
var wall: Sprite2D
var box: Sprite2D
var parts: Array[Dictionary] = []
var got: int = 0
var toys: Array[Dictionary] = []
var guests: Array = []
var guest_i: int = 0
var guest_t: float = 0.0
var note: int = -1
var spin: Dictionary = {}

func _init(game: Node2D) -> void:
	g = game
	wall = g._picture("achados_fundo", g.world, Vector2(X * Sheets.PX, 0.0))
	wall.z_index = -9
	g.extend_roof(wall, 12)
	box = g._picture("caixinha", g.world)
	box.hframes = 8
	_stand(box, BOX.x, BOX.y, 78.0, 84.0)
	for i in PARTS.size():
		var n: Sprite2D = g._picture("peca", g.world)
		n.hframes = 3
		n.frame = i
		_stand(n, PARTS[i][0], PARTS[i][1], 30.0, 34.0, float(PARTS[i][2]))
		parts.append({"node": n, "x": PARTS[i][0], "z": PARTS[i][1], "h": PARTS[i][2], "fly": -1.0})
	for s: Array in TOYS:
		var n: Sprite2D = g._picture(s[0], g.world)
		n.hframes = s[5]
		_stand(n, s[1], s[2], s[3], s[4])
		toys.append({"kind": s[0], "node": n, "x": s[1], "z": s[2], "w": s[3], "h": s[4], "rest": 0.0, "act": -1.0})
	guests = GUESTS.pick_random()

func _stand(n: Sprite2D, x: float, z: float, w: float, h: float, up: float = 0.0) -> void:
	n.position = Sheets.snap(Vector2(x - w * 0.5 * Sheets.ART, g._ground_y(z, up) + 1.0 - h * Sheets.ART))
	n.z_index = g._order(z)

func here() -> bool:
	return g.cam_x > X - Stage.VIEW_W and g.cam_x < X + 560.0

## A Maria Flor fica dando corda na caixinha.
func holds_flor() -> bool:
	return step == "defesa"

func tick(delta: float) -> void:
	if not here():
		return
	t += delta
	_tick_parts(delta)
	_tick_toys(delta)
	match step:
		"":
			if g.locked and g.wave == 8:
				step = "pecas"
				t = 0.0
				g.goal = {"set": "caixinha"}
				g.audio.play_music("area_achados")
				g.player.hp = mini(g.player.hp + 6, g.player.max_hp)
				g._add_fx("fx_curativo", g.flor.world_x, g.flor.feet_y() - 18.0, 600, {"life": 1.2, "vy": -14.0})
				g.audio.sfx("cura", 0.0)
		"pecas":
			if got == PARTS.size() and t > 1.0:
				g.duo.restore(g)
				step = "defesa"
				t = 0.0
				g.goal = {"set": "corda"}
				g._show_banner("PROTEJA A CAIXINHA! BATA NOS BRINQUEDOS")
				g.audio.play_music("area1_carrossel")
		"defesa":
			_tick_defense(delta)
		"melodia":
			_tick_song()
		"queda":
			_tick_fall()

func _tick_parts(delta: float) -> void:
	box.frame = 4 + int(g.clock * 7.0) % 4 if step in ["defesa", "melodia"] else mini(got, 3)
	for d in parts.duplicate():
		var n: Sprite2D = d["node"]
		if d["fly"] >= 0.0:
			# Voa até a caixinha e se encaixa.
			d["fly"] = minf(float(d["fly"]) + delta * 1.7, 1.0)
			var k: float = d["fly"]
			_stand(n, lerpf(d["x"], BOX.x, k), lerpf(d["z"], BOX.y, k), 30.0, 34.0, lerpf(d["h"], 26.0, k) + sin(k * PI) * 36.0)
			n.z_index = 400
			if k >= 1.0:
				g.audio.sfx("caixa_%d" % (got + 1), 0.0)
				got += 1
				t = 0.0
				g._stars(BOX.x, g._ground_y(BOX.y) - 24.0, 300, 5)
				g._show_banner("PEÇA %d DE 3" % got if got < 3 else "CAIXINHA COMPLETA!")
				n.queue_free()
				parts.erase(d)
			continue
		_stand(n, d["x"], d["z"], 30.0, 34.0, float(d["h"]) + sin(g.clock * 2.6 + float(d["x"])) * 2.0)
		var p: Player = g.player
		var up: float = float(d["h"]) - p.ground - p.height
		if step == "pecas" and not p.dead and absf(p.world_x - float(d["x"])) < 17.0 and absf(p.world_z - float(d["z"])) < 18.0 and up > -20.0 and up < 44.0:
			d["fly"] = 0.0
			g.score += 300
			g.audio.sfx("pega", 0.0)

func _tick_defense(delta: float) -> void:
	var f: Companion = g.flor
	f.ground = 0.0
	f.height = 0.0
	f.world_x = move_toward(f.world_x, BOX.x + 28.0, 130.0 * delta)
	f.world_z = move_toward(f.world_z, BOX.y - 3.0, 70.0 * delta)
	f.facing = -1
	f.anim_t += delta
	f.play("walk" if absf(f.world_x - BOX.x - 28.0) > 1.0 else "happy")
	if t >= DEFENSE:
		step = "melodia"
		t = 0.0
		g.goal = {}
		g.audio.play_music("")
		return
	guest_t -= delta
	if guest_t > 0.0 or t > DEFENSE - 3.0:
		return
	var alive := 0
	for e in g.enemies:
		alive += 0 if e.dead else 1
	if alive >= 4:
		return
	guest_t = 2.3
	var side := -1.0 if guest_i % 2 == 0 else 1.0
	var e: Enemy = g._add_enemy(guests[guest_i % guests.size()], g.cam_x + (-16.0 if side < 0.0 else Stage.VIEW_W + 16.0), 10.0 + (guest_i * 13) % 32)
	e.height = float(e.info.get("hover", 0.0))
	guest_i += 1

# --- brinquedos que ajudam -------------------------------------------------

func _tick_toys(delta: float) -> void:
	for d in toys:
		var n: Sprite2D = d["node"]
		if d["act"] >= 0.0:
			_act(d, delta)
			continue
		d["rest"] = maxf(float(d["rest"]) - delta, 0.0)
		n.frame = 0
		n.modulate = Color(0.62, 0.58, 0.75) if d["rest"] > 0.0 else Color.WHITE
		if step != "defesa" or d["rest"] > 0.0:
			continue
		var p: Player = g.player
		var box_ := Rect2(float(d["x"]) - 18.0, -46.0, 36.0, 46.0)
		if p.attack_active() and absf(p.world_z - float(d["z"])) <= 16.0 and p.attack_box().intersects(box_):
			p.hit_confirm = true
			d["act"] = 0.0
			d["dir"] = p.facing
			d["hit"] = {}
			g._impact(d["x"], g._ground_y(d["z"]) - 20.0, g._order(d["z"]), false, "marreta")
			g.audio.sfx({"piao": "ioio", "tambor": "explosao", "urso": "estouro"}[d["kind"]], 0.0)

func _sweep(d: Dictionary, x: float, rx: float, rz: float, dmg: int, knock: float, lift: float, kill: String) -> void:
	for e in g.enemies:
		if e.can_be_hit() and not d["hit"].has(e) and absf(e.world_x - x) < rx + e.half_width and absf(e.world_z - float(d["z"])) < rz:
			d["hit"][e] = true
			g._toy_hit(e, x, dmg, knock, lift, kill)

func _act(d: Dictionary, delta: float) -> void:
	d["act"] += delta
	var a: float = d["act"]
	var n: Sprite2D = d["node"]
	var over := false
	match d["kind"]:
		"piao":
			# Dispara rodopiando, bate nas bordas e volta para o lugar.
			if a < 2.6:
				d["pos"] = float(d.get("pos", d["x"])) + float(d["dir"]) * 210.0 * delta
				if d["pos"] < g.cam_x + 20.0 or d["pos"] > g.cam_x + 300.0:
					d["pos"] = clampf(d["pos"], g.cam_x + 20.0, g.cam_x + 300.0)
					d["dir"] = -d["dir"]
					d["hit"] = {}
				_sweep(d, d["pos"], 16.0, 22.0, 4, 150.0, 190.0, "fly")
			else:
				d["pos"] = move_toward(d["pos"], d["x"], 160.0 * delta)
				over = is_equal_approx(d["pos"], d["x"])
			n.frame = int(a * 18.0) % 6
			_stand(n, d["pos"], d["z"], d["w"], d["h"])
			if over:
				d.erase("pos")
		"tambor":
			n.frame = 1 if a < 0.12 else (2 if a < 0.3 else 0)
			if a - delta <= 0.0:
				g.shake = maxf(g.shake, 2.0)
				g._strip("fx_ring", d["x"], g._ground_y(d["z"]) - 6.0, 300, 10.0)
				for e in g.enemies:
					if e.can_be_hit() and e.height <= 0.0 and absf(e.world_x - g.cam_x - 160.0) < 175.0:
						g._toy_hit(e, d["x"], 2, 90.0, 210.0, "dance")
			over = a > 0.5
		"urso":
			# Tomba para a esquerda, em cima de quem estiver ali, e depois senta de novo.
			n.frame = 0 if a < 0.15 else (1 if a < 0.5 else (2 if a < 1.7 else (1 if a < 2.0 else 0)))
			_stand(n, float(d["x"]) - (26.0 if n.frame == 1 else (52.0 if n.frame == 2 else 0.0)), float(d["z"]) - (12.0 if n.frame == 2 else 0.0), d["w"], d["h"])
			if a >= 0.5 and a - delta < 0.5:
				g.shake = 3.0
				g.audio.sfx("amassa", 0.0)
				g._strip("fx_dust", float(d["x"]) - 70.0, g._ground_y(26.0), 300, 10.0)
				d["hit"] = {}
				_sweep(d, float(d["x"]) - 62.0, 54.0, 34.0, 9, 60.0, 120.0, "flat")
			over = a > 2.1
	if over:
		d["act"] = -1.0
		d["rest"] = TOY_REST
		_stand(n, d["x"], d["z"], d["w"], d["h"])

# --- a melodia e a parede ----------------------------------------------------

func _tick_song() -> void:
	if note < 0:
		note = 0
		for e in g.enemies:
			if not e.dead:
				e.take_hit(e.world_x - 1.0, 99, 0.0, 0.0, "dance")
	# Três notas da caixinha e, para cada uma, a resposta do cano cor-de-rosa.
	var beat := int(t / 0.75)
	if note < 6 and beat >= note + 1:
		var i := note / 2
		if note % 2 == 0:
			g.audio.sfx("caixa_%d" % (i + 1), 0.0)
			g._add_fx("fx_nota", BOX.x + 6.0, g._ground_y(BOX.y) - 44.0, 600, {"life": 1.2, "vy": -26.0, "vx": 8.0})
		else:
			g.audio.sfx("cano_%d" % (i + 1), 0.0)
			g.pipe_glow = 1.0
			g._add_fx("fx_nota", BOX.x + 60.0 - i * 60.0, 24.0, 600, {"life": 1.2, "vy": 16.0})
		note += 1
	if note >= 6 and t > 5.6:
		if not "melodia" in g.talked:
			g.start_talk_once("melodia", Stage.SONG_TALK)
			return
		step = "queda"
		t = 0.0
		g.trem.open()
		g.audio.sfx("apito", 0.0)
		g._show_banner("A SALA ESTÁ ANDANDO!")

func _tick_fall() -> void:
	g.shake = maxf(g.shake, 1.2) if t < 1.6 else g.shake
	if t < 0.7:
		return
	var k := clampf((t - 0.7) / 0.9, 0.0, 1.0)
	# A parede deita para trás, presa no rodapé.
	wall.scale.y = Sheets.ART * maxf(1.0 - k * k, 0.0)
	wall.position.y = 112.0 * k * k
	if k >= 1.0:
		wall.visible = false
		step = "fim"
		g.scene_done["caixinha"] = true
		g.audio.sfx("explosao", 0.0)
		for i in 7:
			g._strip("fx_dust", g.cam_x + 20.0 + i * 46.0, 112.0, 2, 9.0)

## Partida que começa do trem fantasma: a sala já foi vencida e a parede já caiu.
func skip() -> void:
	step = "fim"
	wall.visible = false
	for d in parts:
		(d["node"] as Node2D).visible = false
	parts.clear()
