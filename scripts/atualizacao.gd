extends RefCounted
## Um único canal público. A resposta nunca escolhe o domínio nem o endereço aberto.
const CANAL:=preload("res://scripts/canal_versao.gd")
const PREF:="user://atualizacao.json"
const SESSAO:=&"aviso_de_versao"
const INTERVALO:=21600
const LIMITE:=131072
var local:=str(ProjectSettings.get_setting("application/config/version",""))
var plataforma:=OS.get_name()
var estado:="inicial"
var tag:=""
var adiada:=""
var ultima:=0
var tempo:=0.
var origem:=""
var foco:=1
var iniciou:=false
var pendente:=false
var em_teste:=false
var _tree:SceneTree
var _request:HTTPRequest
var _pausa:=0.
var _acesso:Callable
var _somente_manual:=false
var _desenhado:=""

# Metadados sem identificadores, progresso, nomes ou chave de autenticação.
static func _json(s:String)->Variant:
	var parser:=JSON.new()
	return parser.data if parser.parse(s)==OK else null

func _ler()->void:
	if not Save.on or not FileAccess.file_exists(PREF):return
	var f:=FileAccess.open(PREF,FileAccess.READ)
	if not f or f.get_length()>512:return
	var data=_json(f.get_as_text())
	if typeof(data)!=TYPE_DICTIONARY:return
	adiada=str(data.get("adiada",""))
	var stamp:=str(data.get("hora",0))
	if stamp.is_valid_int():ultima=stamp.to_int()

func _gravar()->void:
	if not Save.on:return
	var f:=FileAccess.open(PREF,FileAccess.WRITE)
	if f:f.store_string(JSON.stringify({"adiada":adiada,"hora":str(ultima)}))

func _sessao()->void:
	if _tree and is_instance_valid(_tree):
		_tree.set_meta(SESSAO,{"tag":tag,"estado":estado,"pausa":_pausa})

func tick(t,dt:float)->void:
	if t.g.mode!=0 or t.g.get_tree().paused:return
	if not iniciou:
		iniciou=true
		_tree=t.g.get_tree()
		_ler()
		if _tree.has_meta(SESSAO):
			var cache:Dictionary=_tree.get_meta(SESSAO)
			estado=cache.estado if cache.estado!="busca" else "rede"
			tag=cache.tag
			_pausa=cache.pausa
		elif not em_teste and Save.on and not OS.has_feature("editor") and DisplayServer.get_name()!="headless":
			var age:=int(Time.get_unix_time_from_system())-ultima
			if age<0 or age>=INTERVALO:_consultar(t)
	if t.screen!="" or t.ask!="" or t.party_t>0. or t.g.cinema.visible or t.h.curtain>0.05:
		tempo=0.
		return
	if not pendente:return
	tempo+=dt
	if tempo>=0.65 and estado=="nova" and CANAL.codigo(tag)>CANAL.codigo(adiada):
		_mostrar(t)

func _consultar(t)->void:
	if estado=="busca" or Time.get_ticks_msec()<_pausa:return
	if plataforma not in ["Android","Windows"] or CANAL.numero(local)==0:
		estado="indisponivel"
		return
	if em_teste or not Save.on or OS.has_feature("editor") or DisplayServer.get_name()=="headless":
		estado="rede"
		return
	estado="busca"
	_somente_manual=t.screen=="versao"
	tag=""
	ultima=int(Time.get_unix_time_from_system())
	_pausa=Time.get_ticks_msec()+60000.
	_gravar()
	_sessao()
	_request=HTTPRequest.new()
	_request.timeout=5.
	_request.max_redirects=0
	_request.body_size_limit=LIMITE
	_request.accept_gzip=false
	t.h.add_child(_request)
	_request.request_completed.connect(_resposta,CONNECT_ONE_SHOT)
	var err:=_request.request(CANAL.FEED,PackedStringArray(["Accept: application/vnd.github+json","User-Agent: MariaFlorAdventures"]))
	if err!=OK:_resposta(HTTPRequest.RESULT_CANT_CONNECT,0,PackedStringArray(),PackedByteArray())

func _resposta(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray)->void:
	if is_instance_valid(_request):
		_request.queue_free()
		_request=null
	tag=""
	if result!=HTTPRequest.RESULT_SUCCESS:estado="rede"
	elif code==404:estado="sem"
	elif code in [403,429]:estado="limite"
	elif code!=200 or body.size()>LIMITE:estado="rede"
	else:
		var resposta:=CANAL.validar(_json(body.get_string_from_utf8()),plataforma,local)
		estado=resposta.estado
		tag=resposta.tag
	pendente=estado=="nova" and not _somente_manual and CANAL.codigo(tag)>CANAL.codigo(adiada) and origem==""
	_somente_manual=false
	_desenhado=""
	_sessao()

func _mostrar(t)->void:
	origem=t.screen
	_desenhado=""
	if estado=="busca":_somente_manual=true
	t.screen="versao"
	foco=1
	t.clicking=false
	pendente=false
	tempo=0.
	t._beep()

func manual(t)->void:
	if t.screen!="ajuda":return
	_mostrar(t)
	if estado!="nova":_consultar(t)

func _fechar(t)->void:
	t.screen=origem
	origem=""
	pendente=false
	t.clicking=false
	t._beep()

func acao(t,ok:bool,voltar:bool,dir:Vector2i)->void:
	if _desenhado!=estado:
		if voltar:_fechar(t)
		return
	var nova:=estado=="nova"
	if not voltar and dir!=Vector2i.ZERO and nova:
		foco=1-foco
		t._beep()
		return
	if not ok and not voltar:return
	if nova:
		if not voltar and foco==0:
			var url:=CANAL.pagina(tag)
			if url=="" or CANAL.codigo(tag)<=CANAL.numero(local):
				estado="invalida"
				return
			var erro:int=ERR_UNAVAILABLE
			if em_teste:
				if _acesso.is_valid():erro=int(_acesso.call(url))
			else:erro=OS.shell_open(url)
			if erro!=OK:
				estado="navegador"
				_pausa=0.
				_sessao()
				return
		adiada=tag
		_gravar()
	_fechar(t)

func toque(t,n:int)->void:
	if t.screen!="versao" or _desenhado!=estado:return
	if n==0 and estado!="nova":return
	foco=n
	acao(t,true,false,Vector2i.ZERO)

func desenhar(t)->void:
	_desenhado=estado
	var h:Hud=t.h
	h._dim(.69)
	t.hot.clear()
	var r:=Rect2(57,44,366,182)
	Moldura.frame(h,r,h.clock)
	var nova:=estado=="nova"
	Moldura.sign(h,"estrela",Vector2(87,70))
	Moldura.sign(h,"estrela",Vector2(393,70))
	t._mid(r,16,"Nova versão!" if nova else "Atualizações",Hud.GOLD,2)
	t._mid(r,49,"Instalada  "+local+("     Nova  0.%d.0"%CANAL.codigo(tag) if nova else ""),Hud.TEAL)
	if nova:
		t._mid(r,73,"A página oficial do jogo no GitHub",Hud.CREAM)
		t._mid(r,89,"vai abrir no navegador.",Hud.CREAM)
		t._mid(r,108,"Baixe e instale com um adulto.",t.SOFT)
	else:
		var mensagem:String={"inicial":"Use a versão instalada para jogar.","busca":"Consultando o GitHub...","sem":"Ainda não há lançamento disponível.","limite":"Consulta ocupada. Tente mais tarde.","rede":"Sem conexão. Você pode jogar offline.","invalida":"Não foi possível confirmar a versão.","indisponivel":"Sem pacote para este aparelho.","atual":"Você já tem a versão mais recente.","navegador":"Não foi possível abrir o navegador."}.get(estado,"Consulta indisponível.")
		t._mid(r,82,mensagem,Hud.CREAM)
	if em_teste:t._mid(r,122,"SIMULAÇÃO LOCAL",Hud.CORAL)
	for i in ([0,1] if nova else [1]):
		var b:=Rect2(78+i*166 if nova else 162,181,156,31)
		var ativo:bool=i==foco or not nova
		Moldura.panel(h,b,Color("245462") if i==0 else Color("4c3766"),Hud.GOLD if ativo else t.SOFT)
		var label:="Atualizar" if i==0 else ("Agora não" if nova else "Voltar")
		t._mid(Rect2(b.position+Vector2(24 if ativo and not h.touch_hints() else 0,0),b.size),10,label,Hud.CREAM)
		if ativo:
			Moldura.twinkle(h,b.position+Vector2(12,15),Hud.GOLD,3)
			if not h.touch_hints():Moldura.key(h,b.position+Vector2(16,7),t._ok_name(),t.g.using_pad)
		t.hot.append([b,"resposta_versao",i])
