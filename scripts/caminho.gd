class_name Caminho
extends RefCounted
## Os pontos de salvamento da fase: quando cada um é alcançado e como começar a partida dali.

## [nome, onda], na mesma ordem dos quadrinhos de mapa_fase.png
const LIST := [
	["PARQUE LUA DOCE", 0], ["BASTIDORES DO CARROSSEL", 2], ["TRILHO DESGOVERNADO", 4],
	["TORRE DA CALDA", 4], ["TÚNEL DOS ESPELHOS", 5], ["ACHADOS E PERDIDOS", 8], ["TREM FANTASMA", 9],
	["TORRE DO PARQUE", 9], ["TELHADO DO BARÃO", 10], ["CORAÇÃO DA MÁQUINA", 11]]

## O ponto mais avançado que a partida já alcançou.
static func reached(g: Node2D) -> int:
	if g.wave >= 11:
		return 9 if g.scene_done.has("virada") else 8
	if g.wave == 10:
		return 8
	if g.wave == 9:
		return 7 if g.scene_done.has("trem") else (6 if g.scene_done.has("caixinha") else 5)
	if g.wave >= 5:
		return 5 if g.wave >= 8 else (4 if g.poco.landed else 3)
	if g.wave == 4:
		return 3 if g.trilho.over else 2
	return 1 if g.wave >= 2 else 0

## Deixa a fase como estaria se tudo antes do ponto já tivesse sido feito.
static func start_at(g: Node2D, i: int) -> void:
	if i <= 0:
		return
	var w: int = LIST[i][1]
	g.wave = w
	for k in w:
		g.talked.append(k)
	for key: Array in [["poco", 4], ["disfarce", 5], ["espelho", 5], ["caixinha", 6], ["trem", 7], ["elevador", 8], ["virada", 9]]:
		if i >= int(key[1]):
			g.scene_done[key[0]] = true
	if i >= 3:
		g.trilho.over = true
	if i >= 4:
		g.poco.landed = true
	for t in g.tasks:
		t["done"] = t["done"] or (t["set"] == "carrossel" and i >= 2)
	var p: Player = g.player
	var cam := float(Stage.WAVES[w]["cam"]) - 60.0
	match i:
		1:
			cam = 960.0
		2:
			cam = Stage.RIDE_X - 330.0
		3:
			cam = Stage.SHAFT_CAM
		4:
			cam = Stage.FLIGHT_END + 60.0
		6:
			cam = Stage.WAVES[8]["cam"]
		7, 8:
			cam = Stage.TOWER
	g.cam_x = cam
	g.place = Stage.place_of(cam)
	g.zone = Stage.ZONES[g.place][3]
	p.world_x = cam + 100.0
	p.world_z = 26.0
	p.height = 0.0
	p.ground = 0.0
	p.plat = null
	g.flor.world_x = cam + 66.0
	g.flor.world_z = 34.0
	g.flor.ground = 0.0
	match i:
		3:
			g.start_shaft()
		6:
			g.achados.skip()
			g.trem.open()
			p.world_x = CenaTrem.X + 34.0
			g.flor.world_x = CenaTrem.X + 14.0
		8:
			g.torre.jump_to_roof()
		9:
			g.torre.leave()
