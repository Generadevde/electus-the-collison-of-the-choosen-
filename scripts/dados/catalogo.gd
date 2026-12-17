class_name Catalogo
extends RefCounted
## Catálogo de dados lido de JSON. Só leitura durante a partida.
## Vida atual, recarga e alvo vivem em EstadoCombate, nunca aqui.

const VERSAO := 13
const CAMINHO_PADRAO := "res://data/catalogo.json"
const CAMINHO_ESQUEMA := "res://data/catalogo.schema.json"
const GRUPOS := ["weapons", "actors", "items", "modules", "loot_tables", "zones", "difficulties", "bot_profiles", "maps", "spells", "weapon_classes", "match_modes", "themes", "vfx", "weathers"]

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


## Este catálogo mais as armas forjadas de uma partida. As peças já nascem válidas, então não passa pelo esquema de novo.
func com_forjadas(semente: int) -> Catalogo:
	var c := Catalogo.new()
	c.dados = dados.duplicate()
	for g in ["weapons", "loot_tables", "themes"]:
		c.dados[g] = dados[g].filter(func(x): return not x.id.begins_with("weapon.forja_s")).duplicate(true)
	Forja.semear(c.dados, semente)
	c._por_id = _por_id.duplicate()
	for g in ["weapons", "loot_tables", "themes"]:
		for x in c.dados[g]:
			c._por_id[x.id] = x
	return c


## Acrescenta uma arma forjada a este catálogo em memória e ao tema dela.
func por_peca(it: Dictionary) -> void:
	var a := Forja.arma(it, dados)
	if not _por_id.has(a.id):
		dados.weapons.append(a)
	else:
		dados.weapons[dados.weapons.find_custom(func(w): return w.id == a.id)] = a
	_por_id[a.id] = a
	for t in dados.themes:
		if (t.id == "theme." + it.theme or t.include.has("theme." + it.theme)) and not t.weapons.has(a.id):
			t.weapons.append(a.id)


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
	if int(versao) < VERSAO:
		d = Migrador.migrar(d)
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
	_ref("combat", d["combat"]["unarmed_weapon"])
	for w in d["weapons"]:
		if w["kind"] == "projectile" and not w.has("projectile"):
			erros.append("%s.projectile: arma de projétil sem o bloco projectile" % w["id"])
	for c in d["weapon_classes"]:
		_ref(c["id"], c["base"])
	for w in d["weapons"]:
		if w.has("class"):
			_ref(w["id"], w["class"])
			if _por_id.has(w["class"]):
				erros.append_array(EdicaoArma.problemas(w, _por_id[w["class"]]))
	for x in d["spells"] + d["weapons"]:
		var bases := {}
		for r in x.get("vfx", []):
			_ref(x["id"], r)
			if bases.has(item(r).get("base")):
				erros.append("%s: dois efeitos visuais da mesma base" % x["id"])
			bases[item(r).get("base")] = true
	for g in ["elements", "forms", "touches"]:
		for x in d["magic"][g]:
			if _por_id.has(x["id"]):
				erros.append("id: %s duplicado em magic" % x["id"])
			_por_id[x["id"]] = x
	for s in d["spells"]:
		if s.has("recipe"):
			var ruins := Magia.problemas(s, d["magic"])
			erros.append_array(ruins)
			if ruins.is_empty() and s.get("balance", "equilibrado") == "equilibrado":
				s.merge(Magia.compor(s["recipe"], d["magic"]), true)  # a receita manda: ninguém guarda números próprios
		elif s.has(s["operation"]):
			erros.append_array(EdicaoMagia.problemas(s, d["spell_rules"]))
		if not s.has(s["operation"]):
			erros.append("%s: falta o bloco %s" % [s["id"], s["operation"]])
	for t in d["themes"]:
		for r in t["include"] + t["weapons"] + t["items"] + t["loot"].map(func(x): return x["from"]) + t["loot"].map(func(x): return x["to"]):
			_ref(t["id"], r)
		if t["include"].is_empty() and (t["weapons"].is_empty() or t["characters"].is_empty()):
			erros.append("%s: tema sem armas ou sem personagens" % t["id"])
		for r in t["include"]:
			if not item(r).get("include", []).is_empty():
				erros.append("%s: só pode incluir temas simples" % t["id"])
	for m in d["maps"]:
		if m.has("zone"):
			_ref(m["id"], m["zone"])
		if m.has("theme"):
			_ref(m["id"], m["theme"])
		if m.has("weather"):
			_ref(m["id"], m["weather"]["base"])
	for w in d["weathers"]:
		for r in w.get("cycle", []):
			_ref(w["id"], r)
	for m in d["match_modes"]:
		for r in [m["map"], m["actor"]] + m["weapons"] + ([m["zone"]] if m["zone"] != "" else []):
			_ref(m["id"], r)
		if m["victory"] == "score" and int(m["score_to_win"]) == 0 and m["time_s"] == 0:
			erros.append("%s: vitória por pontos sem limite de pontos nem de tempo" % m["id"])
		if m["victory"] == "last" and m["respawn_s"] > 0 and m["time_s"] == 0:
			erros.append("%s: com retorno e último de pé, precisa de tempo" % m["id"])
		if (m["victory"] == "waves") != m.has("waves"):
			erros.append("%s: vitória por ondas e lista de ondas andam juntas" % m["id"])
		if not m.has("waves") and m["participants"] < 2:
			erros.append("%s: precisa de pelo menos dois participantes" % m["id"])
		for onda in m.get("waves", {}).get("list", []):
			for x in onda:
				_ref(m["id"], x["actor"])
		if m["teams"] > m["participants"]:
			erros.append("%s: mais equipes do que participantes" % m["id"])
	for a in d["actors"]:
		if a.has("profile"):
			_ref(a["id"], a["profile"])
		erros.append_array(EdicaoPersonagem.problemas(a, d["character_rules"]))
		for ref in a["weapons"] + a["spells"]:
			_ref(a["id"], ref)
	for t in d["loot_tables"]:
		for e in t["entries"]:
			_ref(t["id"], e["ref"])
	if d.has("creation"):
		_ref("creation", d["creation"]["target"])
	for m in d["maps"]:
		for x in m["modules"]:
			_ref(m["id"], x["module"])
		for x in m["loot_points"]:
			_ref(m["id"], x["table"])
		if erros.is_empty():
			erros.append_array(validar_mapa(m))
	if not erros.is_empty():
		dados = {}
		_por_id.clear()


func _ref(dono: String, ref: String) -> void:
	if not _por_id.has(ref):
		erros.append("%s: referência ausente %s" % [dono, ref])


## Regras de mapa que o esquema não expressa: bordas, inícios e loot desbloqueados.
func validar_mapa(m: Dictionary) -> PackedStringArray:
	var e := PackedStringArray()
	var meio: float = m["size_m"] / 2.0
	var vistos := {}
	for s in m["spawns"]:
		var chave := "%s,%s" % [s[0], s[1]]
		if vistos.has(chave):
			e.append("%s.spawns: inícios coincidentes" % m["id"])
		vistos[chave] = true
	if m.has("terrain") and m["terrain"]["heights"].size() != int(m["terrain"]["size"]) * int(m["terrain"]["size"]):
		e.append("%s.terrain: número de alturas diferente de size × size" % m["id"])
	var pontos := []
	for s in m["spawns"]:
		pontos.append(["spawns: início", s])
	for p in m["loot_points"]:
		if p.get("y_m", 0.0) == 0.0:  # os de cima de um andar são conferidos pela navegação
			pontos.append(["loot_points: ponto de loot", p["pos_xz"]])
	for par in pontos:
		var s: Array = par[1]
		if max(absf(s[0]), absf(s[1])) > meio - 0.5:
			e.append("%s.%s na borda (%s, %s)" % [m["id"], par[0], s[0], s[1]])
		var bloqueado := false
		for c in m["cover"]:
			if absf(c["center_xz"][0] - s[0]) <= c["size_xyz"][0] / 2.0 + 0.5 \
					and absf(c["center_xz"][1] - s[1]) <= c["size_xyz"][2] / 2.0 + 0.5:
				bloqueado = true
		for k in m["modules"]:
			if ponto_no_modulo(Vector2(s[0], s[1]), k, 0.45):
				bloqueado = true
		if bloqueado:
			e.append("%s.%s bloqueado (%s, %s)" % [m["id"], par[0], s[0], s[1]])
	for c in m["cover"]:
		if max(absf(c["center_xz"][0]), absf(c["center_xz"][1])) > meio:
			e.append("%s.cover: cobertura fora do mapa" % m["id"])
	return e


## O ponto XZ cai dentro de uma caixa do módulo (com folga) na altura de uma pessoa?
func ponto_no_modulo(p: Vector2, k: Dictionary, folga: float) -> bool:
	var esc: float = k.get("scale", 1.0)
	var local := (p - Vector2(k["pos_xz"][0], k["pos_xz"][1]))
	if local.length_squared() > 400.0:
		return false
	var a := deg_to_rad(k["rot_deg"])
	local = Vector2(local.x * cos(a) - local.y * sin(a), local.x * sin(a) + local.y * cos(a))
	for b in item(k["module"]).get("boxes", []):
		var c: Array = b["center_xyz"]
		var t: Array = b["size_xyz"]
		if (c[1] - t[1] / 2.0) * esc + k.get("y_m", 0.0) > 1.8:
			continue
		if absf(local.x - c[0] * esc) <= t[0] * esc / 2.0 + folga and absf(local.y - c[2] * esc) <= t[2] * esc / 2.0 + folga:
			return true
	return false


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


## Só o que o jogador pode usar: fica de fora o que é reservado aos adversários das ondas.
func do_jogador(grupo: String) -> Array:
	return lista(grupo).filter(func(x): return not x.get("reserved", false))
