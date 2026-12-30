extends "res://tests/sessao_v022.gd"
## Varia a seleção da Coleção antes de abrir cada um dos quatro filmes.
func start_scene()->void:
	Save.data.places=10
	Save.data.outfit=["diabinha","fada","unicornio",""][shot]
	Save.data.flor_look=[1,3,5,2][shot]
	Save.data.scarf=[3,0,2,1][shot]
	Settings.light=shot
	Outfit.set_all("isis",shot==3)
	Outfit.set_all("flor",shot==3)
	game.wear_saved()
	super.start_scene()
