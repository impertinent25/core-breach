extends SceneTree
## Use --write-movie com saída PNG a 60 Hz na cópia pública do jogo.
var game
var shot := 0
var draws := 0
var changes := 0
var previous := -1
var reply := 0
var bad := 0
var slowest := 0
var open_us := 0

func start_scene() -> void:
	var stamp := Time.get_ticks_usec()
	game._film(shot)
	open_us = maxi(open_us, Time.get_ticks_usec()-stamp)

func _init() -> void:
	Save.on = false
	Save.base = "user://cinema_qa_"
	setup.call_deferred()

func setup() -> void:
	Save.data = Save.blank()
	Settings.still_camera = false
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	start_scene()

func _process(_delta: float) -> bool:
	if game == null:
		return false
	if draws > 0:
		var stamp := Time.get_ticks_usec()
		game._physics_process(1.0/60.0)
		slowest = maxi(slowest, Time.get_ticks_usec()-stamp)
	if not game.cinema.visible:
		print("CENA ", shot, " imagens=", changes, " fim=", draws)
		if changes!=game.cinema.FRAMES:
			bad+=1
		shot += 1
		changes = 0
		previous = -1
		if shot == 4:
			print("SESSAO ", game.cinema.seen, " quadros=", draws, " efeitos=", reply)
			print("TEMPO abertura_us=",open_us," logica_max_us=",slowest)
			quit(int(game.cinema.seen!=15 or bad!=0 or draws!=1440))
			return false
		start_scene()
	if previous != game.cinema.cell:
		previous = game.cinema.cell
		changes += 1
	if game.audio.speakers["dupla"].playing:
		reply += 1
	draws += 1
	return false
