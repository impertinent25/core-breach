extends "res://tests/regressao_v013.gd"
## A regressão isola as sequências anteriores. A ajuda tem testes próprios.
func setup() -> void:
	super.setup()
	g.amizade.rest=2

	Save.data.jobs=[6,3,8,5,3,3]
	Save.data.jobs_mask=7
