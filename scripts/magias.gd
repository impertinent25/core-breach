class_name Magias
extends RefCounted
## O que as armas da loja soltam no ar: luas, morcegos, fantasmas, abóboras e acordes. Os tiros entram em Game.shots,
## então também puxam alavanca e quebram caixa. Na prévia do menu tudo sai no tamanho da Isis (grow).

var g: Node2D

func _init(game: Node2D) -> void:
	g = game

func cast(what: String) -> void:
	var p: Player = g.player
	var f := p.facing
	match what:
		"garra":
			_mark("fx_garra", 34.0, 28.0, 24.0)
		"garra_alta":
			_mark("fx_garra", 22.0, 48.0, 24.0)
		"corte":
			_mark("fx_corte", 40.0, 32.0, 24.0)
		"garras":
			for d in [-1, 1]:
				for i in 2:
					_shot("fx_garra", {"mode": "reta", "dir": d, "h": 24.0, "x0": 26.0 + i * 22.0, "vx": 190.0, "life": 0.6, "dmg": 2, "knock": 180.0, "lift": 140.0, "r": 16.0, "rz": 26.0, "pierce": true, "size": 1.0, "kill": "apart", "fps": 6.0})
		"lua":
			g.audio.sfx("magia")
			_shot("fx_lua", {"mode": "reta", "x0": 34.0, "h": 24.0, "vx": 215.0, "life": 0.75, "dmg": 2, "knock": 150.0, "lift": 90.0, "r": 14.0, "rz": 14.0, "pierce": true, "kill": "apart", "fps": 8.0})
		"luas":
			for i in 3:
				for d in [-1, 1]:
					_shot("fx_lua", {"mode": "reta", "dir": d, "dz": (i - 1) * 15.0, "x0": 24.0 + i * 8.0, "h": 24.0, "vx": 200.0, "life": 0.9, "dmg": 2, "knock": 150.0, "lift": 120.0, "r": 14.0, "rz": 11.0, "pierce": true, "kill": "apart", "fps": 8.0})
		"morcegos":
			_bats(3)
		"enxame":
			_bats(7)
		"pulo", "pulo_forte":
			var big := what == "pulo_forte"
			g.audio.sfx("pouso")
			g._strip("fx_ring", p.world_x, p.feet_y() - 4.0, p.z_index - 1, 14.0)
			burst(p.world_x, p.world_z, 62.0 if big else 50.0, 26.0, 2 if big else 1, 190.0 if big else 40.0, 170.0 if big else 110.0, "flat" if big else "")
		"tremor":
			g.shake = maxf(g.shake, 2.6)
			g._strip("fx_slam", p.world_x + f * 34.0, p.feet_y() - 12.0, p.z_index + 1, 16.0)
			burst(p.world_x + f * 34.0, p.world_z, 58.0, 26.0, 1, 130.0, 160.0, "flat")
		"fantasma":
			_shot("fx_fantasma", {"mode": "sobe", "x0": 30.0, "h": 10.0, "vx": 12.0, "vh": 120.0, "life": 0.7, "dmg": 1, "knock": 20.0, "lift": 260.0, "r": 14.0, "rz": 14.0, "pierce": true, "kill": "balloon", "fps": 9.0, "alpha": 0.85})
		"fantasmas":
			for i in 5:
				_shot("fx_fantasma", {"mode": "busca", "dir": 1 if i % 2 == 0 else -1, "x0": 18.0 + i * 5.0, "dz": (i - 2) * 9.0, "h": 24.0 + (i % 3) * 8.0, "vx": 130.0, "life": 2.2, "dmg": 2, "knock": 60.0, "lift": 200.0, "r": 12.0, "rz": 12.0, "kill": "balloon", "fps": 9.0, "alpha": 0.85})
		"magia":
			_shot("fx_abobrinha", {"mode": "reta", "x0": 30.0, "h": 27.0, "vx": 235.0, "life": 0.55, "dmg": 1, "knock": 50.0, "lift": 0.0, "r": 8.0, "rz": 11.0, "kill": "hiccup", "fps": 14.0})
		"magia_alta":
			_shot("fx_abobrinha", {"mode": "reta", "x0": 28.0, "h": 34.0, "vx": 215.0, "vh": 55.0, "life": 0.6, "dmg": 1, "knock": 40.0, "lift": 100.0, "r": 9.0, "rz": 12.0, "kill": "hiccup", "fps": 14.0})
		"leque":
			for i in 3:
				_shot("fx_abobrinha", {"mode": "reta", "dz": (i - 1) * 6.0, "vz": (i - 1) * 34.0, "x0": 32.0, "h": 27.0, "vx": 230.0, "life": 0.6, "dmg": 1, "knock": 120.0, "lift": 70.0, "r": 9.0, "rz": 11.0, "kill": "dance", "fps": 14.0})
		"bomba":
			_shot("fx_abobora", {"mode": "cai", "x0": 14.0, "h": 44.0, "vx": 120.0, "vh": 150.0, "life": 2.0, "dmg": 4, "knock": 150.0, "lift": 190.0, "r": 13.0, "rz": 13.0, "area": 40.0, "kill": "splat", "fps": 9.0})
		"roda", "roda_curta":
			# Uma roda de cada vez: a nova troca a antiga.
			for s in g.shots:
				if s.get("mode", "") == "gira":
					s["life"] = 0.0
			for i in 4:
				_shot("fx_abobrinha", {"mode": "gira", "a": i * TAU / 4.0, "h": 24.0, "life": 3.6 if what == "roda" else 1.2, "dmg": 1, "knock": 110.0, "lift": 60.0, "r": 9.0, "rz": 11.0, "pierce": true, "again": 0.7, "kill": "dance", "fps": 10.0, "size": 1.3})
		"chuva":
			var goals: Array[Vector2] = []
			for e: Enemy in g.enemies:
				if not e.dead and absf(e.world_x - p.world_x) < 170.0 and goals.size() < 5:
					goals.append(Vector2(e.world_x, e.world_z))
			while goals.size() < 5:
				goals.append(Vector2(p.world_x + f * (34.0 + goals.size() * 24.0) * p.grow, clampf(p.world_z + randf_range(-14.0, 14.0), Actor.Z_MIN, Actor.Z_MAX)))
			for i in 5:
				_shot("fx_abobora", {"mode": "cai", "at": goals[i], "h": 150.0 + i * 34.0, "vx": 0.0, "vh": -60.0, "life": 3.0, "dmg": 2, "knock": 110.0, "lift": 170.0, "r": 12.0, "rz": 12.0, "area": 28.0, "kill": "flat", "fps": 9.0})
		"cara":
			g.audio.sfx("b_abobora", 0.0)
			g.shake = maxf(g.shake, 1.5)
			_shot("fx_cara", {"mode": "susto", "x0": 62.0, "h": 40.0, "vx": 0.0, "life": 0.75, "dmg": 3, "knock": 290.0, "lift": 0.0, "stun": 1.0, "r": 46.0, "rz": 26.0, "pierce": true, "kill": "shrink"})
		"acorde":
			_wave(f)
		"acordes", "show":
			g.audio.sfx("acorde", 0.0)
			for d in [-1, 1]:
				_wave(d)
			if what == "show":
				for i in 6:
					_note(1 if i % 2 == 0 else -1, i)
		"nota":
			_note(f, randi() % 5)

## Risco parado na frente da Isis, só para dar corpo ao golpe.
func _mark(sheet: String, dx: float, h: float, fps: float) -> void:
	var p: Player = g.player
	if g.fx.size() >= g.FX_BUDGET:
		return
	g._strip(sheet, p.world_x + p.facing * dx * p.grow, p.feet_y() - (p.height + h) * p.grow, p.z_index + 2, fps)
	var n: Sprite2D = g.fx[-1]["node"]
	n.flip_h = p.facing < 0
	n.scale *= p.grow

func _bats(n: int) -> void:
	g.audio.sfx("morcegoma_guincho", 0.2, -4.0)
	var f: int = g.player.facing
	for i in n:
		_shot("fx_morcego", {"mode": "busca", "dir": f if n < 5 or i % 2 == 0 else -f, "x0": 26.0, "dz": (i - n / 2) * 7.0, "h": 26.0 + (i % 3) * 9.0, "vx": 150.0 + i * 8.0, "life": 1.5, "dmg": 1, "knock": 60.0, "lift": 0.0, "r": 9.0, "rz": 11.0, "kill": "balloon", "fps": 12.0})

func _wave(d: int) -> void:
	_shot("fx_acorde", {"mode": "reta", "dir": d, "x0": 34.0, "h": 26.0, "vx": 190.0, "life": 0.62, "dmg": 2, "knock": 210.0, "lift": 60.0, "r": 14.0, "rz": 22.0, "pierce": true, "kill": "dance", "fps": 10.0})

func _note(d: int, i: int) -> void:
	_shot("fx_nota", {"mode": "busca", "dir": d, "x0": 12.0, "dz": float(i % 3 - 1) * 8.0, "h": 36.0 + (i % 3) * 6.0, "vx": 120.0, "life": 1.4, "dmg": 1, "knock": 70.0, "lift": 60.0, "r": 8.0, "rz": 11.0, "kill": "dance", "fps": 0.0, "frame": i % 3, "size": 1.5})

func _shot(sheet: String, data: Dictionary) -> void:
	var p: Player = g.player
	var k := p.grow
	var d: int = data.get("dir", p.facing)
	var at: Vector2 = data.get("at", Vector2(p.world_x + d * float(data.get("x0", 0.0)) * k, clampf(p.world_z + float(data.get("dz", 0.0)), Actor.Z_MIN, Actor.Z_MAX)))
	data["dir"] = d
	data["vx"] = float(data.get("vx", 0.0)) * d * k
	data["vh"] = float(data.get("vh", 0.0)) * k
	data["hit"] = {}
	if p.move.get("ranged",false) and p.serie.index>0:
		# O leque compartilha o registro de alvos da mesma salva.
		if not p.move.has("salvo"):p.move.salvo={}
		data.hit=p.move.salvo
		data.link=p.serie.token
		data.dmg=1
		data.knock=p.move.knock
		data.lift=0.
		data.x0=18.
		at.x=p.world_x+d*18.*k
	var s: Dictionary = g._add_shot("magia", sheet, at.x, at.y, float(data["h"]) * k + p.height, data)
	s["h"] = float(data["h"]) * k + p.height
	var n: Sprite2D = s["node"]
	n.scale *= float(data.get("size", 1.0)) * k
	n.flip_h = d < 0
	n.modulate.a = float(data.get("alpha", 1.0))
	n.frame = int(data.get("frame", 0))
	n.visible = false                    # aparece no próximo quadro, já no lugar certo

## Avança um tiro. Devolve true quando ele acabou.
func tick_shot(s: Dictionary, delta: float) -> bool:
	var p: Player = g.player
	var n: Sprite2D = s["node"]
	n.visible = true
	var k := p.grow
	var fps: float = s.get("fps", 0.0)
	if fps > 0.0:
		n.frame = int(s["t"] * fps) % n.hframes
	var left: float = s["life"] - s["t"]
	match s["mode"]:
		"reta":
			s["x"] += s["vx"] * delta
			s["z"] = clampf(s["z"] + float(s.get("vz", 0.0)) * delta, Actor.Z_MIN, Actor.Z_MAX)
			s["h"] += s["vh"] * delta
		"sobe":
			s["x"] += s["vx"] * delta
			s["h"] += s["vh"] * delta
		"busca":
			# Vai reto e curva até o zumbi mais perto que está na frente.
			var goal: Enemy = null
			for e: Enemy in g.enemies:
				if e.can_be_hit() and not s["hit"].has(e) and absf(e.world_x - s["x"]) < 150.0 and (goal == null or absf(e.world_x - s["x"]) < absf(goal.world_x - s["x"])):
					goal = e
			if goal != null and s["t"] > 0.16:
				s["vx"] = move_toward(s["vx"], signf(goal.world_x - s["x"]) * 170.0, 700.0 * delta)
				s["z"] = move_toward(s["z"], goal.world_z, 60.0 * delta)
				s["h"] = move_toward(s["h"], goal.height + goal.ground - float(s["g"]) + goal.body_height * 0.55, 70.0 * delta)
			s["x"] += s["vx"] * delta
			n.flip_h = s["vx"] < 0.0
		"gira":
			s["a"] += delta * 4.6
			s["x"] = p.world_x + cos(s["a"]) * 34.0 * k
			s["z"] = p.world_z + sin(s["a"]) * 13.0
			s["g"] = p.ground
			s["h"] = p.height + 24.0 * k
		"cai":
			s["x"] += s["vx"] * delta
			s["vh"] -= 520.0 * k * delta
			s["h"] += s["vh"] * delta
			var hit := float(s["h"]) <= 6.0
			for e: Enemy in g.enemies:
				hit = hit or (s["vh"] < 40.0 and e.can_be_hit() and g._near(s, e, 6.0, 12.0) and float(s["h"]) < e.height + e.body_height and float(s["h"]) > e.height - 8.0)
			if hit:
				g.audio.sfx("abobora_paf")
				var y: float = g._ground_y(s["z"], s["g"]) - s["h"]
				g._strip("fx_boom", s["x"], y - 4.0, n.z_index + 2, 14.0)
				g.fx[-1]["node"].modulate = Color(1.0, 0.72, 0.4)
				g.fx[-1]["node"].scale *= k
				g._drops(s["x"], y, n.z_index, 3)
				burst(s["x"], s["z"], s["area"], 18.0, s["dmg"], s["knock"], s["lift"], s["kill"], s["g"])
				return true
		"susto":
			n.frame = 0 if s["t"] < 0.06 else (1 if s["t"] < 0.12 else (2 if int(s["t"] * 9.0) % 2 == 0 else 3))
	if left < 0.18 and s["mode"] != "cai":
		n.modulate.a = float(s.get("alpha", 1.0)) * clampf(left / 0.18, 0.0, 1.0)
	if s["mode"] != "cai" and _strike(s):
		_poof(s)
		return true
	return left <= 0.0 or s["x"] < g.cam_x - 40.0 or s["x"] > g.cam_x + g.VIEW_W + 40.0

func _poof(s: Dictionary) -> void:
	g._stars(s["x"], g._ground_y(s["z"], s["g"]) - s["h"], (s["node"] as Node2D).z_index, 2)

## Acerta quem está no caminho. Devolve true quando o tiro se gasta.
func _strike(s: Dictionary) -> bool:
	var pierce: bool = s.get("pierce", false)
	var hit: Dictionary = s["hit"]
	for b: Dictionary in g.props:
		if b["hp"] > 0 and not hit.has(b["x"]) and s["h"] < 50.0 and absf(float(b["x"]) - s["x"]) < 10.0 + float(s["r"]) and absf(float(b["z"]) - s["z"]) < 14.0:
			hit[b["x"]] = true
			g._crack_prop(b, 1)
			if not pierce:
				return true
	for e: Enemy in g.enemies:
		if not e.can_be_hit() or (hit.has(e) and (not s.has("again") or s["t"] - float(hit[e]) < float(s["again"]))):
			continue
		var up: float = g._rise(e, s)
		if absf(e.world_x - s["x"]) > float(s["r"]) + e.half_width or absf(e.world_z - s["z"]) > float(s["rz"]) + e.deep or s["h"] < up - 18.0 or s["h"] > up + e.body_height + 20.0:
			continue
		hit[e] = s["t"]
		var from: float = g.player.world_x if s["mode"] == "gira" else s["x"] - signf(s["dir"]) * 20.0
		if s.has("link"):
			g._linked_hit(s,e,from)
		else:
			g._toy_hit(e, from, s["dmg"], s["knock"], s["lift"], s["kill"],s.style_fx)
		if s.has("stun") and not e.dead and not e.info.get("boss", false):
			e.stun(s["stun"])
			e.vx = signf(s["dir"]) * float(s["knock"])
		if not pierce:
			return true
	return false

## Pancada redonda no chão.
func burst(x: float, z: float, rx: float, rz: float, dmg: int, knock: float, lift: float, kill: String, ground: float = NAN) -> void:
	var level: float = g.player.ground if is_nan(ground) else ground
	for e: Enemy in g.enemies:
		if e.can_be_hit() and absf(e.world_x - x) < rx + e.half_width and absf(e.world_z - z) < rz + e.deep and absf(e.ground + e.height - level) < 42.0:
			g._toy_hit(e, x, dmg, knock, lift, kill,"fx_abobora" if not is_nan(ground) else g.player.arsenal)
	for b: Dictionary in g.props:
		if b["hp"] > 0 and absf(float(b["x"]) - x) < rx and absf(float(b["z"]) - z) < rz + 6.0:
			g._crack_prop(b, 1)

## Escudo da sombrinha: apaga os tiros que chegam pela frente.
func guard() -> void:
	var p: Player = g.player
	if not p.move.get("shield", false) or not p.attack_active():
		return
	for e in g.enemies:
		if e.pattern != null and e.pattern.guard(e,p):
			g.itens_fx.intercept(e.pattern.guard_at)
			g.contatos.spawn(e.pattern.guard_at,p.facing,p.move,true)
			g._stars(p.world_x+p.facing*34,p.feet_y()-p.height-22,p.z_index+2,2)
	for s in g.enemy_shots.duplicate():
		var ahead: float = (s["x"] - p.world_x) * p.facing
		if ahead > -6.0 and ahead < 62.0 and absf(s["z"] - p.world_z) < 24.0:
			var at := Vector2(s["x"],g._ground_y(s["z"],s["g"])-s["h"])
			g.itens_fx.intercept(at)
			g.contatos.spawn(at,p.facing,p.move,true)
			g._stars(s["x"], g._ground_y(s["z"], s["g"]) - s["h"], (s["node"] as Node2D).z_index, 2)
			s["node"].queue_free()
			g.enemy_shots.erase(s)
