class_name Criacoes
extends RefCounted
## Criações do jogador: cada uma é um catálogo completo em user://creations/<id>.json, com o bloco `creation`.
## Grava num temporário, relê, valida, guarda o anterior em .bak e só então substitui.

const PASTA_PADRAO := "user://creations"
static var pasta := PASTA_PADRAO
static var _cache := {}      ## caminho -> [modificado, tamanho, Catalogo]


static func caminho(id: String) -> String:
	return "%s/%s.json" % [pasta, id]


static func id_ok(id: String) -> bool:
	return RegEx.create_from_string("^[a-z0-9_]{1,64}$").search(id) != null


static func novo_id(tipo: String) -> String:
	return "%s_%d_%04d" % [tipo, int(Time.get_unix_time_from_system()), randi() % 10000]


## Devolve a lista de erros; vazia quando salvou.
static func salvar(dados: Dictionary) -> PackedStringArray:
	var c: Dictionary = dados.get("creation", {})
	var id := String(c.get("id", ""))
	if not id_ok(id):
		return ["creation.id: identificador inválido"]
	var teste := Catalogo.de_dicionario(dados)
	if not teste.valido():
		return teste.erros
	var alvo := caminho(id)
	# Um arquivo de versão mais nova do jogo nunca é sobrescrito.
	if FileAccess.file_exists(alvo) and versao_do_arquivo(alvo) > Catalogo.VERSAO:
		return ["schema_version: o arquivo salvo é de uma versão mais nova do jogo e não foi alterado"]
	if DirAccess.make_dir_recursive_absolute(pasta) != OK:
		return ["arquivo: não foi possível criar a pasta de criações"]
	var tmp := alvo + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return ["arquivo: não foi possível gravar (%s)" % error_string(FileAccess.get_open_error())]
	var gravou := f.store_string(JSON.stringify(dados, " "))
	f.close()
	var relido := Catalogo.carregar(tmp)
	if not gravou or not relido.valido():
		DirAccess.remove_absolute(tmp)
		return ["arquivo: a cópia gravada não passou na releitura; a anterior foi mantida"]
	# Só uma versão boa vira backup; um arquivo corrompido não substitui o backup bom.
	if FileAccess.file_exists(alvo) and Catalogo.carregar(alvo).valido():
		if DirAccess.copy_absolute(alvo, alvo + ".bak") != OK:
			DirAccess.remove_absolute(tmp)
			return ["arquivo: não foi possível guardar o backup; a versão anterior foi mantida"]
	if DirAccess.rename_absolute(tmp, alvo) != OK:
		return ["arquivo: não foi possível substituir a versão anterior"]
	Perfil.conquistar("criador")
	return []


## Traz para um arquivo aberto as armas, magias e efeitos criados ou alterados depois dele.
static func atualizar(d: Dictionary) -> Dictionary:
	var novo := catalogo_com("", true, false)
	for g in ["vfx", "weapons", "spells"]:
		for reg in novo.dados[g]:
			if reg.id == d.creation.target:
				continue
			d[g] = d[g].filter(func(x): return x.id != reg.id)
			d[g].append(reg.duplicate(true))
	return d


static func versao_do_arquivo(c: String) -> int:
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(c)) != OK or not j.data is Dictionary:
		return 0
	var v = j.data.get("schema_version", 0)
	return int(v) if v is float or v is int else 0


static func abrir(id: String) -> Catalogo:
	var cam := caminho(id)
	var marca := [FileAccess.get_modified_time(cam), FileAccess.get_md5(cam)]
	if _cache.has(cam) and _cache[cam][0] == marca:
		return _cache[cam][1]
	var c := Catalogo.carregar(cam)
	_cache[cam] = [marca, c]
	if c.valido() and not c.dados.has("creation"):
		c.erros.append("creation: o arquivo não é uma criação")
	return c


static func tem_backup(id: String) -> bool:
	return FileAccess.file_exists(caminho(id) + ".bak")


## Volta ao backup, depois de conferir que ele é válido.
static func restaurar(id: String) -> PackedStringArray:
	var c := Catalogo.carregar(caminho(id) + ".bak")
	if not c.valido():
		return c.erros
	return [] if DirAccess.copy_absolute(caminho(id) + ".bak", caminho(id)) == OK else ["arquivo: não foi possível restaurar"]


## [{id, nome, tipo, alvo, erros, modificado}], mais recentes primeiro. Arquivo ruim aparece com os erros.
static func listar() -> Array:
	var r := []
	for f in DirAccess.get_files_at(pasta) if DirAccess.dir_exists_absolute(pasta) else PackedStringArray():
		if not f.ends_with(".json") or not id_ok(f.get_basename()):
			continue
		var id := f.get_basename()
		var c := abrir(id)
		var m: Dictionary = c.dados.get("creation", {})
		r.append({"id": id, "nome": m.get("name", id), "tipo": m.get("kind", ""), "alvo": m.get("target", ""),
			"erros": c.erros, "modificado": FileAccess.get_modified_time(caminho(id))})
	r.sort_custom(func(a, b): return a.modificado > b.modificado)
	return r


static func duplicar(id: String) -> PackedStringArray:
	var c := abrir(id)
	if not c.valido():
		return c.erros
	var d := _com_ids_novos(c.dados)
	d.creation.name = "%s (cópia)" % d.creation.name
	return salvar(d)


## A cópia precisa de IDs próprios: com os mesmos, a original e a cópia não entrariam juntas numa partida.
static func _com_ids_novos(dados: Dictionary) -> Dictionary:
	var velho: String = dados.creation.target
	var novo := velho.get_slice(".", 0) + "." + novo_id(dados.creation.kind)
	var d: Dictionary = JSON.parse_string(JSON.stringify(dados).replace(JSON.stringify(velho), JSON.stringify(novo)))
	d.creation.id = novo_id(d.creation.kind)
	return d


const LIMITE_ARQUIVO := 16 * 1024 * 1024


static func nome_para_exportar(id: String) -> String:
	return String(abrir(id).dados.get("creation", {}).get("name", id)).validate_filename().left(40) + ".electus.json"


## Grava uma cópia da criação onde o jogador escolheu. Devolve "" ou o motivo.
static func exportar(id: String, destino: String) -> String:
	if not abrir(id).valido():
		return "A criação tem erros e não foi exportada."
	if not destino.to_lower().ends_with(".json"):
		destino += ".electus.json"
	return "" if DirAccess.copy_absolute(caminho(id), destino) == OK else "Não foi possível gravar o arquivo."


## Traz uma criação de um arquivo. Só entra se passar na mesma validação de tudo o mais; nunca substitui uma existente.
static func importar(origem: String) -> String:
	var f := FileAccess.open(origem, FileAccess.READ)
	if f == null:
		return "Não foi possível abrir o arquivo."
	if f.get_length() > LIMITE_ARQUIVO:
		return "O arquivo é grande demais para ser uma criação."
	f.close()
	if versao_do_arquivo(origem) > Catalogo.VERSAO:
		return "O arquivo é de uma versão mais nova do jogo."
	var c := Catalogo.carregar(origem)
	if not c.valido():
		return "O arquivo não é uma criação válida: " + c.erros[0]
	if not c.dados.has("creation"):
		return "O arquivo não é uma criação do Electus."
	var d := c.dados
	if FileAccess.file_exists(caminho(d.creation.id)) or listar().any(func(x): return x.alvo == d.creation.target):
		d = _com_ids_novos(d)
	var e := salvar(d)
	return "" if e.is_empty() else e[0]


static func apagar(id: String) -> void:
	if not id_ok(id):
		return
	for s in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(caminho(id) + s):
			DirAccess.remove_absolute(caminho(id) + s)


## Catálogo-base da sessão mais o bloco da criação, pronto para editar.
static func nova(tipo: String, nome: String, registro: Dictionary) -> Dictionary:
	var d: Dictionary = (Catalogo.carregar() if tipo in ["arena", "regras"] else catalogo_com("", true, false)).dados.duplicate(true)
	d[{"arena": "maps", "arma": "weapons", "regras": "match_modes", "personagem": "actors", "magia": "spells", "efeito": "vfx"}[tipo]].append(registro)
	d.creation = {"id": novo_id(tipo), "name": nome, "kind": tipo, "target": registro.id}
	return d


## Catálogo padrão mais a arena pedida, os personagens criados (com as armas e magias que usam)
## e, se quiser, todas as armas criadas no arsenal do loot. Criação com erro fica de fora; o resultado é validado.
static func catalogo_com(arena_id: String, com_armas: bool, no_loot := true) -> Catalogo:
	var d: Dictionary = Catalogo.carregar().dados.duplicate(true)
	# O registro próprio vem antes da cópia que outra criação carrega: assim vale a versão mais nova.
	var ordem := ["efeito", "magia", "arma", "arena", "personagem", "regras", ""]
	var todas := listar()
	todas.sort_custom(func(a, b): return ordem.find(a.tipo) < ordem.find(b.tipo))
	for c in todas:
		if not c.erros.is_empty() or c.tipo == "regras" or (c.tipo == "arena" and c.id != arena_id) or (c.tipo == "arma" and not com_armas):
			continue
		var fonte := abrir(c.id)
		var reg: Dictionary = fonte.item(c.alvo)
		match c.tipo:
			"arena":
				_juntar(d, "maps", reg)
			"arma":
				_com_vfx(d, "weapons", fonte, reg)
				for t in d.loot_tables if no_loot else []:
					if t.id in ["loot.armas", "loot.f_armas"]:
						t.entries.append({"ref": reg.id, "weight": 3, "qty": 1})
			"magia":
				_com_vfx(d, "spells", fonte, reg)
			"efeito":
				_juntar(d, "vfx", reg)
			"personagem":
				for w in reg.weapons:
					_com_vfx(d, "weapons", fonte, fonte.arma(w))
				for m in reg.spells:
					_com_vfx(d, "spells", fonte, fonte.item(m))
				_juntar(d, "actors", reg)
	return Catalogo.de_dicionario(d)


static func _com_vfx(d: Dictionary, grupo: String, fonte: Catalogo, reg: Dictionary) -> void:
	for v in reg.get("vfx", []):
		_juntar(d, "vfx", fonte.item(v))
	_juntar(d, grupo, reg)


static func _juntar(d: Dictionary, grupo: String, reg: Dictionary) -> void:
	if not d[grupo].any(func(x): return x.id == reg.id):
		d[grupo].append(reg.duplicate(true))
