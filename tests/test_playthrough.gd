extends SceneTree
## Um robô joga a fase inteira pelas mesmas entradas do jogador.
## godot --headless --fixed-fps 60 -s tests/test_playthrough.gd [-- --shots=pasta --cada=45 --lento --ate=segundos]
## ARMA=foice e ROUPA=gata (variáveis de ambiente) jogam com uma arma e uma roupa da loja.
## --demo começa mostrando os movimentos da Isis (andar, virar, correr, pular) antes de lutar.
## --onda=5 começa direto naquela onda, para olhar uma cena sem jogar tudo antes.
## --lento imita quem está aprendendo: reage devagar, para no meio e bate com menos ritmo.

var game: Node
var frame: int = 0
var shots: String = ""
var every: int = 45
var limit: float = 840.0
var slow: bool = false
var demo: bool = false
var from_wave: int = 0
var play_f: int = 0
var last_wave: int = -1
var last_mark: Array = []
var still: int = 0
var was_locked: bool = false
var seen: Dictionary = {}
var moves: Dictionary = {}

func _init() -> void:
	Save.on = false          # o teste nunca mexe no jogo salvo de verdade
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
		if a.begins_with("--cada="):
			every = int(a.trim_prefix("--cada="))
		if a.begins_with("--ate="):
			limit = float(a.trim_prefix("--ate="))
		if a.begins_with("--onda="):
			from_wave = int(a.trim_prefix("--onda="))
		slow = slow or a == "--lento"
		demo = demo or a == "--demo"
	call_deferred("_run")

func _run() -> void:
	seed(int(OS.get_environment("SEMENTE")) if OS.has_environment("SEMENTE") else 11)
	if OS.has_environment("ARMA"):
		Save.data["weapon"] = OS.get_environment("ARMA")
	if OS.has_environment("ROUPA"):
		Save.data["outfit"] = OS.get_environment("ROUPA")
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.bot = _bot
	if from_wave > 0:
		_skip_to(from_wave)
	while frame < 60 * limit:
		await physics_frame
		frame += 1
		if game.locked != was_locked:
			was_locked = game.locked
			print("  t=%.1fs %s onda=%d" % [frame / 60.0, "TRAVA" if game.locked else "LIVRE", game.wave])
		if game.wave != last_wave:
			last_wave = game.wave
			print("t=%.1fs onda=%d vida=%d vidas=%d frutas=%d" % [frame / 60.0, game.wave, game.player.hp, game.lives, game.player.meter])
		if OS.has_environment("DEPURA") and frame % 600 == 0:
			var p: Player = game.player
			print("  q=%d isis x=%.0f z=%.0f %s/%s toy=%s sel=%d cam=%.0f locked=%s grupo=%d" % [frame, p.world_x, p.world_z, p.state, p.anim, p.toy, p.sel, game.cam_x, game.locked, game.group])
			for e in game.enemies:
				print("     %s x=%.0f z=%.0f h=%.0f st=%s hp=%d dead=%s" % [e.kind, e.world_x, e.world_z, e.height, e.state, e.hp, e.dead])
		# Parado no mesmo lugar por um minuto: travou.
		var mark := [game.wave, game.group, int(game.cam_x / 40.0), game.achados.got, game.espelho.hidden_left(), game.poco.best, int(game.torre.run / 40.0), game.torre.step, game.coracao.step, game.boss().hp if game.boss() != null else 0]
		if mark != last_mark:
			last_mark = mark
			still = 0
		still += 1
		if still > 3600:
			print("TRAVOU em ", mark, " isis x=%.0f z=%.0f chão=%.0f altura=%.0f estado=%d %s" % [game.player.world_x, game.player.world_z, game.player.ground, game.player.height, game.player.state, game.player.anim])
			for t in game.tasks:
				if not t["done"]:
					print("  tarefa aberta: %s %s x=%.0f altura=%.0f" % [t["set"], t["kind"], t["x"], t["h"]])
			for e in game.enemies:
				print("  %s x=%.0f z=%.0f chão=%.0f altura=%.0f estado=%d vida=%d morto=%s" % [e.kind, e.world_x, e.world_z, e.ground, e.height, e.state, e.hp, e.dead])
			break
		for e in game.enemies:
			if e.death != "":
				seen[e.death] = true
		if game.player.state == Actor.State.ATTACK:
			moves[game.player.anim] = true
		if shots != "" and frame % every == 0:
			await process_frame
			root.get_texture().get_image().save_png("%s/%05d.png" % [shots, frame])
		if game.mode == 4 and game.mode_t > 1.0:
			break
	print("Filmes da sessao: ", game.cinema.seen)
	var won: bool = game.mode == 4 and (from_wave > 0 or game.cinema.seen == 15)
	print("derrotas vistas: ", ", ".join(seen.keys()))
	print("golpes usados: ", ", ".join(moves.keys()))
	print("FIM modo=%d tempo=%.0fs vidas=%d continues=%d pontos=%d sequencia=%d curados=%d" % [game.mode, game.play_time, game.lives, game.continues, game.score, game.best_hits, game.rescued])
	print("moedas nesta partida: %d (carteira %d), pontos do mapa abertos: %d" % [game.coin_count, Save.data["wallet"], Save.data["places"]])
	print("PLAYTHROUGH_OK" if won else "PLAYTHROUGH_FALHOU")
	game.queue_free()
	await process_frame
	quit(0 if won or limit < 700.0 else 1)

func _skip_to(w: int) -> void:
	game._begin_play()
	game.wave = w
	for key in ["poco", "disfarce"] if w > 5 else ["poco"]:
		game.scene_done[key] = true
	if w > 6:
		game.scene_done["espelho"] = true
	if w > 8:
		game.scene_done["caixinha"] = true
	if w > 8:
		game.scene_done["trem"] = true
	if w > 9:
		game.torre.jump_to_roof()
	if w > 10:
		game.scene_done["virada"] = true
	game.trilho.over = true
	game.poco.landed = true
	for t in game.tasks:
		t["done"] = t["set"] != "engate"
	game.cam_x = float(Stage.WAVES[w]["cam"]) - (0.0 if w > 8 else 60.0)
	if w == 6:
		game.cam_x -= 120.0
	game.player.world_x = game.cam_x + 90.0
	game.player.height = 0.0
	game.player.ground = 0.0
	game.flor.world_x = game.cam_x + 60.0
	if OS.has_environment("VIRADA"):
		game.wave = 11          # só para filmar a passagem
	if w == 11:
		game.torre.leave()
	if w == 12:
		game.torre.leave()
		game.enemies.clear()
		game.coracao.step = "fim"
		game.scene_done["coracao"] = true
		game.manha.enter()

func _bot() -> Dictionary:
	var out := {"dir": Vector2.ZERO, "run": false, "jump": false, "jump_held": false, "attack": false, "strong": false, "toy": false, "special": false, "dodge": false}
	if game.mode != 2:
		out["attack"] = frame % (90 if slow else 20) == 0
		return out
	if slow and frame % 150 < 55:
		return out
	var p: Player = game.player
	out["jump_held"] = p.height > 0.0 or p.squat_t > 0.0
	play_f += 1
	if demo and play_f < 400:
		return _demo(out, play_f)
	if game.trilho.active:
		return _ride(out, p)
	if game.trem.active() and game.achados.step == "fim":
		return _train(out, p)
	if p.is_loba():
		return _giant(out, p)
	var spot := _spot()
	if spot != Vector3.ZERO:
		return _go_hit(out, p, spot)
	var task := _task(p)
	if game.poco.climbing:
		return _climb(out, p, task)
	if not task.is_empty() and not game.locked and game.enemies.is_empty():
		return _pull(out, p, task)
	if p.bumped != null and p.height <= 0.0 and frame % 20 == 0:
		out["jump"] = true
	var best: Enemy = null
	for e in game.enemies:
		if e.dead or e.state in [Actor.State.DOWN, Actor.State.OUTRO, Actor.State.BUBBLE]:
			continue
		if best == null or absf(e.world_x - p.world_x) < absf(best.world_x - p.world_x):
			best = e
	if best != null and still > 900 and p.ground > best.ground + 10.0:
		# Em cima de uma peça, atirando por cima do zumbi: desce.
		out["dir"] = Vector2(signf(best.world_x - p.world_x), signf(best.world_z - p.world_z))
		out["run"] = true
		return out
	if best == null:
		# Sem zumbi por perto: pega o que estiver no chão, quebra a caixa do caminho e segue.
		out["dir"] = Vector2(1, 0)
		if game.wave == 4 and not game.trilho.over:
			out["dir"] = Vector2(clampf((Stage.RIDE_X - p.world_x) / 8.0, -1, 1), clampf((26.0 - p.world_z) / 6.0, -1, 1))
			return out
		if game.poco.flying:
			out["dir"] = Vector2(clampf((game.poco.basket["x"] + 100.0 - p.world_x) / 12.0, -1, 1), 0)
			return out
		if game.wave == 5 and not game.poco.landed:
			out["dir"].y = clampf((26.0 - p.world_z) / 6.0, -1, 1)
			return out
		for it in game.items:
			if absf(it["x"] - p.world_x) < 150.0:
				out["dir"] = Vector2(signf(it["x"] - p.world_x), signf(it["z"] - p.world_z))
				return out
		for b in game.props:
			if b["hp"] > 0 and absf(b["x"] - p.world_x) < 60.0 and not game.locked:
				var bx: float = b["x"] - 22.0 - p.world_x
				out["dir"] = Vector2(signf(bx) if absf(bx) > 6.0 else 0.0, signf(b["z"] - p.world_z))
				# Encostada na borda esquerda da tela não dá para recuar: bate dali mesmo.
				if absf(bx) <= 10.0 or p.world_x <= game.cam_x + 18.0:
					out["dir"].x = 0.4
					out["attack"] = frame % 12 == 0
				return out
		out["run"] = not slow
		return out
	var dx := best.world_x - p.world_x
	var dz := best.world_z - p.world_z
	# No meio da marca do chefe ou da faixa dos cavalos: rola para fora.
	for r in game.runners:
		if absf(r["z"] - p.world_z) < 9.0 and frame % 30 == 0:
			out["dodge"] = true
			out["dir"] = Vector2(0, 1 if p.world_z < 27.0 else -1)
			return out
	if game.poco.tide_t >= 0.0 and game.poco.tide_t < 4.2:
		var tank: Dictionary = game.poco.tanks[0]
		if absf(game.poco.tanks[1]["x"] - p.world_x) < absf(tank["x"] - p.world_x):
			tank = game.poco.tanks[1]
		out["dir"] = Vector2(clampf((tank["x"] + 30.0 - p.world_x) / 10.0, -1, 1), clampf((38.0 - p.world_z) / 5.0, -1, 1))
		out["jump_held"] = true
		out["jump"] = p.bumped != null and p.height <= 0.0
		return out
	out["special"] = (p.howl_rest <= 0.0 if p.is_flor() else p.meter >= Player.METER_MAX) and absf(dx) < 60.0
	if absf(dz) > 5.0:
		out["dir"].y = signf(dz)
	if absf(dx) > 26.0 + best.half_width * 0.5:
		out["dir"].x = signf(dx)
	elif signf(dx) != float(p.facing):
		out["dir"].x = signf(dx)
	var close := absf(dx) < 38.0 + best.half_width * 0.5 and absf(dz) < 9.0
	if p.toy != "" and absf(dz) < 10.0 and absf(dx) < 110.0 and absf(dx) > 30.0 and signf(dx) == float(p.facing) and frame % 40 == 0:
		out["toy"] = true
	elif close:
		# Alterna médio e forte para passar por vários combos; pula de vez em quando.
		var beat := frame / (17 if slow else 8)
		if frame % (17 if slow else 8) == 0:
			if beat % 5 == 3 or beat % 7 == 5:
				out["strong"] = true
			else:
				out["attack"] = true
		if not slow and frame % 190 == 0:
			out["jump"] = true
	# No elevador, cai com força quando tem alguém no outro prato.
	if game.torre.riding():
		if p.height <= 0.0 and frame % 150 == 0:
			out["jump"] = true
			out["attack"] = false
		elif p.height > 24.0:
			out["strong"] = frame % 6 == 0
	# O Barão está na nuvem: pula e chuta.
	if best.kind == "barao" and best.height > 14.0 and absf(dx) < 46.0 and p.height <= 0.0:
		out["jump"] = frame % 24 == 0
	if best.kind == "barao" and p.height > 14.0 and absf(dx) < 44.0:
		out["attack"] = frame % 6 == 0
	out["jump_held"] = p.height > 0.0
	return out

## Cenas novas: onde bater ou o que pegar agora. z negativo na altura não existe; Vector3(x, z, altura).
func _spot() -> Vector3:
	var alive: bool = game.enemies.any(func(e: Enemy) -> bool: return not e.dead)
	if game.wave == 5 and game.locked and not alive:
		for o in game.espelho.ornaments:
			if o["kind"] != "":
				return Vector3(o["x"], o["z"], 0.0)
	if game.wave == 6 and not game.scene_done.has("espelho") and game.cam_x > CenaEspelho.HOLD_CAM - 60.0 and not alive:
		return Vector3(CenaEspelho.STANDS[game.espelho.odd], CenaEspelho.STAND_Z - 6.0, 0.0)
	if game.achados.step == "pecas":
		for d in game.achados.parts:
			if d["fly"] < 0.0:
				return Vector3(d["x"], d["z"], float(d["h"]))
	if game.achados.step == "defesa":
		for d in game.achados.toys:
			if d["rest"] <= 0.0 and d["act"] < 0.0 and absf(d["x"] - game.player.world_x) < 60.0:
				return Vector3(d["x"], d["z"], 0.0)
	return Vector3.ZERO

func _go_hit(out: Dictionary, p: Player, spot: Vector3) -> Dictionary:
	var dx := spot.x - p.world_x
	var grab := spot.z > 0.0
	out["jump_held"] = true
	out["dir"].x = signf(dx) if absf(dx) > (6.0 if grab else 20.0) or (absf(dx) > 3.0 and signf(dx) != float(p.facing)) else 0.0
	out["dir"].y = signf(spot.y - p.world_z) if absf(spot.y - p.world_z) > 5.0 else 0.0
	if grab:
		out["jump"] = frame % 8 == 0 and p.height <= 0.0 and (p.bumped != null or (absf(dx) < 16.0 and p.ground < spot.z))
	else:
		out["attack"] = absf(dx) < 26.0 and absf(spot.y - p.world_z) < 9.0 and frame % 12 == 0
	return out

## Montada na gigante: rebate ou pula a engrenagem, sobe na tampa, varia os golpes no espelho e pula as balas.
func _giant(out: Dictionary, p: Player) -> Dictionary:
	var c: CenaCoracao = game.coracao
	out["jump_held"] = true
	if c.step == "final":
		out["attack"] = frame % 30 == 0
		out["strong"] = out["attack"]
		return out
	var goal := Vector2(CenaCoracao.BOSS.x - 84.0, 28.0)
	if c.act == "calda" and c.act_t > 0.8:
		var lid: Dictionary = c.lids[0]
		goal = Vector2(lid["x"] + 37.0, 24.0)
		out["jump"] = p.ground < 10.0 and lid["top"] > 6.0 and absf(goal.x - p.world_x) < 26.0 and frame % 10 == 0
	elif c.act == "inclina":
		goal.x = CenaCoracao.X + 150.0
	if absf(goal.x - p.world_x) > 6.0:
		out["dir"].x = signf(goal.x - p.world_x)
	elif p.facing < 0:
		out["dir"].x = 0.3
	if absf(goal.y - p.world_z) > 6.0:
		out["dir"].y = signf(goal.y - p.world_z)
	for list: Array in [c.gears, game.torre.balls]:
		for q: Dictionary in list:
			if not q.get("back", false) and absf(q["z"] - p.world_z) < 18.0 and q["x"] > p.world_x and q["x"] - p.world_x < 62.0:
				if randi() % 2 == 0:
					out["attack"] = true
				elif q["x"] - p.world_x < 44.0:
					out["jump"] = p.height <= 0.0
	if absf(CenaCoracao.BOSS.x - p.world_x) < 110.0 and frame % 14 == 0:
		if c.act == "aberta":
			out["strong" if (frame / 14) % 4 == 3 else "attack"] = true
		elif c.act == "espelho":
			match c.last_cat:
				"mordida": out["strong"] = true
				"forte": out["special" if p.howl_rest <= 0.0 else "attack"] = true
				_: out["attack"] = true
	return out

## No trem: pula os vãos, foge das placas, solta o engate e corre da locomotiva.
func _train(out: Dictionary, p: Player) -> Dictionary:
	var hook: Dictionary = {}
	for t in game.tasks:
		if t["set"] == "engate" and not t["done"]:
			hook = t
	var foe: Enemy = null
	for e in game.enemies:
		if not e.dead and e.can_be_hit() and absf(e.world_x - p.world_x) < 130.0 and (foe == null or absf(e.world_x - p.world_x) < absf(foe.world_x - p.world_x)):
			foe = e
	out["jump_held"] = true
	out["dir"].x = 1.0
	out["run"] = game.trem.chasing
	if game.trem.horde and not hook.is_empty():
		var far: float = hook["x"] - p.world_x
		out["dir"] = Vector2(signf(far) if absf(far) > 18.0 else 0.0, signf(hook["z"] - p.world_z) if absf(hook["z"] - p.world_z) > 5.0 else 0.0)
		if absf(far) <= 24.0:
			if signf(far) != float(p.facing) and absf(far) > 3.0:
				out["dir"].x = signf(far)
			out["attack"] = frame % 12 == 0
	elif foe != null and not game.trem.chasing:
		var dx := foe.world_x - p.world_x
		var dz := foe.world_z - p.world_z
		out["dir"] = Vector2(signf(dx) if absf(dx) > 30.0 or signf(dx) != float(p.facing) else 0.0, signf(dz) if absf(dz) > 5.0 else 0.0)
		if absf(dx) < 42.0 and absf(dz) < 9.0 and frame % 8 == 0:
			out["strong" if (frame / 8) % 4 == 3 else "attack"] = true
	elif game.trem.hooked and not game.trem.chasing:
		out["dir"].x = 0.0
	for s in game.trem.signs:
		if s["x"] > p.world_x - 14.0 and s["x"] < p.world_x + 100.0 and absf(s["z"] - p.world_z) < 15.0:
			out["dir"].y = 1.0 if s["z"] < 26.0 else -1.0
	var ahead: float = out["dir"].x * 16.0
	if ahead != 0.0 and p.height <= 0.0 and game.trem.gap(p.world_x + ahead):
		out["jump"] = true
	return out

## No trilho: pula a falha, troca de faixa para fugir do caixote, bate em quem encosta e fica longe do carrossel.
func _ride(out: Dictionary, p: Player) -> Dictionary:
	out["jump_held"] = true
	var x: float = p.world_x - game.cam_x
	out["dir"].x = clampf((190.0 - x) / 20.0, -1.0, 1.0)
	for b in game.trilho.blocks:
		var ahead: float = b["x"] - p.world_x
		if b["kind"] == "falha" and ahead > 0.0 and ahead < 48.0:
			out["jump"] = true
		elif b["kind"] == "caixote" and ahead > -20.0 and ahead < 170.0 and absf(b["z"] - p.world_z) < 13.0:
			# Vai para a faixa livre mais perto.
			var goal := p.world_z
			for z: float in [5.0, 13.0, 21.0, 29.0, 37.0, 46.0]:
				var free := true
				for c in game.trilho.blocks:
					free = free and not (c["kind"] == "caixote" and absf(c["x"] - b["x"]) < 40.0 and absf(c["z"] - z) < 13.0)
				if free and (goal == p.world_z or absf(z - p.world_z) < absf(goal - p.world_z)):
					goal = z
			out["dir"].y = signf(goal - p.world_z)
	for e in game.enemies:
		if not e.dead and absf(e.world_x - p.world_x) < 46.0 and absf(e.world_z - p.world_z) < 14.0:
			out["attack"] = frame % 10 == 0
	return out

## Tarefa que falta e que a câmera já alcança.
func _task(p: Player) -> Dictionary:
	for t in game.tasks:
		if not t["done"] and absf(t["x"] - p.world_x) < 260.0 and t["x"] < game.cam_x + 330.0:
			return t
	return {}

func _pull(out: Dictionary, p: Player, t: Dictionary) -> Dictionary:
	var dx: float = t["x"] - p.world_x
	var up: float = t["h"] - p.ground
	out["jump_held"] = true
	out["dir"] = Vector2(signf(dx) if absf(dx) > 18.0 else 0.0, signf(t["z"] - p.world_z) if absf(t["z"] - p.world_z) > 5.0 else 0.0)
	if p.bumped != null and p.height <= 0.0 and up > 5.0:
		out["jump"] = frame % 6 == 0
	elif absf(dx) <= 24.0 and absf(t["z"] - p.world_z) <= 12.0:
		if signf(dx) != float(p.facing) and absf(dx) > 3.0:
			out["dir"].x = signf(dx)
		if absf(up) < 14.0:
			out["attack"] = frame % 12 == 0
		else:
			out["jump"] = frame % 70 == 0
	return out

## Na torre: fecha a válvula da tampa em que está e pula para a próxima.
func _climb(out: Dictionary, p: Player, task: Dictionary) -> Dictionary:
	var lids: Array = game.poco.lids
	var at := lids.find(p.plat) if p.plat != null else -1
	if not task.is_empty() and absf(float(task["h"]) - p.ground) < 6.0 and p.height <= 0.0:
		return _pull(out, p, task)
	if not task.is_empty() and float(task["h"]) < p.ground - 6.0:
		# Passou de uma válvula sem fechar: desce andando na direção dela.
		out["dir"] = Vector2(signf(float(task["x"]) - p.world_x), 0.0)
		return out
	if climb_at != at and p.height <= 0.0:
		climb_at = at
	var up: Dictionary = lids[climb_at + 1] if climb_at + 1 < lids.size() else {}
	var goal_x: float = up["x"] + up["w"] * 0.5 if not up.is_empty() else CenaPoco.X + 230.0
	var dx := goal_x - p.world_x
	out["jump_held"] = true
	out["dir"].x = signf(dx) if absf(dx) > 8.0 else 0.0
	out["dir"].y = signf(36.0 - p.world_z) if absf(36.0 - p.world_z) > 4.0 else 0.0
	var edge: float = 999.0
	if p.plat != null:
		edge = (p.plat["x"] + p.plat["w"] - p.world_x) if dx > 0.0 else (p.world_x - p.plat["x"])
	if p.height <= 0.0 and absf(36.0 - p.world_z) < 10.0 and (edge < 8.0 or absf(dx) < 30.0):
		out["jump"] = frame % 5 == 0
	# Tampa alta demais para um pulo só: segundo pulo no alto do primeiro.
	if p.height > 0.0 and p.vy < 30.0 and not p.air_jumped and not up.is_empty() and float(up["top"]) > p.ground + p.height - 4.0:
		out["jump"] = true
	if frame % 14 == 0 and p.height <= 0.0:
		for e in game.enemies:
			if not e.dead and absf(e.world_x - p.world_x) < 34.0 and e.height < 40.0 and absf(e.ground + e.height - p.ground) < 40.0:
				out["attack"] = true
	return out

var climb_at: int = -1

## Passeio de demonstração: [até o quadro, direção x, direção y].
const WALKS := [[45, 1, 0], [75, -1, 0], [100, 1, 0], [135, 0.7, 0.7], [170, -0.7, -0.7], [185, 0, 0], [189, 1, 0], [193, 0, 0], [240, 1, 0], [262, 0, 0], [300, -1, 0], [330, 0, 0], [400, 1, 0]]

func _demo(out: Dictionary, f: int) -> Dictionary:
	for w in WALKS:
		if f < int(w[0]):
			out["dir"] = Vector2(w[1], w[2])
			break
	out["jump"] = f in [272, 335, 372]
	out["jump_held"] = (f > 272 and f < 300) or (f > 372 and f < 396)
	out["attack"] = f == 384
	return out
