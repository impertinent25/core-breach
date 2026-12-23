extends SceneTree
## Um robô joga a fase inteira pelas mesmas entradas do jogador.
## godot --headless --fixed-fps 60 -s tests/test_playthrough.gd [-- --shots=pasta --lento]
## --lento imita quem está aprendendo: reage devagar, para no meio e bate com menos ritmo.

var game: Node
var frame: int = 0
var shots: String = ""
var slow: bool = false
var last_wave: int = -1
var stats: Dictionary = {}

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
		slow = slow or a == "--lento"
	call_deferred("_run")

func _run() -> void:
	seed(11)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.bot = _bot
	while frame < 60 * 60 * 12:
		await physics_frame
		frame += 1
		if game.wave != last_wave:
			last_wave = game.wave
			print("t=%.1fs onda=%d vida=%d vias=%d" % [frame / 60.0, game.wave, game.player.hp, game.lives])
		if shots != "" and frame % 45 == 0:
			await process_frame
			root.get_texture().get_image().save_png("%s/%05d.png" % [shots, frame])
		if game.mode == 4 and game.mode_t > 1.0:
			break
	var won: bool = game.mode == 4
	print("continues=%d" % game.continues)
	print("FIM modo=%d tempo=%.0fs vias=%d pontos=%d sequencia=%d chefe=%s" % [game.mode, game.play_time, game.lives, game.score, game.best_hits, game.boss.hp if game.boss else "-"])
	print("PLAYTHROUGH_OK" if won else "PLAYTHROUGH_FALHOU")
	game.queue_free()
	await process_frame
	quit(0 if won else 1)

func _bot() -> Dictionary:
	var out := {"dir": Vector2.ZERO, "jump": false, "attack": false, "special": false}
	if game.mode != 2:
		out["attack"] = frame % (90 if slow else 20) == 0
		return out
	if slow and frame % 150 < 55:
		return out
	var p: Player = game.player
	if game.beam_node.visible and game.boss and absf(p.world_z - game.boss.beam_z) < 12.0:
		out["dir"] = Vector2(0, 1.0 if game.boss.beam_z < 27.0 else -1.0)
		return out
	var best: Enemy = null
	for e in game.enemies:
		if e.dead or e.state == Actor.State.DOWN:
			continue
		if best == null or absf(e.world_x - p.world_x) < absf(best.world_x - p.world_x):
			best = e
	if best == null:
		out["dir"] = Vector2(1, 0)
		if not game.items.is_empty():
			var it: Dictionary = game.items[0]
			out["dir"] = Vector2(signf(it["x"] - p.world_x), signf(it["z"] - p.world_z))
		return out
	var dx := best.world_x - p.world_x
	var dz := best.world_z - p.world_z
	out["special"] = p.meter >= Player.METER_MAX and absf(dx) < 40.0
	if absf(dz) > 5.0:
		out["dir"].y = signf(dz)
	if absf(dx) > 24.0 + best.half_width * 0.5:
		out["dir"].x = signf(dx)
	elif signf(dx) != float(p.facing):
		out["dir"].x = signf(dx)
	if absf(dx) < 34.0 + best.half_width * 0.5 and absf(dz) < 9.0:
		out["attack"] = frame % (17 if slow else 7) == 0
	return out
