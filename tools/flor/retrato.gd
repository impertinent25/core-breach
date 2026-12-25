extends SceneTree
## Recorta somente o novo retrato de unicórnio na mesma posição da vitrine.
## Uso -- CAMINHO_DO_QUADRO CAMINHO_DE_SAIDA (arquivo novo).
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var atlas := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/vitrine.png"))
	var original := Image.load_from_file(args[0])
	if atlas==null or original==null or FileAccess.file_exists(args[1]):
		quit(2)
		return
	atlas.convert(Image.FORMAT_RGBA8)
	original.convert(Image.FORMAT_RGBA8)
	var idx := Loja.row("unicornio")
	assert(idx==11)
	# Deixa um pixel de respiro sobre a espiral. O corte antigo começava em y=32.
	var cell := original.get_region(Rect2i(0,0,176,124))
	var y := cell.get_used_rect().position.y-1
	var dest := Vector2i((idx%8)*46,floori(idx/8.0)*53)
	atlas.blit_rect(cell,Rect2i(49,y,46,53),dest)
	print("UNICORNIO_RETRATO ",dest," ",y)
	quit(atlas.save_png(args[1]))
