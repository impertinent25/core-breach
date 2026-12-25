extends "res://tests/test_playthrough.gd"
## Joga a fase completa com os comandos normais e informa cada sorteio observado.
var newest := -1

func _bot() -> Dictionary:
	var p: Player=game.player
	if not p.is_flor() and p.special_card>=0 and p.special_card!=newest:
		newest=p.special_card
		print("PODER ",newest," passo=",frame," onda=",game.wave)
	return super._bot()
