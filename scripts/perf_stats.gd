class_name PerfStats
extends RefCounted
## Estatísticas de tempo de quadro. Tudo em milissegundos; FPS é só a conversão 1000 / ms.
## Percentil pelo método do posto mais próximo: p99 é o quadro mais lento entre os 99% mais rápidos,
## ou seja, o tempo que 99% dos quadros ficam abaixo. O FPS do p99 é o FPS que 99% dos quadros atingem.

static func percentil(ordenado: PackedFloat32Array, p: float) -> float:
	if ordenado.is_empty():
		return 0.0
	var posto := clampi(ceili(p / 100.0 * ordenado.size()) - 1, 0, ordenado.size() - 1)
	return ordenado[posto]

static func resumir(quadros_ms: PackedFloat32Array) -> Dictionary:
	var s := quadros_ms.duplicate()
	s.sort()
	var n := s.size()
	if n == 0:
		return {"quadros": 0}
	var soma := 0.0
	for v in s:
		soma += v
	var media := soma / n
	var p50 := percentil(s, 50.0)
	var p90 := percentil(s, 90.0)
	var p99 := percentil(s, 99.0)
	return {
		"quadros": n,
		"media_ms": snappedf(media, 0.01),
		"p50_ms": snappedf(p50, 0.01),
		"p90_ms": snappedf(p90, 0.01),
		"p99_ms": snappedf(p99, 0.01),
		"pior_ms": snappedf(s[n - 1], 0.01),
		"fps_media": snappedf(1000.0 / maxf(media, 0.001), 0.1),
		"fps_p50": snappedf(1000.0 / maxf(p50, 0.001), 0.1),
		"fps_p90": snappedf(1000.0 / maxf(p90, 0.001), 0.1),
		"fps_p99": snappedf(1000.0 / maxf(p99, 0.001), 0.1),
	}
