extends SceneTree
## Após o lote de tools/lapis_v041.py, integrar somente as poses exclusivas.
## godot --headless -s tools/encaixar_lapis.gd -- PASTA_DO_LOTE
const PIECE := Rect2i(0, 13 * 124, 8 * 176, 124)
const DIR := "res://assets/sprites/"

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or not DirAccess.dir_exists_absolute(args[0]):
		quit(1)
		return
	var folder := args[0]
	var targets := {"rosa":"isis.png", "pecas":"isis_pecas.png"}
	for file in DirAccess.get_files_at(DIR+"roupas"):
		if file.begins_with("isis_") and file.ends_with(".png"):
			targets[file.trim_prefix("isis_").get_basename()]="roupas/"+file
	for look in targets:
		if not FileAccess.file_exists(folder.path_join(look+".png")):
			push_error("Faltou "+look)
			quit(1)
			return
	for look in targets:
		var path := ProjectSettings.globalize_path(DIR+targets[look])
		var strip := Image.load_from_file(folder.path_join(look+".png"))
		var frame := Image.load_from_file(path)
		if strip==null or frame==null or frame.get_size()!=Vector2i(2816,6324) or strip.get_size()!=PIECE.size:
			push_error("Tamanho inesperado em "+look)
			quit(1)
			return
		strip.convert(frame.get_format())
		frame.blit_rect(strip,Rect2i(Vector2i.ZERO,PIECE.size),PIECE.position)
		if frame.save_png(path)!=OK or Image.load_from_file(path).get_data()!=frame.get_data():
			push_error("Falha ao gravar "+path)
			quit(1)
			return
		print("OK ",look)
	print("LAPIS ",targets.size()," folhas")
	quit(0)
