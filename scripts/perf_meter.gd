extends CanvasLayer
## Medidor de FPS (F3) e benchmark repetível (--benchmark, cena pesada-v1). Autoload "Perf".
## O benchmark só troca o robô de entrada (game.bot) e usa a cena pesada. Não muda regras do jogo.
## Saída: resultado-benchmark.jsonl e benchmark-log.txt ao lado do .exe (cópia também em user://).

const JANELA := 600
const AQUECIMENTO_S := 3.0
const DURACAO_S := 60.0
const SEMENTE := 20261223
const CENA := "pesada-v1"
const ROTAS := [Vector2(1, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(-1, -1)]

var rotulo: Label
var mostrar := false
var ultimos := PackedFloat32Array()
var posicao := 0
var tempo_rotulo := 0.0

var fase := 0 # 0 parado, 1 aquecendo, 2 medindo, 3 terminou
var tempo_fase := 0.0
var quadro_robo := 0
var amostras := PackedFloat32Array()
var jogo: Node
var versao := "dev"
var pasta_resultado := ""
var caminho_log := ""
var benchmark_ligado := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rotulo = Label.new()
	rotulo.position = Vector2(8, 6)
	rotulo.add_theme_font_size_override("font_size", 12)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0, 0, 0, 0.6)
	fundo.set_content_margin_all(4)
	rotulo.add_theme_stylebox_override("normal", fundo)
	rotulo.visible = false
	add_child(rotulo)
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--versao="):
			versao = arg.trim_prefix("--versao=")
	pasta_resultado = _pasta_do_exe()
	caminho_log = pasta_resultado.path_join("benchmark-log.txt")
	if "--benchmark" in args:
		benchmark_ligado = true
		_apagar_log_antigo()
		_log("Benchmark pedido. Versão %s. Godot %s. Pasta do resultado: %s" % [versao, Engine.get_version_info()["string"], pasta_resultado])
		call_deferred("_iniciar_benchmark")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and benchmark_ligado and fase != 3:
		_log("A janela foi fechada antes do fim. Fase %d, tempo da fase %.1f s, quadros medidos %d." % [fase, tempo_fase, amostras.size()])

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		mostrar = not mostrar
		rotulo.visible = mostrar

func _process(delta: float) -> void:
	var ms := delta * 1000.0
	_guardar(ms)
	if fase == 1:
		tempo_fase += delta
		if tempo_fase >= AQUECIMENTO_S:
			fase = 2
			tempo_fase = 0.0
			amostras.clear()
			_log("Aquecimento terminou. Medindo %.0f s." % DURACAO_S)
	elif fase == 2:
		amostras.append(ms)
		tempo_fase += delta
		if int(tempo_fase) % 10 == 0 and int(tempo_fase - delta) % 10 != 0:
			_log("Medindo: %d s de %.0f s, %d quadros." % [int(tempo_fase), DURACAO_S, amostras.size()])
		if tempo_fase >= DURACAO_S:
			_finalizar()
			return
	if fase == 1 or fase == 2:
		rotulo.visible = true
		if fase == 1:
			rotulo.text = "BENCHMARK: aquecendo, faltam %.0f s\nNÃO FECHE A JANELA até aparecer o aviso de conclusão" % ceilf(AQUECIMENTO_S - tempo_fase)
		else:
			rotulo.text = "BENCHMARK: medindo, faltam %.0f s\nNÃO FECHE A JANELA até aparecer o aviso de conclusão" % ceilf(DURACAO_S - tempo_fase)
	elif mostrar:
		tempo_rotulo += delta
		if tempo_rotulo >= 0.25:
			tempo_rotulo = 0.0
			_atualizar_rotulo()

func _guardar(ms: float) -> void:
	if ultimos.size() < JANELA:
		ultimos.append(ms)
	else:
		ultimos[posicao] = ms
		posicao = (posicao + 1) % JANELA

func _atualizar_rotulo() -> void:
	var r := PerfStats.resumir(ultimos)
	var ultimo := (posicao - 1 + ultimos.size()) % ultimos.size()
	rotulo.text = "FPS %.0f | p50 %.1f ms | p90 %.1f ms | p99 %.1f ms\nFPS que 50/90/99%% dos quadros atingem: %.0f / %.0f / %.0f" % [
		1000.0 / maxf(ultimos[ultimo], 0.001), r["p50_ms"], r["p90_ms"], r["p99_ms"],
		r["fps_p50"], r["fps_p90"], r["fps_p99"]]

# --- benchmark ----------------------------------------------------------

func _iniciar_benchmark() -> void:
	await get_tree().process_frame
	seed(SEMENTE)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_log("Trocando para a cena pesada.")
	var erro := get_tree().change_scene_to_file("res://scenes/bench_pesado.tscn")
	if erro != OK:
		_log("ERRO: não consegui abrir a cena pesada (código %d)." % erro)
		_encerrar(1)
		return
	await get_tree().scene_changed
	await get_tree().process_frame
	var cena := get_tree().current_scene
	jogo = cena.get_node_or_null("Jogo") if cena else null
	if jogo == null or not "bot" in jogo:
		_log("ERRO: a cena pesada não tem o jogo (nó Jogo). Cena atual: %s." % (cena.name if cena else "nenhuma"))
		_encerrar(1)
		return
	jogo.bot = Callable(self, "_entrada_robo")
	fase = 1
	tempo_fase = 0.0
	_log("Robô ligado. Aquecendo %.0f s." % AQUECIMENTO_S)

## Percurso fixo: anda em oito direções em blocos de 2 s, pula, ataca e solta o especial no mesmo ritmo.
func _entrada_robo() -> Dictionary:
	var f := quadro_robo
	quadro_robo += 1
	return {
		"dir": ROTAS[(f / 120) % ROTAS.size()],
		"jump": f % 150 == 75,
		"attack": f % 25 == 0,
		"special": f % 700 == 350,
	}

func _finalizar() -> void:
	fase = 3
	var resultado := PerfStats.resumir(amostras)
	var registro := {
		"data": Time.get_date_string_from_system(),
		"versao": versao,
		"godot": Engine.get_version_info()["string"],
		"maquina": _maquina(),
		"cena": CENA,
		"semente": SEMENTE,
		"aquecimento_s": AQUECIMENTO_S,
		"duracao_s": DURACAO_S,
		"vsync": "desligado",
		"resultado": resultado,
	}
	var linha := JSON.stringify(registro)
	_log("Medição terminou: %d quadros." % resultado["quadros"])
	_log("BENCHMARK_RESULTADO " + linha)
	_log("p50 %.2f ms (%.0f FPS) | p90 %.2f ms (%.0f FPS) | p99 %.2f ms (%.0f FPS)" % [
		resultado["p50_ms"], resultado["fps_p50"], resultado["p90_ms"], resultado["fps_p90"], resultado["p99_ms"], resultado["fps_p99"]])
	var destino := _gravar_resultado(linha)
	_log("Resultado salvo em: " + destino)
	_encerrar(0)

func _encerrar(codigo: int) -> void:
	_log("Encerrando com código %d." % codigo)
	get_tree().quit(codigo)

func _maquina() -> Dictionary:
	var janela := DisplayServer.window_get_size()
	return {
		"sistema": OS.get_name(),
		"processador": OS.get_processor_name(),
		"nucleos": OS.get_processor_count(),
		"placa": RenderingServer.get_video_adapter_name(),
		"renderizador": ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		"janela": "%dx%d" % [janela.x, janela.y],
	}

## Grava na pasta do .exe. Se não der, grava em user:// (caminho do Godot) e avisa no log.
func _gravar_resultado(linha: String) -> String:
	var principal := pasta_resultado.path_join("resultado-benchmark.jsonl")
	var ok := _anexar(principal, linha + "\n")
	var reserva := ProjectSettings.globalize_path("user://benchmarks/historico.jsonl")
	DirAccess.make_dir_recursive_absolute("user://benchmarks")
	_anexar(reserva, linha + "\n")
	if ok:
		return principal
	_log("AVISO: não consegui gravar na pasta do jogo. Cópia em: " + reserva)
	return reserva

func _anexar(caminho: String, texto: String) -> bool:
	var atual := FileAccess.get_file_as_string(caminho) if FileAccess.file_exists(caminho) else ""
	if atual != "" and not atual.ends_with("\n"):
		atual += "\n"
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		return false
	arquivo.store_string(atual + texto)
	arquivo.close()
	return true

func _pasta_do_exe() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("user://benchmarks")
	return OS.get_executable_path().get_base_dir()

func _apagar_log_antigo() -> void:
	if FileAccess.file_exists(caminho_log):
		DirAccess.remove_absolute(caminho_log)

## Cada linha vai ao log já com a hora, para saber onde parou.
func _log(msg: String) -> void:
	var linha := "%s  %s" % [Time.get_time_string_from_system(), msg]
	print(linha)
	var atual := FileAccess.get_file_as_string(caminho_log) if FileAccess.file_exists(caminho_log) else ""
	var arquivo := FileAccess.open(caminho_log, FileAccess.WRITE)
	if arquivo:
		arquivo.store_string(atual + linha + "\n")
		arquivo.close()
