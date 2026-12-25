class_name Save
extends RefCounted
## Jogo salvo: três espaços, cada um num arquivo próprio em user://. Guarda moedas, armas, roupas, lugares e a partida.

const SLOTS := 3
const VERSION := 1

## Os testes desligam para nunca tocar no jogo salvo de verdade.
static var on: bool = true
static var slot: int = 0
static var data: Dictionary = blank()
static var dirty: bool = false

static func blank() -> Dictionary:
	return {"v": VERSION, "wallet": 0, "earned": 0, "weapons": ["martelo"], "weapon": "martelo", "outfits": [""], "outfit": "",
		"places": 1, "run": {}, "clears": 0, "best": 0, "time": 0.0}

## Começo do nome dos arquivos; o teste usa outro.
static var base: String = "user://jogo"

static func _path(i: int) -> String:
	return "%s%d.json" % [base, i + 1]

static func _parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary or not json.data.has("v"):
		return {}
	return _clean(json.data)

## Só aceita o que o jogo conhece: arquivo antigo, mexido à mão ou de versão mais nova não derruba nada.
static func _clean(d: Dictionary) -> Dictionary:
	var out := blank()
	for k in ["wallet", "earned", "clears", "best"]:
		out[k] = maxi(int(_num(d.get(k))), 0)
	out["time"] = maxf(_num(d.get("time")), 0.0)
	out["places"] = clampi(int(_num(d.get("places"))), 1, Caminho.LIST.size())
	for k in ["weapons", "outfits"]:
		var known: Array = Armas.ORDER if k == "weapons" else Loja.ids()
		if d.get(k) is Array:
			for id in d[k]:
				if id in known and not id in out[k]:
					out[k].append(id)
	if d.get("weapon") in out["weapons"]:
		out["weapon"] = d["weapon"]
	if d.get("outfit") in out["outfits"]:
		out["outfit"] = d["outfit"]
	if d.get("run") is Dictionary and d["run"].has("at"):
		var run: Dictionary = d["run"]
		var r := {}
		for k in ["score", "lives", "hp", "meter", "coins", "stars", "continues", "best_hits", "rescued"]:
			r[k] = maxi(int(_num(run.get(k))), 0)
		r["time"] = maxf(_num(run.get("time")), 0.0)
		r["at"] = clampi(int(_num(run["at"])), 0, out["places"] - 1)
		r["lives"] = maxi(r["lives"], 1)
		r["bag"] = []
		if run.get("bag") is Array:
			for b in run["bag"]:
				if b is Dictionary and Player.TOYS.has(b.get("kind")) and _num(b.get("uses")) > 0 and r["bag"].size() < Player.BAG_MAX:
					r["bag"].append({"kind": b["kind"], "uses": int(b["uses"])})
		out["run"] = r
	return out

static func _num(v: Variant) -> float:
	return float(v) if (v is float or v is int) and is_finite(float(v)) else 0.0

## Se o arquivo principal estragou (queda de luz no meio da gravação), vale a cópia de antes.
static func peek(i: int) -> Dictionary:
	if not on:
		return data if i == slot else {}
	var d := _parse(_path(i))
	return d if not d.is_empty() else _parse(_path(i) + ".bak")

static func use(i: int) -> void:
	slot = clampi(i, 0, SLOTS - 1)
	var d := peek(slot)
	data = d if not d.is_empty() else blank()
	dirty = false

## Grava num arquivo novo e só então troca pelo antigo, que vira a cópia de segurança.
static func store() -> void:
	dirty = false
	if not on:
		return
	var path := _path(slot)
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("não consegui salvar o jogo: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(data))
	f.close()
	if not _parse(path).is_empty():
		DirAccess.rename_absolute(path, path + ".bak")
	DirAccess.rename_absolute(path + ".tmp", path)

static func erase(i: int) -> void:
	if on:
		for end in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(_path(i) + end):
				DirAccess.remove_absolute(_path(i) + end)
	if i == slot:
		data = blank()
		dirty = false

static func earn(n: int) -> void:
	data["wallet"] += n
	data["earned"] += n
	dirty = true

## Compra: devolve false quando faltam moedas ou já é dela.
static func buy(kind: String, id: String, price: int) -> bool:
	if id in data[kind] or data["wallet"] < price:
		return false
	data["wallet"] -= price
	data[kind].append(id)
	store()
	return true

static func fresh() -> bool:
	return data["earned"] == 0 and data["places"] == 1 and data["run"].is_empty()
