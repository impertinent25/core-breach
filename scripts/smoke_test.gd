extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node = packed.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var player: Actor = game.player
	if player == null:
		_fail("player missing")
		return

	player.world_x = 220.0
	for i in 8:
		await physics_frame

	if not game.locked:
		_fail("first lock zone did not trigger")
		return
	if game.enemies.size() < 2:
		_fail("first wave did not spawn")
		return

	var enemy: Actor = game.enemies[0]
	await _strike(game, player, enemy, player.world_z)
	if enemy.hp >= enemy.max_hp and not enemy.dead:
		_fail("attack did not damage aligned enemy")
		return

	var other: Actor = game.enemies[1]
	other.hp = other.max_hp
	other.dead = false
	other.state = Actor.State.IDLE
	other.visible = true
	await _strike(game, player, other, player.world_z + 20.0)
	if other.hp < other.max_hp:
		_fail("hit landed outside Z tolerance")
		return

	print("SMOKE_OK hp=", enemy.hp, " wave=", game.enemies.size())
	quit(0)

func _strike(game: Node, player: Actor, enemy: Actor, enemy_z: float) -> void:
	for i in 30:
		if player.state == Actor.State.IDLE or player.state == Actor.State.WALK:
			break
		await physics_frame
	player.facing = 1
	player.state = Actor.State.IDLE
	enemy.speed = 0.0
	enemy.world_x = player.world_x + 12.0
	enemy.world_z = enemy_z
	enemy.invuln = 0.0
	player.request_attack()
	for i in 24:
		enemy.speed = 0.0
		enemy.world_x = player.world_x + 12.0
		enemy.world_z = enemy_z
		await physics_frame

func _fail(msg: String) -> void:
	push_error(msg)
	print("SMOKE_FAIL ", msg)
	quit(1)
