extends SceneTree

func _init() -> void:
	Save.base = "user://teste_repetidos_%d_" % Time.get_ticks_usec()
	Save.use(0)
	for kind: String in Player.TOYS:
		assert(not Colecao.collect(kind))
		assert(Colecao.count(kind) == 0)
	for n in range(1, 21):
		for kind: String in Player.TOYS:
			var changed := Colecao.collect(kind)
			assert(changed == (n % 5 == 0))
		assert(Save.store())
		Save.use(1)
		assert(Save.data["found"].is_empty())
		Save.use(0)
		for kind: String in Player.TOYS:
			assert(Colecao.count(kind) == n)
			assert(Colecao.rank(kind) == n / 5)
		if n % 5 == 0:
			print(n, " repetidos: ", Colecao.label("agua"))
	Save.erase(0)
	print("REPETIDOS_OK ", Player.TOYS.size(), " itens")
	quit()
