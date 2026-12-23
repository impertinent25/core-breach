extends SceneTree
## Confere a conta dos percentis. godot --headless -s tests/test_perf.gd

func _init() -> void:
	var falhas := 0
	var s := PackedFloat32Array([10, 20, 30, 40, 50, 60, 70, 80, 90, 100])
	falhas += _confere("p50 de 10 valores", PerfStats.percentil(s, 50.0), 50.0)
	falhas += _confere("p90 de 10 valores", PerfStats.percentil(s, 90.0), 90.0)
	falhas += _confere("p99 de 10 valores", PerfStats.percentil(s, 99.0), 100.0)
	falhas += _confere("p50 de 1 valor", PerfStats.percentil(PackedFloat32Array([7]), 50.0), 7.0)
	var r := PerfStats.resumir(PackedFloat32Array([16.0, 16.0, 16.0, 50.0]))
	falhas += _confere("pior quadro", r["pior_ms"], 50.0)
	falhas += _confere("fps do p50 (16 ms = 62,5 fps)", r["fps_p50"], 62.5)
	falhas += _confere("quantidade de quadros", r["quadros"], 4)
	print("TESTE_PERF_OK" if falhas == 0 else "TESTE_PERF_FALHOU (%d)" % falhas)
	quit(falhas)

func _confere(nome: String, obtido: float, esperado: float) -> int:
	if absf(obtido - esperado) > 0.01:
		print("FALHOU %s: obtido %.2f, esperado %.2f" % [nome, obtido, esperado])
		return 1
	return 0
