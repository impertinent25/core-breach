extends RefCounted
## Canal público único. Não são aceitos links fornecidos por terceiros, redirecionamentos
## da consulta, versões de teste nem dados de pacotes para outro aparelho.
const REPOSITORIO:="impertinent25/core-breach"
const FEED:="https://api.github.com/repos/"+REPOSITORIO+"/releases/latest"
const RAIZ:="https://github.com/"+REPOSITORIO+"/releases/"

static func numero(versao:String)->int:
	if versao.length()>10:return 0
	var partes:=versao.split(".")
	if partes.size()!=3 or partes[0]!="0" or partes[2]!="0":return 0
	var n:=partes[1].to_int()
	return n if n>0 and n<=999999 and str(n)==partes[1] else 0

static func codigo(tag:String)->int:
	if not tag.begins_with("v") or tag.length()>11:return 0
	var sufixo:=tag.substr(1)
	if sufixo.contains("."):return numero(sufixo)
	var n:=sufixo.to_int()
	return n if n>0 and n<=999999 and sufixo=="%03d"%n else 0

static func pagina(tag:String)->String:
	return RAIZ+"tag/"+tag if codigo(tag)>0 else ""

static func pacote(n:int,alvo:String)->String:
	match alvo:
		"Windows":return "MariaFlor-v%03d-Windows-x64.zip"%n
		"Android":return "MariaFlorAdventures_v%03d_Android.apk"%n
	return ""

static func validar(data:Variant,alvo:String,instalada:String)->Dictionary:
	var ruim:={"estado":"invalida","tag":""}
	var sem:={"estado":"indisponivel","tag":""}
	if typeof(data)!=TYPE_DICTIONARY or numero(instalada)<=0:return ruim
	for flag in ["draft","prerelease"]:
		if typeof(data.get(flag))!=TYPE_BOOL or data[flag]:return ruim
	if typeof(data.get("tag_name"))!=TYPE_STRING or typeof(data.get("html_url"))!=TYPE_STRING:return ruim
	var tag:String=data.tag_name
	var n:=codigo(tag)
	if n==0 or data.html_url!=pagina(tag):return ruim
	if typeof(data.get("assets"))!=TYPE_ARRAY or data.assets.size()>24:return ruim
	if n<=numero(instalada):return {"estado":"atual","tag":""}
	var arquivo:=pacote(n,alvo)
	if arquivo.is_empty():return sem
	var achou:=false
	for item in data.assets:
		if typeof(item)!=TYPE_DICTIONARY or typeof(item.get("name"))!=TYPE_STRING:return ruim
		if item.name!=arquivo:continue
		if achou or typeof(item.get("state"))!=TYPE_STRING or item.state!="uploaded":return ruim
		if typeof(item.get("size")) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(item.size)) or float(item.size)<1. or float(item.size)!=floorf(float(item.size)):return ruim
		if typeof(item.get("browser_download_url"))!=TYPE_STRING or item.browser_download_url!=RAIZ+"download/"+tag+"/"+arquivo:return ruim
		achou=true
	return {"estado":"nova","tag":tag} if achou else sem
