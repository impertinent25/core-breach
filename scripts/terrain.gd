class_name Terrain
extends RefCounted
## Terreno alto: peças em que dá para subir. Cada ator guarda em "ground" a altura do chão que o sustenta
## e em "height" quanto está acima dele, então as regras de luta continuam valendo em qualquer andar.

## Degrau que se sobe andando, sem pular.
const STEP := 5.0
## Ajuda de beirada: a Isis que cai com os pés quase na altura da peça sobe nela em vez de passar reto.
const GRIP := 9.0
## Medidas de cada peça, iguais às de tools/fase32.py: [largura, profundidade, altura da frente].
const KINDS := {
	"caixote": [40.0, 16.0, 26.0], "balcao": [84.0, 18.0, 34.0], "tablado": [120.0, 26.0, 20.0], "engrenagem": [62.0, 22.0, 9.0],
	"andaime": [110.0, 20.0, 36.0], "tampa": [74.0, 30.0, 9.0], "pudim": [60.0, 22.0, 26.0], "piso": [262.0, 50.0, 12.0], "piso2": [72.0, 50.0, 12.0],
	"cesto": [210.0, 44.0, 9.0], "chao": [570.0, 50.0, 12.0], "vagao": [400.0, 50.0, 12.0], "cabine": [170.0, 50.0, 12.0],
	"prato": [158.0, 50.0, 12.0], "nuvem": [80.0, 24.0, 14.0]}
## Peças finas: dá para passar por baixo e subir por elas pulando.
const THIN := ["engrenagem", "tampa", "piso", "piso2", "cesto", "chao", "vagao", "cabine", "nuvem"]

static var plats: Array[Dictionary] = []
## Chão de quem não está sobre peça nenhuma. No voo do balão ele sobe junto com o cesto.
static var base: float = 0.0

static func clear() -> void:
	plats.clear()
	base = 0.0

## foot é a altura do chão em que a peça se apoia; nas finas, a altura da face de baixo.
static func add(kind: String, x: float, z: float, foot: float = 0.0) -> Dictionary:
	var k: Array = KINDS[kind]
	var p := {"kind": kind, "x": x, "z": z, "w": k[0], "d": k[1], "foot": foot, "top": foot + float(k[2]), "thin": kind in THIN, "dx": 0.0, "dz": 0.0, "on": true, "home": Vector2(x, foot)}
	plats.append(p)
	return p

static func _over(p: Dictionary, x: float, z: float, slack: float) -> bool:
	return p["on"] and x >= p["x"] - slack and x <= p["x"] + p["w"] + slack and z >= p["z"] - slack * 0.4 and z <= p["z"] + p["d"] + slack * 0.4

## A peça mais alta que sustenta quem está nesse ponto, com os pés na altura top (ou null).
static func under(x: float, z: float, top: float, margin: float = 4.0) -> Variant:
	var best: Variant = null
	for p in plats:
		if p["top"] <= top + STEP and _over(p, x, z, margin) and (best == null or p["top"] > best["top"]):
			best = p
	return best

static func surface(x: float, z: float, top: float) -> float:
	var p: Variant = under(x, z, top)
	return maxf(float(p["top"]), base) if p != null else base

## Lateral de uma peça maciça no caminho de quem anda.
static func wall(x: float, z: float, top: float) -> Variant:
	for p in plats:
		if not p["thin"] and p["top"] > top + STEP and p["foot"] < top + 30.0 and _over(p, x, z, 1.0):
			return p
	return null

## Há uma peça alta logo adiante? Nesse caso o pulo sai inteiro, mesmo com um toque curto no botão.
static func ledge_near(x: float, z: float, top: float) -> bool:
	for p in plats:
		if p["on"] and p["top"] > top + STEP and p["top"] < top + 46.0 and x > p["x"] - 64.0 and x < p["x"] + p["w"] + 64.0 and z > p["z"] - 14.0 and z < p["z"] + p["d"] + 14.0:
			return true
	return false

## Leva junto quem está em cima de uma peça que se mexe. Chamar antes do passo do ator.
static func carry(a: Actor) -> void:
	if a.plat == null:
		return
	if a.height <= 0.0 and a.plat["on"]:
		a.world_x += a.plat["dx"]
		a.world_z += a.plat["dz"]
		a.ground = a.plat["top"]

## Acerta o ator com o terreno depois do passo dele; (px, pz) é de onde ele saiu.
static func settle(a: Actor, px: float, pz: float) -> void:
	var feet := a.ground + a.height
	var top := feet
	if a is Player and a.height > 0.0 and a.vy <= 0.0:
		top += GRIP
	a.bumped = null
	var w: Variant = wall(a.world_x, a.world_z, top)
	if w != null:
		a.bumped = w
		if wall(px, pz, top) != null:
			# Já estava dentro (a peça chegou até ele): sai pela frente.
			a.world_z = maxf(float(w["z"]) - 2.0, Actor.Z_MIN)
		elif wall(a.world_x, pz, top) == null:
			a.world_z = pz
		elif wall(px, a.world_z, top) == null:
			a.world_x = px
		else:
			a.world_x = px
			a.world_z = pz
	# Um salto ascendente conserva a altura absoluta ao atravessar um piso fino.
	# Na descida, a ajuda de borda conduz a sola para a face de apoio real.
	var limit := feet - STEP - 0.01 if a.vy > 0.0 and a.height > 0.0 else top
	var support: Variant = under(a.world_x, a.world_z, limit, 0.0)
	if a is Player and a.height > 0.0 and a.vy <= 0.0 and (support == null or support.top < feet - STEP):
		var edge: Variant = under(a.world_x, a.world_z, limit)
		if edge != null and edge.top >= feet - STEP and edge != support:
			var x := clampf(a.world_x, edge.x, edge.x + edge.w)
			var z := clampf(a.world_z, edge.z, edge.z + edge.d)
			var away := (a.world_x - x) * (a.world_x - px) + (a.world_z - z) * (a.world_z - pz)
			if away <= 0.0 and wall(x, z, top) == null:
				a.world_x = x
				a.world_z = z
				support = edge
	a.plat = support
	var g := maxf(float(a.plat["top"]), base) if a.plat != null else base
	if g != a.ground:
		a.height = maxf(feet - g, 0.0)
		a.ground = g
		if a.height <= 3.0 and a.vy <= 0.0:
			a.height = 0.0
			a.vy = 0.0
