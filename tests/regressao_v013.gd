extends "res://tests/regressao_v011.gd"
## Fixa exclusivamente a escolha do especial original para comparar com v012.
func setup() -> void:
	super.setup()
	p.special_deck.assign([2,1,0])
