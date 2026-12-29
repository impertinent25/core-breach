extends Node
## Mantém um grupo pequeno de visitantes disponível enquanto sua área está ativa.
## Uma requisição por vez. A simulação não espera o carregador terminar.
const BRIDGE := ["rodaranha","caramelo","suspiro","pirulito"]
var mirrors:=[]
var pending:=""
var wanted:=[]
var loaded:={}
var jobs:Array[String]=[]
var game

# As duas folhas grandes da Isis eram lidas em série, depois do cenário.
# Só enfileiramos as imagens que serão usadas neste perfil. Em recargas a
# ponte de cena já mantém as texturas quentes e nada é enfileirado.
var abertura:=PackedStringArray()
## Os golpes só entram em cena no primeiro soco: até lá, quem segura a folha é este nó.
var golpes:Texture2D

func _preparar_isis()->void:
	var corpo:=Sheets.DIR+"isis.png"
	if not Sheets.dressed.is_empty():
		var roupa:=Sheets.dress_path("isis",Sheets.dressed)
		if ResourceLoader.exists(roupa):corpo=roupa
	for caminho:String in [corpo,Sheets.DIR+"isis_pecas.png",Player.Chutes.golpes_png()]:
		if caminho.is_empty():continue
		if ResourceLoader.has_cached(caminho):continue
		if ResourceLoader.load_threaded_request(caminho,"Texture2D")==OK:
			abertura.append(caminho)

func receber_isis()->Array[Texture2D]:
	var folhas:Array[Texture2D]=[]
	for caminho:String in abertura:
		var tex:=ResourceLoader.load_threaded_get(caminho) as Texture2D
		if tex!=null:folhas.append(tex)
		if caminho==Player.Chutes.golpes_png():golpes=tex
	abertura.clear()
	return folhas

func _ready()->void:
	_preparar_isis()
	game=get_parent()

func _select(keys:Array)->void:
	if wanted==keys:return
	wanted=keys
	for key in loaded.keys():
		if not wanted.has(key):loaded.erase(key)
	jobs.clear()
	for key:String in keys:
		if key!=pending and not loaded.has(key):jobs.append(key)

func _physics_process(_dt:float)->void:
	if game.bosque.active:
		_select(BRIDGE if game.bosque.chapter==0 else [])
	else:
		if game.cam_x>=11200. and game.cam_x<14300.:
			if mirrors.is_empty():
				for item:Dictionary in game.espelho.ornaments:
					if item.kind!="" and not Sheets.OPENING.has(item.kind) and not mirrors.has(item.kind):
						mirrors.append(item.kind)
				for sheet in ["pipoca","suspiro","reflexo"]:
					if not mirrors.has(sheet):mirrors.append(sheet)
			_select(mirrors)
		else:_select([])
	if not pending.is_empty():
		var path:=Sheets.DIR+pending+".png"
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
		var tex:=ResourceLoader.load_threaded_get(path)
		if tex!=null and pending in wanted:loaded[pending]=tex
		pending=""
	if jobs.is_empty():return
	var key:String=jobs.pop_front()
	Sheets.meta(key)
	if ResourceLoader.load_threaded_request(Sheets.DIR+key+".png","Texture2D")==OK:
		pending=key

## Ao recriar a cena (retorno ao menu e passagem entre mundos), as texturas
## imutáveis da tela seguinte ainda existem aqui. O sinal único mantém as
## referências até a próxima cena terminar seu _ready(). Não retém nós, o progresso ou o inventário.
static func _soltar(texturas:Array[Texture2D])->void:
	texturas.clear()

func _ponte_de_cena()->void:
	if not is_instance_valid(game) or game.is_queued_for_deletion():return
	if get_tree().current_scene!=game:return
	var paths:=PackedStringArray(["res://assets/combo_v077/golpes.png"])
	for folder:String in ["res://assets/stage/","res://assets/carga_v009/"]:
		for filename:String in ResourceLoader.list_directory(folder):
			if filename.ends_with(".png"):paths.append(folder+filename)
	for file:String in ["isis","isis_pecas","flor_pecas","costas","portraits","ui_vai","frutas","brinquedos"]:
		paths.append(Sheets.DIR+file+".png")
	if not Sheets.dressed.is_empty():
		paths.append(Sheets.dress_path("isis",Sheets.dressed))
	if not Player.Chutes.golpes_png().is_empty():paths.append(Player.Chutes.golpes_png())
	var texturas:Array[Texture2D]=[]
	for path:String in paths:
		var tex:=ResourceLoader.get_cached_ref(path) as Texture2D
		if tex!=null:texturas.append(tex)
	if not texturas.is_empty():
		get_tree().scene_changed.connect(_soltar.bind(texturas),CONNECT_ONE_SHOT)

func _exit_tree()->void:
	if not abertura.is_empty():receber_isis()
	_ponte_de_cena()
	if not pending.is_empty():
		ResourceLoader.load_threaded_get(Sheets.DIR+pending+".png")
		pending=""
	loaded.clear()
	game=null
