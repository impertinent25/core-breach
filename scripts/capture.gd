extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node = packed.instantiate()
	root.add_child(game)
	for i in 20:
		await process_frame
	game.player.world_x = 220.0
	for i in 30:
		await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	var path := "user://core_breach_capture.png"
	img.save_png(path)
	print("CAPTURE ", ProjectSettings.globalize_path(path))
	quit(0)
