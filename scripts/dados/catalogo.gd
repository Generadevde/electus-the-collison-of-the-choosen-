class_name Catalogo
extends RefCounted
## Catálogo de dados lido de JSON. Só leitura durante a partida.
## Vida atual, recarga e alvo vivem em EstadoCombate, nunca aqui.

const VERSAO := 1
const CAMINHO_PADRAO := "res://data/catalogo.json"
const CAMINHO_ESQUEMA := "res://data/catalogo.schema.json"
const GRUPOS := ["weapons", "actors", "maps", "spells"]

var dados: Dictionary = {}
var erros: PackedStringArray = []
var _por_id: Dictionary = {}


static func carregar(caminho: String = CAMINHO_PADRAO) -> Catalogo:
	var c := Catalogo.new()
	var texto := FileAccess.get_file_as_string(caminho)
	if texto.is_empty():
		c.erros.append("arquivo: não foi possível ler %s" % caminho)
		return c
	c.de_texto(texto)
	return c


static func de_dicionario(d: Dictionary) -> Catalogo:
	var c := Catalogo.new()
	c._validar_e_indexar(d.duplicate(true))
	return c


func de_texto(texto: String) -> void:
	var json := JSON.new()
	if json.parse(texto) != OK:
		erros.append("JSON: linha %d: %s" % [json.get_error_line(), json.get_error_message()])
		return
	if not json.data is Dictionary:
		erros.append("$: o catálogo deve ser um objeto")
		return
	_validar_e_indexar(json.data)


func valido() -> bool:
	return erros.is_empty()


func _validar_e_indexar(d: Dictionary) -> void:
	var versao = d.get("schema_version", null)
	if not (versao is float or versao is int):
		erros.append("schema_version: ausente")
		return
	if int(versao) > VERSAO:
		erros.append("schema_version: versão %d é mais nova que a suportada (%d)" % [int(versao), VERSAO])
		return
	var esquema = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO_ESQUEMA))
	if not esquema is Dictionary:
		erros.append("esquema: não foi possível ler %s" % CAMINHO_ESQUEMA)
		return
	for e in ValidadorEsquema.validar(d, esquema):
		erros.append(_com_id(d, e))
	if not erros.is_empty():
		return
	dados = d
	for g in GRUPOS:
		for item in d[g]:
			if _por_id.has(item["id"]):
				erros.append("id: %s duplicado em %s" % [item["id"], g])
			_por_id[item["id"]] = item
	for a in d["actors"]:
		for g in ["weapons", "spells"]:
			for ref in a[g]:
				if not (_por_id.has(ref) and ref.begins_with(g.trim_suffix("s") + ".")):
					erros.append("%s.%s: referência ausente %s" % [a["id"], g, ref])
	for m in d["maps"]:
		erros.append_array(_validar_mapa(m))
	if not erros.is_empty():
		dados = {}
		_por_id.clear()


static func _validar_mapa(m: Dictionary) -> PackedStringArray:
	var e := PackedStringArray()
	var meio: float = m["size_m"] / 2.0
	var vistos := {}
	for s in m["spawns"]:
		var chave := "%s,%s" % [s[0], s[1]]
		if vistos.has(chave):
			e.append("%s.spawns: inícios coincidentes" % m["id"])
		vistos[chave] = true
		if max(absf(s[0]), absf(s[1])) > meio - 0.5:
			e.append("%s.spawns: início na borda (%s, %s)" % [m["id"], s[0], s[1]])
		for c in m["cover"]:
			if absf(c["center_xz"][0] - s[0]) <= c["size_xyz"][0] / 2.0 + 0.5 \
					and absf(c["center_xz"][1] - s[1]) <= c["size_xyz"][2] / 2.0 + 0.5:
				e.append("%s.spawns: início bloqueado (%s, %s)" % [m["id"], s[0], s[1]])
	for c in m["cover"]:
		if max(absf(c["center_xz"][0]), absf(c["center_xz"][1])) > meio:
			e.append("%s.cover: cobertura fora do mapa" % m["id"])
	return e


## Acrescenta o ID do item ao erro "$.weapons[1].damage: ..." para o autor achar o registro.
static func _com_id(d: Dictionary, erro: String) -> String:
	var re := RegEx.create_from_string("^\\$\\.(\\w+)\\[(\\d+)\\]")
	var m := re.search(erro)
	if m and d.get(m.get_string(1)) is Array:
		var lista: Array = d[m.get_string(1)]
		var i := int(m.get_string(2))
		if i < lista.size() and lista[i] is Dictionary and lista[i].has("id"):
			return "%s (id %s)" % [erro.trim_prefix("$."), lista[i]["id"]]
	return erro.trim_prefix("$.")


func item(id: String) -> Dictionary:
	return _por_id.get(id, {})


func arma(id: String) -> Dictionary:
	return item(id)


func ator(id: String) -> Dictionary:
	return item(id)


func mapa(id: String) -> Dictionary:
	return item(id)


func lista(grupo: String) -> Array:
	return dados.get(grupo, [])
