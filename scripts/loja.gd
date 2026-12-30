class_name Loja
extends RefCounted
## Roupas da loja, na ordem da folha vitrine.png: [id, nome, preço]. As 15 primeiras são as normais; as outras, as sombrias.

const OUTFITS := [
	["bailarina", "BAILARINA", 30], ["joaninha", "JOANINHA", 30], ["borboleta", "BORBOLETA", 40], ["bombeira", "BOMBEIRA", 40], ["doutora", "DOUTORA", 45],
	["elfa", "ELFA DA FLORESTA", 50], ["pirata", "PIRATA", 50], ["dinossaura", "DINOSSAURA", 55], ["fada", "FADA", 55], ["sereia", "SEREIA", 60],
	["unicornio", "UNICÓRNIO", 65], ["heroina", "SUPER-HEROÍNA", 70], ["cavaleira", "CAVALEIRA", 75], ["astronauta", "ASTRONAUTA", 80], ["rainha", "RAINHA", 90],
	["zumbizinha", "ZUMBIZINHA", 35], ["abobora", "ABOBRINHA", 35], ["gata", "GATA DE BRUXA", 40], ["mumia", "MÚMIA FOFA", 40], ["esqueletinha", "ESQUELETINHA", 45],
	["vodu", "BONECA DE PANO", 50], ["aranha", "ARANHINHA", 55], ["vampirinha", "VAMPIRINHA", 55], ["diabinha", "DIABINHA", 60], ["lobisomem", "LOBINHA", 60],
	["frankenstina", "FRANKENSTINA", 65], ["polvo", "POLVO DO ABISMO", 70], ["medusa", "MEDUSA", 75], ["noiva", "NOIVA FANTASMA", 80], ["ceifadora", "CEIFADORA DA LUA", 90],
]
const HALF := 15

static func ids() -> Array:
	return OUTFITS.map(func(o: Array) -> String: return o[0])

## Linha da vitrine: 0 é a roupa de sempre.
static func row(id: String) -> int:
	return ids().find(id) + 1

static func display(id: String) -> String:
	return "VESTIDO DE FESTA" if id == "" else str(OUTFITS[row(id) - 1][1])
