extends "res://tests/campanha_v013.gd"
## Física da campanha a 60 Hz. Entrada simulada sem pular paradas.
var setup_done:=false
var mid_seen:={}
var last_gift:=0

func _bot() -> Dictionary:
	if not setup_done:
		setup_done=true
		Settings.relaxed=OS.get_cmdline_user_args().has("leve")
		game.player.special_rng.seed=13
		game.dupla.rng.seed=11
		game.amizade.rng.seed=17
		print("MODO LEVE ",Settings.relaxed)
	if game.segunda.style>=0 and not mid_seen.has(game.segunda.style):
		mid_seen[game.segunda.style]=true
		print("SEGUNDA_FASE ",game.segunda.style," onda=",game.wave)
	if game.amizade.count!=last_gift:
		last_gift=game.amizade.count
		print("AJUDA ",last_gift," onda=",game.wave)
	return super._bot()
