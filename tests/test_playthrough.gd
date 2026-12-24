extends SceneTree
## Um robô joga a fase inteira pelas mesmas entradas do jogador.
## godot --headless --fixed-fps 60 -s tests/test_playthrough.gd [-- --shots=pasta --cada=45 --lento --ate=segundos]
## --demo começa mostrando os movimentos da Isis (andar, virar, correr, pular) antes de lutar.
## --lento imita quem está aprendendo: reage devagar, para no meio e bate com menos ritmo.

var game: Node
var frame: int = 0
var shots: String = ""
var every: int = 45
var limit: float = 720.0
var slow: bool = false
var demo: bool = false
var play_f: int = 0
var last_wave: int = -1
var was_locked: bool = false
var seen: Dictionary = {}
var moves: Dictionary = {}

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
		if a.begins_with("--cada="):
			every = int(a.trim_prefix("--cada="))
		if a.begins_with("--ate="):
			limit = float(a.trim_prefix("--ate="))
		slow = slow or a == "--lento"
		demo = demo or a == "--demo"
	call_deferred("_run")

func _run() -> void:
	seed(11)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.bot = _bot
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
	var won: bool = game.mode == 4
	print("derrotas vistas: ", ", ".join(seen.keys()))
	print("golpes usados: ", ", ".join(moves.keys()))
	print("FIM modo=%d tempo=%.0fs vidas=%d continues=%d pontos=%d sequencia=%d curados=%d" % [game.mode, game.play_time, game.lives, game.continues, game.score, game.best_hits, game.rescued])
	print("PLAYTHROUGH_OK" if won else "PLAYTHROUGH_FALHOU")
	game.queue_free()
	await process_frame
	quit(0 if won or limit < 700.0 else 1)

func _bot() -> Dictionary:
	var out := {"dir": Vector2.ZERO, "run": false, "jump": false, "jump_held": false, "attack": false, "strong": false, "toy": false, "special": false}
	if game.mode != 2:
		out["attack"] = frame % (90 if slow else 20) == 0
		return out
	if slow and frame % 150 < 55:
		return out
	var p: Player = game.player
	play_f += 1
	if demo and play_f < 400:
		return _demo(out, play_f)
	var best: Enemy = null
	for e in game.enemies:
		if e.dead or e.state in [Actor.State.DOWN, Actor.State.OUTRO, Actor.State.BUBBLE]:
			continue
		if best == null or absf(e.world_x - p.world_x) < absf(best.world_x - p.world_x):
			best = e
	if best == null:
		# Sem zumbi por perto: pega o que estiver no chão, quebra a caixa do caminho e segue.
		out["dir"] = Vector2(1, 0)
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
	out["special"] = p.meter >= Player.METER_MAX and absf(dx) < 60.0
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
	out["jump_held"] = p.height > 0.0
	return out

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
