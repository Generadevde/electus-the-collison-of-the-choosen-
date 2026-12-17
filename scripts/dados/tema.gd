class_name Tema
extends RefCounted
## Tema resolvido: o que pode aparecer numa partida. Só filtra e troca referências; nenhuma regra de combate.

var id := ""
var pele := "medieval"
var armas: Array = []
var personagens: Array = []
var paleta: Dictionary = {}
var _cat: Catalogo
var _partes: Array = []      ## temas simples que compõem este


static func criar(cat: Catalogo, tema_id: String) -> Tema:
	var t := Tema.new()
	t._cat = cat
	var reg := cat.item(tema_id)
	if reg.is_empty():
		reg = cat.lista("themes")[0]
	t.id = reg.id
	t.pele = reg.skin
	t.paleta = reg.palette
	t._partes = [reg] if reg.include.is_empty() else reg.include.map(func(i): return cat.item(i))
	for p in t._partes:
		for a in p.weapons:
			if not t.armas.has(a):
				t.armas.append(a)
		t.personagens.append_array(p.characters)
	return t


## Tema pedido, o do mapa ou o primeiro do catálogo.
static func da_partida(cat: Catalogo, config: Dictionary) -> Tema:
	var pedido: String = config.get("tema", "")
	return criar(cat, pedido if pedido != "" else cat.mapa(config.mapa).get("theme", ""))


## Tabela de loot equivalente neste tema; no misto, a soma das tabelas.
func tabela(loot_id: String) -> Dictionary:
	var entradas := []
	for p in _partes:
		var alvo := loot_id
		for l in p.loot:
			if l["from"] == loot_id:
				alvo = l["to"]
		entradas.append_array(_cat.item(alvo).entries)
	return {"id": loot_id, "entries": entradas}


## Arma inicial do modo: se não é deste tema, entra a primeira do mesmo tipo. Arma criada passa sempre.
func arma(arma_id: String) -> String:
	if armas.has(arma_id) or not _de_algum_tema(arma_id):
		return arma_id
	var tipo: String = _cat.arma(arma_id).kind
	var classe := _classe(arma_id)
	for a in armas:
		if classe != "" and _classe(a) == classe:
			return a
	for a in armas:
		if _cat.arma(a).kind == tipo:
			return a
	return armas[0]


func _de_algum_tema(arma_id: String) -> bool:
	return _cat.lista("themes").any(func(t): return t.weapons.has(arma_id))


func _classe(arma_id: String) -> String:
	var m: String = _cat.arma(arma_id).model
	for c in _cat.lista("weapon_classes"):
		if c.models.has(m):
			return c.id
	return ""
