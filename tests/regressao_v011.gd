extends "res://tests/arena_v010.gd"

## Primeiro sorteio sempre solo para comparar os 61 casos da v010.
## A participação de Flor é exercitada em dupla_v011.gd.
func setup() -> void:
	super.setup()
	g.dupla.rng.seed = 2
