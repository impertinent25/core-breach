extends "res://tests/regressao_v020.gd"
## Compara os ataques de Isis sem confundir o dano de uma mordida autônoma.
func setup() -> void:
	super.setup()
	g.flor.rest=1000.0
