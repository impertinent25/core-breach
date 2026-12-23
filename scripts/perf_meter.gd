extends CanvasLayer
## Medidor de FPS (F3) e benchmark repetível (--benchmark, cena pesada-v1). Autoload "Perf".
## Não altera o jogo: o benchmark só troca o robô de entrada (game.bot) da cena atual.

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

var fase := 0 # 0 parado, 1 aquecendo, 2 medindo
var tempo_fase := 0.0
var quadro_robo := 0
var amostras := PackedFloat32Array()
var jogo: Node
var versao := "dev"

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
	if "--benchmark" in args:
		call_deferred("_iniciar_benchmark")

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
	elif fase == 2:
		amostras.append(ms)
		tempo_fase += delta
		if tempo_fase >= DURACAO_S:
			_finalizar()
			return
	if mostrar:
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
	rotulo.text = "FPS %.0f | p50 %.1f ms | p90 %.1f ms | p99 %.1f ms\nFPS que 50/90/99%% dos quadros atingem: %.0f / %.0f / %.0f" % [
		1000.0 / maxf(ultimos[posicao_ultimo()], 0.001), r["p50_ms"], r["p90_ms"], r["p99_ms"],
		r["fps_p50"], r["fps_p90"], r["fps_p99"]]

func posicao_ultimo() -> int:
	return (posicao - 1 + ultimos.size()) % ultimos.size()

# --- benchmark ----------------------------------------------------------

func _iniciar_benchmark() -> void:
	await get_tree().process_frame
	seed(SEMENTE)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	get_tree().change_scene_to_file("res://scenes/bench_pesado.tscn")
	await get_tree().scene_changed
	await get_tree().process_frame
	jogo = get_tree().current_scene.get_node("Jogo")
	jogo.bot = Callable(self, "_entrada_robo")
	fase = 1
	tempo_fase = 0.0
	print("Benchmark: aquecendo %.0f s, depois medindo %.0f s." % [AQUECIMENTO_S, DURACAO_S])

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
	fase = 0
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
	var caminho := _salvar(registro)
	print("BENCHMARK_RESULTADO " + JSON.stringify(registro))
	print("Quadros: %d | p50 %.2f ms (%.0f FPS) | p90 %.2f ms (%.0f FPS) | p99 %.2f ms (%.0f FPS)" % [
		resultado["quadros"], resultado["p50_ms"], resultado["fps_p50"], resultado["p90_ms"], resultado["fps_p90"], resultado["p99_ms"], resultado["fps_p99"]])
	print("Histórico salvo em: " + caminho)
	get_tree().quit(0)

func _maquina() -> Dictionary:
	return {
		"sistema": OS.get_name(),
		"processador": OS.get_processor_name(),
		"nucleos": OS.get_processor_count(),
		"placa": RenderingServer.get_video_adapter_name(),
		"renderizador": ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		"janela": "%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
	}

func _salvar(registro: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute("user://benchmarks")
	var caminho := "user://benchmarks/historico.jsonl"
	var texto := ""
	if FileAccess.file_exists(caminho):
		texto = FileAccess.get_file_as_string(caminho)
	if texto != "" and not texto.ends_with("\n"):
		texto += "\n"
	texto += JSON.stringify(registro) + "\n"
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	arquivo.store_string(texto)
	arquivo.close()
	return ProjectSettings.globalize_path(caminho)
