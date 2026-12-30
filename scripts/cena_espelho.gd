class_name CenaEspelho
extends RefCounted
## Cena 6, o túnel dos espelhos: o reflexo mostra a verdade. Zumbi disfarçado de enfeite só aparece no vidro, um
## espelho se mexe ao contrário, a Isis vai parar do lado de dentro e quem joga é a Maria Flor até a Madame
## Reflexo rachar o vidro. A Madame copia golpe repetido e se divide em três.

const X := 12650.0
const HALL_END := 14300.0
## Vidros da parede: [x dentro da fase, largura]. Iguais aos de tools/fase32b.py.
const GLASS := [[12674.0, 70.0], [12768.0, 96.0], [12888.0, 70.0], [12982.0, 96.0], [13102.0, 70.0],
	[13220.0, 96.0], [13340.0, 70.0], [13600.0, 70.0], [13690.0, 52.0], [13766.0, 150.0], [13936.0, 178.0], [14134.0, 150.0]]
const GLASS_TOP := 26.0
const GLASS_H := 82.0
## Onde a câmera espera a escolha do espelho.
const HOLD_CAM := 13330.0
const STANDS := [13426.0, 13496.0, 13566.0]
const STAND_Z := 44.0
const ORNAMENTS := [[12790.0, 44.0], [12848.0, 30.0], [12905.0, 45.0], [12962.0, 28.0], [13012.0, 43.0]]
## Quem se disfarça: uma das três listas, sorteada a cada partida.
const HIDDEN := [["bocejo", "pirulito", "rodinha"], ["gelado", "bocejo", "bocejo"], ["rodinha", "chiclete", "pipoca"]]
## Golpes iguais seguidos que a Madame Reflexo aguenta antes de copiar.
const REPEATS := 7
## Que pose a Isis faz no vidro enquanto a Maria Flor se mexe do lado de fora.
const POSES := {"walk": "walk", "jump": "jump", "bite": "m1", "pounce": "m3", "howl": "win", "roll": "roll", "hurt": "hurt"}

var g: Node2D
var mat: ShaderMaterial
var stand_mat: ShaderMaterial
var extras: Array[ShaderMaterial] = []
var pool: Array[Sprite2D] = []
var used: int = 0
var ornaments: Array[Dictionary] = []
var wait_t: float = 0.0
var stands: Array[Dictionary] = []
var odd: int = 0
var seq: String = ""
var seq_t: float = 0.0
var home: Vector2 = Vector2.ZERO
var way_out: Sprite2D
## Isis presa do lado de dentro.
var trapped: bool = false
var last_cat: String = ""
var same: int = 0
var copying: bool = false
var fakes_t: float = 0.0

func _init(game: Node2D) -> void:
	g = game
	mat = ShaderMaterial.new()
	mat.shader = preload("res://scripts/espelho.gdshader")
	stand_mat = mat.duplicate()
	for i in 2:
		extras.append(mat.duplicate())
	for i in 14:
		var s := Sprite2D.new()
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.visible = false
		g.world.add_child(s)
		pool.append(s)
	var who: Array = HIDDEN.pick_random().duplicate()
	who.append_array(["", ""])
	who.shuffle()
	var looks := range(5)
	looks.shuffle()
	for i in ORNAMENTS.size():
		var n: Sprite2D = g._picture("enfeite", g.world)
		n.hframes = 5
		n.frame = looks[i]
		_stand(n, ORNAMENTS[i][0], ORNAMENTS[i][1], 60.0, 90.0)
		ornaments.append({"node": n, "x": ORNAMENTS[i][0], "z": ORNAMENTS[i][1], "kind": who[i], "near": 0.0})
	odd = randi() % STANDS.size()
	for i in STANDS.size():
		var n: Sprite2D = g._picture("espelho", g.world)
		n.hframes = 4
		_stand(n, STANDS[i], STAND_Z, 84.0, 140.0)
		stands.append({"node": n, "x": STANDS[i], "whole": true})

## Põe uma peça de pé no chão: x e z são o meio da base; w e h, o tamanho do quadro em pixels.
func _stand(n: Sprite2D, x: float, z: float, w: float, h: float) -> void:
	n.position = Sheets.snap(Vector2(x - w * 0.5 * Sheets.ART, g._ground_y(z) + 2.0 - h * Sheets.ART))
	n.z_index = g._order(z)

func here() -> bool:
	return g.cam_x > X - Stage.VIEW_W and g.cam_x < HALL_END and g.mode != 0

func busy() -> bool:
	return seq != ""

func tick(delta: float) -> void:
	if not here():
		return
	if seq != "":
		_tick_seq(delta)
		return
	_tick_ornaments(delta)
	_tick_stands()
	_tick_madame(delta)

# --- zumbis disfarçados --------------------------------------------------

func _tick_ornaments(delta: float) -> void:
	if g.locked and g.wave == 5:
		wait_t += delta
		if hidden_left() == 0:
			# Vale também quando todos os enfeites foram quebrados, até os de verdade.
			g.scene_done["disfarce"] = true
			if g.goal.get("set", "") == "disfarce":
				g.goal = {}
	var p: Player = g.player
	var left := 0
	for o in ornaments.duplicate():
		var dx := absf(p.world_x - float(o["x"]))
		var dz := absf(p.world_z - float(o["z"]))
		var hit := _struck(o["x"], o["z"])
		if hit:
			_reveal(o, true)
			continue
		if o["kind"] == "":
			continue
		left += 1
		# Treme de leve quando ela passa perto; se ficar ali, o zumbi pula.
		o["near"] = float(o["near"]) + delta if dx < 34.0 and dz < 18.0 and g.locked else 0.0
		var n: Sprite2D = o["node"]
		_stand(n, float(o["x"]) + (sin(g.clock * 40.0) * 0.7 if o["near"] > 0.2 else 0.0), o["z"], 60.0, 90.0)
		if o["near"] > 1.1 or wait_t > 16.0:
			_reveal(o, false)
			wait_t = 13.0

func hidden_left() -> int:
	return ornaments.filter(func(o: Dictionary) -> bool: return o["kind"] != "").size()

func _struck(x: float, z: float) -> bool:
	var p: Player = g.player
	var box := Rect2(x - 12.0, -50.0, 24.0, 50.0)
	if p.attack_active() and absf(p.world_z - z) <= 13.0 and p.attack_box().intersects(box):
		return true
	for s in g.shots:
		if absf(float(s["x"]) - x) < 16.0 and absf(float(s["z"]) - z) < 14.0 and float(s["h"]) < 50.0:
			return true
	return false

func _reveal(o: Dictionary, struck: bool) -> void:
	var y: float = g._ground_y(o["z"])
	g._strip("fx_boom", o["x"], y - 22.0, g._order(o["z"]) + 3, 14.0)
	g.audio.sfx("quebra")
	if o["kind"] == "":
		g.add_coins(float(o["x"]) - 18.0, o["z"], 0.0, 3, 18.0, 16.0)
		g.score += 50
	else:
		var e: Enemy = g._add_enemy(o["kind"], o["x"], o["z"])
		if struck:
			# Descoberto pelo reflexo: sai tonto e já machucado.
			e.hp = maxi(e.hp - 3, 1)
			e.stun(1.8)
			g.score += 300
			g._show_banner("DESCOBERTO! O ESPELHO NÃO MENTE")
		else:
			e.vy = 150.0
			e.height = 0.1
			e.cooldown = 0.7
			g.audio.sfx("estouro")
	(o["node"] as Node).queue_free()
	ornaments.erase(o)

# --- o espelho do contra ---------------------------------------------------

func _tick_stands() -> void:
	if g.scene_done.has("espelho") or g.wave < 6:
		return
	if g.cam_x > HOLD_CAM - 60.0 and g.goal.is_empty():
		g.goal = {"set": "espelho"}
		g._show_banner("UM ESPELHO SE MEXE AO CONTRÁRIO: QUEBRE!")
	for i in stands.size():
		var s := stands[i]
		if not s["whole"] or not _struck(s["x"], STAND_Z):
			continue
		s["whole"] = false
		g.player.hit_confirm = true
		if i != odd:
			(s["node"] as Sprite2D).frame = 3
			_shards(s["x"], 10)
			var e: Enemy = g._add_enemy("pipoca", s["x"], STAND_Z - 8.0)
			e.vy = 160.0
			e.height = 0.1
			g._show_banner("ESSE ERA NORMAL. OLHE DE NOVO!")
			return
		_begin("entra", s)
		return

func _shards(x: float, n: int) -> void:
	g.audio.sfx("vidro", 0.0)
	for i in n:
		var f: Dictionary = g._add_fx("fx_bolhinha", x + randf_range(-12.0, 12.0), g._ground_y(STAND_Z) - randf_range(20.0, 72.0), 400, {"frame": i % 2, "life": randf_range(0.5, 0.9), "vx": randf_range(-50.0, 50.0), "vy": randf_range(-60.0, 0.0), "g": 300.0})
		f["node"].modulate = Color(0.7, 0.9, 1.0)

func _begin(what: String, s: Dictionary) -> void:
	g.duo.restore(g)
	seq = what
	seq_t = 0.0
	home = Vector2(s["x"], STAND_Z)
	way_out = s["node"]
	way_out.frame = 1
	g.goal = {}
	g.audio.sfx("vidro", 0.0)
	var p: Player = g.player
	p.vel = Vector2.ZERO
	p.buf = ""
	p.height = 0.0
	p.ground = 0.0
	p.set_state(Actor.State.IDLE, "idle")

## Pausa curta, sem comando: a Isis entra no vidro, ou volta dele.
func _tick_seq(delta: float) -> void:
	seq_t += delta
	var p: Player = g.player
	p.anim_t += delta
	for e in g.enemies:
		e.anim_t += delta
	if seq_t > 0.5 and way_out.frame < 2:
		way_out.frame = 2
		g.audio.sfx("vidro", 0.0)
	if seq == "entra":
		if seq_t > 0.7 and seq_t < 1.7:
			var k := (seq_t - 0.7) / 1.0
			p.play("roll")
			p.world_x = lerpf(p.world_x, home.x, minf(1.0, delta * 6.0))
			p.world_z = lerpf(p.world_z, home.y, minf(1.0, delta * 6.0))
			p.height = sin(k * PI) * 34.0
			p.grow = 1.0 - k * 0.7
		if seq_t >= 1.7:
			way_out.frame = 0
			g.audio.sfx("bolha")
			g._strip("fx_ring", home.x, g._ground_y(home.y) - 30.0, 300, 11.0)
			seq = ""
			_trap()
		return
	# Volta: o vidro racha devagar, ela salta para fora e a moldura fica vazia.
	if seq_t > 1.3:
		way_out.frame = 3
		_shards(home.x, 14)
		seq = ""
		_release()

func _trap() -> void:
	trapped = true
	var p: Player = g.player
	p.grow = 1.0
	p.height = 0.0
	p.become("flor")
	p.world_x = g.flor.world_x
	p.world_z = g.flor.world_z
	p.facing = 1
	g.flor.visible = false
	g.scene_done["espelho"] = true
	g.audio.sfx("latido")

func _release() -> void:
	trapped = false
	var p: Player = g.player
	var f: Companion = g.flor
	f.world_x = p.world_x
	f.world_z = p.world_z
	f.ground = p.ground
	f.height = 0.0
	f.facing = p.facing
	f.visible = true
	f.play("happy", true)
	p.become("isis")
	p.world_x = home.x
	p.world_z = home.y - 8.0
	p.height = 24.0
	p.vy = 170.0
	p.jump_cut = true
	p.invuln = 2.0
	p.hp = mini(p.hp + 5, p.max_hp)
	p.set_state(Actor.State.JUMP, "jump")
	g._show_banner("A ISIS VOLTOU! AGORA AS DUAS JUNTAS!")
	g.audio.sfx("energia", 0.0)
	fakes_t = 1.0

# --- Madame Reflexo --------------------------------------------------------

func on_phase(phase: int) -> void:
	if trapped:
		var n: Sprite2D = g._picture("espelho", g.world)
		n.hframes = 4
		var x: float = g.cam_x + (220.0 if g.player.world_x < g.cam_x + 160.0 else 100.0)
		_stand(n, x, STAND_Z, 84.0, 140.0)
		_begin("sai", {"x": x, "node": n})
	else:
		fakes_t = 1.6

## Devolve o dano de um golpe nela: repetir faz a Madame copiar e se proteger; variar quebra a cópia.
func judge(e: Enemy, cat: String, dmg: int) -> int:
	if e.kind != "reflexo" or e.fake:
		return dmg
	same = same + 1 if cat == last_cat else 1
	if copying and cat != last_cat:
		copying = false
		same = 1
		last_cat = cat
		e.copy = ""
		g._show_banner("VARIOU, QUEBROU! BATE AGORA!")
		g.audio.sfx("vidro", 0.0)
		g._stars(e.world_x, e.feet_y() - 40.0, e.z_index, 8)
		if e.phase_t <= 0.0:
			e.stun(1.6)
		return dmg + 2
	last_cat = cat
	if same >= REPEATS and not copying:
		copying = true
		e.copy = cat
		g._show_banner("ELA COPIOU! MUDE DE GOLPE")
		g._strip("fx_ring", e.world_x, e.feet_y() - 4.0, e.z_index + 1, 12.0)
	return mini(dmg, 1) if copying else dmg

func _tick_madame(delta: float) -> void:
	var real: Enemy = null
	var copies: Array[Enemy] = []
	for e in g.enemies:
		if e.kind == "reflexo" and not e.dead:
			if e.fake:
				copies.append(e)
			else:
				real = e
	if real == null:
		if trapped and g.wave > 7:
			# Rede de segurança: sem a Madame, a Isis nunca fica presa no vidro.
			home = Vector2(g.player.world_x, STAND_Z)
			_release()
		for c in copies:
			c.take_hit(c.world_x, 1, 0.0, 0.0)
		copying = false
		return
	real.body.modulate = Color(0.62, 0.82, 1.25) if copying else Color.WHITE
	if real.phase < 1 or not copies.is_empty() or trapped or g.arena.chief==real:
		return
	fakes_t -= delta
	if fakes_t <= 0.0 and not real.is_busy() and real.state!=Actor.State.ATTACK:
		fakes_t = 9.0
		g._show_banner("SÓ A VERDADEIRA NÃO TEM REFLEXO!")
		var spots := [g.cam_x + 60.0, g.cam_x + 160.0, g.cam_x + 260.0]
		spots.shuffle()
		real.world_x = spots[0]
		g._on_outro_fx(real, "blink")
		for i in 2:
			var c: Enemy = g._add_enemy("reflexo", spots[i + 1], 14.0 + i * 24.0)
			c.fake = true
			c.hp = 1
			c.phase = 1
			g._on_outro_fx(c, "blink")

# --- reflexos na tela --------------------------------------------------------

func draw() -> void:
	used = 0
	# Durante a cortina totalmente opaca os visitantes ainda estão sendo
	# preparados. Não bloqueie a primeira imagem pedindo essas texturas.
	if here() and g.hud.curtain<1.:
		var rects: Array[Rect2] = []
		for w: Array in GLASS:
			if float(w[0]) < g.cam_x + Stage.VIEW_W and float(w[0]) + float(w[1]) > g.cam_x:
				rects.append(Rect2(float(w[0]) + 2.0, GLASS_TOP, float(w[1]) - 4.0, GLASS_H))
		_set_glass(mat, rects)
		for m in extras:
			_set_glass(m, rects)
		_sync_outfit(stand_mat, g.player)
		_sync_outfit(extras[0], g.player)
		_sync_outfit(extras[1], g.flor)
		_mirror_all()
		_mirror_stands()
	for i in range(used, pool.size()):
		pool[i].visible = false

func _sync_outfit(m: ShaderMaterial, actor: Actor) -> void:
	for key in ["parts","neon","edge","glow","pulse"]:
		var value = actor.mat.get_shader_parameter(key)
		if value != null:
			m.set_shader_parameter(key, value)
	m.set_shader_parameter("restored", g.restaurado(2))

func _set_glass(m: ShaderMaterial, rects: Array[Rect2]) -> void:
	var t: Transform2D = g.world.get_global_transform()
	var list: Array[Vector4] = []
	for r in rects.slice(0, 8):
		var a: Vector2 = t * r.position
		var b: Vector2 = t * r.end
		list.append(Vector4(a.x, a.y, b.x - a.x, b.y - a.y))
	m.set_shader_parameter("count", list.size())
	while list.size() < 8:
		list.append(Vector4.ZERO)
	m.set_shader_parameter("glass", list)

## Copia o desenho de alguém para o vidro da parede, menor e mais para cima.
func _put(tex: Texture2D, cols: int, rows: int, frame: int, flip: bool, off: Vector2, size: float, at: Vector2, m: ShaderMaterial, order: int) -> void:
	if used >= pool.size():
		return
	var s := pool[used]
	used += 1
	s.texture = tex
	s.hframes = cols
	s.vframes = rows
	s.frame = frame
	s.flip_h = flip
	# Lentes convexas e côncavas só nos vidros cenográficos. Nunca nas pistas.
	var lens := Vector2.ONE
	if (m == extras[0] or m == extras[1]) and not trapped and seq == "" and (g.restaurado(2)):
		var swing := sin(float(g.clock)*2.5 + at.x*0.022)
		lens = Vector2(1.04+0.18*swing,0.97-0.12*swing)
		off *= lens
	s.scale = lens * size
	s.position = Sheets.snap(at + off)
	s.material = m
	s.z_index = order
	s.visible = true

func _back(z: float, h: float) -> float:
	return 111.0 - (Actor.Z_MAX - z) * 0.42 - h * 0.85

func _reflect_sheet(sheet: String, anim: String, t: float, flip: bool, x: float, y: float, grow: float, m: ShaderMaterial, order: int) -> void:
	var info := Sheets.meta(sheet)
	if sheet == g.player.sheet and (m == extras[0] or m == stand_mat):
		info = g.player._info
	var a: Dictionary = info["anims"][anim]
	var i := int(t * float(a["fps"]))
	i = i % int(a["n"]) if a["loop"] else mini(i, int(a["n"]) - 1)
	var k := Sheets.ART * grow
	var ox := float(info["ox"])
	var tex:Texture2D
	var frame := Sheets.frame_at(a, i)
	if sheet == g.player.sheet and (m == extras[0] or m == stand_mat):
		tex = g.player.body.texture
		frame = g.player.body.frame
	elif sheet == g.flor.sheet and m == extras[1]:
		tex = g.flor.body.texture
		frame = g.flor.body.frame
	else:
		tex=Sheets.texture(sheet)
	_put(tex, int(info["cols"]), int(info["rows"]), frame, flip, Vector2(ox - float(info["w"]) if flip else -ox, -float(info["oy"])) * k, k, Vector2(x, y), m, order)

func _isis_pose() -> String:
	return POSES.get(g.player.anim, "idle")

func _mirror_all() -> void:
	var p: Player = g.player
	if p.visible and seq != "entra":
		var y := _back(p.world_z, p.ground + p.height)
		var restored:bool = g.restaurado(2)
		var playful := 0.85
		if restored and not trapped and g.scene_done.has("espelho"):
			playful += 0.085 * sin(g.clock * 3.0)
			y -= absf(sin(g.clock * 3.0)) * 3.0
		if trapped:
			_reflect_sheet("isis", _isis_pose(), p.anim_t, p.facing < 0, p.world_x, y, 0.85, mat, -8)
		else:
			_reflect_sheet(p.sheet, p.anim, p.anim_t, p.flipped(), p.world_x, y, playful * p.grow, extras[0], -8)
	if not trapped:
		var f: Companion = g.flor
		_reflect_sheet(f.sheet, f.anim, f.anim_t, f.facing < 0, f.world_x, _back(f.world_z, f.ground + f.height), 0.85, extras[1], -8)
	for o in ornaments:
		if absf(float(o["x"]) - g.cam_x - 160.0) > 200.0:
			continue
		var y := _back(o["z"], 0.0)
		if o["kind"] != "":
			_reflect_sheet(o["kind"], "idle", g.clock, o["x"] > p.world_x, o["x"], y, 0.85, mat, -8)
		else:
			var n: Sprite2D = o["node"]
			_put(n.texture, 5, 1, n.frame, true, Vector2(-20.0, -58.0) * 0.85, Sheets.ART * 0.85, Vector2(o["x"], y), mat, -8)
	for e in g.enemies:
		# A Madame de verdade não tem reflexo; as cópias têm.
		if not e.gone and e.body.visible and not (e.kind == "reflexo" and not e.fake) and e.state != Actor.State.OUTRO:
			_reflect_sheet(e.sheet, e.anim, e.anim_t, e.flipped(), e.world_x, _back(e.world_z, e.ground + e.height), 0.85 * e.grow, mat, -8)

## Nos três espelhos de pé ela aparece de corpo inteiro; num deles, anda para o lado contrário.
func _mirror_stands() -> void:
	if g.scene_done.has("espelho") or g.cam_x < HOLD_CAM - 330.0 or seq == "entra":
		return
	var rects: Array[Rect2] = []
	var p: Player = g.player
	var base: float = g._ground_y(STAND_Z)
	for i in stands.size():
		if not stands[i]["whole"]:
			continue
		var x: float = stands[i]["x"]
		rects.append(Rect2(x - 17.0, base - 73.0, 34.0, 67.0))
		var away := clampf((p.world_x - STANDS[1]) * 0.075, -5.0, 5.0)
		var flip := p.flipped()
		if i == odd:
			away = -away
			flip = not flip
		_reflect_sheet(p.sheet, p.anim, p.anim_t, flip, x + away, base - 10.0 - minf(p.height * 0.6,20.0), 0.87, stand_mat, g._order(STAND_Z) + 1)
	_set_glass(stand_mat, rects)
