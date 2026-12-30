extends RefCounted
## Catálogo da Maria Flor. Os lenços e a iluminação neon continuam independentes.
const ITEMS := ["","piloto","florista","bosque","dragao","estrela"]
const NAMES := ["ORIGINAL","PILOTO","FLORISTA","BOSQUE","DRAGÃO","ESTRELA"]
const PLACES := [1,1,2,4,6,9]

static func limit(places:int) -> int:
	var n := 0
	for i in PLACES.size():
		if PLACES[i]<=places: n=i
	return n

static func index() -> int:
	return clampi(int(Save.data.get("flor_look",0)),0,limit(int(Save.data.get("places",1))))

static func sheet(which:String) -> Texture2D:
	var i := index()
	if i>0:
		var path := "res://assets/figurinos/%s%s.png"%[ITEMS[i],which]
		if ResourceLoader.exists(path):
			return load(path)
	match which:
		"_vida":return preload("res://assets/sprites/flor_vida.png")
		"_dupla":return preload("res://assets/parque_vivo/dupla.png")
	return preload("res://assets/sprites/flor.png")

static func apply(g) -> void:
	if g.flor.sheet=="flor":
		g.flor.body.texture=sheet("")
	var life:Node = g.flor.get_node_or_null("VidaFlor")
	if life:life.texture=sheet("_vida")
	if g.dupla: g.dupla.sprite.texture=sheet("_dupla")
